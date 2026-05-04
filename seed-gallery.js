/**
 * Deletes previous seed items and re-seeds inspiration_gallery
 * with niche-relevant images (gates, windows, grills, wardrobes, interiors).
 * Run: node seed-gallery.js
 */

const https = require("https");
const { execSync } = require("child_process");

const PROJECT_ID = "get-estimates-pk";
const COLLECTION = "inspiration_gallery";
const FS_BASE = `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}/databases/(default)/documents`;

// loremflickr serves keyword-matched photos from Flickr — relevant to the search term.
// lock= makes the URL deterministic (same image every time for same seed+keyword).
function img(keywords, lock) {
  return `https://loremflickr.com/600/400/${keywords}?lock=${lock}`;
}

const items = [
  // ── Doors & Gate ──────────────────────────────────────────────
  { title: "Main Gate – Italian Style",      categoryId: "doors_gate", category: "Doors & Gate", subCategoryId: "main_gate",     subCategory: "Main Gate",     tags: ["Doors & Gate", "Main Gate", "Italian", "Modern"],          img: img("iron,gate,ornate",     101) },
  { title: "Main Gate – Spanish Style",      categoryId: "doors_gate", category: "Doors & Gate", subCategoryId: "main_gate",     subCategory: "Main Gate",     tags: ["Doors & Gate", "Main Gate", "Spanish", "Classic"],         img: img("metal,gate,arch",      102) },
  { title: "Main Gate – Victorian Style",    categoryId: "doors_gate", category: "Doors & Gate", subCategoryId: "main_gate",     subCategory: "Main Gate",     tags: ["Doors & Gate", "Main Gate", "Victorian"],                  img: img("iron,gate,victorian",  103) },
  { title: "Main Gate – Straight Style",     categoryId: "doors_gate", category: "Doors & Gate", subCategoryId: "main_gate",     subCategory: "Main Gate",     tags: ["Doors & Gate", "Main Gate", "Straight", "Modern"],         img: img("gate,steel,modern",    104) },
  { title: "Main Gate – Contemporary",       categoryId: "doors_gate", category: "Doors & Gate", subCategoryId: "main_gate",     subCategory: "Main Gate",     tags: ["Doors & Gate", "Main Gate", "Modern"],                     img: img("driveway,gate,modern", 105) },
  { title: "Room Door – Wooden Classic",     categoryId: "doors_gate", category: "Doors & Gate", subCategoryId: "room_door",     subCategory: "Room Door",     tags: ["Doors & Gate", "Room Door", "Wooden", "Classic"],          img: img("wooden,interior,door", 106) },
  { title: "Room Door – Glass Panel",        categoryId: "doors_gate", category: "Doors & Gate", subCategoryId: "room_door",     subCategory: "Room Door",     tags: ["Doors & Gate", "Room Door", "Glass", "Modern"],            img: img("glass,panel,door",     107) },
  { title: "Entrance Door – Modern",         categoryId: "doors_gate", category: "Doors & Gate", subCategoryId: "entrance_door", subCategory: "Entrance Door", tags: ["Doors & Gate", "Entrance Door", "Modern"],                 img: img("front,door,modern",    108) },
  { title: "Entrance Door – Classic",        categoryId: "doors_gate", category: "Doors & Gate", subCategoryId: "entrance_door", subCategory: "Entrance Door", tags: ["Doors & Gate", "Entrance Door", "Classic"],                img: img("entrance,door,classic",109) },
  { title: "Main Gate – Luxury Black",       categoryId: "doors_gate", category: "Doors & Gate", subCategoryId: "main_gate",     subCategory: "Main Gate",     tags: ["Doors & Gate", "Main Gate", "Italian", "Luxury"],          img: img("black,iron,gate",      110) },

  // ── Windows ───────────────────────────────────────────────────
  { title: "UPVC Window – Sliding",          categoryId: "windows", category: "Windows", subCategoryId: "upvc",     subCategory: "UPVC",     tags: ["Windows", "UPVC", "Sliding"],           img: img("white,window,sliding",  201) },
  { title: "UPVC Window – Fixed",            categoryId: "windows", category: "Windows", subCategoryId: "upvc",     subCategory: "UPVC",     tags: ["Windows", "UPVC", "Fixed"],             img: img("upvc,window,fixed",     202) },
  { title: "UPVC Window – Hinged",           categoryId: "windows", category: "Windows", subCategoryId: "upvc",     subCategory: "UPVC",     tags: ["Windows", "UPVC", "Hinged"],            img: img("casement,window,white", 203) },
  { title: "UPVC Window – Double Glazed",    categoryId: "windows", category: "Windows", subCategoryId: "upvc",     subCategory: "UPVC",     tags: ["Windows", "UPVC", "Double Glazed"],     img: img("double,glazed,window",  204) },
  { title: "UPVC Window – Tinted",           categoryId: "windows", category: "Windows", subCategoryId: "upvc",     subCategory: "UPVC",     tags: ["Windows", "UPVC", "Tinted"],            img: img("tinted,glass,window",   205) },
  { title: "Aluminum Window – Sliding",      categoryId: "windows", category: "Windows", subCategoryId: "aluminum", subCategory: "Aluminum", tags: ["Windows", "Aluminum", "Sliding"],       img: img("aluminum,window,modern",206) },
  { title: "Aluminum Window – Fixed",        categoryId: "windows", category: "Windows", subCategoryId: "aluminum", subCategory: "Aluminum", tags: ["Windows", "Aluminum", "Fixed"],         img: img("aluminum,frame,window", 207) },
  { title: "Aluminum Window – Casement",     categoryId: "windows", category: "Windows", subCategoryId: "aluminum", subCategory: "Aluminum", tags: ["Windows", "Aluminum", "Casement"],      img: img("metal,casement,window", 208) },
  { title: "Aluminum Window – Double Glazed",categoryId: "windows", category: "Windows", subCategoryId: "aluminum", subCategory: "Aluminum", tags: ["Windows", "Aluminum", "Double Glazed"], img: img("modern,window,building",209) },
  { title: "Aluminum Window – Modern Black", categoryId: "windows", category: "Windows", subCategoryId: "aluminum", subCategory: "Aluminum", tags: ["Windows", "Aluminum", "Modern"],        img: img("black,aluminum,window", 210) },

  // ── Railings & Grills ─────────────────────────────────────────────
  { title: "Railings & Grills – Italian Elevation",   categoryId: "safety_grills", category: "Railings & Grills", subCategoryId: "front_elevation", subCategory: "Front Elevation", tags: ["Railings & Grills", "Front Elevation", "Italian"],    img: img("window,iron,grill,ornate",   301) },
  { title: "Railings & Grills – Spanish Elevation",   categoryId: "safety_grills", category: "Railings & Grills", subCategoryId: "front_elevation", subCategory: "Front Elevation", tags: ["Railings & Grills", "Front Elevation", "Spanish"],    img: img("window,grille,decorative",   302) },
  { title: "Railings & Grills – Victorian Elevation", categoryId: "safety_grills", category: "Railings & Grills", subCategoryId: "front_elevation", subCategory: "Front Elevation", tags: ["Railings & Grills", "Front Elevation", "Victorian"],  img: img("iron,window,bars,victorian", 303) },
  { title: "Railings & Grills – Straight Elevation",  categoryId: "safety_grills", category: "Railings & Grills", subCategoryId: "front_elevation", subCategory: "Front Elevation", tags: ["Railings & Grills", "Front Elevation", "Straight"],   img: img("steel,window,bars,straight", 304) },
  { title: "Railings & Grills – Classic Style",       categoryId: "safety_grills", category: "Railings & Grills", subCategoryId: "style",           subCategory: "Style",           tags: ["Railings & Grills", "Style", "Classic"],              img: img("iron,grill,classic",         305) },
  { title: "Railings & Grills – Modern Style",        categoryId: "safety_grills", category: "Railings & Grills", subCategoryId: "style",           subCategory: "Style",           tags: ["Railings & Grills", "Style", "Modern"],               img: img("metal,grille,modern",        306) },
  { title: "Railings & Grills – Contemporary Style",  categoryId: "safety_grills", category: "Railings & Grills", subCategoryId: "style",           subCategory: "Style",           tags: ["Railings & Grills", "Style", "Contemporary"],         img: img("security,bar,window",        307) },
  { title: "Railings & Grills – Traditional Style",   categoryId: "safety_grills", category: "Railings & Grills", subCategoryId: "style",           subCategory: "Style",           tags: ["Railings & Grills", "Style", "Traditional"],          img: img("iron,bar,window,traditional",308) },
  { title: "Railings & Grills – Minimalist Style",    categoryId: "safety_grills", category: "Railings & Grills", subCategoryId: "style",           subCategory: "Style",           tags: ["Railings & Grills", "Style", "Minimalist"],           img: img("metal,grill,minimalist",     309) },
  { title: "Railings & Grills – Luxury Elevation",    categoryId: "safety_grills", category: "Railings & Grills", subCategoryId: "front_elevation", subCategory: "Front Elevation", tags: ["Railings & Grills", "Front Elevation", "Luxury"],     img: img("ornate,iron,window,grill",   310) },

  // ── Wardrobe & Panels ─────────────────────────────────────────
  { title: "Aluminum Panel – Modern",         categoryId: "wardrobe_panels", category: "Wardrobe & Panels", subCategoryId: "aluminum_panel",    subCategory: "Aluminum Panel",    tags: ["Wardrobe & Panels", "Aluminum Panel", "Modern"],       img: img("aluminum,panel,modern",       401) },
  { title: "Aluminum Panel – Classic",        categoryId: "wardrobe_panels", category: "Wardrobe & Panels", subCategoryId: "aluminum_panel",    subCategory: "Aluminum Panel",    tags: ["Wardrobe & Panels", "Aluminum Panel", "Classic"],      img: img("metal,panel,wall,interior",   402) },
  { title: "Aluminum Panel – Premium",        categoryId: "wardrobe_panels", category: "Wardrobe & Panels", subCategoryId: "aluminum_panel",    subCategory: "Aluminum Panel",    tags: ["Wardrobe & Panels", "Aluminum Panel", "Premium"],      img: img("aluminium,cladding,wall",     403) },
  { title: "Aluminum Panel – Contemporary",   categoryId: "wardrobe_panels", category: "Wardrobe & Panels", subCategoryId: "aluminum_panel",    subCategory: "Aluminum Panel",    tags: ["Wardrobe & Panels", "Aluminum Panel", "Contemporary"], img: img("composite,panel,facade",      404) },
  { title: "Kitchen Wardrobe – Modern",       categoryId: "wardrobe_panels", category: "Wardrobe & Panels", subCategoryId: "kitchen_wardrobe",  subCategory: "Kitchen Wardrobe",  tags: ["Wardrobe & Panels", "Kitchen Wardrobe", "Modern"],     img: img("kitchen,cabinet,modern",      405) },
  { title: "Kitchen Wardrobe – Classic",      categoryId: "wardrobe_panels", category: "Wardrobe & Panels", subCategoryId: "kitchen_wardrobe",  subCategory: "Kitchen Wardrobe",  tags: ["Wardrobe & Panels", "Kitchen Wardrobe", "Classic"],    img: img("kitchen,cabinet,classic",     406) },
  { title: "Kitchen Wardrobe – Minimalist",   categoryId: "wardrobe_panels", category: "Wardrobe & Panels", subCategoryId: "kitchen_wardrobe",  subCategory: "Kitchen Wardrobe",  tags: ["Wardrobe & Panels", "Kitchen Wardrobe", "Minimalist"], img: img("minimalist,kitchen,white",    407) },
  { title: "Clothing Wardrobe – Sliding",     categoryId: "wardrobe_panels", category: "Wardrobe & Panels", subCategoryId: "clothing_wardrobe", subCategory: "Clothing Wardrobe", tags: ["Wardrobe & Panels", "Clothing Wardrobe", "Sliding"],   img: img("sliding,wardrobe,bedroom",    408) },
  { title: "Clothing Wardrobe – Hinged",      categoryId: "wardrobe_panels", category: "Wardrobe & Panels", subCategoryId: "clothing_wardrobe", subCategory: "Clothing Wardrobe", tags: ["Wardrobe & Panels", "Clothing Wardrobe", "Hinged"],    img: img("built,in,wardrobe,closet",    409) },
  { title: "Clothing Wardrobe – Modern",      categoryId: "wardrobe_panels", category: "Wardrobe & Panels", subCategoryId: "clothing_wardrobe", subCategory: "Clothing Wardrobe", tags: ["Wardrobe & Panels", "Clothing Wardrobe", "Modern"],    img: img("modern,wardrobe,interior",    410) },

  // ── Space Designer ────────────────────────────────────────────
  { title: "Living Room – Modern Design",   categoryId: "space_designer", category: "Space Designer", subCategoryId: "living_room",   subCategory: "Living Room",   tags: ["Space Designer", "Living Room", "Modern"],      img: img("living,room,modern,interior",  501) },
  { title: "Kitchen – Contemporary",        categoryId: "space_designer", category: "Space Designer", subCategoryId: "kitchen",       subCategory: "Kitchen",       tags: ["Space Designer", "Kitchen", "Contemporary"],    img: img("modern,kitchen,design",        502) },
  { title: "Bedroom – Classic",             categoryId: "space_designer", category: "Space Designer", subCategoryId: "bedroom",       subCategory: "Bedroom",       tags: ["Space Designer", "Bedroom", "Classic"],         img: img("bedroom,interior,classic",     503) },
  { title: "Bathroom – Modern",             categoryId: "space_designer", category: "Space Designer", subCategoryId: "bathroom",      subCategory: "Bathroom",      tags: ["Space Designer", "Bathroom", "Modern"],         img: img("bathroom,modern,design",       504) },
  { title: "Drawing Room – Luxury",         categoryId: "space_designer", category: "Space Designer", subCategoryId: "drawing_room",  subCategory: "Drawing Room",  tags: ["Space Designer", "Drawing Room", "Luxury"],     img: img("luxury,living,room,sofa",      505) },
  { title: "Guest Room – Minimalist",       categoryId: "space_designer", category: "Space Designer", subCategoryId: "guest_room",    subCategory: "Guest Room",    tags: ["Space Designer", "Guest Room", "Minimalist"],   img: img("guest,room,minimalist",        506) },
  { title: "Study Room – Modern",           categoryId: "space_designer", category: "Space Designer", subCategoryId: "study_room",    subCategory: "Study Room",    tags: ["Space Designer", "Study Room", "Modern"],       img: img("home,office,study,room",       507) },
  { title: "Dining Room – Classic",         categoryId: "space_designer", category: "Space Designer", subCategoryId: "dining_room",   subCategory: "Dining Room",   tags: ["Space Designer", "Dining Room", "Classic"],     img: img("dining,room,classic,interior", 508) },
  { title: "Master Bedroom – Luxury",       categoryId: "space_designer", category: "Space Designer", subCategoryId: "master_bedroom",subCategory: "Master Bedroom",tags: ["Space Designer", "Master Bedroom", "Luxury"],   img: img("master,bedroom,luxury",        509) },
  { title: "Kids Room – Colorful",          categoryId: "space_designer", category: "Space Designer", subCategoryId: "kids_room",     subCategory: "Kids Room",     tags: ["Space Designer", "Kids Room", "Modern"],        img: img("kids,room,colorful,interior",  510) },
];

