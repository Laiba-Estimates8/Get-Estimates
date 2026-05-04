/**
 * Sets Firebase Storage CORS using the stored Firebase CLI credentials.
 * Run: node set-cors.js
 * Requires: firebase login already done (uses stored refresh token).
 */

const https = require("https");
const fs = require("fs");
const path = require("path");

const BUCKET = "get-estimates-pk.firebasestorage.app";

const CORS_CONFIG = [
  {
    origin: [
      "https://admin.getestimates.pk",
      "https://office.getestimates.pk",
      "https://get-estimates-admin.web.app",
      "https://get-estimates-admin.firebaseapp.com",
      "http://localhost:5173",
      "http://localhost:4173",
      "http://localhost:3000",
    ],
    method: ["GET", "POST", "PUT", "DELETE", "HEAD"],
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

// Firebase CLI stores credentials here on Windows
const configPaths = [
  path.join(process.env.APPDATA || "", "configstore", "firebase-tools.json"),
  path.join(process.env.HOME || process.env.USERPROFILE || "", ".config", "configstore", "firebase-tools.json"),
];

function readFirebaseConfig() {
  for (const p of configPaths) {
    try {
      if (fs.existsSync(p)) {
        return JSON.parse(fs.readFileSync(p, "utf8"));
      }
    } catch {}
  }
  throw new Error("Could not find Firebase CLI credentials. Run: firebase login");
}

function httpsRequest(options, body) {
  return new Promise((resolve, reject) => {
    const req = https.request(options, (res) => {
      let data = "";
      res.on("data", (chunk) => (data += chunk));
      res.on("end", () => resolve({ status: res.statusCode, body: data }));
    });
    req.on("error", reject);
    if (body) req.write(body);
    req.end();
  });
}

async function refreshAccessToken(refreshToken) {
  const body = new URLSearchParams({
    grant_type: "refresh_token",
    refresh_token: refreshToken,
    client_id: "563584335869-fgrhgmd47bqnekij5i8b5pr03ho849e6.apps.googleusercontent.com",
    client_secret: "j9iVZfS8ub_kAeMbTTJ6Z3Sl",
  }).toString();

  const res = await httpsRequest(
    {
      hostname: "oauth2.googleapis.com",
      path: "/token",
      method: "POST",
      headers: {
        "Content-Type": "application/x-www-form-urlencoded",
        "Content-Length": Buffer.byteLength(body),
      },
    },
    body
  );

  if (res.status !== 200) {
    throw new Error(`Token refresh failed (${res.status}): ${res.body}`);
  }
  return JSON.parse(res.body).access_token;
}

async function setCors(accessToken) {
  const body = JSON.stringify({ cors: CORS_CONFIG });
  const encodedBucket = encodeURIComponent(BUCKET);

  const res = await httpsRequest(
    {
      hostname: "storage.googleapis.com",
      path: `/storage/v1/b/${encodedBucket}?fields=cors`,
      method: "PATCH",
      headers: {
        Authorization: `Bearer ${accessToken}`,
        "Content-Type": "application/json",
        "Content-Length": Buffer.byteLength(body),
      },
    },
    body
  );

  return res;
}

async function main() {
  console.log("Reading Firebase CLI credentials...");
  const config = readFirebaseConfig();

  const refreshToken = config?.tokens?.refresh_token;
  if (!refreshToken) {
    throw new Error(
      "No refresh token found. Run: firebase login\n" +
      "Config read from: " + configPaths.find(p => fs.existsSync(p))
    );
  }

  console.log("Refreshing access token...");
  const accessToken = await refreshAccessToken(refreshToken);

  console.log(`Setting CORS on bucket: ${BUCKET}`);
  const res = await setCors(accessToken);

  if (res.status === 200) {
    console.log("\n✅ CORS configured successfully!");
    console.log("Allowed origins:", CORS_CONFIG[0].origin.join(", "));
  } else {
    console.error(`\n❌ Failed (HTTP ${res.status}):`);
    console.error(res.body);
    process.exit(1);
  }
}

main().catch((err) => {
  console.error("Error:", err.message || err);
  process.exit(1);
});
