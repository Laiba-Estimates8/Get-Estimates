const FIREBASE = {
  apiKey: 'AIzaSyBXZGXWJgIvpFjNcbnLi0WOICQGdgzXJgM',
  projectId: 'get-estimates-pk',
  appId: '1:420021739984:web:6a521701d16e887a1a99d5',
};

const OFFICE_LOGIN_DOMAINS = ['getestimates.pk', 'getstimates.pk', 'getestimate.pk'];
const OFFICE_STAFF_ROLES = new Set([
  'superadmin', 'cto', 'operationsmanager', 'admin', 'mag', 'magmanager',
  'salesmanager', 'fse', 'qc', 'vettingofficer', 'cx', 'hr',
  'financeaccounts', 'technologydevelopment',
]);

function canonicalOfficeRole(role) {
  return String(role || '').trim().toLowerCase().replaceAll(' ', '');
}

function officeLoginEmailCandidates(input) {
  const value = String(input || '').trim().toLowerCase();
  if (!value) return [];
  if (value.includes('@')) {
    const parts = value.split('@');
    if (parts.length !== 2 || !parts[0] || !parts[1]) return [];
    const [local, domain] = parts;
    const emails = [value];
    if (OFFICE_LOGIN_DOMAINS.includes(domain)) {
      for (const candidateDomain of OFFICE_LOGIN_DOMAINS) {
        const email = `${local}@${candidateDomain}`;
        if (!emails.includes(email)) emails.push(email);
      }
    }
    return emails;
  }
  if (/^[A-Za-z]{2,}\d+$/.test(value)) return [`${value}@crm.pk`];
  return OFFICE_LOGIN_DOMAINS.map((domain) => `${value}@${domain}`);
}

function officeRolesFromUserDoc(userDoc) {
  const roles = [];
  const add = (value) => {
    const role = canonicalOfficeRole(value);
    if (role && !roles.includes(role)) roles.push(role);
  };
  if (Array.isArray(userDoc?.roles)) userDoc.roles.forEach(add);
  add(userDoc?.role);
  return roles;
}

function validateOfficeUserDoc(userDoc) {
  if (!userDoc) throw new Error('Office Suite profile not found. Ask HR to confirm your account.');
  if (userDoc.isActive === false) {
    throw new Error('This account has been deactivated. Contact your admin.');
  }
  if (!officeRolesFromUserDoc(userDoc).some((role) => OFFICE_STAFF_ROLES.has(role))) {
    throw new Error('This account does not have access to Office Suite.');
  }
  return userDoc;
}

function officeAuthErrorMessage(code) {
  switch (String(code || '').toUpperCase()) {
    case 'EMAIL_NOT_FOUND':
      return 'No account for this work email. Ask HR to confirm you were added to Office Suite.';
    case 'USER_DISABLED':
      return 'This account has been deactivated. Contact your admin.';
    case 'TOO_MANY_ATTEMPTS_TRY_LATER':
      return 'Too many failed attempts. Wait about 15 minutes, then try again.';
    default:
      return 'Invalid work email or password.';
  }
}

const SESSION_MAX_AGE_MS = 30 * 24 * 60 * 60 * 1000;
const SHIFT_DURATION_MS = 9 * 60 * 60 * 1000;
const SESSION_KEY = 'officeSuiteSession';
const SETTINGS_KEY = 'officeSuiteExtensionSettings';
const BIRTHDAY_ALERT_KEY = 'officeSuiteBirthdayAlerts';
const BIRTHDAY_MODAL_SEEN_KEY = 'officeSuiteBirthdayModalSeen';
const BREAK_REMINDER_KEY = 'officeSuiteBreakReminder';
const APP_UPDATE_CACHE_KEY = 'officeSuiteUpdateCache';
const EXTENSION_VERSION = '2.0.45';
const LATE_ARRIVAL_HOUR = 9;
const LATE_ARRIVAL_MINUTE = 15;
const LATE_ARRIVAL_FINE_PKR = 450;
const APP_UPDATE_DOC = 'browser_extension_release';
const STORAGE_BUCKET = 'get-estimates-pk.firebasestorage.app';
const NOTIFICATION_ICON =
  'data:image/svg+xml;charset=UTF-8,' +
  encodeURIComponent(
    `<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
      <defs>
        <linearGradient id="g" x1="0%" y1="0%" x2="100%" y2="100%">
          <stop offset="0%" stop-color="#1fa45d"/>
          <stop offset="100%" stop-color="#175241"/>
        </linearGradient>
      </defs>
      <rect width="128" height="128" rx="28" fill="url(#g)"/>
      <circle cx="64" cy="52" r="24" fill="#ffffff" opacity="0.96"/>
      <path d="M42 78h44v8H42z" fill="#ffffff" opacity="0.9"/>
    </svg>`,
  );
const DEFAULT_SETTINGS = {
  baseUrl: 'https://office.getestimates.pk',
};

const AUTH_BASE = 'https://identitytoolkit.googleapis.com/v1';
const TOKEN_BASE = 'https://securetoken.googleapis.com/v1';
const FIRESTORE_BASE = `https://firestore.googleapis.com/v1/projects/${FIREBASE.projectId}/databases/(default)/documents`;

const loginView = document.getElementById('loginView');
const appView = document.getElementById('appView');
const brandMark = document.getElementById('brandMark');
const loginBtn = document.getElementById('loginBtn');
const loginMessage = document.getElementById('loginMessage');
const emailInput = document.getElementById('emailInput');
const passwordInput = document.getElementById('passwordInput');
const signOutBtn = document.getElementById('signOutBtn');
const sessionBanner = document.getElementById('sessionBanner');
const appMessage = document.getElementById('appMessage');
const birthdayModal = document.getElementById('birthdayModal');
const birthdayModalClose = document.getElementById('birthdayModalClose');
const birthdayModalKicker = document.getElementById('birthdayModalKicker');
const birthdayModalTitle = document.getElementById('birthdayModalTitle');
const birthdayModalSubtitle = document.getElementById('birthdayModalSubtitle');
const birthdayModalCountdown = document.getElementById('birthdayModalCountdown');
const birthdayModalStatus = document.getElementById('birthdayModalStatus');
const birthdayModalWish = document.getElementById('birthdayModalWish');
const birthdayParticles = document.getElementById('birthdayParticles');
const birthdaySoundBtn = document.getElementById('birthdaySoundBtn');
const breakReminderModal = document.getElementById('breakReminderModal');
const breakReminderClose = document.getElementById('breakReminderClose');
const breakReminderOkay = document.getElementById('breakReminderOkay');
const tabs = [...document.querySelectorAll('.tab')];
const tabPanels = {
  attendance: document.getElementById('attendanceTab'),
  profile: document.getElementById('profileTab'),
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
  updateInfo: null,
  teamBirthdaysTomorrow: [],
  profileEditMode: false,
  profileSaving: false,
  profilePhotoLoading: false,
  activeTab: 'attendance',
  previousTab: null,
};

let uiTickTimer = null;
let statusMessageTimer = null;
let birthdayAudioContext = null;
let birthdaySoundLoopTimer = null;
let birthdayIsToday = false;

function prepareCharacterAnimations() {
  const animatedText = [...document.querySelectorAll('[data-char-animate]')];
  let characterIndex = 0;
  for (const element of animatedText) {
    const text = element.textContent || '';
    element.setAttribute('aria-label', text);
    element.textContent = '';
    for (const character of text) {
      const span = document.createElement('span');
      span.className = character === ' ' ? 'animated-character character-space' : 'animated-character';
      span.setAttribute('aria-hidden', 'true');
      span.textContent = character === ' ' ? '\u00a0' : character;
      span.style.setProperty('--character-index', characterIndex);
      element.appendChild(span);
      characterIndex += 1;
    }
    characterIndex += 3;
  }
}

prepareCharacterAnimations();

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

function clampText(value, fallback = 'Not provided') {
  if (value === null || value === undefined) return fallback;
  const text = String(value).trim();
  return text || fallback;
}

