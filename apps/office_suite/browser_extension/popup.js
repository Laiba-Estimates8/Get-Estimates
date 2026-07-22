const FIREBASE = {
  apiKey: 'AIzaSyBXZGXWJgIvpFjNcbnLi0WOICQGdgzXJgM',
  projectId: 'get-estimates-pk',
  appId: '1:420021739984:web:6a521701d16e887a1a99d5',
};

const SESSION_MAX_AGE_MS = 30 * 24 * 60 * 60 * 1000;
const SESSION_KEY = 'officeSuiteSession';
const SETTINGS_KEY = 'officeSuiteExtensionSettings';
const DEFAULT_SETTINGS = {
  baseUrl: 'https://office.getestimates.pk',
};

const AUTH_BASE = 'https://identitytoolkit.googleapis.com/v1';
const TOKEN_BASE = 'https://securetoken.googleapis.com/v1';
const FIRESTORE_BASE = `https://firestore.googleapis.com/v1/projects/${FIREBASE.projectId}/databases/(default)/documents`;

const loginView = document.getElementById('loginView');
const appView = document.getElementById('appView');
const loginBtn = document.getElementById('loginBtn');
const loginMessage = document.getElementById('loginMessage');
const emailInput = document.getElementById('emailInput');
const passwordInput = document.getElementById('passwordInput');
const signOutBtn = document.getElementById('signOutBtn');
const sessionBanner = document.getElementById('sessionBanner');
const tabs = [...document.querySelectorAll('.tab')];
const tabPanels = {
  attendance: document.getElementById('attendanceTab'),
  break: document.getElementById('breakTab'),
  report: document.getElementById('reportTab'),
  fine: document.getElementById('fineTab'),
};

const state = {
  session: null,
  settings: { ...DEFAULT_SETTINGS },
  userDoc: null,
  activeAttendanceId: null,
  attendanceDocs: [],
  currentRecord: null,
  currentMonth: new Date(),
  selectedDayKey: null,
  reportDocs: [],
};

const fmt = new Intl.DateTimeFormat('en-PK', {
  dateStyle: 'medium',
  timeStyle: 'short',
});

function pad(value) {
  return String(value).padStart(2, '0');
}

function dayKey(date) {
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;
}

