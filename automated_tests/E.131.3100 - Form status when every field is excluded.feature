Feature: E.131.3100 - The system shall let an administrator choose that, when a plan change sets every field on a form to Excluded, forms of it on which SDV has started and that have no open queries are set to 'SDV not required' with a recorded reason, and that they return to their previous status when a later plan change makes a field on the form need SDV again.

  As a monitor
  I want forms whose fields are all excluded from SDV to be marked SDV not required for me
  So that I don't have to mark each form by hand when the monitoring plan drops a form from SDV

  Scenario: Enable external Module from Control Center
    Given I login to REDCap with the user "Test_Admin"
    When I click on the link labeled "Control Center"
    And I click on the link labeled "Manage"
    Then I should see "External Modules - Module Manager"
    And I click on the button labeled "Disable"
    Then I should see "Disable module?"
    When I click on the button labeled "Disable module"
    Then I should NOT see "Source Data Verification - v1.0.0"
    When I click on the button labeled "Enable a module"
    And I wait for 2 seconds
    And I click on the button labeled "Enable" in the row labeled "Source Data Verification"
    And I wait for 1 second
    And I click on the button labeled "Enable"
    Then I should see "Source Data Verification - v1.0.0"

  Scenario: Set up the project
    Given I create a new project named "E.131.3100" by clicking on "New Project" in the menu bar, selecting "Practice / Just for fun" from the dropdown, choosing file "fixtures/cdisc_files/ProjectTypes/RepeatingEvents_DoubleArm_withDAGs.xml", and clicking the "Create Project" button
    And I click on the second link labeled "Manage"
    When I click on the button labeled "Enable a module"
    And I click on the button labeled "Enable" in the row labeled "Source Data Verification - v1.0.0"
    Then I should see "Source Data Verification - v1.0.0"

    Given I click on the link labeled "User Rights"
    When I enter "Test_User1" into the field with the placeholder text of "Assign new user to role"
    And I click on the button labeled "Assign to role"
    And I select "DataEntryPI" on the dropdown field labeled "Select Role" on the role selector dropdown
    When I click on the button labeled "Assign"
    Then I should see "Test User1" within the "DataEntryPI" row of the column labeled "Username" of the User Rights table
    When I enter "Test_User4" into the field with the placeholder text of "Assign new user to role"
    And I click on the button labeled "Assign to role"
    And I select "Monitor" on the dropdown field labeled "Select Role" on the role selector dropdown
    When I click on the button labeled "Assign"
    Then I should see "Test User4" within the "Monitor" row of the column labeled "Username" of the User Rights table

    Given I click on the link labeled "Data Import Tool"
    And I upload a "csv" format file located at "fixtures/import_files/RepeatingEvents_DoubleArm_withDAGs.csv", by clicking the button near "Select your CSV data file" to browse for the file, and clicking the button labeled "Upload File" to upload the file
    And I click on the button labeled "Import Data"
    Then I should see "Import Successful!"

    Given I click on the second link labeled "Manage"
    And I click on the button labeled "Configure"
    And I select "Monitor" on the dropdown field labeled "1. Monitor role(s)"
    And I select "DataEntryPI" on the dropdown field labeled "1. Data entry role(s)"
    And I enter "@ENDPOINT-\w+" into the input field labeled "Regex matching the action tags of fields that require SDV"
    And I enter "@NOTMONITORED" into the input field labeled "Action tag that excludes a field from SDV entirely"
    And I select "the changed field had been verified (recommended)" on the dropdown field labeled "A form marked 'SDV complete' is set back"
    And I select "set forms that are still open to 'SDV not required' (forms with open queries are left open)" on the dropdown field labeled "When a plan change sets every field on a form to Excluded"
    When I click on the button labeled "Save"
    Then I should see "Source Data Verification - v1.0.0"
    And I logout

  Scenario: E.131.3100 - Every field on a form is set to excluded: forms where SDV has started are set to SDV not required
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.3100"

    # a form marked SDV complete, then sent back for re-verification by a plan change
    And I click on the link labeled "SDV Dashboard"
    When I open the form from the SDV dashboard for the record "1-1" event "Event 2 (Arm 1: Arm 1)" form "Text Validation" instance 1
    And I click on the button labeled "Verify all required fields"
    Then I should see the SDV message "2 fields verified."
    When I click on the button labeled "Mark SDV complete"
    Then I should see the SDV form status "SDV complete"
    When I click on the link labeled "SDV Plan"
    And I select the SDV plan requirement "Required" for all fields on the form "text_validation"
    Then I should see the SDV plan message "1 form marked SDV complete now needs re-verification."

    # a form marked SDV complete with every field verified
    When I click on the link labeled "SDV Dashboard"
    And I open the form from the SDV dashboard for the record "1-1" event "Event 1 (Arm 1: Arm 1)" form "Text Validation" instance 2
    And I click on the button labeled "Verify all required fields"
    Then I should see the SDV message "4 fields verified."
    When I click on the button labeled "Mark SDV complete"
    Then I should see the SDV form status "SDV complete"

    # a form in progress with an open query
    When I click on the link labeled "SDV Dashboard"
    And I open the form from the SDV dashboard for the record "1-1" event "Event 1 (Arm 1: Arm 1)" form "Text Validation" instance 1
    And I click on the SDV button labeled "Raise query" for the field "email_v2"
    And I enter "Email does not match the source document" as the SDV query for the field "email_v2"
    And I click on the SDV button labeled "Raise query" for the field "email_v2"
    Then I should see the SDV message "Query raised."
    And I should see the SDV form status "SDV in progress"

    # VERIFY - excluding every field sets the form waiting for re-verification to SDV not required, and leaves the
    # form with an open query and the complete form as they are
    When I click on the link labeled "SDV Plan"
    And I select the SDV plan requirement "Excluded" for all fields on the form "text_validation"
    Then I should see the SDV plan message "All fields on text_validation set to excluded."
    And I should see the SDV plan message "1 form set to SDV not required."
    And I should see the SDV plan message "Every field on the form is excluded, but 1 form is still open."
    And I should see the SDV plan open-forms count 1 for the form "text_validation"
    When I click on the link labeled "SDV Dashboard"
    Then I should see the SDV dashboard status "SDV not required" for the record "1-1" event "Event 2 (Arm 1: Arm 1)" form "Text Validation" instance 1
    And I should see the SDV dashboard status "SDV in progress" for the record "1-1" event "Event 1 (Arm 1: Arm 1)" form "Text Validation" instance 1
    And I should see the SDV dashboard status "SDV complete" for the record "1-1" event "Event 1 (Arm 1: Arm 1)" form "Text Validation" instance 2

    # VERIFY - the form set to SDV not required shows the reason, and its history names the monitor who changed the plan
    When I open the form from the SDV dashboard for the record "1-1" event "Event 2 (Arm 1: Arm 1)" form "Text Validation" instance 1
    Then I should see the SDV form status "SDV not required"
    And I should see "Reason: SDV plan changed: every field on this form is excluded from SDV"
    When I click on the button labeled "Show history"
    Then I should see the following rows at the top of the SDV history:
      | User       | Action                       | Status                  | Detail                                                                                          |
      | test_user4 | Form marked SDV not required | reverify → not_required | reason: SDV plan changed: every field on this form is excluded from SDV; source: SDV plan changed |
      | test_user4 | Re-verification required     | complete → reverify     | changed fields: text_validation_crfver, text_validation_monstat; trigger: plan changed; source: SDV plan changed |

    # VERIFY - the query on the form left open is still open
    When I click on the link labeled "SDV Dashboard"
    And I open the form from the SDV dashboard for the record "1-1" event "Event 1 (Arm 1: Arm 1)" form "Text Validation" instance 1
    Then I should see the SDV form status "SDV in progress"
    And I should see "Active queries: 1"
    And I logout

  Scenario: E.131.3100 - Fields are excluded one at a time: forms are set to SDV not required when the last one is excluded
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.3100"

    And I click on the link labeled "SDV Dashboard"
    When I open the form from the SDV dashboard for the record "1-1" event "Event 2 (Arm 1: Arm 1)" form "Data Types" instance 1
    And I click on the SDV button labeled "Verify" for the field "ptname"
    Then I should see the SDV form status "SDV in progress"

    # VERIFY - every field optional: no field requires SDV, but the form is not set to SDV not required
    When I click on the link labeled "SDV Plan"
    And I select the SDV plan requirement "Optional" for all fields on the form "data_types"
    Then I should see the SDV plan message "All fields on data_types set to optional."
    And I should NOT see the SDV plan open-forms count for the form "data_types"
    When I click on the link labeled "SDV Dashboard"
    Then I should see the SDV dashboard status "SDV in progress" for the record "1-1" event "Event 2 (Arm 1: Arm 1)" form "Data Types" instance 1

    # VERIFY - the form is set to SDV not required only when its last field is excluded
    When I click on the link labeled "SDV Plan"
    And I select the SDV plan requirement "excluded" for the field "data_types_crfver"
    And I select the SDV plan requirement "excluded" for the field "ptname"
    And I select the SDV plan requirement "excluded" for the field "notesbox"
    And I select the SDV plan requirement "excluded" for the field "multiple_dropdown_auto"
    And I select the SDV plan requirement "excluded" for the field "radio_button_manual"
    And I select the SDV plan requirement "excluded" for the field "checkbox"
    And I select the SDV plan requirement "excluded" for the field "file_upload"
    Then I should see the SDV plan message "SDV requirement of file_upload set to excluded."
    When I click on the link labeled "SDV Dashboard"
    Then I should see the SDV dashboard status "SDV in progress" for the record "1-1" event "Event 2 (Arm 1: Arm 1)" form "Data Types" instance 1
    When I click on the link labeled "SDV Plan"
    And I select the SDV plan requirement "excluded" for the field "data_types_monstat"
    Then I should see the SDV plan message "SDV requirement of data_types_monstat set to excluded. 1 form set to SDV not required."
    When I click on the link labeled "SDV Dashboard"
    Then I should see the SDV dashboard status "SDV not required" for the record "1-1" event "Event 2 (Arm 1: Arm 1)" form "Data Types" instance 1
    And I logout

    # VERIFY - the automatic change is recorded in the project Logging
    # the monitor role has no Logging rights, so check as an admin
    Given I login to REDCap with the user "Test_Admin"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.3100"
    And I click on the link labeled "Logging"
    Then I should see "SDV: form marked SDV not required"
    And I should see "SDV plan changed: every field on this form is excluded from SDV"
    And I logout

  Scenario: E.131.3100 - A field on the form needs SDV again: forms set to SDV not required automatically get their previous status back
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.3100"

    # a form set to SDV not required automatically, then reopened and marked SDV not required by the monitor
    And I click on the link labeled "SDV Dashboard"
    When I open the form from the SDV dashboard for the record "1-1" event "Event 2 (Arm 1: Arm 1)" form "Data Types" instance 1
    And I click on the button labeled "Reopen SDV"
    And I enter "Checking the form before deciding" as the SDV reason
    And I click on the button labeled "Confirm reopen"
    Then I should see the SDV form status "SDV in progress"
    When I click on the button labeled "Mark SDV not required"
    And I enter "Not needed at this visit per monitoring plan" as the SDV reason
    And I click on the button labeled "Confirm not required"
    Then I should see the SDV form status "SDV not required"

    # VERIFY - setting the fields back to their default restores the status the form had before the automatic change
    When I click on the link labeled "SDV Plan"
    And I select the SDV plan requirement "Default (from action tags)" for all fields on the form "text_validation"
    Then I should see the SDV plan message "All fields on text_validation set to their default."
    And I should see the SDV plan message "1 form restored to its previous SDV status."
    And I should NOT see the SDV plan open-forms count for the form "text_validation"
    When I click on the link labeled "SDV Dashboard"
    Then I should see the SDV dashboard status "Re-verification required" for the record "1-1" event "Event 2 (Arm 1: Arm 1)" form "Text Validation" instance 1
    And I should see the SDV dashboard status "SDV in progress" for the record "1-1" event "Event 1 (Arm 1: Arm 1)" form "Text Validation" instance 1
    And I should see the SDV dashboard status "SDV complete" for the record "1-1" event "Event 1 (Arm 1: Arm 1)" form "Text Validation" instance 2
    When I open the form from the SDV dashboard for the record "1-1" event "Event 2 (Arm 1: Arm 1)" form "Text Validation" instance 1
    Then I should see the SDV form status "Re-verification required"
    And I should see "Reason: SDV plan changed: a field on this form needs SDV again"
    When I click on the button labeled "Show history"
    Then I should see the following rows at the top of the SDV history:
      | User       | Action                       | Status                  | Detail |
      | test_user4 | Form status restored         | not_required → reverify | reason: SDV plan changed: a field on this form needs SDV again; source: SDV plan changed |

    # VERIFY - a form the monitor marked SDV not required by hand keeps that status and reason
    When I click on the link labeled "SDV Plan"
    And I select the SDV plan requirement "Default (from action tags)" for all fields on the form "data_types"
    Then I should see the SDV plan message "All fields on data_types set to their default."
    When I click on the link labeled "SDV Dashboard"
    Then I should see the SDV dashboard status "SDV not required" for the record "1-1" event "Event 2 (Arm 1: Arm 1)" form "Data Types" instance 1
    When I open the form from the SDV dashboard for the record "1-1" event "Event 2 (Arm 1: Arm 1)" form "Data Types" instance 1
    Then I should see "Reason: Not needed at this visit per monitoring plan"
    And I logout

    # VERIFY - the restore is recorded in the project Logging
    Given I login to REDCap with the user "Test_Admin"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.3100"
    And I click on the link labeled "Logging"
    Then I should see "SDV: form status restored"
    And I logout

  Scenario: E.131.100 - Disable external module
    # Disabling the module in a project, and its Logging entries, are tested in E.131.100
    Given I login to REDCap with the user "Test_Admin"
    When I click on the link labeled "Control Center"
    And I click on the link labeled "Manage"
    Then I should see "Source Data Verification - v1.0.0"
    When I click on the button labeled "Disable"
    Then I should see "Disable module?"
    When I click on the button labeled "Disable module"
    Then I should NOT see "Source Data Verification - v1.0.0"
    And I logout

    # Verify no exceptions are thrown in the system
    Given I open Email
    Then I should NOT see an email with subject "REDCap External Module Hook Exception - source_data_verification"
