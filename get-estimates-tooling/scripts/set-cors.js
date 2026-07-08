/**
 * Sets Firebase Storage CORS using the installed Google Cloud CLI.
 * Run: node set-cors.js
 *
 * Prerequisites:
 * - gcloud installed
 * - gcloud auth login completed for an account with bucket update access
 */

const fs = require("fs");
const os = require("os");
const path = require("path");
const { spawnSync } = require("child_process");

const BUCKET = "gs://get-estimates-pk.firebasestorage.app";

const CORS_CONFIG = [
  {
    origin: [
      "https://admin.getestimates.pk",
      "https://office.getestimates.pk",
      "https://get-estimates-admin.web.app",
      "https://get-estimates-admin.firebaseapp.com",
      "https://os-getestimates-pk.web.app",
      "https://os-getestimates-pk.firebaseapp.com",
      "http://localhost:5173",
      "http://localhost:4173",
      "http://localhost:3000",
      "http://localhost:56331",
    ],
    method: ["GET", "POST", "PUT", "DELETE", "HEAD", "OPTIONS"],
    responseHeader: [
      "Content-Type",
      "Authorization",
      "Content-Length",
      "User-Agent",
      "x-goog-resumable",
    ],
    maxAgeSeconds: 3600,
  },
];

function runGcloud(corsFilePath) {
  const gcloudBinary = process.platform === "win32" ? "gcloud.cmd" : "gcloud";
  return spawnSync(
    gcloudBinary,
    [
      "storage",
      "buckets",
      "update",
      BUCKET,
      `--cors-file=${corsFilePath}`,
    ],
    {
      stdio: "pipe",
      encoding: "utf8",
    }
  );
}

function main() {
  const tempFilePath = path.join(
    os.tmpdir(),
    `get-estimates-storage-cors-${Date.now()}.json`
  );

  fs.writeFileSync(tempFilePath, JSON.stringify(CORS_CONFIG, null, 2));

  try {
    console.log(`Applying CORS to ${BUCKET} using gcloud...`);
    const result = runGcloud(tempFilePath);

    if (result.status !== 0) {
      const stderr = result.stderr?.trim();
      const stdout = result.stdout?.trim();
      throw new Error(
        stderr ||
          stdout ||
          `gcloud exited with status ${result.status ?? "unknown"}`
      );
    }

    console.log("\n✅ CORS configured successfully!");
    console.log("Allowed origins:", CORS_CONFIG[0].origin.join(", "));
    if (result.stdout?.trim()) {
      console.log(result.stdout.trim());
    }
  } finally {
    if (fs.existsSync(tempFilePath)) {
      fs.unlinkSync(tempFilePath);
    }
  }
}

try {
  main();
} catch (error) {
  console.error("Error:", error.message || error);
  console.error(
    "If gcloud asks for authentication, run: gcloud auth login"
  );
  process.exit(1);
}
