Feature: E.131.1100 - The system shall allow monitors to unverify a verified field, and to re-verify or unverify a field whose value changed after verification; and shall make the data entry form read-only and hide its Save buttons for monitors and data managers (but not for data entry users) unless the module settings say otherwise.

  As a monitor
  I want to undo or repeat the verification of a field, and to review a form without changing its data
  So that the verification record matches the source and SDV never alters study data by accident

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
    Given I create a new project named "E.131.1100" by clicking on "New Project" in the menu bar, selecting "Practice / Just for fun" from the dropdown, choosing file "fixtures/cdisc_files/ProjectTypes/RepeatingEvents_DoubleArm_withDAGs.xml", and clicking the "Create Project" button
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
    When I enter "Test_User2" into the field with the placeholder text of "Assign new user to role"
    And I click on the button labeled "Assign to role"
    And I select "DataManager" on the dropdown field labeled "Select Role" on the role selector dropdown
    When I click on the button labeled "Assign"
    Then I should see "Test User2" within the "DataManager" row of the column labeled "Username" of the User Rights table
    When I enter "Test_User4" into the field with the placeholder text of "Assign new user to role"
    And I click on the button labeled "Assign to role"
    And I select "Monitor" on the dropdown field labeled "Select Role" on the role selector dropdown
    When I click on the button labeled "Assign"
    Then I should see "Test User4" within the "Monitor" row of the column labeled "Username" of the User Rights table

    # give the Monitor and DataManager roles edit rights to Text Validation, so that it is the SDV module (not the
    # user rights) that makes the form read-only and hides its Save buttons
    When I click on the link labeled "Monitor"
    Then I should see "Editing existing user role"
    And I click on the radio in the column labeled "View & Edit" and the row labeled "Text Validation"
    And I click on the button labeled "Save Changes"
    Then I should see "successfully edited"
    When I click on the link labeled "DataManager"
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
    And I select "DataManager" on the dropdown field labeled "1. Data manager role(s)"
    And I enter "@ENDPOINT-\w+" into the input field labeled "Regex matching the action tags of fields that require SDV"
    And I enter "@NOTMONITORED" into the input field labeled "Action tag that excludes a field from SDV entirely"
    And I select "the changed field had been verified (recommended)" on the dropdown field labeled "A form marked 'SDV complete' is set back"
    When I click on the button labeled "Save"
    Then I should see "Source Data Verification - v1.0.0"
    And I logout

  Scenario: E.131.1100 - Monitors unverify a field, and re-verify or unverify a field whose value changed
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1100"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    When I click on the SDV button labeled "Verify" for the field "ptname_v2"
    Then I should see the SDV badge "SDV verified" for the field "ptname_v2"
    When I click on the SDV button labeled "Verify" for the field "email_v2"
    Then I should see the SDV badge "SDV verified" for the field "email_v2"
    And I should see "Required fields verified: 2 / 2"

    # VERIFY - unverifying a verified field removes its verification
    When I click on the SDV button labeled "Unverify" for the field "email_v2"
    Then I should NOT see the SDV badge "SDV verified" for the field "email_v2"
    And I should see the SDV badge "Verify" for the field "email_v2"
    And I should see "Required fields verified: 1 / 2"
    When I click on the button labeled "Show history"
    Then I should see "Field verification removed"
    When I click on the SDV button labeled "Verify" for the field "email_v2"
    Then I should see the SDV badge "SDV verified" for the field "email_v2"
    And I logout

    Given I login to REDCap with the user "Test_User1"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1100"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    When I clear field and enter "Name Changed" into the input field labeled "Name"
    And I clear field and enter "changed@example.org" into the input field labeled "Email"
    And I select the submit option labeled "Save & Stay" on the Data Collection Instrument
    Then I should see "successfully edited."
    And I logout

    # VERIFY - a verified field whose value changed can be re-verified or unverified
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1100"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see the SDV badge "Changed since SDV" for the field "ptname_v2"
    And I should see the SDV badge "Re-verify" for the field "ptname_v2"
    And I should see the SDV badge "Unverify" for the field "ptname_v2"
    And I should see the SDV badge "Changed since SDV" for the field "email_v2"
    And I should see "Required fields verified: 0 / 2"
    When I click on the SDV button labeled "Re-verify" for the field "ptname_v2"
    Then I should see the SDV badge "SDV verified" for the field "ptname_v2"
    And I should NOT see the SDV badge "Changed since SDV" for the field "ptname_v2"
    And I should see "Required fields verified: 1 / 2"
    When I click on the SDV button labeled "Unverify" for the field "email_v2"
    Then I should NOT see the SDV badge "Changed since SDV" for the field "email_v2"
    And I should see the SDV badge "Verify" for the field "email_v2"
    And I should see "Required fields verified: 1 / 2"
    And I logout

  Scenario: E.131.1100 - By default the form is read-only with its Save buttons hidden for monitors and data managers only
    # VERIFY - monitors
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1100"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should NOT see the Save buttons on the form
    And I should see the field "ptname_v2" as read-only for SDV
    And I should see the field "text_validation_monstat" as read-only for SDV
    And I logout

    # VERIFY - data managers
    Given I login to REDCap with the user "Test_User2"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1100"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should NOT see the Save buttons on the form
    And I should see the field "ptname_v2" as read-only for SDV
    And I logout

    # VERIFY - data entry users
    Given I login to REDCap with the user "Test_User1"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1100"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see the Save buttons on the form
    And I should NOT see the field "ptname_v2" as read-only for SDV
    And I logout

  Scenario: E.131.1100 - The Save buttons and editable fields can be kept for monitors and data managers
    Given I login to REDCap with the user "Test_Admin"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1100"
    And I click on the second link labeled "Manage"
    And I click on the button labeled "Configure"
    And I check the checkbox labeled "Do not hide the form's Save and Cancel buttons from monitors and data managers"
    And I check the checkbox labeled "Do not make form fields read-only for monitors and data managers"
    When I click on the button labeled "Save"
    Then I should see "Source Data Verification - v1.0.0"
    And I logout

    # VERIFY - a monitor (whose role can edit the form) sees the Save buttons and can change and save the form
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1100"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see the Save buttons on the form
    And I should NOT see the field "ptname_v2" as read-only for SDV
    When I select "Verification in progress" on the dropdown field labeled "Monitoring Status"
    And I select the submit option labeled "Save & Stay" on the Data Collection Instrument
    Then I should see "successfully edited."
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
