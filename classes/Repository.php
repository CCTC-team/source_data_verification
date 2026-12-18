<?php

namespace CCTC\SourceDataVerificationModule\Classes;

/**
 * All SQL for the module. Every statement is parameterised and scoped by project_id, and every
 * lookup against the module tables or the REDCap data table goes through an index.
 */
class Repository
{
    public const FORM = 'sdv_form';
    public const FIELD = 'sdv_field';
    public const PLAN = 'sdv_plan';
    public const QUERY = 'sdv_query';
    public const MSG = 'sdv_query_msg';
    public const AUDIT = 'sdv_audit';

    private const FORM_KEY = 'project_id = ? and record = ? and event_id = ? and instrument = ? and instance = ?';

    private string $dataTable;

    public function __construct(public readonly int $projectId)
    {
        $this->dataTable = \REDCap::getDataTable($projectId);
    }

    /**
     * Runs every statement on the primary database. With a read replica configured, db_query() would send
     * SELECTs (SELECT ... FOR UPDATE included) to the replica, which cannot lock rows and may lag behind the
     * user's last action. The framework's query() is not used because it re-runs a deadlocked statement on
     * its own, after MySQL has already rolled back the rest of the transaction; transaction() retries the
     * whole unit of work instead.
     */
    private function q(string $sql, array $params = [])
    {
        $result = db_query($sql, $params, null, MYSQLI_STORE_RESULT, true);
        if ($result === false) {
            $code = (int)db_errno();
            if ($code === 1213 || $code === 1205) {
                throw new TransactionConflictException(db_error(), $code);
            }
            throw new \RuntimeException("SDV database query failed ($code): " . db_error());
        }
        return $result;
    }

    private function rows(string $sql, array $params = []): array
    {
        $result = $this->q($sql, $params);
        $rows = [];
        while ($row = $result->fetch_assoc()) $rows[] = $row;
        return $rows;
    }

    private static function in(array $values): string
    {
        return implode(',', array_fill(0, count($values), '?'));
    }

    // ---- transactions ---------------------------------------------------------------------------

    private const MAX_ATTEMPTS = 3;

    /**
     * Runs $fn in a transaction and returns its result. On a deadlock or lock wait timeout the transaction
     * is rolled back and $fn runs again from the start, so $fn must only touch the database.
     */
    public function transaction(callable $fn)
    {
        for ($attempt = 1; ; $attempt++) {
            $this->q('START TRANSACTION');
            try {
                $result = $fn();
                $this->q('COMMIT');
                return $result;
            } catch (TransactionConflictException $e) {
                $this->rollback();
                if ($attempt >= self::MAX_ATTEMPTS) {
                    throw new SdvException('The database was busy and the change was not saved. Please try again.', 0, $e);
                }
                usleep(random_int(50, 250) * 1000 * $attempt);
            } catch (\Throwable $e) {
                $this->rollback();
                throw $e;
            }
        }
    }

    private function rollback(): void
    {
        db_query('ROLLBACK', [], null, MYSQLI_STORE_RESULT, true);
    }

    // ---- plan -----------------------------------------------------------------------------------

    public function getPlanOverrides(): array
    {
        $out = [];
        foreach ($this->rows('select field_name, requirement from ' . self::PLAN . ' where project_id = ?', [$this->projectId]) as $r) {
            $out[$r['field_name']] = $r['requirement'];
        }
        return $out;
    }

    public function setPlanOverride(string $field, ?string $requirement, string $user, string $ts): void
    {
        if ($requirement === null) {
            $this->q('delete from ' . self::PLAN . ' where project_id = ? and field_name = ?', [$this->projectId, $field]);
            return;
        }
        $this->q('insert into ' . self::PLAN . ' (project_id, field_name, requirement, updated_by, updated_at) values (?, ?, ?, ?, ?)
                  on duplicate key update requirement = values(requirement), updated_by = values(updated_by), updated_at = values(updated_at)',
            [$this->projectId, $field, $requirement, $user, $ts]);
    }

    // ---- form instance state --------------------------------------------------------------------

