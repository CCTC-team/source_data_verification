Feature: E.131.1000 - The system shall support the monitor query settings: data managers respond to monitor queries only when the module settings allow it; the open query text is shown next to the field label only for the roles it is set for (monitors, data entry users, data managers); the SDV panel and dashboard show the field label with the variable name only when set; and monitors can be limited to verifying and querying fields that require SDV.

  As a REDCap administrator
  I want to choose how monitor queries and SDV fields are offered to each role
  So that the module fits the study's monitoring plan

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
    Given I create a new project named "E.131.1000" by clicking on "New Project" in the menu bar, selecting "Practice / Just for fun" from the dropdown, choosing file "fixtures/cdisc_files/ProjectTypes/RepeatingEvents_DoubleArm_withDAGs.xml", and clicking the "Create Project" button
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

    # data managers can only respond on forms they can edit, so give the DataManager role edit rights to Text Validation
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
    And I check the checkbox labeled "Show open query text next to the field label for data entry users"
    When I click on the button labeled "Save"
    Then I should see "Source Data Verification - v1.0.0"
    And I logout

  Scenario: E.131.1000 - By default only data entry users see the query text by the field, data managers cannot respond and no field labels are shown
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1000"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    When I click on the SDV button labeled "Raise query" for the field "email_v2"
    And I enter "Please confirm the email domain" as the SDV query for the field "email_v2"
    And I click on the SDV button labeled "Raise query" for the field "email_v2"
    Then I should see the SDV message "Query raised."

    # VERIFY - monitors do not see the query text next to the field label (not set for monitors)
    And I should see the SDV badge "Query open" for the field "email_v2"
    And I should NOT see the SDV badge "Please confirm the email domain" for the field "email_v2"

    # VERIFY - the SDV panel shows the variable name only
    And I should see "Please confirm the email domain"
    And I should NOT see "email_v2 [Email]"
    And I logout

    # VERIFY - data managers see the query, not next to the field label, and cannot respond (not permitted)
    Given I login to REDCap with the user "Test_User2"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1000"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see "Please confirm the email domain"
    And I should NOT see the SDV badge "Please confirm the email domain" for the field "email_v2"
    And I should see "Open - awaiting site response"
    And I should NOT see a button labeled "Send response"
    And I logout

    # VERIFY - data entry users see the query text next to the field label (set for data entry users)
    Given I login to REDCap with the user "Test_User1"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1000"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see the SDV badge "Please confirm the email domain" for the field "email_v2"
    And I logout

  Scenario: E.131.1000 - Data managers respond when permitted, and the query text and field labels are shown when set
    Given I login to REDCap with the user "Test_Admin"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1000"
    And I click on the second link labeled "Manage"
    And I click on the button labeled "Configure"
    And I check the checkbox labeled "Data managers can also respond to monitor queries"
    And I check the checkbox labeled "Show open query text next to the field label for monitors"
    And I check the checkbox labeled "Show open query text next to the field label for data managers"
    And I check the checkbox labeled "Show the field label alongside the variable name in the SDV panel and dashboard"
    When I click on the button labeled "Save"
    Then I should see "Source Data Verification - v1.0.0"
    And I logout

    # VERIFY - data managers see the query text next to the field label, see field labels, and can respond
    Given I login to REDCap with the user "Test_User2"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1000"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see the SDV badge "Please confirm the email domain" for the field "email_v2"
    And I should see "email_v2 [Email]"
    When I select the SDV response "Value correct as per source" for the query on the field "email_v2"
    And I enter "Checked against the consent form" as the SDV response comment for the field "email_v2"
    And I click on the SDV query button labeled "Send response" for the field "email_v2"
    Then I should see the SDV message "Response sent."
    And I should see the SDV badge "Query responded" for the field "email_v2"
    And I logout

    # VERIFY - monitors see the query text next to the field label and the field label in the SDV panel
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1000"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see the SDV badge "Please confirm the email domain" for the field "email_v2"
    And I should see "email_v2 [Email]"
    And I should see "Value correct as per source: Checked against the consent form"
    When I click on the SDV query button labeled "Accept" for the field "email_v2"
    Then I should see the SDV message "Response accepted and query closed."
    And I should see the SDV badge "SDV verified" for the field "email_v2"

    # VERIFY - the SDV dashboard shows the field label with the variable name
    When I click on the link labeled "SDV Dashboard"
    And I click on the link labeled "Queries"
    Then I should see 1 row in the SDV queries list
    And I should see "email_v2 [Email]"
    And I logout

  Scenario: E.131.1000 - Monitors can be limited to fields that require SDV
    Given I login to REDCap with the user "Test_Admin"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1000"
    And I click on the second link labeled "Manage"
    And I click on the button labeled "Configure"
    And I check the checkbox labeled "Monitors can only verify and query fields that require SDV"
    When I click on the button labeled "Save"
    Then I should see "Source Data Verification - v1.0.0"
    And I logout

    # VERIFY - an optional field can no longer be verified or queried; a required field still can
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.1000"
    And I click on the link labeled "Record Status Dashboard"
    And I click on the link labeled "1-1"
    When I click the bubble to select a record for the "Text Validation" longitudinal instrument on event "Event 2"
    Then I should see the SDV badge "Verify" for the field "ptname_v2"
    And I should see the SDV badge "Raise query" for the field "ptname_v2"
    And I should NOT see the SDV badge "Verify" for the field "text_validation_monstat"
    And I should NOT see the SDV badge "Raise query" for the field "text_validation_monstat"

    # VERIFY - the SDV plan page says optional fields cannot be verified
    When I click on the link labeled "SDV Plan"
    Then I should see "(disabled by the project settings)"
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
