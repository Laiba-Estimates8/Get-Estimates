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
      runtime: {
        sendMessage: async () => ({ ok: true }),
      },
      storage: {
        local: {
          get: async () => ({}),
          set: async () => {},
          remove: async () => {},
        },
        onChanged: {
          addListener() {},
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
  assert.match(source, /Office Suite Attendance & Fines/);
  assert.match(source, /PRESENT DAYS/);
  assert.match(source, /ATTENDANCE DETAILS/);
  assert.match(source, /Private employee record - Office Suite/);
  assert.match(source, /chrome\.downloads\.download\(\{/);
  assert.match(source, /saveAs: true/);
  assert.match(html, /v2\.0\.46/);
  assert.match(html, /id="breakReminderModal"/);
  assert.match(source, /chrome\.storage\.onChanged\.addListener/);
  assert.match(source, /function pdfGetEstimatesLogo\(x, y\)/);
  assert.match(source, /GET ESTIMATES/);
  assert.match(source, /GET SMART, GET ESTIMATES/);
  assert.match(source, /function missingProfileFields\(userDoc\)/);
  assert.match(source, /type: 'syncProfileReminder'/);
});

test('background schedules and publishes the five-minute break reminder', async () => {
  let createdAlarm = null;
  const createdAlarms = new Map();
  let alarmListener = null;
  let messageListener = null;
  let storedReminder = null;
  let notification = null;
  const storageState = {
    officeSuiteSession: {
      uid: 'employee-1',
      email: 'employee@getestimates.pk',
      idToken: 'valid-token',
      refreshToken: 'refresh-token',
      expiresAt: Date.now() + 86400000,
      authTokenExpiresAt: Date.now() + 3600000,
    },
  };
  const context = {
    chrome: {
      alarms: {
        clear: async () => true,
        get: async () => null,
        create: (name, options) => {
          createdAlarm = { name, options };
          createdAlarms.set(name, options);
        },
        onAlarm: { addListener: (listener) => { alarmListener = listener; } },
      },
      runtime: {
        getURL: (pathName) => `chrome-extension://test/${pathName}`,
        onInstalled: { addListener() {} },
        onStartup: { addListener() {} },
        onMessage: { addListener: (listener) => { messageListener = listener; } },
      },
      storage: {
        local: {
          get: async (key) => ({ [key]: storageState[key] }),
          set: async (value) => {
            Object.assign(storageState, value);
            storedReminder = value;
          },
          remove: async (key) => { delete storageState[key]; },
        },
      },
      notifications: {
        getPermissionLevel: async () => 'granted',
        create: async (id, options) => { notification = { id, options }; },
      },
    },
    Date,
    encodeURIComponent,
    fetch: async () => ({
      ok: true,
      json: async () => ({
        fields: {
          fullName: { stringValue: 'Laiba Akram' },
          activeAttendanceId: { stringValue: 'attendance-1' },
          activeAttendanceCheckIn: {
            timestampValue: new Date(Date.now() - 5 * 60000).toISOString(),
          },
          activeAttendanceStatus: { stringValue: 'Present' },
        },
      }),
    }),
    URLSearchParams,
  };
  vm.createContext(context);
  const source = fs.readFileSync(path.join(__dirname, 'background.js'), 'utf8');
  vm.runInContext(source, context, { filename: 'background.js' });
  await new Promise((resolve) => setImmediate(resolve));

  assert.equal(
    createdAlarms.get('officeSuiteDailyBreakReminder').periodInMinutes,
    1440,
  );
  const sameDay = context.nextBreakReminderTime(new Date(2026, 6, 23, 12, 50));
  assert.equal(sameDay.getHours(), 12);
  assert.equal(sameDay.getMinutes(), 55);
  const nextDay = context.nextBreakReminderTime(new Date(2026, 6, 23, 13, 0));
  assert.equal(nextDay.getDate(), 24);
  alarmListener({ name: 'officeSuiteDailyBreakReminder' });
  await new Promise((resolve) => setImmediate(resolve));
  assert.ok(storedReminder.officeSuiteBreakReminder);
  assert.equal(notification.options.title, 'Break starts in 5 minutes');

  messageListener({
    type: 'syncProfileReminder',
    payload: {
      active: true,
      userId: 'employee-1',
      employeeName: 'Laiba Akram',
      checkInAt: new Date(Date.now() - 5 * 60000).toISOString(),
      missingFields: ['Phone', 'CNIC'],
    },
  }, null, () => {});
  await new Promise((resolve) => setImmediate(resolve));
  assert.equal(createdAlarm.name, 'officeSuiteHourlyProfileReminder');
  assert.equal(createdAlarm.options.delayInMinutes, 1);
  assert.equal(createdAlarm.options.periodInMinutes, 60);
  alarmListener({ name: 'officeSuiteHourlyProfileReminder' });
  await new Promise((resolve) => setImmediate(resolve));
  await new Promise((resolve) => setImmediate(resolve));
  assert.equal(notification.options.title, 'Complete your employee profile');
  assert.match(notification.options.message, /Phone, CNIC/);
  assert.equal(notification.options.requireInteraction, true);
  assert.equal(
    notification.options.iconUrl,
    'chrome-extension://test/notification-icon.svg',
  );
});

test('background reconciles profile reminders without an open popup', async () => {
  let alarmListener = null;
  let notification = null;
  const now = Date.now();
  const storageState = {
    officeSuiteSession: {
      uid: 'employee-closed-popup',
      email: 'employee@getestimates.pk',
      idToken: 'valid-token',
      refreshToken: 'refresh-token',
      expiresAt: now + 86400000,
      authTokenExpiresAt: now + 3600000,
    },
  };
  const context = {
    chrome: {
      alarms: {
        clear: async () => true,
        get: async () => ({ name: 'officeSuiteProfileReminderSync' }),
        create() {},
        onAlarm: { addListener: (listener) => { alarmListener = listener; } },
      },
      runtime: {
        getURL: (pathName) => `chrome-extension://test/${pathName}`,
        onInstalled: { addListener() {} },
        onStartup: { addListener() {} },
        onMessage: { addListener() {} },
      },
      storage: {
        local: {
          get: async (key) => ({ [key]: storageState[key] }),
          set: async (value) => Object.assign(storageState, value),
          remove: async (key) => { delete storageState[key]; },
        },
      },
      notifications: {
        getPermissionLevel: async () => 'granted',
        create: async (id, options) => { notification = { id, options }; },
      },
    },
    Date,
    encodeURIComponent,
    URLSearchParams,
    fetch: async () => ({
      ok: true,
      json: async () => ({
        fields: {
          fullName: { stringValue: 'Closed Popup Employee' },
          activeAttendanceId: { stringValue: 'attendance-1' },
          activeAttendanceCheckIn: { timestampValue: new Date(now - 3600000).toISOString() },
          activeAttendanceStatus: { stringValue: 'OnDuty' },
        },
      }),
    }),
  };
  vm.createContext(context);
  const source = fs.readFileSync(path.join(__dirname, 'background.js'), 'utf8');
  vm.runInContext(source, context, { filename: 'background.js' });
  await new Promise((resolve) => setImmediate(resolve));

  assert.ok(storageState.officeSuiteProfileReminder);
  alarmListener({ name: 'officeSuiteHourlyProfileReminder' });
  await new Promise((resolve) => setImmediate(resolve));
  await new Promise((resolve) => setImmediate(resolve));
  assert.equal(notification.options.title, 'Complete your employee profile');
  assert.match(notification.options.message, /Phone, CNIC/);
});