    /**
     * Creates the form row if missing. Inside a transaction this also takes the exclusive row lock: unlike
     * INSERT IGNORE, which only takes a shared lock on an existing row (two sessions holding it then
     * deadlock when both upgrade with FOR UPDATE), ON DUPLICATE KEY UPDATE locks the row exclusively.
     */
    public function ensureFormRow(FormContext $ctx, string $ts): void
    {
        $this->q('insert into ' . self::FORM . ' (project_id, record, event_id, instrument, instance, status, created_at)
                  values (?, ?, ?, ?, ?, \'pending\', ?)
                  on duplicate key update status = status', [...$ctx->keyParams(), $ts]);
    }

    public function getFormRow(FormContext $ctx, bool $forUpdate = false): ?array
    {
        $rows = $this->rows('select * from ' . self::FORM . ' where ' . self::FORM_KEY . ($forUpdate ? ' for update' : ''), $ctx->keyParams());
        return $rows[0] ?? null;
    }

    public function deleteFormState(FormContext $ctx): void
    {
        $this->q('delete from ' . self::FIELD . ' where ' . self::FORM_KEY, $ctx->keyParams());
        $this->q('delete from ' . self::FORM . ' where ' . self::FORM_KEY, $ctx->keyParams());
    }

    /**
     * Locks and returns the 'complete' instances of an instrument in which any of $fields is not verified
     * (idx_instrument_status, then the sdv_field primary key). Only the form rows are locked.
     */
    public function lockCompleteFormsMissingVerification(string $instrument, array $fields): array
    {
        if (empty($fields)) return [];
        return $this->rows('select f.record, f.event_id, f.instrument, f.instance from ' . self::FORM . " f
                where f.project_id = ? and f.instrument = ? and f.status = 'complete'
                  and (select count(*) from " . self::FIELD . " v where v.project_id = f.project_id and v.record = f.record
                       and v.event_id = f.event_id and v.instance = f.instance and v.status = 'verified'
                       and v.field_name in (" . self::in($fields) . ")) < ?
                for update", [$this->projectId, $instrument, ...$fields, count($fields)]);
    }

    /**
     * Locks and returns the instances of an instrument whose SDV has started and is still open (in progress, waiting
     * for re-verification, or pending after an SDV action) and that have no open or responded query.
     * The form rows are locked first, then their queries are read with a locking read. A plain subquery would read the
     * transaction's snapshot, which can predate a query raised while this waited for a form row's lock. Every query
     * write holds its form row's lock, so once the form rows are locked no new query can appear on them.
     */
    public function lockStartedOpenFormsWithoutActiveQueries(string $instrument): array
    {
        $forms = $this->rows('select record, event_id, instrument, instance, status, status_reason from ' . self::FORM . "
                where project_id = ? and instrument = ?
                  and (status in ('in_progress', 'reverify') or (status = 'pending' and updated_at is not null))
                for update", [$this->projectId, $instrument]);
        if (empty($forms)) return [];

        $key = fn($r) => implode("\x1f", [$r['record'], $r['event_id'], $r['instance']]);
        $withQuery = [];
        foreach ($this->rows('select distinct record, event_id, instance from ' . self::QUERY . "
                where project_id = ? and instrument = ? and status <> 'closed'
                lock in share mode", [$this->projectId, $instrument]) as $q) {
            $withQuery[$key($q)] = true;
        }
        return array_values(array_filter($forms, fn($r) => !isset($withQuery[$key($r)])));
    }

    /**
     * Takes a named lock that lets only one SDV plan change at a time run on this project's instrument. Separate from
     * the transaction, so it is released with releasePlanLock (or when the connection ends). Returns false when the
     * lock could not be had within $timeout seconds.
     */
    public function acquirePlanLock(string $instrument, int $timeout = 10): bool
    {
        $rows = $this->rows('select get_lock(?, ?) as got', [$this->planLockName($instrument), $timeout]);
        return (int)($rows[0]['got'] ?? 0) === 1;
    }

    public function releasePlanLock(string $instrument): void
    {
        $this->rows('select release_lock(?) as released', [$this->planLockName($instrument)]);
    }

    // lock names are at most 64 characters
    private function planLockName(string $instrument): string
    {
        return 'cctc_sdv_plan_' . $this->projectId . '_' . md5($instrument);
    }

    /**
     * Locks the instrument's 'not_required' form rows and returns those whose latest status change was made
     * automatically by a plan change (a 'form_not_required' audit row with "automatic": true), with that row's
     * old_status and detail. A form a monitor has reopened or marked by hand since has a later status row, so it is
     * left out. Audit rows are read with a locking read, so they are current once the form rows are locked.
     * @return array<int, array{record:string, event_id:int, instrument:string, instance:int, old_status:string, detail:array}>
     */
    public function lockAutoNotRequiredForms(string $instrument): array
    {
        $forms = $this->rows('select record, event_id, instrument, instance from ' . self::FORM . "
                where project_id = ? and instrument = ? and status = 'not_required'
                for update", [$this->projectId, $instrument]);
        if (empty($forms)) return [];

        // Form-level status changes (field_name is null, new_status set) of these records, newest first by audit_id
        // (rows written in the same second share a ts). One plain locking read, with no derived table: a nested
        // subquery would read the transaction's snapshot, which can predate a change committed while this waited for
        // a form row's lock.
        $records = array_values(array_unique(array_column($forms, 'record')));
        $rows = $this->rows('select record, event_id, instance, action, old_status, detail from ' . self::AUDIT . "
                where project_id = ? and instrument = ? and field_name is null and new_status is not null
                  and record in (" . self::in($records) . ')
                order by audit_id desc
                lock in share mode', [$this->projectId, $instrument, ...$records]);
        $key = fn($r) => implode("\x1f", [$r['record'], $r['event_id'], $r['instance']]);
        $byForm = $seen = [];
        foreach ($rows as $a) {
            if (isset($seen[$key($a)])) continue;   // only the latest row of each form instance counts
            $seen[$key($a)] = true;
            $detail = json_decode((string)$a['detail'], true);
            if ($a['action'] === 'form_not_required' && is_array($detail) && ($detail['automatic'] ?? false) === true) {
                $byForm[$key($a)] = ['old_status' => $a['old_status'], 'detail' => $detail];
            }
        }
        $out = [];
        foreach ($forms as $f) {
            if (isset($byForm[$key($f)])) $out[] = $f + $byForm[$key($f)];
        }
        return $out;
    }

    /**
     * Instances of an instrument whose SDV has started and is still open: in progress, waiting for re-verification,
     * or pending after an SDV action. Untouched pending rows are left out: the dashboard sync removes them once the
     * instrument no longer needs SDV (prunePendingForms).
     */
    public function countOpenForms(string $instrument): int
    {
        $rows = $this->rows('select count(*) as c from ' . self::FORM . " where project_id = ? and instrument = ?
                and (status in ('in_progress', 'reverify') or (status = 'pending' and updated_at is not null))",
            [$this->projectId, $instrument]);
        return (int)($rows[0]['c'] ?? 0);
    }

    public function updateForm(FormContext $ctx, array $cols): void
    {
        $sets = implode(', ', array_map(fn($c) => "$c = ?", array_keys($cols)));
        $this->q('update ' . self::FORM . " set $sets where " . self::FORM_KEY, [...array_values($cols), ...$ctx->keyParams()]);
    }

    /** @return array<string, array> field => row */
    public function getFieldRows(FormContext $ctx): array
    {
        $out = [];
        foreach ($this->rows('select * from ' . self::FIELD . ' where ' . self::FORM_KEY, $ctx->keyParams()) as $r) {
            $out[$r['field_name']] = $r;
        }
        return $out;
    }

    public function upsertVerifiedField(FormContext $ctx, string $field, string $hash, string $user, string $ts): void
    {
        $this->q('insert into ' . self::FIELD . ' (project_id, record, event_id, instance, field_name, instrument, status, value_hash, verified_by, verified_at)
                  values (?, ?, ?, ?, ?, ?, \'verified\', ?, ?, ?)
                  on duplicate key update status = \'verified\', value_hash = values(value_hash),
                      verified_by = values(verified_by), verified_at = values(verified_at)',
            [$ctx->projectId, $ctx->record, $ctx->eventId, $ctx->instance, $field, $ctx->instrument, $hash, $user, $ts]);
    }

    public function deleteField(FormContext $ctx, string $field): void
    {
        $this->q('delete from ' . self::FIELD . ' where project_id = ? and record = ? and event_id = ? and instance = ? and field_name = ?',
            [$ctx->projectId, $ctx->record, $ctx->eventId, $ctx->instance, $field]);
    }

    // Marks a verified field as changed only if it is still verified with the given hash. Returns true if it changed state.
    public function markFieldChanged(FormContext $ctx, string $field, string $oldHash): bool
    {
        $this->q('update ' . self::FIELD . ' set status = \'changed\'
                  where project_id = ? and record = ? and event_id = ? and instance = ? and field_name = ? and status = \'verified\' and value_hash = ?',
            [$ctx->projectId, $ctx->record, $ctx->eventId, $ctx->instance, $field, $oldHash]);
        return db_affected_rows() > 0;
    }

    // ---- queries --------------------------------------------------------------------------------

    public function getQueries(FormContext $ctx): array
    {
        return $this->rows('select * from ' . self::QUERY . ' where ' . self::FORM_KEY . ' order by query_id', $ctx->keyParams());
    }

    public function getQuery(int $queryId, bool $forUpdate = false): ?array
    {
        $rows = $this->rows('select * from ' . self::QUERY . ' where query_id = ? and project_id = ?' . ($forUpdate ? ' for update' : ''),
            [$queryId, $this->projectId]);
        return $rows[0] ?? null;
    }

    /** @return array<int, array[]> query_id => messages in order */
    public function getMessages(array $queryIds): array
    {
        if (empty($queryIds)) return [];
        $out = [];
        foreach ($this->rows('select * from ' . self::MSG . ' where query_id in (' . self::in($queryIds) . ') order by msg_id', array_values($queryIds)) as $r) {
            $out[(int)$r['query_id']][] = $r;
        }
        return $out;
    }

    public function insertQuery(FormContext $ctx, string $field, string $user, string $ts): int
    {
        $this->q('insert into ' . self::QUERY . ' (project_id, record, event_id, instrument, instance, field_name, status, raised_by, raised_at, updated_at)
                  values (?, ?, ?, ?, ?, ?, \'open\', ?, ?, ?)', [...$ctx->keyParams(), $field, $user, $ts, $ts]);
        return (int)db_insert_id();
    }

    public function setQueryStatus(int $queryId, string $status, string $ts): void
    {
        $this->q('update ' . self::QUERY . ' set status = ?, updated_at = ? where query_id = ? and project_id = ?', [$status, $ts, $queryId, $this->projectId]);
    }

    public function insertMessage(int $queryId, string $action, ?string $code, ?string $text, string $user, string $ts): void
    {
        $this->q('insert into ' . self::MSG . ' (query_id, action, response_code, text, username, ts) values (?, ?, ?, ?, ?, ?)',
            [$queryId, $action, $code, $text, $user, $ts]);
    }

    // ---- audit ----------------------------------------------------------------------------------

    public function audit(string $user, string $ts, string $action, ?FormContext $ctx, ?string $field,
                          ?string $oldStatus, ?string $newStatus, ?array $detail): void
    {
        $this->q('insert into ' . self::AUDIT . ' (project_id, ts, username, action, record, event_id, instrument, instance, field_name, old_status, new_status, detail)
                  values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
            [$this->projectId, $ts, $user, $action, $ctx?->record, $ctx?->eventId, $ctx?->instrument, $ctx?->instance,
                $field, $oldStatus, $newStatus, $detail === null ? null : json_encode($detail, JSON_INVALID_UTF8_SUBSTITUTE)]);
    }

    public function getAudit(FormContext $ctx): array
    {
        return $this->rows('select * from ' . self::AUDIT . ' where ' . self::FORM_KEY . ' order by audit_id', $ctx->keyParams());
    }

    public function lastActionTs(string $action): ?string
    {
        $rows = $this->rows('select max(ts) ts from ' . self::AUDIT . ' where project_id = ? and action = ?', [$this->projectId, $action]);
        return $rows[0]['ts'] ?? null;
    }

    // ---- SDV plan change history ------------------------------------------------------------------

    private function planAuditWhere(array $flt): array
    {
        $w = ['project_id = ?', "action = 'plan_changed'"];
        $p = [$this->projectId];
        // the fields of the chosen form (a plan change row has no instrument of its own)
        if (isset($flt['fields'])) {
            $w[] = empty($flt['fields']) ? '1 = 0' : 'field_name in (' . self::in($flt['fields']) . ')';
            array_push($p, ...$flt['fields']);
        }
        foreach (['field' => 'field_name', 'user' => 'username', 'requirement' => 'new_status'] as $k => $col) {
            if (isset($flt[$k]) && $flt[$k] !== '') { $w[] = "$col = ?"; $p[] = $flt[$k]; }
        }
        if (!empty($flt['from'])) { $w[] = 'ts >= ?'; $p[] = $flt['from']; }
        if (!empty($flt['to'])) { $w[] = 'ts <= ?'; $p[] = $flt['to']; }
        return [implode(' and ', $w), $p];
    }

    public function countPlanAudit(array $flt): int
    {
        [$where, $p] = $this->planAuditWhere($flt);
        return (int)$this->rows('select count(*) c from ' . self::AUDIT . " where $where", $p)[0]['c'];
    }

    public function listPlanAudit(array $flt, int $limit, int $offset, string $dir): array
    {
        [$where, $p] = $this->planAuditWhere($flt);
        $dir = $dir === 'asc' ? 'asc' : 'desc';
        return $this->rows('select * from ' . self::AUDIT . " where $where order by audit_id $dir limit " . (int)$limit . ' offset ' . (int)$offset, $p);
    }

    // Users who have changed the SDV plan, for the "Changed by" filter
    public function planAuditUsers(): array
    {
        $rows = $this->rows('select distinct username from ' . self::AUDIT . " where project_id = ? and action = 'plan_changed' order by username",
            [$this->projectId]);
        return array_column($rows, 'username');
    }

    // ---- REDCap data ----------------------------------------------------------------------------

    /**
     * Raw values for the given fields of one form instance, read straight from the data table using
     * the (project_id, record, field_name) index. Checkbox fields return one value per ticked option.
     * @return array<string, string[]>
     */
    public function readValues(FormContext $ctx, array $fields): array
    {
        if (empty($fields)) return [];
        $sql = "select field_name, value from {$this->dataTable}
                where project_id = ? and record = ? and field_name in (" . self::in($fields) . ")
                  and event_id = ? and coalesce(instance, 1) = ?";
        $out = [];
        foreach ($this->rows($sql, [$ctx->projectId, $ctx->record, ...$fields, $ctx->eventId, $ctx->instance]) as $r) {
            $out[$r['field_name']][] = (string)$r['value'];
        }
        return $out;
    }

    /**
     * Time (YYYYMMDDHHMMSS) REDCap last deleted this form instance's data, from the project log (project_id, pk
     * index). Two kinds of entry count:
     * - deleting the record (event DELETE). With several arms the logged SQL restricts the delete with
     *   "event_id IN (...)", which tells whether this form's event was included;
     * - deleting the form or event instance (an UPDATE that blanks <instrument>_complete, which a normal save
     *   never does). Instances above 1 are logged with an "[instance = n]" prefix.
     */
    public function lastDeletionTs(FormContext $ctx): ?int
    {
        $completeBlanked = '%' . addcslashes("{$ctx->instrument}_complete = ''", '%_\\') . '%';
        $rows = $this->rows('select ts, event, data_values, sql_log from ' . \Logging::getLogEventTable($this->projectId) . "
                where project_id = ? and pk = ? and object_type = 'redcap_data'
                  and (event = 'DELETE' or (event = 'UPDATE' and event_id = ? and data_values like ?))
                order by ts desc", [$this->projectId, $ctx->record, $ctx->eventId, $completeBlanked]);
        foreach ($rows as $r) {
            if ($r['event'] === 'DELETE') {
                if (!preg_match('/DELETE FROM redcap_data\d*\s+WHERE[^;]*?event_id IN \(([^)]*)\)/i', (string)$r['sql_log'], $m)
                    || in_array((string)$ctx->eventId, array_map(fn($v) => trim($v, " '\""), explode(',', $m[1])), true)) {
                    return (int)$r['ts'];
                }
            } elseif (preg_match('/^\[instance = (\d+)\]/', (string)$r['data_values'], $m) ? (int)$m[1] === $ctx->instance : $ctx->instance === 1) {
                return (int)$r['ts'];
            }
        }
        return null;
    }

    /**
     * Records with a REDCap deletion (record, form or event instance) logged at or after $sinceTs.
     * Uses the log table's (project_id, ts) index.
     * @return string[]
     */
    public function recordsWithDeletionsSince(int $sinceTs): array
    {
        $rows = $this->rows('select distinct pk from ' . \Logging::getLogEventTable($this->projectId) . "
                where project_id = ? and ts >= ? and object_type = 'redcap_data'
                  and (event = 'DELETE' or (event = 'UPDATE' and data_values like ?))",
            [$this->projectId, $sinceTs, '%' . addcslashes("_complete = ''", '%_\\') . '%']);
        return array_column($rows, 'pk');
    }

    public function recordGroupId(string $record): ?int
    {
        $rows = $this->rows("select value from {$this->dataTable} where project_id = ? and record = ? and field_name = '__GROUPID__' limit 1",
            [$this->projectId, $record]);
        return isset($rows[0]) ? (int)$rows[0]['value'] : null;
    }

    // ---- dashboard ------------------------------------------------------------------------------

    // Derived table of record => DAG id. Uses the data table's (project_id, field_name) index. The value is cast
    // to an integer because grouping on the TEXT column forces an on-disk temporary table (5x slower).
    private function dagJoin(): string
    {
        return "left join (select record, min(cast(value as unsigned)) as group_id from {$this->dataTable}
                           where project_id = ? and field_name = '__GROUPID__' group by record) g on g.record = f.record";
    }

    /**
     * @param array $flt keys: record, group_id, event_id, instrument, instruments (viewable forms, null = all), status,
     *                   open_queries (yes/no), required_verified (all/some/none) with required_fields
     *                   (instrument => required field names), user, from, to
     * @return array{0:string,1:array} where-clause and params for sdv_form f
     */
    private function formWhere(array $flt): array
    {
        $w = ['f.project_id = ?'];
        $p = [$this->projectId];
        foreach (['record' => 'f.record', 'event_id' => 'f.event_id', 'instrument' => 'f.instrument', 'status' => 'f.status', 'instance' => 'f.instance'] as $k => $col) {
            if (isset($flt[$k]) && $flt[$k] !== '') { $w[] = "$col = ?"; $p[] = $flt[$k]; }
        }
        if (isset($flt['group_id']) && $flt['group_id'] !== '') { $w[] = 'g.group_id = ?'; $p[] = $flt['group_id']; }
        if (isset($flt['instruments'])) {
            $w[] = empty($flt['instruments']) ? '1 = 0' : 'f.instrument in (' . self::in($flt['instruments']) . ')';
            array_push($p, ...$flt['instruments']);
        }
        if (!empty($flt['user'])) { $w[] = '(f.updated_by = ? or f.completed_by = ?)'; $p[] = $flt['user']; $p[] = $flt['user']; }
        if (!empty($flt['from'])) { $w[] = 'coalesce(f.updated_at, f.created_at) >= ?'; $p[] = $flt['from']; }
        if (!empty($flt['to'])) { $w[] = 'coalesce(f.updated_at, f.created_at) <= ?'; $p[] = $flt['to']; }
        if (($flt['open_queries'] ?? '') !== '') {
            $w[] = ($flt['open_queries'] === 'yes' ? '' : 'not ') . 'exists (select 1 from ' . self::QUERY . " q
                    where q.project_id = f.project_id and q.record = f.record and q.event_id = f.event_id
                      and q.instance = f.instance and q.instrument = f.instrument and q.status <> 'closed')";
        }
        if (($flt['required_verified'] ?? '') !== '') {
            // Required fields differ per form, so there is one clause per instrument. A form with no required
            // fields has nothing left to verify, so it counts as all verified (0 / 0) and is never partly or none.
            $conds = [];
            foreach ($flt['required_fields'] ?? [] as $instrument => $fields) {
                if (empty($fields)) {
                    if ($flt['required_verified'] === 'all') { $conds[] = 'f.instrument = ?'; $p[] = (string)$instrument; }
                    continue;
                }
                $n = count($fields);
                $cmp = match ($flt['required_verified']) {
                    'all' => "= $n",
                    'none' => '= 0',
                    default => 'between 1 and ' . ($n - 1),
                };
                $conds[] = '(f.instrument = ? and (select count(*) from ' . self::FIELD . " v
                    where v.project_id = f.project_id and v.record = f.record and v.event_id = f.event_id
                      and v.instrument = f.instrument and v.instance = f.instance and v.status = 'verified'
                      and v.field_name in (" . self::in($fields) . ")) $cmp)";
                array_push($p, (string)$instrument, ...$fields);
            }
            $w[] = $conds ? '(' . implode(' or ', $conds) . ')' : '1 = 0';
        }
        return [implode(' and ', $w), $p];
    }

    public function countForms(array $flt, bool $withDags): int
    {
        [$where, $p] = $this->formWhere($flt);
        $join = $withDags ? $this->dagJoin() : '';
        $params = $withDags ? [$this->projectId, ...$p] : $p;
        $rows = $this->rows('select count(*) c from ' . self::FORM . " f $join where $where", $params);
        return (int)$rows[0]['c'];
    }

    public function listForms(array $flt, bool $withDags, ?int $limit, int $offset, string $dir): array
    {
        [$where, $p] = $this->formWhere($flt);
        $join = $withDags ? $this->dagJoin() : '';
        $params = $withDags ? [$this->projectId, ...$p] : $p;
        $groupCol = $withDags ? 'g.group_id' : 'null as group_id';
        $dir = $dir === 'asc' ? 'asc' : 'desc';
        $sql = "select f.record, f.event_id, f.instrument, f.instance, f.status, f.status_reason, f.created_at, f.updated_by,
                       f.updated_at, f.completed_by, f.completed_at, $groupCol
                from " . self::FORM . " f $join where $where
                order by coalesce(f.updated_at, f.created_at) $dir, f.record, f.event_id, f.instrument, f.instance";
        if ($limit !== null) $sql .= ' limit ' . (int)$limit . ' offset ' . (int)$offset;
        return $this->rows($sql, $params);
    }

    // Verified/changed field rows and active query counts for a set of records (used for one page of results)
    public function fieldRowsForRecords(array $records): array
    {
        if (empty($records)) return [];
        return $this->rows('select record, event_id, instrument, instance, field_name, status from ' . self::FIELD .
            ' where project_id = ? and record in (' . self::in($records) . ')', [$this->projectId, ...$records]);
    }

    public function activeQueryCountsForRecords(array $records): array
    {
        if (empty($records)) return [];
        return $this->rows('select record, event_id, instrument, instance, count(*) c from ' . self::QUERY .
            " where project_id = ? and record in (" . self::in($records) . ") and status <> 'closed'
              group by record, event_id, instrument, instance", [$this->projectId, ...$records]);
    }

    private function queryWhere(array $flt): array
    {
        $w = ['f.project_id = ?'];
        $p = [$this->projectId];
        foreach (['record' => 'f.record', 'event_id' => 'f.event_id', 'instrument' => 'f.instrument', 'field' => 'f.field_name', 'status' => 'f.status', 'user' => 'f.raised_by'] as $k => $col) {
            if (isset($flt[$k]) && $flt[$k] !== '') { $w[] = "$col = ?"; $p[] = $flt[$k]; }
        }
        if (isset($flt['group_id']) && $flt['group_id'] !== '') { $w[] = 'g.group_id = ?'; $p[] = $flt['group_id']; }
        if (isset($flt['instruments'])) {
            $w[] = empty($flt['instruments']) ? '1 = 0' : 'f.instrument in (' . self::in($flt['instruments']) . ')';
            array_push($p, ...$flt['instruments']);
        }
        if (!empty($flt['from'])) { $w[] = 'f.updated_at >= ?'; $p[] = $flt['from']; }
        if (!empty($flt['to'])) { $w[] = 'f.updated_at <= ?'; $p[] = $flt['to']; }
        if (!empty($flt['response'])) {
            $w[] = 'exists (select 1 from ' . self::MSG . ' m where m.query_id = f.query_id and m.response_code = ?)';
            $p[] = $flt['response'];
        }
        if (!empty($flt['text'])) {
            $w[] = 'exists (select 1 from ' . self::MSG . ' m where m.query_id = f.query_id and m.text like ?)';
            $p[] = '%' . addcslashes($flt['text'], '%_\\') . '%';
        }
        return [implode(' and ', $w), $p];
    }

    public function countQueries(array $flt, bool $withDags): int
    {
        [$where, $p] = $this->queryWhere($flt);
        $join = $withDags ? $this->dagJoin() : '';
        $params = $withDags ? [$this->projectId, ...$p] : $p;
        return (int)$this->rows('select count(*) c from ' . self::QUERY . " f $join where $where", $params)[0]['c'];
    }

    public function listQueries(array $flt, bool $withDags, ?int $limit, int $offset, string $dir): array
    {
        [$where, $p] = $this->queryWhere($flt);
        $join = $withDags ? $this->dagJoin() : '';
        $params = $withDags ? [$this->projectId, ...$p] : $p;
        $groupCol = $withDags ? 'g.group_id' : 'null as group_id';
        $dir = $dir === 'asc' ? 'asc' : 'desc';
        $sql = "select f.*, $groupCol from " . self::QUERY . " f $join where $where order by f.updated_at $dir, f.query_id $dir";
        if ($limit !== null) $sql .= ' limit ' . (int)$limit . ' offset ' . (int)$offset;
        return $this->rows($sql, $params);
    }

    // Form status counts per instrument and DAG for the progress summary
    public function formSummary(bool $withDags, ?int $groupId): array
    {
        $join = $withDags ? $this->dagJoin() : '';
        $params = $withDags ? [$this->projectId, $this->projectId] : [$this->projectId];
        $groupCol = $withDags ? 'g.group_id' : 'null';
        $where = 'f.project_id = ?';
        if ($groupId !== null) { $where .= ' and g.group_id = ?'; $params[] = $groupId; }
        return $this->rows("select f.instrument, $groupCol as group_id, f.status, count(*) c
                            from " . self::FORM . " f $join where $where group by f.instrument, $groupCol, f.status", $params);
    }

    public function distinctUsers(): array
    {
        $rows = $this->rows('select distinct u from (
                select updated_by u from ' . self::FORM . ' where project_id = ? and updated_by is not null
                union select raised_by from ' . self::QUERY . ' where project_id = ?) x order by u', [$this->projectId, $this->projectId]);
        return array_column($rows, 'u');
    }

    // ---- sync -----------------------------------------------------------------------------------

    /**
     * Adds a 'pending' row for every saved instance of the given instruments, found via their
     * <instrument>_complete rows (data table index on project_id, field_name). Existing rows are untouched.
     */
    public function backfillForms(array $instruments, string $ts): int
    {
        if (empty($instruments)) return 0;
        $completeFields = array_map(fn($i) => "{$i}_complete", $instruments);
        $this->q('insert ignore into ' . self::FORM . " (project_id, record, event_id, instrument, instance, status, created_at)
                  select distinct project_id, record, event_id, substring(field_name, 1, char_length(field_name) - 9), coalesce(instance, 1), 'pending', ?
                  from {$this->dataTable}
                  where project_id = ? and field_name in (" . self::in($completeFields) . ") and record is not null",
            [$ts, $this->projectId, ...$completeFields]);
        return db_affected_rows();
    }

    /**
     * Removes 'pending' rows nobody has acted on whose instrument no longer requires SDV or whose
     * form data no longer exists (record or form deleted). Rows with any SDV activity are kept.
     */
    public function prunePendingForms(array $instrumentsRequiringSdv): int
    {
        $noLongerRequired = empty($instrumentsRequiringSdv) ? '1 = 1' : 'f.instrument not in (' . self::in($instrumentsRequiringSdv) . ')';
        $sql = 'delete f from ' . self::FORM . " f
                where f.project_id = ? and f.status = 'pending' and f.updated_at is null
                  and not exists (select 1 from " . self::FIELD . ' v where v.project_id = f.project_id and v.record = f.record
                                  and v.event_id = f.event_id and v.instance = f.instance and v.instrument = f.instrument)
                  and not exists (select 1 from ' . self::QUERY . " q where q.project_id = f.project_id and q.record = f.record
                                  and q.event_id = f.event_id and q.instance = f.instance and q.instrument = f.instrument)
                  and ($noLongerRequired
                       or not exists (select 1 from {$this->dataTable} d where d.project_id = f.project_id and d.record = f.record
                                      and d.field_name = concat(f.instrument, '_complete') and d.event_id = f.event_id
                                      and coalesce(d.instance, 1) = f.instance))";
        $this->q($sql, [$this->projectId, ...$instrumentsRequiringSdv]);
        return db_affected_rows();
    }

    /**
     * Form rows with SDV activity whose form data no longer exists (the record, form or event instance was
     * deleted). Untouched pending rows are left to prunePendingForms().
     */
    public function formsWithoutData(): array
    {
        return $this->rows('select f.record, f.event_id, f.instrument, f.instance from ' . self::FORM . " f
                where f.project_id = ? and not (f.status = 'pending' and f.updated_at is null)
                  and not exists (select 1 from {$this->dataTable} d where d.project_id = f.project_id and d.record = f.record
                                  and d.field_name = concat(f.instrument, '_complete') and d.event_id = f.event_id
                                  and coalesce(d.instance, 1) = f.instance)", [$this->projectId]);
    }

    public function formKeysForRecords(array $records): array
    {
        if (empty($records)) return [];
        return $this->rows('select record, event_id, instrument, instance, created_at from ' . self::FORM .
            ' where project_id = ? and record in (' . self::in($records) . ')', [$this->projectId, ...$records]);
    }

    public function earliestFormCreatedAt(): ?string
    {
        return $this->rows('select min(created_at) t from ' . self::FORM . ' where project_id = ?', [$this->projectId])[0]['t'] ?? null;
    }

    /**
     * Completion snapshots of the 'complete' instances of one instrument, with the current raw values of its
     * SDV fields, so changes to fields that were never verified can be found in bulk.
     * @return array{0: array[], 1: array[]} [form rows with snapshot, value rows]
     */
    public function completeFormsWithValues(string $instrument, array $fields): array
    {
        $forms = $this->rows('select record, event_id, instance, snapshot from ' . self::FORM . "
                where project_id = ? and instrument = ? and status = 'complete'", [$this->projectId, $instrument]);
        if (empty($forms) || empty($fields)) return [$forms, []];
        $values = $this->rows("select f.record, f.event_id, f.instance, d.field_name, d.value
                from " . self::FORM . " f
                join {$this->dataTable} d on d.project_id = f.project_id and d.record = f.record and d.event_id = f.event_id
                     and coalesce(d.instance, 1) = f.instance and d.field_name in (" . self::in($fields) . ")
                where f.project_id = ? and f.instrument = ? and f.status = 'complete'", [...$fields, $this->projectId, $instrument]);
        return [$forms, $values];
    }

    /**
     * Current raw values of every verified field in the project, joined on the data table index, so
     * changes made by data import or the API (which fire no save hook) can be detected in bulk.
     */
    public function verifiedFieldValues(): array
    {
        return $this->rows('select v.record, v.event_id, v.instrument, v.instance, v.field_name, v.value_hash, d.value
                from ' . self::FIELD . " v
                left join {$this->dataTable} d on d.project_id = v.project_id and d.record = v.record
                     and d.field_name = v.field_name and d.event_id = v.event_id and coalesce(d.instance, 1) = v.instance
                where v.project_id = ? and v.status = 'verified'", [$this->projectId]);
    }
}
