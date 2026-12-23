// Steps used only by the demo walkthrough in demo/. They add on-screen captions and slow the run down so the
// recorded video can be followed. They are kept out of automated_tests/ so CI and the test suite never load them.
const { Given, AfterStep } = require('@badeball/cypress-cucumber-preprocessor')

// The demo reuses the module's own SDV steps and save hooks. Step definitions are found from the feature's folder, so
// a feature in demo/ would not load automated_tests/step_definitions/ by itself.
require('../../automated_tests/step_definitions/external_module.js')

// Pause after each step of a @demo scenario, and how long a new caption stays on screen before the next step.
// Override with e.g. CYPRESS_DEMO_PACE_MS=800 CYPRESS_DEMO_CAPTION_MS=2500.
const PACE_MS = Number(Cypress.env('DEMO_PACE_MS') ?? 1200)
const CAPTION_MS = Number(Cypress.env('DEMO_CAPTION_MS') ?? 3500)

const CAPTION_ID = 'cctc-sdv-demo-caption'
let currentCaption = null

const showCaption = (doc, title, text) => {
    let el = doc.getElementById(CAPTION_ID)
    if (!el) {
        el = doc.createElement('div')
        el.id = CAPTION_ID
        el.setAttribute('style', [
            'position:fixed', 'left:50%', 'top:12px', 'transform:translateX(-50%)', 'z-index:2147483647',
            'max-width:80%', 'padding:14px 22px', 'border-radius:10px', 'background:rgba(20,32,56,0.92)',
            'color:#fff', 'font:18px/1.4 -apple-system,Segoe UI,Helvetica,Arial,sans-serif',
            'box-shadow:0 6px 24px rgba(0,0,0,0.35)', 'pointer-events:none', 'text-align:center',
        ].join(';'))
        doc.body.appendChild(el)
    }
    el.innerHTML = ''
    if (title) {
        const t = doc.createElement('div')
        t.setAttribute('style', 'font-weight:700;font-size:15px;letter-spacing:0.04em;text-transform:uppercase;color:#9ec5ff;margin-bottom:4px')
        t.textContent = title
        el.appendChild(t)
    }
    const body = doc.createElement('div')
    body.textContent = text
    el.appendChild(body)
}

const isDemoScenario = (pickle) => (pickle.tags || []).some((t) => t.name === '@demo')


// Every new page starts without the caption, so draw it again as soon as each page loads.
Cypress.on('window:load', (win) => {
    if (currentCaption && win.document.body) showCaption(win.document, currentCaption.title, currentCaption.text)
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example (hook) runs after every step of a scenario tagged @demo
 * @param {object} options - the hook options; pickle.tags says whether the scenario is a demo scene
 * @description pauses so viewers can follow each step. Setup scenarios have no @demo tag and run at full speed.
 */
AfterStep(function ({ pickle }) {
    if (isDemoScenario(pickle)) cy.wait(PACE_MS, { log: false })
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I show the demo caption {string} titled {string}
 * @param {string} text - the caption text
 * @param {string} title - a short heading shown above the caption, e.g. 'Step 2 - Verify fields'
 * @description shows a caption bar at the bottom of the page and holds it on screen for DEMO_CAPTION_MS. The caption
 *   stays until the next caption step, and comes back after each page load.
 */
Given('I show the demo caption {string} titled {string}', (text, title) => {
    currentCaption = { title, text }
    cy.document({ log: false }).then((doc) => showCaption(doc, title, text))
    cy.wait(CAPTION_MS, { log: false })
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I show the demo caption {string}
 * @param {string} text - the caption text
 * @description same as the titled caption step, keeping the current title
 */
Given('I show the demo caption {string}', (text) => {
    const title = currentCaption ? currentCaption.title : ''
    currentCaption = { title, text }
    cy.document({ log: false }).then((doc) => showCaption(doc, title, text))
    cy.wait(CAPTION_MS, { log: false })
})


/**
 * @module SourceDataVerification
 * @author Mintoo Xavier <min2xavier@gmail.com>
 * @example I hide the demo caption
 * @description removes the caption bar, e.g. before logging out and in as another user
 */
Given('I hide the demo caption', () => {
    currentCaption = null
    cy.document({ log: false }).then((doc) => {
        const el = doc.getElementById(CAPTION_ID)
        if (el) el.remove()
    })
})
