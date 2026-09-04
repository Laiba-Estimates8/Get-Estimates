import * as admin from "firebase-admin";
import {randomUUID} from "node:crypto";
import {logger} from "firebase-functions";
import {onSchedule} from "firebase-functions/v2/scheduler";
import type {Bucket} from "@google-cloud/storage";

export const KYC_LEASE_COLLECTION = "designer_kyc_upload_leases";
export const KYC_LEASE_MS = 24 * 60 * 60 * 1000;
const CLAIM_MS = 10 * 60 * 1000;

export function validKycLease(id: string, data: admin.firestore.DocumentData): boolean {
  return /^[A-Za-z0-9]{20}$/.test(id) && data.schemaVersion === 1 &&
    typeof data.ownerUid === "string" && /^[^/]+$/.test(data.ownerUid) &&
    data.storagePath === `architects/credentials_leased/${data.ownerUid}/${id}/document` &&
    data.createdAt instanceof admin.firestore.Timestamp;
}

/** The lease, not a Storage listing or missing verification record, is authority. */
export async function claimKycUpload(
  db: admin.firestore.Firestore, id: string, now: number, token: string,
): Promise<admin.firestore.DocumentData | null> {
  const ref = db.collection(KYC_LEASE_COLLECTION).doc(id);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const data = snap.data();
    if (!data || !["pending", "deleting"].includes(data.state)) return null;
    if (!validKycLease(id, data) || data.attachedAt || data.submissionRevision !== undefined) {
      tx.update(ref, {state: "retained", retentionReason: "invalid_or_previously_attached_lease"});
      return null;
    }
    if (data.createdAt.toMillis() + KYC_LEASE_MS > now ||
        (data.state === "deleting" &&
          (!(data.nextAttemptAt instanceof admin.firestore.Timestamp) || data.nextAttemptAt.toMillis() > now))) return null;

    const verification = await tx.get(db.collection("architect_verification").doc(data.ownerUid));
    const evidence = verification.data();
    if (evidence?.credentialStoragePath === data.storagePath || evidence?.credentialUploadLeaseId === id ||
        evidence?.reviewedCredentialStoragePath === data.storagePath) {
      tx.update(ref, {state: "retained", retentionReason: "verification_reference"});
      return null;
    }
    // This is irreversible for clients. Both submit and cleanup write this doc,
    // so exactly one can win even if cleanup's initial query was stale.
    tx.update(ref, {state: "deleting", claimToken: token,
      nextAttemptAt: admin.firestore.Timestamp.fromMillis(now + CLAIM_MS)});
    return data;
  });
}

export async function cleanupKycUpload(
  db: admin.firestore.Firestore, bucket: Bucket, id: string, now = Date.now(),
): Promise<string> {
  const token = randomUUID();
  const data = await claimKycUpload(db, id, now, token);
  if (!data) return "skipped";
  const ref = db.collection(KYC_LEASE_COLLECTION).doc(id);
  const finish = async (fields: admin.firestore.UpdateData<admin.firestore.DocumentData>) => {
    await db.runTransaction(async (tx) => {
      const current = (await tx.get(ref)).data();
      if (current?.state === "deleting" && current.claimToken === token) tx.update(ref, fields);
    });
  };
  try {
    const file = bucket.file(data.storagePath);
    try {
      const [metadata] = await file.getMetadata();
      if (metadata.metadata?.kycLeaseVersion !== "1" ||
          metadata.metadata?.kycLeaseId !== id || metadata.metadata?.ownerUid !== data.ownerUid ||
          !metadata.generation) {
        await finish({state: "retained", retentionReason: "metadata_mismatch"});
        return "retained";
      }
      // Do not round the generation to a JS number. Never fall back to an
      // unconditional delete after a 412 or Storage retention-policy error.
      await file.delete({ifGenerationMatch: metadata.generation});
    } catch (error) {
      if (String((error as {code?: unknown}).code) !== "404") throw error;
    }
    // Keep probing tombstones: a resumable upload authorized before claim may
    // finalize after the first delete/404. Never reopen or TTL-delete the lease.
    await finish({lastCheckedAt: admin.firestore.Timestamp.fromMillis(now),
      nextAttemptAt: admin.firestore.Timestamp.fromMillis(now + KYC_LEASE_MS)});
    return "cleaned";
  } catch (error) {
    await finish({nextAttemptAt: admin.firestore.Timestamp.fromMillis(now + CLAIM_MS)});
    throw error;
  }
}

export async function sweepKycUploads(
  db: admin.firestore.Firestore, bucket: Bucket, now = Date.now(),
): Promise<void> {
  const leases = db.collection(KYC_LEASE_COLLECTION);
  // Bound each invocation. Moving claimed rows to the future lets later runs
  // drain the backlog without starving old pending uploads behind tombstones.
  const queries = [
    leases.where("state", "==", "pending").where("createdAt", "<=",
      admin.firestore.Timestamp.fromMillis(now - KYC_LEASE_MS)).orderBy("createdAt").limit(100),
    leases.where("state", "==", "deleting").where("nextAttemptAt", "<=",
      admin.firestore.Timestamp.fromMillis(now)).orderBy("nextAttemptAt").limit(100),
  ];
  for (const query of queries) {
    for (const lease of (await query.get()).docs) {
      try {
        await cleanupKycUpload(db, bucket, lease.id, now);
      } catch (error) {
        // No names, paths, credential metadata, URLs, or error messages in logs.
        logger.warn("Designer KYC cleanup will retry", {code: String((error as {code?: unknown}).code ?? "unknown")});
      }
    }
  }
}

export const cleanupOrphanDesignerKycUploads = onSchedule(
  {schedule: "every 30 minutes", timeZone: "UTC", timeoutSeconds: 540, maxInstances: 1},
  async () => {await sweepKycUploads(admin.firestore(), admin.storage().bucket());},
);
