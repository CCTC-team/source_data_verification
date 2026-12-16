Feature: E.131.900 - The system shall support the full monitor query lifecycle: a query needs text and a response needs a response code; a field has only one active query at a time; data entry users respond, while only monitors accept, re-raise or close a query, with or without a response; raising a query on a verified field removes its verification; accepting can leave the field unverified; an active query stops the form being marked SDV complete; marking a form SDV not required closes its active queries; query text is shown exactly as entered; and the SDV dashboard lists queries filtered by status, response and text.

  As a monitor
  I want to raise, re-raise and close monitor queries with the site
  So that every discrepancy found during SDV is resolved and its full thread is kept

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
    Given I create a new project named "E.131.900" by clicking on "New Project" in the menu bar, selecting "Practice / Just for fun" from the dropdown, choosing file "fixtures/cdisc_files/ProjectTypes/RepeatingEvents_DoubleArm_withDAGs.xml", and clicking the "Create Project" button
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
    And I check the checkbox labeled "Show open query text next to the field label for data entry users"
    When I click on the button labeled "Save"
    Then I should see "Source Data Verification - v1.0.0"
    And I logout

  Scenario: E.131.900 - Query is answered, re-raised with new text, answered again and closed
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.900"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see the SDV form status "SDV pending"

    # VERIFY - a query cannot be raised without text
    When I click on the SDV button labeled "Raise query" for the field "email_v2"
    And I click on the SDV button labeled "Raise query" for the field "email_v2"
    Then I should see the SDV message "Please enter the query text."
    When I enter "Please confirm the email address against the source" as the SDV query for the field "email_v2"
    And I click on the SDV button labeled "Raise query" for the field "email_v2"
    Then I should see the SDV message "Query raised."
    And I should see the SDV badge "Query open" for the field "email_v2"
    And I should see "Active queries: 1"

    # VERIFY - a field has only one active query, and the monitor waits for the site
    And I should NOT see the SDV badge "Raise query" for the field "email_v2"
    And I should see "Awaiting site response"
    And I should NOT see a button labeled "Accept"
    And I logout

    # VERIFY - a response code is required
    Given I login to REDCap with the user "Test_User1"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.900"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see "Please confirm the email address against the source"
    When I click on the SDV query button labeled "Send response" for the field "email_v2"
    Then I should see the SDV message "Please choose a response."
    When I select the SDV response "Value correct as per source" for the query on the field "email_v2"
    And I click on the SDV query button labeled "Send response" for the field "email_v2"
    Then I should see the SDV message "Response sent."
    And I should see the SDV badge "Query responded" for the field "email_v2"

    # VERIFY - data entry users cannot re-raise or close a query
    And I should see "Responded - awaiting monitor review"
    And I should NOT see a button labeled "Re-raise"
    And I should NOT see a button labeled "Close query"
    And I logout

    # VERIFY - the monitor re-raises the query with new text
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.900"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see "Value correct as per source"
    When I enter "The source shows a different domain - please re-check" as the SDV re-raise text for the field "email_v2"
    And I click on the SDV query button labeled "Re-raise" for the field "email_v2"
    Then I should see the SDV message "Query re-raised."
    And I should see the SDV badge "Query open" for the field "email_v2"
    And I should see "Re-raised by test_user4"
    And I logout

    # VERIFY - the site sees the new query text and answers again
    Given I login to REDCap with the user "Test_User1"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.900"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see "The source shows a different domain - please re-check"
    And I should see "Open - awaiting site response"
    When I clear field and enter "subject@example.org" into the input field labeled "Email"
    And I select the submit option labeled "Save & Stay" on the Data Collection Instrument
    # wait for the saved page to load before using the SDV panel
    Then I should see "successfully edited."
    And I select the SDV response "Value updated as per source" for the query on the field "email_v2"
    And I enter "Corrected from the consent form" as the SDV response comment for the field "email_v2"
    And I click on the SDV query button labeled "Send response" for the field "email_v2"
    Then I should see the SDV message "Response sent."
    And I logout

    # VERIFY - closing a responded query (instead of accepting it) leaves the field unverified
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.900"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see "Value updated as per source: Corrected from the consent form"
    When I click on the SDV query button labeled "Close query" for the field "email_v2"
    Then I should see the SDV message "Query closed."
    And I should see "Active queries: 0"
    And I should NOT see the SDV badge "Query responded" for the field "email_v2"
    And I should NOT see the SDV badge "SDV verified" for the field "email_v2"
    And I should see the SDV badge "Verify" for the field "email_v2"
    And I should see "Required fields verified: 0 / 2"

    # VERIFY - the whole thread is kept in the form history
    When I click on the button labeled "Show history"
    Then I should see "Query re-raised"
    And I should see "Re-raised query text"
    And I should see "Query closed"
    And I logout

  Scenario: E.131.900 - Raising a query removes a field's verification, and an open query can be closed without a response
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.900"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    When I click on the SDV button labeled "Verify" for the field "ptname_v2"
    Then I should see the SDV badge "SDV verified" for the field "ptname_v2"
    And I should see "Required fields verified: 1 / 2"

    # VERIFY - raising a query on a verified field removes its verification
    When I click on the SDV button labeled "Raise query" for the field "ptname_v2"
    And I enter "Name spelling differs from the source" as the SDV query for the field "ptname_v2"
    And I click on the SDV button labeled "Raise query" for the field "ptname_v2"
    Then I should see the SDV message "Query raised."
    And I should see the SDV badge "Query open" for the field "ptname_v2"
    And I should NOT see the SDV badge "SDV verified" for the field "ptname_v2"
    And I should see "Required fields verified: 0 / 2"

    # VERIFY - the monitor closes the query before the site responds
    When I click on the SDV query button labeled "Close query" for the field "ptname_v2"
    Then I should see the SDV message "Query closed."
    And I should see "Active queries: 0"
    And I should NOT see the SDV badge "Query open" for the field "ptname_v2"
    When I click on the button labeled "Show history"
    Then I should see "Field verification removed"
    And I logout

    # VERIFY - the site has nothing left to respond to
    Given I login to REDCap with the user "Test_User1"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.900"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should NOT see "Name spelling differs from the source"
    And I should NOT see a button labeled "Send response"
    And I logout

  Scenario: E.131.900 - A response is accepted without verifying the field
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.900"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    When I click on the SDV button labeled "Raise query" for the field "email_v2"
    And I enter "Please check the email against the consent form" as the SDV query for the field "email_v2"
    And I click on the SDV button labeled "Raise query" for the field "email_v2"
    Then I should see the SDV message "Query raised."
    And I logout

    Given I login to REDCap with the user "Test_User1"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.900"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    And I select the SDV response "Value correct, error in source updated" for the query on the field "email_v2"
    And I click on the SDV query button labeled "Send response" for the field "email_v2"
    Then I should see the SDV message "Response sent."
    And I logout

    # VERIFY - with 'and verify field' unticked, accepting closes the query but does not verify the field
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.900"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see "Value correct, error in source updated"
    When I untick "and verify field" for the SDV query on the field "email_v2"
    And I click on the SDV query button labeled "Accept" for the field "email_v2"
    Then I should see the SDV message "Response accepted and query closed."
    And I should see "Active queries: 0"
    And I should NOT see the SDV badge "SDV verified" for the field "email_v2"
    And I should see the SDV badge "Verify" for the field "email_v2"
    And I should see "Required fields verified: 0 / 2"
    And I logout

  Scenario: E.131.900 - An active query blocks SDV complete and is closed when the form is marked SDV not required
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.900"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"

    # VERIFY - query text with quotes and HTML is shown exactly as entered (a query can be raised on an optional field)
    When I click on the SDV button labeled "Raise query" for the field "text_validation_monstat"
    And I enter "Check 'Smith' & O'Brien <b>not bold</b>" as the SDV query for the field "text_validation_monstat"
    And I click on the SDV button labeled "Raise query" for the field "text_validation_monstat"
    Then I should see the SDV message "Query raised."
    And I should see "Check 'Smith' & O'Brien <b>not bold</b>"

    # VERIFY - an active query stops the form being marked SDV complete, even when all required fields are verified
    When I click on the button labeled "Verify all required fields"
    Then I should see the SDV message "2 fields verified."
    And I should see "Required fields verified: 2 / 2"
    When I click on the button labeled "Mark SDV complete"
    Then I should see the SDV message "Close all queries before marking the form SDV complete. Open queries on: text_validation_monstat"
    And I should see the SDV form status "SDV in progress"
    And I logout

    # VERIFY - data managers see the query but cannot respond (not permitted in the module settings)
    Given I login to REDCap with the user "Test_User2"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.900"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see "Check 'Smith' & O'Brien <b>not bold</b>"
    And I should see "Open - awaiting site response"
    And I should NOT see a button labeled "Send response"
    And I logout

    # VERIFY - marking the form SDV not required closes its active queries
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.900"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see "Active queries: 1"
    When I click on the button labeled "Mark SDV not required"
    And I enter "Monitoring status not checked at this visit" as the SDV reason
    And I click on the button labeled "Confirm not required"
    Then I should see the SDV form status "SDV not required"
    And I should see "Active queries: 0"
    When I click on the button labeled "Show history"
    Then I should see "Closed: form marked SDV not required"

    # reopen the form for SDV
    When I click on the button labeled "Reopen SDV"
    And I enter "Monitoring plan updated" as the SDV reason
    And I click on the button labeled "Confirm reopen"
    Then I should see the SDV form status "SDV in progress"
    And I logout

  Scenario: E.131.900 - The SDV dashboard lists queries filtered by status, response and text
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.900"
    And I click on the link labeled "SDV Dashboard"
    And I click on the link labeled "Queries"
    Then I should see 4 rows in the SDV queries list

    # Filters are found by their name (as in the page URL), not their on-screen label:
    #   "qstatus" - Query status, "response" - Response, "text" - Text contains
    When I select "Open - awaiting site response" in the SDV filter "qstatus"
    Then I should see "No monitor queries match these filters."
    When I select "Closed" in the SDV filter "qstatus"
    Then I should see 4 rows in the SDV queries list
    When I select "Value correct as per source" in the SDV filter "response"
    Then I should see 1 row in the SDV queries list
    And I should see "email_v2"
    When I select "Value correct, error in source updated" in the SDV filter "response"
    Then I should see 1 row in the SDV queries list

    When I click on the link labeled "Reset"
    And I enter "different domain" in the SDV filter "text"
    And I click on the button labeled "Apply filters"
    Then I should see 1 row in the SDV queries list
    And I should see "email_v2"

    # VERIFY - query actions are recorded in the project Logging
    # the monitor role has no Logging rights, so check as an admin
    And I logout
    Given I login to REDCap with the user "Test_Admin"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.900"
    And I click on the link labeled "Logging"
    Then I should see "SDV: monitor query raised"
    And I should see "SDV: monitor query responded"
    And I should see "SDV: monitor query re-raised"
    And I should see "SDV: monitor query closed"
    And I should see "SDV: monitor query accepted"
    And I should see "SDV: form marked SDV not required"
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
