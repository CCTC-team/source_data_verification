Feature: SDV monitor walkthrough (demo video only, not a test)

  A narrated walkthrough of the Source Data Verification module for monitors, recorded as a video with Cypress.
  It lives outside automated_tests/ so CI and the test suite never run it. See demo/README.md for how to record it.
  Scenes are tagged @demo: they run slowly with captions. The setup scenarios run at full speed and can be trimmed out.

  Scenario: Setup - enable the module in the Control Center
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

  Scenario: Setup - create the demo study
    Given I create a new project named "SDV Demo Study" by clicking on "New Project" in the menu bar, selecting "Practice / Just for fun" from the dropdown, choosing file "../automated_tests/fixtures/cdisc_files/ProjectTypes/RepeatingEvents_DoubleArm_withDAGs.xml", and clicking the "Create Project" button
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
    And I upload a "csv" format file located at "../automated_tests/fixtures/import_files/RepeatingEvents_DoubleArm_withDAGs.csv", by clicking the button near "Select your CSV data file" to browse for the file, and clicking the button labeled "Upload File" to upload the file
    And I click on the button labeled "Import Data"
    Then I should see "Import Successful!"

    Given I click on the second link labeled "Manage"
    And I click on the button labeled "Configure"
    And I select "Monitor" on the dropdown field labeled "1. Monitor role(s)"
    And I select "DataEntryPI" on the dropdown field labeled "1. Data entry role(s)"
    And I enter "@ENDPOINT-\w+" into the input field labeled "Regex matching the action tags of fields that require SDV"
    And I enter "@NOTMONITORED" into the input field labeled "Action tag that excludes a field from SDV entirely"
    And I select "the changed field had been verified (recommended)" on the dropdown field labeled "A form marked 'SDV complete' is set back"
    And I check the checkbox labeled "Show open query text next to the field label for data entry users"
    When I click on the button labeled "Save"
    Then I should see "Source Data Verification - v1.0.0"

    # give the demo form realistic values; the email has a typo for the monitor to query
    Given I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    And I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    And I clear field and enter "Jane Smith" into the input field labeled "Name"
    And I clear field and enter "jane.smith@exmple.org" into the input field labeled "Email"
    And I select the submit option labeled "Save & Stay" on the Data Collection Instrument
    Then I should see "successfully edited."
    And I logout

  @demo
  Scenario: Scene 1 - The SDV plan
    Given I login to REDCap with the user "Test_User4"
    And I show the demo caption "This video shows how a monitor uses the Source Data Verification (SDV) module. We are logged in as a monitor." titled "Source Data Verification"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "SDV Demo Study"
    And I click on the link labeled "SDV Plan"
    Then I should see a link labeled "Change history"
    And I show the demo caption "The SDV plan says which fields must be checked against source: Required, Optional or Excluded. The study's action tags set the starting plan." titled "Step 1 - The SDV plan"
    And I show the demo caption "Only monitors can change the plan. Here we make the monitoring status field Required for every record."
    When I select the SDV plan requirement "required" for the field "text_validation_monstat"
    Then I should see "SDV requirement of text_validation_monstat set to required."
    When I click on the link labeled "SDV Plan"
    And I click on the link labeled "Change history"
    Then I should see "Every change to the SDV plan"
    And I show the demo caption "Every plan change is kept in the change history: who changed it, when, and from what to what."

  @demo
  Scenario: Scene 2 - Verify fields on a form
    Given I show the demo caption "Open a record and a form, the same way as for data entry." titled "Step 2 - Verify fields"
    When I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    And I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see "Source Data Verification"
    And I should see the SDV form status "SDV pending"
    And I should see "Required fields verified: 0 / 3"
    And I show the demo caption "The SDV panel shows the form's status. Each field has a badge: SDV required, optional, or excluded from SDV."
    And I should see the SDV badge "SDV required" for the field "ptname_v2"
    And I should see the SDV badge "Excluded from SDV" for the field "text_validation_crfver"
    And I show the demo caption "The form can't be marked SDV complete until every required field has been verified."
    When I click on the button labeled "Mark SDV complete"
    Then I should see the SDV message "Not verified:"
    And I show the demo caption "Compare the name with the source document, then click Verify."
    When I click on the SDV button labeled "Verify" for the field "ptname_v2"
    Then I should see the SDV badge "SDV verified" for the field "ptname_v2"
    And I should see the SDV form status "SDV in progress"
    And I should see "Required fields verified: 1 / 3"

  @demo
  Scenario: Scene 3 - Raise a query
    Given I show the demo caption "The email domain says exmple.org, but the source document says example.org. Raise a query so the site can check it." titled "Step 3 - Raise a query"
    When I click on the SDV button labeled "Raise query" for the field "email_v2"
    And I enter "Email domain differs from the source document - please check" as the SDV query for the field "email_v2"
    And I click on the SDV button labeled "Raise query" for the field "email_v2"
    Then I should see the SDV message "Query raised."
    And I should see the SDV badge "Query open" for the field "email_v2"
    And I should see "Active queries: 1"
    And I show the demo caption "The query is now open and waiting for the site. A form with an open query can't be marked SDV complete."
    And I hide the demo caption
    And I logout

  @demo
  Scenario: Scene 4 - The site answers the query
    Given I login to REDCap with the user "Test_User1"
    And I show the demo caption "Now we are logged in as a data entry user at the site." titled "Step 4 - The site answers"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "SDV Demo Study"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    And I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see "Email domain differs from the source document - please check"
    And I show the demo caption "The site sees the query next to the field. Site users can answer queries but can't verify fields."
    When I clear field and enter "jane.smith@example.org" into the input field labeled "Email"
    And I select the submit option labeled "Save & Stay" on the Data Collection Instrument
    Then I should see "successfully edited."
    And I show the demo caption "The site fixes the value, saves the form, then sends a response."
    When I select the SDV response "Value updated as per source" for the query on the field "email_v2"
    And I enter "Typo corrected from the consent form" as the SDV response comment for the field "email_v2"
    And I click on the SDV query button labeled "Send response" for the field "email_v2"
    Then I should see the SDV message "Response sent."
    And I should see the SDV badge "Query responded" for the field "email_v2"
    And I hide the demo caption
    And I logout

  @demo
  Scenario: Scene 5 - Accept the response and complete SDV
    Given I login to REDCap with the user "Test_User4"
    And I show the demo caption "Back as the monitor, the response is ready to review." titled "Step 5 - Complete SDV"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "SDV Demo Study"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    And I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see "Value updated as per source: Typo corrected from the consent form"
    And I show the demo caption "Accept closes the query and verifies the field. You can also re-raise it, or close it without verifying."
    When I click on the SDV query button labeled "Accept" for the field "email_v2"
    Then I should see the SDV message "Response accepted and query closed."
    And I should see the SDV badge "SDV verified" for the field "email_v2"
    And I show the demo caption "Verify all required fields verifies any remaining required fields in one go."
    When I click on the button labeled "Verify all required fields"
    Then I should see "Required fields verified: 3 / 3"
    And I show the demo caption "Every required field is verified and no queries are open, so the form can be marked SDV complete."
    When I click on the button labeled "Mark SDV complete"
    Then I should see the SDV form status "SDV complete"
    And I should see "Marked SDV complete by test_user4"
    And I show the demo caption "Show history lists every SDV action on this form: who did what, and when."
    When I click on the button labeled "Show history"
    Then I should see "Form marked SDV complete"
    And I hide the demo caption
    And I logout

  @demo
  Scenario: Scene 6 - Changed data needs re-verifying
    Given I login to REDCap with the user "Test_User1"
    And I show the demo caption "If the site later changes a verified value, SDV is opened again automatically." titled "Step 6 - Re-verification"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "SDV Demo Study"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    And I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    When I clear field and enter "j.smith@example.org" into the input field labeled "Email"
    And I select the submit option labeled "Save & Stay" on the Data Collection Instrument
    Then I should see "successfully edited."
    And I should see the SDV form status "Re-verification required"
    And I hide the demo caption
    And I logout

    Given I login to REDCap with the user "Test_User4"
    And I show the demo caption "The monitor sees which field changed since SDV. Only that field needs checking again."
    When I click on the link labeled "My Projects"
    And I click on the link labeled "SDV Demo Study"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    And I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see the SDV form status "Re-verification required"
    And I should see the SDV badge "Changed since SDV" for the field "email_v2"
    And I should see the SDV badge "SDV verified" for the field "ptname_v2"
    When I click on the SDV button labeled "Re-verify" for the field "email_v2"
    Then I should see the SDV badge "SDV verified" for the field "email_v2"
    When I click on the button labeled "Mark SDV complete"
    Then I should see the SDV form status "SDV complete"
    And I show the demo caption "Re-verified and complete again."

  @demo
  Scenario: Scene 7 - The SDV dashboard
    Given I show the demo caption "The SDV Dashboard lists every saved form that needs SDV, with filters by status, site, form and more." titled "Step 7 - SDV Dashboard"
    When I click on the link labeled "SDV Dashboard"
    Then I should see "SDV Dashboard"
    And I should see a link labeled "1-1"
    When I select "SDV complete" on the dropdown field labeled "SDV status"
    Then I should see 1 row in the SDV dashboard
    And I show the demo caption "Filter to find work, e.g. forms that are SDV complete. Click a record to go straight to its form."
    When I click on the link labeled "Reset"
    And I click on the link labeled "Queries"
    Then I should see 1 row in the SDV queries list
    And I show the demo caption "The Queries tab lists every monitor query and its status, response and full thread."
    When I click on the link labeled "Summary"
    Then I should see "Site: DAG1"
    And I show the demo caption "The Summary tab shows SDV progress per site and form. Export all downloads the list as a CSV file."
    When I click on the link labeled "Forms"
    And I click on the button labeled "Sync now"
    Then I should see "Sync complete"
    And I show the demo caption "Sync now picks up changes made by data imports or the API, so the dashboard stays up to date."
    And I show the demo caption "That's the SDV workflow: plan, verify, query, complete, re-verify. Every action is also written to the project Logging." titled "Summary"
    And I hide the demo caption
    And I logout
