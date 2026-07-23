const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');

function makeElement(id = '') {
  const listeners = new Map();
  return {
    id,
    dataset: {},
    style: { setProperty() {} },
    classList: { add() {}, remove() {}, toggle() {}, contains() { return false; } },
    appendChild() {},
    replaceChildren() {},
    addEventListener(type, listener) { listeners.set(type, listener); },
    getListener(type) { return listeners.get(type); },
    setAttribute() {},
    scrollIntoView() {},
    textContent: '',
    value: '',
  };
}

test('popup registers a working sign-in click handler without module loading', async () => {
  const elements = new Map();
  const element = (id) => {
    if (!elements.has(id)) elements.set(id, makeElement(id));
    return elements.get(id);
  };
  const body = makeElement('body');
  const document = {
    body,
    createElement: () => makeElement(),
    getElementById: element,
    querySelectorAll: () => [],
  };
  const context = {
    chrome: {
      storage: {
        local: {
          get: async () => ({}),
          set: async () => {},
          remove: async () => {},
        },
      },
    },
    console,
    document,
    fetch: async () => { throw new Error('fetch should not run during startup without a session'); },
    navigator: {},
    requestAnimationFrame: (callback) => callback(),
    setInterval: () => 1,
    clearInterval: () => {},
    setTimeout,
    clearTimeout,
    URLSearchParams,
    window: null,
  };
  context.window = context;
  vm.createContext(context);
  const source = fs.readFileSync(path.join(__dirname, 'popup.js'), 'utf8');
  vm.runInContext(source, context, { filename: 'popup.js' });
  await new Promise((resolve) => setImmediate(resolve));

  assert.equal(typeof element('loginBtn').getListener('click'), 'function');
  assert.equal(context.calculateLateArrivalFine(new Date(2026, 6, 23, 9, 15)).amount, 0);
  assert.deepEqual(
    JSON.parse(JSON.stringify(context.calculateLateArrivalFine(new Date(2026, 6, 23, 9, 16)))),
    {
      lateMinutes: 1,
      amount: 450,
      reason: 'Late arrival after 9:15 AM by 1 minute(s).',
    },
  );
  const birthday = new Date(2002, 6, 27);
  assert.equal(context.birthdayWindowInfo(birthday, new Date(2026, 6, 22)).isReminderWindow, true);
  assert.equal(context.birthdayWindowInfo(birthday, new Date(2026, 6, 23)).isReminderWindow, true);
  assert.equal(context.birthdayWindowInfo(birthday, new Date(2026, 6, 26)).isReminderWindow, true);
  assert.equal(context.birthdayWindowInfo(birthday, new Date(2026, 6, 27)).isBirthdayToday, true);
  assert.equal(context.birthdayWindowInfo(birthday, new Date(2026, 6, 21)).isReminderWindow, false);
  const pdfText = Buffer.from(context.createSimplePdf([
    'Office Suite Employee Report',
    'Attendance (July)',
  ])).toString('latin1');
  assert.match(pdfText, /^%PDF-1\.4/);
  assert.match(pdfText, /Attendance \\\(July\\\)/);
  assert.match(pdfText, /xref[\s\S]+%%EOF$/);
});

test('calendar infers absent only for missing past non-Sunday dates', () => {
  const source = fs.readFileSync(path.join(__dirname, 'popup.js'), 'utf8');

  assert.match(source, /const inferredAbsent = !doc && !isSunday && calendarDate < today;/);
  assert.match(source, /const status = inferredAbsent \? 'absent' : attendanceDayStatus\(doc\);/);
  assert.match(source, /inferredAbsent\s*\?\s*'Absent'/);
});

test('check-in persists and displays the late-arrival fine', () => {
  const source = fs.readFileSync(path.join(__dirname, 'popup.js'), 'utf8');

  assert.match(source, /lateArrivalFineAmount: lateArrivalFine\.amount/);
  assert.match(source, /type: 'late_arrival'/);
  assert.match(source, /Late arrival fine applied: PKR \$\{lateArrivalFine\.amount\}/);
  assert.match(source, /function totalFineAmount\(record\)/);
});

test('birthday celebration includes cute wishes, party emojis, and looping music', () => {
  const source = fs.readFileSync(path.join(__dirname, 'popup.js'), 'utf8');
  const html = fs.readFileSync(path.join(__dirname, 'popup.html'), 'utf8');
  const css = fs.readFileSync(path.join(__dirname, 'popup.css'), 'utf8');

  assert.match(html, /class="party-cake">🎂/);
  assert.match(html, /class="birthday-cap">🥳/);
  assert.match(html, /clapping-hands/);
  assert.match(html, /party-popper/);
  assert.match(source, /const happyBirthdayNotes = \[/);
  assert.match(source, /birthdaySoundLoopTimer = window\.setTimeout\(scheduleLoop/);
  assert.match(source, /birthdayModalWish\.textContent/);
  assert.match(source, /isReminderWindow: daysUntil >= 1 && daysUntil <= 5/);
  assert.match(source, /await ensureCurrentData\(\);\s*render\(\);\s*await showBirthdayLoginModal\(\);/);
  assert.match(source, /const BIRTHDAY_MODAL_SEEN_KEY = 'officeSuiteBirthdayModalSeen'/);
  assert.match(source, /if \(seen\[seenKey\]\) \{\s*closeBirthdayModal\(\);/);
  assert.match(source, /\[seenKey\]: true/);
  assert.match(css, /@keyframes happyClap/);
  assert.match(css, /@keyframes partyCakeBounce/);
});

test('profile offers a local monthly employee PDF download', () => {
  const source = fs.readFileSync(path.join(__dirname, 'popup.js'), 'utf8');
  const html = fs.readFileSync(path.join(__dirname, 'popup.html'), 'utf8');
  const manifest = JSON.parse(fs.readFileSync(path.join(__dirname, 'manifest.json'), 'utf8'));

  assert.ok(manifest.permissions.includes('downloads'));
  assert.match(source, /id="profileExportBtn"/);
  assert.match(source, /function employeePdfLines\(\)/);
  assert.match(source, /function createStyledEmployeePdf\(report\)/);
  assert.match(source, /Employee Attendance & Fine Report/);
  assert.match(source, /PRESENT DAYS/);
  assert.match(source, /ATTENDANCE DETAILS/);
  assert.match(source, /Private employee record - Office Suite/);
  assert.match(source, /chrome\.downloads\.download\(\{/);
  assert.match(source, /saveAs: true/);
  assert.match(html, /v2\.0\.40/);
});
