import * as admin from "firebase-admin";
import * as functions from "firebase-functions/v1";
import {isProfessionalAccountRestricted} from "./professional_visibility";

export function canAccessFabricatorMarketplace(
  user: Record<string, unknown>,
  verification: Record<string, unknown>,
): boolean {
  const normalize = (value: unknown) => String(value ?? "").trim().toLowerCase();
  const roles = [user.role, ...(Array.isArray(user.roles) ? user.roles : [])].map(normalize);
  if (!roles.includes("fabricator") || isProfessionalAccountRestricted(user.accountStatus)) return false;
  return normalize(verification.status ?? verification.verificationStatus) === "approved";
}

export function requireVerifiedApp(context: functions.https.CallableContext): void {
  if (!context.app) throw new functions.https.HttpsError("failed-precondition", "App verification is required.");
}

export async function assertFabricatorMarketplaceAccess(uid: string): Promise<void> {
  const db = admin.firestore();
  const [user, verification] = await db.getAll(
    db.collection("users").doc(uid), db.collection("fabricators_verification").doc(uid),
  );
  if (!canAccessFabricatorMarketplace(user.data() ?? {}, verification.data() ?? {})) {
    throw new functions.https.HttpsError("permission-denied", "An approved fabricator account is required.");
  }
}