function firestoreDoc(item) {
  const now = new Date().toISOString();
  return {
    fields: {
      title:         { stringValue: item.title },
      description:   { stringValue: "" },
      category:      { stringValue: item.category },
      categoryId:    { stringValue: item.categoryId },
      subCategory:   { stringValue: item.subCategory },
      subCategoryId: { stringValue: item.subCategoryId },
      tag:           { stringValue: item.tags[1] ?? item.tags[0] ?? "" },
      tags:          { arrayValue: { values: item.tags.map(t => ({ stringValue: t })) } },
      imageUrl:      { stringValue: item.img },
      storagePath:   { stringValue: "" },
      targetApps:    { arrayValue: { values: [{ stringValue: "homeowner" }] } },
      source:        { stringValue: "seed_script" },
      status:        { stringValue: "active" },
      createdAt:     { timestampValue: now },
      updatedAt:     { timestampValue: now },
    },
  };
}

function request(method, path, body, token) {
  return new Promise((resolve, reject) => {
    const data = body ? JSON.stringify(body) : null;
    const url = new URL(`https://firestore.googleapis.com${path}`);
    const headers = { Authorization: `Bearer ${token}`, "Content-Type": "application/json" };
    if (data) headers["Content-Length"] = Buffer.byteLength(data);
    const req = https.request({ hostname: url.hostname, path: url.pathname + url.search, method, headers }, (res) => {
      let d = ""; res.on("data", c => d += c); res.on("end", () => resolve({ status: res.statusCode, body: d }));
    });
    req.on("error", reject);
    if (data) req.write(data);
    req.end();
  });
}

