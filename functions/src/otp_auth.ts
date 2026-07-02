import * as admin from "firebase-admin";
import * as functions from "firebase-functions/v1";

if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();
const auth = admin.auth();

type OtpAuthFlow = "signup" | "signin";

type OtpResolutionStatus =
  | "signup_created"
  | "signup_phone_exists"
  | "signin_success"
  | "signin_no_account"
  | "legacy_migration_required"
  | "legacy_migration_completed"
  | "phone_conflict";

type PhoneIndexStatus = "active" | "conflict";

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

function normalizePhoneE164(raw: string): string | null {
  const digits = raw.replace(/\D/g, "");
  if (digits.length === 12 && digits.startsWith("92")) {
    return `+${digits}`;
  }
  if (digits.length === 10) {
    return `+92${digits}`;
  }
  if (digits.length > 12 && digits.endsWith(digits.slice(-12))) {
    const tail = digits.slice(-12);
    if (tail.startsWith("92")) {
      return `+${tail}`;
    }
  }
  return null;
}

function trimOrEmpty(value: unknown): string {
  return typeof value === "string" ? value.trim() : "";
}

function sourceFromUserRecord(userRecord: admin.auth.UserRecord | null): string {
  if (!userRecord) return "manual";
  const providerIds = userRecord.providerData.map((item) => item.providerId);
  if (providerIds.includes("phone")) return "phone";
  if (providerIds.includes("password")) return "legacy_password";
  if (providerIds.includes("google.com") || providerIds.includes("apple.com")) {
    return "legacy_social";
  }
  return "manual";
}

async function readPhoneIndex(
  phoneE164: string,
): Promise<FirebaseFirestore.DocumentSnapshot<FirebaseFirestore.DocumentData>> {
  return db.collection("phone_account_index").doc(phoneE164).get();
}

async function writePhoneIndex(
  phoneE164: string,
  uid: string,
  source: string,
): Promise<void> {
  await db.collection("phone_account_index").doc(phoneE164).set(
    {
      uid,
      status: "active",
      source,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    {merge: true},
  );
}

async function cleanupTempUser(tempUid: string): Promise<void> {
  try {
    await auth.deleteUser(tempUid);
  } catch (error) {
    functions.logger.warn("cleanupTempUser failed", {tempUid, error});
  }
}

async function upsertHomeownerUserDoc(params: {
  uid: string;
  phoneE164: string;
  draft?: ProfileDraft;
  preserveExisting?: boolean;
}): Promise<void> {
  const ref = db.collection("users").doc(params.uid);
  const snap = await ref.get();
  const draft = params.draft || {};
  const fullName = trimOrEmpty(draft.fullName);
  const city = trimOrEmpty(draft.city);
  const payload: Record<string, unknown> = {
    uid: params.uid,
    phoneNumber: params.phoneE164,
    phone: params.phoneE164,
    phoneE164: params.phoneE164,
    role: "homeOwner",
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };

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
    const existing = snap.data() || {};
    if (trimOrEmpty(existing["fullName"]).length > 0) {
      delete payload.fullName;
    }
    if (trimOrEmpty(existing["name"]).length > 0) {
      delete payload.name;
    }
    if (trimOrEmpty(existing["city"]).length > 0) {
      delete payload.city;
    }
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
      functions.logger.warn("attachPhoneToLegacyUser update failed", {
        targetUid,
        phoneE164,
        error,
      });
      return userRecord;
    }
  } catch (error) {
    functions.logger.warn("attachPhoneToLegacyUser getUser failed", {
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
}): Promise<ResolveOtpAuthResultResponse> {
  await cleanupTempUser(params.tempUid);
  const userRecord = await attachPhoneToLegacyUser(
    params.targetUid,
    params.phoneE164,
  );
  await writePhoneIndex(
    params.phoneE164,
    params.targetUid,
    params.indexData.source || sourceFromUserRecord(userRecord),
  );
  await upsertHomeownerUserDoc({
    uid: params.targetUid,
    phoneE164: params.phoneE164,
    preserveExisting: true,
  });
  const customToken = await auth.createCustomToken(params.targetUid);
  return {
    status: "legacy_migration_completed",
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
      "unauthenticated",
      "Phone verification session is missing.",
    );
  }
  const tempUid = authContext.uid;
  const tokenPhone = trimOrEmpty(authContext.token.phone_number);
  const provider =
    authContext.token.firebase &&
    typeof authContext.token.firebase === "object" &&
    "sign_in_provider" in authContext.token.firebase
      ? String(authContext.token.firebase.sign_in_provider)
      : "";
  const phoneE164 = normalizePhoneE164(tokenPhone);
  if (!phoneE164 || provider !== "phone") {
    throw new functions.https.HttpsError(
      "failed-precondition",
      "A recent verified phone-auth session is required.",
    );
  }
  return {uid: tempUid, phoneE164};
}

