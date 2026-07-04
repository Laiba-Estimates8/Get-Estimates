import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

admin.initializeApp();
const db = admin.firestore();
const storage = admin.storage();
const auth = admin.auth();

type OtpAuthFlow = 'signup' | 'signin';
type PublicRequestedRole = 'homeOwner' | 'fabricator';

type OtpResolutionStatus =
  | 'signup_created'
  | 'signup_phone_exists'
  | 'signin_success'
  | 'signin_no_account'
  | 'legacy_migration_required'
  | 'legacy_migration_completed'
  | 'phone_conflict';

type PhoneIndexStatus = 'active' | 'conflict';

interface ProfileDraft {
  fullName?: string;
  city?: string;
}

interface PhoneIndexRecord {
  uid?: string;
  status?: PhoneIndexStatus;
  source?: string;
  conflictingUids?: string[];
}

interface ResolveOtpAuthResultResponse {
  status: OtpResolutionStatus;
  phoneE164: string;
  uid?: string;
  customToken?: string;
  message?: string;
}

interface UpsertCanonicalUserDocParams {
  uid: string;
  phoneE164: string;
  requestedRole: PublicRequestedRole;
  draft?: ProfileDraft;
  preserveExisting?: boolean;
}

interface UpsertCanonicalUserDocResult {
  existedBefore: boolean;
  data: Record<string, unknown>;
}

const HOMEOWNER_ROLE = 'homeOwner';
const FABRICATOR_ROLE = 'fabricator';

// Utility: build public-style download URL for the file. This works when
// the bucket/object is readable via default Storage rules or made public.
function publicUrl(bucket: string, path: string) {
  // Encode path segments for URL
  const encoded = encodeURIComponent(path);
  return `https://firebasestorage.googleapis.com/v0/b/${bucket}/o/${encoded}?alt=media`;
}

function normalizePhoneE164(raw: string): string | null {
  const digits = raw.replace(/\D/g, '');
  if (digits.length === 12 && digits.startsWith('92')) {
    return `+${digits}`;
  }
  if (digits.length === 10) {
    return `+92${digits}`;
  }
  if (digits.length > 12 && digits.endsWith(digits.slice(-12))) {
    const tail = digits.slice(-12);
    if (tail.startsWith('92')) {
      return `+${tail}`;
    }
  }
  return null;
}

function trimOrEmpty(value: unknown): string {
  return typeof value === 'string' ? value.trim() : '';
}

function normalizeRoleKey(raw: string): string {
  return raw.trim().toLowerCase().replace(/[_\-\s]+/g, '');
}

function normalizeRequestedRole(raw: unknown): PublicRequestedRole {
  return normalizeRoleKey(trimOrEmpty(raw)) === 'fabricator'
    ? FABRICATOR_ROLE
    : HOMEOWNER_ROLE;
}

function canonicalRequestedRoleValue(role: PublicRequestedRole): string {
  return role === FABRICATOR_ROLE ? FABRICATOR_ROLE : HOMEOWNER_ROLE;
}

function isApprovedFabricatorUser(data: Record<string, unknown>): boolean {
  const accountStatus = trimOrEmpty(data['accountStatus']).toLowerCase();
  const verificationStatus = trimOrEmpty(data['verificationStatus']).toLowerCase();
  return accountStatus === 'active' ||
    accountStatus === 'approved' ||
    verificationStatus === 'approved';
}

function isPendingFabricatorUser(data: Record<string, unknown>): boolean {
  const accountStatus = trimOrEmpty(data['accountStatus']).toLowerCase();
  const verificationStatus = trimOrEmpty(data['verificationStatus']).toLowerCase();
  return accountStatus === 'verification_pending' ||
    accountStatus === 'pending' ||
    verificationStatus === 'pending';
}

