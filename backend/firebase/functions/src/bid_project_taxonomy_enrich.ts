import * as admin from "firebase-admin";
import {logger} from "firebase-functions";
import {onDocumentWritten} from "firebase-functions/v2/firestore";
import {
  resolveBidProjectTaxonomy,
  taxonomyNeedsPatch,
} from "./bid_project_taxonomy";

function firestore() {
  return admin.firestore();
}

/**
 * After any homeowner marketplace post, persist fabricatorType on bid_projects
 * so fabricators only see listings for their trade
 * (Iron & Steel, Aluminum & uPVC, Wood, Ceilings).
 */
export const enrichBidProjectTaxonomyOnWrite = onDocumentWritten(
  "bid_projects/{projectId}",
  async (event) => {
    const after = event.data?.after;
    if (!after?.exists) return;

    const data = after.data() as Record<string, unknown>;
    const taxonomy = resolveBidProjectTaxonomy(data);
    if (!taxonomy) {
      logger.warn("enrichBidProjectTaxonomy: unresolved scope", {
        projectId: event.params.projectId,
        scope: data.scope,
      });
      return;
    }

    if (!taxonomyNeedsPatch(data, taxonomy)) return;

    await after.ref.set(
      {
        fabricatorType: taxonomy.fabricatorType,
        fabricatorTypeLabel: taxonomy.fabricatorTypeLabel,
        taxonomySource: "cloud_function",
        taxonomyUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
      },
      {merge: true},
    );

    logger.info("enrichBidProjectTaxonomy: patched", {
      projectId: event.params.projectId,
      fabricatorType: taxonomy.fabricatorType,
    });
  },
);

export async function patchBidProjectTaxonomyDoc(
  ref: admin.firestore.DocumentReference,
  data: Record<string, unknown>,
  dryRun: boolean,
): Promise<boolean> {
  const taxonomy = resolveBidProjectTaxonomy(data);
  if (!taxonomy || !taxonomyNeedsPatch(data, taxonomy)) {
    return false;
  }
  if (dryRun) return true;
  await ref.set(
    {
      fabricatorType: taxonomy.fabricatorType,
      fabricatorTypeLabel: taxonomy.fabricatorTypeLabel,
      taxonomySource: "migration",
      taxonomyUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    {merge: true},
  );
  return true;
}

export async function backfillAllBidProjectTaxonomy(
  dryRun: boolean,
): Promise<{scanned: number; patched: number}> {
  let scanned = 0;
  let patched = 0;
  const snap = await firestore().collection("bid_projects").get();
  for (const doc of snap.docs) {
    scanned += 1;
    const changed = await patchBidProjectTaxonomyDoc(
      doc.ref,
      doc.data() as Record<string, unknown>,
      dryRun,
    );
    if (changed) patched += 1;
  }
  return {scanned, patched};
}
