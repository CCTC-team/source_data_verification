<?php

namespace CCTC\SourceDataVerificationModule;

use CCTC\SourceDataVerificationModule\Classes\SdvPlan;
use CCTC\SourceDataVerificationModule\Classes\SdvService;

/** @var SourceDataVerificationModule $module */
require __DIR__ . '/page_init.php';

echo '<link rel="stylesheet" href="' . h($module->getUrl('css/sdv.css')) . '">';
echo "<div class='projhdr'><i class='fas fa-list-check'></i> SDV Plan</div>";

if (!$settings->isConfigured()) {
    echo "<div class='yellow'>Source Data Verification is not configured for this project.</div>";
    return;
}
if (!$roles->hasAnyRole() && !$roles->isSuperUser) {
    echo "<div class='red'>You do not have an SDV role in this project.</div>";
    return;
}

$in = $_GET;
$tab = ($in['tab'] ?? '') === 'history' ? 'history' : 'plan';
$planUrl = $module->getUrl('plan.php');
$url = fn(array $params) => $planUrl . (empty($params) ? '' : '&' . http_build_query($params));

// tabs
echo "<div class='cctc-sdv-tabs btn-group' role='group'>";
foreach (['plan' => 'Plan', 'history' => 'Change history'] as $t => $label) {
    $active = $tab === $t ? 'active' : '';
    echo "<a class='btn btn-outline-primary btn-sm $active' href='" . h($url(['tab' => $t])) . "'>$label</a>";
}
echo "</div>";

// ---- change history tab (module audit trail; the same changes are in the project Logging) ---------