function mergeStoredRoles(
  existingData: Record<string, unknown>,
  requestedRole: PublicRequestedRole,
): string[] {
  const merged: string[] = [];
  const seen = new Set<string>();

  const add = (value: unknown, canonicalizePublicRole = false) => {
    const trimmed = trimOrEmpty(value);
    if (!trimmed) return;
    const normalized = normalizeRoleKey(trimmed);
    if (!normalized || seen.has(normalized)) return;
    seen.add(normalized);
    if (canonicalizePublicRole) {
      if (normalized === 'homeowner') {
        merged.push(HOMEOWNER_ROLE);
        return;
      }
      if (normalized === 'fabricator') {
        merged.push(FABRICATOR_ROLE);
        return;
      }
    }
    merged.push(trimmed);
  };

  const existingPrimaryRole = trimOrEmpty(existingData['role']);
  if (existingPrimaryRole) {
    add(existingPrimaryRole);
  }

  const existingRoles = existingData['roles'];
  if (Array.isArray(existingRoles)) {
    for (const entry of existingRoles) {
      add(entry);
    }
  }

  add(canonicalRequestedRoleValue(requestedRole), true);
  return merged;
}

function sourceFromUserRecord(userRecord: admin.auth.UserRecord | null): string {
  if (!userRecord) return 'manual';
  const providerIds = userRecord.providerData.map((item) => item.providerId);
  if (providerIds.includes('phone')) return 'phone';
  if (providerIds.includes('password')) return 'legacy_password';
  if (providerIds.includes('google.com') || providerIds.includes('apple.com')) {
    return 'legacy_social';
  }
  return 'manual';
}

async function readPhoneIndex(phoneE164: string):
Promise<FirebaseFirestore.DocumentSnapshot<FirebaseFirestore.DocumentData>> {
  return db.collection('phone_account_index').doc(phoneE164).get();
}

async function writePhoneIndex(
  phoneE164: string,
  uid: string,
  source: string,
): Promise<void> {
  await db.collection('phone_account_index').doc(phoneE164).set({
    uid,
    status: 'active',
    source,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, {merge: true});
}

async function cleanupTempUser(tempUid: string): Promise<void> {
  try {
    await auth.deleteUser(tempUid);
  } catch (error) {
    functions.logger.warn('cleanupTempUser failed', {tempUid, error});
  }
}

async function upsertCanonicalUserDoc(
  params: UpsertCanonicalUserDocParams,
): Promise<UpsertCanonicalUserDocResult> {
  const ref = db.collection('users').doc(params.uid);
  const snap = await ref.get();
  const existing = (snap.data() || {}) as Record<string, unknown>;
  const draft = params.draft || {};
  const fullName = trimOrEmpty(draft.fullName);
  const city = trimOrEmpty(draft.city);
  const payload: Record<string, unknown> = {
    uid: params.uid,
    phoneNumber: params.phoneE164,
    phone: params.phoneE164,
    phoneE164: params.phoneE164,
    roles: mergeStoredRoles(existing, params.requestedRole),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };

  if (!trimOrEmpty(existing['role'])) {
    payload.role = canonicalRequestedRoleValue(params.requestedRole);
  }

  if (fullName) {
    payload.fullName = fullName;
    payload.name = fullName;
  }
  if (city) {
    payload.city = city;
  }
  if (!snap.exists) {
    payload.createdAt = admin.firestore.FieldValue.serverTimestamp();
  } else if (params.preserveExisting) {
    if (trimOrEmpty(existing['fullName']).length > 0) {
      delete payload.fullName;
    }
    if (trimOrEmpty(existing['name']).length > 0) {
      delete payload.name;
    }
    if (trimOrEmpty(existing['city']).length > 0) {
      delete payload.city;
    }
  }

  if (params.requestedRole === FABRICATOR_ROLE) {
    const shouldKeepVerifiedStatus =
      isApprovedFabricatorUser(existing) || isPendingFabricatorUser(existing);
    if (!shouldKeepVerifiedStatus) {
      payload.accountStatus = 'verification_required';
      payload.verificationStatus = 'not_submitted';
    }
  }

  await ref.set(payload, {merge: true});
  return {existedBefore: snap.exists, data: existing};
}

async function ensureFabricatorRoleDocs(params: {
  uid: string;
  phoneE164: string;
}): Promise<void> {
  const ref = db.collection('fabricators').doc(params.uid);
  const snap = await ref.get();
  const payload: Record<string, unknown> = {
    uid: params.uid,
    phone: params.phoneE164,
    contactPersonMobileNumber: params.phoneE164,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    source: 'fabricator_app',
  };
  if (!snap.exists) {
    payload.createdAt = admin.firestore.FieldValue.serverTimestamp();
  }
  await ref.set(payload, {merge: true});
}

async function attachPhoneToLegacyUser(
  targetUid: string,
  phoneE164: string,
): Promise<admin.auth.UserRecord | null> {
  try {
    const userRecord = await auth.getUser(targetUid);
    try {
      await auth.updateUser(targetUid, {phoneNumber: phoneE164});
      return await auth.getUser(targetUid);
    } catch (error) {
      functions.logger.warn('attachPhoneToLegacyUser update failed', {
        targetUid,
        phoneE164,
        error,
      });
      return userRecord;
    }
  } catch (error) {
    functions.logger.warn('attachPhoneToLegacyUser getUser failed', {
      targetUid,
      error,
    });
    return null;
  }
}

async function resolveLegacySignin(params: {
  targetUid: string;
  tempUid: string;
  phoneE164: string;
  indexData: PhoneIndexRecord;
  requestedRole: PublicRequestedRole;
  draft?: ProfileDraft;
}): Promise<ResolveOtpAuthResultResponse> {
  await cleanupTempUser(params.tempUid);
  const userRecord = await attachPhoneToLegacyUser(params.targetUid, params.phoneE164);
  await writePhoneIndex(
    params.phoneE164,
    params.targetUid,
    params.indexData.source || sourceFromUserRecord(userRecord),
  );
  await upsertCanonicalUserDoc({
    uid: params.targetUid,
    phoneE164: params.phoneE164,
    requestedRole: params.requestedRole,
    draft: params.draft,
    preserveExisting: true,
  });
  if (params.requestedRole === FABRICATOR_ROLE) {
    await ensureFabricatorRoleDocs({
      uid: params.targetUid,
      phoneE164: params.phoneE164,
    });
  }
  const customToken = await auth.createCustomToken(params.targetUid);
  return {
    status: 'legacy_migration_completed',
    phoneE164: params.phoneE164,
    uid: params.targetUid,
    customToken,
  };
}

function ensureAuthenticatedPhoneCaller(
  context: functions.https.CallableContext,
): {uid: string; phoneE164: string} {
  const authContext = context.auth;
  if (!authContext) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'Phone verification session is missing.',
    );
  }
  const tempUid = authContext.uid;
  const tokenPhone = trimOrEmpty(authContext.token.phone_number);
  const provider =
    authContext.token.firebase &&
    typeof authContext.token.firebase === 'object' &&
    'sign_in_provider' in authContext.token.firebase
      ? String(authContext.token.firebase.sign_in_provider)
      : '';
  const phoneE164 = normalizePhoneE164(tokenPhone);
  if (!phoneE164 || provider !== 'phone') {
    throw new functions.https.HttpsError(
      'failed-precondition',
      'A recent verified phone-auth session is required.',
    );
  }
  return {uid: tempUid, phoneE164};
}

