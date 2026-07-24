const BREAK_REMINDER_ALARM = 'officeSuiteDailyBreakReminder';
const BREAK_REMINDER_KEY = 'officeSuiteBreakReminder';
const PROFILE_REMINDER_ALARM = 'officeSuiteHourlyProfileReminder';
const PROFILE_REMINDER_KEY = 'officeSuiteProfileReminder';
const PROFILE_REMINDER_STATUS_KEY = 'officeSuiteProfileReminderStatus';
const PROFILE_REMINDER_INTERVAL_MINUTES = 60;
const PROFILE_FIRST_REMINDER_DELAY_MINUTES = 1;
const PROFILE_SYNC_ALARM = 'officeSuiteProfileReminderSync';
const PROFILE_SYNC_INTERVAL_MINUTES = 15;
const SESSION_KEY = 'officeSuiteSession';
const FIREBASE_API_KEY = 'AIzaSyBXZGXWJgIvpFjNcbnLi0WOICQGdgzXJgM';
const FIRESTORE_BASE =
  'https://firestore.googleapis.com/v1/projects/get-estimates-pk/databases/(default)/documents';
const TOKEN_BASE = 'https://securetoken.googleapis.com/v1';

function localDayKey(date = new Date()) {
  const pad = (value) => String(value).padStart(2, '0');
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;
}

function nextBreakReminderTime(now = new Date()) {
  const reminder = new Date(now);
  reminder.setHours(12, 55, 0, 0);
  if (reminder <= now) reminder.setDate(reminder.getDate() + 1);
  return reminder;
}

async function scheduleBreakReminder() {
  await chrome.alarms.clear(BREAK_REMINDER_ALARM);
  chrome.alarms.create(BREAK_REMINDER_ALARM, {
    when: nextBreakReminderTime().getTime(),
    periodInMinutes: 24 * 60,
  });
}

async function sendBreakReminder() {
  const now = new Date();
  const reminder = {
    dayKey: localDayKey(now),
    createdAt: now.toISOString(),
    validUntil: new Date(
      now.getFullYear(),
      now.getMonth(),
      now.getDate(),
      13,
      0,
      0,
      0,
    ).toISOString(),
  };
  await chrome.storage.local.set({ [BREAK_REMINDER_KEY]: reminder });
  await chrome.notifications.create(`break-reminder:${reminder.dayKey}`, {
    type: 'basic',
    iconUrl:
      'data:image/svg+xml;charset=UTF-8,' +
      encodeURIComponent(
        '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128">' +
          '<rect width="128" height="128" rx="28" fill="#175241"/>' +
          '<circle cx="64" cy="64" r="39" fill="#ffffff"/>' +
          '<path d="M64 38v28l19 12" fill="none" stroke="#1fa45d" stroke-width="9" stroke-linecap="round"/>' +
          '<circle cx="64" cy="64" r="5" fill="#175241"/>' +
        '</svg>',
      ),
    title: 'Break starts in 5 minutes',
    message: 'Wrap up your current task. Your daily break starts at 1:00 PM.',
    priority: 2,
  });
}

function nextProfileReminderTime(checkInAt, now = new Date()) {
  const checkInMs = new Date(checkInAt).getTime();
  if (!Number.isFinite(checkInMs)) {
    return now.getTime() + PROFILE_REMINDER_INTERVAL_MINUTES * 60 * 1000;
  }
  const intervalMs = PROFILE_REMINDER_INTERVAL_MINUTES * 60 * 1000;
  const elapsedMs = Math.max(0, now.getTime() - checkInMs);
  const completedIntervals = Math.floor(elapsedMs / intervalMs);
  return checkInMs + (completedIntervals + 1) * intervalMs;
}

async function clearProfileReminder() {
  await chrome.alarms.clear(PROFILE_REMINDER_ALARM);
  await chrome.storage.local.remove([
    PROFILE_REMINDER_KEY,
    PROFILE_REMINDER_STATUS_KEY,
  ]);
}

function decodeFirestoreValue(value) {
  if (!value || typeof value !== 'object') return null;
  if ('nullValue' in value) return null;
  if ('stringValue' in value) return value.stringValue;
  if ('booleanValue' in value) return value.booleanValue;
  if ('integerValue' in value) return Number(value.integerValue);
  if ('doubleValue' in value) return Number(value.doubleValue);
  if ('timestampValue' in value) return value.timestampValue;
  if ('arrayValue' in value) {
    return (value.arrayValue.values || []).map(decodeFirestoreValue);
  }
  if ('mapValue' in value) return decodeFirestoreFields(value.mapValue.fields || {});
  return null;
}

