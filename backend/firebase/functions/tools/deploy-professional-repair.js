"use strict";

// Stage selected compiled exports while keeping root project/codebase authority.
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const {spawnSync} = require("node:child_process");

const root = path.resolve(__dirname, "../../../..");
const config = JSON.parse(fs.readFileSync(path.join(root, "firebase.json"), "utf8"));
const project = JSON.parse(fs.readFileSync(path.join(root, ".firebaserc"), "utf8")).projects.default;
const source = path.join(root, config.functions.source);
const modules = {
  designer_public_projection: ["syncDesignerPublicProjectionFromUser", "syncDesignerPublicProjectionFromVerification"],
  fabricator_public_projection: ["syncFabricatorPublicProjectionFromUser", "syncFabricatorPublicProjectionFromVerification"],
  fabricator_subscription: ["reviewFabricatorSubscriptionPaymentRequest", "ensureFabricatorSubscriptionRecord",
    "backfillFabricatorSubscriptionRecords", "syncFabricatorSubscriptionSeedFromUser"],
  account_deletion: ["cleanupScheduledAccountDeletions"],
  designer_kyc_upload_cleanup: ["cleanupOrphanDesignerKycUploads"],
  otp_auth: ["resolveOtpAuthResult"],
  whatsapp_otp: ["verifyHybridOtp"],
  inspiration_feed: ["listInspirationFeed", "syncInspirationFeedFromGallery",
    "syncInspirationFeedFromProduct", "backfillInspirationFeed"],
};
const allowed = Object.values(modules).flat();
const selected = process.argv.slice(2);
if (!selected.length || selected.some((name) => !allowed.includes(name))) {
  throw new Error("Specify only the approved professional-repair function names: " + allowed.join(", "));
}
function run(command, args, cwd) {
  const result = spawnSync(command, args, {cwd, stdio: "inherit", env: process.env});
  if (result.error) throw result.error;
  if (result.status !== 0) throw new Error(command + " exited with " + result.status);
}
async function existingEnvironment() {
  const {GoogleAuth} = require(path.join(source, "node_modules/google-auth-library"));
  const client = await new GoogleAuth({scopes: ["https://www.googleapis.com/auth/cloud-platform"]}).getClient();
  const values = {};
  const reserved = /^(FIREBASE_|GCLOUD_|GOOGLE_|CLOUD_|FUNCTION_|EVENTARC_|X_GOOGLE_|K_SERVICE$|K_REVISION$|K_CONFIGURATION$|PORT$|LOG_EXECUTION_ID$)/;
  for (const name of selected) {
    let data;
    try {
      const response = await client.request({
        url: `https://cloudfunctions.googleapis.com/v2/projects/${project}/locations/us-central1/functions/${name}`,
        timeout: 30000,
      });
      data = response.data;
    } catch (error) {
      if (error.response?.status === 404) continue;
      throw new Error("Cannot verify live function configuration; deployment stopped.");
    }
    for (const [key, value] of Object.entries(data.serviceConfig?.environmentVariables || {})) {
      if (reserved.test(key)) continue;
      if (!/^[A-Z_][A-Z0-9_]*$/.test(key)) throw new Error("Unsupported live environment key; review before deploying.");
      if (Object.hasOwn(values, key) && values[key] !== value) {
        throw new Error("Selected functions have different environment configuration; deploy them separately.");
      }
      values[key] = value;
    }
  }
  return values;
}
async function main() {
let staging;
try {
  // Preserve existing operational flags without printing values or copying any
  // unrelated local .env/secrets. Secret Manager bindings remain in source.
  const environment = await existingEnvironment();
  run("npm", ["run", "build"], source);
  staging = fs.mkdtempSync(path.join(os.tmpdir(), "getestimates-professional-release-"));
  const target = path.join(staging, "functions");
  fs.mkdirSync(target);
  fs.cpSync(path.join(source, "lib"), path.join(target, "lib"), {recursive: true});
  const entry = ['"use strict";', 'require("firebase-admin").initializeApp();'];
  for (const [moduleName, names] of Object.entries(modules)) {
    for (const name of names.filter((name) => selected.includes(name))) {
      entry.push('exports.' + name + ' = require("./' + moduleName + '").' + name + ';');
    }
  }
  fs.writeFileSync(path.join(target, "lib", "professional_release.js"), entry.join("\n") + "\n");
  const pkg = JSON.parse(fs.readFileSync(path.join(source, "package.json"), "utf8"));
  pkg.main = "lib/professional_release.js";
  fs.writeFileSync(path.join(target, "package.json"), JSON.stringify(pkg, null, 2));
  fs.copyFileSync(path.join(source, "package-lock.json"), path.join(target, "package-lock.json"));
  fs.writeFileSync(path.join(target, `.env.${project}`), Object.entries(environment)
    .map(([key, value]) => `${key}=${JSON.stringify(value)}`).join("\n") + "\n", {mode: 0o600});
  run("npm", ["ci", "--omit=dev", "--no-audit", "--no-fund"], target);
  const stagingConfig = path.join(staging, "firebase.json");
  fs.writeFileSync(stagingConfig, JSON.stringify({functions: {
    source: "functions", codebase: config.functions.codebase,
    ignore: ["node_modules", ".git"],
  }}));
  const firebase = path.join(root, "backend/firebase/rules-tests/node_modules/.bin/firebase");
  run(firebase, ["deploy", "--config", stagingConfig, "--project", project,
    "--only", selected.map((name) => "functions:" + config.functions.codebase + ":" + name).join(","),
    "--non-interactive"], root);
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
} finally {
  if (staging) fs.rmSync(staging, {recursive: true, force: true});
}
}
main().catch(() => {console.error("Scoped deployment failed before staging."); process.exitCode = 1;});