async function resolveFabricatorOtpAuth(params: {
  callerUid: string;
  phoneE164: string;
  indexSnap: FirebaseFirestore.DocumentSnapshot<FirebaseFirestore.DocumentData>;
  indexData: PhoneIndexRecord;
  targetUid: string;
  profileDraft: ProfileDraft;
}): Promise<ResolveOtpAuthResultResponse> {
  if (params.indexSnap.exists && params.indexData.status === 'conflict') {
    return {
      status: 'phone_conflict',
      phoneE164: params.phoneE164,
      message: 'Multiple accounts already use this phone number.',
    };
  }

  if (!params.indexSnap.exists || !params.targetUid || params.targetUid === params.callerUid) {
    const upsertResult = await upsertCanonicalUserDoc({
      uid: params.callerUid,
      phoneE164: params.phoneE164,
      requestedRole: FABRICATOR_ROLE,
      draft: params.profileDraft,
      preserveExisting: true,
    });
    await ensureFabricatorRoleDocs({
      uid: params.callerUid,
      phoneE164: params.phoneE164,
    });
    const userRecord = await auth.getUser(params.callerUid);
    await writePhoneIndex(
      params.phoneE164,
      params.callerUid,
      sourceFromUserRecord(userRecord),
    );
    return {
      status: upsertResult.existedBefore ? 'signin_success' : 'signup_created',
      phoneE164: params.phoneE164,
      uid: params.callerUid,
    };
  }

  return resolveLegacySignin({
    targetUid: params.targetUid,
    tempUid: params.callerUid,
    phoneE164: params.phoneE164,
    indexData: params.indexData,
    requestedRole: FABRICATOR_ROLE,
    draft: params.profileDraft,
  });
}

