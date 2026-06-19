function readEnv(name) {
  return import.meta.env?.[name]?.toString().trim() ?? "";
}

function firestoreValueToJs(value) {
  if (!value || typeof value !== "object") return null;
  if ("stringValue" in value) return value.stringValue;
  if ("integerValue" in value) return Number(value.integerValue);
  if ("doubleValue" in value) return Number(value.doubleValue);
  if ("booleanValue" in value) return Boolean(value.booleanValue);
  if ("nullValue" in value) return null;
  if ("timestampValue" in value) return value.timestampValue;
  if ("arrayValue" in value) {
    return (value.arrayValue.values ?? []).map(firestoreValueToJs);
  }
  if ("mapValue" in value) {
    const entries = Object.entries(value.mapValue.fields ?? {});
    return Object.fromEntries(entries.map(([key, child]) => [key, firestoreValueToJs(child)]));
  }
  return null;
}

function getFirebaseConfig() {
  const projectId = readEnv("VITE_FIREBASE_PROJECT_ID");
  const apiKey = readEnv("VITE_FIREBASE_WEB_API_KEY");

  if (!projectId || !apiKey) {
    throw new Error("Firebase is not configured. Add VITE_FIREBASE_PROJECT_ID and VITE_FIREBASE_WEB_API_KEY.");
  }

  return { projectId, apiKey };
}

function normalizeQrUserDoc(doc) {
  const rawFields = Object.fromEntries(
    Object.entries(doc.fields ?? {}).map(([key, value]) => [key, firestoreValueToJs(value)]),
  );

  return {
    id: doc.name?.split("/").pop() ?? rawFields.uid ?? "",
    createdAt: rawFields.createdAt ?? "",
    email: rawFields.email ?? "",
    facebookScans: Number(rawFields.facebookScans ?? 0),
    fullName: rawFields.fullName ?? "",
    instagramScans: Number(rawFields.instagramScans ?? 0),
    lastAuthAction: rawFields.lastAuthAction ?? "",
    lastLoginAt: rawFields.lastLoginAt ?? "",
    phone: rawFields.phone ?? "",
    status: rawFields.status ?? "",
    totalScans: Number(rawFields.totalScans ?? 0),
    uid: rawFields.uid ?? doc.name?.split("/").pop() ?? "",
    updatedAt: rawFields.updatedAt ?? "",
  };
}

export async function fetchQrUserByUid(uid) {
  const cleanUid = uid?.toString().trim();
  if (!cleanUid) return null;

  const { projectId, apiKey } = getFirebaseConfig();
  const response = await fetch(
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/qr_users/${encodeURIComponent(cleanUid)}?key=${apiKey}`,
  );

  if (response.status === 404) return null;
  if (!response.ok) {
    throw new Error(`Unable to load scanned user. Firestore returned ${response.status}.`);
  }

  const doc = await response.json();
  return normalizeQrUserDoc(doc);
}

export async function fetchRecentQrUsers(limit = 8) {
  const { projectId, apiKey } = getFirebaseConfig();
  const response = await fetch(
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents:runQuery?key=${apiKey}`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        structuredQuery: {
          from: [{ collectionId: "qr_users" }],
          orderBy: [
            { field: { fieldPath: "updatedAt" }, direction: "DESCENDING" },
            { field: { fieldPath: "createdAt" }, direction: "DESCENDING" },
          ],
          limit,
        },
      }),
    },
  );

  if (!response.ok) {
    throw new Error(`Unable to load scanned information. Firestore returned ${response.status}.`);
  }

  const rows = await response.json();
  return rows
    .map((row) => (row.document ? normalizeQrUserDoc(row.document) : null))
    .filter(Boolean);
}
