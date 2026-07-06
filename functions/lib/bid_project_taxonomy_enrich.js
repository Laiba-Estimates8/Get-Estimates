"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.enrichBidProjectTaxonomyOnWrite = void 0;
exports.patchBidProjectTaxonomyDoc = patchBidProjectTaxonomyDoc;
exports.backfillAllBidProjectTaxonomy = backfillAllBidProjectTaxonomy;
const admin = __importStar(require("firebase-admin"));
const firebase_functions_1 = require("firebase-functions");
const firestore_1 = require("firebase-functions/v2/firestore");
const bid_project_taxonomy_1 = require("./bid_project_taxonomy");
function firestore() {
    return admin.firestore();
}
/**
 * After any homeowner marketplace post, persist fabricatorType on bid_projects
 * so fabricators only see listings for their trade (Iron & Steel, Aluminum & uPVC, Ceilings).
 */
exports.enrichBidProjectTaxonomyOnWrite = (0, firestore_1.onDocumentWritten)("bid_projects/{projectId}", async (event) => {
    const after = event.data?.after;
    if (!after?.exists)
        return;
    const data = after.data();
    const taxonomy = (0, bid_project_taxonomy_1.resolveBidProjectTaxonomy)(data);
    if (!taxonomy) {
        firebase_functions_1.logger.warn("enrichBidProjectTaxonomy: unresolved scope", {
            projectId: event.params.projectId,
            scope: data.scope,
        });
        return;
    }
    if (!(0, bid_project_taxonomy_1.taxonomyNeedsPatch)(data, taxonomy))
        return;
    await after.ref.set({
        fabricatorType: taxonomy.fabricatorType,
        fabricatorTypeLabel: taxonomy.fabricatorTypeLabel,
        taxonomySource: "cloud_function",
        taxonomyUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });
    firebase_functions_1.logger.info("enrichBidProjectTaxonomy: patched", {
        projectId: event.params.projectId,
        fabricatorType: taxonomy.fabricatorType,
    });
});
async function patchBidProjectTaxonomyDoc(ref, data, dryRun) {
    const taxonomy = (0, bid_project_taxonomy_1.resolveBidProjectTaxonomy)(data);
    if (!taxonomy || !(0, bid_project_taxonomy_1.taxonomyNeedsPatch)(data, taxonomy)) {
        return false;
    }
    if (dryRun)
        return true;
    await ref.set({
        fabricatorType: taxonomy.fabricatorType,
        fabricatorTypeLabel: taxonomy.fabricatorTypeLabel,
        taxonomySource: "migration",
        taxonomyUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });
    return true;
}
async function backfillAllBidProjectTaxonomy(dryRun) {
    let scanned = 0;
    let patched = 0;
    const snap = await firestore().collection("bid_projects").get();
    for (const doc of snap.docs) {
        scanned += 1;
        const changed = await patchBidProjectTaxonomyDoc(doc.ref, doc.data(), dryRun);
        if (changed)
            patched += 1;
    }
    return { scanned, patched };
}
//# sourceMappingURL=bid_project_taxonomy_enrich.js.map