if ($tab === 'history') {
    [$size, $page, $dir] = $dash->paging($in);
    $flt = $dash->planFilters($in);
    $total = $repo->countPlanAudit($flt);
    $rows = $repo->listPlanAudit($flt, $size, $page * $size, $dir);
    $keep = array_diff_key($in, array_flip(['prefix', 'page', 'pid', 'pg', 'redcap_csrf_token']));

    $select = function (string $name, array $options, string $current, string $anyLabel) {
        $html = "<select name='$name' class='x-form-text x-form-field' onchange='this.form.pg.value=0; this.form.submit()'>";
        $html .= "<option value=''>" . h($anyLabel) . "</option>";
        foreach ($options as $value => $label) {
            $sel = (string)$value === $current ? 'selected' : '';
            $html .= "<option value='" . h($value) . "' $sel>" . h($label) . "</option>";
        }
        return $html . '</select>';
    };
    $dateInput = fn(string $name, ?string $value) =>
        "<input type='date' name='$name' value='" . h($value ? substr($value, 0, 10) : '') . "' class='x-form-text x-form-field'>";

    $formOptions = [];
    foreach ($proj->forms as $f => $info) $formOptions[$f] = strip_tags($info['menu']);
    $users = $repo->planAuditUsers();
    $requirementOptions = array_combine(SdvPlan::VALUES, array_map('ucfirst', SdvPlan::VALUES));

    $pages = max(1, (int)ceil($total / $size));
    $from = $total === 0 ? 0 : $page * $size + 1;
    $to = min($total, ($page + 1) * $size);
    $prev = $page > 0 ? "<a class='btn btn-defaultrc btn-xs' id='cctc-sdv-prev' href='" . h($url(array_merge($keep, ['pg' => $page - 1]))) . "'><i class='fas fa-arrow-left'></i></a>" : '';
    $next = $page + 1 < $pages ? "<a class='btn btn-defaultrc btn-xs' id='cctc-sdv-next' href='" . h($url(array_merge($keep, ['pg' => $page + 1]))) . "'><i class='fas fa-arrow-right'></i></a>" : '';
    $sizes = '';
    foreach (\CCTC\SourceDataVerificationModule\Classes\Dashboard::PAGE_SIZES as $s) $sizes .= "<option " . ($s === $size ? 'selected' : '') . ">$s</option>";
    $dirSel = fn($d) => $d === $dir ? 'selected' : '';

    echo "<p style='max-width: 900px'>Every change to the SDV plan, whether made on this page or from a field's SDV badge. The same changes are recorded in the project Logging.</p>";
    echo "<form method='get' class='blue' style='padding: 8px; max-width: 1000px'>
            <input type='hidden' name='prefix' value='" . h($module->PREFIX) . "'>
            <input type='hidden' name='page' value='plan'>
            <input type='hidden' name='pid' value='$projectId'>
            <input type='hidden' name='tab' value='history'>
            <input type='hidden' name='pg' value='$page'>
            <table class='cctc-sdv-filters'><tr>
            <td>Form</td><td>{$select('form', $formOptions, $flt['instrument'], 'All forms')}</td>
            <td>Field</td><td><input type='text' name='field' value='" . h($flt['field']) . "' placeholder='variable name' class='x-form-text x-form-field' style='width: 140px'></td></tr><tr>
            <td>Changed by</td><td>{$select('user', array_combine($users, $users), $flt['user'], 'Anyone')}</td>
            <td>Changed to</td><td>{$select('req', $requirementOptions, $flt['requirement'], 'Any')}</td></tr><tr>
            <td>Changed from</td><td>{$dateInput('from', $flt['from'])}</td>
            <td>to</td><td>{$dateInput('to', $flt['to'])}</td></tr></table>
            <div class='cctc-sdv-row'><button class='btn btn-primaryrc btn-xs' type='submit' onclick='this.form.pg.value=0'>Apply filters</button>
            <a class='btn btn-link btn-xs' href='" . h($url(['tab' => 'history'])) . "'>Reset</a></div>
            <div class='cctc-sdv-pager'>$prev $next <span id='cctc-sdv-paging'>$from to $to of $total</span>
            <label>Page size <select name='size' onchange='this.form.pg.value=0; this.form.submit()'>$sizes</select></label>
            <label>Order <select name='dir' onchange='this.form.submit()'><option value='desc' {$dirSel('desc')}>Newest first</option><option value='asc' {$dirSel('asc')}>Oldest first</option></select></label></div>
          </form>";

    if (empty($rows)) {
        $filtered = $flt['instrument'] !== '' || $flt['field'] !== '' || $flt['user'] !== '' || $flt['requirement'] !== '' || $flt['from'] || $flt['to'];
        echo "<p>" . ($filtered ? 'No SDV plan changes match these filters.' : 'The SDV plan has not been changed yet.') . "</p>";
    } else {
        echo "<table class='cctc-sdv-table' id='cctc-sdv-plan-history' style='max-width: 1000px'>
              <tr><th>When</th><th>User</th><th>Form</th><th>Field</th><th>Change</th></tr>";
        foreach ($rows as $a) {
            $detail = json_decode((string)$a['detail'], true);
            $wholeForm = is_array($detail) && !empty($detail['whole_form']) ? ' <small>(whole form)</small>' : '';
            echo "<tr><td>" . h(SdvService::formatTs($a['ts'])) . "</td><td>" . h($a['username']) . "</td>
                  <td>" . h($dash->planChangeForm($a)) . "</td><td>" . h($a['field_name']) . "</td>
                  <td>" . h(ucfirst((string)$a['old_status'])) . " → " . h(ucfirst((string)$a['new_status'])) . "$wholeForm</td></tr>";
        }
        echo "</table>";
    }
    return;
}

// ---- plan tab ------------------------------------------------------------------------------------

$canEdit = $roles->canEditPlan();
$regex = $settings->flagRegex();
$ignore = $settings->ignoreTag();

echo "<p style='max-width: 900px'>The SDV plan sets which fields need Source Data Verification. By default, a field <b>requires SDV</b> when its
      action tags match <code>" . h(trim($regex, '/')) . "</code>"
    . ($ignore !== '' ? " and is <b>excluded</b> when it has <code>" . h($ignore) . "</code>" : '')
    . ". Other fields are <b>optional</b>: monitors may verify them" . ($settings->monitorsOnlyRequired() ? ' (disabled by the project settings)' : '')
    . " but they don't stop a form being marked SDV complete.</p>";
