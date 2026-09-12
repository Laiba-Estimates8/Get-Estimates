import * as admin from "firebase-admin";
import {logger} from "firebase-functions";
import {HttpsError, onCall} from "firebase-functions/v2/https";

type Profile = Record<string, unknown>;
type AuthAccount = {
  disabled: boolean;
  email?: string;
  tokensValidAfterTime?: string;
  providerData: Array<{providerId: string}>;
};
export interface PasswordChangeDependencies {
  getProfile(uid: string): Promise<Profile | undefined>;
  getAccount(uid: string): Promise<AuthAccount>;
  updatePassword(uid: string, password: string): Promise<void>;
  revokeSessions(uid: string): Promise<void>;
  startAudit(data: Profile): Promise<string>;
  finishAudit(id: string, data: Profile): Promise<void>;
  nowSeconds(): number;
}

const staffRoles = new Set([
  "superadmin", "cto", "admin", "operationsmanager", "hr", "mag",
  "magmanager", "salesmanager", "fse", "qc", "vettingofficer", "cx",
  "financeaccounts", "finance", "finace", "technologydevelopment",
]);
function roles(profile: Profile): string[] {
  return [profile.role, ...(Array.isArray(profile.roles) ? profile.roles : [])]
    .filter((role): role is string => typeof role === "string")
    .map((role) => role.toLowerCase().replace(/[_\s-]/g, ""));
}
function active(profile: Profile): boolean {
  return profile.isActive !== false &&
    !["disabled", "inactive", "suspended", "blocked", "deleted", "pending_deletion"]
      .includes(String(profile.accountStatus ?? "").toLowerCase());
}

/** No credential or raw error is ever written to the audit trail. */
export function createOfficePasswordChange(deps: PasswordChangeDependencies) {
  return async (data: unknown, actor?: {uid: string; authTime: unknown}) => {
    if (!actor?.uid) throw new HttpsError("unauthenticated", "Sign in again to continue.");
    const age = deps.nowSeconds() - Number(actor.authTime);
    if (!Number.isFinite(age) || age < -30 || age > 300) {
      throw new HttpsError("unauthenticated", "Verify your current password and try again.");
    }
    const input = data as {targetUid?: unknown; newPassword?: unknown} | null;
    const uid = typeof input?.targetUid === "string" ? input.targetUid.trim() : "";
    const password = input?.newPassword;
    if (!uid || uid.length > 128 || uid.includes("/")) {
      throw new HttpsError("invalid-argument", "Choose a valid employee account.");
    }
    if (typeof password !== "string" || password.length < 8 || password.length > 128 ||
        !/[a-z]/.test(password) || !/[A-Z]/.test(password) || !/[0-9]/.test(password) ||
        !/[^a-zA-Z0-9\s]/.test(password)) {
      throw new HttpsError("invalid-argument", "Use 8–128 characters with uppercase, lowercase, a number, and a special character.");
    }
    const caller = await deps.getProfile(actor.uid);
    if (!caller || !active(caller) || !roles(caller).some((r) => r === "superadmin" || r === "cto" || r === "admin")) {
      throw new HttpsError("permission-denied", "Only active Super Admin, CTO, and Admin accounts can change employee passwords.");
    }
    const callerAccount = await deps.getAccount(actor.uid);
    const validAfter = callerAccount.tokensValidAfterTime
      ? Math.floor(Date.parse(callerAccount.tokensValidAfterTime) / 1000) : 0;
    if (callerAccount.disabled || Number(actor.authTime) < validAfter) {
      throw new HttpsError("unauthenticated", "Sign in again to continue.");
    }
    const target = await deps.getProfile(uid);
    if (!target || !active(target) || !roles(target).some((r) => staffRoles.has(r))) {
      throw new HttpsError("permission-denied", "Choose an active Office Suite employee.");
    }
    const targetAccount = await deps.getAccount(uid);
    if (targetAccount.disabled || !targetAccount.email ||
        !targetAccount.providerData.some((p) => p.providerId === "password")) {
      throw new HttpsError("failed-precondition", "This account does not have an active email/password login.");
    }
    // Fail closed if we cannot record the attempt before changing Auth.
    const auditId = await deps.startAudit({
      action: "office_password_change", actorUid: actor.uid,
      actorEmail: callerAccount.email ?? null, actorRoles: roles(caller),
      targetUid: uid, targetEmail: targetAccount.email, status: "started",
    });
    try {
      await deps.updatePassword(uid, password);
    } catch {
      // An Auth transport error can occur after the update committed.
      await deps.finishAudit(auditId, {status: "update_unconfirmed"}).catch(() => undefined);
      throw new HttpsError("internal", "The password change could not be confirmed. Check the account before retrying.");
    }
    // Once Auth succeeds, do not report a misleading failure that encourages retries.
    let sessionsRevoked = true;
    try { await deps.revokeSessions(uid); } catch { sessionsRevoked = false; }
    let auditRecorded = true;
    try {
      await deps.finishAudit(auditId, {
        status: sessionsRevoked ? "completed" : "password_changed_session_revocation_pending",
        sessionsRevoked,
      });
    } catch { auditRecorded = false; }
    logger.info("office_password_change_result", {auditId, sessionsRevoked, auditRecorded});
    return {status: "changed", sessionsRevoked, auditRecorded};
  };
}

export const changeOfficeEmployeePassword = onCall(
  {region: "us-central1", timeoutSeconds: 30, maxInstances: 10},
  async (request) => {
    const db = admin.firestore();
    const handler = createOfficePasswordChange({
      getProfile: async (uid) => (await db.collection("users").doc(uid).get()).data(),
      getAccount: (uid) => admin.auth().getUser(uid),
      updatePassword: async (uid, password) => { await admin.auth().updateUser(uid, {password}); },
      revokeSessions: (uid) => admin.auth().revokeRefreshTokens(uid),
      startAudit: async (data) => (await db.collection("office_security_audit").add({
        ...data, createdAt: admin.firestore.FieldValue.serverTimestamp(),
      })).id,
      finishAudit: async (id, data) => { await db.collection("office_security_audit").doc(id).update({
        ...data, completedAt: admin.firestore.FieldValue.serverTimestamp(),
      }); },
      nowSeconds: () => Math.floor(Date.now() / 1000),
    });
    return handler(request.data, request.auth ? {
      uid: request.auth.uid, authTime: request.auth.token.auth_time,
    } : undefined);
  },
);
