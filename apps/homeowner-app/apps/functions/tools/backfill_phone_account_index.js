const admin = require('firebase-admin');

if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();
const auth = admin.auth();

function normalizePhoneE164(raw) {
  const digits = String(raw || '').replace(/\D/g, '');
  if (digits.length === 12 && digits.startsWith('92')) {
    return `+${digits}`;
  }
  if (digits.length === 10) {
    return `+92${digits}`;
  }
  if (digits.length > 12) {
    const tail = digits.slice(-12);
    if (tail.startsWith('92')) {
      return `+${tail}`;
    }
  }
  return null;
}

function phoneFromSyntheticEmail(email) {
  const raw = String(email || '').trim().toLowerCase();
  if (!raw.endsWith('@getestimates.app')) return null;
  const local = raw.split('@')[0];
  if (local.length === 12 && local.startsWith('92')) {
    return `+${local}`;
  }
  return null;
}

function sourceFromUserRecord(userRecord) {
  if (!userRecord) return 'manual';
  const providerIds = (userRecord.providerData || []).map((item) => item.providerId);
  if (providerIds.includes('phone')) return 'phone';
  if (providerIds.includes('password')) return 'legacy_password';
  if (providerIds.includes('google.com') || providerIds.includes('apple.com')) {
    return 'legacy_social';
  }
  return 'manual';
}

async function listAllAuthUsers() {
  const users = new Map();
  let nextPageToken;
  do {
    const page = await auth.listUsers(1000, nextPageToken);
    for (const user of page.users) {
      users.set(user.uid, user);
    }
    nextPageToken = page.pageToken;
  } while (nextPageToken);
  return users;
}

async function main() {
  const authUsers = await listAllAuthUsers();
  const snap = await db.collection('users').get();
  const phoneMap = new Map();

  for (const doc of snap.docs) {
    const data = doc.data() || {};
    const authUser = authUsers.get(doc.id);
    const candidates = [
      data.phoneE164,
      data.phoneNumber,
      data.phone,
      authUser && authUser.phoneNumber,
      authUser && authUser.email,
      ...(authUser ? authUser.providerData.map((item) => item.email) : []),
    ];

    let phoneE164 = null;
    for (const candidate of candidates) {
      phoneE164 =
        normalizePhoneE164(candidate) || phoneFromSyntheticEmail(candidate);
      if (phoneE164) break;
    }
    if (!phoneE164) continue;

    const existing = phoneMap.get(phoneE164) || [];
    existing.push({
      uid: doc.id,
      source: sourceFromUserRecord(authUser),
    });
    phoneMap.set(phoneE164, existing);
  }

  let activeCount = 0;
  let conflictCount = 0;
  const batch = db.batch();

  for (const [phoneE164, entries] of phoneMap.entries()) {
    const ref = db.collection('phone_account_index').doc(phoneE164);
    if (entries.length === 1) {
      activeCount += 1;
      batch.set(ref, {
        uid: entries[0].uid,
        status: 'active',
        source: entries[0].source,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      }, {merge: true});
      continue;
    }

    conflictCount += 1;
    batch.set(ref, {
      uid: entries[0].uid,
      status: 'conflict',
      source: 'manual',
      conflictingUids: entries.map((entry) => entry.uid),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});
  }

  await batch.commit();
  console.log(`phone_account_index backfill complete: active=${activeCount} conflict=${conflictCount}`);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
