Feature: E.131.1400 - The system shall let monitors set every field on a form to one SDV requirement (required, optional, excluded, or back to the default from the action tags) from the SDV plan page, for all records, leaving fields with the ignore action tag as they are when the form is set to required or optional; a form marked SDV complete in which a newly required field is not verified shall be set to 'Re-verification required'; when every field on a form is excluded, the SDV plan page shall show how many forms of it are still open.

  As a monitor
  I want to change the SDV requirement of a whole form in one step
  So that the SDV plan follows the monitoring plan without changing each field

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
    Given I create a new project named "E.131.1400" by clicking on "New Project" in the menu bar, selecting "Practice / Just for fun" from the dropdown, choosing file "fixtures/cdisc_files/ProjectTypes/RepeatingEvents_DoubleArm_withDAGs.xml", and clicking the "Create Project" button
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
    When I click on the button labeled "Save"
    Then I should see "Source Data Verification - v1.0.0"
    And I logout

  Scenario: E.131.1400 - Every field on a form is set to one SDV requirement, then back to the default
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1400"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see "Required fields verified: 0 / 2"
    When I click on the button labeled "Verify all required fields"
    Then I should see the SDV message "2 fields verified."
    When I click on the button labeled "Mark SDV complete"
    Then I should see the SDV form status "SDV complete"

    # VERIFY - setting every field to required sends the completed form back for re-verification, and leaves the field
    # with the ignore action tag (text_validation_crfver) excluded
    When I click on the link labeled "SDV Plan"
    And I select the SDV plan requirement "Required" for all fields on the form "text_validation"
    Then I should see the SDV plan message "All fields on text_validation set to required."
    And I should see the SDV plan message "Left unchanged because of the ignore action tag: text_validation_crfver."
    And I should see the SDV plan message "1 form marked SDV complete now needs re-verification."
    When I click on the link labeled "SDV Dashboard"
    Then I should see the SDV dashboard status "Re-verification required" for the record "1-1" event "Event 2" form "Text Validation" instance 1
    When I open the form from the SDV dashboard for the record "1-1" event "Event 2" form "Text Validation" instance 1
    Then I should see the SDV form status "Re-verification required"
    And I should see "Required fields verified: 2 / 3"
    And I should see the SDV badge "SDV required" for the field "text_validation_monstat"
    And I should see the SDV badge "Excluded from SDV" for the field "text_validation_crfver"

    # VERIFY - a field with the ignore action tag can still be set to required on its own
    When I click on the link labeled "SDV Plan"
    And I select the SDV plan requirement "required" for the field "text_validation_crfver"
    Then I should see the SDV plan message "SDV requirement of text_validation_crfver set to required."

    # VERIFY - setting every field to excluded removes them all from SDV
    When I click on the link labeled "SDV Plan"
    And I select the SDV plan requirement "Excluded" for all fields on the form "text_validation"
    Then I should see the SDV plan message "All fields on text_validation set to excluded."
    # excluding fields does not change the form's status: it is still waiting for re-verification
    When I click on the link labeled "SDV Dashboard"
    Then I should see the SDV dashboard status "Re-verification required" for the record "1-1" event "Event 2" form "Text Validation" instance 1
    When I open the form from the SDV dashboard for the record "1-1" event "Event 2" form "Text Validation" instance 1
    Then I should see "Required fields verified: 0 / 0"
    And I should see the SDV badge "Excluded from SDV" for the field "ptname_v2"

    # VERIFY - the SDV plan page counts the forms still open on a form whose fields are all excluded
    When I click on the link labeled "SDV Plan"
    Then I should see the SDV plan open-forms count 1 for the form "text_validation"
    # one field that can be verified again: the form is no longer counted
    When I select the SDV plan requirement "optional" for the field "ptname_v2"
    Then I should see the SDV plan message "SDV requirement of ptname_v2 set to optional."
    And I should NOT see the SDV plan open-forms count for the form "text_validation"
    When I select the SDV plan requirement "excluded" for the field "ptname_v2"
    Then I should see the SDV plan open-forms count 1 for the form "text_validation"
    # every field optional: none requires SDV, but optional fields can still be verified, so the form is not counted
    When I select the SDV plan requirement "Optional" for all fields on the form "text_validation"
    Then I should see the SDV plan message "All fields on text_validation set to optional."
    And I should see the SDV plan message "Left unchanged because of the ignore action tag: text_validation_crfver."
    And I should NOT see the SDV plan open-forms count for the form "text_validation"
    When I click on the link labeled "SDV Plan"
    Then I should NOT see the SDV plan open-forms count for the form "text_validation"
    When I click on the link labeled "SDV Dashboard"
    Then I should see the SDV dashboard status "Re-verification required" for the record "1-1" event "Event 2" form "Text Validation" instance 1

    # VERIFY - going back to the default restores the requirements from the action tags
    When I click on the link labeled "SDV Plan"
    And I select the SDV plan requirement "Default (from action tags)" for all fields on the form "text_validation"
    Then I should see the SDV plan message "All fields on text_validation set to their default."
    # a plan change never marks a form complete: the monitor still has to re-verify it
    When I click on the link labeled "SDV Dashboard"
    Then I should see the SDV dashboard status "Re-verification required" for the record "1-1" event "Event 2" form "Text Validation" instance 1
    When I open the form from the SDV dashboard for the record "1-1" event "Event 2" form "Text Validation" instance 1
    Then I should see "Required fields verified: 2 / 2"
    And I should see the SDV badge "Excluded from SDV" for the field "text_validation_crfver"
    And I should NOT see the SDV badge "SDV required" for the field "text_validation_monstat"

    # VERIFY - each field change is in the SDV plan's change history
    When I click on the link labeled "SDV Plan"
    And I click on the link labeled "Change history"
    Then I should see "text_validation_monstat"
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