function decodeFirestoreFields(fields = {}) {
  return Object.fromEntries(
    Object.entries(fields).map(([key, value]) => [key, decodeFirestoreValue(value)]),
  );
}

function missingProfileFields(userDoc = {}) {
  const fields = [
    ['Full name', userDoc.fullName || userDoc.name],
    ['Phone', userDoc.phone],
    ['CNIC', userDoc.cnic],
    ['Bank name', userDoc.bankName || userDoc.bank || userDoc.bankTitle],
    ['Account number', userDoc.accountNumber || userDoc.accountNo || userDoc.iban],
    ['Date of birth', userDoc.dateOfBirth || userDoc.dob || userDoc.birthday],
    ['Address', userDoc.address],
    ['Profile photo', userDoc.photoUrl || userDoc.profilePhotoUrl],
  ];
  return fields
    .filter(([, value]) => value === null || value === undefined || String(value).trim() === '')
    .map(([label]) => label);
}

async function requestJson(url, options = {}) {
  const response = await fetch(url, options);
  const payload = await response.json().catch(() => ({}));
  if (!response.ok) {
    throw new Error(payload?.error?.message || `Request failed (${response.status})`);
  }
  return payload;
}

async function getBackgroundSession() {
  const stored = await chrome.storage.local.get(SESSION_KEY);
  let session = stored[SESSION_KEY];
  if (!session || Date.now() > Number(session.expiresAt || 0)) return null;
  if (Date.now() <= Number(session.authTokenExpiresAt || 0) - 60_000) return session;
  if (!session.refreshToken) return null;
  const payload = await requestJson(`${TOKEN_BASE}/token?key=${FIREBASE_API_KEY}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'refresh_token',
      refresh_token: session.refreshToken,
    }),
  });
  session = {
    ...session,
    uid: payload.user_id || session.uid,
    idToken: payload.id_token,
    refreshToken: payload.refresh_token || session.refreshToken,
    authTokenExpiresAt: Date.now() + Number(payload.expires_in || 3600) * 1000,
  };
  await chrome.storage.local.set({ [SESSION_KEY]: session });
  return session;
}

async function reconcileProfileReminder() {
  const session = await getBackgroundSession();
  if (!session?.uid || !session.idToken) {
    await clearProfileReminder();
    return;
  }
  const payload = await requestJson(`${FIRESTORE_BASE}/users/${session.uid}`, {
    headers: { Authorization: `Bearer ${session.idToken}` },
  });
  const userDoc = decodeFirestoreFields(payload.fields || {});
  const missingFields = missingProfileFields(userDoc);
  const stored = await chrome.storage.local.get(PROFILE_REMINDER_KEY);
  const existingReminder = stored[PROFILE_REMINDER_KEY];
  const attendanceStatus = String(userDoc.activeAttendanceStatus || '')
    .trim()
    .toLowerCase();
  const explicitlyInactive = [
    'checkedout',
    'checked-out',
    'completed',
    'offduty',
    'off-duty',
  ].includes(attendanceStatus);
  const hasActivePointer = Boolean(
    userDoc.activeAttendanceId &&
    userDoc.activeAttendanceCheckIn &&
    !explicitlyInactive,
  );
  const canRestoreExisting = Boolean(
    existingReminder?.userId === session.uid &&
    existingReminder.checkInAt &&
    !explicitlyInactive &&
    !attendanceStatus,
  );
  const active = hasActivePointer || canRestoreExisting;
  await syncProfileReminder({
    active,
    userId: session.uid,
    employeeName: userDoc.fullName || userDoc.name || session.email || 'Employee',
    checkInAt: userDoc.activeAttendanceCheckIn || existingReminder?.checkInAt,
    missingFields,
  });
}

async function scheduleProfileSync() {
  const current = await chrome.alarms.get(PROFILE_SYNC_ALARM);
  if (!current) {
    chrome.alarms.create(PROFILE_SYNC_ALARM, {
      delayInMinutes: 1,
      periodInMinutes: PROFILE_SYNC_INTERVAL_MINUTES,
    });
  }
}

async function syncProfileReminder(payload = {}) {
  const missingFields = Array.isArray(payload.missingFields)
    ? payload.missingFields.filter(Boolean)
    : [];
  if (!payload.active || !payload.userId || missingFields.length === 0) {
    await clearProfileReminder();
    return;
  }

  const stored = await chrome.storage.local.get(PROFILE_REMINDER_KEY);
  const previousReminder = stored[PROFILE_REMINDER_KEY];
  const reminder = {
    userId: payload.userId,
    employeeName: payload.employeeName || 'Employee',
    checkInAt: payload.checkInAt,
    missingFields,
  };
  await chrome.storage.local.set({ [PROFILE_REMINDER_KEY]: reminder });
  const currentAlarm = await chrome.alarms.get(PROFILE_REMINDER_ALARM);
  const sameReminder = Boolean(
    previousReminder?.userId === reminder.userId &&
    previousReminder?.checkInAt === reminder.checkInAt,
  );
  if (!currentAlarm || !sameReminder) {
    await chrome.alarms.clear(PROFILE_REMINDER_ALARM);
    chrome.alarms.create(PROFILE_REMINDER_ALARM, {
      delayInMinutes: PROFILE_FIRST_REMINDER_DELAY_MINUTES,
      periodInMinutes: PROFILE_REMINDER_INTERVAL_MINUTES,
    });
  }
}

async function sendProfileReminder() {
  const stored = await chrome.storage.local.get(PROFILE_REMINDER_KEY);
  const reminder = stored[PROFILE_REMINDER_KEY];
  if (!reminder?.userId || !Array.isArray(reminder.missingFields) ||
      reminder.missingFields.length === 0) {
    await clearProfileReminder();
    return;
  }
  const visibleFields = reminder.missingFields.slice(0, 4);
  const remainingCount = reminder.missingFields.length - visibleFields.length;
  const fieldSummary =
    visibleFields.join(', ') +
    (remainingCount > 0 ? ` and ${remainingCount} more` : '');
  const permissionLevel = chrome.notifications.getPermissionLevel
    ? await chrome.notifications.getPermissionLevel()
    : 'granted';
  if (permissionLevel !== 'granted') {
    await chrome.storage.local.set({
      [PROFILE_REMINDER_STATUS_KEY]: {
        delivered: false,
        reason: 'Chrome notifications are not permitted.',
        checkedAt: new Date().toISOString(),
      },
    });
    return;
  }
  await chrome.notifications.create(
    `profile-reminder:${reminder.userId}:${Date.now()}`,
    {
      type: 'basic',
      iconUrl: chrome.runtime.getURL('notification-icon.svg'),
      title: 'Complete your employee profile',
      message: `Missing: ${fieldSummary}. Open Office Suite Profile to update it.`,
      priority: 2,
      requireInteraction: true,
    },
  );
  await chrome.storage.local.set({
    [PROFILE_REMINDER_STATUS_KEY]: {
      delivered: true,
      checkedAt: new Date().toISOString(),
    },
  });
}

async function restoreProfileReminder() {
  const stored = await chrome.storage.local.get(PROFILE_REMINDER_KEY);
  const reminder = stored[PROFILE_REMINDER_KEY];
  if (!reminder?.userId || !reminder.missingFields?.length) {
    await chrome.alarms.clear(PROFILE_REMINDER_ALARM);
    return;
  }
  await syncProfileReminder({
    active: true,
    ...reminder,
  });
}

chrome.runtime.onInstalled.addListener(() => {
  scheduleBreakReminder().catch(() => {});
  scheduleProfileSync().catch(() => {});
  reconcileProfileReminder().catch(() => {});
  restoreProfileReminder().catch(() => {});
});

chrome.runtime.onStartup.addListener(() => {
  scheduleBreakReminder().catch(() => {});
  scheduleProfileSync().catch(() => {});
  reconcileProfileReminder().catch(() => {});
  restoreProfileReminder().catch(() => {});
});

chrome.alarms.onAlarm.addListener((alarm) => {
  if (alarm.name === BREAK_REMINDER_ALARM) {
    sendBreakReminder().catch(() => {});
  } else if (alarm.name === PROFILE_REMINDER_ALARM) {
    reconcileProfileReminder()
      .then(sendProfileReminder)
      .catch(() => sendProfileReminder().catch(() => {}));
  } else if (alarm.name === PROFILE_SYNC_ALARM) {
    reconcileProfileReminder().catch(() => {});
  }
});

chrome.runtime.onMessage.addListener((message, _sender, sendResponse) => {
  if (message?.type !== 'syncProfileReminder') return false;
  syncProfileReminder(message.payload)
    .then(() => sendResponse({ ok: true }))
    .catch((error) => sendResponse({ ok: false, error: error.message }));
  return true;
});

scheduleBreakReminder().catch(() => {});
scheduleProfileSync().catch(() => {});
reconcileProfileReminder().catch(() => {});
restoreProfileReminder().catch(() => {});
