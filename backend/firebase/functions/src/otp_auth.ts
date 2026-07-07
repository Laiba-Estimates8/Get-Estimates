import * as admin from "firebase-admin";
import * as functions from "firebase-functions/v1";

if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();
const auth = admin.auth();

type OtpAuthFlow = "signup" | "signin";
type PublicRequestedRole = "homeOwner" | "fabricator";
type VerifiedPhoneSessionSource = "phone" | "whatsapp_otp";
type AppCheckStatus = "present" | "missing_or_invalid";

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

export interface ResolveVerifiedOtpAuthParams {
  callerUid: string;
  phoneE164: string;
  requestedRole: PublicRequestedRole;
  flow: OtpAuthFlow;
  allowProfileCompletion?: boolean;
  profileDraft?: ProfileDraft;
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

const HOMEOWNER_ROLE = "homeOwner";
const FABRICATOR_ROLE = "fabricator";

export function normalizePhoneE164(raw: string): string | null {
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

function valueTail(value: unknown, length = 6): string {
  const trimmed = trimOrEmpty(value);
  return trimmed ? trimmed.slice(-length) : "";
}

function resolveContextAppCheckStatus(
  context: functions.https.CallableContext,
): AppCheckStatus {
  return trimOrEmpty(context.app?.appId) ? "present" : "missing_or_invalid";
}

function buildOtpAuthLogContext(params: {
  functionName: "resolveOtpAuthResult" | "resolveVerifiedOtpAuth";
  requestedRole?: PublicRequestedRole;
  flow?: OtpAuthFlow;
  phoneE164?: string;
  callerUid?: string;
  source?: VerifiedPhoneSessionSource;
  status?: string;
  appCheckStatus?: AppCheckStatus;
  details?: Record<string, unknown>;
}): Record<string, unknown> {
  return {
    functionName: params.functionName,
    requestedRole: params.requestedRole,
    flow: params.flow,
    phoneTail: valueTail(params.phoneE164, 4),
    callerUidTail: valueTail(params.callerUid),
    source: params.source,
    status: params.status,
    appCheckStatus: params.appCheckStatus,
    ...(params.details || {}),
  };
}

function normalizeRoleKey(raw: string): string {
  return raw
    .trim()
    .toLowerCase()
    .replace(/[_\-\s]+/g, "");
}

function normalizeRequestedRole(raw: unknown): PublicRequestedRole {
  return normalizeRoleKey(trimOrEmpty(raw)) === "fabricator"
    ? FABRICATOR_ROLE
    : HOMEOWNER_ROLE;
}

function normalizeFlow(raw: unknown): OtpAuthFlow {
  const value = trimOrEmpty(raw)
    .toLowerCase()
    .replace(/[_\-\s]+/g, "");
  return value.includes("signin") ? "signin" : "signup";
}

function canonicalRequestedRoleValue(role: PublicRequestedRole): string {
  return role === FABRICATOR_ROLE ? FABRICATOR_ROLE : HOMEOWNER_ROLE;
}

function isApprovedFabricatorUser(data: Record<string, unknown>): boolean {
  const accountStatus = trimOrEmpty(data["accountStatus"]).toLowerCase();
  const verificationStatus = trimOrEmpty(
    data["verificationStatus"],
  ).toLowerCase();
  return (
    accountStatus === "active" ||
    accountStatus === "approved" ||
    verificationStatus === "approved"
  );
}

function isPendingFabricatorUser(data: Record<string, unknown>): boolean {
  const accountStatus = trimOrEmpty(data["accountStatus"]).toLowerCase();
  const verificationStatus = trimOrEmpty(
    data["verificationStatus"],
  ).toLowerCase();
  return (
    accountStatus === "verification_pending" ||
    accountStatus === "pending" ||
    verificationStatus === "pending"
  );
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
      if (normalized === "homeowner") {
        merged.push(HOMEOWNER_ROLE);
        return;
      }
      if (normalized === "fabricator") {
        merged.push(FABRICATOR_ROLE);
        return;
      }
    }
    merged.push(trimmed);
  };

