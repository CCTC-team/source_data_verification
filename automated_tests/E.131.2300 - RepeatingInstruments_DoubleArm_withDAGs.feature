Feature: E.131.2300 - The system shall support Source Data Verification for projects utilizing Repeating Instruments with Double Arm configurations and DAGs.

  As a monitor
  I want SDV to work the same way whatever the project's design
  So that every study can use the module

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
    And I logout

  Scenario: Enable external module in project
    Given I login to REDCap with the user "Test_Admin"
    # the login can return to the last page visited, which may have no "New Project" link
    When I click on the link labeled "My Projects"
    And I create a new project named "E.131.2300" by clicking on "New Project" in the menu bar, selecting "Practice / Just for fun" from the dropdown, choosing file "fixtures/cdisc_files/ProjectTypes/RepeatingInstruments_DoubleArm_withDAGs.xml", and clicking the "Create Project" button
    And I click on the second link labeled "Manage"
    Then I should see "External Modules - Project Module Manager"
    When I click on the button labeled "Enable a module"
    And I click on the button labeled "Enable" in the row labeled "Source Data Verification - v1.0.0"
    Then I should see "Source Data Verification - v1.0.0"

    Given I click on the link labeled "User Rights"
    When I enter "Test_User4" into the field with the placeholder text of "Assign new user to role"
    And I click on the button labeled "Assign to role"
    And I select "Monitor" on the dropdown field labeled "Select Role" on the role selector dropdown
    When I click on the button labeled "Assign"
    Then I should see "Test User4" within the "Monitor" row of the column labeled "Username" of the User Rights table

    Given I click on the link labeled "Data Import Tool"
    And I upload a "csv" format file located at "fixtures/import_files/RepeatingInstruments_DoubleArm_withDAGs.csv", by clicking the button near "Select your CSV data file" to browse for the file, and clicking the button labeled "Upload File" to upload the file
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

  Scenario: E.131.2300 - SDV of form instances in both arms of a RepeatingInstruments_DoubleArm_withDAGs project
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.2300"
    And I click on the link labeled "SDV Dashboard"
    And I click on the button labeled "Sync now"
    Then I should see "Sync complete"

    # ARM 1
    And I should see the SDV dashboard status "SDV pending" for the record "1-1" event "Event 1 (Arm 1: Arm 1)" form "Data Types" instance 2

    # VERIFY - instance 2 of the repeating Data Types form in Event 1 is verified and marked SDV complete
    When I open the form from the SDV dashboard for the record "1-1" event "Event 1 (Arm 1: Arm 1)" form "Data Types" instance 2
    Then I should see the SDV form status "SDV pending"
    And I should see "Required fields verified: 0 / 3"
    When I click on the button labeled "Verify all required fields"
    Then I should see the SDV message "3 fields verified."
    When I click on the button labeled "Mark SDV complete"
    Then I should see the SDV form status "SDV complete"

    # VERIFY - the SDV dashboard lists the form instance as complete, and the other instances stay pending
    When I click on the link labeled "SDV Dashboard"
    Then I should see the SDV dashboard status "SDV complete" for the record "1-1" event "Event 1 (Arm 1: Arm 1)" form "Data Types" instance 2
    And I should see the SDV dashboard status "SDV pending" for the record "1-1" event "Event 1 (Arm 1: Arm 1)" form "Data Types" instance 1
    And I should see the SDV dashboard status "SDV pending" for the record "1-1" event "Event 1 (Arm 1: Arm 1)" form "Data Types" instance 3
    And I should see "DAG1"

    # ARM 2
    And I should see the SDV dashboard status "SDV pending" for the record "2-1" event "Event 1 (Arm 2: Arm Two)" form "Text Validation" instance 2

    # VERIFY - instance 2 of the repeating Text Validation form in Event 1 of Arm 2 is verified and marked SDV complete
    When I open the form from the SDV dashboard for the record "2-1" event "Event 1 (Arm 2: Arm Two)" form "Text Validation" instance 2
    Then I should see the SDV form status "SDV pending"
    And I should see "Required fields verified: 0 / 2"
    When I click on the button labeled "Verify all required fields"
    Then I should see the SDV message "2 fields verified."
    When I click on the button labeled "Mark SDV complete"
    Then I should see the SDV form status "SDV complete"

    # VERIFY - the SDV dashboard lists the Arm 2 form instance as complete, and the other instances stay pending
    When I click on the link labeled "SDV Dashboard"
    Then I should see the SDV dashboard status "SDV complete" for the record "2-1" event "Event 1 (Arm 2: Arm Two)" form "Text Validation" instance 2
    And I should see the SDV dashboard status "SDV pending" for the record "2-1" event "Event 1 (Arm 2: Arm Two)" form "Text Validation" instance 1
    And I should see the SDV dashboard status "SDV pending" for the record "2-1" event "Event 1 (Arm 2: Arm Two)" form "Text Validation" instance 3
    And I should see "DAG2"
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