function escapeHtml(value) {
  return String(value ?? '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
}

function displayNameFromEmail(email) {
  const value = String(email || '').trim();
  if (!value) return 'Employee';
  return value.includes('@') ? value.split('@')[0] : value;
}

function toInputDate(value) {
  const date = value instanceof Date ? value : value ? new Date(value) : null;
  if (!date || Number.isNaN(date.getTime())) return '';
  return date.toISOString().slice(0, 10);
}

function closeBirthdayModal() {
  if (!birthdayModal) return;
  birthdayModal.classList.add('hidden');
  birthdayModal.setAttribute('aria-hidden', 'true');
  if (birthdaySoundLoopTimer) {
    window.clearTimeout(birthdaySoundLoopTimer);
    birthdaySoundLoopTimer = null;
  }
  if (birthdayAudioContext) {
    birthdayAudioContext.close().catch(() => {});
    birthdayAudioContext = null;
  }
  birthdaySoundBtn?.classList.remove('playing');
}

function hideBreakReminderModal() {
  if (!breakReminderModal) return;
  breakReminderModal.classList.add('hidden');
  breakReminderModal.setAttribute('aria-hidden', 'true');
}

async function dismissBreakReminder() {
  hideBreakReminderModal();
  const data = await chrome.storage.local.get(BREAK_REMINDER_KEY);
  const reminder = data[BREAK_REMINDER_KEY];
  if (!reminder) return;
  await chrome.storage.local.set({
    [BREAK_REMINDER_KEY]: {
      ...reminder,
      dismissed: true,
    },
  });
}

function showBreakReminder(reminder) {
  if (!breakReminderModal || !state.session || !reminder || reminder.dismissed) return;
  const now = new Date();
  const createdAt = new Date(reminder.createdAt);
  const validUntil = new Date(reminder.validUntil);
  if (
    reminder.dayKey !== dayKey(now) ||
    Number.isNaN(createdAt.getTime()) ||
    Number.isNaN(validUntil.getTime()) ||
    now < createdAt ||
    now > validUntil
  ) {
    return;
  }
  breakReminderModal.classList.remove('hidden');
  breakReminderModal.setAttribute('aria-hidden', 'false');
}

async function maybeShowBreakReminder() {
  const data = await chrome.storage.local.get(BREAK_REMINDER_KEY);
  showBreakReminder(data[BREAK_REMINDER_KEY]);
}

function buildBirthdayParticles() {
  if (!birthdayParticles || birthdayParticles.childElementCount > 0) return;
  const colors = ['#25ad68', '#f7b84b', '#ff7b8b', '#69aef8', '#a978ed'];
  for (let index = 0; index < 22; index += 1) {
    const particle = document.createElement('span');
    particle.className = index % 5 === 0 ? 'birthday-particle star' : 'birthday-particle';
    particle.style.setProperty('--particle-x', `${(index * 37) % 100}%`);
    particle.style.setProperty('--particle-delay', `${(index % 9) * -0.42}s`);
    particle.style.setProperty('--particle-duration', `${4.8 + (index % 6) * 0.45}s`);
    particle.style.setProperty('--particle-color', colors[index % colors.length]);
    birthdayParticles.appendChild(particle);
  }
}

function scheduleTone(context, frequency, startAt, duration, volume = 0.055) {
  const oscillator = context.createOscillator();
  const gain = context.createGain();
  oscillator.type = 'sine';
  oscillator.frequency.setValueAtTime(frequency, startAt);
  gain.gain.setValueAtTime(0.0001, startAt);
  gain.gain.exponentialRampToValueAtTime(volume, startAt + 0.025);
  gain.gain.exponentialRampToValueAtTime(0.0001, startAt + duration);
  oscillator.connect(gain);
  gain.connect(context.destination);
  oscillator.start(startAt);
  oscillator.stop(startAt + duration + 0.03);
}

async function playBirthdaySound() {
  const AudioContextClass = window.AudioContext || window.webkitAudioContext;
  if (!AudioContextClass) return;
  if (birthdaySoundLoopTimer) {
    window.clearTimeout(birthdaySoundLoopTimer);
    birthdaySoundLoopTimer = null;
  }
  if (birthdayAudioContext) {
    await birthdayAudioContext.close().catch(() => {});
  }
  const context = new AudioContextClass();
  birthdayAudioContext = context;
  await context.resume();
  birthdaySoundBtn?.classList.add('playing');

  const happyBirthdayNotes = [
    [392, .18], [392, .18], [440, .38], [392, .38], [523.25, .38], [493.88, .72],
    [392, .18], [392, .18], [440, .38], [392, .38], [587.33, .38], [523.25, .72],
    [392, .18], [392, .18], [783.99, .38], [659.25, .38], [523.25, .38], [493.88, .38], [440, .72],
    [698.46, .18], [698.46, .18], [659.25, .38], [523.25, .38], [587.33, .38], [523.25, .8],
  ];
  const scheduleLoop = () => {
    if (context !== birthdayAudioContext || birthdayModal?.classList.contains('hidden')) return;
    const start = context.currentTime + 0.06;
    let cursor = start;
    for (const [frequency, duration] of happyBirthdayNotes) {
      scheduleTone(context, frequency, cursor, duration);
      cursor += duration + 0.045;
    }
    const loopDelay = Math.max(1200, (cursor - start + 0.35) * 1000);
    birthdaySoundLoopTimer = window.setTimeout(scheduleLoop, loopDelay);
  };
  scheduleLoop();
}

function openBirthdayModal(info, fullName) {
  if (!birthdayModal || !info) return;
  birthdayIsToday = Boolean(info.isBirthdayToday);
  buildBirthdayParticles();
  birthdayModal.classList.toggle('birthday-today', birthdayIsToday);
  if (birthdayModalKicker) {
    birthdayModalKicker.textContent = info.isBirthdayToday
      ? 'Celebration time'
      : 'Birthday countdown';
  }
  if (birthdayModalTitle) {
    birthdayModalTitle.textContent = info.isBirthdayToday
      ? 'Happy Birthday!'
      : 'Birthday countdown';
  }
  if (birthdayModalSubtitle) {
    birthdayModalSubtitle.textContent = info.isBirthdayToday
      ? `Dear ${fullName}, may your day be wrapped in smiles, sweet surprises, and lots of love!`
      : `${fullName}'s special day is almost here. Get the cake, caps, and happy claps ready!`;
  }
  if (birthdayModalWish) {
    const todayWishes = [
      `Keep shining, ${fullName}! May every candle bring a happy little dream to life. ✨`,
      `Cake, giggles, warm hugs, and a year full of lovely wins for you, ${fullName}! 🎂`,
      `May your smile sparkle brighter than the candles today, ${fullName}! 🌟`,
    ];
    birthdayModalWish.textContent = info.isBirthdayToday
      ? todayWishes[new Date().getDate() % todayWishes.length]
      : `A cute celebration is waiting for ${fullName} — only ${info.daysUntil} day${info.daysUntil === 1 ? '' : 's'} to go! 🎁`;
  }
  if (birthdayModalCountdown) {
    birthdayModalCountdown.textContent = info.isBirthdayToday ? 'Today' : `${info.daysUntil}d`;
  }
  if (birthdayModalStatus) {
    birthdayModalStatus.textContent = info.isBirthdayToday
      ? 'Birthday today'
      : `Starts in ${info.daysUntil} day${info.daysUntil === 1 ? '' : 's'}`;
  }
  birthdayModal.classList.remove('hidden');
  birthdayModal.setAttribute('aria-hidden', 'false');
  playBirthdaySound().catch(() => {
    birthdaySoundBtn?.classList.remove('playing');
  });
}

function getDisplayedCheckInTime(record) {
  return (
    record?.checkIn ||
    state.userDoc?.activeAttendanceCheckIn ||
    null
  );
}

function getDisplayedAttendanceRecord() {
  const record = state.currentRecord ? docIdToData(state.currentRecord) : null;
  if (record) return record;
  if (state.userDoc?.activeAttendanceId) {
    const active = state.attendanceDocs.find((doc) => doc.id === state.userDoc.activeAttendanceId);
    if (active) return active;
  }
  return getActiveAttendanceRecord();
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

function openTab(name) {
  document.body.classList.add('tab-switching');
  state.previousTab = state.activeTab;
  state.activeTab = name;
  tabs.forEach((button) => {
    button.classList.toggle('active', button.dataset.tab === name);
  });
  appView.dataset.activeTab = name;
  window.clearTimeout(openTab._releaseTimer);
  openTab._releaseTimer = window.setTimeout(() => {
    document.body.classList.remove('tab-switching');
    state.previousTab = null;
    render();
  }, 220);
  render();
}

function setLoginMessage(text, isSuccess = false) {
  if (statusMessageTimer) {
    window.clearTimeout(statusMessageTimer);
    statusMessageTimer = null;
  }
  loginMessage.textContent = text || '';
  loginMessage.classList.toggle('success', Boolean(isSuccess));
  if (appMessage) {
    appMessage.textContent = text || '';
    appMessage.classList.toggle('success', Boolean(isSuccess));
  }
  if (text && isSuccess) {
    statusMessageTimer = window.setTimeout(() => {
      if (loginMessage.textContent === text) loginMessage.textContent = '';
      if (appMessage?.textContent === text) appMessage.textContent = '';
      loginMessage.classList.remove('success');
      appMessage?.classList.remove('success');
      statusMessageTimer = null;
    }, 30_000);
  }
}

function setAppMessage(text, isSuccess = false) {
  if (!appMessage) return;
  appMessage.textContent = text || '';
  appMessage.classList.toggle('success', Boolean(isSuccess));
}

function setBanner(text) {
  sessionBanner.innerHTML = text;
}

function renderHeaderAvatar() {
  if (!brandMark) return;
  brandMark.replaceChildren();
  brandMark.classList.remove('has-profile-photo');
  brandMark.classList.toggle('profile-shortcut', Boolean(state.session));

  if (!state.session) {
    brandMark.textContent = 'OS';
    brandMark.setAttribute('aria-label', 'Office Suite');
    return;
  }

  const fullName = clampText(
    state.userDoc?.fullName ||
      state.userDoc?.name ||
      displayNameFromEmail(state.session.email),
    'Employee',
  );
  const photoUrl = String(
    state.userDoc?.photoUrl ||
      state.userDoc?.profilePhotoUrl ||
      state.userDoc?.photoURL ||
      '',
  ).trim();

  brandMark.setAttribute('aria-label', `${fullName} profile avatar`);
  if (photoUrl) {
    const image = document.createElement('img');
    image.src = photoUrl;
    image.alt = `${fullName} profile photo`;
    image.referrerPolicy = 'no-referrer';
    image.addEventListener('error', () => {
      brandMark.classList.remove('has-profile-photo');
      brandMark.replaceChildren();
      brandMark.textContent = fullName.charAt(0).toUpperCase() || 'E';
    });
    brandMark.classList.add('has-profile-photo');
    brandMark.appendChild(image);
    return;
  }

  brandMark.textContent = fullName.charAt(0).toUpperCase() || 'E';
}

function showLogin() {
  loginView.classList.remove('hidden');
  appView.classList.add('hidden');
  signOutBtn.classList.add('hidden');
  setBanner('');
  document.body.classList.remove('app-ready');
  renderHeaderAvatar();
}

function showApp() {
  loginView.classList.add('hidden');
  appView.classList.remove('hidden');
  signOutBtn.classList.remove('hidden');
  document.body.classList.add('app-ready');
  renderHeaderAvatar();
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
  throw new Error(officeAuthErrorMessage(lastError?.message));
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
  } catch (uidError) {
    const email = String(session?.email || '').trim().toLowerCase();
    if (!email) return null;
    try {
      const payload = await authFetch(`${FIRESTORE_BASE}:runQuery`, {
        method: 'POST',
        body: JSON.stringify({
          structuredQuery: {
            from: [{ collectionId: 'users' }],
            where: {
              fieldFilter: {
                field: { fieldPath: 'email' },
                op: 'EQUAL',
                value: stringValue(email),
              },
            },
            limit: 1,
          },
        }),
      });
      const matchedProfile = payload.map(firestoreDocFromRunQuery).find(Boolean);
      if (!matchedProfile) return null;
      const { id: legacyProfileId, ...profileFields } = matchedProfile;
      const reconciledProfile = {
        ...profileFields,
        email,
        linkedProfileUid: legacyProfileId,
        updatedAt: new Date(),
      };
      await patchUserDoc(session.uid, reconciledProfile);
      return reconciledProfile;
    } catch (emailLookupError) {
      console.warn('Office Suite email profile lookup failed:', emailLookupError);
      return null;
    }
  }
}

async function patchUserDoc(userId, fields) {
  const fieldNames = Object.keys(fields || {});
  if (fieldNames.length === 0) return;
  const updateMask = new URLSearchParams();
  for (const fieldName of fieldNames) {
    updateMask.append('updateMask.fieldPaths', fieldName);
  }
  await authFetch(`${FIRESTORE_BASE}/users/${userId}?${updateMask.toString()}`, {
    method: 'PATCH',
    body: JSON.stringify({ fields: encodeFields(fields) }),
  });
}

async function recoverApprovedOfficeRole(session, userDoc) {
  const email = String(session?.email || '').trim().toLowerCase();
  const localPart = email.split('@')[0];
  if (localPart !== 'laibaakram' || !userDoc) return userDoc;
  if (officeRolesFromUserDoc(userDoc).length > 0) return userDoc;

  const recoveredFields = {
    role: 'fse',
    roles: ['fse'],
    isActive: true,
    updatedAt: new Date(),
  };
  await patchUserDoc(session.uid, recoveredFields);
  return { ...userDoc, ...recoveredFields };
}

function migrateUserProfileFields(userDoc) {
  const fields = {};
  const fullName =
    clampText(userDoc?.fullName, '') ||
    clampText(userDoc?.name, '') ||
    '';
  if (fullName && userDoc?.fullName !== fullName) {
    fields.fullName = fullName;
  }
  if (fullName && userDoc?.name !== fullName) {
    fields.name = fullName;
  }

  const phone =
    clampText(userDoc?.phone, '') ||
    clampText(userDoc?.phoneNumber, '') ||
    '';
  if (phone && userDoc?.phone !== phone) fields.phone = phone;
  if (phone && userDoc?.phoneNumber !== phone) fields.phoneNumber = phone;

  const cnic = clampText(userDoc?.cnic, '');
  if (cnic && userDoc?.cnic !== cnic) fields.cnic = cnic;

  const accountNumber =
    clampText(userDoc?.accountNumber, '') ||
    clampText(userDoc?.accountNo, '') ||
    clampText(userDoc?.iban, '') ||
    '';
  if (accountNumber && userDoc?.accountNumber !== accountNumber) {
    fields.accountNumber = accountNumber;
  }

  const bankName =
    clampText(userDoc?.bankName, '') ||
    clampText(userDoc?.bank, '') ||
    clampText(userDoc?.bankTitle, '') ||
    '';
  if (bankName && userDoc?.bankName !== bankName) fields.bankName = bankName;

  const address = clampText(userDoc?.address, '');
  if (address && userDoc?.address !== address) fields.address = address;

  const photoUrl =
    clampText(userDoc?.photoUrl, '') ||
    clampText(userDoc?.profilePhotoUrl, '') ||
    clampText(userDoc?.photoURL, '') ||
    '';
  if (photoUrl && userDoc?.photoUrl !== photoUrl) fields.photoUrl = photoUrl;
  if (photoUrl && userDoc?.profilePhotoUrl !== photoUrl) fields.profilePhotoUrl = photoUrl;
  if (photoUrl && userDoc?.photoURL !== photoUrl) fields.photoURL = photoUrl;

  const dob =
    parseDateLike(userDoc?.dateOfBirth) ||
    parseDateLike(userDoc?.dob) ||
    parseDateLike(userDoc?.birthday) ||
    null;
  if (dob) {
    if (!userDoc?.dateOfBirth) fields.dateOfBirth = dob;
    if (!userDoc?.dob) fields.dob = dob;
    if (!userDoc?.birthday) fields.birthday = dob;
  }

  return fields;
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

function parseDateLike(value) {
  if (!value) return null;
  if (value instanceof Date) return new Date(value.getTime());
  if (typeof value === 'string' || typeof value === 'number') {
    const parsed = new Date(value);
    return Number.isNaN(parsed.getTime()) ? null : parsed;
  }
  if (typeof value === 'object') {
    if (typeof value.toDate === 'function') {
      const parsed = value.toDate();
      return parsed instanceof Date && !Number.isNaN(parsed.getTime()) ? parsed : null;
    }
    if (typeof value.seconds === 'number') {
      const parsed = new Date(value.seconds * 1000);
      return Number.isNaN(parsed.getTime()) ? null : parsed;
    }
  }
  return null;
}

function getBirthdayFromUserDoc(userDoc) {
  return (
    parseDateLike(userDoc?.birthday) ||
    parseDateLike(userDoc?.dateOfBirth) ||
    parseDateLike(userDoc?.dob) ||
    parseDateLike(userDoc?.birthDate)
  );
}

function birthdayWindowInfo(birthday, today = new Date()) {
  if (!birthday) return null;
  const thisYear = new Date(today.getFullYear(), birthday.getMonth(), birthday.getDate());
  const nextBirthday = thisYear < startOfDay(today)
    ? new Date(today.getFullYear() + 1, birthday.getMonth(), birthday.getDate())
    : thisYear;
  const daysUntil = Math.ceil((startOfDay(nextBirthday) - startOfDay(today)) / 86400000);
  return {
    nextBirthday,
    daysUntil,
    isReminderWindow: daysUntil >= 1 && daysUntil <= 5,
    isBirthdayToday: daysUntil === 0,
  };
}

async function getBirthdayAlertCache() {
  const data = await chrome.storage.local.get(BIRTHDAY_ALERT_KEY);
  return data[BIRTHDAY_ALERT_KEY] || {};
}

async function getUpdateAlertCache() {
  const data = await chrome.storage.local.get(APP_UPDATE_CACHE_KEY);
  return data[APP_UPDATE_CACHE_KEY] || {};
}

async function setBirthdayAlertCache(cache) {
  await chrome.storage.local.set({ [BIRTHDAY_ALERT_KEY]: cache });
}

async function setUpdateAlertCache(cache) {
  await chrome.storage.local.set({ [APP_UPDATE_CACHE_KEY]: cache });
}

function parseVersionParts(version) {
  return String(version || '')
    .split('.')
    .map((part) => Number.parseInt(part, 10) || 0);
}

function isVersionNewer(latest, current) {
  const a = parseVersionParts(latest);
  const b = parseVersionParts(current);
  for (let i = 0; i < Math.max(a.length, b.length); i += 1) {
    const diff = (a[i] || 0) - (b[i] || 0);
    if (diff > 0) return true;
    if (diff < 0) return false;
  }
  return false;
}

async function loadUpdateInfo() {
  try {
    const payload = await authFetch(
      `${FIRESTORE_BASE}/app_config/${APP_UPDATE_DOC}`,
      { method: 'GET' },
    );
    const data = decodeFields(payload.fields || {});
    const latestVersion = clampText(data.latestVersion, '');
    const releaseNotes = clampText(data.releaseNotes, '');
    const updateUrl = clampText(data.updateUrl, '');
    const forceUpdate = Boolean(data.forceUpdate);
    const hasUpdate = latestVersion && isVersionNewer(latestVersion, EXTENSION_VERSION);
    return hasUpdate
      ? {
          latestVersion,
          releaseNotes,
          updateUrl,
          forceUpdate,
        }
      : null;
  } catch (_) {
    return null;
  }
}

function fileToBase64(file) {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => {
      const result = String(reader.result || '');
      const commaIndex = result.indexOf(',');
      resolve(commaIndex >= 0 ? result.slice(commaIndex + 1) : result);
    };
    reader.onerror = () => reject(reader.error || new Error('Unable to read file.'));
    reader.readAsDataURL(file);
  });
}

