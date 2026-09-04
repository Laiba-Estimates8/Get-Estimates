"use strict";

const admin = require("firebase-admin");
const {createHash} = require("node:crypto");
const execute = process.argv.includes("--execute");
const projectArg = process.argv.indexOf("--project");
const projectId = projectArg >= 0 ? process.argv[projectArg + 1] : "get-estimates-pk";
if (!projectId) throw new Error("--project requires a project ID");
admin.initializeApp({projectId});
const {syncDesignerPublicProfile} = require("../lib/designer_public_projection");
const {mirrorPublicProfile} = require("../lib/fabricator_public_projection");

async function scan(collection, consume) {
  let cursor;
  while (true) {
    let query = admin.firestore().collection(collection)
      .orderBy(admin.firestore.FieldPath.documentId()).limit(100);
    if (cursor) query = query.startAfter(cursor);
    const page = await query.get();
    if (page.empty) break;
    for (const document of page.docs) consume(document);
    cursor = page.docs.at(-1);
  }
}

async function run() {
  const designers = new Set();
  const fabricators = new Set();
  await scan("users", (row) => {
    const data = row.data();
    const roles = [data.role, ...(Array.isArray(data.roles) ? data.roles : [])]
      .map((role) => String(role ?? "").trim().toLowerCase());
    if (roles.some((role) => ["architect", "designer"].includes(role)) || data.architectWorkspace) designers.add(row.id);
    if (roles.includes("fabricator")) fabricators.add(row.id);
  });
  for (const collection of ["architect_verification", "architect_public_profiles"]) {
    await scan(collection, (row) => designers.add(row.id));
  }
  for (const collection of ["fabricators_verification", "fabricators"]) {
    await scan(collection, (row) => fabricators.add(row.id));
  }
  for (const [role, ids, sync] of [
    ["designer", designers, syncDesignerPublicProfile],
    ["fabricator", fabricators, mirrorPublicProfile],
  ]) {
    let changed = 0;
    for (const uid of ids) {
      let changedFields = [];
      // Use the deployed projection implementation in both modes; dry run
      // skips the transaction write, not projection construction/validation.
      await sync(uid, {
        dryRun: !execute,
        onProjection(current, proposed) {
          changedFields = [...new Set([...Object.keys(current), ...Object.keys(proposed)])]
            .filter((key) => !["updatedAt", "createdAt"].includes(key) &&
              JSON.stringify(current[key]) !== JSON.stringify(proposed[key])).sort();
        },
      });
      if (changedFields.length) {
        changed++;
        console.log(JSON.stringify({role, idHash: createHash("sha256").update(uid).digest("hex").slice(0, 12),
          changedFields, mode: execute ? "executed" : "dry-run"}));
      }
    }
    console.log(JSON.stringify({projectId, role, candidates: ids.size, changed, mode: execute ? "executed" : "dry-run"}));
  }
}
run().catch(() => {
  console.error("Profile backfill failed. Check credentials, connectivity, and project access before retrying.");
  process.exitCode = 1;
});