export const resolveOtpAuthResult = functions.https.onCall(async (data, context) => {
  const caller = ensureAuthenticatedPhoneCaller(context);
  const flowRaw = trimOrEmpty(data && data.flow);
  const flow: OtpAuthFlow = flowRaw === "signin" ? "signin" : "signup";
  const allowProfileCompletion = Boolean(data && data.allowProfileCompletion);
  const requestedPhone = normalizePhoneE164(trimOrEmpty(data && data.phoneE164));
  if (requestedPhone == null || requestedPhone !== caller.phoneE164) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "Phone number mismatch for verified session.",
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

  if (indexSnap.exists && indexData.status === "conflict") {
    return {
      status: "phone_conflict",
      phoneE164: caller.phoneE164,
      message: "Multiple accounts already use this phone number.",
    } as ResolveOtpAuthResultResponse;
  }

  if (flow === "signup") {
    if (!indexSnap.exists || !targetUid || targetUid === caller.uid) {
      await upsertHomeownerUserDoc({
        uid: caller.uid,
        phoneE164: caller.phoneE164,
        draft: profileDraft,
      });
      const userRecord = await auth.getUser(caller.uid);
      await writePhoneIndex(
        caller.phoneE164,
        caller.uid,
        sourceFromUserRecord(userRecord),
      );
      return {
        status: "signup_created",
        phoneE164: caller.phoneE164,
        uid: caller.uid,
      } as ResolveOtpAuthResultResponse;
    }

    await cleanupTempUser(caller.uid);
    return {
      status: "signup_phone_exists",
      phoneE164: caller.phoneE164,
      uid: targetUid,
      message: "An account already exists for this phone number.",
    } as ResolveOtpAuthResultResponse;
  }

  if (!indexSnap.exists || !targetUid) {
    if (!allowProfileCompletion) {
      await cleanupTempUser(caller.uid);
    }
    return {
      status: "signin_no_account",
      phoneE164: caller.phoneE164,
      message: "No account exists for this phone number yet.",
    } as ResolveOtpAuthResultResponse;
  }

  if (targetUid === caller.uid) {
    const userDoc = await db.collection("users").doc(caller.uid).get();
    if (!userDoc.exists) {
      if (!allowProfileCompletion) {
        await cleanupTempUser(caller.uid);
      }
      return {
        status: "signin_no_account",
        phoneE164: caller.phoneE164,
        message: "No homeowner profile exists for this phone number yet.",
      } as ResolveOtpAuthResultResponse;
    }
    await upsertHomeownerUserDoc({
      uid: caller.uid,
      phoneE164: caller.phoneE164,
      preserveExisting: true,
    });
    return {
      status: "signin_success",
      phoneE164: caller.phoneE164,
      uid: caller.uid,
    } as ResolveOtpAuthResultResponse;
  }

  return resolveLegacySignin({
    targetUid,
    tempUid: caller.uid,
    phoneE164: caller.phoneE164,
    indexData,
  });
});
