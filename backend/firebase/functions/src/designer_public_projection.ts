import * as admin from "firebase-admin";
import {onDocumentWritten} from "firebase-functions/v2/firestore";
import {designerProfessionLabel, designerPublicIdentity, designerPublicStatus, ProjectionAuditOptions} from "./professional_visibility";

const db = admin.firestore();

export async function syncDesignerPublicProfile(uid: string, options: ProjectionAuditOptions = {}): Promise<void> {
  // Read current documents in a transaction so delayed events cannot restore
  // an earlier approval after an Office rejection or account suspension.
  await db.runTransaction(async (transaction) => {
    const userRef = db.collection("users").doc(uid);
    const verificationRef = db.collection("architect_verification").doc(uid);
    const publicRef = db.collection("architect_public_profiles").doc(uid);
    const [userSnap, verificationSnap, publicSnap] = await transaction.getAll(
      userRef, verificationRef, publicRef,
    );
    if (!userSnap.exists) {
      options.onProjection?.(publicSnap.data() ?? {}, {});
      if (!options.dryRun && publicSnap.exists) transaction.delete(publicRef);
      return;
    }
    const user = userSnap.data() ?? {};
    const roles = [user.role, ...(Array.isArray(user.roles) ? user.roles : [])]
      .map((value) => String(value ?? "").toLowerCase());
    if (!roles.some((role) => ["architect", "designer"].includes(role)) &&
      !verificationSnap.exists && !publicSnap.exists && !user.architectWorkspace) return;
    const workspace = user.architectWorkspace && typeof user.architectWorkspace === "object" ?
      user.architectWorkspace : {};
    const status = userSnap.exists ? designerPublicStatus(user, verificationSnap.data() ?? {}) : "restricted";
    const patch: Record<string, unknown> = {
      uid, role: "architect", profileRole: designerProfessionLabel(workspace.profileRole),
      verificationStatus: status,
      accountStatus: status === "approved" ? "approved" : (user.accountStatus ?? "verification_required"),
      profileComplete: workspace.profileComplete === true,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    };
    for (const key of ["profileName", "profileLocation", "profileBio", "profilePhotoUrl", "profileSpecialties",
      "completePackageRate", "drawingsRate", "studioName"]) {
      patch[key] = typeof workspace[key] === "string" ? workspace[key] : "";
    }
    for (const key of ["portfolio", "projects", "designs", "additionalServices"]) {
      patch[key] = Array.isArray(workspace[key]) ? workspace[key] : [];
    }
    Object.assign(patch, designerPublicIdentity(user));
    // Root photo fields are authoritative, including an explicit removal.
    patch.profilePhotoUrl = user.photoUrl ?? user.profileImageUrl ?? patch.profilePhotoUrl;
    options.onProjection?.(publicSnap.data() ?? {}, patch);
    if (!options.dryRun) transaction.set(publicRef, patch);
  });
}

export const syncDesignerPublicProjectionFromUser = onDocumentWritten(
  "users/{uid}", async (event) => syncDesignerPublicProfile(event.params.uid),
);
export const syncDesignerPublicProjectionFromVerification = onDocumentWritten(
  "architect_verification/{uid}", async (event) => syncDesignerPublicProfile(event.params.uid),
);