function monthKey(date) {
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}`;
}

function parseDayKey(key) {
  const [y, m, d] = key.split('-').map(Number);
  return new Date(y, m - 1, d);
}

function startOfDay(date) {
  return new Date(date.getFullYear(), date.getMonth(), date.getDate(), 0, 0, 0, 0);
}

function endOfDay(date) {
  return new Date(date.getFullYear(), date.getMonth(), date.getDate(), 23, 59, 59, 999);
}

function startOfMonth(date) {
  return new Date(date.getFullYear(), date.getMonth(), 1, 0, 0, 0, 0);
}

function endOfMonth(date) {
  return new Date(date.getFullYear(), date.getMonth() + 1, 0, 23, 59, 59, 999);
}

function clampText(value, fallback = '—') {
  if (value === null || value === undefined) return fallback;
  const text = String(value).trim();
  return text || fallback;
}

function toIsoTimestamp(date) {
  return date.toISOString();
}

function tsValue(date) {
  return { timestampValue: toIsoTimestamp(date) };
}

function stringValue(value) {
  return { stringValue: String(value ?? '') };
}

function boolValue(value) {
  return { booleanValue: Boolean(value) };
}

function numValue(value) {
  if (Number.isInteger(value)) return { integerValue: String(value) };
  return { doubleValue: Number(value) };
}

function nullValue() {
  return { nullValue: null };
}

function mapValue(value) {
  if (!value || typeof value !== 'object' || Array.isArray(value)) {
    return nullValue();
  }
  return { mapValue: { fields: encodeFields(value) } };
}

function arrayValue(items) {
  return {
    arrayValue: {
      values: (items || []).map((item) => encodeValue(item)),
    },
  };
}

function encodeValue(value) {
  if (value === null || value === undefined) return nullValue();
  if (value instanceof Date) return tsValue(value);
  if (Array.isArray(value)) return arrayValue(value);
  if (typeof value === 'boolean') return boolValue(value);
  if (typeof value === 'number') return numValue(value);
  if (typeof value === 'object') return mapValue(value);
  return stringValue(value);
}

function encodeFields(obj) {
  const fields = {};
  for (const [key, value] of Object.entries(obj || {})) {
    fields[key] = encodeValue(value);
  }
  return fields;
}

function decodeValue(value) {
  if (!value || typeof value !== 'object') return null;
  if (value.stringValue !== undefined) return value.stringValue;
  if (value.booleanValue !== undefined) return value.booleanValue;
  if (value.integerValue !== undefined) return Number(value.integerValue);
  if (value.doubleValue !== undefined) return Number(value.doubleValue);
  if (value.timestampValue !== undefined) return new Date(value.timestampValue);
  if (value.nullValue !== undefined) return null;
  if (value.mapValue) return decodeFields(value.mapValue.fields || {});
  if (value.arrayValue) {
    return (value.arrayValue.values || []).map((v) => decodeValue(v));
  }
  return null;
}

function decodeFields(fields) {
  const out = {};
  for (const [key, value] of Object.entries(fields || {})) {
    out[key] = decodeValue(value);
  }
  return out;
}

function firestoreDocFromRunQuery(entry) {
  const doc = entry?.document;
  if (!doc) return null;
  const fields = decodeFields(doc.fields || {});
  const name = doc.name || '';
  return {
    id: name.split('/').pop(),
    path: name,
    ...fields,
  };
}

function normalizeUrl(value) {
  return String(value || '').trim().replace(/\/+$/, '');
}

function looksLikeEmployeeId(value) {
  return /^[A-Za-z]{2,6}\d{0,8}$/.test(String(value || '').trim());
}

function officeLoginEmailCandidates(input) {
  const raw = String(input || '').trim().toLowerCase();
  if (!raw) return [];
  if (raw.includes('@')) return [raw];
  const candidates = [`${raw}@getestimates.pk`];
  if (!looksLikeEmployeeId(raw)) {
    candidates.push(`${raw}@crm.pk`);
  }
  return [...new Set(candidates)];
}

function openTab(name) {
  document.body.classList.add('tab-switching');
  Object.entries(tabPanels).forEach(([key, panel]) => {
    panel.classList.toggle('hidden', key !== name);
  });
  tabs.forEach((button) => {
    button.classList.toggle('active', button.dataset.tab === name);
  });
  appView.dataset.activeTab = name;
  requestAnimationFrame(() => {
    document.body.classList.remove('tab-switching');
  });
}

function setLoginMessage(text, isSuccess = false) {
  loginMessage.textContent = text || '';
  loginMessage.classList.toggle('success', Boolean(isSuccess));
}

function setBanner(text) {
  sessionBanner.innerHTML = text;
}

function showLogin() {
  loginView.classList.remove('hidden');
  appView.classList.add('hidden');
  signOutBtn.classList.add('hidden');
  setBanner('');
  document.body.classList.remove('app-ready');
}

function showApp() {
  loginView.classList.add('hidden');
  appView.classList.remove('hidden');
  signOutBtn.classList.remove('hidden');
  document.body.classList.add('app-ready');
}

async function getSetting() {
  const data = await chrome.storage.local.get(SETTINGS_KEY);
  return { ...DEFAULT_SETTINGS, ...(data[SETTINGS_KEY] || {}) };
}

async function saveSetting(settings) {
  await chrome.storage.local.set({ [SETTINGS_KEY]: settings });
}

async function getSession() {
  const data = await chrome.storage.local.get(SESSION_KEY);
  return data[SESSION_KEY] || null;
}

async function saveSession(session) {
  await chrome.storage.local.set({ [SESSION_KEY]: session });
}

async function clearSession() {
  await chrome.storage.local.remove(SESSION_KEY);
}

async function requestJson(url, options = {}) {
  const response = await fetch(url, {
    headers: {
      'Content-Type': 'application/json',
      ...(options.headers || {}),
    },
    ...options,
  });
  const payload = await response.json().catch(() => ({}));
  if (!response.ok) {
    const message =
      payload?.error?.message ||
      payload?.error?.details?.[0]?.message ||
      `Request failed (${response.status})`;
    throw new Error(message);
  }
  return payload;
}

async function signIn(email, password) {
  const candidates = officeLoginEmailCandidates(email);
  let lastError = null;
  for (const candidate of candidates) {
    try {
      const payload = await requestJson(
        `${AUTH_BASE}/accounts:signInWithPassword?key=${FIREBASE.apiKey}`,
        {
          method: 'POST',
          body: JSON.stringify({
            email: candidate,
            password,
            returnSecureToken: true,
          }),
        },
      );
      return {
        uid: payload.localId,
        email: payload.email,
        idToken: payload.idToken,
        refreshToken: payload.refreshToken,
        expiresAt: Date.now() + SESSION_MAX_AGE_MS,
        authTokenExpiresAt:
          Date.now() + (Number(payload.expiresIn || 3600) * 1000),
      };
    } catch (error) {
      lastError = error;
    }
  }
  throw lastError || new Error('Invalid work email or password.');
}

async function refreshSession(session) {
  if (!session?.refreshToken) throw new Error('Session expired');
  const payload = await requestJson(
    `${TOKEN_BASE}/token?key=${FIREBASE.apiKey}`,
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: new URLSearchParams({
        grant_type: 'refresh_token',
        refresh_token: session.refreshToken,
      }),
    },
  );
  return {
    ...session,
    uid: payload.user_id || session.uid,
    idToken: payload.id_token,
    refreshToken: payload.refresh_token || session.refreshToken,
    authTokenExpiresAt:
      Date.now() + (Number(payload.expires_in || 3600) * 1000),
  };
}

async function withSession() {
  const current = await getSession();
  if (!current) return null;
  if (Date.now() > Number(current.expiresAt || 0)) {
    await clearSession();
    return null;
  }
  if (Date.now() > Number(current.authTokenExpiresAt || 0) - 60_000) {
    const refreshed = await refreshSession(current);
    await saveSession(refreshed);
    return refreshed;
  }
  return current;
}

async function authFetch(url, options = {}) {
  const session = await withSession();
  if (!session?.idToken) throw new Error('Please sign in again.');
  return requestJson(url, {
    ...options,
    headers: {
      Authorization: `Bearer ${session.idToken}`,
      ...(options.headers || {}),
    },
  });
}

async function loadUserDoc(session) {
  try {
    const payload = await authFetch(
      `${FIRESTORE_BASE}/users/${session.uid}`,
      { method: 'GET' },
    );
    return decodeFields(payload.fields || {});
  } catch (_) {
    return null;
  }
}

async function patchUserDoc(userId, fields) {
  await authFetch(`${FIRESTORE_BASE}/users/${userId}`, {
    method: 'PATCH',
    body: JSON.stringify({ fields: encodeFields(fields) }),
  });
}

function buildUserIds(userDoc, session) {
  const ids = new Set();
  ids.add(session.uid);
  if (session.email) ids.add(session.email.trim().toLowerCase());
  const employeeId = clampText(userDoc?.employeeId, '').trim();
  if (employeeId) {
    ids.add(employeeId);
    ids.add(employeeId.toUpperCase());
    ids.add(employeeId.toLowerCase());
  }
  const local = (session.email || '').split('@')[0].trim();
  if (local) {
    ids.add(local);
    ids.add(local.toUpperCase());
    ids.add(local.toLowerCase());
  }
  return [...ids].filter(Boolean).slice(0, 10);
}

function getActiveAttendanceId(userDoc) {
  return String(userDoc?.activeAttendanceId || '').trim() || null;
}

async function queryAttendanceDocs(userIds, monthDate = null) {
  const filters = [
    {
      fieldFilter: {
        field: { fieldPath: 'userId' },
        op: userIds.length === 1 ? 'EQUAL' : 'IN',
        value:
          userIds.length === 1
            ? stringValue(userIds[0])
            : arrayValue(userIds),
      },
    },
  ];
  const body = {
    structuredQuery: {
      from: [{ collectionId: 'attendance' }],
      where:
        filters.length === 1
          ? filters[0]
          : { compositeFilter: { op: 'AND', filters } },
    },
  };
  if (monthDate) {
    body.structuredQuery.where = {
      compositeFilter: {
        op: 'AND',
        filters: [
          filters[0],
          {
            fieldFilter: {
              field: { fieldPath: 'checkIn' },
              op: 'GREATER_THAN_OR_EQUAL',
              value: tsValue(startOfMonth(monthDate)),
            },
          },
          {
            fieldFilter: {
              field: { fieldPath: 'checkIn' },
              op: 'LESS_THAN_OR_EQUAL',
              value: tsValue(endOfMonth(monthDate)),
            },
          },
        ],
      },
    };
  }
  const payload = await authFetch(`${FIRESTORE_BASE}:runQuery`, {
    method: 'POST',
    body: JSON.stringify(body),
  });
  const docs = payload
    .map(firestoreDocFromRunQuery)
    .filter(Boolean)
    .filter((doc) => userIds.includes(String(doc.userId || '').trim()));
  docs.sort((a, b) => new Date(b.checkIn) - new Date(a.checkIn));
  return docs;
}

async function createAttendanceDoc(session, fields) {
  const payload = await authFetch(`${FIRESTORE_BASE}/attendance`, {
    method: 'POST',
    body: JSON.stringify({ fields: encodeFields(fields) }),
  });
  const created = payload;
  return firestoreDocFromRunQuery({ document: created });
}

async function patchAttendanceDoc(docId, fields) {
  const payload = await authFetch(`${FIRESTORE_BASE}/attendance/${docId}`, {
    method: 'PATCH',
    body: JSON.stringify({ fields: encodeFields(fields) }),
  });
  return firestoreDocFromRunQuery({ document: payload });
}

function docIdToData(doc) {
  return {
    id: doc.id,
    userId: doc.userId,
    checkIn: doc.checkIn ? new Date(doc.checkIn) : null,
    checkOut: doc.checkOut ? new Date(doc.checkOut) : null,
    latitude: doc.latitude ?? null,
    longitude: doc.longitude ?? null,
    checkOutLatitude: doc.checkOutLatitude ?? null,
    checkOutLongitude: doc.checkOutLongitude ?? null,
    status: doc.status || 'OnDuty',
    breakStartAt: doc.breakStartAt ? new Date(doc.breakStartAt) : null,
    breakEndAt: doc.breakEndAt ? new Date(doc.breakEndAt) : null,
    breakActive: Boolean(doc.breakActive),
    breakFineAmount: Number(doc.breakFineAmount || 0),
    breakFineMinutes: Number(doc.breakFineMinutes || 0),
    breakFineReason: doc.breakFineReason || '',
  };
}

function getTodayRecord(docs) {
  const today = dayKey(new Date());
  const todayDocs = docs.filter((doc) => dayKey(new Date(doc.checkIn)) === today);
  todayDocs.sort((a, b) => new Date(b.checkIn) - new Date(a.checkIn));
  return todayDocs[0] || null;
}

function getOpenRecord(docs) {
  const open = docs.filter((doc) => !doc.checkOut);
  open.sort((a, b) => new Date(b.checkIn) - new Date(a.checkIn));
  return open[0] || null;
}

function minutesBetween(a, b) {
  return Math.max(0, Math.ceil((b.getTime() - a.getTime()) / 60000));
}

function calculateBreakFine(endAt, startAt) {
  const threshold = new Date(startAt);
  threshold.setHours(14, 0, 0, 0);
  if (endAt <= threshold) {
    return { lateMinutes: 0, amount: 0, reason: 'Returned within the allowed window.' };
  }
  const lateMinutes = minutesBetween(threshold, endAt);
  const blocks = Math.ceil(lateMinutes / 15);
  const amount = blocks * 300;
  return {
    lateMinutes,
    amount,
    reason: `Break returned after 2:00 PM by ${lateMinutes} minute(s).`,
  };
}

function getGeolocation() {
  return new Promise((resolve) => {
    if (!navigator.geolocation) {
      resolve(null);
      return;
    }
    navigator.geolocation.getCurrentPosition(
      (position) => {
        resolve({
          latitude: position.coords.latitude,
          longitude: position.coords.longitude,
        });
      },
      () => resolve(null),
      { enableHighAccuracy: true, timeout: 7000, maximumAge: 0 },
    );
  });
}

async function ensureCurrentData() {
  const session = await withSession();
  if (!session) {
    state.session = null;
    state.userDoc = null;
    state.attendanceDocs = [];
    state.currentRecord = null;
    render();
    return false;
  }
  state.session = session;
  state.settings = await getSetting();
  state.userDoc = await loadUserDoc(session);
  state.activeAttendanceId = getActiveAttendanceId(state.userDoc);
  state.attendanceDocs = await queryAttendanceDocs(
    buildUserIds(state.userDoc, session),
  );
  state.currentRecord = getTodayRecord(state.attendanceDocs);
  state.reportDocs = await queryAttendanceDocs(
    buildUserIds(state.userDoc, session),
    state.currentMonth,
  );
  if (!state.selectedDayKey && state.currentRecord) {
    state.selectedDayKey = dayKey(new Date(state.currentRecord.checkIn));
  }
  return true;
}

async function login() {
  setLoginMessage('Signing in...');
  loginBtn.disabled = true;
  try {
    const email = emailInput.value.trim();
    const password = passwordInput.value;
    if (!email || !password) {
      throw new Error('Enter your email and password.');
    }
    const session = await signIn(email, password);
    await saveSession(session);
    await ensureCurrentData();
    setLoginMessage('Signed in successfully.', true);
    showApp();
    render();
  } catch (error) {
    setLoginMessage(
      error.message ||
        'Unable to sign in. Use your office email, employee ID, or local work ID.',
    );
  } finally {
    loginBtn.disabled = false;
  }
}

async function signOut() {
  await clearSession();
  state.session = null;
  state.userDoc = null;
  state.attendanceDocs = [];
  state.currentRecord = null;
  state.reportDocs = [];
  state.selectedDayKey = null;
  showLogin();
  render();
}

async function checkIn() {
  try {
    const session = await withSession();
    if (!session) return showLogin();
    const currentPointer = state.activeAttendanceId;
    const todayOpen = currentPointer
      ? state.attendanceDocs.find((doc) => doc.id === currentPointer) || null
      : getOpenRecord(state.attendanceDocs);
    if (todayOpen && !todayOpen.checkOut) {
      state.currentRecord = todayOpen;
      return render();
    }
    const coords = await getGeolocation();
    const now = new Date();
    const created = await createAttendanceDoc(session, {
      userId: session.uid,
      checkIn: now,
      checkOut: null,
      latitude: coords?.latitude ?? null,
      longitude: coords?.longitude ?? null,
      checkOutLatitude: null,
      checkOutLongitude: null,
      status: 'OnDuty',
      breakActive: false,
      breakStartAt: null,
      breakEndAt: null,
      breakFineMinutes: 0,
      breakFineAmount: 0,
      breakFineReason: '',
      fineHistory: [],
      source: 'browser_extension',
    });
    if (created) {
      state.attendanceDocs = [docIdToData(created), ...state.attendanceDocs];
      state.currentRecord = docIdToData(created);
      state.selectedDayKey = dayKey(now);
      await patchUserDoc(session.uid, {
        activeAttendanceId: created.id,
        activeAttendanceStatus: 'OnDuty',
        activeAttendanceCheckIn: now,
        activeAttendanceUserId: session.uid,
        updatedAt: now,
      });
      setLoginMessage('Check-in saved.', true);
      await ensureCurrentData();
      render();
    }
  } catch (error) {
    setLoginMessage(error.message || 'Check-in failed.');
  }
}

async function checkOut() {
  try {
    const session = await withSession();
    if (!session) return showLogin();
    const current =
      (state.activeAttendanceId &&
        state.attendanceDocs.find((doc) => doc.id === state.activeAttendanceId)) ||
      getOpenRecord(state.attendanceDocs);
    if (!current) {
      setLoginMessage('No active check-in found.');
      return;
    }
    const coords = await getGeolocation();
    const now = new Date();
    const patched = await patchAttendanceDoc(current.id, {
      checkOut: now,
      checkOutLatitude: coords?.latitude ?? null,
      checkOutLongitude: coords?.longitude ?? null,
      status: 'Present',
      breakActive: false,
      updatedAt: now,
    });
    if (patched) {
      const normalized = docIdToData(patched);
      state.attendanceDocs = state.attendanceDocs.map((doc) =>
        doc.id === normalized.id ? normalized : doc,
      );
      state.currentRecord = normalized;
      state.selectedDayKey = dayKey(new Date(normalized.checkIn || now));
    }
    await patchUserDoc(session.uid, {
      activeAttendanceId: null,
      activeAttendanceStatus: null,
      activeAttendanceCheckIn: null,
      activeAttendanceUserId: null,
      updatedAt: new Date(),
    });
    setLoginMessage('Check-out saved.', true);
    await ensureCurrentData();
    const refreshed = state.attendanceDocs.find((doc) => doc.id === current.id);
    if (refreshed) {
      state.currentRecord = docIdToData(refreshed);
    }
    render();
  } catch (error) {
    setLoginMessage(error.message || 'Check-out failed.');
  }
}

async function startBreak() {
  try {
    const current =
      (state.currentRecord && !state.currentRecord.checkOut
        ? state.attendanceDocs.find((doc) => doc.id === state.currentRecord.id) ||
          docIdToData(state.currentRecord)
        : null) ||
      (state.activeAttendanceId &&
          state.attendanceDocs.find((doc) => doc.id === state.activeAttendanceId)) ||
        getOpenRecord(state.attendanceDocs);
    if (!current) throw new Error('Check in first before starting a break.');
    if (current.breakActive) throw new Error('Break is already active.');
    const now = new Date();
    await patchAttendanceDoc(current.id, {
      breakActive: true,
      breakStartAt: now,
      breakEndAt: null,
      breakFineMinutes: 0,
      breakFineAmount: 0,
      breakFineReason: '',
      updatedAt: now,
    });
    setLoginMessage('Break started.', true);
    await ensureCurrentData();
    render();
  } catch (error) {
    setLoginMessage(error.message || 'Break start failed.');
  }
}

async function endBreak() {
  try {
    const current =
      (state.currentRecord && !state.currentRecord.checkOut
        ? state.attendanceDocs.find((doc) => doc.id === state.currentRecord.id) ||
          docIdToData(state.currentRecord)
        : null) ||
      (state.activeAttendanceId &&
          state.attendanceDocs.find((doc) => doc.id === state.activeAttendanceId)) ||
        getOpenRecord(state.attendanceDocs);
    if (!current) throw new Error('No active check-in found.');
    if (!current.breakActive || !current.breakStartAt) {
      throw new Error('No active break found.');
    }
    const now = new Date();
    const fine = calculateBreakFine(now, new Date(current.breakStartAt));
    const update = {
      breakActive: false,
      breakEndAt: now,
      breakFineMinutes: fine.lateMinutes,
      breakFineAmount: fine.amount,
      breakFineReason: fine.reason,
      fineHistory: [
        ...(Array.isArray(current.fineHistory) ? current.fineHistory : []),
        {
          type: 'break',
          date: now,
          amount: fine.amount,
          lateMinutes: fine.lateMinutes,
          reason: fine.reason,
        },
      ],
      updatedAt: now,
    };
    await patchAttendanceDoc(current.id, update);
    setLoginMessage(fine.amount > 0 ? `Fine applied: PKR ${fine.amount}` : 'Break ended.', true);
    await ensureCurrentData();
    render();
  } catch (error) {
    setLoginMessage(error.message || 'Break end failed.');
  }
}

function buildAttendanceTab() {
  const record = state.currentRecord ? docIdToData(state.currentRecord) : null;
  const checkedIn = Boolean(record && !record.checkOut);
  const liveState = checkedIn && !record?.breakActive;
  const breakState = Boolean(record?.breakActive);
  const status = record
    ? checkedIn
      ? record.breakActive
        ? 'On Break'
        : 'Checked In'
      : 'Checked Out'
    : 'Not checked in';
    const timeOnlyFmt = new Intl.DateTimeFormat('en-PK', {
      hour: 'numeric',
      minute: '2-digit',
      hour12: true,
    });
    const checkInText = record?.checkIn
      ? timeOnlyFmt.format(new Date(record.checkIn))
      : 'Not yet';
    const checkOutText = record?.checkOut ? fmt.format(new Date(record.checkOut)) : 'Not yet';
    const username = clampText(state.userDoc?.fullName || state.session?.email, 'Employee');
  const locationText =
    record?.latitude && record?.longitude
      ? `${Number(record.latitude).toFixed(4)}, ${Number(record.longitude).toFixed(4)}`
      : 'Location unavailable';

  tabPanels.attendance.innerHTML = `
    <section class="welcome-card">
      <div>
        <div class="welcome-kicker">Today&apos;s attendance</div>
        <h2>Hi ${username}!</h2>
        <p>${checkedIn ? 'You are currently checked in and ready for your shift.' : 'You are not checked in yet. Tap check in to start your day.'}</p>
      </div>
      <span class="welcome-chip ${liveState || breakState ? 'live' : ''} ${checkedIn ? 'good' : 'neutral'}">
        <span class="status-dot"></span>
        ${checkedIn ? 'Checked in' : 'Not checked in'}
      </span>
    </section>

    <div class="grid-2">
      <div class="stat stat-accent">
        <div class="stat-label">Check-in Time</div>
        <div class="stat-value">${checkInText}</div>
        <div class="stat-note">${checkedIn ? 'Your current attendance punch is active.' : 'No check-in has been saved yet.'}</div>
      </div>
      <div class="stat">
        <div class="stat-label">Check-out Time</div>
        <div class="stat-value">${checkOutText}</div>
        <div class="stat-note">${record?.status ? `Status: ${record.status}` : 'Waiting for checkout'}</div>
      </div>
    </div>

    <div class="detail-shell">
      <div class="detail-row"><span>Status</span><strong>${status}</strong></div>
      <div class="detail-row"><span>Location</span><strong>${locationText}</strong></div>
      <div class="detail-row"><span>Break</span><strong>${record?.breakActive ? 'Active' : 'Not active'}</strong></div>
      <div class="detail-row"><span>Fine today</span><strong>PKR ${Number(record?.breakFineAmount || 0).toLocaleString()}</strong></div>
    </div>

    <div class="action-row">
      <button id="checkInBtn" class="primary-btn" type="button">Check In</button>
      <button id="checkOutBtn" class="secondary-btn" type="button">Check Out</button>
      <button id="captureLocationBtn" class="ghost-btn" type="button">Capture Location</button>
    </div>
  `;
}

function buildBreakTab() {
  const record = state.currentRecord ? docIdToData(state.currentRecord) : null;
  const active = Boolean(record?.breakActive);
  const breakStartText = record?.breakStartAt ? fmt.format(new Date(record.breakStartAt)) : 'No break started';
  const breakEndText = record?.breakEndAt ? fmt.format(new Date(record.breakEndAt)) : 'No break ended';
  const fineText = Number(record?.breakFineAmount || 0).toLocaleString();
  const lateText = `${Number(record?.breakFineMinutes || 0)} minute(s)`;

  tabPanels.break.innerHTML = `
    <div class="panel-head">
      <div>
        <h2>Break Controls</h2>
        <p>One break per day from 1:00 PM to 1:40 PM. Fine applies after 2:00 PM.</p>
      </div>
      <span class="session-badge ${active ? 'live' : ''}">
        <span class="status-dot"></span>
        ${active ? 'Break active' : 'Break idle'}
      </span>
    </div>

    <div class="grid-2">
      <div class="stat">
        <div class="stat-label">Break Start</div>
        <div class="stat-value">${breakStartText}</div>
        <div class="stat-note">Punch start time</div>
      </div>
      <div class="stat">
        <div class="stat-label">Break End</div>
        <div class="stat-value">${breakEndText}</div>
        <div class="stat-note">Punch end time</div>
      </div>
      <div class="stat">
        <div class="stat-label">Late Minutes</div>
        <div class="stat-value">${lateText}</div>
        <div class="stat-note">After 2:00 PM threshold</div>
      </div>
      <div class="stat">
        <div class="stat-label">Fine Amount</div>
        <div class="stat-value">PKR ${fineText}</div>
        <div class="stat-note">${clampText(record?.breakFineReason, 'No fine recorded yet.')}</div>
      </div>
    </div>

    <div class="action-row">
      <button id="breakStartBtn" class="primary-btn" type="button">Punch In Break</button>
      <button id="breakEndBtn" class="secondary-btn" type="button">Punch Out Break</button>
      <button id="captureBreakLocationBtn" class="ghost-btn" type="button">Capture Location</button>
    </div>
  `;
}

function attendanceDayStatus(doc) {
  if (!doc) return 'empty';
  if (doc.breakFineAmount && Number(doc.breakFineAmount) > 0) return 'fine';
  if (doc.status === 'Leave') return 'leave';
  if (doc.status === 'Absent') return 'absent';
  if (doc.checkOut) return 'present';
  return 'present';
}

function buildReportTab() {
  const month = state.currentMonth;
  const monthStart = startOfMonth(month);
  const firstDay = monthStart.getDay(); // Sun 0
  const monthDays = new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate();
  const docsByDay = new Map();
  for (const doc of state.reportDocs) {
    if (!doc?.checkIn) continue;
    const key = dayKey(new Date(doc.checkIn));
    docsByDay.set(key, docIdToData(doc));
  }
  const monthLabel = month.toLocaleString('en-PK', { month: 'long', year: 'numeric' });
  const cells = [];
  for (let i = 0; i < firstDay; i += 1) {
    cells.push('<div class="day empty"></div>');
  }
  for (let day = 1; day <= monthDays; day += 1) {
    const key = `${month.getFullYear()}-${pad(month.getMonth() + 1)}-${pad(day)}`;
    const doc = docsByDay.get(key);
    const status = attendanceDayStatus(doc);
    const selected = state.selectedDayKey === key ? 'selected' : '';
    const label =
      status === 'fine'
        ? `Fine PKR ${Number(doc.breakFineAmount || 0).toLocaleString()}`
        : doc
          ? doc.status === 'Leave'
            ? 'Leave'
            : doc.status === 'Absent'
              ? 'Absent'
              : doc.checkOut
                ? 'Present'
                : 'On Duty'
          : 'Absent';
    cells.push(`
      <button class="day ${status} ${selected}" data-day="${key}" type="button">
        <span class="num">${day}</span>
        <span class="tiny">${label}</span>
      </button>
    `);
  }
  tabPanels.report.innerHTML = `
    <section class="calendar-shell">
      <div class="calendar-top">
        <div>
          <div class="section-title">Attendance Calendar</div>
          <div class="section-subtitle">Month: ${monthLabel}</div>
        </div>
        <div class="calendar-controls">
          <button id="prevMonthBtn" class="ghost-btn" type="button">‹</button>
          <button id="nextMonthBtn" class="ghost-btn" type="button">›</button>
        </div>
      </div>
      <div class="calendar-grid">
        <div class="dow">Sun</div><div class="dow">Mon</div><div class="dow">Tue</div><div class="dow">Wed</div><div class="dow">Thu</div><div class="dow">Fri</div><div class="dow">Sat</div>
        ${cells.join('')}
      </div>
    </section>

    <section class="detail-shell">
      ${renderSelectedDayDetail()}
    </section>
  `;
}

function renderSelectedDayDetail() {
  const key = state.selectedDayKey || dayKey(new Date());
  const doc =
    state.reportDocs
      .map(docIdToData)
      .find((item) => item.checkIn && dayKey(new Date(item.checkIn)) === key) ||
    null;
  if (!doc) {
    return `
      <div class="panel-head">
        <div>
          <h2>Day Details</h2>
          <p>No attendance record for this day.</p>
        </div>
      </div>
    `;
  }
  const fineAmount = Number(doc.breakFineAmount || 0);
  return `
    <div class="panel-head">
      <div>
        <h2>Day Details</h2>
        <p>${parseDayKey(key).toLocaleDateString('en-PK', { weekday: 'long', day: 'numeric', month: 'short', year: 'numeric' })}</p>
      </div>
      ${fineAmount > 0 ? `<span class="fine-pill">PKR ${fineAmount.toLocaleString()} fine</span>` : ''}
    </div>
    <div class="detail-row"><span>Check-in</span><strong>${doc.checkIn ? fmt.format(new Date(doc.checkIn)) : '—'}</strong></div>
    <div class="detail-row"><span>Check-out</span><strong>${doc.checkOut ? fmt.format(new Date(doc.checkOut)) : '—'}</strong></div>
    <div class="detail-row"><span>Break Start</span><strong>${doc.breakStartAt ? fmt.format(new Date(doc.breakStartAt)) : '—'}</strong></div>
    <div class="detail-row"><span>Break End</span><strong>${doc.breakEndAt ? fmt.format(new Date(doc.breakEndAt)) : '—'}</strong></div>
    <div class="detail-row"><span>Fine Reason</span><strong>${clampText(doc.breakFineReason, 'No fine recorded.')}</strong></div>
  `;
}

function buildFineTab() {
  const monthFines = state.reportDocs
    .map(docIdToData)
    .filter((doc) => Number(doc.breakFineAmount || 0) > 0)
    .sort((a, b) => new Date(b.checkIn) - new Date(a.checkIn));
  const items = monthFines.length
    ? monthFines
        .map(
          (doc) => `
            <div class="detail-row">
              <span>${fmt.format(new Date(doc.checkIn))}</span>
              <strong>PKR ${Number(doc.breakFineAmount || 0).toLocaleString()}<br /><small>${clampText(doc.breakFineReason, 'Late break return')}</small></strong>
            </div>
          `,
        )
        .join('')
    : '<p class="muted">No fines recorded for this month.</p>';

  tabPanels.fine.innerHTML = `
    <div class="panel-head">
      <div>
        <h2>Fine Tracking</h2>
        <p>Shows why the fine was assigned, how late it was, and the daily amount.</p>
      </div>
      <span class="session-badge">${monthFines.length} item(s)</span>
    </div>
    <div class="detail-shell">${items}</div>
  `;
}

function bindDynamicHandlers() {
  const checkInBtn = document.getElementById('checkInBtn');
  const checkOutBtn = document.getElementById('checkOutBtn');
  const captureLocationBtn = document.getElementById('captureLocationBtn');
  const breakStartBtn = document.getElementById('breakStartBtn');
  const breakEndBtn = document.getElementById('breakEndBtn');
  const captureBreakLocationBtn = document.getElementById('captureBreakLocationBtn');
  const prevMonthBtn = document.getElementById('prevMonthBtn');
  const nextMonthBtn = document.getElementById('nextMonthBtn');

  checkInBtn?.addEventListener('click', checkIn);
  checkOutBtn?.addEventListener('click', checkOut);
  captureLocationBtn?.addEventListener('click', async () => {
    const coords = await getGeolocation();
    if (!coords) {
      setLoginMessage('Location permission was not granted.');
      return;
    }
    const current = getOpenRecord(state.attendanceDocs);
    if (!current) {
      setLoginMessage('Check in first to capture location.');
      return;
    }
    await patchAttendanceDoc(current.id, {
      latitude: coords.latitude,
      longitude: coords.longitude,
      updatedAt: new Date(),
    });
    setLoginMessage('Location captured.', true);
    await ensureCurrentData();
    render();
  });
  breakStartBtn?.addEventListener('click', startBreak);
  breakEndBtn?.addEventListener('click', endBreak);
  captureBreakLocationBtn?.addEventListener('click', async () => {
    const current = getOpenRecord(state.attendanceDocs);
    if (!current) {
      setLoginMessage('Check in first to capture break location.');
      return;
    }
    const coords = await getGeolocation();
    if (!coords) {
      setLoginMessage('Location permission was not granted.');
      return;
    }
    await patchAttendanceDoc(current.id, {
      breakLatitude: coords.latitude,
      breakLongitude: coords.longitude,
      updatedAt: new Date(),
    });
    setLoginMessage('Break location captured.', true);
    await ensureCurrentData();
    render();
  });
  prevMonthBtn?.addEventListener('click', async () => {
    state.currentMonth = new Date(
      state.currentMonth.getFullYear(),
      state.currentMonth.getMonth() - 1,
      1,
    );
    await ensureCurrentData();
    render();
  });
  nextMonthBtn?.addEventListener('click', async () => {
    state.currentMonth = new Date(
      state.currentMonth.getFullYear(),
      state.currentMonth.getMonth() + 1,
      1,
    );
    await ensureCurrentData();
    render();
  });

  tabPanels.report.querySelectorAll('.day').forEach((button) => {
    button.addEventListener('click', async () => {
      state.selectedDayKey = button.dataset.day;
      render();
    });
  });
}

function renderBanner() {
  const record = state.currentRecord ? docIdToData(state.currentRecord) : null;
  if (!state.session) {
    setBanner('');
    return;
  }
  const todayLabel = new Intl.DateTimeFormat('en-PK', {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
    year: 'numeric',
  }).format(new Date());
  const status = record
    ? record.checkOut
      ? 'Checked out'
      : record.breakActive
        ? 'On break'
        : 'Checked in'
    : 'Ready';
  const live = Boolean(record && !record.checkOut);
  setBanner(`
    <strong>Hi ${clampText(state.userDoc?.fullName || state.session.email, 'Employee')}!</strong>
    <div class="banner-date">${todayLabel}</div>
    <div class="row">
      <span class="chip ${live ? 'live' : ''}">
        <span class="status-dot"></span>
        ${status}
      </span>
      <span class="chip">Month: ${monthKey(state.currentMonth)}</span>
    </div>
  `);
}

function render() {
  if (!state.session) {
    showLogin();
    return;
  }
  showApp();
  renderBanner();
  buildAttendanceTab();
  buildBreakTab();
  buildReportTab();
  buildFineTab();
  bindDynamicHandlers();
  requestAnimationFrame(() => {
    document.body.classList.add('animate-in');
  });
}

async function bootstrap() {
  const settings = await getSetting();
  state.settings = settings;
  const session = await withSession();
  if (!session) {
    showLogin();
    return;
  }
  state.session = session;
  await ensureCurrentData();
  showApp();
  render();
}

loginBtn.addEventListener('click', login);
signOutBtn.addEventListener('click', signOut);
tabs.forEach((tab) => tab.addEventListener('click', () => openTab(tab.dataset.tab)));
passwordInput.addEventListener('keydown', (event) => {
  if (event.key === 'Enter') login();
});
emailInput.addEventListener('keydown', (event) => {
  if (event.key === 'Enter') login();
});

bootstrap().catch((error) => {
  showLogin();
  setLoginMessage(error.message || 'Unable to load Office Suite extension.');
});