export const resolveOtpAuthResult = functions.https.onCall(async (data, context) => {
  const caller = ensureAuthenticatedPhoneCaller(context);
  const requestedRole = normalizeRequestedRole(data && data.requestedRole);
  const flowRaw = trimOrEmpty(data && data.flow);
  const flow: OtpAuthFlow = flowRaw === 'signin' ? 'signin' : 'signup';
  const allowProfileCompletion = Boolean(data && data.allowProfileCompletion);
  const requestedPhone = normalizePhoneE164(trimOrEmpty(data && data.phoneE164));
  if (requestedPhone == null || requestedPhone !== caller.phoneE164) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Phone number mismatch for verified session.',
    );
  }

  const profileDraftRaw = (data && data.profileDraft) || {};
  const profileDraft: ProfileDraft = {
    fullName: trimOrEmpty(profileDraftRaw.fullName),
    city: trimOrEmpty(profileDraftRaw.city),
  };

  const indexSnap = await readPhoneIndex(caller.phoneE164);
  const indexData = (indexSnap.data() || {}) as PhoneIndexRecord;
  const targetUid = trimOrEmpty(indexData.uid);

  if (requestedRole === FABRICATOR_ROLE) {
    return resolveFabricatorOtpAuth({
      callerUid: caller.uid,
      phoneE164: caller.phoneE164,
      indexSnap,
      indexData,
      targetUid,
      profileDraft,
    });
  }

  if (indexSnap.exists && indexData.status === 'conflict') {
    return {
      status: 'phone_conflict',
      phoneE164: caller.phoneE164,
      message: 'Multiple accounts already use this phone number.',
    } as ResolveOtpAuthResultResponse;
  }

  if (flow === 'signup') {
    if (!indexSnap.exists || !targetUid || targetUid === caller.uid) {
      await upsertCanonicalUserDoc({
        uid: caller.uid,
        phoneE164: caller.phoneE164,
        requestedRole: HOMEOWNER_ROLE,
        draft: profileDraft,
      });
      const userRecord = await auth.getUser(caller.uid);
      await writePhoneIndex(
        caller.phoneE164,
        caller.uid,
        sourceFromUserRecord(userRecord),
      );
      return {
        status: 'signup_created',
        phoneE164: caller.phoneE164,
        uid: caller.uid,
      } as ResolveOtpAuthResultResponse;
    }

    await cleanupTempUser(caller.uid);
    return {
      status: 'signup_phone_exists',
      phoneE164: caller.phoneE164,
      uid: targetUid,
      message: 'An account already exists for this phone number.',
    } as ResolveOtpAuthResultResponse;
  }

  if (!indexSnap.exists || !targetUid) {
    if (!allowProfileCompletion) {
      await cleanupTempUser(caller.uid);
    }
    return {
      status: 'signin_no_account',
      phoneE164: caller.phoneE164,
      message: 'No account exists for this phone number yet.',
    } as ResolveOtpAuthResultResponse;
  }

  if (targetUid === caller.uid) {
    const userDoc = await db.collection('users').doc(caller.uid).get();
    if (!userDoc.exists) {
      if (!allowProfileCompletion) {
        await cleanupTempUser(caller.uid);
      }
      return {
        status: 'signin_no_account',
        phoneE164: caller.phoneE164,
        message: 'No homeowner profile exists for this phone number yet.',
      } as ResolveOtpAuthResultResponse;
    }
    await upsertCanonicalUserDoc({
      uid: caller.uid,
      phoneE164: caller.phoneE164,
      requestedRole: HOMEOWNER_ROLE,
      preserveExisting: true,
    });
    return {
      status: 'signin_success',
      phoneE164: caller.phoneE164,
      uid: caller.uid,
    } as ResolveOtpAuthResultResponse;
  }

  return resolveLegacySignin({
    targetUid,
    tempUid: caller.uid,
    phoneE164: caller.phoneE164,
    indexData,
    requestedRole: HOMEOWNER_ROLE,
  });
});

