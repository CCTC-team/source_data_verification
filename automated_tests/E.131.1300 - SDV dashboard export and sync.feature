Feature: E.131.1300 - The system shall export the SDV dashboard's forms and monitor queries as CSV files, and shall let monitors sync the dashboard to find data changed outside data entry (sending completed forms back for re-verification) and to clear the SDV status of deleted records.

  As a monitor
  I want to export SDV progress and keep the dashboard in step with the project's data
  So that SDV reports are complete and changes made by data import or record deletion are not missed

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
    Given I create a new project named "E.131.1300" by clicking on "New Project" in the menu bar, selecting "Practice / Just for fun" from the dropdown, choosing file "fixtures/cdisc_files/ProjectTypes/RepeatingEvents_DoubleArm_withDAGs.xml", and clicking the "Create Project" button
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

  Scenario: E.131.1300 - The forms and queries are exported as CSV
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1300"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    When I click on the SDV button labeled "Raise query" for the field "text_validation_monstat"
    And I enter "Please record the monitoring status" as the SDV query for the field "text_validation_monstat"
    And I click on the SDV button labeled "Raise query" for the field "text_validation_monstat"
    Then I should see the SDV message "Query raised."
    When I click on the SDV query button labeled "Close query" for the field "text_validation_monstat"
    Then I should see the SDV message "Query closed."
    When I click on the button labeled "Verify all required fields"
    Then I should see the SDV message "2 fields verified."
    When I click on the button labeled "Mark SDV complete"
    Then I should see the SDV form status "SDV complete"

    # VERIFY - the forms export lists the form's SDV status and progress
    When I click on the link labeled "SDV Dashboard"
    Then I should see the SDV dashboard status "SDV complete" for the record "1-1" event "Event 2" form "Text Validation" instance 1
    And I should see the following rows in the SDV export "Export all":
      | record | form            | instance | sdv_status   | required_fields | required_verified | active_queries | completed_by |
      | 1-1    | text_validation | 1        | SDV complete | 2               | 2                 | 0              | test_user4   |

    # VERIFY - the queries export lists the query with its text and status
    When I click on the link labeled "Queries"
    Then I should see 1 row in the SDV queries list
    And I should see the following rows in the SDV export "Export all":
      | record | form            | field                   | status | raised_by  | latest_query                        |
      | 1-1    | text_validation | text_validation_monstat | closed | test_user4 | Please record the monitoring status |
    And I logout

  Scenario: E.131.1300 - Sync finds a verified value changed by data import
    Given I login to REDCap with the user "Test_Admin"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1300"
    And I click on the link labeled "Data Import Tool"
    And I upload a "csv" format file located at "fixtures/import_files/E.131.1300 - Name changed by import.csv", by clicking the button near "Select your CSV data file" to browse for the file, and clicking the button labeled "Upload File" to upload the file
    And I click on the button labeled "Import Data"
    Then I should see "Import Successful!"
    And I logout

    # VERIFY - the completed form is sent back for re-verification (trigger: the changed field had been verified)
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1300"
    And I click on the link labeled "SDV Dashboard"
    And I click on the button labeled "Sync now"
    Then I should see "Sync complete"
    And I should see the SDV dashboard status "Re-verification required" for the record "1-1" event "Event 2" form "Text Validation" instance 1
    And I logout

  Scenario: E.131.1300 - Sync clears the SDV status of a deleted record
    Given I login to REDCap with the user "Test_Admin"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1300"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click on the button labeled "Choose action for record"
    And I click on the link labeled "Delete record (all forms/events)"
    Then I should see 'DELETE RECORD "1-1"?'
    When I click on the button labeled "DELETE RECORD"
    Then I should see 'Record ID "1-1" was successfully deleted'
    And I click on the button labeled "Close"
    And I logout

    # VERIFY - the deleted record's forms leave the dashboard
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1300"
    And I click on the link labeled "SDV Dashboard"
    And I click on the button labeled "Sync now"
    Then I should see "Sync complete"
    And I should NOT see the record "1-1" in the SDV dashboard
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
