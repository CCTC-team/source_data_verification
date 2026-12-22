Feature: E.131.3200 - The system shall let monitors verify, unverify and raise monitor queries on fields that have the @READONLY action tag, with the SDV controls usable and not faded, and shall keep a drop-down field with auto-complete showing its own value and choices when the SDV controls are on the form.

  As a monitor
  I want to verify every field that needs SDV, including fields that nobody may edit on the form
  So that read-only and auto-complete fields are verified like any other field and show their real values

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
    # the fixture is RepeatingEvents_DoubleArm_withDAGs with two changes: ptname_v2 (Text Validation) also has
    # @READONLY, and multiple_dropdown_auto (Data Types) is a drop-down with auto-complete
    Given I create a new project named "E.131.3200" by clicking on "New Project" in the menu bar, selecting "Practice / Just for fun" from the dropdown, choosing file "fixtures/cdisc_files/E.131.3200 - ReadOnly and autocomplete fields.xml", and clicking the "Create Project" button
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

  Scenario: E.131.3200 - Monitors verify, unverify and query a field with the @READONLY action tag
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.3200"
    And I click on the link labeled "SDV Dashboard"
    And I click on the button labeled "Sync now"
    Then I should see "Sync complete"
    When I open the form from the SDV dashboard for the record "1-1" event "Event 1 (Arm 1: Arm 1)" form "Text Validation" instance 2
    # REDCap disables a @READONLY row again 100, 1000 and 2000 ms after the form loads
    And I wait for 3 seconds

    # VERIFY - the field stays read-only, and its SDV controls are shown, enabled and not faded
    Then I should see the field "ptname_v2" made read-only by its @READONLY action tag
    And I should see the SDV badge "SDV required" for the field "ptname_v2"
    And I should see the SDV controls for the field "ptname_v2" usable and not faded

    # VERIFY - the field can be verified and unverified
    When I click on the SDV button labeled "Verify" for the field "ptname_v2"
    Then I should see the SDV badge "SDV verified" for the field "ptname_v2"
    When I click on the SDV button labeled "Unverify" for the field "ptname_v2"
    Then I should NOT see the SDV badge "SDV verified" for the field "ptname_v2"
    And I should see the SDV badge "Verify" for the field "ptname_v2"

    # VERIFY - a monitor query can be raised on the field
    When I click on the SDV button labeled "Raise query" for the field "ptname_v2"
    And I enter "Name does not match the source document" as the SDV query for the field "ptname_v2"
    And I click on the SDV button labeled "Raise query" for the field "ptname_v2"
    Then I should see the SDV badge "Query open" for the field "ptname_v2"

    # VERIFY - after a fresh load the field is still read-only and its SDV controls still usable
    When I click on the link labeled "SDV Dashboard"
    And I open the form from the SDV dashboard for the record "1-1" event "Event 1 (Arm 1: Arm 1)" form "Text Validation" instance 2
    And I wait for 3 seconds
    Then I should see the field "ptname_v2" made read-only by its @READONLY action tag
    And I should see the SDV badge "Query open" for the field "ptname_v2"
    And I should see the SDV controls for the field "ptname_v2" usable and not faded
    And I logout

  Scenario: E.131.3200 - A drop-down with auto-complete shows its own value when the SDV controls are on the form
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.3200"
    And I click on the link labeled "SDV Dashboard"
    When I open the form from the SDV dashboard for the record "1-1" event "Event 1 (Arm 1: Arm 1)" form "Data Types" instance 2

    # VERIFY - the auto-complete box shows the saved choice, not the text of the SDV plan drop-down
    Then I should see the SDV badge "SDV required" for the field "multiple_dropdown_auto"
    And I should see the auto-complete drop-down for the field "multiple_dropdown_auto" showing "DDChoice1"
    When I click on the SDV button labeled "Verify" for the field "multiple_dropdown_auto"
    Then I should see the SDV badge "SDV verified" for the field "multiple_dropdown_auto"
    And I should see the auto-complete drop-down for the field "multiple_dropdown_auto" showing "DDChoice1"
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