// onThumbnailCreated: listens for finalized storage objects and updates
// Firestore docs that reference the original (unresized) path.
export const onThumbnailCreated = functions.storage.object().onFinalize(async (object) => {
  const name = object.name;
  const bucket = object.bucket;
  if (!name || !bucket) {
    functions.logger.info('object missing name/bucket; skipping');
    return;
  }

  // Only process resized files placed under a thumbnails/ folder and that
  // include the _400x400 suffix we configured the extension to use.
  if (!name.includes('/thumbnails/') || !name.endsWith('_400x400.jpg')) {
    functions.logger.info(`ignoring object ${name}`);
    return;
  }

  functions.logger.info(`thumbnail finalized: ${name}`);

  // Derive dir and resized filename
  const parts = name.split('/');
  const thumbIndex = parts.indexOf('thumbnails');
  if (thumbIndex <= 0) {
    functions.logger.warn(`unexpected thumbnails path: ${name}`);
    return;
  }

  const dir = parts.slice(0, thumbIndex).join('/');
  const resizedFilename = parts.slice(thumbIndex + 1).join('/'); // e.g. image_400x400.jpg

  // Base filename without the _400x400 suffix and without any extension
  const baseMatch = resizedFilename.match(/^(.*)_400x400(?:\.[a-zA-Z0-9]+)$/);
  if (!baseMatch) {
    functions.logger.warn(`resized filename doesn't match expected pattern: ${resizedFilename}`);
    return;
  }
  const baseName = baseMatch[1];

  // Candidate original filenames (try common extensions).
  const candidateExts = ['.jpg', '.jpeg', '.png', '.webp', '.gif', '.heic'];
  const candidatePaths = candidateExts.map((ext) => `${dir}/${baseName}${ext}`);
  // Also try without extension in case admin stored filename without ext.
  candidatePaths.push(`${dir}/${baseName}`);

  let matched = false;

  // Try to find an inspiration_gallery document whose storagePath matches
  for (const candidate of candidatePaths) {
    try {
      const q = await db.collection('inspiration_gallery')
        .where('storagePath', '==', candidate)
        .limit(1)
        .get();
      if (!q.empty) {
        const doc = q.docs[0];
        const docRef = doc.ref;
        const resizedUrl = publicUrl(bucket, name);
        await docRef.update({ thumbnailUrl: resizedUrl });
        functions.logger.info(`thumbnailUrl updated for inspiration_gallery ${doc.id}: ${resizedUrl}`);
        matched = true;
        break;
      }
    } catch (e) {
      functions.logger.error('error querying inspiration_gallery', e);
    }
  }

  if (matched) return;

  // If no inspiration doc matched, scan products for images[] entries with
  // a storagePath matching one of the candidate original paths. This is a
  // fallback and may iterate products; keep a reasonable limit to avoid
  // excessive cost (you can increase if your products collection is small).
  // Implement products scanning with safe checks (done below)
  try {
    const productsSnap = await db.collection('products').limit(1000).get();
    for (const p of productsSnap.docs) {
      const data = p.data();
      const images = data['images'];
      if (!images || !Array.isArray(images)) continue;
      let found = false;
      for (const item of images) {
        if (!item) continue;
        // image entries may be strings or maps; check both
        if (typeof item === 'string') {
          // if admin stored storagePath as a direct string
          for (const candidate of candidatePaths) {
            if (item === candidate) {
              found = true;
              break;
            }
          }
        } else if (typeof item === 'object') {
          const sp = item['storagePath'] || item['path'] || item['storage'] || item['url'];
          if (sp && typeof sp === 'string') {
            for (const candidate of candidatePaths) {
              if (sp === candidate) {
                found = true;
                break;
              }
            }
          }
        }
        if (found) break;
      }
      if (found) {
        const resizedUrl = publicUrl(bucket, name);
        await p.ref.update({ thumbnailUrl: resizedUrl });
        functions.logger.info(`thumbnailUrl updated for product ${p.id}: ${resizedUrl}`);
        matched = true;
        break;
      }
    }
  } catch (e) {
    functions.logger.error('error scanning products for match', e);
  }

  if (!matched) {
    functions.logger.info(`no matching doc for ${name}`);
  }
});
