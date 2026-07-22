const DEFAULT_STATE = {
  baseUrl: 'https://office.getestimates.pk',
  attendancePath: '/attendance',
};

const baseUrlInput = document.getElementById('baseUrl');
const statusValue = document.getElementById('statusValue');
const saveButton = document.getElementById('save');
const testButton = document.getElementById('test');

function normalizeUrl(value) {
  return String(value || '').trim().replace(/\/+$/, '');
}

function setStatus(message) {
  statusValue.textContent = message;
}

async function loadState() {
  const state = await chrome.storage.sync.get(DEFAULT_STATE);
  baseUrlInput.value = state.baseUrl || DEFAULT_STATE.baseUrl;
}

async function saveState() {
  const baseUrl = normalizeUrl(baseUrlInput.value) || DEFAULT_STATE.baseUrl;
  await chrome.storage.sync.set({
    baseUrl,
    attendancePath: DEFAULT_STATE.attendancePath,
  });
  setStatus(`Saved: ${baseUrl}`);
}

saveButton.addEventListener('click', saveState);

testButton.addEventListener('click', async () => {
  await saveState();
  const state = await chrome.storage.sync.get(DEFAULT_STATE);
  const url = `${normalizeUrl(state.baseUrl) || DEFAULT_STATE.baseUrl}${DEFAULT_STATE.attendancePath}`;
  await chrome.tabs.create({ url });
  setStatus('Opened attendance tab');
});

loadState().catch((error) => setStatus(`Load failed: ${error.message}`));