async function deleteExistingSeeds(token) {
  console.log("Deleting previous seed items...");
  const res = await request("POST",
    `/v1/projects/${PROJECT_ID}/databases/(default)/documents:runQuery`,
    { structuredQuery: { from: [{ collectionId: COLLECTION }], where: { fieldFilter: { field: { fieldPath: "source" }, op: "EQUAL", value: { stringValue: "seed_script" } } }, select: { fields: [{ fieldPath: "__name__" }] } } },
    token
  );

  const rows = JSON.parse(res.body);
  const docNames = rows.filter(r => r.document?.name).map(r => r.document.name);
  console.log(`Found ${docNames.length} old seed items to delete.`);

  for (const name of docNames) {
    const path = name.replace("https://firestore.googleapis.com/v1/", "/v1/");
    const del = await request("DELETE", path.startsWith("/v1/") ? path : `/v1/${name.split("/v1/")[1]}`, null, token);
    if (del.status !== 200) console.warn(`  ⚠ delete ${name} → HTTP ${del.status}`);
  }
  console.log("Old items deleted.\n");
}

async function main() {
  let token;
  try {
    token = execSync("gcloud auth print-access-token", { encoding: "utf8" }).trim();
  } catch {
    console.error("❌ gcloud not authenticated. Run: gcloud auth login");
    process.exit(1);
  }

  await deleteExistingSeeds(token);

  console.log(`Seeding ${items.length} niche-relevant items...`);
  let ok = 0, fail = 0;

  for (const item of items) {
    const res = await request("POST",
      `/v1/projects/${PROJECT_ID}/databases/(default)/documents/${COLLECTION}`,
      firestoreDoc(item), token
    );
    if (res.status === 200) {
      ok++;
      process.stdout.write(`✓ ${item.title}\n`);
    } else {
      fail++;
      const err = JSON.parse(res.body)?.error?.message ?? res.body;
      process.stdout.write(`✗ ${item.title} — HTTP ${res.status}: ${err}\n`);
    }
    await new Promise(r => setTimeout(r, 100));
  }

  console.log(`\nDone: ${ok} added, ${fail} failed.`);
}

main().catch(e => { console.error(e); process.exit(1); });
