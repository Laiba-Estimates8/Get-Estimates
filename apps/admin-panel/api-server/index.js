/**
 * Get Estimates — Admin Draft API Server
 * =======================================
 * A lightweight Express server that lets n8n (or any automation bot)
 * upload designs directly into the Firestore `product_drafts`
 * collection as DRAFTS.
 *
 * All designs start with  status = "draft"  and appear immediately
 * in the admin panel Drafts Portal (/drafts) for review before going live.
 *
 * ─── Endpoints ────────────────────────────────────────────────────
 *  POST   /api/admin/designs/ingest          ← n8n main endpoint (accepts n8n field names)
 *  POST   /api/admin/designs/create          ← Generic create
 *  POST   /api/admin/designs/upload-images   ← Attach images to an existing draft
 *  POST   /api/admin/designs/publish         ← Move draft → active (live)
 *  GET    /api/admin/designs                 ← List drafts
 *  GET    /api/admin/designs/:id             ← Get single design
 *  DELETE /api/admin/designs/:id             ← Delete a draft
 *  GET    /health                            ← Health check (no key needed)
 *
 * ─── Auth ─────────────────────────────────────────────────────────
 *  Include the header in every request:
 *    x-api-key: <value of API_KEY in your .env>
 */

"use strict";

const path   = require("path");
const fs     = require("fs");
require("dotenv").config({ path: path.join(__dirname, ".env") });

const express = require("express");
const cors    = require("cors");
const multer  = require("multer");
const admin   = require("firebase-admin");

// ─── Firebase Admin Initialization ────────────────────────────────────────────

const serviceAccountPath = path.resolve(
  __dirname,
  process.env.FIREBASE_SERVICE_ACCOUNT_PATH || "./serviceAccount.json"
);

if (!fs.existsSync(serviceAccountPath)) {
  console.error(
    `\n❌  Service account file not found at: ${serviceAccountPath}\n` +
    `   Copy  serviceAccount.example.json → serviceAccount.json\n` +
    `   and fill in credentials from:\n` +
    `   Firebase Console → Project Settings → Service accounts → Generate new private key\n`
  );
  process.exit(1);
}

admin.initializeApp({
  credential:    admin.credential.cert(require(serviceAccountPath)),
  storageBucket: process.env.FIREBASE_STORAGE_BUCKET || "get-estimates-pk.firebasestorage.app",
});

const db     = admin.firestore();
const bucket = admin.storage().bucket();

/** Firestore collection — MUST match what the admin panel reads */
const COLLECTION = "product_drafts";

// ─── Category label lookup ─────────────────────────────────────────────────────
// Maps categoryId → human-readable label shown in the admin panel.
// Extend this map if you add new categories.
const CATEGORY_LABELS = {
  doors_gate:       "Doors & Gate",
  windows:          "Windows",
  railings_grills:  "Railings & Grills",
  wardrobe_panels:  "Wardrobe & Panels",
  space_designer:   "Space Designer",
  ceilings:         "Ceilings",
  architecture:     "Architecture",
  main_gate:        "Main Gate",
  room_doors:       "Room Doors",
  wardrobes:        "Wardrobes",
  railings:         "Railings",
  furnishing:       "Furnishing",
};

// Maps subCategoryId → human-readable label
const SUB_CATEGORY_LABELS = {
  main_gate:        "Main Gate",
  entrance_door:    "Entrance Door",
  room_door:        "Room Door",
  sliding_gate:     "Sliding Gate",
  swing_gate:       "Swing Gate",
  wicket_gate:      "Wicket Gate",
  upvc:             "UPVC",
  aluminum:         "Aluminum",
  gypsum_ceiling:   "Gypsum Ceiling",
  grid_ceiling:     "Grid Ceiling",
  pvc_ceiling:      "PVC Ceiling",
};

function resolveLabel(id, lookup) {
  if (!id) return "";
  return lookup[String(id).toLowerCase().trim()] || id;
}

// ─── Express Setup ─────────────────────────────────────────────────────────────

const app     = express();
const PORT    = process.env.PORT    || 5000;
const API_KEY = process.env.API_KEY || "";

app.use(cors());
app.use(express.json({ limit: "10mb" }));

// Multer — memory storage, max 20 MB per file, images only
const upload = multer({
  storage: multer.memoryStorage(),
  limits:  { fileSize: 20 * 1024 * 1024, files: 20 },
  fileFilter: (_req, file, cb) => {
    if (!file.mimetype.startsWith("image/")) {
      return cb(new Error("Only image files are accepted."));
    }
    cb(null, true);
  },
});

