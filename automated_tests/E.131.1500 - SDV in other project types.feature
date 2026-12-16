Feature: E.131.1500 - The system shall support SDV of each saved form instance in classic (non-longitudinal) projects with repeating instruments and data access groups, and in longitudinal projects without data access groups, listing each form instance separately on the SDV dashboard. (Longitudinal projects with repeating events and data access groups are tested in E.131.700 to E.131.1400.)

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

  Scenario: E.131.1500 - Classic project with repeating instruments and data access groups
    Given I login to REDCap with the user "Test_Admin"
    And I create a new project named "SDV Classic Repeating" by clicking on "New Project" in the menu bar, selecting "Practice / Just for fun" from the dropdown, choosing file "fixtures/cdisc_files/ProjectTypes/NonLongitudinal_RepeatingInstruments_withDAGs.xml", and clicking the "Create Project" button
    And I click on the second link labeled "Manage"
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
    And I upload a "csv" format file located at "fixtures/import_files/NonLongitudinal_RepeatingInstruments_withDAGs.csv", by clicking the button near "Select your CSV data file" to browse for the file, and clicking the button labeled "Upload File" to upload the file
    And I click on the button labeled "Import Data"
    Then I should see "Import Successful!"
    Given I click on the second link labeled "Manage"
    And I click on the button labeled "Configure"
    And I select "Monitor" on the dropdown field labeled "1. Monitor role(s)"
    And I select "DataEntryPI" on the dropdown field labeled "1. Data entry role(s)"
    And I enter "@ENDPOINT-\w+" into the input field labeled "Regex matching the action tags of fields that require SDV"
    And I select "the changed field had been verified (recommended)" on the dropdown field labeled "A form marked 'SDV complete' is set back"
    When I click on the button labeled "Save"
    Then I should see "Source Data Verification - v1.0.0"
    And I logout

    # VERIFY - instance 2 of the repeating Data Types form is verified and completed on its own
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "SDV Classic Repeating"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "2-1"
    And I click on the link in the column labeled "" and the row labeled "2"
    Then I should see the SDV form status "SDV pending"
    And I should see "Required fields verified: 0 / 3"
    When I click on the button labeled "Verify all required fields"
    Then I should see the SDV message "3 fields verified."
    When I click on the button labeled "Mark SDV complete"
    Then I should see the SDV form status "SDV complete"

    # VERIFY - the dashboard lists each instance separately, with its site
    When I click on the link labeled "SDV Dashboard"
    And I click on the button labeled "Sync now"
    Then I should see "Sync complete"
    And I should see the SDV dashboard status "SDV complete" for the record "2-1" form "Data Types" instance 2
    And I should see the SDV dashboard status "SDV pending" for the record "2-1" form "Data Types" instance 1
    And I should see the SDV dashboard status "SDV pending" for the record "2-1" form "Data Types" instance 3
    And I should see "DAG2"
    And I logout

  Scenario: E.131.1500 - Longitudinal project without data access groups
    Given I login to REDCap with the user "Test_Admin"
    # the login returns to the last page (inside a project), which has no "New Project" link
    When I click on the link labeled "My Projects"
    And I create a new project named "SDV Longitudinal Single Arm" by clicking on "New Project" in the menu bar, selecting "Practice / Just for fun" from the dropdown, choosing file "fixtures/cdisc_files/ProjectTypes/NonRepeating_SingleArm_noDAGs.xml", and clicking the "Create Project" button
    And I click on the second link labeled "Manage"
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
    And I upload a "csv" format file located at "fixtures/import_files/NonRepeating_SingleArm_noDAGs.csv", by clicking the button near "Select your CSV data file" to browse for the file, and clicking the button labeled "Upload File" to upload the file
    And I click on the button labeled "Import Data"
    Then I should see "Import Successful!"
    Given I click on the second link labeled "Manage"
    And I click on the button labeled "Configure"
    And I select "Monitor" on the dropdown field labeled "1. Monitor role(s)"
    And I select "DataEntryPI" on the dropdown field labeled "1. Data entry role(s)"
    And I enter "@ENDPOINT-\w+" into the input field labeled "Regex matching the action tags of fields that require SDV"
    And I select "the changed field had been verified (recommended)" on the dropdown field labeled "A form marked 'SDV complete' is set back"
    When I click on the button labeled "Save"
    Then I should see "Source Data Verification - v1.0.0"
    And I logout

    # VERIFY - the Data Types form in Event 2 is verified and completed
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "SDV Longitudinal Single Arm"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "2"
    When I click the bubble to select a record for the "Data Types" longitudinal instrument on event "Event 2"
    Then I should see "Required fields verified: 0 / 3"
    When I click on the button labeled "Verify all required fields"
    Then I should see the SDV message "3 fields verified."
    When I click on the button labeled "Mark SDV complete"
    Then I should see the SDV form status "SDV complete"

    # VERIFY - the dashboard lists the form with its event
    When I click on the link labeled "SDV Dashboard"
    And I click on the button labeled "Sync now"
    Then I should see "Sync complete"
    And I should see the SDV dashboard status "SDV complete" for the record "2" event "Event 2" form "Data Types" instance 1
    And I should see "Event 2"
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
