Feature: E.131.1200 - The system shall set a form marked SDV complete back to 'Re-verification required' when its data changes, according to the configured trigger: any field on the form changed, other than a field excluded from SDV; the changed field requires SDV; the changed field has been queried before; the changed field has been queried before or requires SDV; or never (a changed verified field still loses its verification). The trigger 'the changed field had been verified' is tested in E.131.700.

  As a REDCap administrator
  I want to choose which data changes send a completed form back for re-verification
  So that monitors re-check exactly the changes the monitoring plan cares about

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
    Given I create a new project named "E.131.1200" by clicking on "New Project" in the menu bar, selecting "Practice / Just for fun" from the dropdown, choosing file "fixtures/cdisc_files/ProjectTypes/RepeatingEvents_DoubleArm_withDAGs.xml", and clicking the "Create Project" button
    And I click on the second link labeled "Manage"
    When I click on the button labeled "Enable a module"
    And I click on the button labeled "Enable" in the row labeled "Source Data Verification - v1.0.0"
    Then I should see "Source Data Verification - v1.0.0"

    # Test_Admin is the monitor here, so that one user can carry out SDV, change the form's data and change the
    # trigger. The Monitor role gets edit rights to Text Validation, and the module settings keep the form editable.
    Given I click on the link labeled "User Rights"
    When I enter "Test_Admin" into the field with the placeholder text of "Assign new user to role"
    And I click on the button labeled "Assign to role"
    And I select "Monitor" on the dropdown field labeled "Select Role" on the role selector dropdown
    When I click on the button labeled "Assign"
    Then I should see "Admin User" within the "Monitor" row of the column labeled "Username" of the User Rights table
    When I click on the link labeled "Monitor"
    Then I should see "Editing existing user role"
    And I click on the radio in the column labeled "View & Edit" and the row labeled "Text Validation"
    And I click on the button labeled "Save Changes"
    Then I should see "successfully edited"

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
    And I select "any field on the form changed" on the dropdown field labeled "A form marked 'SDV complete' is set back"
    And I check the checkbox labeled "Do not hide the form's Save and Cancel buttons from monitors and data managers"
    And I check the checkbox labeled "Do not make form fields read-only for monitors and data managers"
    When I click on the button labeled "Save"
    Then I should see "Source Data Verification - v1.0.0"
    And I logout

  Scenario: E.131.1200 - Trigger 'any field on the form changed'
    Given I login to REDCap with the user "Test_Admin"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1200"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    When I click on the button labeled "Verify all required fields"
    Then I should see the SDV message "2 fields verified."
    When I click on the button labeled "Mark SDV complete"
    Then I should see the SDV form status "SDV complete"

    # VERIFY - a change to a field excluded from SDV leaves the form complete when the form is saved
    When I clear field and enter "7" into the input field labeled "CRF Versioning"
    And I select the submit option labeled "Save & Stay" on the Data Collection Instrument
    Then I should see "successfully edited."
    And I should see the SDV form status "SDV complete"

    # VERIFY - and when the change comes from a data import and is checked by the dashboard's sync
    Given I click on the link labeled "Data Import Tool"
    And I upload a "csv" format file located at "fixtures/import_files/E.131.1200 - Excluded field changed by import.csv", by clicking the button near "Select your CSV data file" to browse for the file, and clicking the button labeled "Upload File" to upload the file
    And I click on the button labeled "Import Data"
    Then I should see "Import Successful!"
    When I click on the link labeled "SDV Dashboard"
    And I click on the button labeled "Sync now"
    Then I should see "Sync complete"
    And I should see the SDV dashboard status "SDV complete" for the record "1-1" event "Event 2" form "Text Validation" instance 1
    When I open the form from the SDV dashboard for the record "1-1" event "Event 2" form "Text Validation" instance 1
    Then I should see the SDV form status "SDV complete"

    # VERIFY - a change to a field that is neither required nor verified sends the form back
    When I select "Requires verification" on the dropdown field labeled "Monitoring Status"
    And I select the submit option labeled "Save & Stay" on the Data Collection Instrument
    Then I should see "successfully edited."
    And I should see the SDV form status "Re-verification required"

    # complete the form again, this time with the optional Monitoring Status field verified as well
    When I click on the SDV button labeled "Verify" for the field "text_validation_monstat"
    Then I should see the SDV badge "SDV verified" for the field "text_validation_monstat"
    When I click on the button labeled "Mark SDV complete"
    Then I should see the SDV form status "SDV complete"
    And I logout

  Scenario: E.131.1200 - Trigger 'the changed field requires SDV'
    Given I login to REDCap with the user "Test_Admin"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1200"
    And I click on the second link labeled "Manage"
    And I click on the button labeled "Configure"
    And I select "the changed field requires SDV" on the dropdown field labeled "A form marked 'SDV complete' is set back"
    When I click on the button labeled "Save"
    Then I should see "Source Data Verification - v1.0.0"
    When I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see the SDV form status "SDV complete"

    # VERIFY - a change to a verified field that does not require SDV leaves the form complete (but loses its verification)
    When I select "Not required" on the dropdown field labeled "Monitoring Status"
    And I select the submit option labeled "Save & Stay" on the Data Collection Instrument
    Then I should see "successfully edited."
    And I should see the SDV form status "SDV complete"
    And I should see the SDV badge "Changed since SDV" for the field "text_validation_monstat"
    And I should NOT see the SDV badge "SDV verified" for the field "text_validation_monstat"

    # VERIFY - a change to a field that requires SDV sends the form back
    When I clear field and enter "Name Changed Once" into the input field labeled "Name"
    And I select the submit option labeled "Save & Stay" on the Data Collection Instrument
    Then I should see "successfully edited."
    And I should see the SDV form status "Re-verification required"

    # re-verify, and query Email (raising a query removes its verification), then complete the form again
    When I click on the SDV button labeled "Re-verify" for the field "ptname_v2"
    Then I should see the SDV badge "SDV verified" for the field "ptname_v2"
    When I click on the SDV button labeled "Re-verify" for the field "text_validation_monstat"
    Then I should see the SDV badge "SDV verified" for the field "text_validation_monstat"
    And I should see the SDV badge "SDV verified" for the field "email_v2"
    When I click on the SDV button labeled "Raise query" for the field "email_v2"
    And I enter "Please confirm the email against the source" as the SDV query for the field "email_v2"
    And I click on the SDV button labeled "Raise query" for the field "email_v2"
    Then I should see the SDV message "Query raised."
    And I should NOT see the SDV badge "SDV verified" for the field "email_v2"
    When I click on the SDV query button labeled "Close query" for the field "email_v2"
    Then I should see the SDV message "Query closed."
    When I click on the SDV button labeled "Verify" for the field "email_v2"
    Then I should see the SDV badge "SDV verified" for the field "email_v2"
    When I click on the button labeled "Mark SDV complete"
    Then I should see the SDV form status "SDV complete"
    And I logout

  Scenario: E.131.1200 - Trigger 'the changed field has been queried before'
    Given I login to REDCap with the user "Test_Admin"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1200"
    And I click on the second link labeled "Manage"
    And I click on the button labeled "Configure"
    And I select "the changed field has been queried before" on the dropdown field labeled "A form marked 'SDV complete' is set back"
    When I click on the button labeled "Save"
    Then I should see "Source Data Verification - v1.0.0"
    When I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see the SDV form status "SDV complete"

    # VERIFY - a change to a field never queried leaves the form complete, even when it requires SDV
    When I clear field and enter "Name Changed Twice" into the input field labeled "Name"
    And I select the submit option labeled "Save & Stay" on the Data Collection Instrument
    Then I should see "successfully edited."
    And I should see the SDV form status "SDV complete"
    And I should see the SDV badge "Changed since SDV" for the field "ptname_v2"
    And I should NOT see the SDV badge "SDV verified" for the field "ptname_v2"

    # VERIFY - a change to a field that has been queried before sends the form back
    When I clear field and enter "queried@example.org" into the input field labeled "Email"
    And I select the submit option labeled "Save & Stay" on the Data Collection Instrument
    Then I should see "successfully edited."
    And I should see the SDV form status "Re-verification required"

    When I click on the SDV button labeled "Re-verify" for the field "ptname_v2"
    Then I should see the SDV badge "SDV verified" for the field "ptname_v2"
    When I click on the SDV button labeled "Re-verify" for the field "email_v2"
    Then I should see the SDV badge "SDV verified" for the field "email_v2"
    When I click on the button labeled "Mark SDV complete"
    Then I should see the SDV form status "SDV complete"
    And I logout

  Scenario: E.131.1200 - Trigger 'the changed field has been queried before or requires SDV'
    Given I login to REDCap with the user "Test_Admin"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1200"
    And I click on the second link labeled "Manage"
    And I click on the button labeled "Configure"
    And I select "the changed field has been queried before or requires SDV" on the dropdown field labeled "A form marked 'SDV complete' is set back"
    When I click on the button labeled "Save"
    Then I should see "Source Data Verification - v1.0.0"
    When I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see the SDV form status "SDV complete"

    # VERIFY - a change to a field that neither requires SDV nor has been queried leaves the form complete
    When I select "Verified" on the dropdown field labeled "Monitoring Status"
    And I select the submit option labeled "Save & Stay" on the Data Collection Instrument
    Then I should see "successfully edited."
    And I should see the SDV form status "SDV complete"

    # VERIFY - a change to a field that requires SDV sends the form back
    When I clear field and enter "Name Changed Three Times" into the input field labeled "Name"
    And I select the submit option labeled "Save & Stay" on the Data Collection Instrument
    Then I should see "successfully edited."
    And I should see the SDV form status "Re-verification required"

    When I click on the SDV button labeled "Re-verify" for the field "ptname_v2"
    Then I should see the SDV badge "SDV verified" for the field "ptname_v2"
    When I click on the button labeled "Mark SDV complete"
    Then I should see the SDV form status "SDV complete"
    And I logout

  Scenario: E.131.1200 - Trigger 'never'
    Given I login to REDCap with the user "Test_Admin"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1200"
    And I click on the second link labeled "Manage"
    And I click on the button labeled "Configure"
    And I select "never (verified fields still lose their tick)" on the dropdown field labeled "A form marked 'SDV complete' is set back"
    When I click on the button labeled "Save"
    Then I should see "Source Data Verification - v1.0.0"
    When I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see the SDV form status "SDV complete"

    # VERIFY - a change to a verified field that requires SDV leaves the form complete, but the field loses its verification
    When I clear field and enter "Name Changed Four Times" into the input field labeled "Name"
    And I select the submit option labeled "Save & Stay" on the Data Collection Instrument
    Then I should see "successfully edited."
    And I should see the SDV form status "SDV complete"
    And I should see the SDV badge "Changed since SDV" for the field "ptname_v2"
    And I should NOT see the SDV badge "SDV verified" for the field "ptname_v2"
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