  const existingPrimaryRole = trimOrEmpty(existingData["role"]);
  if (existingPrimaryRole) {
    add(existingPrimaryRole);
  }

  const existingRoles = existingData["roles"];
  if (Array.isArray(existingRoles)) {
    for (const entry of existingRoles) {
      add(entry);
    }
  }

  add(canonicalRequestedRoleValue(requestedRole), true);

  return merged;
}

function sourceFromUserRecord(
  userRecord: admin.auth.UserRecord | null,
): string {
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
    { merge: true },
  );
}

async function cleanupTempUser(tempUid: string): Promise<void> {
  try {
    await auth.deleteUser(tempUid);
  } catch (error) {
    functions.logger.warn("cleanupTempUser failed", { tempUid, error });
  }
}

async function upsertCanonicalUserDoc(
  params: UpsertCanonicalUserDocParams,
): Promise<UpsertCanonicalUserDocResult> {
  const ref = db.collection("users").doc(params.uid);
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

  if (!trimOrEmpty(existing["role"])) {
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

  if (params.requestedRole === FABRICATOR_ROLE) {
    const shouldKeepVerifiedStatus =
      isApprovedFabricatorUser(existing) || isPendingFabricatorUser(existing);
    if (!shouldKeepVerifiedStatus) {
      payload.accountStatus = "verification_required";
      payload.verificationStatus = "not_submitted";
    }
  }

  await ref.set(payload, { merge: true });
  return { existedBefore: snap.exists, data: existing };
}

async function ensureFabricatorRoleDocs(params: {
  uid: string;
  phoneE164: string;
}): Promise<void> {
  const ref = db.collection("fabricators").doc(params.uid);
  const snap = await ref.get();
  const payload: Record<string, unknown> = {
    uid: params.uid,
    phone: params.phoneE164,
    contactPersonMobileNumber: params.phoneE164,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    source: "fabricator_app",
  };

  if (!snap.exists) {
    payload.createdAt = admin.firestore.FieldValue.serverTimestamp();
  }

  await ref.set(payload, { merge: true });
}

async function attachPhoneToLegacyUser(
  targetUid: string,
  phoneE164: string,
): Promise<admin.auth.UserRecord | null> {
  try {
    const userRecord = await auth.getUser(targetUid);
    try {
      await auth.updateUser(targetUid, { phoneNumber: phoneE164 });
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
  requestedRole: PublicRequestedRole;
  draft?: ProfileDraft;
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
    status: "legacy_migration_completed",
    phoneE164: params.phoneE164,
    uid: params.targetUid,
    customToken,
  };
}

function ensureAuthenticatedPhoneCaller(
  context: functions.https.CallableContext,
): { uid: string; phoneE164: string; source: VerifiedPhoneSessionSource } {
  const authContext = context.auth;
  if (!authContext) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "Phone verification session is missing.",
    );
  }
  const tempUid = authContext.uid;
  const tokenPhone = trimOrEmpty(authContext.token.phone_number);
  const verifiedPhoneClaim = trimOrEmpty(
    authContext.token.verified_phone_number,
  );
  const otpVerified = authContext.token.otp_verified === true;
  const provider =
    authContext.token.firebase &&
    typeof authContext.token.firebase === "object" &&
    "sign_in_provider" in authContext.token.firebase
      ? String(authContext.token.firebase.sign_in_provider)
      : "";
  const phoneE164 = normalizePhoneE164(tokenPhone);
  if (phoneE164 && provider === "phone") {
    return { uid: tempUid, phoneE164, source: "phone" };
  }

  const customVerifiedPhone = normalizePhoneE164(verifiedPhoneClaim);
  if (otpVerified && customVerifiedPhone) {
    return {
      uid: tempUid,
      phoneE164: customVerifiedPhone,
      source: "whatsapp_otp",
    };
  }

  if (!phoneE164 || provider !== "phone") {
    throw new functions.https.HttpsError(
      "failed-precondition",
      "A recent verified OTP session is required.",
    );
  }
  return { uid: tempUid, phoneE164, source: "phone" };
}