async function uploadProfilePhoto(file) {
  const session = await withSession();
  if (!session?.idToken) throw new Error('Please sign in again.');
  const safeName = `profile_photos/${session.uid}.jpg`;
  const cropDataUrl = await new Promise((resolve, reject) => {
    const image = new Image();
    image.onload = () => {
      const size = Math.min(image.width, image.height);
      const sx = Math.floor((image.width - size) / 2);
      const sy = Math.floor((image.height - size) / 2);
      const canvas = document.createElement('canvas');
      canvas.width = 512;
      canvas.height = 512;
      const ctx = canvas.getContext('2d');
      if (!ctx) {
        reject(new Error('Unable to process image.'));
        return;
      }
      ctx.drawImage(image, sx, sy, size, size, 0, 0, 512, 512);
      URL.revokeObjectURL(image.src);
      resolve(canvas.toDataURL('image/jpeg', 0.92));
    };
    image.onerror = () => reject(new Error('Unable to read image.'));
    image.src = URL.createObjectURL(file);
  });
  const base64 = cropDataUrl.split(',')[1] || '';
  const bytes = Uint8Array.from(atob(base64), (c) => c.charCodeAt(0));
  const response = await fetch(
    `https://firebasestorage.googleapis.com/v0/b/${STORAGE_BUCKET}/o?uploadType=media&name=${encodeURIComponent(safeName)}`,
    {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${session.idToken}`,
        'Content-Type': 'image/jpeg',
      },
      body: bytes,
    },
  );
  const payload = await response.json().catch(() => ({}));
  if (!response.ok) {
    throw new Error(
      payload?.error?.message ||
        payload?.error?.details?.[0]?.message ||
        'Photo upload failed.',
    );
  }
  const downloadToken = payload?.downloadTokens || payload?.metadata?.downloadTokens || '';
  const encodedPath = encodeURIComponent(safeName);
  return downloadToken
    ? `https://firebasestorage.googleapis.com/v0/b/${STORAGE_BUCKET}/o/${encodedPath}?alt=media&token=${downloadToken}`
    : `https://firebasestorage.googleapis.com/v0/b/${STORAGE_BUCKET}/o/${encodedPath}?alt=media`;
}
async function maybeNotifyBirthday() {
  if (!state.session || !state.userDoc) return;
  const birthday = getBirthdayFromUserDoc(state.userDoc);
  if (!birthday) return;
  const info = birthdayWindowInfo(birthday);
  if (!info || (!info.isReminderWindow && !info.isBirthdayToday)) return;

  const cache = await getBirthdayAlertCache();
  const cacheKey = `${state.session.uid}:${dayKey(new Date())}`;
  if (cache[cacheKey]) return;

  const fullName = clampText(state.userDoc?.fullName || state.session.email, 'Employee');
  const title = info.isBirthdayToday ? '🎂 Happy Birthday! 🎉' : '🥳 Birthday countdown';
  const message = info.isBirthdayToday
    ? `Happy Birthday, ${fullName}! May your day be full of cake, smiles, love, and beautiful surprises. 🎈👏`
    : `${fullName}'s birthday is in ${info.daysUntil} days! Get the cake and party poppers ready. 🎂🎊`;

  if (chrome.notifications?.create) {
    try {
      await chrome.notifications.create(cacheKey, {
        type: 'basic',
        iconUrl: NOTIFICATION_ICON,
        title,
        message,
        priority: 2,
      });
    } catch (_) {
      // Ignore notification failures and still mark the day as seen.
    }
  }

  await setBirthdayAlertCache({
    ...cache,
    [cacheKey]: true,
  });
}

async function loadTeamBirthdaysTomorrow() {
  try {
    const payload = await authFetch(`${FIRESTORE_BASE}:runQuery`, {
      method: 'POST',
      body: JSON.stringify({
        structuredQuery: {
          from: [{ collectionId: 'users' }],
          limit: 500,
        },
      }),
    });
    const seen = new Set();
    return payload
      .map(firestoreDocFromRunQuery)
      .filter(Boolean)
      .filter((profile) => profile.isActive !== false)
      .filter((profile) => officeRolesFromUserDoc(profile).some((role) => OFFICE_STAFF_ROLES.has(role)))
      .filter((profile) => {
        const birthday = getBirthdayFromUserDoc(profile);
        return birthday && birthdayWindowInfo(birthday)?.daysUntil === 1;
      })
      .map((profile) => ({
        id: profile.id,
        key: clampText(profile.email || profile.employeeId || profile.fullName || profile.name, '').toLowerCase(),
        name: clampText(
          profile.fullName || profile.name || displayNameFromEmail(profile.email),
          'Team member',
        ),
      }))
      .filter((profile) => {
        const key = profile.key || profile.name.toLowerCase();
        if (seen.has(key)) return false;
        seen.add(key);
        return true;
      });
  } catch (error) {
    console.warn('Unable to load tomorrow birthday reminders:', error);
    return [];
  }
}

async function maybeNotifyTeamBirthdays() {
  if (!state.session || state.teamBirthdaysTomorrow.length === 0) return;
  const names = state.teamBirthdaysTomorrow.map((profile) => profile.name);
  const cache = await getBirthdayAlertCache();
  const cacheKey = `team-tomorrow:${state.session.uid}:${dayKey(new Date())}:${names.join('|')}`;
  if (cache[cacheKey]) return;
  const message = names.length === 1
    ? `Tomorrow is ${names[0]}'s birthday! Get ready with cake, wishes, and happy claps. 🎂👏`
    : `Tomorrow we celebrate ${names.join(', ')}! Bring cute wishes and party cheer. 🎉🥳`;
  if (chrome.notifications?.create) {
    try {
      await chrome.notifications.create(cacheKey, {
        type: 'basic',
        iconUrl: NOTIFICATION_ICON,
        title: '🎁 Birthday tomorrow!',
        message,
        priority: 2,
      });
    } catch (_) {}
  }
  await setBirthdayAlertCache({ ...cache, [cacheKey]: true });
}

async function maybeNotifyUpdate() {
  if (!state.session) return;
  const updateInfo = state.updateInfo;
  if (!updateInfo?.latestVersion) return;
  const cache = await getUpdateAlertCache();
  const cacheKey = `${state.session.uid}:${updateInfo.latestVersion}`;
  if (cache[cacheKey]) return;

  const title = 'Office Suite update available';
  const message = updateInfo.forceUpdate
    ? `Version ${updateInfo.latestVersion} is required for the latest Office Suite experience.`
    : `Version ${updateInfo.latestVersion} is ready. The browser extension will update automatically when Chrome refreshes it.`;

  if (chrome.notifications?.create) {
    try {
      await chrome.notifications.create(`update-${cacheKey}`, {
        type: 'basic',
        iconUrl: NOTIFICATION_ICON,
        title,
        message,
        priority: 1,
      });
    } catch (_) {}
  }

  await setUpdateAlertCache({
    ...cache,
    [cacheKey]: true,
  });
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
  const fieldNames = Object.keys(fields || {});
  if (fieldNames.length === 0) return null;
  const updateMask = new URLSearchParams();
  for (const fieldName of fieldNames) {
    updateMask.append('updateMask.fieldPaths', fieldName);
  }
  const payload = await authFetch(
    `${FIRESTORE_BASE}/attendance/${docId}?${updateMask.toString()}`,
    {
    method: 'PATCH',
    body: JSON.stringify({ fields: encodeFields(fields) }),
    },
  );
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
    lateArrivalFineAmount: Number(doc.lateArrivalFineAmount || 0),
    lateArrivalMinutes: Number(doc.lateArrivalMinutes || 0),
    lateArrivalFineReason: doc.lateArrivalFineReason || '',
    fineHistory: Array.isArray(doc.fineHistory) ? doc.fineHistory : [],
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

function isSameCalendarDay(a, b) {
  return a.getFullYear() === b.getFullYear() &&
    a.getMonth() === b.getMonth() &&
    a.getDate() === b.getDate();
}

function endOfDay(date) {
  return new Date(date.getFullYear(), date.getMonth(), date.getDate(), 23, 59, 59);
}

function shiftExpired(checkIn, now = new Date()) {
  return now.getTime() - checkIn.getTime() >= SHIFT_DURATION_MS;
}

function isFseUser() {
  return officeRolesFromUserDoc(state.userDoc).includes('fse');
}

async function closeAttendanceRecord(record, checkOut) {
  const patched = await patchAttendanceDoc(record.id, {
    checkOut,
    status: 'Present',
  });
  const normalized = patched ? docIdToData(patched) : { ...record, checkOut, status: 'Present' };
  state.attendanceDocs = state.attendanceDocs.map((doc) =>
    doc.id === normalized.id ? normalized : doc,
  );
  if (state.currentRecord?.id === normalized.id) state.currentRecord = normalized;
  return normalized;
}

function getActiveAttendanceRecord() {
  const current = state.currentRecord && !state.currentRecord.checkOut
    ? state.attendanceDocs.find((doc) => doc.id === state.currentRecord.id) ||
      docIdToData(state.currentRecord)
    : null;
  if (current) return current;
  if (state.activeAttendanceId) {
    const pointerRecord = state.attendanceDocs.find((doc) => doc.id === state.activeAttendanceId);
    if (pointerRecord && !pointerRecord.checkOut) return pointerRecord;
  }
  return getOpenRecord(state.attendanceDocs);
}

function minutesBetween(a, b) {
  return Math.max(0, Math.ceil((b.getTime() - a.getTime()) / 60000));
}

function calculateLateArrivalFine(checkInAt) {
  const threshold = new Date(checkInAt);
  threshold.setHours(LATE_ARRIVAL_HOUR, LATE_ARRIVAL_MINUTE, 0, 0);
  if (checkInAt <= threshold) {
    return { lateMinutes: 0, amount: 0, reason: 'Checked in by 9:15 AM.' };
  }
  const lateMinutes = minutesBetween(threshold, checkInAt);
  return {
    lateMinutes,
    amount: LATE_ARRIVAL_FINE_PKR,
    reason: `Late arrival after 9:15 AM by ${lateMinutes} minute(s).`,
  };
}

function totalFineAmount(record) {
  return Number(record?.breakFineAmount || 0) +
    Number(record?.lateArrivalFineAmount || 0);
}

function combinedFineReason(record) {
  return [
    record?.lateArrivalFineReason,
    record?.breakFineReason,
  ].filter(Boolean).join(' • ');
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

function calculateLiveBreakFine(now, startAt) {
  return calculateBreakFine(now, startAt);
}

function getBreakWindowState(now = new Date(), record = null) {
  const start = new Date(now);
  start.setHours(13, 0, 0, 0);
  const end = new Date(now);
  end.setHours(13, 40, 0, 0);
  const canStart = now >= start && now <= end && !record?.breakActive && !record?.breakStartAt;
  const canEnd = Boolean(record?.breakActive && record.breakStartAt);
  return { start, end, canStart, canEnd };
}

function formatCountdown(minutes) {
  const safeMinutes = Math.max(0, Math.ceil(Number(minutes) || 0));
  const hours = Math.floor(safeMinutes / 60);
  const mins = safeMinutes % 60;
  if (hours <= 0) return `${mins} min`;
  return `${hours}h ${mins}m`;
}

function getGeolocation({ required = false } = {}) {
  return new Promise((resolve, reject) => {
    if (!navigator.geolocation) {
      if (required) {
        reject(new Error('Location access is required for check-in.'));
        return;
      }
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
      (error) => {
        if (required) {
          reject(
            new Error(
              error?.code === error.PERMISSION_DENIED
                ? 'Allow location access for the Office Suite extension in browser site settings.'
                : error?.code === error.TIMEOUT
                  ? 'Location timed out. Keep device location on and try again near a window.'
                  : 'Unable to read location. Check browser and device location permissions.',
            ),
          );
          return;
        }
        resolve(null);
      },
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
  const loadedUserDoc = await loadUserDoc(session);
  state.userDoc = validateOfficeUserDoc(
    await recoverApprovedOfficeRole(session, loadedUserDoc),
  );
  const migratedProfileFields = migrateUserProfileFields(state.userDoc);
  if (Object.keys(migratedProfileFields).length > 0) {
    try {
      await patchUserDoc(session.uid, {
        ...migratedProfileFields,
        updatedAt: new Date(),
      });
      state.userDoc = {
        ...(state.userDoc || {}),
        ...migratedProfileFields,
      };
    } catch (error) {
      console.warn('Office Suite profile migration skipped:', error);
    }
  }
  state.activeAttendanceId = getActiveAttendanceId(state.userDoc);
  state.attendanceDocs = await queryAttendanceDocs(
    buildUserIds(state.userDoc, session),
  );
  state.currentRecord = getTodayRecord(state.attendanceDocs);
  state.reportDocs = await queryAttendanceDocs(
    buildUserIds(state.userDoc, session),
    state.currentMonth,
  );
  state.updateInfo = await loadUpdateInfo();
  state.teamBirthdaysTomorrow = await loadTeamBirthdaysTomorrow();
  if (!state.selectedDayKey && state.currentRecord) {
    state.selectedDayKey = dayKey(new Date(state.currentRecord.checkIn));
  }
  await syncOverdueBreakFine();
  await syncProfileCompletionReminder();
  return true;
}

function missingProfileFields(userDoc) {
  const fields = [
    ['Full name', userDoc?.fullName || userDoc?.name],
    ['Phone', userDoc?.phone],
    ['CNIC', userDoc?.cnic],
    ['Bank name', userDoc?.bankName || userDoc?.bank || userDoc?.bankTitle],
    ['Account number', userDoc?.accountNumber || userDoc?.accountNo || userDoc?.iban],
    ['Date of birth', userDoc?.dateOfBirth || userDoc?.dob || userDoc?.birthday],
    ['Address', userDoc?.address],
    ['Profile photo', userDoc?.photoUrl || userDoc?.profilePhotoUrl],
  ];
  return fields
    .filter(([, value]) => value === null || value === undefined || String(value).trim() === '')
    .map(([label]) => label);
}

async function syncProfileCompletionReminder() {
  const activeRecord = getOpenRecord(state.attendanceDocs);
  const missingFields = missingProfileFields(state.userDoc);
  const enabled = Boolean(
    state.session &&
    activeRecord?.checkIn &&
    !activeRecord.checkOut &&
    missingFields.length > 0
  );
  await chrome.runtime.sendMessage({
    type: 'syncProfileReminder',
    payload: {
      active: enabled,
      userId: state.session?.uid || null,
      employeeName: clampText(
        state.userDoc?.fullName || state.userDoc?.name || displayNameFromEmail(state.session?.email),
        'Employee',
      ),
      checkInAt: activeRecord?.checkIn ? new Date(activeRecord.checkIn).toISOString() : null,
      missingFields,
    },
  });
}

async function syncOverdueBreakFine() {
  const current = getActiveAttendanceRecord();
  if (!current || !current.breakActive || !current.breakStartAt || current.breakEndAt) return;
  const now = new Date();
  const threshold = new Date(current.breakStartAt);
  threshold.setHours(14, 0, 0, 0);
  if (now <= threshold) return;
  const liveFine = calculateLiveBreakFine(now, new Date(current.breakStartAt));
  if (
    Number(current.breakFineAmount || 0) === Number(liveFine.amount || 0) &&
    Number(current.breakFineMinutes || 0) === Number(liveFine.lateMinutes || 0)
  ) {
    return;
  }
  try {
    await patchAttendanceDoc(current.id, {
      breakFineMinutes: liveFine.lateMinutes,
      breakFineAmount: liveFine.amount,
      breakFineReason: liveFine.reason,
      updatedAt: now,
    });
    const updated = state.attendanceDocs.map((doc) =>
      doc.id === current.id
        ? {
            ...doc,
            breakFineMinutes: liveFine.lateMinutes,
            breakFineAmount: liveFine.amount,
            breakFineReason: liveFine.reason,
          }
        : doc,
    );
    state.attendanceDocs = updated;
    state.currentRecord = updated.find((doc) => doc.id === current.id) || state.currentRecord;
  } catch (error) {
    console.warn('Unable to sync live break fine:', error);
  }
}

async function login() {
  setLoginMessage('Signing in...');
  loginBtn.disabled = true;
  loginBtn.textContent = 'Signing in...';
  try {
    const email = emailInput.value.trim();
    const password = passwordInput.value.trim();
    if (!email || !password) {
      throw new Error('Enter your email and password.');
    }
    const session = await signIn(email, password);
    await saveSession(session);
    await ensureCurrentData();
    setLoginMessage('Signed in successfully.', true);
    showApp();
    render();
    await showBirthdayLoginModal();
    await maybeShowBreakReminder();
    maybeNotifyBirthday().catch(() => {});
    maybeNotifyTeamBirthdays().catch(() => {});
  } catch (error) {
    state.session = null;
    state.userDoc = null;
    setLoginMessage(
      error.message ||
        'Unable to sign in. Use your Office Suite email or employee ID.',
    );
    loginMessage?.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
    try {
      await clearSession();
    } catch (cleanupError) {
      console.warn('Unable to clear rejected Office Suite session:', cleanupError);
    }
  } finally {
    loginBtn.disabled = false;
    loginBtn.textContent = 'Sign in';
  }
}

async function signOut() {
  await chrome.runtime.sendMessage({
    type: 'syncProfileReminder',
    payload: {
      active: false,
      userId: state.session?.uid || null,
      missingFields: [],
    },
  });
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
  const checkInButton = document.getElementById('checkInBtn');
  try {
    if (checkInButton) {
      checkInButton.disabled = true;
      checkInButton.textContent = 'Checking in...';
    }
    const session = await withSession();
    if (!session) return showLogin();
    await ensureCurrentData();
    const now = new Date();
    const openRecord = getOpenRecord(state.attendanceDocs);
    if (openRecord?.checkIn) {
      const openCheckIn = new Date(openRecord.checkIn);
      const staleDay = !isSameCalendarDay(openCheckIn, now);
      const expired = shiftExpired(openCheckIn, now);
      if (!staleDay && !expired) {
        state.currentRecord = openRecord;
        state.activeAttendanceId = openRecord.id;
        setAppMessage('You are already checked in.', true);
        render();
        return;
      }
      await closeAttendanceRecord(
        openRecord,
        staleDay ? endOfDay(openCheckIn) : new Date(openCheckIn.getTime() + SHIFT_DURATION_MS),
      );
      await patchUserDoc(session.uid, {
        activeAttendanceId: null,
        activeAttendanceStatus: null,
        activeAttendanceCheckIn: null,
        activeAttendanceUserId: null,
        updatedAt: now,
      });
    }

    const todayRecords = state.attendanceDocs
      .filter((doc) => doc.checkIn && isSameCalendarDay(new Date(doc.checkIn), now))
      .sort((a, b) => new Date(b.checkIn) - new Date(a.checkIn));
    const latestToday = todayRecords[0];
    if (latestToday?.checkIn && !shiftExpired(new Date(latestToday.checkIn), now)) {
      if (!latestToday.checkOut) {
        state.currentRecord = latestToday;
        render();
        return;
      }
      throw new Error('You have already checked out for today.');
    }

    const coords = isFseUser() ? await getGeolocation() : null;
    const lateArrivalFine = calculateLateArrivalFine(now);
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
      lateArrivalMinutes: lateArrivalFine.lateMinutes,
      lateArrivalFineAmount: lateArrivalFine.amount,
      lateArrivalFineReason: lateArrivalFine.reason,
      fineHistory: lateArrivalFine.amount > 0
        ? [{
            type: 'late_arrival',
            date: now,
            amount: lateArrivalFine.amount,
            lateMinutes: lateArrivalFine.lateMinutes,
            reason: lateArrivalFine.reason,
          }]
        : [],
      source: 'browser_extension',
    });
    if (created) {
      const normalized = docIdToData(created);
      state.attendanceDocs = [normalized, ...state.attendanceDocs];
      state.currentRecord = normalized;
      state.activeAttendanceId = created.id;
      state.userDoc = {
        ...(state.userDoc || {}),
        activeAttendanceId: created.id,
        activeAttendanceStatus: 'OnDuty',
        activeAttendanceCheckIn: now,
        activeAttendanceUserId: session.uid,
      };
      state.selectedDayKey = dayKey(now);
      setAppMessage(
        lateArrivalFine.amount > 0
          ? `Check-in saved. Late arrival fine applied: PKR ${lateArrivalFine.amount}.`
          : isFseUser() && !coords
          ? 'Check-in saved. Use Capture Location when GPS is available.'
          : 'Check-in saved.',
        true,
      );
      render();

      try {
        await patchUserDoc(session.uid, {
          activeAttendanceId: created.id,
          activeAttendanceStatus: 'OnDuty',
          activeAttendanceCheckIn: now,
          activeAttendanceUserId: session.uid,
          updatedAt: now,
        });
        await ensureCurrentData();
        render();
      } catch (syncError) {
        console.warn('Check-in saved; follow-up refresh is pending:', syncError);
      }
    }
  } catch (error) {
    setAppMessage(error.message || 'Check-in failed.');
  } finally {
    if (checkInButton?.isConnected) {
      checkInButton.disabled = false;
      checkInButton.textContent = 'Check In';
    }
  }
}

async function checkOut() {
  const checkOutButton = document.getElementById('checkOutBtn');
  try {
    if (checkOutButton) {
      checkOutButton.disabled = true;
      checkOutButton.textContent = 'Checking out...';
    }
    const session = await withSession();
    if (!session) return showLogin();
    await ensureCurrentData();
    const current = getActiveAttendanceRecord();
    if (!current) {
      setAppMessage('No active check-in found.');
      return;
    }
    const now = new Date();
    const checkInAt = new Date(current.checkIn);
    const expired = shiftExpired(checkInAt, now);
    const coords = isFseUser() ? await getGeolocation() : null;
    const checkOutAt = expired
      ? new Date(checkInAt.getTime() + SHIFT_DURATION_MS)
      : now;
    const patched = await patchAttendanceDoc(current.id, {
      checkOut: checkOutAt,
      ...(coords
        ? {
            checkOutLatitude: coords.latitude,
            checkOutLongitude: coords.longitude,
          }
        : {}),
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
    setAppMessage(
      isFseUser() && !coords
        ? 'Check-out saved. GPS was unavailable.'
        : 'Check-out saved.',
      true,
    );
    await ensureCurrentData();
    const refreshed = state.attendanceDocs.find((doc) => doc.id === current.id);
    if (refreshed) {
      state.currentRecord = docIdToData(refreshed);
    }
    render();
  } catch (error) {
    setAppMessage(error.message || 'Check-out failed.');
  } finally {
    if (checkOutButton?.isConnected) {
      checkOutButton.disabled = false;
      checkOutButton.textContent = 'Check Out';
    }
  }
}

async function startBreak() {
  try {
    const current = getActiveAttendanceRecord();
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
    const current = getActiveAttendanceRecord();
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
  const active = state.activeTab === 'attendance';
  const fading = state.previousTab === 'attendance' && !active && document.body.classList.contains('tab-switching');
  const record = getDisplayedAttendanceRecord();
  const checkedIn = Boolean(record && !record.checkOut);
  const liveState = checkedIn && !record?.breakActive;
  const breakState = Boolean(record?.breakActive);
  const hasCheckedOut = Boolean(record?.checkOut);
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
  const displayedCheckIn = getDisplayedCheckInTime(record);
  const checkInText = displayedCheckIn
      ? timeOnlyFmt.format(new Date(displayedCheckIn))
      : 'Not yet';
    const checkOutText = record?.checkOut
      ? timeOnlyFmt.format(new Date(record.checkOut))
      : 'Not yet';
    const username = clampText(
      state.userDoc?.fullName || displayNameFromEmail(state.session?.email),
      'Employee',
    );
  const locationText =
    record?.latitude && record?.longitude
      ? `${Number(record.latitude).toFixed(4)}, ${Number(record.longitude).toFixed(4)}`
      : 'Location unavailable';

  tabPanels.attendance.classList.toggle('hidden', !(active || fading));
  tabPanels.attendance.classList.toggle('tab-visible', active);
  tabPanels.attendance.classList.toggle('tab-fading', fading);
  tabPanels.attendance.innerHTML = `
    <section class="welcome-card">
      <div>
        <div class="welcome-kicker">Today&apos;s attendance</div>
        <h2>Hi ${username}!</h2>
        <p>${checkedIn
          ? 'You are currently checked in and ready for your shift.'
          : hasCheckedOut
            ? 'Today\'s shift is complete. Your check-out was saved successfully.'
            : 'You are not checked in yet. Tap check in to start your day.'}</p>
      </div>
      <span class="welcome-chip ${liveState || breakState ? 'live' : ''} ${checkedIn ? 'good' : 'neutral'}">
        <span class="status-dot"></span>
        ${checkedIn ? 'Checked in' : hasCheckedOut ? 'Checked out' : 'Not checked in'}
      </span>
    </section>

    <div class="grid-2">
      <div class="stat stat-accent">
        <div class="stat-label">Check-in Time</div>
        <div class="stat-value">${checkInText}</div>
        <div class="stat-note">${checkedIn
          ? 'Your current attendance punch is active.'
          : displayedCheckIn
            ? 'Today\'s check-in was recorded.'
            : 'No check-in has been saved yet.'}</div>
      </div>
      <div class="stat">
        <div class="stat-label">Check-out Time</div>
        <div class="stat-value">${checkOutText}</div>
        <div class="stat-note">${hasCheckedOut ? 'Checked out successfully.' : 'Waiting for checkout'}</div>
      </div>
    </div>

    <div class="detail-shell">
      <div class="detail-row"><span>Status</span><strong>${status}</strong></div>
      <div class="detail-row"><span>Location</span><strong>${locationText}</strong></div>
      <div class="detail-row"><span>Break</span><strong>${record?.breakActive ? 'Active' : 'Not active'}</strong></div>
      <div class="detail-row"><span>Fine today</span><strong>PKR ${totalFineAmount(record).toLocaleString()}</strong></div>
    </div>

    <div class="action-row">
      <button id="checkInBtn" class="primary-btn" type="button" ${record ? 'disabled' : ''}>${checkedIn ? 'Checked In' : hasCheckedOut ? 'Shift Complete' : 'Check In'}</button>
      <button id="checkOutBtn" class="secondary-btn" type="button" ${checkedIn ? '' : 'disabled'}>Check Out</button>
      <button id="captureLocationBtn" class="ghost-btn" type="button" ${checkedIn ? '' : 'disabled'}>Capture Location</button>
    </div>
  `;
}

function buildBreakTab() {
  const tabActive = state.activeTab === 'break';
  const fading = state.previousTab === 'break' && !tabActive && document.body.classList.contains('tab-switching');
  const record = state.currentRecord ? docIdToData(state.currentRecord) : null;
  const breakActive = Boolean(record?.breakActive);
  const now = new Date();
  const breakWindow = getBreakWindowState(now, record);
  const untilStart = minutesBetween(now, breakWindow.start);
  const untilEnd = minutesBetween(now, breakWindow.end);
  const breakStartText = record?.breakStartAt ? fmt.format(new Date(record.breakStartAt)) : 'No break started';
  const breakEndText = record?.breakEndAt ? fmt.format(new Date(record.breakEndAt)) : 'No break ended';
  const fineText = Number(record?.breakFineAmount || 0).toLocaleString();
  const lateText = `${Number(record?.breakFineMinutes || 0)} minute(s)`;
  const startButtonLabel = breakWindow.canStart ? 'Punch In Break' : 'Break locked';
  const endButtonLabel = breakWindow.canEnd ? 'Punch Out Break' : 'Punch Out Break';

  tabPanels.break.classList.toggle('hidden', !(tabActive || fading));
  tabPanels.break.classList.toggle('tab-visible', tabActive);
  tabPanels.break.classList.toggle('tab-fading', fading);
  tabPanels.break.innerHTML = `
    <section class="break-dashboard">
    <div class="panel-head break-header">
      <div>
        <div class="break-eyebrow">Daily break</div>
        <h2>Break Controls</h2>
        <p>One break per day from 1:00 PM to 1:40 PM. Fine applies after 2:00 PM.</p>
      </div>
      <span class="session-badge ${breakActive ? 'live' : ''}">
        <span class="status-dot"></span>
        ${breakActive ? 'Break active' : 'Break idle'}
      </span>
    </div>

    <section class="break-section">
      <div class="break-section-title">Session timeline</div>
      <div class="grid-2 break-metrics">
      <div class="stat break-stat break-stat-start">
        <div class="stat-label">Break Start</div>
        <div class="stat-value">${breakStartText}</div>
        <div class="stat-note">Punch start time</div>
      </div>
      <div class="stat break-stat break-stat-end">
        <div class="stat-label">Break End</div>
        <div class="stat-value">${breakEndText}</div>
        <div class="stat-note">Punch end time</div>
      </div>
      <div class="stat break-stat break-stat-late">
        <div class="stat-label">Late Minutes</div>
        <div class="stat-value">${lateText}</div>
        <div class="stat-note">After 2:00 PM threshold</div>
      </div>
      <div class="stat break-stat break-stat-fine">
        <div class="stat-label">Fine Amount</div>
        <div class="stat-value">PKR ${fineText}</div>
        <div class="stat-note">${clampText(record?.breakFineReason, 'No fine recorded yet.')}</div>
      </div>
      </div>
    </section>

    <section class="break-section break-window-section">
      <div class="break-section-title">Break window</div>
      <div class="detail-shell break-countdown">
        <div class="detail-row">
          <span>Opens</span>
          <strong>${now < breakWindow.start ? formatCountdown(untilStart) : 'Open now'}</strong>
        </div>
        <div class="detail-row">
          <span>Closes</span>
          <strong>${now <= breakWindow.end ? formatCountdown(untilEnd) : 'Closed'}</strong>
        </div>
      </div>
    </section>

    <section class="break-section break-action-section">
      <div class="break-section-title">Actions</div>
      <div class="action-row break-actions">
        <button
          id="breakStartBtn"
          class="primary-btn"
          type="button"
          ${breakWindow.canStart ? '' : 'disabled'}
          title="${breakWindow.canStart ? 'Start your break now.' : 'Available from 1:00 PM to 1:40 PM.'}"
        >${startButtonLabel}</button>
        <button
          id="breakEndBtn"
          class="secondary-btn"
          type="button"
          ${breakWindow.canEnd ? '' : 'disabled'}
          title="${breakWindow.canEnd ? 'End your active break now.' : 'Start a break first.'}"
        >${endButtonLabel}</button>
        <button id="captureBreakLocationBtn" class="ghost-btn" type="button">Capture Location</button>
      </div>
    </section>
    </section>
  `;
}

function attendanceDayStatus(doc) {
  if (!doc) return 'empty';
  if (totalFineAmount(doc) > 0) return 'fine';
  if (doc.status === 'Leave') return 'leave';
  if (doc.status === 'Absent') return 'absent';
  if (doc.checkOut) return 'present';
  return 'present';
}

function buildReportTab() {
  const active = state.activeTab === 'report';
  const fading = state.previousTab === 'report' && !active && document.body.classList.contains('tab-switching');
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
  const today = new Date();
  today.setHours(0, 0, 0, 0);
  const cells = [];
  for (let i = 0; i < firstDay; i += 1) {
    cells.push('<div class="day empty"></div>');
  }
  for (let day = 1; day <= monthDays; day += 1) {
    const key = `${month.getFullYear()}-${pad(month.getMonth() + 1)}-${pad(day)}`;
    const calendarDate = new Date(month.getFullYear(), month.getMonth(), day);
    const isSunday = calendarDate.getDay() === 0;
    const sunday = isSunday
      ? 'sunday'
      : '';
    const doc = docsByDay.get(key);
    const inferredAbsent = !doc && !isSunday && calendarDate < today;
    const status = inferredAbsent ? 'absent' : attendanceDayStatus(doc);
    const selected = state.selectedDayKey === key ? 'selected' : '';
    const label =
      status === 'fine'
        ? `Fine PKR ${totalFineAmount(doc).toLocaleString()}`
        : inferredAbsent
          ? 'Absent'
        : doc
          ? doc.status === 'Leave'
            ? 'Leave'
            : doc.status === 'Absent'
              ? 'Absent'
              : doc.checkOut
                ? 'Present'
                : 'On Duty'
          : '';
    cells.push(`
      <button class="day ${status} ${sunday} ${selected}" data-day="${key}" type="button">
        <span class="num">${day}</span>
        <span class="tiny">${label}</span>
      </button>
    `);
  }
  tabPanels.report.classList.toggle('hidden', !(active || fading));
  tabPanels.report.classList.toggle('tab-visible', active);
  tabPanels.report.classList.toggle('tab-fading', fading);
  tabPanels.report.innerHTML = `
    <section class="calendar-shell">
      <div class="calendar-top">
        <div>
          <div class="section-title">Attendance Calendar</div>
          <div class="section-subtitle">Month: ${monthLabel}</div>
        </div>
        <div class="calendar-controls">
          <button id="prevMonthBtn" class="ghost-btn" type="button" aria-label="Previous month">&lsaquo;</button>
          <button id="nextMonthBtn" class="ghost-btn" type="button" aria-label="Next month">&rsaquo;</button>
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
  const fineAmount = totalFineAmount(doc);
  return `
    <div class="panel-head">
      <div>
        <h2>Day Details</h2>
        <p>${parseDayKey(key).toLocaleDateString('en-PK', { weekday: 'long', day: 'numeric', month: 'short', year: 'numeric' })}</p>
      </div>
      ${fineAmount > 0 ? `<span class="fine-pill">PKR ${fineAmount.toLocaleString()} fine</span>` : ''}
    </div>
    <div class="detail-row"><span>Check-in</span><strong>${doc.checkIn ? fmt.format(new Date(doc.checkIn)) : 'Not recorded'}</strong></div>
    <div class="detail-row"><span>Check-out</span><strong>${doc.checkOut ? fmt.format(new Date(doc.checkOut)) : 'Not recorded'}</strong></div>
    <div class="detail-row"><span>Break Start</span><strong>${doc.breakStartAt ? fmt.format(new Date(doc.breakStartAt)) : 'Not recorded'}</strong></div>
    <div class="detail-row"><span>Break End</span><strong>${doc.breakEndAt ? fmt.format(new Date(doc.breakEndAt)) : 'Not recorded'}</strong></div>
    <div class="detail-row"><span>Fine Reason</span><strong>${clampText(combinedFineReason(doc), 'No fine recorded.')}</strong></div>
  `;
}

function buildFineTab() {
  const active = state.activeTab === 'fine';
  const fading = state.previousTab === 'fine' && !active && document.body.classList.contains('tab-switching');
  const monthFines = state.reportDocs
    .map(docIdToData)
    .filter((doc) => totalFineAmount(doc) > 0)
    .sort((a, b) => new Date(b.checkIn) - new Date(a.checkIn));
  const items = monthFines.length
    ? monthFines
        .map(
          (doc) => `
            <div class="detail-row">
              <span>${fmt.format(new Date(doc.checkIn))}</span>
              <strong>PKR ${totalFineAmount(doc).toLocaleString()}<br /><small>${clampText(combinedFineReason(doc), 'Fine recorded')}</small></strong>
            </div>
          `,
        )
        .join('')
    : `
      <div class="fine-empty">
        <div class="fine-empty-icon" aria-hidden="true">✓</div>
        <div>
          <strong>No fines this month</strong>
          <p>Your break record is clear for the selected month.</p>
        </div>
      </div>`;

  tabPanels.fine.classList.toggle('hidden', !(active || fading));
  tabPanels.fine.classList.toggle('tab-visible', active);
  tabPanels.fine.classList.toggle('tab-fading', fading);
  tabPanels.fine.innerHTML = `
    <section class="fine-dashboard">
    <div class="panel-head fine-header">
      <div>
        <div class="fine-eyebrow">Monthly overview</div>
        <h2>Fine Tracking</h2>
        <p>Shows why the fine was assigned, how late it was, and the daily amount.</p>
      </div>
      <span class="session-badge">${monthFines.length} ${monthFines.length === 1 ? 'item' : 'items'}</span>
    </div>
    <section class="fine-list-section">
      <div class="fine-section-title">Fine history</div>
      <div class="detail-shell fine-list">${items}</div>
    </section>
    </section>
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
  const profileEditBtn = document.getElementById('profileEditBtn');
  const profileExportBtn = document.getElementById('profileExportBtn');
  const profileSaveBtn = document.getElementById('profileSaveBtn');
  const profileCancelBtn = document.getElementById('profileCancelBtn');
  const profilePhotoBtn = document.getElementById('profilePhotoBtn');
  const profilePhotoInput = document.getElementById('profilePhotoInput');

  checkInBtn?.addEventListener('click', checkIn);
  checkOutBtn?.addEventListener('click', checkOut);
  captureLocationBtn?.addEventListener('click', async () => {
    const coords = await getGeolocation();
    if (!coords) {
      setLoginMessage('Location permission was not granted.');
      return;
    }
    const current = getActiveAttendanceRecord();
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
  if (breakStartBtn) {
    breakStartBtn.disabled = !getBreakWindowState(new Date(), getActiveAttendanceRecord()).canStart;
  }
  if (breakEndBtn) {
    breakEndBtn.disabled = !getBreakWindowState(new Date(), getActiveAttendanceRecord()).canEnd;
  }
  captureBreakLocationBtn?.addEventListener('click', async () => {
    const current = getActiveAttendanceRecord();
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

  profileEditBtn?.addEventListener('click', () => {
    state.profileEditMode = true;
    render();
  });
  profileExportBtn?.addEventListener('click', async () => {
    try {
      profileExportBtn.disabled = true;
      profileExportBtn.textContent = 'Preparing...';
      await exportEmployeePdf();
    } catch (error) {
      setLoginMessage(error.message || 'PDF export failed.');
    } finally {
      if (profileExportBtn.isConnected) {
        profileExportBtn.disabled = false;
        profileExportBtn.textContent = 'Export PDF';
      }
    }
  });
  profileCancelBtn?.addEventListener('click', () => {
    state.profileEditMode = false;
    render();
  });
  profileSaveBtn?.addEventListener('click', async () => {
    try {
      state.profileSaving = true;
      profileSaveBtn.disabled = true;
      profileSaveBtn.textContent = 'Saving...';
      await saveProfileFromInputs();
      setLoginMessage('Profile updated.', true);
    } catch (error) {
      setLoginMessage(error.message || 'Profile update failed.');
    } finally {
      state.profileSaving = false;
      render();
    }
  });
  profilePhotoBtn?.addEventListener('click', () => profilePhotoInput?.click());
  profilePhotoInput?.addEventListener('change', async () => {
    const file = profilePhotoInput.files?.[0];
    if (!file) return;
    try {
      state.profilePhotoLoading = true;
      render();
      const url = await uploadProfilePhoto(file);
      await patchUserDoc(state.session.uid, { photoUrl: url, updatedAt: new Date() });
      await ensureCurrentData();
      setLoginMessage('Profile photo updated.', true);
      render();
    } catch (error) {
      setLoginMessage(error.message || 'Photo upload failed.');
    } finally {
      state.profilePhotoLoading = false;
      profilePhotoInput.value = '';
      render();
    }
  });
  tabPanels.report.querySelectorAll('.day').forEach((button) => {
    button.addEventListener('click', async () => {
      state.selectedDayKey = button.dataset.day;
      render();
    });
  });
}

function renderBanner() {
  const record = getDisplayedAttendanceRecord();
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
  const birthday = getBirthdayFromUserDoc(state.userDoc);
  const birthdayInfo = birthdayWindowInfo(birthday);
  const birthdayChip = birthdayInfo
    ? birthdayInfo.isBirthdayToday
      ? 'Birthday today'
      : `Birthday in ${birthdayInfo.daysUntil} days`
    : '';
  const updateChip = state.updateInfo?.latestVersion
    ? `Update ${state.updateInfo.latestVersion}`
    : '';
  const tomorrowBirthdayNames = state.teamBirthdaysTomorrow.map((profile) => profile.name);
  const tomorrowBirthdaySafeNames = tomorrowBirthdayNames.map(escapeHtml);
  const tomorrowBirthdayCard = tomorrowBirthdayNames.length
    ? `
      <div class="birthday-card birthday-tomorrow">
        <div class="birthday-icon" aria-hidden="true">🎁</div>
        <div class="birthday-copy">
          <div class="birthday-title">Birthday tomorrow</div>
          <div class="birthday-subtitle">${tomorrowBirthdaySafeNames.length === 1
            ? `Tomorrow is ${tomorrowBirthdaySafeNames[0]}&apos;s birthday. Let&apos;s celebrate together!`
            : `Tomorrow: ${tomorrowBirthdaySafeNames.join(', ')} celebrate their birthdays.`}</div>
        </div>
        <div class="birthday-countdown">1d</div>
      </div>`
    : '';
  setBanner(`
    <strong>Hi ${clampText(state.userDoc?.fullName || displayNameFromEmail(state.session.email), 'Employee')}!</strong>
    <div class="banner-date">${todayLabel}</div>
    <div class="row">
      <span class="chip ${live ? 'live' : ''}">
        <span class="status-dot"></span>
        ${status}
      </span>
      ${birthdayChip ? `<span class="chip live"><span class="status-dot"></span>${birthdayChip}</span>` : ''}
      ${updateChip ? `<span class="chip ${state.updateInfo?.forceUpdate ? 'warning' : ''}"><span class="status-dot"></span>${updateChip}</span>` : ''}
      <span class="chip">Month: ${monthKey(state.currentMonth)}</span>
    </div>
    ${tomorrowBirthdayCard}
    ${
      state.updateInfo
        ? `
      <div class="update-card ${state.updateInfo.forceUpdate ? 'update-force' : ''}">
        <div class="update-copy">
          <div class="update-title">Update available</div>
          <div class="update-subtitle">
            ${state.updateInfo.forceUpdate
              ? `Version ${state.updateInfo.latestVersion} is required.`
              : `Version ${state.updateInfo.latestVersion} is ready and will auto-update from Chrome.`}
          </div>
        </div>
        <div class="update-badge">v${state.updateInfo.latestVersion}</div>
      </div>`
        : ''
    }
  `);
}

async function showBirthdayLoginModal() {
  if (!birthdayModal) return;
  if (!state.session || !state.userDoc) {
    closeBirthdayModal();
    return;
  }
  const birthday = getBirthdayFromUserDoc(state.userDoc);
  const birthdayInfo = birthdayWindowInfo(birthday);
  if (!birthdayInfo || (!birthdayInfo.isReminderWindow && !birthdayInfo.isBirthdayToday)) {
    closeBirthdayModal();
    return;
  }
  const day = dayKey(new Date());
  const seenData = await chrome.storage.local.get(BIRTHDAY_MODAL_SEEN_KEY);
  const seen = seenData[BIRTHDAY_MODAL_SEEN_KEY] || {};
  const seenKey = `${state.session.uid}:${day}`;
  if (seen[seenKey]) {
    closeBirthdayModal();
    return;
  }
  const fullName = clampText(state.userDoc?.fullName || displayNameFromEmail(state.session.email), 'Employee');
  openBirthdayModal(birthdayInfo, fullName);
  await chrome.storage.local.set({
    [BIRTHDAY_MODAL_SEEN_KEY]: {
      ...seen,
      [seenKey]: true,
    },
  });
}

function formatDateTime(value) {
  if (!value) return 'Not recorded';
  const date = value instanceof Date ? value : new Date(value);
  if (Number.isNaN(date.getTime())) return 'Not recorded';
  return fmt.format(date);
}

function formatDateOnly(value) {
  if (!value) return 'Not provided';
  const date = value instanceof Date ? value : new Date(value);
  if (Number.isNaN(date.getTime())) return 'Not provided';
  return new Intl.DateTimeFormat('en-PK', {
    day: '2-digit',
    month: 'long',
    year: 'numeric',
  }).format(date);
}

function pdfPlainText(value) {
  return String(value ?? '')
    .normalize('NFKD')
    .replace(/[^\x20-\x7E]/g, '');
}

function pdfSafeText(value) {
  return pdfPlainText(value)
    .replace(/\\/g, '\\\\')
    .replace(/\(/g, '\\(')
    .replace(/\)/g, '\\)');
}

function wrapPdfLine(value, maxLength = 88) {
  const words = pdfPlainText(value).split(/\s+/).filter(Boolean);
  if (words.length === 0) return [''];
  const lines = [];
  let line = '';
  for (const word of words) {
    if (word.length > maxLength) {
      if (line) lines.push(line);
      for (let index = 0; index < word.length; index += maxLength) {
        lines.push(word.slice(index, index + maxLength));
      }
      line = '';
      continue;
    }
    const candidate = line ? `${line} ${word}` : word;
    if (candidate.length > maxLength) {
      lines.push(line);
      line = word;
    } else {
      line = candidate;
    }
  }
  if (line) lines.push(line);
  return lines;
}

function pdfRgb(color) {
  return color.map((value) => Number(value).toFixed(3)).join(' ');
}

function pdfText(x, y, value, size = 10, color = [0.08, 0.2, 0.15], font = 'F1') {
  return `${pdfRgb(color)} rg BT /${font} ${size} Tf ${x} ${y} Td (${pdfSafeText(value)}) Tj ET`;
}

function pdfRect(x, y, width, height, color, stroke = null) {
  const commands = [`${pdfRgb(color)} rg`, `${x} ${y} ${width} ${height} re f`];
  if (stroke) {
    commands.push(`${pdfRgb(stroke)} RG`, `${x} ${y} ${width} ${height} re S`);
  }
  return commands.join('\n');
}

function pdfGetEstimatesLogo(x, y) {
  const green = [0.32, 0.59, 0.45];
  const darkGreen = [0.08, 0.29, 0.2];
  const white = [1, 1, 1];
  const commands = [
    pdfRect(x, y, 190, 48, white),
    pdfRect(x + 10, y + 13, 25, 27, green),
    pdfRect(x + 28, y + 13, 17, 12, darkGreen),
    pdfRect(x + 10, y + 4, 35, 7, green),
    pdfRect(x + 31, y + 29, 14, 11, green),
    pdfRect(x + 15, y + 31, 13, 4, white),
  ];
  for (let row = 0; row < 2; row += 1) {
    for (let column = 0; column < 3; column += 1) {
      commands.push(pdfRect(x + 15 + column * 5, y + 19 + row * 6, 3, 4, white));
    }
  }
  commands.push(
    pdfText(x + 54, y + 27, 'GET ESTIMATES', 11, darkGreen, 'F2'),
    pdfText(x + 54, y + 13, 'GET SMART, GET ESTIMATES', 5.5, [0.27, 0.36, 0.32], 'F2'),
  );
  return commands;
}

function buildPdfDocument(pageStreams) {
  const pageRefs = pageStreams.map((_, index) => `${5 + index * 2} 0 R`).join(' ');
  const objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    `<< /Type /Pages /Kids [${pageRefs}] /Count ${pageStreams.length} >>`,
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>',
  ];
  pageStreams.forEach((content, index) => {
    const pageObjectNumber = 5 + index * 2;
    const contentObjectNumber = pageObjectNumber + 1;
    objects.push(
      `<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> /Contents ${contentObjectNumber} 0 R >>`,
      `<< /Length ${content.length} >>\nstream\n${content}\nendstream`,
    );
  });

  let pdf = '%PDF-1.4\n%\xE2\xE3\xCF\xD3\n';
  const offsets = [0];
  objects.forEach((object, index) => {
    offsets.push(pdf.length);
    pdf += `${index + 1} 0 obj\n${object}\nendobj\n`;
  });
  const xrefOffset = pdf.length;
  pdf += `xref\n0 ${objects.length + 1}\n0000000000 65535 f \n`;
  for (let index = 1; index < offsets.length; index += 1) {
    pdf += `${String(offsets[index]).padStart(10, '0')} 00000 n \n`;
  }
  pdf += `trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n${xrefOffset}\n%%EOF`;
  return Uint8Array.from(pdf, (character) => character.charCodeAt(0) & 0xff);
}

function createSimplePdf(lines) {
  const wrappedLines = lines.flatMap((line) => wrapPdfLine(line));
  const pages = [];
  for (let index = 0; index < wrappedLines.length; index += 49) {
    const commands = wrappedLines
      .slice(index, index + 49)
      .map((line, lineIndex) => pdfText(42, 800 - lineIndex * 14, line));
    pages.push(commands.join('\n'));
  }
  return buildPdfDocument(pages.length ? pages : [pdfText(42, 800, 'Office Suite Employee Report')]);
}

function formatPdfTime(value) {
  if (!value) return 'Not recorded';
  const date = value instanceof Date ? value : new Date(value);
  if (Number.isNaN(date.getTime())) return 'Not recorded';
  return new Intl.DateTimeFormat('en-PK', {
    hour: 'numeric',
    minute: '2-digit',
    hour12: true,
  }).format(date);
}

function employeeReportData() {
  const user = state.userDoc || {};
  const fullName = clampText(
    user.fullName || user.name || displayNameFromEmail(state.session?.email),
    'Employee',
  );
  const month = state.currentMonth;
  const monthLabel = month.toLocaleString('en-PK', { month: 'long', year: 'numeric' });
  const today = startOfDay(new Date());
  const recordsByDay = new Map(
    state.reportDocs
      .map(docIdToData)
      .filter((record) => record.checkIn)
      .map((record) => [dayKey(new Date(record.checkIn)), record]),
  );
  const monthDays = new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate();
  const attendanceLines = [];
  let presentDays = 0;
  let absentDays = 0;
  let fineTotal = 0;

  for (let day = 1; day <= monthDays; day += 1) {
    const date = new Date(month.getFullYear(), month.getMonth(), day);
    const key = dayKey(date);
    const record = recordsByDay.get(key);
    if (record) {
      const status = record.status === 'Leave'
        ? 'Leave'
        : record.status === 'Absent'
          ? 'Absent'
          : 'Present';
      if (status === 'Present') presentDays += 1;
      if (status === 'Absent') absentDays += 1;
      const fine = totalFineAmount(record);
      fineTotal += fine;
      attendanceLines.push({
        date: key,
        status,
        checkIn: formatPdfTime(record.checkIn),
        checkOut: formatPdfTime(record.checkOut),
        fine,
      });
    } else if (date < today && date.getDay() !== 0) {
      absentDays += 1;
      attendanceLines.push({
        date: key,
        status: 'Absent',
        checkIn: 'Not recorded',
        checkOut: 'Not recorded',
        fine: 0,
      });
    }
  }

  return {
    fullName,
    email: clampText(user.email || state.session?.email),
    role: clampText(user.role || 'Office staff'),
    phone: clampText(user.phone),
    cnic: clampText(user.cnic),
    dob: formatDateOnly(user.dateOfBirth || user.dob || user.birthday),
    bankName: clampText(user.bankName || user.bank || user.bankTitle),
    accountNumber: clampText(user.accountNumber || user.accountNo || user.iban),
    joined: formatDateOnly(user.joinedAt || user.createdAt),
    address: clampText(user.address),
    monthLabel,
    generatedAt: formatDateTime(new Date()),
    presentDays,
    absentDays,
    fineTotal,
    rows: attendanceLines,
  };
}

function employeePdfLines() {
  const report = employeeReportData();
  return [
    'OFFICE SUITE - EMPLOYEE DATA REPORT',
    `Name: ${report.fullName}`,
    `Reporting month: ${report.monthLabel}`,
    ...report.rows.map((row) =>
      `${row.date} | ${row.status} | In: ${row.checkIn} | Out: ${row.checkOut} | Fine: PKR ${row.fine}`),
  ];
}

function truncatePdfValue(value, maxLength) {
  const text = pdfPlainText(value);
  return text.length > maxLength ? `${text.slice(0, Math.max(0, maxLength - 3))}...` : text;
}

function createStyledEmployeePdf(report) {
  const firstPageCapacity = 16;
  const continuationCapacity = 24;
  const chunks = [];
  chunks.push(report.rows.slice(0, firstPageCapacity));
  for (let index = firstPageCapacity; index < report.rows.length; index += continuationCapacity) {
    chunks.push(report.rows.slice(index, index + continuationCapacity));
  }
  if (chunks.length === 0) chunks.push([]);
  const totalPages = chunks.length;
  const green = [0.055, 0.31, 0.22];
  const brightGreen = [0.12, 0.64, 0.35];
  const ink = [0.06, 0.18, 0.13];
  const muted = [0.34, 0.43, 0.39];
  const paleGreen = [0.92, 0.97, 0.94];
  const border = [0.78, 0.88, 0.82];

  return buildPdfDocument(chunks.map((rows, pageIndex) => {
    const commands = [
      pdfRect(0, 0, 595, 842, [0.985, 0.992, 0.988]),
      pdfRect(0, 758, 595, 84, green),
      pdfRect(0, 758, 9, 84, brightGreen),
      ...pdfGetEstimatesLogo(28, 776),
      pdfText(238, 806, 'EMPLOYEE REPORT', 14, [1, 1, 1], 'F2'),
      pdfText(238, 786, 'Office Suite Attendance & Fines', 8.5, [0.78, 0.94, 0.85]),
      pdfText(466, 806, report.monthLabel, 9, [1, 1, 1], 'F2'),
      pdfText(466, 788, `Page ${pageIndex + 1} of ${totalPages}`, 7.5, [0.78, 0.94, 0.85]),
    ];

    let tableHeaderY;
    let rowStartY;
    if (pageIndex === 0) {
      commands.push(
        pdfRect(30, 590, 535, 148, [1, 1, 1], border),
        pdfText(46, 715, 'EMPLOYEE PROFILE', 9, brightGreen, 'F2'),
        pdfText(46, 690, truncatePdfValue(report.fullName, 34), 16, ink, 'F2'),
        pdfText(46, 672, truncatePdfValue(report.role, 30), 9, muted),
        pdfText(236, 708, 'EMAIL', 7, muted, 'F2'),
        pdfText(236, 692, truncatePdfValue(report.email, 37), 9, ink),
        pdfText(236, 670, 'PHONE', 7, muted, 'F2'),
        pdfText(236, 654, truncatePdfValue(report.phone, 24), 9, ink),
        pdfText(420, 708, 'CNIC', 7, muted, 'F2'),
        pdfText(420, 692, truncatePdfValue(report.cnic, 22), 9, ink),
        pdfText(420, 670, 'DATE OF BIRTH', 7, muted, 'F2'),
        pdfText(420, 654, truncatePdfValue(report.dob, 22), 9, ink),
        pdfText(46, 630, 'BANK NAME', 7, muted, 'F2'),
        pdfText(46, 614, truncatePdfValue(report.bankName, 28), 9, ink),
        pdfText(236, 630, 'ACCOUNT NUMBER', 7, muted, 'F2'),
        pdfText(236, 614, truncatePdfValue(report.accountNumber, 30), 9, ink),
        pdfText(420, 630, 'JOINED', 7, muted, 'F2'),
        pdfText(420, 614, truncatePdfValue(report.joined, 22), 9, ink),
        pdfText(46, 605, 'ADDRESS', 7, muted, 'F2'),
        pdfText(46, 593, truncatePdfValue(report.address, 82), 8, ink),
        pdfRect(30, 515, 165, 56, paleGreen, border),
        pdfRect(215, 515, 165, 56, [1, 0.95, 0.94], [0.95, 0.8, 0.78]),
        pdfRect(400, 515, 165, 56, [1, 0.97, 0.89], [0.94, 0.84, 0.65]),
        pdfText(46, 551, 'PRESENT DAYS', 8, muted, 'F2'),
        pdfText(46, 529, String(report.presentDays), 18, green, 'F2'),
        pdfText(231, 551, 'ABSENT DAYS', 8, muted, 'F2'),
        pdfText(231, 529, String(report.absentDays), 18, [0.75, 0.16, 0.17], 'F2'),
        pdfText(416, 551, 'TOTAL FINES', 8, muted, 'F2'),
        pdfText(416, 529, `PKR ${report.fineTotal}`, 18, [0.72, 0.42, 0.06], 'F2'),
        pdfText(30, 490, 'ATTENDANCE DETAILS', 10, green, 'F2'),
      );
      tableHeaderY = 455;
      rowStartY = 431;
    } else {
      commands.push(
        pdfRect(30, 704, 535, 34, paleGreen, border),
        pdfText(44, 718, `${truncatePdfValue(report.fullName, 45)} - attendance continued`, 10, green, 'F2'),
        pdfText(30, 677, 'ATTENDANCE DETAILS', 10, green, 'F2'),
      );
      tableHeaderY = 642;
      rowStartY = 618;
    }

    commands.push(
      pdfRect(30, tableHeaderY, 535, 24, green),
      pdfText(40, tableHeaderY + 8, 'DATE', 8, [1, 1, 1], 'F2'),
      pdfText(124, tableHeaderY + 8, 'STATUS', 8, [1, 1, 1], 'F2'),
      pdfText(211, tableHeaderY + 8, 'CHECK IN', 8, [1, 1, 1], 'F2'),
      pdfText(326, tableHeaderY + 8, 'CHECK OUT', 8, [1, 1, 1], 'F2'),
      pdfText(475, tableHeaderY + 8, 'FINE', 8, [1, 1, 1], 'F2'),
    );

    if (rows.length === 0) {
      commands.push(
        pdfRect(30, rowStartY - 2, 535, 28, [1, 1, 1], border),
        pdfText(44, rowStartY + 8, 'No attendance records are available for this month.', 9, muted),
      );
    } else {
      rows.forEach((row, index) => {
        const y = rowStartY - index * 24;
        const rowColor = index % 2 === 0 ? [1, 1, 1] : [0.965, 0.982, 0.972];
        const statusColor = row.status === 'Absent'
          ? [0.78, 0.15, 0.16]
          : row.status === 'Leave'
            ? [0.76, 0.46, 0.08]
            : green;
        commands.push(
          pdfRect(30, y, 535, 24, rowColor, border),
          pdfText(40, y + 8, row.date, 8, ink),
          pdfRect(116, y + 4, 65, 16,
            row.status === 'Absent'
              ? [1, 0.9, 0.9]
              : row.status === 'Leave'
                ? [1, 0.95, 0.82]
                : [0.87, 0.96, 0.9]),
          pdfText(124, y + 8, row.status, 8, statusColor, 'F2'),
          pdfText(211, y + 8, truncatePdfValue(row.checkIn, 18), 8, ink),
          pdfText(326, y + 8, truncatePdfValue(row.checkOut, 18), 8, ink),
          pdfText(475, y + 8, `PKR ${row.fine}`, 8, row.fine > 0 ? [0.72, 0.36, 0.04] : muted, row.fine > 0 ? 'F2' : 'F1'),
        );
      });
    }

    commands.push(
      pdfRect(30, 35, 535, 1, border),
      pdfText(30, 18, `Generated ${report.generatedAt}`, 7, muted),
      pdfText(372, 18, 'Private employee record - Office Suite', 7, muted),
    );
    return commands.join('\n');
  }));
}

async function exportEmployeePdf() {
  if (!state.session || !state.userDoc) throw new Error('Employee data is not available.');
  const fullName = clampText(
    state.userDoc.fullName || state.userDoc.name || displayNameFromEmail(state.session.email),
    'employee',
  );
  const safeName = fullName.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '') || 'employee';
  const monthKey = `${state.currentMonth.getFullYear()}-${pad(state.currentMonth.getMonth() + 1)}`;
  const bytes = createStyledEmployeePdf(employeeReportData());
  const url = URL.createObjectURL(new Blob([bytes], { type: 'application/pdf' }));
  try {
    await chrome.downloads.download({
      url,
      filename: `office-suite-${safeName}-${monthKey}.pdf`,
      saveAs: true,
    });
    setAppMessage('Employee PDF export is ready.', true);
  } finally {
    window.setTimeout(() => URL.revokeObjectURL(url), 60000);
  }
}

async function saveProfileFromInputs() {
  const fullName = document.getElementById('profileFullName')?.value.trim() || '';
  const phone = document.getElementById('profilePhone')?.value.trim() || '';
  const cnic = document.getElementById('profileCnic')?.value.trim() || '';
  const dob = document.getElementById('profileDob')?.value.trim() || '';
  const address = document.getElementById('profileAddress')?.value.trim() || '';
  const dateMatch = /^(\d{4})-(\d{2})-(\d{2})$/.exec(dob);
  if (!dateMatch) {
    throw new Error('Enter Date of Birth in YYYY-MM-DD format.');
  }
  const [, yearText, monthText, dayText] = dateMatch;
  const parsedDob = new Date(
    Number(yearText),
    Number(monthText) - 1,
    Number(dayText),
    12,
  );
  if (
    Number.isNaN(parsedDob.getTime()) ||
    parsedDob.getFullYear() !== Number(yearText) ||
    parsedDob.getMonth() !== Number(monthText) - 1 ||
    parsedDob.getDate() !== Number(dayText) ||
    parsedDob > new Date()
  ) {
    throw new Error('Enter a valid Date of Birth in YYYY-MM-DD format.');
  }
  const payload = {
    fullName,
    name: fullName,
    phone,
    cnic,
    bankName: document.getElementById('profileBankName')?.value.trim() || '',
    accountNumber:
      document.getElementById('profileAccountNumber')?.value.trim() || '',
    address,
    dateOfBirth: parsedDob,
    dob: parsedDob,
    birthday: parsedDob,
    updatedAt: new Date(),
  };
  await patchUserDoc(state.session.uid, payload);
  state.profileEditMode = false;
  await ensureCurrentData();
  render();
}
function buildProfileTab() {
  const active = state.activeTab === 'profile';
  const fading =
    state.previousTab === 'profile' &&
    !active &&
    document.body.classList.contains('tab-switching');

  const fullName = clampText(
    state.userDoc?.fullName || state.userDoc?.name || displayNameFromEmail(state.session?.email),
    'Employee',
  );
  const role = clampText(state.userDoc?.role || 'Office staff', 'Office staff');
  const phone = clampText(state.userDoc?.phone);
  const cnic = clampText(state.userDoc?.cnic);
  const accountNumber = clampText(
    state.userDoc?.accountNumber || state.userDoc?.accountNo || state.userDoc?.iban,
    'Not provided',
  );
  const bankName = clampText(
    state.userDoc?.bankName || state.userDoc?.bank || state.userDoc?.bankTitle,
  );
  const address = clampText(state.userDoc?.address);
  const dob = formatDateOnly(
    state.userDoc?.dateOfBirth || state.userDoc?.dob || state.userDoc?.birthday,
  );
  const joined = formatDateOnly(state.userDoc?.joinedAt || state.userDoc?.createdAt);
  const activeStatus = state.currentRecord
    ? state.currentRecord.checkOut
      ? 'Checked out'
      : state.currentRecord.breakActive
        ? 'On break'
        : 'Checked in'
    : 'Not checked in';
  const checkInTime = formatDateTime(getDisplayedCheckInTime(getDisplayedAttendanceRecord()));
  const checkOutTime = formatDateTime(getDisplayedAttendanceRecord()?.checkOut);
  const profilePhotoUrl = state.userDoc?.photoUrl || state.userDoc?.profilePhotoUrl || null;

  tabPanels.profile.classList.toggle('hidden', !(active || fading));
  tabPanels.profile.classList.toggle('tab-visible', active);
  tabPanels.profile.classList.toggle('tab-fading', fading);
  tabPanels.profile.innerHTML = `
    <section class="section-card profile-hero profile-hero--large">
      <div class="profile-avatar profile-avatar--large ${profilePhotoUrl ? 'has-photo' : ''}">
        ${
          profilePhotoUrl
            ? `<img src="${profilePhotoUrl}" alt="${escapeHtml(fullName)} profile photo" />`
            : `<span>${escapeHtml(fullName.charAt(0).toUpperCase())}</span>`
        }
      </div>
      <div class="profile-hero-copy">
        <div class="section-kicker">Profile</div>
        <h2>${escapeHtml(fullName)}</h2>
        <p>${escapeHtml(role)}</p>
      </div>
      <div class="profile-hero-actions">
        <div class="profile-hero-chip">${activeStatus}</div>
        <button id="profileExportBtn" class="ghost-btn profile-hero-btn profile-export-btn" type="button">Export PDF</button>
        <button id="profileEditBtn" class="ghost-btn profile-hero-btn" type="button">Edit</button>
      </div>
    </section>

    <div class="grid-2 profile-grid">
      <div class="stat">
        <div class="stat-label">Check-In Time</div>
        <div class="stat-value">${checkInTime}</div>
        <div class="stat-note">Current session check-in</div>
      </div>
      <div class="stat">
        <div class="stat-label">Check-Out Time</div>
        <div class="stat-value">${checkOutTime}</div>
        <div class="stat-note">Latest recorded check-out</div>
      </div>
    </div>

    <div class="section-card profile-form-card">
      <div class="panel-head">
        <div>
          <h2>${state.profileEditMode ? 'Edit profile' : 'Profile details'}</h2>
          <p>Keep your contact details up to date for attendance, alerts, and account records.</p>
        </div>
        <span class="session-badge ${profilePhotoUrl ? 'live' : ''}">
          <span class="status-dot"></span>
          ${profilePhotoUrl ? 'Photo set' : 'No photo'}
        </span>
      </div>

      ${
        state.profileEditMode
          ? `
        <div class="profile-upload-row">
          <button id="profilePhotoBtn" class="secondary-btn profile-upload-btn" type="button">
            ${state.profilePhotoLoading ? 'Uploading photo...' : 'Upload photo'}
          </button>
          <input id="profilePhotoInput" type="file" accept="image/*" class="hidden" />
        </div>
        <div class="profile-section-group">
          <div class="profile-group-title">Personal details</div>
          <div class="field-grid profile-edit-grid">
            <label class="field"><span>Full Name</span><input id="profileFullName" type="text" value="${escapeHtml(fullName)}" /></label>
            <label class="field"><span>Date of Birth</span><input id="profileDob" type="text" inputmode="numeric" placeholder="YYYY-MM-DD" maxlength="10" value="${toInputDate(state.userDoc?.dateOfBirth || state.userDoc?.dob || state.userDoc?.birthday)}" /><small class="field-hint">Use YYYY-MM-DD, for example 2000-08-25</small></label>
          </div>
        </div>
        <div class="profile-section-group">
          <div class="profile-group-title">Contact details</div>
          <div class="field-grid profile-edit-grid">
            <label class="field"><span>Phone</span><input id="profilePhone" type="tel" value="${escapeHtml(phone === 'Not provided' ? '' : phone)}" /></label>
            <label class="field"><span>CNIC</span><input id="profileCnic" type="text" value="${escapeHtml(cnic === 'Not provided' ? '' : cnic)}" /></label>
            <div class="bank-account-row">
              <label class="field"><span>Bank Name</span><input id="profileBankName" type="text" autocomplete="organization" placeholder="e.g. Meezan Bank" value="${escapeHtml(bankName === 'Not provided' ? '' : bankName)}" /></label>
              <label class="field"><span>Account Number</span><input id="profileAccountNumber" type="text" inputmode="numeric" autocomplete="off" placeholder="Enter account number" value="${escapeHtml(accountNumber === 'Not provided' ? '' : accountNumber)}" /></label>
            </div>
            <label class="field field-full"><span>Address</span><textarea id="profileAddress" rows="3">${escapeHtml(address === 'Not provided' ? '' : address)}</textarea></label>
          </div>
        </div>
        <div class="profile-actions sticky-actions">
          <button id="profileSaveBtn" class="primary-btn" type="button" ${state.profileSaving ? 'disabled' : ''}>${state.profileSaving ? 'Saving...' : 'Save profile'}</button>
          <button id="profileCancelBtn" class="secondary-btn" type="button" ${state.profileSaving ? 'disabled' : ''}>Cancel</button>
        </div>`
          : `
        <div class="detail-shell profile-details">
          <div class="detail-row"><span>Phone</span><strong>${escapeHtml(phone)}</strong></div>
          <div class="detail-row"><span>CNIC</span><strong>${escapeHtml(cnic)}</strong></div>
          <div class="detail-row"><span>Bank Name</span><strong>${escapeHtml(bankName)}</strong></div>
          <div class="detail-row"><span>Account Number</span><strong>${escapeHtml(accountNumber)}</strong></div>
          <div class="detail-row"><span>Date of Birth</span><strong>${escapeHtml(dob)}</strong></div>
          <div class="detail-row"><span>Joined</span><strong>${escapeHtml(joined)}</strong></div>
          <div class="detail-row"><span>Address</span><strong>${escapeHtml(address)}</strong></div>
        </div>`
      }
    </div>
  `;
}

function render() {
  if (!state.session) {
    showLogin();
    return;
  }
  showApp();
  document.body.classList.remove('animate-in');
  renderBanner();
  buildAttendanceTab();
  buildProfileTab();
  buildBreakTab();
  buildReportTab();
  buildFineTab();
  bindDynamicHandlers();
  requestAnimationFrame(() => {
    document.body.classList.add('animate-in');
  });
  if (state.session) {
    maybeNotifyUpdate().catch(() => {});
  }
  if (uiTickTimer) {
    clearInterval(uiTickTimer);
  }
  uiTickTimer = window.setInterval(() => {
    if (state.session) {
      if (state.activeTab === 'break') {
        syncOverdueBreakFine().catch(() => {});
      }
      render();
      if (state.activeTab !== 'break') {
        // Keep the periodic refresh light when users are not on the break screen.
        return;
      }
    }
  }, 30000);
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
  showApp();
  render();
  try {
    await ensureCurrentData();
    render();
    await showBirthdayLoginModal();
    await maybeShowBreakReminder();
  } catch (error) {
    setAppMessage(
      error.message || 'Dashboard data could not be refreshed. Please try again.',
    );
  }
  maybeNotifyBirthday().catch(() => {});
  maybeNotifyTeamBirthdays().catch(() => {});
}

loginBtn.addEventListener('click', login);
signOutBtn.addEventListener('click', signOut);
birthdayModalClose?.addEventListener('click', closeBirthdayModal);
breakReminderClose?.addEventListener('click', () => {
  dismissBreakReminder().catch(hideBreakReminderModal);
});
breakReminderOkay?.addEventListener('click', () => {
  dismissBreakReminder().catch(hideBreakReminderModal);
});
birthdaySoundBtn?.addEventListener('click', () => {
  playBirthdaySound().catch(() => {
    birthdaySoundBtn?.classList.remove('playing');
  });
});
tabs.forEach((tab) => tab.addEventListener('click', () => openTab(tab.dataset.tab)));
brandMark?.addEventListener('click', () => {
  if (state.session) openTab('profile');
});
birthdayModal?.addEventListener('click', (event) => {
  if (event.target === birthdayModal) closeBirthdayModal();
});
breakReminderModal?.addEventListener('click', (event) => {
  if (event.target === breakReminderModal) {
    dismissBreakReminder().catch(hideBreakReminderModal);
  }
});
chrome.storage.onChanged.addListener((changes, areaName) => {
  if (areaName !== 'local' || !changes[BREAK_REMINDER_KEY]) return;
  showBreakReminder(changes[BREAK_REMINDER_KEY].newValue);
});
passwordInput.addEventListener('keydown', (event) => {
  if (event.key === 'Enter') login();
});
emailInput.addEventListener('keydown', (event) => {
  if (event.key === 'Enter') login();
});

bootstrap().catch(async (error) => {
  const savedSession = await getSession().catch(() => null);
  const sessionIsCurrent =
    savedSession && Date.now() <= Number(savedSession.expiresAt || 0);
  if (sessionIsCurrent) {
    state.session = savedSession;
    showApp();
    render();
    setAppMessage(
      error.message || 'Dashboard data could not be refreshed. Please try again.',
    );
    return;
  }
  state.session = null;
  state.userDoc = null;
  showLogin();
  setLoginMessage('Your 30-day session expired. Please sign in again.');
  await clearSession().catch((cleanupError) => {
    console.warn('Unable to clear expired Office Suite session:', cleanupError);
  });
});

