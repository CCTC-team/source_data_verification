Feature: E.131.100 - The system shall support enabling and configuring the Source Data Verification external module (monitor, data entry and data manager roles; SDV action tag regex; ignore action tag; re-verification trigger), shall reject invalid configurations, and shall record every configuration change to the module's View Logs page.

  As a REDCap administrator
  I want to configure Source Data Verification for a project
  So that monitors, data entry users and data managers can carry out SDV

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
    Then I should see "Available Modules"
    And I click on the button labeled "Enable" in the row labeled "Source Data Verification"
    And I wait for 1 second
    And I click on the button labeled "Enable"
    Then I should see "Source Data Verification - v1.0.0"

  Scenario: E.131.100 - Enable and configure the module in a project
    Given I create a new project named "E.131.100" by clicking on "New Project" in the menu bar, selecting "Practice / Just for fun" from the dropdown, choosing file "fixtures/cdisc_files/ProjectTypes/RepeatingEvents_DoubleArm_withDAGs.xml", and clicking the "Create Project" button
    And I click on the second link labeled "Manage"
    Then I should see "External Modules - Project Module Manager"
    When I click on the button labeled "Enable a module"
    And I click on the button labeled "Enable" in the row labeled "Source Data Verification - v1.0.0"
    Then I should see "Source Data Verification - v1.0.0"

    # Adding Test_User4 to Monitor role
    Given I click on the link labeled "User Rights"
    When I enter "Test_User4" into the field with the placeholder text of "Assign new user to role"
    And I click on the button labeled "Assign to role"
    And I select "Monitor" on the dropdown field labeled "Select Role" on the role selector dropdown
    When I click on the button labeled "Assign"
    Then I should see "Test User4" within the "Monitor" row of the column labeled "Username" of the User Rights table

    # VERIFY - a role cannot be both a monitor and a data entry role
    Given I click on the second link labeled "Manage"
    And I click on the button labeled "Configure"
    Then I should see "Configure Module"
    And I select "Monitor" on the dropdown field labeled "1. Monitor role(s)"
    And I select "Monitor" on the dropdown field labeled "1. Data entry role(s)"
    And I select "the changed field had been verified (recommended)" on the dropdown field labeled "A form marked 'SDV complete' is set back"
    When I click on the button labeled "Save"
    Then I should see an alert box with the following text: "A user role cannot be both a monitor role and a data entry role."
    # the settings are not saved, so the configuration dialog stays open
    And I should see "Configure Module"

    # VERIFY - an invalid ignore action tag is rejected
    Given I select "DataEntryPI" on the dropdown field labeled "1. Data entry role(s)"
    And I enter "SDV IGNORE" into the input field labeled "Action tag that excludes a field from SDV entirely"
    When I click on the button labeled "Save"
    Then I should see an alert box with the following text: "The SDV ignore action tag must start with @"
    # the settings are not saved, so the configuration dialog stays open
    And I should see "Configure Module"

    # Valid configuration
    Given I clear field and enter "@NOTMONITORED" into the input field labeled "Action tag that excludes a field from SDV entirely"
    And I enter "@ENDPOINT-\w+" into the input field labeled "Regex matching the action tags of fields that require SDV"
    And I select "DataManager" on the dropdown field labeled "1. Data manager role(s)"
    When I click on the button labeled "Save"
    Then I should see "Source Data Verification - v1.0.0"

    # VERIFY - configuration changes are written to the module's View Logs page
    When I click on the link labeled "View Logs"
    Then I should see "External Module Logs"
    And I should see a table header and row containing the following values in a table:
      | Module                   | Message                         | UserName   |
      | source_data_verification | Configuration changed (project) | Test_Admin |
    # leave the admin-only logs page first: logging back in returns to the current page
    When I click on the link labeled "My Projects"
    And I logout

    # VERIFY - SDV links are shown to users with an SDV role
    Given I login to REDCap with the user "Test_User4"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.100"
    Then I should see a link labeled "SDV Dashboard"
    And I should see a link labeled "SDV Plan"
    When I click on the link labeled "SDV Plan"
    Then I should see "The SDV plan sets which fields need Source Data Verification"
    And I should see "ptname_v2"
    And I should see "@ENDPOINT-PRIMARY"
    And I logout

  Scenario: E.131.600 - View Usage of the external module
    Given I login to REDCap with the user "Test_Admin"
    When I click on the link labeled "Control Center"
    And I click on the link labeled "Manage"
    Then I should see "Source Data Verification - v1.0.0"
    When I click on the button labeled "View Usage"
    Then I should see a link labeled "E.131.100"
    When I click on the link labeled "E.131.100"
    Then I should see "Project Home"
    And I should see "E.131.100"
    And I logout

  Scenario: E.131.100 - Disable external module
    # Disable external module in project
    Given I login to REDCap with the user "Test_Admin"
    When I click on the link labeled "My Projects"
    And I click on the link labeled "E.131.100"
    Given I click on the second link labeled "Manage"
    Then I should see "External Modules - Project Module Manager"
    And I should see "Source Data Verification - v1.0.0"
    When I click on the button labeled "Disable"
    Then I should see "Disable module?"
    When I click on the button labeled "Disable module"
    Then I should NOT see "Source Data Verification - v1.0.0"

    Given I click on the link labeled "Logging"
    Then I should see a table header and row containing the following values in the logging table:
      | Time / Date      | Username   | Action                                                                          |
      | mm/dd/yyyy hh:mm | test_admin | Disable external module "source_data_verification_v1.0.0" for project |
      | mm/dd/yyyy hh:mm | test_admin | Enable external module "source_data_verification_v1.0.0" for project  |

    # Disable external module in Control Center
    Given I click on the link labeled "Control Center"
    When I click on the link labeled "Manage"
    Then I should see "Source Data Verification - v1.0.0"
    When I click on the button labeled "View Usage"
    Then I should see "None"
    And I should NOT see "E.131.100"
    And I close the dialog box for the external module "Source Data Verification"
    And I click on the button labeled "Disable"
    Then I should see "Disable module?"
    When I click on the button labeled "Disable module"
    Then I should NOT see "Source Data Verification - v1.0.0"

    Given I click on the link labeled "User Activity Log"
    Then I should see a table header and row containing the following values in a table:
      | Time             | User       | Event                                                                           |
      | mm/dd/yyyy hh:mm | test_admin | Disable external module "source_data_verification_v1.0.0" for system  |
      | mm/dd/yyyy hh:mm | test_admin | Disable external module "source_data_verification_v1.0.0" for project |
      | mm/dd/yyyy hh:mm | test_admin | Enable external module "source_data_verification_v1.0.0" for system   |
    And I logout

    # Verify no exceptions are thrown in the system
    Given I open Email
    Then I should NOT see an email with subject "REDCap External Module Hook Exception - source_data_verification"