async function resolveFabricatorOtpAuth(params: {
  callerUid: string;
  phoneE164: string;
  indexSnap: FirebaseFirestore.DocumentSnapshot<FirebaseFirestore.DocumentData>;
  indexData: PhoneIndexRecord;
  targetUid: string;
  profileDraft: ProfileDraft;
}): Promise<ResolveOtpAuthResultResponse> {
  if (params.indexSnap.exists && params.indexData.status === "conflict") {
    return {
      status: "phone_conflict",
      phoneE164: params.phoneE164,
      message: "Multiple accounts already use this phone number.",
    };
  }

  if (
    !params.indexSnap.exists ||
    !params.targetUid ||
    params.targetUid === params.callerUid
  ) {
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
      status: upsertResult.existedBefore ? "signin_success" : "signup_created",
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

export async function resolveVerifiedOtpAuth(
  params: ResolveVerifiedOtpAuthParams,
): Promise<ResolveOtpAuthResultResponse> {
  const allowProfileCompletion = Boolean(params.allowProfileCompletion);
  const profileDraft = params.profileDraft || {};
  functions.logger.info(
    "resolveVerifiedOtpAuth.start",
    buildOtpAuthLogContext({
      functionName: "resolveVerifiedOtpAuth",
      requestedRole: params.requestedRole,
      flow: params.flow,
      phoneE164: params.phoneE164,
      callerUid: params.callerUid,
      source: "whatsapp_otp",
      status: "started",
      details: {
        allowProfileCompletion,
      },
    }),
  );
  const indexSnap = await readPhoneIndex(params.phoneE164);
  const indexData = (indexSnap.data() || {}) as PhoneIndexRecord;
  const targetUid = trimOrEmpty(indexData.uid);

  const logResolution = (
    result: ResolveOtpAuthResultResponse,
  ): ResolveOtpAuthResultResponse => {
    functions.logger.info(
      "resolveVerifiedOtpAuth.result",
      buildOtpAuthLogContext({
        functionName: "resolveVerifiedOtpAuth",
        requestedRole: params.requestedRole,
        flow: params.flow,
        phoneE164: params.phoneE164,
        callerUid: params.callerUid,
        source: "whatsapp_otp",
        status: result.status,
        details: {
          resolvedUidTail: valueTail(result.uid),
          indexedUidTail: valueTail(targetUid),
          indexStatus:
            indexData.status || (indexSnap.exists ? "active" : "missing"),
        },
      }),
    );
    return result;
  };

  if (params.requestedRole === FABRICATOR_ROLE) {
    return logResolution(
      await resolveFabricatorOtpAuth({
        callerUid: params.callerUid,
        phoneE164: params.phoneE164,
        indexSnap,
        indexData,
        targetUid,
        profileDraft,
      }),
    );
  }

  if (indexSnap.exists && indexData.status === "conflict") {
    return logResolution({
      status: "phone_conflict",
      phoneE164: params.phoneE164,
      message: "Multiple accounts already use this phone number.",
    } as ResolveOtpAuthResultResponse);
  }

  if (params.flow === "signup") {
    if (!indexSnap.exists || !targetUid || targetUid === params.callerUid) {
      await upsertCanonicalUserDoc({
        uid: params.callerUid,
        phoneE164: params.phoneE164,
        requestedRole: HOMEOWNER_ROLE,
        draft: profileDraft,
      });
      const userRecord = await auth.getUser(params.callerUid);
      await writePhoneIndex(
        params.phoneE164,
        params.callerUid,
        sourceFromUserRecord(userRecord),
      );
      return logResolution({
        status: "signup_created",
        phoneE164: params.phoneE164,
        uid: params.callerUid,
      } as ResolveOtpAuthResultResponse);
    }

    await cleanupTempUser(params.callerUid);
    return logResolution({
      status: "signup_phone_exists",
      phoneE164: params.phoneE164,
      uid: targetUid,
      message: "An account already exists for this phone number.",
    } as ResolveOtpAuthResultResponse);
  }

  if (!indexSnap.exists || !targetUid) {
    if (!allowProfileCompletion) {
      await cleanupTempUser(params.callerUid);
    }
    return logResolution({
      status: "signin_no_account",
      phoneE164: params.phoneE164,
      uid: allowProfileCompletion ? params.callerUid : undefined,
      message: "No account exists for this phone number yet.",
    } as ResolveOtpAuthResultResponse);
  }

  if (targetUid === params.callerUid) {
    const userDoc = await db.collection("users").doc(params.callerUid).get();
    if (!userDoc.exists) {
      if (!allowProfileCompletion) {
        await cleanupTempUser(params.callerUid);
      }
      return logResolution({
        status: "signin_no_account",
        phoneE164: params.phoneE164,
        uid: allowProfileCompletion ? params.callerUid : undefined,
        message: "No homeowner profile exists for this phone number yet.",
      } as ResolveOtpAuthResultResponse);
    }
    await upsertCanonicalUserDoc({
      uid: params.callerUid,
      phoneE164: params.phoneE164,
      requestedRole: HOMEOWNER_ROLE,
      preserveExisting: true,
    });
    return logResolution({
      status: "signin_success",
      phoneE164: params.phoneE164,
      uid: params.callerUid,
    } as ResolveOtpAuthResultResponse);
  }

  return logResolution(
    await resolveLegacySignin({
      targetUid,
      tempUid: params.callerUid,
      phoneE164: params.phoneE164,
      indexData,
      requestedRole: HOMEOWNER_ROLE,
    }),
  );
}

export const resolveOtpAuthResult = functions.https.onCall(
  async (data, context) => {
    const caller = ensureAuthenticatedPhoneCaller(context);
    const requestedRole = normalizeRequestedRole(data && data.requestedRole);
    const flow = normalizeFlow(data && data.flow);
    const allowProfileCompletion = Boolean(data && data.allowProfileCompletion);
    const appCheckStatus = resolveContextAppCheckStatus(context);
    const requestedPhone = normalizePhoneE164(
      trimOrEmpty(data && data.phoneE164),
    );

    functions.logger.info(
      "resolveOtpAuthResult.start",
      buildOtpAuthLogContext({
        functionName: "resolveOtpAuthResult",
        requestedRole,
        flow,
        phoneE164: requestedPhone ?? caller.phoneE164,
        callerUid: caller.uid,
        source: caller.source,
        status: "requested",
        appCheckStatus,
        details: {
          allowProfileCompletion,
        },
      }),
    );

    if (requestedPhone == null || requestedPhone !== caller.phoneE164) {
      functions.logger.warn(
        "resolveOtpAuthResult.phone_mismatch",
        buildOtpAuthLogContext({
          functionName: "resolveOtpAuthResult",
          requestedRole,
          flow,
          phoneE164: caller.phoneE164,
          callerUid: caller.uid,
          source: caller.source,
          status: "phone_mismatch",
          appCheckStatus,
          details: {
            requestedPhoneTail: valueTail(requestedPhone, 4),
          },
        }),
      );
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

    const resolution = await resolveVerifiedOtpAuth({
      callerUid: caller.uid,
      phoneE164: caller.phoneE164,
      requestedRole,
      flow,
      allowProfileCompletion,
      profileDraft,
    });

    functions.logger.info(
      "resolveOtpAuthResult.success",
      buildOtpAuthLogContext({
        functionName: "resolveOtpAuthResult",
        requestedRole,
        flow,
        phoneE164: caller.phoneE164,
        callerUid: caller.uid,
        source: caller.source,
        status: resolution.status,
        appCheckStatus,
        details: {
          resolvedUidTail: valueTail(resolution.uid),
        },
      }),
    );

    return resolution;
  },
);
