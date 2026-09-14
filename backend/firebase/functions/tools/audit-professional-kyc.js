"use strict";
// Read-only readiness inventory. Never infer approval from legacy profile flags.
const admin = require("firebase-admin");
const {createHash} = require("node:crypto");
const args = process.argv.slice(2);
if (args.includes("--execute")) throw new Error("This audit is read-only.");
const project = args.indexOf("--project");
if (project < 0 || !args[project + 1]) throw new Error("Use --project <project-id>.");
admin.initializeApp({projectId: args[project + 1]});
const db = admin.firestore();
async function main() {
  const totals = {users: 0, professionalRoles: 0, canonicalApproved: 0,
    legacyApprovedMissingCanonical: 0, legacyApprovedNonApprovedCanonical: 0};
  let cursor;
  while (true) {
    let query = db.collection("users").orderBy(admin.firestore.FieldPath.documentId()).limit(100);
    if (cursor) query = query.startAfter(cursor);
    const page = await query.get();
    if (page.empty) break;
    for (const user of page.docs) {
      totals.users++;
      const data = user.data();
      const roles = [data.role, ...(Array.isArray(data.roles) ? data.roles : [])]
        .filter((r) => typeof r === "string").map((r) => r.toLowerCase());
      for (const [role, collection] of [["fabricator", "fabricators_verification"], ["architect", "architect_verification"]]) {
        if (!roles.includes(role)) continue;
        totals.professionalRoles++;
        const verification = await db.collection(collection).doc(user.id).get();
        if (verification.data()?.status === "approved") { totals.canonicalApproved++; continue; }
        const legacyApproved = [data.accountStatus, data.verificationStatus, data.status]
          .some((value) => typeof value === "string" && value.toLowerCase() === "approved");
        if (!legacyApproved) continue;
        const issue = verification.exists ? "legacyApprovedNonApprovedCanonical" : "legacyApprovedMissingCanonical";
        totals[issue]++;
        console.log(JSON.stringify({issue, role, uidHash: createHash("sha256").update(user.id).digest("hex").slice(0, 12)}));
      }
    }
    cursor = page.docs.at(-1);
  }
  console.log(JSON.stringify({mode: "read-only", totals,
    requiresEvidenceReview: totals.legacyApprovedMissingCanonical + totals.legacyApprovedNonApprovedCanonical > 0}));
}
main().catch((error) => {
  console.error("KYC inventory failed:", error.code || error.name);
  process.exitCode = 1;
}).finally(() => admin.app().delete());