// ─── Auth Middleware ───────────────────────────────────────────────────────────

function requireApiKey(req, res, next) {
  if (!API_KEY) {
    console.warn("⚠️  API_KEY is not set — all requests accepted (dev mode).");
    return next();
  }
  const key = req.headers["x-api-key"];
  if (!key || key !== API_KEY) {
    return res.status(401).json({
      success: false,
      error:   "Unauthorized. Send header:  x-api-key: <your key>",
    });
  }
  next();
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

/**
 * Upload a Buffer to Firebase Storage and return a public URL.
 */
async function uploadToStorage(buffer, destPath, mimetype) {
  const file = bucket.file(destPath);
  await file.save(buffer, {
    metadata:  { contentType: mimetype },
    resumable: false,
  });
  await file.makePublic();
  return `https://storage.googleapis.com/${bucket.name}/${destPath}`;
}

/**
 * Classify an image filename into a role.
 */
function classifyRole(filename) {
  const n = filename.toLowerCase();
  const base = n.split(/[\\/]/).pop()?.replace(/\.[a-z0-9]+$/i, "") || n;
  if (n.includes("main_view")    || n.includes("main_image"))    return "main_image";
  if (base === "main")                                             return "main_image";
  if (n.includes("catalogue")    || n.includes("catalog"))       return "catalogue_image";
  if (n.includes("working_draw") || n.includes("drawing"))       return "working_drawing";
  if (n.includes("front_view"))                                  return "front_view";
  if (n.includes("side_view"))                                   return "side_view";
  if (n.includes("plan_view"))                                   return "plan_view";
  if (n.includes("room_view"))                                   return "room_view";
  if (n.includes("color_") || n.includes("colour_"))             return "color_variation";
  return "gallery_image";
}

/**
 * Build the canonical Firestore document from any incoming payload.
 * Supports both n8n field names and generic field names.
 *
 * n8n sends:
 *   document_id, storage_base_path, category (as ID), sub_category (as ID),
 *   short_description, long_description, style, materials[], colors[], tags[], source
 *
 * Generic sends:
 *   title, description, categoryId, category, subCategoryId, subCategory, etc.
 */
function buildFirestoreDoc(body) {
  const {
    // ── IDs / routing ──
    document_id,
    storage_base_path,
    // ── n8n field names ──
    category:          categoryRaw,  // could be ID ("doors_gate") or label
    sub_category:      subCatRaw,    // could be ID ("main_gate") or label
    short_description,
    long_description,
    // ── generic / standard field names (fallbacks) ──
    categoryId,
    subCategoryId,
    subCategory,
    description,
    // ── shared fields ──
    title          = "",
    style          = "",
    materials      = [],
    colors         = [],
    tags           = [],
    estimateMin,
    estimateMax,
    estimateNote,
    materialPricePerSqft,
    source         = "n8n_pipeline",
    folderName     = "",
    uploadedBy     = "n8n_automation",
    imageUrl       = "",
    galleryImageUrls = [],
  } = body;

  // ── Resolve category ──
  // n8n sends category as an ID string (e.g. "doors_gate")
  const resolvedCategoryId    = (categoryId    || categoryRaw || "").trim().toLowerCase();
  const resolvedCategoryLabel = resolveLabel(resolvedCategoryId, CATEGORY_LABELS) || (categoryRaw || "");

  // ── Resolve subcategory ──
  const resolvedSubCategoryId    = (subCategoryId || subCatRaw || "").trim().toLowerCase();
  const resolvedSubCategoryLabel = subCategory || resolveLabel(resolvedSubCategoryId, SUB_CATEGORY_LABELS) || (subCatRaw || "");

  // ── Resolve description ──
  // n8n sends short_description and long_description; use long if available
  const resolvedDescription = String(
    long_description || short_description || description || ""
  ).trim();

  // ── Normalise tags ──
  const resolvedTags = Array.isArray(tags) ? tags.map(String).filter(Boolean) : [];

  const now = admin.firestore.FieldValue.serverTimestamp();

  return {
    // ─ Core identity ─
    title:              String(title).trim(),
    description:        resolvedDescription,
    short_description:  String(short_description || "").trim(),

    // ─ Category (both ID + label, as the admin panel uses both) ─
    categoryId:         resolvedCategoryId,
    category:           resolvedCategoryLabel,
    subCategoryId:      resolvedSubCategoryId,
    subCategory:        resolvedSubCategoryLabel,

    // ─ Tags ─
    tags:               resolvedTags,
    tag:                resolvedTags[0] || "",

    // ─ Design metadata ─
    style:              String(style).trim(),
    materials:          Array.isArray(materials) ? materials.map(String).filter(Boolean) : [],
    colors:             Array.isArray(colors)    ? colors.map(String).filter(Boolean)    : [],

    // ─ Pricing (optional) ─
    ...(materialPricePerSqft != null && { materialPricePerSqft: Number(materialPricePerSqft) }),
    ...(estimateMin          != null && { estimateMin:          Number(estimateMin) }),
    ...(estimateMax          != null && { estimateMax:          Number(estimateMax) }),
    ...(estimateNote               && { estimateNote:          String(estimateNote).trim() }),

    // ─ Images (populated via /upload-images or inline) ─
    imageUrl:           String(imageUrl).trim(),
    galleryImageUrls:   Array.isArray(galleryImageUrls) ? galleryImageUrls.filter(Boolean) : [],
    imageRoles:         {},

    // ─ Storage path (from n8n or generic) ─
    storagePath:        String(storage_base_path || folderName || "").trim(),

    // ─ Status — ALWAYS draft on first creation ─
    status:             "draft",

    // ─ Source tracking ─
    source:             String(source),
    folderName:         String(folderName || storage_base_path || "").trim(),
    createdBy:          String(uploadedBy || "n8n_automation"),
    createdByEmail:     "n8n-bot@automation",
    createdByName:      "n8n Bot",

    // ─ Timestamps ─
    createdAt:          now,
    updatedAt:          now,
  };
}

// ─── ROUTES ───────────────────────────────────────────────────────────────────

/**
 * POST /api/admin/designs/ingest
 * ─────────────────────────────────────────────────────────────────
 * PRIMARY ENDPOINT FOR n8n.
 * Accepts n8n's exact field names and writes a correctly structured
 * document to the `product_drafts` Firestore collection with
 * status = "draft".
 *
 * If `document_id` is provided, it is used as the Firestore doc ID.
 * Otherwise a Firestore auto-ID is generated.
 *
 * n8n body example:
 * {
 *   "document_id":        "1stl0ru5mzkp...-1782128241746",
 *   "storage_base_path":  "drafts/doors_gate/main_gate/1stl0...",
 *   "category":           "doors_gate",
 *   "sub_category":       "main_gate",
 *   "title":              "Contemporary Linear Main Gate",
 *   "short_description":  "A premium modern gate...",
 *   "long_description":   "Full detailed description...",
 *   "style":              "Modern Industrial",
 *   "materials":          ["Wrought Iron", "Glass"],
 *   "colors":             ["Black", "Silver"],
 *   "tags":               ["main gate", "modern gate"],
 *   "source":             "n8n_google_drive"
 * }
 */
app.post("/api/admin/designs/ingest", requireApiKey, async (req, res) => {
  try {
    const { document_id } = req.body;

    const docData = buildFirestoreDoc(req.body);

    let docRef;
    if (document_id && String(document_id).trim()) {
      // Use n8n's custom document_id as Firestore document ID
      docRef = db.collection(COLLECTION).doc(String(document_id).trim());
      await docRef.set(docData);
    } else {
      // Let Firestore auto-generate an ID
      docRef = await db.collection(COLLECTION).add(docData);
    }

    console.log(`✅ [ingest] Draft created: ${docRef.id} — "${docData.title || "(no title)"}"`);

    return res.status(201).json({
      success:    true,
      id:         docRef.id,
      collection: COLLECTION,
      status:     "draft",
      message:    "Design saved as draft. Visit /drafts in your admin panel to review.",
    });
  } catch (err) {
    console.error("❌ /ingest error:", err);
    return res.status(500).json({ success: false, error: err.message });
  }
});

// ──────────────────────────────────────────────────────────────────────────────

/**
 * POST /api/admin/designs/create
 * Generic create — same as /ingest but uses standard field names.
 */
app.post("/api/admin/designs/create", requireApiKey, async (req, res) => {
  try {
    const { title, document_id } = req.body;

    if (!title || !String(title).trim()) {
      return res.status(400).json({ success: false, error: "title is required." });
    }

    const docData = buildFirestoreDoc(req.body);

    let docRef;
    if (document_id && String(document_id).trim()) {
      docRef = db.collection(COLLECTION).doc(String(document_id).trim());
      await docRef.set(docData);
    } else {
      docRef = await db.collection(COLLECTION).add(docData);
    }

    console.log(`✅ [create] Draft created: ${docRef.id} — "${docData.title}"`);

    return res.status(201).json({
      success:    true,
      id:         docRef.id,
      collection: COLLECTION,
      status:     "draft",
    });
  } catch (err) {
    console.error("❌ /create error:", err);
    return res.status(500).json({ success: false, error: err.message });
  }
});

// ──────────────────────────────────────────────────────────────────────────────

/**
 * POST /api/admin/designs/upload-images
 * Upload image files for an existing draft design.
 *
 * Form fields:
 *   id     (string) — Firestore doc ID from /ingest or /create
 *   images (files)  — One or more image files (multipart)
 *
 * Images are uploaded to Firebase Storage under the design's storagePath.
 * The first image with role "main_image" becomes the card thumbnail.
 */
app.post(
  "/api/admin/designs/upload-images",
  requireApiKey,
  upload.array("images", 20),
  async (req, res) => {
    try {
      const docId = req.body.id;
      if (!docId) {
        return res.status(400).json({ success: false, error: "id is required." });
      }

      const docRef = db.collection(COLLECTION).doc(docId);
      const snap   = await docRef.get();
      if (!snap.exists) {
        return res.status(404).json({ success: false, error: `Design "${docId}" not found.` });
      }

      const existingData = snap.data();
      const files        = req.files || [];

      if (!files.length) {
        return res.status(400).json({ success: false, error: "No image files provided." });
      }

      const uploadedUrls = [];
      const uploadedImages = [];
      const imageRoles   = { ...(existingData.imageRoles || {}) };
      const baseStoragePath = existingData.storagePath
        || `product_drafts/${docId}`;

      for (const file of files) {
        const safeName    = file.originalname.replace(/[^a-zA-Z0-9._-]/g, "_");
        const destPath    = `${baseStoragePath}/${safeName}`;
        const url         = await uploadToStorage(file.buffer, destPath, file.mimetype);
        const role        = classifyRole(file.originalname);

        uploadedUrls.push(url);
        uploadedImages.push({ url, role, originalName: file.originalname, storagePath: destPath });
        imageRoles[file.originalname] = role;

        console.log(`  📷 Uploaded: ${safeName} (${role})`);
      }

      // Merge with existing gallery
      const existingGallery = Array.isArray(existingData.galleryImageUrls)
        ? existingData.galleryImageUrls : [];
      const mainUploaded = uploadedImages.find((image) => image.role === "main_image");
      const mainUrl = mainUploaded?.url || "";
      const mergedGallery = [...new Set([mainUrl, ...existingGallery, ...uploadedUrls].filter(Boolean))];

      // Main image: prefer files named main_view/main_image, else preserve existing card image.
      const nextImageUrl = mainUrl || existingData.imageUrl || uploadedUrls[0] || "";

      await docRef.update({
        imageUrl:         nextImageUrl,
        imageUrls:        mergedGallery,
        galleryImageUrls: mergedGallery,
        imageRoles,
        updatedAt:        admin.firestore.FieldValue.serverTimestamp(),
      });

      console.log(`✅ [upload-images] ${files.length} image(s) attached to draft: ${docId}`);

      return res.status(200).json({
        success:       true,
        id:            docId,
        uploadedUrls,
        imageRoles,
        mainImageUrl:  mainUrl,
      });
    } catch (err) {
      console.error("❌ /upload-images error:", err);
      return res.status(500).json({ success: false, error: err.message });
    }
  }
);

// ──────────────────────────────────────────────────────────────────────────────

/**
 * POST /api/admin/designs/publish
 * Move a draft to "active" (live in the app).
 *
 * Body: { "id": "firestoreDocId" }
 */
app.post("/api/admin/designs/publish", requireApiKey, async (req, res) => {
  try {
    const { id } = req.body;
    if (!id) return res.status(400).json({ success: false, error: "id is required." });

    const docRef = db.collection(COLLECTION).doc(id);
    const snap   = await docRef.get();
    if (!snap.exists) {
      return res.status(404).json({ success: false, error: `Design "${id}" not found.` });
    }

    await docRef.update({
      status:      "active",
      publishedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt:   admin.firestore.FieldValue.serverTimestamp(),
    });

    console.log(`🚀 [publish] Draft published: ${id}`);
    return res.status(200).json({ success: true, id, status: "active" });
  } catch (err) {
    console.error("❌ /publish error:", err);
    return res.status(500).json({ success: false, error: err.message });
  }
});

// ──────────────────────────────────────────────────────────────────────────────

/**
 * GET /api/admin/designs
 * List designs from Firestore.
 * Query param: ?status=draft (default) | active | all
 */
app.get("/api/admin/designs", requireApiKey, async (req, res) => {
  try {
    const statusFilter = req.query.status || "draft";
    let q;

    if (statusFilter === "all") {
      q = db.collection(COLLECTION).orderBy("createdAt", "desc").limit(200);
    } else {
      q = db.collection(COLLECTION)
        .where("status", "==", statusFilter)
        .orderBy("createdAt", "desc")
        .limit(200);
    }

    const snap  = await q.get();
    const items = snap.docs.map((d) => ({ id: d.id, ...d.data() }));

    return res.json({ success: true, count: items.length, items });
  } catch (err) {
    return res.status(500).json({ success: false, error: err.message });
  }
});

// ──────────────────────────────────────────────────────────────────────────────

/**
 * GET /api/admin/designs/:id
 * Fetch a single design by its Firestore document ID.
 */
app.get("/api/admin/designs/:id", requireApiKey, async (req, res) => {
  try {
    const snap = await db.collection(COLLECTION).doc(req.params.id).get();
    if (!snap.exists) {
      return res.status(404).json({ success: false, error: "Design not found." });
    }
    return res.json({ success: true, id: snap.id, data: snap.data() });
  } catch (err) {
    return res.status(500).json({ success: false, error: err.message });
  }
});

// ──────────────────────────────────────────────────────────────────────────────

/**
 * DELETE /api/admin/designs/:id
 * Permanently delete a draft from Firestore.
 */
app.delete("/api/admin/designs/:id", requireApiKey, async (req, res) => {
  try {
    const docRef = db.collection(COLLECTION).doc(req.params.id);
    const snap   = await docRef.get();
    if (!snap.exists) {
      return res.status(404).json({ success: false, error: "Design not found." });
    }
    await docRef.delete();
    console.log(`🗑️  [delete] Draft deleted: ${req.params.id}`);
    return res.json({ success: true, id: req.params.id });
  } catch (err) {
    return res.status(500).json({ success: false, error: err.message });
  }
});

// ──────────────────────────────────────────────────────────────────────────────

/**
 * GET /health
 * Health check — no API key required.
 */
app.get("/health", (_req, res) => {
  res.json({
    success:   true,
    message:   "Get Estimates API Server is running.",
    timestamp: new Date().toISOString(),
    endpoints: [
      "POST /api/admin/designs/ingest          ← n8n main endpoint",
      "POST /api/admin/designs/create",
      "POST /api/admin/designs/upload-images",
      "POST /api/admin/designs/publish",
      "GET  /api/admin/designs",
      "GET  /api/admin/designs/:id",
      "DELETE /api/admin/designs/:id",
    ],
  });
});

// ─── Global Error Handler ──────────────────────────────────────────────────────

app.use((err, _req, res, _next) => {
  if (err instanceof multer.MulterError) {
    return res.status(400).json({ success: false, error: `File upload error: ${err.message}` });
  }
  console.error("Unhandled error:", err);
  return res.status(500).json({ success: false, error: err.message || "Internal server error." });
});

// ─── Start Server ─────────────────────────────────────────────────────────────

app.listen(PORT, () => {
  console.log(`\n🚀  Get Estimates API Server  →  http://localhost:${PORT}`);
  console.log(`   Health: http://localhost:${PORT}/health`);
  console.log(`\n📌  n8n Endpoint (use this in your HTTP Request node):`);
  console.log(`   POST http://YOUR_SERVER_IP:${PORT}/api/admin/designs/ingest`);
  console.log(`   Header: x-api-key = ${API_KEY ? "<your key from .env>" : "NOT SET ⚠️"}`);
  console.log(`\n📋  All Endpoints:`);
  console.log(`   POST   /api/admin/designs/ingest`);
  console.log(`   POST   /api/admin/designs/create`);
  console.log(`   POST   /api/admin/designs/upload-images`);
  console.log(`   POST   /api/admin/designs/publish`);
  console.log(`   GET    /api/admin/designs`);
  console.log(`   GET    /api/admin/designs/:id`);
  console.log(`   DELETE /api/admin/designs/:id\n`);
});
