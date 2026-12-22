//Add any of your own step definitions here
const { Given, BeforeStep, AfterStep } = require('@badeball/cypress-cucumber-preprocessor')


const SAVE_STEP = /^I select the submit option labeled ".+" on the Data Collection Instrument$/

/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example (hook) runs around: I select the submit option labeled "Save & Stay" on the Data Collection Instrument
 * @param {object} options - the hook options; pickleStep.text is the step about to run
 * @description rctf's save step returns as soon as it clicks, before the form reloads. A following
 * "I should see 'successfully edited.'" can then match the message left by an earlier save, and the next step acts on
 * a page that is unloading, which can freeze the browser. These hooks mark the page before the save, and wait after
 * it until a new page (without the mark) has loaded.
 */
BeforeStep(function ({ pickleStep }) {
    if (SAVE_STEP.test(pickleStep.text)) cy.window().then((win) => { win.cctcSdvBeforeSave = true })
})

AfterStep(function ({ pickleStep }) {
    if (SAVE_STEP.test(pickleStep.text)) {
        cy.window().should((win) => { expect(win.cctcSdvBeforeSave, 'the form has reloaded after saving').to.be.undefined })
        cy.document().its('readyState').should('eq', 'complete')
    }
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I click on the SDV button labeled {string} for the field {string}
 * @param {string} label - button text in the field's SDV badge, e.g. 'Verify', 'Unverify', 'Raise query'
 * @param {string} field - variable name of the field
 * @description clicks a button in the SDV badge shown under the field label. 'Raise query' appears twice: the badge's
 *   button opens the query box, and the open box has its own 'Raise query' button that submits the query. So when the
 *   box is closed the first click opens it (and waits for its text box), and when it is open the box's button is clicked.
 */
Given('I click on the SDV button labeled {string} for the field {string}', (label, field) => {
    const badgeButton = () => cy.get(`.cctc-sdv-badge[data-field="${field}"] > button`).filter((_, b) => b.textContent.trim() === label).first()
    if (label !== 'Raise query') {
        badgeButton().click()
        return
    }
    cy.get(`#cctc-sdv-raise-${field}`).then(($box) => {
        if ($box.is(':visible')) {
            cy.get(`#cctc-sdv-raise-btn-${field}`).click()
        } else {
            badgeButton().click()
            cy.get(`#cctc-sdv-raise-text-${field}`).should('be.visible')
        }
    })
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should see the SDV badge {string} for the field {string}
 * @param {string} text - text in the field's SDV badge, e.g. 'SDV verified', 'Changed since SDV', 'SDV required', 'Query open'
 * @param {string} field - variable name of the field
 * @description verifies the SDV badge under the field label contains the text
 */
Given('I should see the SDV badge {string} for the field {string}', (text, field) => {
    cy.get(`.cctc-sdv-badge[data-field="${field}"]`).should('contain', text)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should NOT see the SDV badge {string} for the field {string}
 * @param {string} text - text that should not be in the field's SDV badge
 * @param {string} field - variable name of the field
 * @description verifies the SDV badge under the field label does not contain the text
 */
Given('I should NOT see the SDV badge {string} for the field {string}', (text, field) => {
    cy.get('#cctc-sdv-panel').should('exist')
    // re-query the badge on every retry: the module re-renders the badges after each SDV action, which would detach a
    // wrapped element. A field with no badge passes.
    cy.get('body').should(($body) => {
        expect($body.find(`.cctc-sdv-badge[data-field="${field}"]`).text()).not.to.contain(text)
    })
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I enter {string} as the SDV query for the field {string}
 * @param {string} text - query text
 * @param {string} field - variable name of the field
 * @description types the monitor query into the box opened by the field's 'Raise query' button
 */
Given('I enter {string} as the SDV query for the field {string}', (text, field) => {
    cy.get(`#cctc-sdv-raise-text-${field}`).clear().type(text)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I select the SDV requirement {string} for the field {string}
 * @param {string} requirement - 'required', 'optional' or 'excluded'
 * @param {string} field - variable name of the field
 * @description changes the field's SDV requirement from its badge on the data entry form (confirm dialog is accepted)
 */
Given('I select the SDV requirement {string} for the field {string}', (requirement, field) => {
    cy.on('window:confirm', () => true)
    cy.get(`.cctc-sdv-badge[data-field="${field}"] select.cctc-sdv-plan-select`).select(requirement)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I select the SDV plan requirement {string} for the field {string}
 * @param {string} requirement - 'required', 'optional' or 'excluded'
 * @param {string} field - variable name of the field
 * @description changes the field's SDV requirement on the SDV Plan page (confirm dialog is accepted)
 */
Given('I select the SDV plan requirement {string} for the field {string}', (requirement, field) => {
    cy.on('window:confirm', () => true)
    const select = `select.cctc-sdv-plan-select[data-field="${field}"]`
    // a form with no required fields starts collapsed: open its section first, as a user would
    cy.get(select).closest('details').then(($details) => {
        if (!$details.prop('open')) cy.wrap($details).find('summary').first().click()
    })
    cy.get(select).should('be.visible').select(requirement)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should see the SDV form status {string}
 * @param {string} status - e.g. 'SDV pending', 'SDV in progress', 'SDV complete', 'SDV not required', 'Re-verification required'
 * @description verifies the form's SDV status shown in the SDV panel
 */
Given('I should see the SDV form status {string}', (status) => {
    cy.get('#cctc-sdv-form-status').should('have.text', status)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should see the SDV message {string}
 * @param {string} text - success or error message
 * @description verifies the message shown in the SDV panel after an action
 */
Given('I should see the SDV message {string}', (text) => {
    cy.get('#cctc-sdv-message').should('be.visible').and('contain', text)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I enter {string} as the SDV reason
 * @param {string} text - reason text
 * @description types the reason in the open 'not required' or 'reopen' reason box
 */
Given('I enter {string} as the SDV reason', (text) => {
    cy.get('.cctc-sdv-reason:visible textarea').clear().type(text)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I select the SDV response {string} for the query on the field {string}
 * @param {string} response - one of the response codes
 * @param {string} field - variable name of the queried field
 * @description chooses the site response for the field's open monitor query
 */
Given('I select the SDV response {string} for the query on the field {string}', (response, field) => {
    cy.get(`#cctc-sdv-queries tr[data-field="${field}"] select.cctc-sdv-response`).select(response)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I enter {string} as the SDV response comment for the field {string}
 * @param {string} text - comment
 * @param {string} field - variable name of the queried field
 * @description types the response comment for the field's open monitor query
 */
Given('I enter {string} as the SDV response comment for the field {string}', (text, field) => {
    cy.get(`#cctc-sdv-queries tr[data-field="${field}"] textarea[id^=cctc-sdv-response-comment-]`).clear().type(text)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I enter {string} as the SDV re-raise text for the field {string}
 * @param {string} text - new query text
 * @param {string} field - variable name of the queried field
 * @description replaces the query text used when re-raising the field's query
 */
Given('I enter {string} as the SDV re-raise text for the field {string}', (text, field) => {
    cy.get(`#cctc-sdv-queries tr[data-field="${field}"] textarea[id^=cctc-sdv-reraise-text-]`).clear().type(text)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I click on the SDV query button labeled {string} for the field {string}
 * @param {string} label - e.g. 'Send response', 'Accept', 'Re-raise', 'Close query'
 * @param {string} field - variable name of the queried field
 * @description clicks a button in the field's row of the SDV query table
 */
Given('I click on the SDV query button labeled {string} for the field {string}', (label, field) => {
    cy.get(`#cctc-sdv-queries tr[data-field="${field}"]`).contains('button', label).click()
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should see {int} row(s) in the SDV dashboard
 * @param {int} count - number of form rows
 * @description verifies the number of rows in the SDV dashboard forms table
 */
Given('I should see {int} row(s) in the SDV dashboard', (count) => {
    cy.get('#cctc-sdv-forms-table tr[data-record]').should('have.length', count)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should NOT see the record {string} in the SDV dashboard
 * @param {string} record - record id
 * @description verifies the record does not appear in the SDV dashboard forms table
 */
Given('I should NOT see the record {string} in the SDV dashboard', (record) => {
    cy.get(`#cctc-sdv-forms-table tr[data-record="${record}"]`).should('not.exist')
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I untick {string} for the SDV query on the field {string}
 * @param {string} label - text of the checkbox label in the query's action cell, e.g. 'and verify field'
 * @param {string} field - variable name of the queried field
 * @description unticks a checkbox in the field's row of the SDV query table, e.g. so 'Accept' does not verify the field
 */
Given('I untick {string} for the SDV query on the field {string}', (label, field) => {
    cy.get(`#cctc-sdv-queries tr[data-field="${field}"]`).contains('label', label).find('input[type=checkbox]').uncheck()
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should see {int} row(s) in the SDV queries list
 * @param {int} count - number of query rows
 * @description verifies the number of rows in the Queries tab of the SDV dashboard (0 when no query matches)
 */
Given('I should see {int} row(s) in the SDV queries list', (count) => {
    cy.get('#cctc-sdv-queries-table tr[data-query-id]').should('have.length', count)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I select {string} in the SDV filter {string}
 * @param {string} option - option text to choose
 * @param {string} name - the filter's name, as in the page URL, e.g. 'qstatus', 'response', 'status', 'form'
 * @description chooses an option in an SDV dashboard filter dropdown, which applies the filters straight away
 */
Given('I select {string} in the SDV filter {string}', (option, name) => {
    cy.get(`form select[name="${name}"]`).select(option)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I enter {string} in the SDV filter {string}
 * @param {string} text - text to type
 * @param {string} name - the filter's name, as in the page URL, e.g. 'text', 'record', 'field'
 * @description types into an SDV dashboard filter text box (click 'Apply filters' afterwards)
 */
Given('I enter {string} in the SDV filter {string}', (text, name) => {
    cy.get(`form input[name="${name}"]`).clear().type(text)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should see the following rows at the top of the SDV history:
 *   | User       | Action                   | Field | Status                 | Detail |
 *   | test_user4 | Form marked SDV complete |       | in_progress → complete |        |
 * @param {DataTable} dataTable - a header row of history column names (any of User, Action, Field, Status, Detail;
 *   When is left out because it holds the time of the run), then the expected rows, newest first
 * @description checks the form's SDV history table (opened with 'Show history'): its first rows must match the given
 *   rows in order, each named column exactly (an empty cell means the column must be empty)
 */
Given('I should see the following rows at the top of the SDV history:', (dataTable) => {
    const expected = dataTable.hashes()
    cy.get('#cctc-sdv-history-table tr').should(($rows) => {
        const headers = [...$rows[0].querySelectorAll('th')].map((th) => th.textContent.trim())
        expect($rows.length - 1, 'SDV history rows').to.be.at.least(expected.length)
        expected.forEach((row, i) => {
            const cells = [...$rows[i + 1].querySelectorAll('td')].map((td) => td.textContent.trim())
            Object.entries(row).forEach(([column, value]) => {
                const index = headers.indexOf(column)
                expect(index, `SDV history column "${column}"`).to.be.at.least(0)
                expect(cells[index], `SDV history row ${i + 1}, ${column}`).to.equal(value.trim())
            })
        })
    })
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should see the field {string} as read-only for SDV
 * @param {string} field - variable name of the field
 * @description verifies the SDV module has made the field's row on the data entry form read-only (monitors and data
 *   managers, unless 'Do not make form fields read-only' is set)
 */
Given('I should see the field {string} as read-only for SDV', (field) => {
    cy.get('#cctc-sdv-panel').should('exist')
    cy.get(`#${field}-tr`).should('have.class', 'cctc-sdv-readonly')
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should NOT see the field {string} as read-only for SDV
 * @param {string} field - variable name of the field
 * @description verifies the SDV module has left the field's row on the data entry form editable
 */
Given('I should NOT see the field {string} as read-only for SDV', (field) => {
    cy.get('#cctc-sdv-panel').should('exist')
    cy.get(`#${field}-tr`).should('not.have.class', 'cctc-sdv-readonly')
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should see the Save buttons on the form
 * @description verifies the data entry form's Save buttons are shown
 */
Given('I should see the Save buttons on the form', () => {
    cy.get('#cctc-sdv-panel').should('exist')
    cy.get('#__SUBMITBUTTONS__-tr').should('be.visible')
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should NOT see the Save buttons on the form
 * @description verifies the SDV module has hidden the data entry form's Save buttons (monitors and data managers,
 *   unless 'Do not hide the form's Save and Cancel buttons' is set)
 */
Given('I should NOT see the Save buttons on the form', () => {
    cy.get('#cctc-sdv-panel').should('exist')
    // REDCap leaves the row out entirely for users with read-only form rights, so a missing row also passes
    cy.get('body').should(($body) => {
        expect($body.find('#__SUBMITBUTTONS__-tr:visible')).to.have.length(0)
    })
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I select the SDV plan requirement {string} for all fields on the form {string}
 * @param {string} option - option text, e.g. 'Required', 'Optional', 'Excluded', 'Default (from action tags)'
 * @param {string} form - the form's unique name, e.g. 'text_validation'
 * @description sets every field on the form to one SDV requirement on the SDV Plan page (confirm dialog is accepted)
 */
Given('I select the SDV plan requirement {string} for all fields on the form {string}', (option, form) => {
    cy.on('window:confirm', () => true)
    const select = `select.cctc-sdv-plan-form-select[data-instrument="${form}"]`
    // a form with no required fields starts collapsed: open its section first, as a user would
    cy.get(select).closest('details').then(($details) => {
        if (!$details.prop('open')) cy.wrap($details).find('summary').first().click()
    })
    cy.get(select).should('be.visible').select(option)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should see the SDV plan message {string}
 * @param {string} text - message text
 * @description verifies the message shown on the SDV Plan page after a change
 */
Given('I should see the SDV plan message {string}', (text) => {
    cy.get('#cctc-sdv-plan-message').should('be.visible').and('contain', text)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should see the SDV plan open-forms count {int} for the form {string}
 * @param {int} count - number of forms still open (SDV pending, in progress or re-verification required)
 * @param {string} form - the form's unique name, e.g. 'text_validation'
 * @description verifies the SDV Plan page reports how many forms are still open on a form whose fields are all
 *   excluded from SDV
 */
Given('I should see the SDV plan open-forms count {int} for the form {string}', (count, form) => {
    cy.get(`.cctc-sdv-plan-open-forms[data-instrument="${form}"]`)
        .should('be.visible')
        .and('have.attr', 'data-count', String(count))
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should NOT see the SDV plan open-forms count for the form {string}
 * @param {string} form - the form's unique name, e.g. 'text_validation'
 * @description verifies the SDV Plan page shows no open-forms count for the form (some field on it is not excluded,
 *   or no form of it is still open)
 */
Given('I should NOT see the SDV plan open-forms count for the form {string}', (form) => {
    cy.get('#cctc-sdv-plan-message').should('exist')
    cy.get(`.cctc-sdv-plan-open-forms[data-instrument="${form}"]`).should('not.exist')
})


// Finds the SDV dashboard forms-table row for a form instance and checks its SDV status. event is null for a classic
// project; otherwise the Event cell must be the event name, optionally followed by its arm, e.g. "Event 2 (Arm 1: Arm 1)".
const dashboardColumn = ($rows, name) => [...$rows[0].querySelectorAll('th')].map((th) => th.textContent.trim()).indexOf(name)

function dashboardRow($rows, record, event, form, instance) {
    const col = (name) => dashboardColumn($rows, name)
    return [...$rows].slice(1).find((tr) => {
        const cells = [...tr.querySelectorAll('td')].map((td) => td.textContent.trim())
        const eventCell = cells[col('Event')] ?? ''
        return cells[col('Record')] === record && cells[col('Form')] === form && cells[col('Instance')] === String(instance)
            && (event === null || eventCell === event || eventCell.startsWith(`${event} (`))
    })
}

const dashboardRowName = (record, event, form, instance) =>
    `dashboard row for record ${record}${event ? ', ' + event : ''}, ${form} #${instance}`

function checkDashboardStatus(status, record, event, form, instance) {
    cy.get('#cctc-sdv-forms-table tr').should(($rows) => {
        const match = dashboardRow($rows, record, event, form, instance)
        expect(match, dashboardRowName(record, event, form, instance)).to.exist
        expect(match.querySelectorAll('td')[dashboardColumn($rows, 'SDV status')].textContent).to.contain(status)
    })
}


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I open the form from the SDV dashboard for the record {string} event {string} form {string} instance {int}
 * @param {string} record - record id
 * @param {string} event - event name as shown on the dashboard, without its arm, e.g. 'Event 2'
 * @param {string} form - form name as shown on the dashboard, e.g. 'Text Validation'
 * @param {int} instance - form instance (1 for a form that does not repeat)
 * @description clicks the record link in the matching row of the SDV dashboard forms table, which opens that form
 */
Given('I open the form from the SDV dashboard for the record {string} event {string} form {string} instance {int}', (record, event, form, instance) => {
    openFromDashboard(record, event, form, instance)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I open the form from the SDV dashboard for the record {string} form {string} instance {int}
 * @param {string} record - record id
 * @param {string} form - form name as shown on the dashboard, e.g. 'Data Types'
 * @param {int} instance - form instance (1 for a form that does not repeat)
 * @description clicks the record link in the matching row of the SDV dashboard forms table, in a classic project.
 * In a longitudinal project use the step with an event, since the same form instance appears once per event.
 */
Given('I open the form from the SDV dashboard for the record {string} form {string} instance {int}', (record, form, instance) => {
    openFromDashboard(record, null, form, instance)
})

function openFromDashboard(record, event, form, instance) {
    cy.get('#cctc-sdv-forms-table tr')
        .should(($rows) => { expect(dashboardRow($rows, record, event, form, instance), dashboardRowName(record, event, form, instance)).to.exist })
        .then(($rows) => { cy.wrap(dashboardRow($rows, record, event, form, instance)).find('td a').first().click() })
    cy.get('#cctc-sdv-panel').should('exist')
}


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should see the SDV dashboard status {string} for the record {string} form {string} instance {int}
 * @param {string} status - e.g. 'SDV pending', 'SDV complete', 'Re-verification required'
 * @param {string} record - record id
 * @param {string} form - form name as shown on the dashboard, e.g. 'Text Validation'
 * @param {int} instance - form instance (1 for a form that does not repeat)
 * @description verifies the SDV status of one form instance in the SDV dashboard forms table, in a classic project.
 * In a longitudinal project use the step with an event, since the same form instance appears once per event.
 */
Given('I should see the SDV dashboard status {string} for the record {string} form {string} instance {int}', (status, record, form, instance) => {
    checkDashboardStatus(status, record, null, form, instance)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should see the SDV dashboard status {string} for the record {string} event {string} form {string} instance {int}
 * @param {string} status - e.g. 'SDV pending', 'SDV complete', 'Re-verification required'
 * @param {string} record - record id
 * @param {string} event - event name as shown on the dashboard, without its arm, e.g. 'Event 2'
 * @param {string} form - form name as shown on the dashboard, e.g. 'Text Validation'
 * @param {int} instance - form instance (1 for a form that does not repeat)
 * @description verifies the SDV status of one form instance in one event in the SDV dashboard forms table
 */
Given('I should see the SDV dashboard status {string} for the record {string} event {string} form {string} instance {int}', (status, record, event, form, instance) => {
    checkDashboardStatus(status, record, event, form, instance)
})


// minimal RFC 4180 CSV parser: quoted cells may hold commas, quotes ("") and line breaks
const parseCsv = (text) => {
    const rows = []
    let row = [], cell = '', quoted = false
    for (let i = 0; i < text.length; i++) {
        const c = text[i]
        if (quoted) {
            if (c === '"' && text[i + 1] === '"') { cell += '"'; i++ }
            else if (c === '"') quoted = false
            else cell += c
        } else if (c === '"') quoted = true
        else if (c === ',') { row.push(cell); cell = '' }
        else if (c === '\n' || c === '\r') {
            if (c === '\r' && text[i + 1] === '\n') i++
            row.push(cell); rows.push(row); row = []; cell = ''
        } else cell += c
    }
    if (cell !== '' || row.length) { row.push(cell); rows.push(row) }
    return rows
}


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should see the following rows in the SDV export {string}:
 *   | record | form            | sdv_status   |
 *   | 1-1    | text_validation | SDV complete |
 * @param {string} label - the export link's label on the current dashboard tab, 'Export all' or 'Export (filtered)'
 * @param {DataTable} dataTable - a header row of CSV column names, then the rows the export must contain
 * @description downloads the CSV export of the current SDV dashboard tab and verifies that every given row matches a
 *   row of the export in the named columns (exactly; other columns are ignored)
 */
Given('I should see the following rows in the SDV export {string}:', (label, dataTable) => {
    const expected = dataTable.hashes()
    cy.contains('a', label).invoke('attr', 'href').then((href) => {
        cy.request(href).then((resp) => {
            const [header, ...rows] = parseCsv(resp.body.replace(/^﻿/, ''))
            const records = rows.filter((r) => r.length > 1).map((r) => Object.fromEntries(header.map((h, i) => [h, r[i]])))
            expected.forEach((exp) => {
                const found = records.some((rec) => Object.entries(exp).every(([k, v]) => {
                    expect(header, 'SDV export columns').to.include(k)
                    return rec[k] === v
                }))
                expect(found, `SDV export row ${JSON.stringify(exp)}`).to.be.true
            })
        })
    })
})


/**
 * @module ExternalModule
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I close the dialog box for the external module {string}
 * @param {string} name - Name of external module
 * @description Close the dialog box for the external module
 */
Given("I close the dialog box for the external module {string}", (name) => {
    cy.get('.modal-dialog').contains(name).parents('div[class="modal-header"]').within(() => {
        cy.get('button[class=close]').click()
    })
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should see the field {string} made read-only by its @READONLY action tag
 * @param {string} field - variable name of the field
 * @description verifies REDCap has made the field read-only because of its @READONLY action tag: its row has the
 *   tag's class and its input is disabled
 */
Given('I should see the field {string} made read-only by its @READONLY action tag', (field) => {
    cy.get(`#${field}-tr`).should('have.class', '@READONLY')
    cy.get(`#${field}-tr [name="${field}"]`).should('be.disabled')
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should see the SDV controls for the field {string} usable and not faded
 * @param {string} field - variable name of the field
 * @description verifies that the buttons and drop-downs in the field's SDV badge are shown and enabled, and that no
 *   CSS filter (such as REDCap's fade of a @READONLY row) applies to the badge or any element around it. Wait about 3
 *   seconds after the form opens first: REDCap disables a @READONLY row again 100, 1000 and 2000 ms after load.
 */
Given('I should see the SDV controls for the field {string} usable and not faded', (field) => {
    cy.get(`.cctc-sdv-badge[data-field="${field}"]`).should(($badge) => {
        const badge = $badge[0]
        for (let n = badge; n && n.nodeType === 1; n = n.parentElement) {
            expect(getComputedStyle(n).filter, `CSS filter on ${n.tagName}${n.id ? '#' + n.id : ''}`).to.eq('none')
        }
        const controls = badge.querySelectorAll('button, select')
        expect(controls.length, 'SDV buttons and drop-downs').to.be.greaterThan(0)
        controls.forEach((c) => {
            const name = `${c.tagName} "${c.textContent.trim().substring(0, 30)}"`
            expect(c.disabled, `${name} disabled`).to.eq(false)
            expect(getComputedStyle(c).display, `${name} display`).not.to.eq('none')
        })
    })
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I should see the auto-complete drop-down for the field {string} showing {string}
 * @param {string} field - variable name of a drop-down field with auto-complete
 * @param {string} text - label of the field's saved choice
 * @description verifies REDCap built the field's auto-complete box from the field's own drop-down, not from the SDV
 *   plan drop-down in the field's SDV badge: the box shows the saved choice, and only the field's drop-down is set up
 */
Given('I should see the auto-complete drop-down for the field {string} showing {string}', (field, text) => {
    cy.get(`#rc-ac-input_${field}`).should('have.value', text)
    cy.get(`select[name="${field}"]`).should('have.class', 'rc-autocomplete-enabled')
    cy.get(`.cctc-sdv-badge[data-field="${field}"] select`).should('exist').and('not.have.class', 'rc-autocomplete-enabled')
})