echo $canEdit
    ? "<p style='max-width: 900px'>As a monitor you can change a field's requirement below, or set every field on a form at once. The change applies on <b>all records</b>
       and is recorded in the project Logging. When a field becomes required, forms already marked SDV complete in which it is not
       verified are set to <b>Re-verification required</b>.</p>"
    : "<p id='cctc-sdv-plan-readonly'><i>Only monitors can change the SDV plan.</i></p>";

$sections = '';
$totalRequired = 0;
foreach ($proj->forms as $instrument => $info) {
    $fields = $plan->forInstrument($instrument);
    if (empty($fields)) continue;
    $required = count(array_filter($fields, fn($f) => $f['requirement'] === SdvPlan::REQUIRED));
    $totalRequired += $required;

    $sections .= "<details class='cctc-sdv-plan-form' style='margin: 6px 0; max-width: 1000px' " . ($required ? 'open' : '') . ">
        <summary><b>" . h(strip_tags($info['menu'])) . "</b> <small>(" . h($instrument) . ") - <span class='cctc-sdv-plan-count'>$required</span> of " . count($fields) . " field(s) require SDV</small></summary>";
    if ($canEdit) {
        $sections .= "<div class='cctc-sdv-plan-bulk'><label>Set all fields on this form to
            <select class='cctc-sdv-plan-form-select' data-instrument='" . h($instrument) . "' aria-label='SDV requirement for all fields on " . h($instrument) . "'>
            <option value=''>- choose -</option><option value='default'>Default (from action tags)</option>";
        foreach (SdvPlan::VALUES as $v) $sections .= "<option value='$v'>" . ucfirst($v) . "</option>";
        $sections .= "</select></label></div>";
    }
    $sections .= "<table class='cctc-sdv-table' data-instrument='" . h($instrument) . "'><tr>
            <th style='width: 22%'>Variable</th><th>Label</th><th style='width: 18%'>Matching action tags</th>
            <th style='width: 10%'>Default</th><th style='width: 17%'>SDV requirement</th></tr>";
    foreach ($fields as $field => $f) {
        $control = h(ucfirst($f['requirement'])) . ($f['override'] ? ' <small>(set on plan)</small>' : '');
        if ($canEdit) {
            $control = "<select class='cctc-sdv-plan-select' data-field='" . h($field) . "' data-current='" . h($f['requirement']) . "' aria-label='SDV requirement for " . h($field) . "'>";
            foreach (SdvPlan::VALUES as $v) {
                $sel = $v === $f['requirement'] ? 'selected' : '';
                $control .= "<option value='$v' $sel>" . ucfirst($v) . ($v === $f['default'] ? ' (default)' : '') . "</option>";
            }
            $control .= "</select>";
        }
        $sections .= "<tr data-field='" . h($field) . "'><td>" . h($field) . "</td><td>" . h($f['label']) . "</td>
            <td>" . h(implode(', ', $f['tags'])) . "</td><td>" . h(ucfirst($f['default'])) . "</td><td>$control</td></tr>";
    }
    $sections .= "</table></details>";
}

if ($totalRequired === 0) {
    echo "<div class='yellow' style='max-width: 900px'>No fields currently require SDV. Add the action tag to fields in the Online Designer,
          or set fields to Required below.</div>";
}
echo "<div id='cctc-sdv-plan-message' style='display:none; max-width: 900px'></div>";
echo $sections;

