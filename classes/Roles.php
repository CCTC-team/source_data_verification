<?php

namespace CCTC\SourceDataVerificationModule\Classes;

use ExternalModules\AbstractExternalModule;

/**
 * The current user's SDV role, DAG and form rights in a project. Rights are read once per request.
 */
class Roles
{
    public readonly string $username;
    public readonly bool $isSuperUser;
    public readonly bool $isMonitor;
    public readonly bool $isDataEntry;
    public readonly bool $isDataManager;
    public readonly ?int $groupId;
    private array $formRights;

    public function __construct(AbstractExternalModule $module, Settings $settings, $projectId)
    {
        $user = $module->getUser();
        $this->username = $user->getUsername();
        $this->isSuperUser = $user->isSuperUser();

        $rights = $user->getRights($projectId) ?? [];
        $roleId = isset($rights['role_id']) && $rights['role_id'] !== '' ? (int)$rights['role_id'] : null;

        $this->isMonitor = $roleId !== null && in_array($roleId, $settings->monitorRoles(), true);
        $this->isDataEntry = $roleId !== null && in_array($roleId, $settings->dataEntryRoles(), true);
        $this->isDataManager = $roleId !== null && in_array($roleId, $settings->dataManagerRoles(), true);
        $this->groupId = isset($rights['group_id']) && $rights['group_id'] !== '' ? (int)$rights['group_id'] : null;
        // getRights() returns the raw privileges row, where form rights are a "[form,1][form2,0]" string
        $this->formRights = \UserRights::convertFormRightsToArray($rights['data_entry'] ?? '');
    }

    public function hasAnyRole(): bool
    {
        return $this->isMonitor || $this->isDataEntry || $this->isDataManager;
    }

    // Form rights are either the legacy values (0 no access, 1 view & edit, 2 read-only, 3 edit survey responses) or,
    // in newer REDCap versions (e.g. 17.5.9), a bitmask from 128 (128 no access, 129 read-only, 130 view & edit,
    // +8 edit survey responses, +16 delete). UserRights::hasDataViewingRights() decodes both.
    public function canViewForm(string $instrument): bool
    {
        return $this->isSuperUser
            || !\UserRights::hasDataViewingRights($this->formRights[$instrument] ?? 0, 'no-access');
    }

    public function canEditForm(string $instrument): bool
    {
        return $this->isSuperUser
            || \UserRights::hasDataViewingRights($this->formRights[$instrument] ?? 0, 'view-edit');
    }

    public function canRespond(Settings $settings, string $instrument): bool
    {
        return ($this->isDataEntry || ($this->isDataManager && $settings->dataManagersCanRespond()))
            && $this->canEditForm($instrument);
    }

    public function canEditPlan(): bool
    {
        return $this->isMonitor || $this->isSuperUser;
    }

    // The project-wide sync changes SDV state on every site's forms, so only monitors run it
    public function canSync(): bool
    {
        return $this->isMonitor || $this->isSuperUser;
    }

    // The role whose inline-display setting applies, matching the precedence used for the UI
    public function inlineRoleType(): ?string
    {
        if ($this->isMonitor) return 'monitor';
        if ($this->isDataEntry) return 'data-entry';
        if ($this->isDataManager) return 'data-manager';
        return null;
    }
}
