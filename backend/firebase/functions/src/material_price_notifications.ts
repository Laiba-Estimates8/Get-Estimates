import * as admin from "firebase-admin";
import {createHash} from "node:crypto";
import {onDocumentUpdated} from "firebase-functions/v2/firestore";
import {materialPriceChanges} from "./material_price_changes";

function priceTrigger(document: string, product: boolean) {
  return onDocumentUpdated({document, region: "us-central1", retry: true}, async (event) => {
    if (!event.data) return;
    const changes = materialPriceChanges(event.data.before.data(), event.data.after.data(), product);
    if (!changes.length) return;
    const db = admin.firestore();
    const eventId = createHash("sha256").update(event.id).digest("hex");
    // Stable IDs make retries idempotent. Chunk bulk edits to stay below document limits.
    for (let offset = 0; offset < changes.length; offset += 100) {
      await db.collection("admin_price_notifications").doc(`${eventId}-${offset}`).set({
        type: "material_price_changed", sourcePath: event.data.after.ref.path,
        createdAt: admin.firestore.Timestamp.fromDate(new Date(event.time)),
        changes: changes.slice(offset, offset + 100),
      });
    }
  });
}

export const notifyAdminMaterialPriceChange = priceTrigger("app_config/material_pricing", false);
export const notifyAdminDesignPriceChange = priceTrigger("products/{productId}", true);