if ($canEdit) {
    $module->initializeJavascriptModuleObject();
    $jsObj = $module->getJavascriptModuleObjectName();
    ?>
    <script>
    (function () {
        var module = <?= $jsObj ?>;
        var msg = document.getElementById('cctc-sdv-plan-message');
        function show(text, isError) {
            msg.textContent = text;
            msg.className = isError ? 'red' : 'darkgreen';
            msg.style.display = 'block';
        }
        function reverifiedText(n) {
            return n ? ' ' + n + ' form' + (n === 1 ? '' : 's') + ' marked SDV complete now ' + (n === 1 ? 'needs' : 'need') + ' re-verification.' : '';
        }
        var REVERIFY_WARNING = '\n\nForms already marked SDV complete in which a newly required field is not verified will be set to Re-verification required.';
        // keep the "x of y field(s) require SDV" count of a form in step with its dropdowns
        function recount(table) {
            var n = table.querySelectorAll('select.cctc-sdv-plan-select').length ? 0 : null;
            table.querySelectorAll('select.cctc-sdv-plan-select').forEach(function (s) { if (s.value === 'required') n++; });
            var count = table.closest('details').querySelector('.cctc-sdv-plan-count');
            if (count && n !== null) count.textContent = n;
        }
        document.querySelectorAll('select.cctc-sdv-plan-select').forEach(function (sel) {
            sel.addEventListener('change', function () {
                var field = sel.getAttribute('data-field');
                var previous = sel.getAttribute('data-current');
                if (!confirm('Change the SDV requirement of "' + field + '" to "' + sel.value + '" for this field on ALL records?'
                        + (sel.value === 'required' ? REVERIFY_WARNING : ''))) {
                    sel.value = previous;
                    return;
                }
                sel.disabled = true;
                module.ajax('setPlan', { field: field, requirement: sel.value }).then(function (resp) {
                    sel.disabled = false;
                    if (!resp || !resp.ok) {
                        sel.value = previous;
                        show((resp && resp.error) || 'The change could not be saved.', true);
                        return;
                    }
                    sel.setAttribute('data-current', resp.field.requirement);
                    sel.value = resp.field.requirement;
                    recount(sel.closest('table'));
                    show('SDV requirement of ' + field + ' set to ' + resp.field.requirement + '.' + reverifiedText(resp.reverified), false);
                }).catch(function (err) {
                    sel.disabled = false;
                    sel.value = previous;
                    show('The change could not be saved: ' + err, true);
                });
            });
        });
        document.querySelectorAll('select.cctc-sdv-plan-form-select').forEach(function (sel) {
            sel.addEventListener('change', function () {
                var instrument = sel.getAttribute('data-instrument');
                var requirement = sel.value;
                if (!requirement) return;
                var table = document.querySelector('table.cctc-sdv-table[data-instrument="' + instrument + '"]');
                var n = table.querySelectorAll('select.cctc-sdv-plan-select').length;
                var label = requirement === 'default' ? 'their default (from action tags)' : '"' + requirement + '"';
                if (!confirm('Set the SDV requirement of all ' + n + ' field(s) on "' + instrument + '" to ' + label + ' on ALL records?'
                        + (requirement === 'required' || requirement === 'default' ? REVERIFY_WARNING : ''))) {
                    sel.value = '';
                    return;
                }
                sel.disabled = true;
                module.ajax('setPlanForm', { instrument: instrument, requirement: requirement }).then(function (resp) {
                    sel.disabled = false;
                    sel.value = '';
                    if (!resp || !resp.ok) {
                        show((resp && resp.error) || 'The change could not be saved.', true);
                        return;
                    }
                    Object.keys(resp.fields).forEach(function (field) {
                        var fieldSel = table.querySelector('select.cctc-sdv-plan-select[data-field="' + field + '"]');
                        if (!fieldSel) return;
                        fieldSel.value = resp.fields[field].requirement;
                        fieldSel.setAttribute('data-current', resp.fields[field].requirement);
                    });
                    recount(table);
                    show('All fields on ' + instrument + ' set to ' + (requirement === 'default' ? 'their default' : requirement) + '.'
                        + reverifiedText(resp.reverified), false);
                }).catch(function (err) {
                    sel.disabled = false;
                    sel.value = '';
                    show('The change could not be saved: ' + err, true);
                });
            });
        });
    })();
    </script>
    <?php
}
