import {
  addDoc,
  arrayRemove,
  arrayUnion,
  collection,
  deleteDoc,
  deleteField,
  getCountFromServer,
  getDoc,
  getDocs,
  limit,
  onSnapshot,
  orderBy,
  query,
  runTransaction,
  serverTimestamp,
  setDoc,
  startAfter,
  updateDoc,
  writeBatch,
  doc,
  documentId,
  where,
} from "firebase/firestore";
import { deleteObject, getDownloadURL, listAll, ref, uploadBytes, uploadBytesResumable } from "firebase/storage";
import { deleteApp, initializeApp } from "firebase/app";
import { createUserWithEmailAndPassword, getAuth, signOut, onAuthStateChanged } from "firebase/auth";
import { auth, db, storage, functions, resolvedFirebaseConfig } from "./config";
import { httpsCallable } from "firebase/functions";
import { prepareProductImageFileForUpload } from "../utils/categoryImageUpload.js";
import { collectAllFirestorePages } from "../utils/firestorePagination.js";
import { computeWindowsBudgetPkrFromBidData } from "./windowBidBudget.js";
import {
  MATERIAL_PRICING_V2_VERSION,
  DEFAULT_GEORGIAN_BAR_PRICE_PER_SQFT,
  defaultAluminumColorAddonRowsV2,
  defaultAluminumSectionPricesV2,
  defaultGeorgianBarRateRowsV2,
  defaultGlassRateRowsV2,
  mergeMaterialPricingLines,
  SIMPLE_CATEGORY_PRICING_LINES,
} from "./materialPricingV2.js";
import {
  DEFAULT_ARCHITECTURE_PLOT_SUBCATEGORIES,
  DEFAULT_CEILING_ROOM_SUBCATEGORIES,
  DEFAULT_SPACE_DESIGNER_ROOM_SUBCATEGORIES,
} from "../data/defaultSpaceCeilingRoomSubs.js";
import {
  buildMagCatalogRows,
  buildMagCategoryCoverage,
  isMagCatalogRowActive,
  magCategoryLabelForRow,
} from "../utils/magDashboard.js";
import {
  canonicalizeHomeownerCatalogMetadata,
  homeownerCanonicalStorageFields,
  homeownerCanonicalCategoryTag,
  homeownerPromotedCategoryForRow,
  withHomeownerCategoryContractTags,
} from "../data/homeownerPromotedCategories.js";

/** Enable with `VITE_DEBUG_UPLOAD=true` or in development builds (`import.meta.env.DEV`). */
const UPLOAD_DEBUG_ENABLED =
  (typeof import.meta !== "undefined" && Boolean(import.meta.env?.DEV)) ||
  (typeof import.meta !== "undefined" &&
    String(import.meta.env?.VITE_DEBUG_UPLOAD ?? "").toLowerCase() === "true");

function uploadDebug(...args) {
  if (!UPLOAD_DEBUG_ENABLED) return;
  console.warn("[UPLOAD_DEBUG]", ...args);
}

function escapeDescriptionHtml(text) {
  return String(text ?? "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

function plainTextToDescriptionHtml(text) {
  const value = String(text ?? "").trim();
  if (!value) return "";
  if (/<\/?(?:h|h[1-6]|p|br|strong|b|em|i|u|ul|ol|li)\b[^>]*>/i.test(value)) {
    return value.replace(/<\/?h>/gi, (tag) => (tag.startsWith("</") ? "</h4>" : "<h4>"));
  }
  return value
    .split(/\n{2,}/)
    .map((part) => part.trim())
    .filter(Boolean)
    .map((part) => `<p>${escapeDescriptionHtml(part).replace(/\n/g, "<br>")}</p>`)
    .join("");
}

function normalizeDescriptionHtml(html, text) {
  const sourceHtml = String(html ?? "").trim();
  return sourceHtml || plainTextToDescriptionHtml(text);
}

const APP_CONFIG_COLLECTION = "app_config";
const TAXONOMY_DOCS = {
  homeowner: "home_owner_categories",
  fabricator: "fabricator_categories",
};

const TAG_SCOPE_BY_MAIN_CATEGORY = {
  doors_gate: [],
  windows: ["windowEstimate"],
  railings_grills: [],
  wardrobe_panels: ["wardrobePanels"],
  space_designer: [],
  architecture: [],
};

// Front-elevation and Style tag groups were removed to reduce upload click depth.
// Doors & Gates and Railings & Grills now upload directly without those steps.
const HOMEOWNER_TAG_SCOPES = [
  { scopePath: ["windowEstimate", "upvc"], label: "Windows (UPVC)" },
  { scopePath: ["windowEstimate", "aluminum"], label: "Windows (Aluminum)" },
  { scopePath: ["wardrobePanels", "subCategories"], label: "Wardrobe & Panels · Sub categories" },
  { scopePath: ["wardrobePanels", "styles"], label: "Wardrobe & Panels · Styles" },
];

const PROJECT_OWNER_UID = "s2agUHKHhqgYRK8RVCRP60Axqvk2";
const FABRICATORS_COLLECTION = "fabricators";
const MATERIAL_PRICING_DOC_ID = "material_pricing";
let authReadyUid = "";
let authReadyPromise = null;

export async function waitForCurrentAuthUser(timeoutMs = 5000) {
  const currentUid = auth.currentUser?.uid ?? "";
  if (currentUid && authReadyUid === currentUid) return auth.currentUser;
  if (authReadyPromise && authReadyUid === currentUid) return authReadyPromise;

  authReadyPromise = (async () => {
    const user = auth.currentUser ?? await new Promise((resolve, reject) => {
      const timer = setTimeout(() => {
        unsubscribe();
        reject(new Error("Please sign in again before loading this data."));
      }, timeoutMs);
      const unsubscribe = onAuthStateChanged(auth, (currentUser) => {
        if (!currentUser) return;
        clearTimeout(timer);
        unsubscribe();
        resolve(currentUser);
      });
    });
    await user.getIdToken(true);
    authReadyUid = user.uid;
    return user;
  })();

  try {
    return await authReadyPromise;
  } finally {
    authReadyPromise = null;
  }
}

function defaultAluminumRates() {
  return {
    chawla: { single: { "0.9mm": 775, "1.2mm": 800, "1.6mm": 850, "2.0mm": 900 }, double: { "1.6mm": 1700, "2.0mm": 1820 } },
    prime: { single: { "0.9mm": 775, "1.2mm": 800, "1.6mm": 850, "2.0mm": 900 }, double: { "1.6mm": 1700, "2.0mm": 1820 } },
    pak_alco: { single: { "0.9mm": 750, "1.2mm": 775, "1.6mm": 820, "2.0mm": 875 }, double: { "1.6mm": 1600, "2.0mm": 1750 } },
    alcon: { single: { "0.9mm": 720, "1.2mm": 750, "1.6mm": 790, "2.0mm": 850 }, double: { "1.6mm": 1550, "2.0mm": 1650 } },
    metallife: { single: { "0.9mm": 720, "1.2mm": 750, "1.6mm": 790, "2.0mm": 850 }, double: { "1.6mm": 1550, "2.0mm": 1650 } },
    metallex: { single: { "0.9mm": 720, "1.2mm": 750, "1.6mm": 790, "2.0mm": 850 }, double: { "1.6mm": 1550, "2.0mm": 1650 } },
    premium: { single: { "0.9mm": 720, "1.2mm": 750, "1.6mm": 790, "2.0mm": 850 }, double: { "1.6mm": 1550, "2.0mm": 1650 } },
    pak_altech: { single: { "0.9mm": 720, "1.2mm": 750, "1.6mm": 790, "2.0mm": 850 }, double: { "1.6mm": 1550, "2.0mm": 1650 } },
  };
}

function defaultAluminumColorAddons() {
  return {
    wooden: { single: 200, double: 300 },
    texture: { single: 200, double: 300 },
    anodizing: { single: 200, double: 300 },
    wardrobe_black_anodize_panel: { single: 200, double: 200 },
    wardrobe_rose_gold_anodize_panel: { single: 220, double: 220 },
    wardrobe_golden_anodize_panel: { single: 220, double: 220 },
  };
}

function defaultGlassPricing() {
  return {
    clear: {
      nonTampered: {
        single: { "6mm": 245, "8mm": 420 },
        double: { "6_6_8sp_aluminum": 610, "6_6_10sp_upvc": 650, "6_8_10sp_upvc": 815 },
      },
      tampered: {
        single: { "6mm": 345, "8mm": 570 },
        double: { "6_6_8sp_aluminum": 750, "6_6_10sp_upvc": 800, "6_8_10sp_upvc": 1065 },
      },
    },
    colorAddons: {
      "6mm": {
        nonTampered: {
          brown: 75,
          green: 75,
          blue: 75,
          grey: 145,
          mercury_brown: 175,
          mercury_green: 175,
          mercury_blue: 175,
          mercury_grey: 230,
        },
        tampered: {
          brown: 175,
          green: 175,
          blue: 175,
          grey: 245,
          mercury_brown: 275,
          mercury_green: 275,
          mercury_blue: 275,
          mercury_grey: 230,
        },
      },
      "8mm": {
        nonTampered: { brown: 510, green: 510, blue: 630, grey: 630 },
        tampered: { brown: 660, green: 660, blue: 780, grey: 780 },
      },
    },
  };
}

function defaultUpvcPricing() {
  const upvcProfileRows = (rows) => ({
    "60mm": { sliding: rows[0][0], hinged: rows[0][1], fixed: rows[0][2] },
    "70mm": { sliding: rows[1][0], hinged: rows[1][1], fixed: rows[1][2] },
    "80mm": { sliding: rows[2][0], hinged: rows[2][1], fixed: rows[2][2] },
  });
  return {
    belgium_deceuninck: {
      single: upvcProfileRows([
        [2155, 2555, 1655],
        [2355, 2755, 1855],
        [2655, 3055, 2155],
      ]),
      double: upvcProfileRows([
        [3200, 3700, 2700],
        [3700, 4000, 3000],
        [4200, 4500, 3700],
      ]),
    },
    germany_veka: {
      single: upvcProfileRows([
        [1955, 2355, 1455],
        [2155, 2555, 1655],
        [2455, 2855, 1955],
      ]),
      double: upvcProfileRows([
        [3000, 3500, 2500],
        [3300, 3800, 2800],
        [4000, 4300, 3500],
      ]),
    },
    turkey_wintech: {
      single: upvcProfileRows([
        [1755, 2155, 1255],
        [1955, 2355, 1455],
        [2255, 2655, 1755],
      ]),
      double: upvcProfileRows([
        [2800, 3300, 2300],
        [3100, 3600, 2600],
        [3800, 4100, 3300],
      ]),
    },
    china: {
      single: upvcProfileRows([
        [1555, 1955, 1055],
        [1755, 2155, 1255],
        [2055, 2455, 1555],
      ]),
      double: upvcProfileRows([
        [2600, 3100, 2100],
        [2900, 3400, 2400],
        [3600, 3900, 3100],
      ]),
    },
    pakistan: {
      single: upvcProfileRows([
        [1355, 1755, 955],
        [1555, 1955, 1055],
        [1855, 2255, 1355],
      ]),
      double: upvcProfileRows([
        [2400, 2900, 1900],
        [2700, 3400, 2200],
        [3400, 3700, 2900],
      ]),
    },
  };
}

function defaultAluminumPanelHandleProfiles() {
  return {
    round_collar: { local: 600, imported: 650 },
    straight_collar: { local: 650, imported: 700 },
    straight_collar_lines: { local: 700, imported: 750 },
    straight_collar_grains: { local: 0, imported: 800 },
  };
}

function normalizePakPhone(raw) {
  const digits = String(raw ?? "").replace(/[^\d]/g, "");
  if (!digits) return "";
  if (digits.startsWith("92")) return `+${digits}`;
  if (digits.startsWith("0")) return `+92${digits.slice(1)}`;
  if (digits.length === 10) return `+92${digits}`;
  return raw;
}


async function uploadFabricatorLicense({ file, fabricatorId }) {
  if (!file) throw new Error("Missing license file.");
  const okTypes = new Set(["image/jpeg", "image/png"]);
  if (file.type && !okTypes.has(file.type)) {
    throw new Error("License must be JPG or PNG.");
  }
  const maxBytes = 5 * 1024 * 1024;
  if (file.size > maxBytes) {
    throw new Error("License file must be 5MB or smaller.");
  }
  const safeName = String(file.name ?? "license").replace(/[^\w.-]+/g, "_");
  const path = `fabricators/licenses/${fabricatorId}/${Date.now()}-${safeName}`;
  const { url } = await uploadFileToStorage({ file, path, timeoutMs: 120000 });
  return { url, storagePath: path };
}

export async function listFabricators(maxItems = 500) {
  const cap = Math.min(Math.max(1, maxItems), 500);
  let snapshot;
  try {
    snapshot = await getDocs(
      query(collection(db, FABRICATORS_COLLECTION), orderBy("createdAt", "desc"), limit(cap)),
    );
  } catch {
    snapshot = await getDocs(query(collection(db, FABRICATORS_COLLECTION), limit(cap)));
  }
  return snapshot.docs.map((d) => {
    const data = d.data() ?? {};
    return {
      id: d.id,
      businessName: data.businessName ?? data.companyName ?? "",
      companyPersonName: data.companyPersonName ?? data.ownerName ?? "",
      ntnNumber: data.ntnNumber ?? "",
      contactPersonName: data.contactPersonName ?? "",
      contactPersonMobileNumber: data.contactPersonMobileNumber ?? data.phone ?? "",
      businessLocation: data.businessLocation ?? data.businessAddress ?? "",
      licenseUrl:
        (Array.isArray(data.legalDocumentUrls) ? data.legalDocumentUrls[0] : "") ??
        data.licenseUrl ??
        "",
      kycStatus: data.kycStatus ?? "Pending",
      createdAt: data.createdAt ?? null,
      updatedAt: data.updatedAt ?? null,
    };
  });
}

export async function createFabricator({
  companyName,
  companyPersonName,
  ntnNumber,
  contactPersonName,
  contactPersonMobileNumber,
  businessLocation,
  licenseFile,
}) {
  const businessName = String(companyName ?? "").trim();
  const companyPerson = String(companyPersonName ?? "").trim();
  const ntn = String(ntnNumber ?? "").trim();
  const contactName = String(contactPersonName ?? "").trim();
  const phone = normalizePakPhone(contactPersonMobileNumber);
  const location = String(businessLocation ?? "").trim();

  if (!businessName) throw new Error("Company Name is required.");
  if (!companyPerson) throw new Error("Company Person Name is required.");
  if (!ntn) throw new Error("NTN Number is required.");
  if (!contactName) throw new Error("Contact Person Name is required.");
  if (!phone) throw new Error("Contact Person Mobile Number is required.");
  if (!location) throw new Error("Business Location is required.");
  if (!licenseFile) throw new Error("Company License is required.");

  const basePayload = {
    businessName,
    companyName: businessName,
    ownerName: companyPerson,
    companyPersonName: companyPerson,
    ntnNumber: ntn,
    contactPersonName: contactName,
    phone,
    contactPersonMobileNumber: phone,
    businessAddress: location,
    businessLocation: location,
    legalDocumentUrls: [],
    kycStatus: "Pending",
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    source: "admin_panel",
  };

  const refDoc = await addDoc(collection(db, FABRICATORS_COLLECTION), basePayload);
  const { url, storagePath } = await uploadFabricatorLicense({
    file: licenseFile,
    fabricatorId: refDoc.id,
  });
  await updateDoc(doc(db, FABRICATORS_COLLECTION, refDoc.id), {
    legalDocumentUrls: [url],
    legalDocuments: [
      {
        url,
        storagePath,
        fileName: licenseFile.name ?? "",
        contentType: licenseFile.type ?? "",
        size: licenseFile.size ?? 0,
      },
    ],
    updatedAt: serverTimestamp(),
  });
  return refDoc.id;
}

export async function seedFabricators(count = 20) {
  const cap = Math.min(Math.max(1, count), 50);
  const firstNames = [
    "Ali",
    "Ahmad",
    "Hassan",
    "Usman",
    "Bilal",
    "Faisal",
    "Imran",
    "Saad",
    "Adeel",
    "Zain",
    "Ahsan",
    "Hamza",
    "Farhan",
    "Rizwan",
    "Kashif",
    "Asad",
    "Shahid",
    "Noman",
    "Owais",
    "Salman",
  ];
  const lastNames = [
    "Khan",
    "Malik",
    "Sheikh",
    "Butt",
    "Rana",
    "Chaudhry",
    "Qureshi",
    "Javed",
    "Nawaz",
    "Akram",
  ];
  const areas = [
    "Gulberg III, Lahore",
    "Johar Town, Lahore",
    "Model Town, Lahore",
    "DHA Phase 5, Lahore",
    "Wapda Town, Lahore",
    "Bahria Town, Lahore",
    "Garden Town, Lahore",
    "Iqbal Town, Lahore",
    "Faisal Town, Lahore",
    "Sabzazar, Lahore",
  ];
  const companyPrefixes = ["Lahore", "Punjab", "Pak", "Prime", "Royal", "City", "Elite", "Green", "Modern", "Metro"];
  const companySuffixes = ["Aluminium Works", "Glass House", "Fabrication", "Steel & Glass", "UPVC Solutions", "Windows & Doors"];

  const tasks = [];
  for (let i = 0; i < cap; i++) {
    const fn = firstNames[i % firstNames.length];
    const ln = lastNames[(i * 3) % lastNames.length];
    const owner = `${fn} ${ln}`;
    const biz = `${companyPrefixes[(i * 2) % companyPrefixes.length]} ${companySuffixes[i % companySuffixes.length]}`;
    const ntn = `${(1000000 + i * 7919) % 9999999}`.padStart(7, "0");
    const phone = `+9230${(10000000 + i * 91337) % 10000000}`.padStart(12, "+9230");
    const address = `${(12 + i) % 99 + 1} ${areas[i % areas.length]}`;
    tasks.push(
      addDoc(collection(db, FABRICATORS_COLLECTION), {
        businessName: biz,
        companyName: biz,
        ownerName: owner,
        companyPersonName: owner,
        ntnNumber: ntn,
        contactPersonName: owner,
        phone,
        contactPersonMobileNumber: phone,
        businessAddress: address,
        businessLocation: address,
        legalDocumentUrls: [],
        kycStatus: "Pending",
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
        source: "seed_admin_panel",
      }),
    );
  }
  await Promise.all(tasks);
  return cap;
}

function getNodeAtPath(source, pathParts) {
  let cursor = source;
  for (const key of pathParts) {
    if (!cursor || typeof cursor !== "object") {
      return null;
    }
    cursor = cursor[key];
  }
  return cursor ?? null;
}

function collectStringValues(node, seen = new Set()) {
  if (typeof node === "string") {
    const value = node.trim();
    if (value) {
      seen.add(value);
    }
    return [...seen];
  }

  if (Array.isArray(node)) {
    node.forEach((item) => collectStringValues(item, seen));
    return [...seen];
  }

  if (node && typeof node === "object") {
    Object.values(node).forEach((value) => collectStringValues(value, seen));
    return [...seen];
  }

  return [...seen];
}

function mapCategoryConfig(config) {
  const mainCategories = Array.isArray(config?.mainCategories)
    ? config.mainCategories.map((item) => ({
        id: item?.id ?? "",
        label: item?.label ?? item?.id ?? "Unknown",
      }))
    : [];

  const rawSubCategories = config?.subCategories ?? {};
  const subCategoriesByMain = {};
  Object.entries(rawSubCategories).forEach(([mainCategoryId, items]) => {
    if (!Array.isArray(items)) {
      return;
    }
    subCategoriesByMain[mainCategoryId] = items.map((item) => ({
      id: item?.id ?? "",
      label: item?.label ?? item?.id ?? "Unknown",
      flowKind: item?.flowKind ?? "",
      flowLabel: item?.flowLabel ?? "",
      imageUrl: item?.imageUrl ?? "",
      storagePath: item?.storagePath ?? "",
      iconSvg: typeof item?.iconSvg === "string" ? item.iconSvg : "",
      iconColor: typeof item?.iconColor === "string" ? item.iconColor : "",
    }));
  });

  if (
    (!subCategoriesByMain.railings_grills ||
      subCategoriesByMain.railings_grills.length === 0) &&
    Array.isArray(subCategoriesByMain.safety_grills) &&
    subCategoriesByMain.safety_grills.length > 0
  ) {
    subCategoriesByMain.railings_grills = subCategoriesByMain.safety_grills;
  }

  // Align with Flutter `HomeOwnerCategoryMap.railingsGrillsSubCategories` /
  // homeowner `railingsGrillsLine` + tag `railings_line:*`. Firestore taxonomy
  // often omits explicit railings_hub rows — inject defaults whenever either
  // sub line is missing so admin (e.g. inspiration gallery filters) matches the app.
  const rgDefaultIds = ["railings", "safety_grills"];
  const rgDefaultLabels = { railings: "Railings", safety_grills: "Safety Grills" };
  const rgEmptyPreset = () => ({
    flowKind: "",
    flowLabel: "",
    imageUrl: "",
    storagePath: "",
    iconSvg: "",
    iconColor: "",
  });
  let rgSubs = Array.isArray(subCategoriesByMain.railings_grills)
    ? subCategoriesByMain.railings_grills.filter((item) => String(item?.id ?? "").trim())
    : [];
  const rgNeedsDefaults =
    rgSubs.length === 0 ||
    !rgSubs.some((s) => String(s?.id ?? "") === "railings") ||
    !rgSubs.some((s) => String(s?.id ?? "") === "safety_grills");
  if (rgNeedsDefaults) {
    const byId = new Map(rgSubs.map((item) => [String(item.id), item]));
    for (const id of rgDefaultIds) {
      if (!byId.has(id)) {
        byId.set(id, {
          id,
          label: rgDefaultLabels[id],
          ...rgEmptyPreset(),
        });
      } else {
        const cur = byId.get(id);
        byId.set(id, {
          ...cur,
          id,
          label: String(cur.label ?? "").trim() || rgDefaultLabels[id],
          flowKind: cur.flowKind ?? "",
          flowLabel: cur.flowLabel ?? "",
          imageUrl: cur.imageUrl ?? "",
          storagePath: cur.storagePath ?? "",
          iconSvg: cur.iconSvg ?? "",
          iconColor: cur.iconColor ?? "",
        });
      }
    }
    subCategoriesByMain.railings_grills = rgDefaultIds.map((id) => byId.get(id)).filter(Boolean);
  }

  // Same 12 room types as Flutter `HomeOwnerCategoryMap.ceilingsSubCategories` /
  // admin Space Designer "Room" grid. Inject when Firestore omits rows so
  // inspiration gallery sub-filters match the app (`ceiling_room:*`, `space_room:*`).
  function mergeDefaultRoomSubsByMain(mainKey, defaults) {
    const existing = Array.isArray(subCategoriesByMain[mainKey])
      ? subCategoriesByMain[mainKey].filter((item) => String(item?.id ?? "").trim())
      : [];
    const defaultIdSet = new Set(defaults.map((d) => String(d.id)));
    const byId = new Map(existing.map((item) => [String(item.id), item]));
    const emptyPreset = () => ({
      imageUrl: "",
      storagePath: "",
      iconSvg: "",
      iconColor: "",
    });

    for (const def of defaults) {
      const id = String(def.id);
      const cur = byId.get(id);
      if (!cur) {
        byId.set(id, {
          id,
          label: def.label,
          flowKind: def.flowKind ?? "",
          flowLabel: def.flowLabel ?? "",
          ...emptyPreset(),
        });
      } else {
        byId.set(id, {
          ...cur,
          id,
          label: String(cur.label ?? "").trim() || def.label,
          flowKind: String(cur.flowKind ?? "").trim() || (def.flowKind ?? ""),
          flowLabel: String(cur.flowLabel ?? "").trim() || (def.flowLabel ?? ""),
          imageUrl: cur.imageUrl ?? "",
          storagePath: cur.storagePath ?? "",
          iconSvg: cur.iconSvg ?? "",
          iconColor: cur.iconColor ?? "",
        });
      }
    }

    const mergedDefaults = defaults.map((d) => byId.get(String(d.id))).filter(Boolean);
    const extras = existing.filter((item) => !defaultIdSet.has(String(item.id)));
    subCategoriesByMain[mainKey] = [...mergedDefaults, ...extras];
  }

  mergeDefaultRoomSubsByMain("ceilings", DEFAULT_CEILING_ROOM_SUBCATEGORIES);
  mergeDefaultRoomSubsByMain("space_designer", DEFAULT_SPACE_DESIGNER_ROOM_SUBCATEGORIES);
  mergeDefaultRoomSubsByMain("architecture", DEFAULT_ARCHITECTURE_PLOT_SUBCATEGORIES);

  const inspirationTags = config?.inspiration_gallery_tags ?? {};
  const tagsByMainCategory = {};
  Object.entries(TAG_SCOPE_BY_MAIN_CATEGORY).forEach(([mainCategoryId, scopes]) => {
    const collected = new Set();
    scopes.forEach((scopeRoot) => {
      const scopeNode = getNodeAtPath(inspirationTags, [scopeRoot]);
      collectStringValues(scopeNode).forEach((tag) => collected.add(tag));
    });
    tagsByMainCategory[mainCategoryId] = [...collected];
  });

  // Space Designer: room labels (and admin-defined rooms) are the tag vocabulary for gallery uploads.
  const spaceDesignerSubs = subCategoriesByMain.space_designer ?? [];
  const spaceRoomTags = new Set(tagsByMainCategory.space_designer ?? []);
  spaceDesignerSubs.forEach((room) => {
    const rid = room?.id ?? "";
    if (!rid || rid === "space_designer") return;
    const label = String(room?.label ?? "").trim();
    if (label) spaceRoomTags.add(label);
  });
  tagsByMainCategory.space_designer = [...spaceRoomTags];

  const architectureSubs = subCategoriesByMain.architecture ?? [];
  const architectureTags = new Set(tagsByMainCategory.architecture ?? []);
  architectureSubs.forEach((row) => {
    const label = String(row?.label ?? "").trim();
    if (label) architectureTags.add(label.toLowerCase());
    const id = String(row?.id ?? "").trim();
    if (id) architectureTags.add(`exterior_plot:${id}`);
  });
  tagsByMainCategory.architecture = [...architectureTags];

  const mainOut = (() => {
    const list = mainCategories.filter((m) => String(m?.id ?? "").trim());
    const has = (id) => list.some((m) => m.id === id);
    const insertBefore = (row, beforeId) => {
      if (has(row.id)) return;
      const idx = list.findIndex((m) => m.id === beforeId);
      if (idx >= 0) {
        list.splice(idx, 0, row);
      } else {
        list.push(row);
      }
    };
    const appendAfter = (row, afterId) => {
      if (has(row.id)) return;
      const idx = list.findIndex((m) => m.id === afterId);
      if (idx >= 0) {
        list.splice(idx + 1, 0, row);
      } else {
        list.push(row);
      }
    };

    insertBefore({ id: "space_designer", label: "Space Designer" }, "ceilings");
    appendAfter({ id: "ceilings", label: "Ceilings" }, "space_designer");
    appendAfter({ id: "architecture", label: "Architecture" }, "ceilings");
    return list;
  })();

  return {
    mainCategories: mainOut,
    subCategoriesByMain,
    tagsByMainCategory,
  };
}

async function getCategoryConfig(docId) {
  const snapshot = await getDoc(doc(db, APP_CONFIG_COLLECTION, docId));
  if (!snapshot.exists()) {
    return null;
  }
  return snapshot.data();
}

async function getAppConfigDocRef(docId) {
  return doc(db, APP_CONFIG_COLLECTION, docId);
}

function slugifyId(input) {
  return String(input ?? "")
    .trim()
    .toLowerCase()
    .replace(/&/g, "and")
    .replace(/[^a-z0-9]+/g, "_")
    .replace(/^_+|_+$/g, "")
    .slice(0, 42);
}

/**
 * Loads a File/Blob into memory so Storage resumable tasks see a stable size (some browsers leave
 * `snapshot.totalBytes` at 0 for raw File handles, which keeps UI progress at 0%).
 */
async function blobToUint8ArrayForStorage(blob) {
  if (blob instanceof Uint8Array) return blob;
  if (blob instanceof ArrayBuffer) return new Uint8Array(blob);
  if (!(blob instanceof Blob)) return blob;
  const ab = await blob.arrayBuffer();
  return new Uint8Array(ab);
}

/** File extension for product/gallery Storage paths from name or compressed blob MIME. */
function storageExtensionForImage(file, blob) {
  const name = String(file?.name ?? "").toLowerCase();
  const fromName = name.match(/\.(jpe?g|png|webp|gif)$/);
  if (fromName) return fromName[0];
  const t = String(blob?.type ?? "").toLowerCase();
  if (t.includes("png")) return ".png";
  if (t.includes("webp")) return ".webp";
  if (t.includes("gif")) return ".gif";
  return ".jpg";
}

/** True when Storage upload was cancelled/aborted (suppress user-facing toasts). */
export function isStorageOrAbortCancelledError(err) {
  if (typeof err === "string") {
    const msg = err;
    return (
      msg === "AbortError" || /canceled|cancelled|aborted|upload aborted/i.test(String(msg ?? ""))
    );
  }
  if (err == null || typeof err !== "object") return false;
  const name = String(err.name ?? "");
  const code = String(err.code ?? "");
  const msg = String(err.message ?? "");
  return (
    name === "AbortError" ||
    msg === "AbortError" ||
    code === "storage/canceled" ||
    /canceled|cancelled|aborted|upload aborted/i.test(msg)
  );
}

function withTimeout(promise, timeoutMs, message) {
  const ms = Number(timeoutMs);
  if (!Number.isFinite(ms) || ms <= 0) return promise;
  return Promise.race([
    promise,
    new Promise((_, reject) => {
      const id = setTimeout(() => {
        clearTimeout(id);
        reject(new Error(message || "Operation timed out."));
      }, ms);
    }),
  ]);
}

/**
 * Blob metadata aligned with Firebase Storage web uploads: MIME type + CDN cache headers on the object.
 *
 * @see https://firebase.google.com/docs/storage/web/upload-files
 * @param {string | undefined | null} contentType
 */
function buildStorageObjectMetadata(contentType) {
  const mime = String(contentType ?? "").trim() || "application/octet-stream";
  return {
    contentType: mime,
    /** Long cache is safe for versioned paths (new object per upload). */
    cacheControl: "public, max-age=31536000, immutable",
  };
}

const PUBLIC_STORAGE_BUCKET =
  String(resolvedFirebaseConfig?.storageBucket ?? "get-estimates-pk.firebasestorage.app").trim();
const GALLERY_THUMBNAIL_SUFFIX = "_400x400.webp";
const GALLERY_PREVIEW_SUFFIX = "_960x640.webp";

function galleryDerivativeStoragePath(storagePath, suffix) {
  const original = String(storagePath ?? "").trim();
  const slash = original.lastIndexOf("/");
  if (slash < 0 || original.includes("/thumbnails/")) return "";
  const directory = original.slice(0, slash);
  const filename = original.slice(slash + 1);
  const dot = filename.lastIndexOf(".");
  const stem = dot > 0 ? filename.slice(0, dot) : filename;
  return directory && stem
    ? `${directory}/thumbnails/${stem}${suffix}`
    : "";
}

function publicStorageObjectUrl(storagePath) {
  const path = String(storagePath ?? "").trim();
  if (!PUBLIC_STORAGE_BUCKET || !path) return "";
  return `https://storage.googleapis.com/${PUBLIC_STORAGE_BUCKET}/${encodeURI(path)}`;
}

function mediaDerivativeFields(slideOrPath, originalUrl = "") {
  const storagePath = String(
    typeof slideOrPath === "string" ? slideOrPath : slideOrPath?.storagePath ?? "",
  ).trim();
  const thumbnailStoragePath = galleryDerivativeStoragePath(
    storagePath,
    GALLERY_THUMBNAIL_SUFFIX,
  );
  const previewStoragePath = galleryDerivativeStoragePath(
    storagePath,
    GALLERY_PREVIEW_SUFFIX,
  );
  const thumbnailUrl = publicStorageObjectUrl(thumbnailStoragePath);
  const previewImageUrl = publicStorageObjectUrl(previewStoragePath);
  const source = typeof slideOrPath === "object" && slideOrPath ? slideOrPath : {};
  return {
    originalStoragePath: storagePath,
    thumbnailStoragePath,
    previewStoragePath,
    thumbnailUrl,
    previewImageUrl,
    originalImageUrl: String(originalUrl ?? "").trim(),
    contentVersion: storagePath,
    originalMimeType: String(source.type ?? "").trim(),
    originalByteSize: Number(source.size ?? 0) || 0,
    thumbnailMimeType: "image/webp",
    thumbnailByteSize: 0,
    previewMimeType: "image/webp",
    previewByteSize: 0,
    thumbnailWidth: thumbnailStoragePath ? 400 : 0,
    thumbnailHeight: thumbnailStoragePath ? 400 : 0,
    previewWidth: previewStoragePath ? 960 : 0,
    previewHeight: previewStoragePath ? 640 : 0,
  };
}

function mediaDerivativeFieldsForImageUrl(images, originalUrl) {
  const target = String(originalUrl ?? "").trim();
  const slides = Array.isArray(images) ? images : [];
  const slide = slides.find((candidate) => {
    if (!candidate || typeof candidate !== "object") return false;
    const value = String(
      candidate.url ?? candidate.imageUrl ?? candidate.downloadUrl ?? candidate.imageCode ?? "",
    ).trim();
    return value && value === target;
  });
  return mediaDerivativeFields(slide, target);
}

/** Admin caps product photos at 2 MiB; single-request uploads are faster than resumable for this size range. */
const PRODUCT_IMAGE_SIMPLE_UPLOAD_MAX_BYTES = Math.ceil(2.35 * 1024 * 1024);

/**
 * Firebase Storage resumable upload with 0–100 progress and a wall-clock timeout (cancel on expiry).
 *
 * Uses `uploadBytesResumable` (chunked) so timeouts call `uploadTask.cancel()` and progress updates are reliable.
 */
function uploadBytesResumableWithProgress(
  storageRef,
  data,
  { contentType, timeoutMs, onProgress, signal, debugStoragePath = "" },
) {
  const byteLengthHint =
    data && typeof data === "object" && typeof data.byteLength === "number" ? data.byteLength : 0;
  const pathLabel = String(debugStoragePath || (storageRef.fullPath ?? ""));
  uploadDebug("resumable start", { path: pathLabel, bytes: byteLengthHint });

  const uploadTask = uploadBytesResumable(storageRef, data, buildStorageObjectMetadata(contentType));

  /** Avoid logging every snapshot (can be noisy during dev uploads). */
  let lastPctLogged = -1;

  return new Promise((resolve, reject) => {
    let settled = false;
    const finalizeReject = (err) => {
      if (settled) return;
      settled = true;
      reject(err);
    };
    const finalizeResolve = (val) => {
      if (settled) return;
      settled = true;
      resolve(val);
    };

    const ms = Number(timeoutMs);
    const useTimer = Number.isFinite(ms) && ms > 0;
    const timer = useTimer
      ? setTimeout(() => {
          uploadDebug("timeout fired — canceling resumable task", { path: pathLabel, timeoutMs: ms });
          try {
            uploadTask.cancel();
          } catch {
            // ignore
          }
          const err = new Error(
            "STORAGE_UPLOAD_TIMEOUT: File transfer took too long and was canceled. Try again on a stable connection.",
          );
          err.code = "STORAGE_UPLOAD_TIMEOUT";
          finalizeReject(err);
        }, ms)
      : null;

    const clearTimerSafe = () => {
      if (timer) clearTimeout(timer);
    };

    const onAbortSignal = () => {
      uploadDebug("AbortSignal — canceling resumable task", { path: pathLabel });
      try {
        uploadTask.cancel();
      } catch {
        // ignore
      }
      clearTimerSafe();
      finalizeReject(new DOMException("Upload aborted.", "AbortError"));
    };

    if (signal) {
      if (signal.aborted) {
        queueMicrotask(() => {
          clearTimerSafe();
          finalizeReject(new DOMException("Upload aborted.", "AbortError"));
        });
        return;
      }
      signal.addEventListener("abort", onAbortSignal, { once: true });
    }

    uploadTask.on(
      "state_changed",
      (snapshot) => {
        const done = snapshot.bytesTransferred || 0;
        const snapTotal = snapshot.totalBytes || 0;
        const denom = Math.max(snapTotal, byteLengthHint, 1);
        const pct = Math.min(100, Math.round((done / denom) * 100));
        if (lastPctLogged < 0 || pct >= 98 || pct - lastPctLogged >= 22) {
          uploadDebug("state_changed", {
            path: pathLabel,
            state: snapshot.state,
            bytesTransferred: done,
            totalBytesSnap: snapTotal,
            pct,
          });
          lastPctLogged = pct;
        }
        onProgress?.(pct);
      },
      (error) => {
        if (signal) signal.removeEventListener("abort", onAbortSignal);
        clearTimerSafe();
        uploadDebug("resumable error", { path: pathLabel, error });
        if (isStorageOrAbortCancelledError(error)) {
          finalizeReject(new DOMException("Upload aborted.", "AbortError"));
          return;
        }
        finalizeReject(error);
      },
      async () => {
        if (signal) signal.removeEventListener("abort", onAbortSignal);
        clearTimerSafe();
        try {
          uploadDebug("bytes upload complete — getDownloadURL", { path: pathLabel });
          const url = await withTimeout(
            getDownloadURL(uploadTask.snapshot.ref),
            90000,
            "DOWNLOAD_URL_TIMEOUT: Could not retrieve the public URL for this file (timed out).",
          );
          uploadDebug("getDownloadURL ok", { path: pathLabel, urlTail: url?.slice?.(-48) });
          finalizeResolve(url);
        } catch (err) {
          uploadDebug("getDownloadURL failed", { path: pathLabel, err });
          finalizeReject(err);
        }
      },
    );
  });
}

async function uploadFileToStorage({
  file,
  path,
  timeoutMs = 300000,
  contentType,
  onProgress,
  signal,
  preferSimpleUploadIfSmall = false,
}) {
  if (!auth?.currentUser) {
    uploadDebug("blocked: no auth.currentUser");
    const err = new Error("SIGN_IN_REQUIRED: You are signed out. Please sign in again and retry upload.");
    err.code = "SIGN_IN_REQUIRED";
    throw err;
  }

  const storageRef = ref(storage, path);
  const mime =
    contentType ||
    (file && typeof file === "object" && "type" in file && file.type) ||
    "application/octet-stream";

  uploadDebug("uploadFileToStorage start", {
    path,
    timeoutMs,
    mime,
    hasSignal: Boolean(signal),
    hasOnProgress: typeof onProgress === "function",
    preferSimpleUploadIfSmall,
    uidTail: auth.currentUser.uid?.slice?.(-8),
  });

  let emitted = -1;
  function emitSynth(pct) {
    const p = Math.min(100, Math.max(0, Math.round(Number(pct) || 0)));
    emitted = Math.max(emitted, p);
    onProgress?.(emitted);
  }

  emitSynth(2);

  /** Uint8Array avoids unreliable `totalBytes` / progress reporting for raw File handles. */
  const body =
    file instanceof Blob
      ? await blobToUint8ArrayForStorage(file)
      : file;

  const byteLen =
    body && typeof body === "object" && typeof body.byteLength === "number" ? body.byteLength : 0;
  uploadDebug("preprocess done (blob → bytes)", { path, bytes: byteLen });
  emitSynth(5);

  const metadata = buildStorageObjectMetadata(mime);
  const useSimple =
    preferSimpleUploadIfSmall &&
    byteLen > 0 &&
    byteLen <= PRODUCT_IMAGE_SIMPLE_UPLOAD_MAX_BYTES;

  if (useSimple) {
    if (signal?.aborted) {
      throw new DOMException("Upload aborted.", "AbortError");
    }
    uploadDebug("simple upload (single request)", { path, bytes: byteLen });
    emitSynth(12);
    const snapshot = await withTimeout(
      uploadBytes(storageRef, body, metadata),
      timeoutMs,
      "STORAGE_UPLOAD_TIMEOUT: File transfer took too long and was canceled. Try again on a stable connection.",
    );
    emitSynth(90);
    const url = await withTimeout(
      getDownloadURL(snapshot.ref),
      90000,
      "DOWNLOAD_URL_TIMEOUT: Could not retrieve the public URL for this file (timed out).",
    );
    emitSynth(100);
    uploadDebug("uploadFileToStorage finished", { path, mode: "simple" });
    return { url, storagePath: path };
  }

  const url = await uploadBytesResumableWithProgress(storageRef, body, {
    contentType: mime,
    timeoutMs,
    signal,
    debugStoragePath: path,
    onProgress: (firebasePctRaw) => {
      const firebasePct = Math.min(100, Math.max(0, Math.round(Number(firebasePctRaw) || 0)));
      /** Map Firebase 0–100 into 6–100 so bar never freezes at 5% after preprocess. */
      const merged =
        firebasePct <= 0 ? emitted : Math.min(100, 6 + Math.round((firebasePct / 100) * 94));
      emitted = Math.max(emitted, merged);
      onProgress?.(emitted);
    },
  });

  emitSynth(100);
  uploadDebug("uploadFileToStorage finished", { path, mode: "resumable" });
  return { url, storagePath: path };
}

export async function getHomeownerAppPictures() {
  const snapshot = await getDoc(doc(db, APP_CONFIG_COLLECTION, TAXONOMY_DOCS.homeowner));
  if (!snapshot.exists()) return {};
  const data = snapshot.data() ?? {};
  const root = data.app_pictures?.homeowner ?? {};
  return root && typeof root === "object" ? root : {};
}

/**
 * Upload a homeowner app picture into Storage and store its URL/path in app_config.
 * Stored under `app_pictures.homeowner.<slotKey>`.
 */
export async function uploadHomeownerAppPicture({ slotKey, file }) {
  const safeSlot = slugifyId(slotKey || "slot");
  if (!file) throw new Error("Please choose an image.");
  const safeName = slugifyId(String(file.name ?? "image").replace(/\.[^.]+$/, "")) || "image";
  const ext = storageExtensionForImage(file, file);
  const path = `inspiration_gallery/admin_catalog/app_pictures/homeowner/${safeSlot}/${Date.now()}-${safeName}${ext}`;
  const { url, storagePath } = await uploadFileToStorage({ file, path, timeoutMs: 120000 });

  await updateDoc(doc(db, APP_CONFIG_COLLECTION, TAXONOMY_DOCS.homeowner), {
    [`app_pictures.homeowner.${safeSlot}`]: {
      imageUrl: url,
      storagePath,
      updatedAt: serverTimestamp(),
    },
    updatedAt: serverTimestamp(),
  });

  return { imageUrl: url, storagePath };
}

export async function uploadAdminOptionImage({ scopeKey, file }) {
  if (!file) throw new Error("Please choose an image.");
  const safeScope = slugifyId(scopeKey || "option");
  const safeName = slugifyId(String(file.name ?? "image").replace(/\.[^.]+$/, "")) || "image";
  const ext = storageExtensionForImage(file, file);
  const path = `inspiration_gallery/admin_catalog/options/${safeScope}/${Date.now()}-${safeName}${ext}`;
  const { url } = await uploadFileToStorage({ file, path, timeoutMs: 120000 });
  return { imageUrl: url, storagePath: path };
}

export async function addHomeownerSubCategoryOption({
  bucketKey,
  label,
  imageUrl,
  storagePath,
  iconSvg,
  iconColor,
}) {
  const normalizedLabel = String(label ?? "").trim();
  if (!bucketKey) throw new Error("Missing bucketKey.");
  if (!normalizedLabel) throw new Error("Please enter a name.");
  const needsImage = bucketKey !== "space_designer";
  if (needsImage && !imageUrl) throw new Error("Please upload an image.");

  const docRef = await getAppConfigDocRef(TAXONOMY_DOCS.homeowner);
  const snapshot = await getDoc(docRef);
  if (!snapshot.exists()) throw new Error("Homeowner config is missing.");
  const current = snapshot.data() ?? {};

  const rawSub = current.subCategories ?? {};
  const list = Array.isArray(rawSub[bucketKey]) ? [...rawSub[bucketKey]] : [];

  const nextIdBase = slugifyId(normalizedLabel) || `item_${Date.now()}`;
  const uniqueId = list.some((i) => i?.id === nextIdBase)
    ? `${nextIdBase}_${String(Date.now()).slice(-6)}`
    : nextIdBase;

  list.push({
    id: uniqueId,
    label: normalizedLabel,
    imageUrl: imageUrl ?? "",
    storagePath: storagePath ?? "",
    iconSvg: typeof iconSvg === "string" ? iconSvg : "",
    iconColor: typeof iconColor === "string" ? iconColor : "",
    source: "admin_panel",
    createdAt: Date.now(),
  });

  await updateDoc(docRef, {
    [`subCategories.${bucketKey}`]: list,
    updatedAt: serverTimestamp(),
  });

  return { id: uniqueId };
}

export async function removeHomeownerSubCategoryOption({ bucketKey, optionId }) {
  if (!bucketKey) throw new Error("Missing bucketKey.");
  if (!optionId) throw new Error("Missing optionId.");

  const docRef = await getAppConfigDocRef(TAXONOMY_DOCS.homeowner);
  const snapshot = await getDoc(docRef);
  if (!snapshot.exists()) throw new Error("Homeowner config is missing.");
  const current = snapshot.data() ?? {};
  const rawSub = current.subCategories ?? {};
  const list = Array.isArray(rawSub[bucketKey]) ? [...rawSub[bucketKey]] : [];

  const idx = list.findIndex((i) => i?.id === optionId);
  if (idx === -1) return;
  const removed = list[idx] ?? null;
  list.splice(idx, 1);

  await updateDoc(docRef, {
    [`subCategories.${bucketKey}`]: list,
    updatedAt: serverTimestamp(),
  });

  if (removed?.storagePath) {
    try {
      await deleteObject(ref(storage, removed.storagePath));
    } catch {
      // Non-blocking: config update already succeeded.
    }
  }
}

export async function updateHomeownerSubCategoryOption({
  bucketKey,
  optionId,
  label,
  imageUrl,
  storagePath,
  iconSvg,
  iconColor,
}) {
  if (!bucketKey) throw new Error("Missing bucketKey.");
  if (!optionId) throw new Error("Missing optionId.");
  const normalizedLabel = String(label ?? "").trim();
  if (!normalizedLabel) throw new Error("Please enter a name.");

  const docRef = await getAppConfigDocRef(TAXONOMY_DOCS.homeowner);
  const snapshot = await getDoc(docRef);
  if (!snapshot.exists()) throw new Error("Homeowner config is missing.");
  const current = snapshot.data() ?? {};
  const rawSub = current.subCategories ?? {};
  const list = Array.isArray(rawSub[bucketKey]) ? [...rawSub[bucketKey]] : [];

  const idx = list.findIndex((i) => i?.id === optionId);
  if (idx === -1) {
    if (bucketKey === "space_designer") {
      // Space Designer can start from built-in fallback rooms not yet persisted in Firestore.
      // In that case, treat edit as upsert so admin can save first-time customizations.
      list.push({
        id: optionId,
        label: normalizedLabel,
        imageUrl: imageUrl ?? "",
        storagePath: storagePath ?? "",
        iconSvg: typeof iconSvg === "string" ? iconSvg : "",
        iconColor: typeof iconColor === "string" ? iconColor : "",
        source: "admin_panel",
        createdAt: Date.now(),
        updatedAtMs: Date.now(),
      });
      await updateDoc(docRef, {
        [`subCategories.${bucketKey}`]: list,
        updatedAt: serverTimestamp(),
      });
      return;
    }
    throw new Error("Item not found.");
  }

  const prev = list[idx] ?? {};
  const prevStoragePath = prev?.storagePath ?? "";

  const next = {
    ...prev,
    id: optionId,
    label: normalizedLabel,
    imageUrl: imageUrl ?? prev?.imageUrl ?? "",
    storagePath: storagePath ?? prevStoragePath ?? "",
    iconSvg: typeof iconSvg === "string" ? iconSvg : prev?.iconSvg ?? "",
    iconColor: typeof iconColor === "string" ? iconColor : prev?.iconColor ?? "",
    source: prev?.source ?? "admin_panel",
    updatedAtMs: Date.now(),
  };

  list[idx] = next;
  await updateDoc(docRef, {
    [`subCategories.${bucketKey}`]: list,
    updatedAt: serverTimestamp(),
  });

  if (storagePath && prevStoragePath && storagePath !== prevStoragePath) {
    try {
      await deleteObject(ref(storage, prevStoragePath));
    } catch {
      // Non-blocking: update already succeeded.
    }
  }
}

export async function swapHomeownerSubCategoryOptionPictures({
  bucketKey,
  fromOption,
  toOption,
}) {
  if (!bucketKey) throw new Error("Missing bucketKey.");
  if (!fromOption?.id || !toOption?.id) throw new Error("Choose two pictures to swap.");
  if (fromOption.id === toOption.id) return;

  const docRef = await getAppConfigDocRef(TAXONOMY_DOCS.homeowner);
  const snapshot = await getDoc(docRef);
  if (!snapshot.exists()) throw new Error("Homeowner config is missing.");
  const current = snapshot.data() ?? {};
  const rawSub = current.subCategories ?? {};
  const list = Array.isArray(rawSub[bucketKey]) ? [...rawSub[bucketKey]] : [];

  const ensureRow = (option) => {
    const idx = list.findIndex((item) => item?.id === option.id);
    if (idx >= 0) return idx;
    list.push({
      id: option.id,
      label: String(option.label ?? option.id).trim() || option.id,
      imageUrl: option.imageUrl ?? "",
      storagePath: option.storagePath ?? "",
      iconSvg: typeof option.iconSvg === "string" ? option.iconSvg : "",
      iconColor: typeof option.iconColor === "string" ? option.iconColor : "",
      source: "admin_panel",
      createdAt: Date.now(),
      updatedAtMs: Date.now(),
    });
    return list.length - 1;
  };

  const fromIdx = ensureRow(fromOption);
  const toIdx = ensureRow(toOption);
  const from = list[fromIdx] ?? {};
  const to = list[toIdx] ?? {};
  const now = Date.now();

  list[fromIdx] = {
    ...from,
    imageUrl: to.imageUrl ?? "",
    storagePath: to.storagePath ?? "",
    updatedAtMs: now,
  };
  list[toIdx] = {
    ...to,
    imageUrl: from.imageUrl ?? "",
    storagePath: from.storagePath ?? "",
    updatedAtMs: now,
  };

  await updateDoc(docRef, {
    [`subCategories.${bucketKey}`]: list,
    updatedAt: serverTimestamp(),
  });
}

export async function getHomeownerCategoriesConfigRaw() {
  return getCategoryConfig(TAXONOMY_DOCS.homeowner);
}

export async function getHomeownerCategoriesAdminView() {
  const config = await getCategoryConfig(TAXONOMY_DOCS.homeowner);
  if (!config) return null;

  const mapped = mapCategoryConfig(config);
  const inspirationTags = config?.inspiration_gallery_tags ?? {};
  const customTagsRoot = config?.admin_tag_management?.customTags ?? {};
  const wardrobePanelStylesRaw = Array.isArray(config?.wardrobe_panels?.wardrobeStyles)
    ? config.wardrobe_panels.wardrobeStyles
    : [];
  const wardrobePanelsStyles = wardrobePanelStylesRaw
    .map((label) => (typeof label === "string" ? label.trim() : ""))
    .filter(Boolean)
    .map((label) => ({
      id: slugifyId(label) || `style_${label.length}_${Math.random().toString(16).slice(2, 8)}`,
      label,
      imageUrl: "",
      storagePath: "",
    }));

  const tagsByScope = HOMEOWNER_TAG_SCOPES.map((scope) => {
    const defaultNode = getNodeAtPath(inspirationTags, scope.scopePath);
    const customNode = getNodeAtPath(customTagsRoot, scope.scopePath);
    const defaults = collectStringValues(defaultNode);
    const custom = collectStringValues(customNode);
    const combined = [...new Set([...defaults, ...custom])];

    return {
      ...scope,
      defaults,
      custom,
      combined,
    };
  });

  return {
    ...mapped,
    wardrobePanelsStyles,
    tagsByScope,
    updatedAt: config?.updatedAt ?? null,
    version: config?.version ?? null,
  };
}

const CATEGORIES_COLLECTION = "categories";

/**
 * Persists a compressed image (typically a data URL string) on `categories/{categoryId}`.
 * Uses setDoc(merge) so the document is created if missing (same fields as a partial updateDoc).
 */
export async function updateCategoryImageCode(categoryId, imageCode) {
  const id = String(categoryId ?? "").trim();
  if (!id) throw new Error("categoryId is required.");
  const ref = doc(db, CATEGORIES_COLLECTION, id);
  await setDoc(
    ref,
    {
      imageCode: String(imageCode ?? ""),
      updatedAt: serverTimestamp(),
    },
    { merge: true },
  );
}

/**
 * Uploads a category tile image to Firebase Storage and stores the download URL
 * in `categories/{categoryId}.imageUrl`, clearing any legacy `imageCode` base64.
 */
export async function uploadCategoryImageToStorage({ categoryId, file }) {
  const id = String(categoryId ?? "").trim();
  if (!id) throw new Error("categoryId is required.");
  if (!file) throw new Error("Please choose an image file.");
  const ext = storageExtensionForImage(file, file);
  const path = `inspiration_gallery/admin_catalog/categories/${slugifyId(id) || "category"}/tile_${Date.now()}${ext}`;
  const { url, storagePath } = await uploadFileToStorage({
    file,
    path,
    timeoutMs: 60000,
  });
  await setDoc(
    doc(db, CATEGORIES_COLLECTION, id),
    {
      imageUrl: url,
      storagePath,
      imageCode: deleteField(),
      updatedAt: serverTimestamp(),
    },
    { merge: true },
  );
  return { imageUrl: url, storagePath };
}

/** Read a single `categories/{categoryId}` document (price, imageCode, etc.). */
export async function getCategoryDoc(categoryId) {
  const id = String(categoryId ?? "").trim();
  if (!id) return null;
  const snap = await getDoc(doc(db, CATEGORIES_COLLECTION, id));
  if (!snap.exists()) return null;
  return snap.data();
}

/**
 * Persists numeric PKR price on `categories/{categoryId}` (merge upsert).
 * Pass `null` to clear the price field.
 */
export async function updateCategoryPrice(categoryId, price) {
  const id = String(categoryId ?? "").trim();
  if (!id) throw new Error("categoryId is required.");
  const ref = doc(db, CATEGORIES_COLLECTION, id);
  if (price === null || price === undefined) {
    await setDoc(
      ref,
      {
        price: deleteField(),
        updatedAt: serverTimestamp(),
      },
      { merge: true },
    );
    return;
  }
  const n = Number(price);
  if (Number.isNaN(n) || n < 0) {
    throw new Error("Please enter a valid price.");
  }
  await setDoc(
    ref,
    {
      price: n,
      updatedAt: serverTimestamp(),
    },
    { merge: true },
  );
}

/**
 * All tag strings surfaced in the homeowner admin (gallery tag pickers, custom tags, category/subcategory labels).
 * Used e.g. for Inspiration Gallery filter dropdowns.
 */
export async function getHomeownerAdminPanelTagVocabulary() {
  const view = await getHomeownerCategoriesAdminView();
  if (!view) return [];

  const set = new Set();
  const add = (v) => {
    const s = typeof v === "string" ? v.trim() : String(v ?? "").trim();
    if (s) set.add(s);
  };

  (view.tagsByScope ?? []).forEach((scope) => {
    (scope.combined ?? []).forEach(add);
  });

  Object.values(view.tagsByMainCategory ?? {}).forEach((arr) => {
    if (Array.isArray(arr)) arr.forEach(add);
  });

  (view.mainCategories ?? []).forEach((c) => add(c.label));

  Object.values(view.subCategoriesByMain ?? {}).forEach((subs) => {
    if (!Array.isArray(subs)) return;
    subs.forEach((sub) => add(sub.label));
  });

  (view.wardrobePanelsStyles ?? []).forEach((st) => add(st.label));

  return [...set].sort((a, b) => a.localeCompare(b));
}

function normalizeTag(tag) {
  if (typeof tag !== "string") return "";
  return tag.trim().replace(/\s+/g, " ");
}

export async function addHomeownerCustomTag(scopePath, tag) {
  const normalized = normalizeTag(tag);
  if (!normalized || !Array.isArray(scopePath) || scopePath.length < 2) return;
  const field = `admin_tag_management.customTags.${scopePath.join(".")}`;
  await updateDoc(doc(db, APP_CONFIG_COLLECTION, TAXONOMY_DOCS.homeowner), {
    [field]: arrayUnion(normalized),
    updatedAt: serverTimestamp(),
  });
}

export async function removeHomeownerCustomTag(scopePath, tag) {
  const normalized = normalizeTag(tag);
  if (!normalized || !Array.isArray(scopePath) || scopePath.length < 2) return;
  const field = `admin_tag_management.customTags.${scopePath.join(".")}`;
  await updateDoc(doc(db, APP_CONFIG_COLLECTION, TAXONOMY_DOCS.homeowner), {
    [field]: arrayRemove(normalized),
    updatedAt: serverTimestamp(),
  });
}

export async function getInspirationGalleryTaxonomy() {
  const [homeownerConfig, fabricatorConfig] = await Promise.all([
    getCategoryConfig(TAXONOMY_DOCS.homeowner),
    getCategoryConfig(TAXONOMY_DOCS.fabricator),
  ]);

  return {
    homeowner: homeownerConfig ? mapCategoryConfig(homeownerConfig) : null,
    fabricator: fabricatorConfig ? mapCategoryConfig(fabricatorConfig) : null,
  };
}

export async function uploadGalleryImage(file, metadata = {}) {
  if (!(file instanceof File)) throw new Error("Please choose an image file.");
  const catalogMetadata = canonicalizeHomeownerCatalogMetadata(metadata);
  const galleryRef = doc(collection(db, "inspiration_gallery"));
  const newId = galleryRef.id;
  const imageFile = prepareProductImageFileForUpload(file);
  const ext = storageExtensionForImage(file, imageFile);
  const path = `inspiration_gallery/${newId}/0_hero${ext}`;
  const { url, storagePath } = await uploadFileToStorage({
    file: imageFile,
    path,
    timeoutMs: 120000,
    contentType: imageFile.type || file.type || "image/jpeg",
  });

  const payload = {
    title: catalogMetadata.title ?? file.name,
    description: catalogMetadata.description ?? "",
    category:
      catalogMetadata.categoryLabel ?? catalogMetadata.category ?? "General",
    categoryId: catalogMetadata.categoryId ?? "",
    subCategory:
      catalogMetadata.subCategoryLabel ?? catalogMetadata.subCategory ?? "",
    subCategoryId: catalogMetadata.subCategoryId ?? "",
    tag:
      catalogMetadata.tag ?? catalogMetadata.tags?.[0] ?? "General",
    tags: Array.isArray(catalogMetadata.tags) ? catalogMetadata.tags : [],
    targetApps: Array.isArray(catalogMetadata.targetApps)
      ? catalogMetadata.targetApps
      : ["homeowner"],
    source: "admin_panel",
    imageCode: "",
    imageUrl: url,
    ...mediaDerivativeFields(
      { storagePath, type: imageFile.type || file.type, size: imageFile.size },
      url,
    ),
    storagePath,
    status: "active",
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  };

  return withTimeout(setDoc(galleryRef, payload), 30000, "Saving gallery item timed out.");
}

const INSPIRATION_GALLERY_COLLECTION = "inspiration_gallery";
const PRODUCT_DRAFTS_COLLECTION = "product_drafts";
const BLOG_POSTS_COLLECTION = "blog_posts";
const BLOG_DRAFTS_COLLECTION = "blogsdrafts";

function currentAdminActorMeta() {
  const user = auth.currentUser;
  const uid = String(user?.uid ?? "").trim();
  const email = String(user?.email ?? "").trim().toLowerCase();
  const displayName = String(user?.displayName ?? "").trim();
  return {
    createdBy: uid || email || displayName,
    createdByUid: uid,
    createdByEmail: email,
    createdByName: displayName,
  };
}

function slugifyBlogPostId(value) {
  return String(value ?? "")
    .trim()
    .toLowerCase()
    .replace(/&/g, " and ")
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "")
    .slice(0, 90);
}

function readBlogPostDateMs(value) {
  if (!value) return 0;
  if (typeof value?.toMillis === "function") return value.toMillis();
  if (typeof value === "string") {
    const parsed = Date.parse(value);
    return Number.isFinite(parsed) ? parsed : 0;
  }
  return 0;
}

function normalizeBlogPostDoc(snapshot) {
  const data = snapshot.data() ?? {};
  const body = Array.isArray(data.body)
    ? data.body.map((p) => String(p ?? "").trim()).filter(Boolean)
    : String(data.bodyText ?? "")
        .split(/\n{2,}/)
        .map((p) => p.trim())
        .filter(Boolean);
  return {
    id: snapshot.id,
    slug: String(data.slug ?? snapshot.id).trim(),
    title: String(data.title ?? "").trim(),
    excerpt: String(data.excerpt ?? "").trim(),
    topic: String(data.topic ?? "").trim(),
    tag: String(data.tag ?? data.topic ?? "").trim(),
    imageUrl: String(data.imageUrl ?? "").trim(),
    status: String(data.status ?? "draft").trim().toLowerCase() === "published" ? "published" : "draft",
    featured: Boolean(data.featured),
    meta: String(data.meta ?? "").trim(),
    body,
    bodyText: body.join("\n\n"),
    publishedAt: data.publishedAt ?? null,
    updatedAt: data.updatedAt ?? null,
    createdAt: data.createdAt ?? null,
    sortMs: readBlogPostDateMs(data.publishedAt) || readBlogPostDateMs(data.updatedAt) || readBlogPostDateMs(data.createdAt),
    sourceCollection: BLOG_POSTS_COLLECTION,
    sourceDocId: snapshot.id,
    sourceDraftId: String(data.sourceDraftId ?? "").trim(),
    sourceDraftCollection: String(data.sourceDraftCollection ?? "").trim(),
    sourceCategory: String(data.sourceCategory ?? "").trim(),
    sourceSubcategory: String(data.sourceSubcategory ?? "").trim(),
    sourceKeywords: Array.isArray(data.sourceKeywords) ? data.sourceKeywords.map((item) => String(item ?? "").trim()).filter(Boolean) : [],
  };
}

function titleFromBlogDraftId(value) {
  return String(value ?? "")
    .replace(/-\d{10,}$/, "")
    .replace(/[-_]+/g, " ")
    .replace(/\s+/g, " ")
    .trim()
    .replace(/\b\w/g, (char) => char.toUpperCase());
}

function textFromHtml(value) {
  return String(value ?? "")
    .replace(/<script[\s\S]*?<\/script>/gi, " ")
    .replace(/<style[\s\S]*?<\/style>/gi, " ")
    .replace(/<br\s*\/?>/gi, "\n")
    .replace(/<\/(p|div|h[1-6]|li)>/gi, "\n\n")
    .replace(/<[^>]+>/g, " ")
    .replace(/&nbsp;/gi, " ")
    .replace(/&amp;/gi, "&")
    .replace(/&quot;/gi, '"')
    .replace(/&#39;/gi, "'")
    .replace(/&lt;/gi, "<")
    .replace(/&gt;/gi, ">")
    .replace(/â€”|â€“/g, "-")
    .replace(/â€˜|â€™/g, "'")
    .replace(/â€œ|â€\x9D/g, '"')
    .replace(/[ \t]+/g, " ")
    .replace(/\n{3,}/g, "\n\n")
    .trim();
}

function excerptFromText(value, maxLength = 180) {
  const clean = String(value ?? "").replace(/\s+/g, " ").trim();
  if (clean.length <= maxLength) return clean;
  return `${clean.slice(0, maxLength).trim()}...`;
}

function normalizeDraftFieldName(value) {
  return String(value ?? "").toLowerCase().replace(/[^a-z0-9]/g, "");
}

function extractFirstImageSrcFromHtml(value) {
  const match = String(value ?? "").match(/<img[^>]+src=["']([^"']+)["']/i);
  return String(match?.[1] ?? "").trim();
}

function wordsPerMinuteReadMeta(value) {
  const wordCount = String(value ?? "")
    .split(/\s+/)
    .map((item) => item.trim())
    .filter(Boolean).length;
  if (!wordCount) return "";
  return `${Math.max(1, Math.ceil(wordCount / 180))} min read`;
}

function canonicalBlogJoinKey(row) {
  const preferred = String(row?.slug ?? row?.sourceDraftId ?? row?.sourceDocId ?? row?.id ?? "").trim();
  if (preferred) return slugifyBlogPostId(preferred);
  return slugifyBlogPostId(row?.title ?? "");
}

function mergeBlogEntries(primary, draftSource) {
  if (!primary) return draftSource;
  if (!draftSource) return primary;
  return {
    ...primary,
    title: draftSource.title || primary.title,
    excerpt: draftSource.excerpt || primary.excerpt,
    topic: draftSource.topic || primary.topic,
    tag: draftSource.tag || primary.tag,
    imageUrl: draftSource.imageUrl || primary.imageUrl,
    meta: draftSource.meta || primary.meta,
    body: Array.isArray(draftSource.body) && draftSource.body.length ? draftSource.body : primary.body,
    bodyText: draftSource.bodyText || primary.bodyText,
    featured: primary.featured || draftSource.featured,
    sourceDraftId: draftSource.sourceDocId || primary.sourceDraftId || "",
    sourceDraftCollection: draftSource.sourceCollection || primary.sourceDraftCollection || "",
    sourceCategory: draftSource.sourceCategory || primary.sourceCategory || "",
    sourceSubcategory: draftSource.sourceSubcategory || primary.sourceSubcategory || "",
    sourceKeywords: Array.isArray(draftSource.sourceKeywords) && draftSource.sourceKeywords.length
      ? draftSource.sourceKeywords
      : primary.sourceKeywords,
    sortMs: Math.max(Number(primary.sortMs || 0), Number(draftSource.sortMs || 0)),
  };
}

function pickBlogDraftValue(data, keys) {
  for (const key of keys) {
    const direct = data?.[key];
    if (direct !== undefined && direct !== null) return direct;
  }
  const wanted = new Set(keys.map(normalizeDraftFieldName));
  const entry = Object.entries(data ?? {}).find(([key, value]) => value !== undefined && value !== null && wanted.has(normalizeDraftFieldName(key)));
  return entry?.[1];
}

function stringifyBlogDraftValue(value) {
  if (value === undefined || value === null) return "";
  if (Array.isArray(value)) {
    return value.map(stringifyBlogDraftValue).filter(Boolean).join("\n\n");
  }
  if (typeof value === "object") {
    return Object.values(value).map(stringifyBlogDraftValue).filter(Boolean).join("\n\n");
  }
  return String(value).trim();
}

function blogDraftKeywords(data) {
  const source = pickBlogDraftValue(data, [
    "keywords",
    "thirtyToFortyKeywords",
    "primaryKeywords",
    "secondaryKeywords",
    "tags",
  ]);
  if (Array.isArray(source)) {
    return source.map((item) => stringifyBlogDraftValue(item)).filter(Boolean);
  }
  if (source && typeof source === "object") {
    return Object.values(source).flatMap((item) =>
      Array.isArray(item)
        ? item.map((row) => stringifyBlogDraftValue(row))
        : [stringifyBlogDraftValue(item)],
    ).filter(Boolean);
  }
  return stringifyBlogDraftValue(source)
    .split(/[,|\n]+/)
    .map((item) => item.trim())
    .filter(Boolean);
}

function normalizeBlogDraftDoc(snapshot) {
  const data = snapshot.data() ?? {};
  const stringValues = [...Object.values(data), ...Object.keys(data)]
    .filter((value) => typeof value === "string")
    .map((value) => value.trim())
    .filter(Boolean);
  const title =
    stringifyBlogDraftValue(pickBlogDraftValue(data, ["title", "blogTitle", "heading", "headline", "name"])) ||
    titleFromBlogDraftId(snapshot.id) ||
    snapshot.id;
  const htmlValue = stringifyBlogDraftValue(
    pickBlogDraftValue(data, ["contentHtml", "htmlContent", "blogHtml", "articleHtml", "html"]),
  );
  const htmlText = textFromHtml(htmlValue);
  const bodyText =
    stringifyBlogDraftValue(
      pickBlogDraftValue(data, ["bodyText", "body", "content", "article", "articleText", "blogContent", "descriptionHtml"]),
    ) ||
    htmlText;
  const category = stringifyBlogDraftValue(pickBlogDraftValue(data, ["category", "categoryName", "mainCategory"]));
  const subcategory = stringifyBlogDraftValue(
    pickBlogDraftValue(data, ["subcategory", "subCategory", "subCategoryName", "subCategoryLabel"]),
  );
  const topic =
    stringifyBlogDraftValue(pickBlogDraftValue(data, ["topic", "blogTopic"])) ||
    subcategory ||
    category ||
    "Firestore draft";
  const imageUrl =
    stringifyBlogDraftValue(
    pickBlogDraftValue(data, [
      "imageUrl",
      "featuredImage",
      "featuredImageUrl",
      "coverImage",
      "coverImageUrl",
      "heroImage",
      "heroImageUrl",
      "thumbnailUrl",
      "image",
    ]),
    ) || extractFirstImageSrcFromHtml(htmlValue);
  const excerpt =
    stringifyBlogDraftValue(pickBlogDraftValue(data, ["excerpt", "summary", "metaDescription", "seoDescription"])) ||
    excerptFromText(htmlText || bodyText || stringValues.find((value) => value.length > 80) || "");
  const keywords = blogDraftKeywords(data);
  return {
    id: `blogsdrafts:${snapshot.id}`,
    slug: slugifyBlogPostId(pickBlogDraftValue(data, ["slug", "seoSlug"]) || snapshot.id),
    title,
    excerpt,
    topic,
    tag:
      stringifyBlogDraftValue(pickBlogDraftValue(data, ["tag", "topic", "subcategory", "subCategory"])) ||
      subcategory ||
      category ||
      "Firestore draft",
    imageUrl,
    status: "draft",
    featured: Boolean(pickBlogDraftValue(data, ["featured", "approved", "isFeatured"])),
    meta:
      stringifyBlogDraftValue(pickBlogDraftValue(data, ["meta", "readTime", "readingTime"])) ||
      wordsPerMinuteReadMeta(bodyText || htmlText),
    body: bodyText
      .split(/\n{2,}/)
      .map((p) => p.trim())
      .filter(Boolean),
    bodyText,
    publishedAt: null,
    updatedAt: data.updatedAt ?? null,
    createdAt: data.createdAt ?? null,
    sortMs:
      readBlogPostDateMs(data.updatedAt) ||
      readBlogPostDateMs(data.createdAt) ||
      Number(String(snapshot.id).match(/(\d{10,})$/)?.[1] ?? 0),
    sourceCollection: BLOG_DRAFTS_COLLECTION,
    sourceDocId: snapshot.id,
    sourceCategory: category,
    sourceSubcategory: subcategory,
    sourceKeywords: keywords,
  };
}

export async function listBlogPosts(maxItems = 200) {
  const cap = Math.max(1, Math.min(Number(maxItems) || 200, 500));
  const publishedByJoinKey = new Map();
  const draftByJoinKey = new Map();
  try {
    const orderedSnapshot = await getDocs(
      query(collection(db, BLOG_POSTS_COLLECTION), orderBy("updatedAt", "desc"), limit(cap)),
    );
    orderedSnapshot.docs.forEach((docSnapshot) => {
      const normalized = normalizeBlogPostDoc(docSnapshot);
      publishedByJoinKey.set(canonicalBlogJoinKey(normalized), normalized);
    });
  } catch {
    // Older draft rows can miss updatedAt; the unordered read below still picks them up.
  }
  const allSnapshot = await getDocs(query(collection(db, BLOG_POSTS_COLLECTION), limit(cap)));
  allSnapshot.docs.forEach((docSnapshot) => {
    const normalized = normalizeBlogPostDoc(docSnapshot);
    publishedByJoinKey.set(canonicalBlogJoinKey(normalized), normalized);
  });
  const draftsSnapshot = await getDocs(query(collection(db, BLOG_DRAFTS_COLLECTION), limit(cap)));
  draftsSnapshot.docs.forEach((docSnapshot) => {
    const normalized = normalizeBlogDraftDoc(docSnapshot);
    draftByJoinKey.set(canonicalBlogJoinKey(normalized), normalized);
  });
  const merged = new Map();
  publishedByJoinKey.forEach((post, key) => {
    merged.set(post.id, mergeBlogEntries(post, draftByJoinKey.get(key)));
  });
  draftByJoinKey.forEach((draft, key) => {
    if (!publishedByJoinKey.has(key)) {
      merged.set(draft.id, draft);
    }
  });
  return [...merged.values()].sort((a, b) => b.sortMs - a.sortMs || String(a.title).localeCompare(String(b.title)));
}

export async function saveBlogPost(input = {}, existingId = "") {
  const title = String(input.title ?? "").trim();
  if (!title) throw new Error("Blog title is required.");

  const slug = slugifyBlogPostId(input.slug || title);
  if (!slug) throw new Error("Blog slug is required.");

  const status = String(input.status ?? "draft").trim().toLowerCase() === "published" ? "published" : "draft";
  const body = Array.isArray(input.body)
    ? input.body.map((p) => String(p ?? "").trim()).filter(Boolean)
    : String(input.bodyText ?? "")
        .split(/\n{2,}/)
        .map((p) => p.trim())
        .filter(Boolean);
  if (status === "published" && body.length === 0) {
    throw new Error("Published blog posts need body content.");
  }

  const docId = slugifyBlogPostId(existingId) || slug;
  const actorMeta = currentAdminActorMeta();
  const refDoc = doc(db, BLOG_POSTS_COLLECTION, docId);
  const existing = await getDoc(refDoc);
  const now = serverTimestamp();
  const wasPublished = String(existing.data()?.status ?? "").toLowerCase() === "published";

  const payload = {
    slug,
    title,
    excerpt: String(input.excerpt ?? "").trim(),
    topic: String(input.topic ?? "").trim() || "Home ideas",
    tag: String(input.tag ?? input.topic ?? "").trim() || "Home ideas",
    imageUrl: String(input.imageUrl ?? "").trim(),
    status,
    featured: Boolean(input.featured),
    meta: String(input.meta ?? "").trim() || `${Math.max(1, Math.ceil(body.join(" ").split(/\s+/).filter(Boolean).length / 180))} min read`,
    body,
    bodyText: body.join("\n\n"),
    updatedAt: now,
    updatedBy: actorMeta.createdBy,
    updatedByUid: actorMeta.createdByUid,
    updatedByEmail: actorMeta.createdByEmail,
    updatedByName: actorMeta.createdByName,
    sourceDraftId: String(input.sourceDraftId ?? (input.sourceCollection === BLOG_DRAFTS_COLLECTION ? input.sourceDocId : "") ?? "").trim(),
    sourceDraftCollection: String(input.sourceDraftCollection ?? input.sourceCollection ?? "").trim(),
    sourceCategory: String(input.sourceCategory ?? "").trim(),
    sourceSubcategory: String(input.sourceSubcategory ?? "").trim(),
    sourceKeywords: Array.isArray(input.sourceKeywords) ? input.sourceKeywords.map((item) => String(item ?? "").trim()).filter(Boolean) : [],
    ...(existing.exists() ? {} : { createdAt: now, ...actorMeta }),
    ...(status === "published" && !wasPublished ? { publishedAt: now } : {}),
  };

  await setDoc(refDoc, payload, { merge: true });

  if (existingId && existingId !== docId) {
    const oldRef = doc(db, BLOG_POSTS_COLLECTION, existingId);
    const oldSnap = await getDoc(oldRef);
    if (oldSnap.exists()) {
      await deleteDoc(oldRef);
    }
  }

  return { id: docId, ...payload };
}

export async function deleteBlogPost(postId) {
  const id = String(postId ?? "").trim();
  if (!id) throw new Error("Missing blog post id.");
  await deleteDoc(doc(db, BLOG_POSTS_COLLECTION, id));
}

/**
 * Stable primary image URL for inspiration_gallery docs.
 * Mirrors from `uploadProduct` set `imageCode: ""`; `'' ?? imageUrl` would incorrectly discard `imageUrl`.
 * Legacy rows may use `imageCode` alone (often a data URL or URL string).
 *
 * @param {Record<string, unknown>} data
 * @returns {string}
 */
function inspirationGalleryPrimaryImageUrlFromDoc(data) {
  if (!data || typeof data !== "object") return "";
  const directUrl = String(data.imageUrl ?? "").trim();
  if (directUrl) return directUrl;
  const urls = Array.isArray(data.imageUrls)
    ? data.imageUrls.map((u) => String(u ?? "").trim()).filter(Boolean)
    : [];
  if (urls[0]) return urls[0];
  const code = String(data.imageCode ?? "").trim();
  if (!code) return "";
  if (/^https?:\/\//i.test(code) || code.startsWith("data:")) return code;
  return code;
}

/**
 * `materialPricePerSqft` may be stored as number, string, or other numeric-like values.
 * @returns {number | null} finite value ≥ 0, or null
 */
export function normalizeMaterialPricePerSqft(raw) {
  if (raw === undefined || raw === null || raw === "") return null;
  if (typeof raw === "number") {
    if (Number.isNaN(raw) || raw < 0) return null;
    return raw;
  }
  if (typeof raw === "string") {
    const n = parseFloat(raw.trim());
    if (Number.isNaN(n) || n < 0) return null;
    return n;
  }
  if (typeof raw === "object" && raw !== null && typeof raw.valueOf === "function") {
    const v = raw.valueOf();
    if (typeof v === "number" && !Number.isNaN(v) && v >= 0) return v;
  }
  return null;
}

/**
 * Listed checkout price on `products/{id}.price` (Architecture cart PKR).
 * @returns {number | null} finite integer ≥ 0, or null
 */
export function normalizeListedProductPrice(raw) {
  const n = normalizeMaterialPricePerSqft(raw);
  if (n == null) return null;
  return Math.round(n);
}

/** Firestore keys under `products.materialPricesByPillar` (Main Gate). */
const MAIN_GATE_MATERIAL_PRICE_KEYS = ["with_ms_pillar", "without_ms_pillar", "automatic"];

/**
 * @param {unknown} raw
 * @returns {Record<string, number>}
 */
export function normalizeMaterialPricesByPillar(raw) {
  if (!raw || typeof raw !== "object") return {};
  const out = {};
  for (const key of MAIN_GATE_MATERIAL_PRICE_KEYS) {
    const n = normalizeMaterialPricePerSqft(/** @type {Record<string, unknown>} */ (raw)[key]);
    if (n != null) {
      out[key] = n;
    }
  }
  return out;
}

/**
 * Match homeowner upload: first per-sq-ft rate of With / Without. Automatic is a fixed add-on.
 * @param {Record<string, number>} map
 */
function resolveMainGateLegacyMaterialPricePerSqftFromMap(map) {
  if (!map || typeof map !== "object") return null;
  for (const key of MAIN_GATE_MATERIAL_PRICE_KEYS) {
    if (key === "automatic") continue;
    const n = normalizeMaterialPricePerSqft(map[key]);
    if (n != null) {
      return n;
    }
  }
  return null;
}

/** Unique image refs in order — first wins (primary + duplicates dropped). */
function mergeImageReferenceLists(primary, extras) {
  const seen = new Set();
  const out = [];
  for (const raw of [...primary, ...extras]) {
    const t = String(raw ?? "").trim();
    if (!t || seen.has(t)) continue;
    seen.add(t);
    out.push(t);
  }
  return out;
}

function imageRefsFromStructuredImages(images) {
  const refs = [];
  if (!Array.isArray(images)) return refs;
  for (const image of images) {
    if (image && typeof image === "object") {
      for (const key of ["url", "imageUrl", "imageCode", "downloadUrl", "downloadURL", "src", "thumbnailUrl"]) {
        const value = String(image[key] ?? "").trim();
        if (value) refs.push(value);
      }
    } else {
      const value = String(image ?? "").trim();
      if (value) refs.push(value);
    }
  }
  return refs;
}

function documentImageRefsFromDoc(data) {
  if (!data || typeof data !== "object") return [];
  const refs = [];
  for (const key of ["imageUrls", "galleryImageUrls", "imageCodes"]) {
    if (Array.isArray(data[key])) {
      for (const value of data[key]) {
        const url = String(value ?? "").trim();
        if (url) refs.push(url);
      }
    }
  }
  refs.push(...imageRefsFromStructuredImages(data.images));
  for (const key of ["imageUrl", "primaryImageUrl", "thumbnailUrl", "imageCode"]) {
    const url = String(data[key] ?? "").trim();
    if (url) refs.push(url);
  }
  return mergeImageReferenceLists(refs, []);
}

/**
 * Ordered URLs / imageCodes from a `products/{id}` document (multi-slot uploads).
 * @param {Record<string, unknown> | null | undefined} data
 */
function productGalleryRefsFromDoc(data) {
  if (!data || typeof data !== "object") return [];
  const ordered = documentImageRefsFromDoc(data);
  const primary = pickProductPrimaryImageUrl(data);
  if (primary) {
    return mergeImageReferenceLists([primary], ordered);
  }
  return ordered;
}

/**
 * @param {Record<string, unknown> | null | undefined} data inspiration_gallery row
 */
function inspirationGalleryDocImageRefs(data) {
  if (!data || typeof data !== "object") return [];
  const hero = inspirationGalleryPrimaryImageUrlFromDoc(data);
  return mergeImageReferenceLists(hero ? [hero] : [], documentImageRefsFromDoc(data));
}

function normalizedDraftImageRoleText(data, ref, url) {
  const roleParts = [];
  if (ref && typeof ref === "object") {
    for (const key of ["role", "type", "view", "slot", "name", "fileName", "filename", "originalName", "storagePath"]) {
      roleParts.push(ref[key]);
    }
  }
  roleParts.push(url);

  const imageRoles =
    data && typeof data === "object" && data.imageRoles && typeof data.imageRoles === "object"
      ? data.imageRoles
      : {};
  const lowerUrl = String(url ?? "").toLowerCase();
  const decodedUrl = (() => {
    try {
      return decodeURIComponent(lowerUrl);
    } catch {
      return lowerUrl;
    }
  })();

  for (const [rawName, rawRole] of Object.entries(imageRoles)) {
    const name = String(rawName ?? "").trim();
    const safeName = name.replace(/[^a-zA-Z0-9._-]/g, "_");
    const lowerName = name.toLowerCase();
    const lowerSafeName = safeName.toLowerCase();
    if (
      (lowerName && (decodedUrl.includes(lowerName) || lowerUrl.includes(lowerName))) ||
      (lowerSafeName && (decodedUrl.includes(lowerSafeName) || lowerUrl.includes(lowerSafeName)))
    ) {
      roleParts.push(rawRole, name);
    }
  }

  return roleParts.map((part) => String(part ?? "").toLowerCase()).join(" ");
}

function draftImageMainPriority(data, ref, url) {
  const text = normalizedDraftImageRoleText(data, ref, url);
  if (
    text.includes("main_view") ||
    text.includes("main-image") ||
    text.includes("main_image") ||
    text.includes("main image")
  ) {
    return 0;
  }

  // Deprioritize single-letter "C" images so they sort to the end.
  if (draftImageCDepriority(ref, url)) return 999;

  const roleParts = [];
  if (ref && typeof ref === "object") {
    for (const key of ["role", "type", "view", "slot", "name", "fileName", "filename", "originalName", "storagePath"]) {
      roleParts.push(ref[key]);
    }
  }
  roleParts.push(url);

  const imageRoles =
    data && typeof data === "object" && data.imageRoles && typeof data.imageRoles === "object"
      ? data.imageRoles
      : {};
  const lowerUrl = String(url ?? "").toLowerCase();
  const decodedUrl = (() => {
    try {
      return decodeURIComponent(lowerUrl);
    } catch {
      return lowerUrl;
    }
  })();

  for (const [rawName, rawRole] of Object.entries(imageRoles)) {
    const name = String(rawName ?? "").trim();
    const safeName = name.replace(/[^a-zA-Z0-9._-]/g, "_");
    const lowerName = name.toLowerCase();
    const lowerSafeName = safeName.toLowerCase();
    if (
      (lowerName && (decodedUrl.includes(lowerName) || lowerUrl.includes(lowerName))) ||
      (lowerSafeName && (decodedUrl.includes(lowerSafeName) || lowerUrl.includes(lowerSafeName)))
    ) {
      roleParts.push(rawRole, name);
    }
  }

  const hasPlainMain = roleParts.some((part) => {
    const raw = String(part ?? "").trim().toLowerCase();
    if (!raw) return false;
    const base = raw.split(/[\\/]/).pop()?.replace(/\.[a-z0-9]+$/i, "") ?? raw;
    return base === "main" || raw === "main" || imageRefHasBaseName(raw, "main");
  });

  return hasPlainMain ? 1 : 2;
}

function imageRefBaseNameCandidates(raw) {
  const text = String(raw ?? "").trim();
  if (!text) return [];
  const withoutQuery = text.split(/[?#]/)[0];
  const decoded = (() => {
    try {
      return decodeURIComponent(withoutQuery);
    } catch {
      return withoutQuery;
    }
  })();
  const values = [text, withoutQuery, decoded];
  return values
    .map((value) => String(value ?? "").trim().split(/[\\/]/).pop() || "")
    .map((value) => value.replace(/\.[a-z0-9]+$/i, "").trim().toLowerCase())
    .filter(Boolean);
}

function imageRefHasBaseName(raw, expected) {
  const target = String(expected ?? "").trim().toLowerCase();
  if (!target) return false;
  return imageRefBaseNameCandidates(raw).some(
    (base) => base === target || base.endsWith(`-${target}`) || base.endsWith(`_${target}`),
  );
}

// If an image filename or explicit role is just "C" (single-letter), deprioritize
// it so it appears last in image lists. This covers filenames like "C.jpg",
// storage paths that include "/C" as the final segment, or explicit role/name
// metadata equal to "C". Returns a very large priority to push such images
// after normal candidates.
function draftImageCDepriority(ref, url) {
  const checks = [];
  if (ref && typeof ref === "object") {
    for (const key of ["name", "fileName", "filename", "originalName", "storagePath"]) {
      const v = String(ref[key] ?? "").trim();
      if (v) checks.push(v);
    }
  }
  if (url) checks.push(String(url ?? "").trim());

  return checks.some((raw) => imageRefHasBaseName(raw, "c"));
}

function orderedDraftImageUrlsFromDoc(data) {
  if (!data || typeof data !== "object") return [];
  const refsByUrl = new Map();
  const imageEntryUrls = [];
  if (Array.isArray(data.images)) {
    for (const img of data.images) {
      if (!img || typeof img !== "object") continue;
      for (const key of ["url", "imageUrl", "imageCode", "downloadUrl", "downloadURL", "src", "thumbnailUrl"]) {
        const url = String(img[key] ?? "").trim();
        if (!url) continue;
        if (!refsByUrl.has(url)) refsByUrl.set(url, img);
        imageEntryUrls.push(url);
      }
    }
  }
  const explicitOrdered = [];
  for (const key of ["imageUrls", "galleryImageUrls"]) {
    if (Array.isArray(data[key])) {
      for (const url of data[key]) {
        const value = String(url ?? "").trim();
        if (value) explicitOrdered.push(value);
      }
    }
  }
  if (explicitOrdered.length) {
    const ordered = mergeImageReferenceLists(explicitOrdered, [
      data.imageUrl,
      data.primaryImageUrl,
      data.thumbnailUrl,
      data.imageCode,
      ...imageEntryUrls,
    ]);
    return ordered
      .map((url, index) => ({ url, index, ref: refsByUrl.get(url) ?? null }))
      .sort((a, b) => {
        const aPriority = draftImageMainPriority(data, a.ref, a.url);
        const bPriority = draftImageMainPriority(data, b.ref, b.url);
        if (aPriority !== bPriority) return aPriority - bPriority;
        return a.index - b.index;
      })
      .map((item) => item.url);
  }

  const candidates = [];
  const add = (value, ref = null) => {
    const url = String(value ?? "").trim();
    if (!url) return;
    candidates.push({ url, ref });
  };

  if (Array.isArray(data.images)) {
    for (const img of data.images) {
      if (img && typeof img === "object") {
        for (const key of ["url", "imageUrl", "imageCode", "downloadUrl", "downloadURL", "src", "thumbnailUrl"]) {
          add(img[key], img);
        }
      } else {
        add(img, img);
      }
    }
  }
  for (const key of ["imageUrls", "galleryImageUrls"]) {
    if (Array.isArray(data[key])) {
      for (const url of data[key]) add(url);
    }
  }
  for (const key of ["imageUrl", "primaryImageUrl", "thumbnailUrl"]) {
    add(data[key]);
  }
  for (const url of inspirationGalleryDocImageRefs(data)) {
    add(url);
  }

  const seen = new Set();
  const unique = [];
  for (const candidate of candidates) {
    if (seen.has(candidate.url)) continue;
    seen.add(candidate.url);
    unique.push(candidate);
  }

  unique.sort((a, b) => {
    const aPriority = draftImageMainPriority(data, a.ref, a.url);
    const bPriority = draftImageMainPriority(data, b.ref, b.url);
    return aPriority - bPriority;
  });

  return unique.map((candidate) => candidate.url);
}

/**
 * Batch-read Firestore docs by id (`where(documentId(), 'in', …)`, chunks of 10).
 * @param {string} collectionName
 * @param {Iterable<string>} ids
 * @returns {Promise<Map<string, Record<string, unknown>>>}
 */
async function batchFetchFirestoreDocsById(collectionName, ids) {
  /** @type {Map<string, Record<string, unknown>>} */
  const out = new Map();
  const list = [...ids].map((id) => String(id ?? "").trim()).filter(Boolean);
  if (!list.length) return out;

  const chunkSize = 10;
  for (let i = 0; i < list.length; i += chunkSize) {
    const chunk = list.slice(i, i + chunkSize);
    try {
      const snap = await getDocs(
        query(collection(db, collectionName), where(documentId(), "in", chunk)),
      );
      for (const d of snap.docs) {
        out.set(d.id, d.data() ?? {});
      }
    } catch {
      await Promise.all(
        chunk.map(async (pid) => {
          try {
            const snap = await getDoc(doc(db, collectionName, pid));
            if (snap.exists()) {
              out.set(pid, snap.data() ?? {});
            }
          } catch {
            /* ignore */
          }
        }),
      );
    }
  }
  return out;
}

/**
 * List gallery documents for admin grid (newest first).
 * Fast path defaults to `inspiration_gallery` only; enabling product merge is
 * noticeably slower because it fetches and hydrates `products` as well.
 * @param {number | null} maxItems Optional result cap applied after both draft collections are merged.
 * @param {{ status?: string }} [options]
 */
export async function listProductDrafts(maxItems = null, options = {}) {
  const requestedLimit = Number(maxItems);
  const hasLimit = Number.isFinite(requestedLimit) && requestedLimit > 0;
  const cap = hasLimit ? Math.max(1, Math.floor(requestedLimit)) : Number.POSITIVE_INFINITY;
  const trashOnly = options.status === "trash";
  const pageSize = 500;
  let docs = [];

  if (trashOnly) {
    const trashSnapshot = await getDocs(query(
      collection(db, PRODUCT_DRAFTS_COLLECTION),
      where("status", "==", "trash"),
      limit(cap),
    ));
    docs.push(...trashSnapshot.docs);
  } else {
    docs = await collectAllFirestorePages(({ cursor, pageSize: currentPageSize }) => {
      const constraints = [orderBy(documentId())];
      if (cursor) constraints.push(startAfter(cursor));
      constraints.push(limit(currentPageSize));
      return getDocs(query(collection(db, PRODUCT_DRAFTS_COLLECTION), ...constraints));
    }, pageSize);
    docs = docs.filter((draftDoc) => draftDoc.data()?.status !== "trash" && !draftDoc.data()?.publishedProductId);
  }
 
  const draftItems = docs.map((d) => {
    const data = d.data();
    const updatedAtMs = typeof data.updatedAt?.toMillis === "function" ? data.updatedAt.toMillis() : 0;
 
    const galleryImageUrls = orderedDraftImageUrlsFromDoc(data);
    const primaryImg = galleryImageUrls[0] ?? "";
    const descriptionText = data.descriptionText || data.description || "";
 
    return {
      id: `product_drafts:${d.id}`,
      sourceCollection: "product_drafts",
      sourceDocId: d.id,
      title: data.title ?? "",
      description: descriptionText,
      descriptionText,
      descriptionHtml: normalizeDescriptionHtml(data.descriptionHtml, descriptionText),
      category: data.category || data.categoryLabel || "",
      categoryId: data.categoryId ?? "",
      subCategory: data.subCategory || data.subCategoryLabel || "",
      subCategoryId: data.subCategoryId ?? "",
      tag: data.tag ?? data.tags?.[0] ?? "",
      tags: Array.isArray(data.tags) ? data.tags : data.tag ? [data.tag] : [],
      categoryTags: Array.isArray(data.categoryTags)
        ? data.categoryTags
        : Array.isArray(data.displayTags)
          ? data.displayTags
          : [],
      searchKeywords: Array.isArray(data.searchKeywords)
        ? data.searchKeywords
        : Array.isArray(data.tags)
          ? data.tags
          : data.tag
            ? [data.tag]
            : [],
      targetApps: Array.isArray(data.targetApps) ? data.targetApps : [],
      imageUrl: primaryImg ?? "",
      thumbnailUrl: String(data.thumbnailUrl ?? primaryImg ?? "").trim(),
      galleryImageUrls,
      storagePath: data.storagePath ?? "",
      status: data.status ?? "draft",
      previousStatus: data.previousStatus ?? "draft",
      trashedAtMs: typeof data.trashedAt?.toMillis === "function" ? data.trashedAt.toMillis() : 0,
      source: data.source ?? "",
      role: String(data.role ?? "").trim().toLowerCase(),
      ownerRole: String(data.ownerRole ?? "").trim().toLowerCase(),
      type: String(data.type ?? "").trim().toLowerCase(),
      isArchitectDesign:
        String(data.type ?? "").trim().toLowerCase() === "architect_design" ||
        (String(data.role ?? "").trim().toLowerCase() === "architect" &&
          String(data.ownerRole ?? "").trim().toLowerCase() === "architect"),
      productId: data.productId ?? "",
      materialId: data.materialId ?? "",
      materialPricePerSqft: normalizeMaterialPricePerSqft(data.materialPricePerSqft),
      materialPricesByPillar: normalizeMaterialPricesByPillar(data.materialPricesByPillar),
      price: normalizeListedProductPrice(data.price),
      createdBy: String(data.createdBy ?? "").trim(),
      createdByUid: String(data.createdByUid ?? "").trim(),
      createdByEmail: String(data.createdByEmail ?? "").trim().toLowerCase(),
      createdByName: String(data.createdByName ?? "").trim(),
      approvedBy: String(data.approvedBy ?? "").trim(),
      approvedByUid: String(data.approvedByUid ?? "").trim(),
      approvedByEmail: String(data.approvedByEmail ?? "").trim().toLowerCase(),
      approvedByName: String(data.approvedByName ?? "").trim(),
      approvedAtMs: typeof data.approvedAt?.toMillis === "function" ? data.approvedAt.toMillis() : 0,
      sku: String(data.sku ?? "").trim(),
      updatedAtMs,
    };
  });
 
  // Keep older architect uploads in the same visual grid. New uploads use
  // product_drafts; this compatibility read does not create another queue.
  let legacyArchitectItems = [];
  try {
    const legacyDocuments = await collectAllFirestorePages(({ cursor, pageSize: currentPageSize }) => {
      const constraints = [orderBy(documentId())];
      if (cursor) constraints.push(startAfter(cursor));
      constraints.push(limit(currentPageSize));
      return getDocs(query(collection(db, "drafts"), ...constraints));
    }, pageSize);
    legacyArchitectItems = legacyDocuments
      .map((d) => {
        const data = d.data() || {};
        if (data.status === "trash") return null;
        const imageUrls = Array.isArray(data.assetUrls)
          ? data.assetUrls.map((url) => String(url || "").trim()).filter(Boolean)
          : [String(data.assetUrl || "").trim()].filter(Boolean);
        const description = data.descriptionText || data.description || "";
        const updatedAtMs = typeof data.updatedAt?.toMillis === "function" ? data.updatedAt.toMillis() : 0;
        return {
          id: `drafts:${d.id}`,
          sourceCollection: "drafts",
          sourceDocId: d.id,
          title: data.title || data.fileName || "Architect design",
          description,
          descriptionText: description,
          descriptionHtml: normalizeDescriptionHtml(data.descriptionHtml, description),
          category: data.category || data.categoryId || "",
          categoryId: data.categoryId || data.category || "",
          subCategory: data.subCategory || "",
          subCategoryId: data.subCategoryId || "",
          tag: data.tag || (Array.isArray(data.tags) ? data.tags[0] : "") || "",
          tags: Array.isArray(data.tags) ? data.tags : [],
          categoryTags: Array.isArray(data.categoryTags) ? data.categoryTags : [],
          searchKeywords: Array.isArray(data.tags) ? data.tags : [],
          targetApps: Array.isArray(data.targetApps) ? data.targetApps : [],
          imageUrl: imageUrls[0] || "",
          thumbnailUrl: imageUrls[0] || "",
          galleryImageUrls: imageUrls,
          storagePath: data.assetPath || "",
          status: data.status || "draft",
          previousStatus: data.previousStatus || "draft",
          source: data.source || "architect_design",
          role: "architect",
          ownerRole: "architect",
          type: "architect_design",
          isArchitectDesign: true,
          createdBy: String(data.createdBy || data.uid || "").trim(),
          createdByUid: String(data.uid || data.createdBy || "").trim(),
          updatedAtMs,
        };
      })
      .filter(Boolean);
  } catch {
    // The shared product_drafts queue remains primary if legacy reads fail.
  }

  const allDrafts = [...draftItems, ...legacyArchitectItems]
    .sort((a, b) => b.updatedAtMs - a.updatedAtMs);
  return hasLimit ? allDrafts.slice(0, cap) : allDrafts;
}

export async function listArchitectDesignDrafts(maxItems = 200) {
  const cap = Math.max(1, Number(maxItems) || 200);
  // Read the shared collection without field-indexed queries. This keeps the
  // review queue compatible with architect rows created by older app builds
  // that may not contain every marker yet.
  const [sharedSnapshot, legacySnapshot] = await Promise.all([
    getDocs(query(collection(db, PRODUCT_DRAFTS_COLLECTION), limit(cap))),
    getDocs(query(collection(db, "drafts"), limit(cap))).catch(() => null),
  ]);
  const documents = new Map();
  sharedSnapshot.docs.forEach((draft) => documents.set(`${PRODUCT_DRAFTS_COLLECTION}:${draft.id}`, {
    draft,
    sourceCollection: PRODUCT_DRAFTS_COLLECTION,
  }));
  legacySnapshot?.docs.forEach((draft) => documents.set(`drafts:${draft.id}`, {
    draft,
    sourceCollection: "drafts",
  }));
  return Array.from(documents.values())
    .filter(({ draft }) => {
      const data = draft.data() || {};
      return data.type === "architect_design" ||
        (data.role === "architect" && data.ownerRole === "architect");
    })
    .map(({ draft, sourceCollection }) => {
      const data = draft.data() || {};
      return {
        id: draft.id,
        sourceCollection,
        title: String(data.fileName || data.title || "Architect design").trim(),
        description: String(data.description || data.descriptionText || "").trim(),
        status: String(data.status || "pending").toLowerCase() === "draft"
          ? "pending"
          : String(data.status || "pending").toLowerCase(),
        assetUrl: String(data.assetUrl || "").trim(),
        assetPath: String(data.assetPath || "").trim(),
        assetUrls: Array.isArray(data.assetUrls)
          ? data.assetUrls.map((url) => String(url || "").trim()).filter(Boolean)
          : [],
        category: String(data.category || data.categoryId || "").trim(),
        tags: Array.isArray(data.tags) ? data.tags.map((tag) => String(tag || "").trim()).filter(Boolean) : [],
        features: Array.isArray(data.features) ? data.features.map((feature) => String(feature || "").trim()).filter(Boolean) : [],
        architectUid: String(data.uid || data.createdBy || "").trim(),
        ownerRole: String(data.ownerRole || data.role || "architect").trim(),
        createdAt: data.createdAt,
        updatedAt: data.updatedAt,
      };
    })
    .sort((a, b) => {
      const left = a.updatedAt?.toMillis?.() || a.createdAt?.toMillis?.() || 0;
      const right = b.updatedAt?.toMillis?.() || b.createdAt?.toMillis?.() || 0;
      return right - left;
    });
}

export async function updateArchitectDesignDraftStatus(draftId, status, sourceCollection = PRODUCT_DRAFTS_COLLECTION) {
  const nextStatus = String(status || "").trim().toLowerCase();
  if (!["pending", "approved", "rejected"].includes(nextStatus)) {
    throw new Error("Architect design status is invalid.");
  }
  const collectionName = sourceCollection === "drafts" ? "drafts" : PRODUCT_DRAFTS_COLLECTION;
  await updateDoc(doc(db, collectionName, draftId), {
    status: nextStatus,
    reviewedAt: serverTimestamp(),
    reviewedBy: auth.currentUser?.uid || "",
    updatedAt: serverTimestamp(),
  });
}

export async function countProductDrafts(options = {}) {
  const [allSnapshot, trashSnapshot, legacyAllSnapshot, legacyTrashSnapshot] = await Promise.all([
    getCountFromServer(collection(db, PRODUCT_DRAFTS_COLLECTION)),
    getCountFromServer(query(collection(db, PRODUCT_DRAFTS_COLLECTION), where("status", "==", "trash"))),
    getCountFromServer(collection(db, "drafts")).catch(() => null),
    getCountFromServer(query(collection(db, "drafts"), where("status", "==", "trash"))).catch(() => null),
  ]);
  const legacyCount = Math.max(
    0,
    (legacyAllSnapshot?.data().count ?? 0) - (legacyTrashSnapshot?.data().count ?? 0),
  );
  const allCount = (allSnapshot.data().count ?? 0) + legacyCount;
  const trashCount = trashSnapshot.data().count ?? 0;
  return options.status === "trash" ? trashCount : Math.max(0, allCount - trashCount);
}

export async function countInspirationGalleryItems() {
  const snapshot = await getCountFromServer(collection(db, INSPIRATION_GALLERY_COLLECTION));
  return snapshot.data().count ?? 0;
}

export async function listProductsForPriceManagement(maxItems = 5000, options = {}) {
  const cap = Math.max(1, Math.min(Number(maxItems) || 5000, 5000));
  const pageSize = Math.min(250, cap);
  const allItems = [];
  let lastDoc = null;
  while (allItems.length < cap) {
    const remaining = cap - allItems.length;
    const productsQuery = lastDoc
      ? query(collection(db, "products"), orderBy("updatedAt", "desc"), startAfter(lastDoc), limit(Math.min(pageSize, remaining)))
      : query(collection(db, "products"), orderBy("updatedAt", "desc"), limit(Math.min(pageSize, remaining)));
    const productsSnap = await getDocs(productsQuery);
    if (productsSnap.empty) break;
    const pageItems = productsSnap.docs.map((productDoc) => {
    const data = productDoc.data() ?? {};
    const tags = Array.isArray(data.tags) ? data.tags : data.tag ? [data.tag] : [];
    const galleryImageUrls = productGalleryRefsFromDoc(data);
    const descriptionText = String(data.descriptionText ?? data.description ?? "").trim();
    return {
      id: `products:${productDoc.id}`,
      sourceCollection: "products",
      sourceDocId: productDoc.id,
      productId: productDoc.id,
      title: String(data.title ?? "").trim(),
      description: descriptionText,
      category: String(data.categoryLabel ?? data.category ?? "").trim(),
      categoryId: String(data.categoryId ?? "").trim(),
      subCategory: String(data.subCategoryLabel ?? data.subCategory ?? "").trim(),
      subCategoryId: String(data.subCategoryId ?? "").trim(),
      tag: String(data.tag ?? tags[0] ?? "").trim(),
      tags,
      imageUrl: galleryImageUrls[0] ?? "",
      thumbnailUrl: String(data.thumbnailUrl ?? galleryImageUrls[0] ?? "").trim(),
      galleryImageUrls,
      status: String(data.status ?? "active").trim(),
      price: normalizeListedProductPrice(data.price),
      materialPricePerSqft: normalizeMaterialPricePerSqft(data.materialPricePerSqft),
      materialPricesByPillar: normalizeMaterialPricesByPillar(data.materialPricesByPillar),
      createdBy: String(data.createdBy ?? "").trim(),
      createdByUid: String(data.createdByUid ?? "").trim(),
      createdByEmail: String(data.createdByEmail ?? "").trim().toLowerCase(),
      createdByName: String(data.createdByName ?? "").trim(),
      sku: String(data.sku ?? "").trim(),
    };
    });
    allItems.push(...pageItems);
    if (typeof options?.onBatch === "function") options.onBatch(pageItems, allItems.length);
    lastDoc = productsSnap.docs[productsSnap.docs.length - 1] ?? null;
    if (productsSnap.docs.length < Math.min(pageSize, remaining) || !lastDoc) break;
  }
  return allItems;
}

/**
 * Older gallery imports predate the linked `products/{id}` pricing contract.
 * Create that product record on the first price save and link the gallery row
 * in the same atomic batch so homeowner estimate pages can resolve its rates.
 */
export async function ensureGalleryProductForPriceManagement(row) {
  const existingProductId = String(row?.productId ?? "").trim();
  if (existingProductId) return existingProductId;
  if (row?.sourceCollection === "products") {
    const sourceProductId = String(row?.sourceDocId ?? "").trim();
    if (sourceProductId) return sourceProductId;
  }

  const galleryDocId = String(row?.sourceDocId ?? "").trim();
  if (row?.sourceCollection !== "inspiration_gallery" || !galleryDocId) {
    throw new Error("This gallery item cannot be linked to product pricing.");
  }

  const productRef = doc(collection(db, "products"));
  const galleryRef = doc(db, INSPIRATION_GALLERY_COLLECTION, galleryDocId);
  const imageUrls = Array.isArray(row?.galleryImageUrls)
    ? row.galleryImageUrls.map((value) => String(value ?? "").trim()).filter(Boolean)
    : [];
  const fallbackImage = String(row?.imageUrl ?? "").trim();
  if (!imageUrls.length && fallbackImage) imageUrls.push(fallbackImage);
  const tags = Array.isArray(row?.tags)
    ? row.tags.map((value) => String(value ?? "").trim()).filter(Boolean)
    : String(row?.tag ?? "").trim()
      ? [String(row.tag).trim()]
      : [];
  const descriptionText = String(row?.descriptionText ?? row?.description ?? "").trim();
  const now = serverTimestamp();
  const batch = writeBatch(db);

  batch.set(productRef, {
    title: String(row?.title ?? "Untitled").trim() || "Untitled",
    descriptionText,
    descriptionHtml: normalizeDescriptionHtml(row?.descriptionHtml, descriptionText),
    currency: "PKR",
    tags,
    categoryId: String(row?.categoryId ?? "").trim(),
    categoryLabel: String(row?.category ?? "").trim(),
    subCategoryId: String(row?.subCategoryId ?? "").trim(),
    subCategoryLabel: String(row?.subCategory ?? "").trim(),
    imageUrls,
    imageCodes: imageUrls,
    primaryImageUrl: imageUrls[0] ?? "",
    thumbnailUrl: String(row?.thumbnailUrl ?? imageUrls[0] ?? "").trim(),
    status: String(row?.status ?? "active").trim() || "active",
    source: "admin_price_manager",
    sku: String(row?.sku ?? "").trim(),
    createdBy: String(row?.createdBy ?? "").trim(),
    createdByUid: String(row?.createdByUid ?? "").trim(),
    createdByEmail: String(row?.createdByEmail ?? "").trim().toLowerCase(),
    createdByName: String(row?.createdByName ?? "").trim(),
    createdAt: now,
    updatedAt: now,
  });
  batch.update(galleryRef, { productId: productRef.id, updatedAt: now });
  await batch.commit();
  return productRef.id;
}

export async function listInspirationGalleryItems(maxItems = 500, options = {}) {
  const cap = Math.max(1, Number(maxItems) || 500);
  const pageSize = 500;
  const includeProducts = options?.includeProducts === true;
  const hydrateLinkedProducts = options?.hydrateLinkedProducts !== false;
  const galleryDocs = [];
  let lastGalleryDoc = null;
  while (galleryDocs.length < cap) {
    const pageLimit = Math.min(pageSize, cap - galleryDocs.length);
    const galleryQuery = lastGalleryDoc
      ? query(
          collection(db, INSPIRATION_GALLERY_COLLECTION),
          orderBy("updatedAt", "desc"),
          startAfter(lastGalleryDoc),
          limit(pageLimit),
        )
      : query(
          collection(db, INSPIRATION_GALLERY_COLLECTION),
          orderBy("updatedAt", "desc"),
          limit(pageLimit),
        );
    const galleryRes = await getDocs(galleryQuery);
    if (galleryRes.empty) break;
    galleryDocs.push(...galleryRes.docs);
    lastGalleryDoc = galleryRes.docs[galleryRes.docs.length - 1] ?? null;
    if (galleryRes.docs.length < pageLimit || !lastGalleryDoc) break;
  }

  const galleryItems = galleryDocs.map((d) => {
    const data = d.data();
    const updatedAtMs = typeof data.updatedAt?.toMillis === "function" ? data.updatedAt.toMillis() : 0;
    const galleryImageUrls = inspirationGalleryDocImageRefs(data);
    const primaryImg = galleryImageUrls[0] ?? inspirationGalleryPrimaryImageUrlFromDoc(data);
    const descriptionText = data.descriptionText ?? data.description ?? "";
    return {
      id: `inspiration_gallery:${d.id}`,
      sourceCollection: "inspiration_gallery",
      sourceDocId: d.id,
      title: data.title ?? "",
      description: descriptionText,
      descriptionText,
      descriptionHtml: normalizeDescriptionHtml(data.descriptionHtml, descriptionText),
      category: data.category ?? "",
      categoryId: data.categoryId ?? "",
      subCategory: data.subCategory ?? "",
      subCategoryId: data.subCategoryId ?? "",
      tag: data.tag ?? "",
      tags: Array.isArray(data.tags) ? data.tags : data.tag ? [data.tag] : [],
      categoryTags: Array.isArray(data.categoryTags)
        ? data.categoryTags
        : Array.isArray(data.displayTags)
          ? data.displayTags
          : [],
      searchKeywords: Array.isArray(data.searchKeywords)
        ? data.searchKeywords
        : Array.isArray(data.tags)
          ? data.tags
          : data.tag
            ? [data.tag]
            : [],
      targetApps: Array.isArray(data.targetApps) ? data.targetApps : [],
      imageUrl: primaryImg,
      thumbnailUrl: String(data.thumbnailUrl ?? primaryImg ?? "").trim(),
      galleryImageUrls,
      storagePath: data.storagePath ?? "",
      workingDrawingUrl: String(data.workingDrawingUrl ?? data.working_drawing_url ?? "").trim(),
      workingDrawingStoragePath: String(data.workingDrawingStoragePath ?? "").trim(),
      status: data.status ?? "active",
      source: data.source ?? "",
      productId: data.productId ?? "",
      materialId: data.materialId ?? "",
      materialPricePerSqft: normalizeMaterialPricePerSqft(data.materialPricePerSqft),
      /** Mirrored gallery rows usually omit pillar map; hydrate from linked product in post-pass. */
      materialPricesByPillar: normalizeMaterialPricesByPillar(data.materialPricesByPillar),
      price: normalizeListedProductPrice(data.price),
      createdBy: String(data.createdBy ?? "").trim(),
      createdByUid: String(data.createdByUid ?? "").trim(),
      createdByEmail: String(data.createdByEmail ?? "").trim().toLowerCase(),
      createdByName: String(data.createdByName ?? "").trim(),
      approvedBy: String(data.approvedBy ?? "").trim(),
      approvedByUid: String(data.approvedByUid ?? "").trim(),
      approvedByEmail: String(data.approvedByEmail ?? "").trim().toLowerCase(),
      approvedByName: String(data.approvedByName ?? "").trim(),
      approvedAtMs: typeof data.approvedAt?.toMillis === "function" ? data.approvedAt.toMillis() : 0,
      sku: String(data.sku ?? "").trim(),
      updatedAtMs,
    };
  });

  let merged = galleryItems;

  if (includeProducts) {
    const productDocs = [];
    let lastProductDoc = null;
    while (productDocs.length < cap) {
      const pageLimit = Math.min(pageSize, cap - productDocs.length);
      const productsQuery = lastProductDoc
        ? query(collection(db, "products"), orderBy("updatedAt", "desc"), startAfter(lastProductDoc), limit(pageLimit))
        : query(collection(db, "products"), orderBy("updatedAt", "desc"), limit(pageLimit));
      const productsSnap = await getDocs(productsQuery);
      if (productsSnap.empty) break;
      productDocs.push(...productsSnap.docs);
      lastProductDoc = productsSnap.docs[productsSnap.docs.length - 1] ?? null;
      if (productsSnap.docs.length < pageLimit || !lastProductDoc) break;
    }

    const productItems = productDocs.map((d) => {
      const data = d.data();
      const updatedAtMs = typeof data.updatedAt?.toMillis === "function" ? data.updatedAt.toMillis() : 0;
      const tags = Array.isArray(data.tags) ? data.tags : [];
      const galleryImageUrls = productGalleryRefsFromDoc(data);
      const firstImage = galleryImageUrls[0] ?? "";
      const firstStoragePath = Array.isArray(data.images) ? data.images[0]?.storagePath ?? "" : "";
      const descriptionText = data.descriptionText ?? "";
      return {
        id: `products:${d.id}`,
        sourceCollection: "products",
        sourceDocId: d.id,
        title: data.title ?? "",
        description: descriptionText,
        descriptionText,
        descriptionHtml: normalizeDescriptionHtml(data.descriptionHtml, descriptionText),
        category: data.categoryLabel ?? "",
        categoryId: data.categoryId ?? "",
        subCategory: data.subCategoryLabel ?? "",
        subCategoryId: data.subCategoryId ?? "",
        tag: tags[0] ?? "",
        tags,
        categoryTags: Array.isArray(data.categoryTags)
          ? data.categoryTags
          : Array.isArray(data.displayTags)
            ? data.displayTags
            : [],
        searchKeywords: Array.isArray(data.searchKeywords) ? data.searchKeywords : tags,
        targetApps: ["homeowner"],
        imageUrl: firstImage ?? "",
        thumbnailUrl: String(data.thumbnailUrl ?? firstImage ?? "").trim(),
        galleryImageUrls,
        storagePath: firstStoragePath ?? "",
        workingDrawingUrl: String(data.workingDrawingUrl ?? data.working_drawing_url ?? "").trim(),
        workingDrawingStoragePath: String(data.workingDrawingStoragePath ?? "").trim(),
        status: data.status ?? "active",
        source: data.source ?? "",
        productId: d.id,
        materialId: data.materialId ?? "",
        materialPricePerSqft: normalizeMaterialPricePerSqft(data.materialPricePerSqft),
        materialPricesByPillar: normalizeMaterialPricesByPillar(data.materialPricesByPillar),
        price: normalizeListedProductPrice(data.price),
        createdBy: String(data.createdBy ?? "").trim(),
        createdByUid: String(data.createdByUid ?? "").trim(),
        createdByEmail: String(data.createdByEmail ?? "").trim().toLowerCase(),
        createdByName: String(data.createdByName ?? "").trim(),
        sku: String(data.sku ?? "").trim(),
        updatedAtMs,
      };
    });

    // De-dupe: products uploaded through admin are also mirrored into inspiration_gallery
    // with `productId` set. Prefer the inspiration_gallery document in that case.
    const mirroredProductIds = new Set(
      galleryItems.map((g) => String(g.productId ?? "").trim()).filter(Boolean),
    );
    const dedupedProducts = productItems.filter((p) => !mirroredProductIds.has(String(p.productId ?? "").trim()));

    merged = [...galleryItems, ...dedupedProducts].sort((a, b) => b.updatedAtMs - a.updatedAtMs);
  }

  /** Linked `products/{productId}` for mirrored gallery docs — images + pricing. */
  const productIdsToHydrate = new Set();
  for (const row of merged) {
    if (row.sourceCollection !== "inspiration_gallery") continue;
    const pid = String(row.productId ?? "").trim();
    if (pid) productIdsToHydrate.add(pid);
  }
  /** @type {Map<string, Record<string, unknown>>} */
  const productSnapById = hydrateLinkedProducts
    ? await batchFetchFirestoreDocsById("products", productIdsToHydrate)
    : new Map();

  return merged.map((row) => {
    let galleryImageUrls = Array.isArray(row.galleryImageUrls) ? [...row.galleryImageUrls] : [];
    let materialPricePerSqft = normalizeMaterialPricePerSqft(row.materialPricePerSqft);
    let materialPricesByPillar =
      row.materialPricesByPillar && typeof row.materialPricesByPillar === "object"
        ? { ...normalizeMaterialPricesByPillar(row.materialPricesByPillar) }
        : {};
    let price = normalizeListedProductPrice(row.price);
    let createdBy = String(row.createdBy ?? "").trim();
    let createdByUid = String(row.createdByUid ?? "").trim();
    let createdByEmail = String(row.createdByEmail ?? "").trim().toLowerCase();
    let createdByName = String(row.createdByName ?? "").trim();
    let sku = String(row.sku ?? "").trim();
    let workingDrawingUrl = String(row.workingDrawingUrl ?? "").trim();
    let workingDrawingStoragePath = String(row.workingDrawingStoragePath ?? "").trim();

    if (row.sourceCollection === "inspiration_gallery") {
      const pid = String(row.productId ?? "").trim();
      const productData = pid ? productSnapById.get(pid) : undefined;
      if (productData) {
        const fromProduct = productGalleryRefsFromDoc(productData);
        galleryImageUrls = mergeImageReferenceLists(galleryImageUrls, fromProduct);
        const by = normalizeMaterialPricesByPillar(productData.materialPricesByPillar);
        // The linked product owns pricing, including cleared prices. Gallery
        // mirrors can retain old values after a product price is changed.
        materialPricesByPillar = by;
        materialPricePerSqft =
          resolveMainGateLegacyMaterialPricePerSqftFromMap(by) ??
          normalizeMaterialPricePerSqft(productData.materialPricePerSqft);
        price = normalizeListedProductPrice(productData.price);
        if (!createdBy) {
          createdBy = String(productData.createdBy ?? "").trim();
        }
        if (!createdByUid) {
          createdByUid = String(productData.createdByUid ?? "").trim();
        }
        if (!createdByEmail) {
          createdByEmail = String(productData.createdByEmail ?? "").trim().toLowerCase();
        }
        if (!createdByName) {
          createdByName = String(productData.createdByName ?? "").trim();
        }
        if (!sku) {
          sku = String(productData.sku ?? "").trim();
        }
        if (!workingDrawingUrl) {
          workingDrawingUrl = String(
            productData.workingDrawingUrl ?? productData.working_drawing_url ?? "",
          ).trim();
        }
        if (!workingDrawingStoragePath) {
          workingDrawingStoragePath = String(productData.workingDrawingStoragePath ?? "").trim();
        }
      }
    }

    const imageUrl =
      galleryImageUrls[0] ?? (typeof row.imageUrl === "string" ? row.imageUrl : "") ?? "";
    const thumbnailUrl =
      (typeof row.thumbnailUrl === "string" ? row.thumbnailUrl : "").trim() || imageUrl;

    return {
      ...row,
      imageUrl,
      thumbnailUrl,
      galleryImageUrls,
      materialPricePerSqft,
      materialPricesByPillar,
      price,
      createdBy,
      createdByUid,
      createdByEmail,
      createdByName,
      sku,
      workingDrawingUrl,
      workingDrawingStoragePath,
    };
  });
}

/** Primary image URL from a `products/{id}` document (same rules as gallery merge). */
function pickProductPrimaryImageUrl(data) {
  if (!data || typeof data !== "object") return "";
  const codes = Array.isArray(data.imageCodes) ? data.imageCodes : [];
  const first =
    data.primaryImageCode ??
    codes[0] ??
    data.primaryImageUrl ??
    data.imageUrls?.[0] ??
    (Array.isArray(data.images) ? data.images[0]?.imageCode ?? data.images[0]?.url ?? "" : "");
  return String(first ?? "").trim();
}

/**
 * Resolves a display URL for an inspiration product id saved on a window estimate row.
 * Uses `preview_image_url` in the app payload when present; otherwise loads `products/{id}` or a mirrored gallery row.
 */
export async function getInspirationProductPreviewUrl(productId) {
  const id = String(productId ?? "").trim();
  if (!id) return "";
  try {
    const snap = await getDoc(doc(db, "products", id));
    if (snap.exists()) {
      const url = pickProductPrimaryImageUrl(snap.data() ?? {});
      if (url) return url;
    }
  } catch {
    /* ignore */
  }
  try {
    const q = query(
      collection(db, INSPIRATION_GALLERY_COLLECTION),
      where("productId", "==", id),
      limit(1),
    );
    const s = await getDocs(q);
    if (!s.empty) {
      const data = s.docs[0].data() ?? {};
      return inspirationGalleryPrimaryImageUrlFromDoc(data);
    }
  } catch {
    /* ignore */
  }
  return "";
}

/**
 * Persist `materialPricePerSqft` / `materialPricesByPillar` on `products/{productId}`
 * from Inspiration Gallery editor.
 *
 * @param {string} productId
 * @param {{
 *   mode: "clearAll" | "mainGate" | "legacy";
 *   pillars?: Partial<Record<(typeof MAIN_GATE_MATERIAL_PRICE_KEYS)[number], string>>;
 *   legacyValue?: number | null;
 * }} payload
 */
export async function patchProductMaterialPricing(productId, payload) {
  const id = String(productId ?? "").trim();
  if (!id) throw new Error("Missing product id.");
  const patch = { updatedAt: serverTimestamp() };
  if (!payload || payload.mode === "clearAll") {
    patch.materialPricePerSqft = deleteField();
    patch.materialPricesByPillar = deleteField();
    await updateDoc(doc(db, "products", id), patch);
    return;
  }
  if (payload.mode === "mainGate") {
    const src = payload.pillars ?? {};
    const by = {};
    for (const key of MAIN_GATE_MATERIAL_PRICE_KEYS) {
      const s = String(src[key] ?? "").trim();
      if (!s) continue;
      const n = Number(s);
      if (Number.isNaN(n) || n <= 0) {
        throw new Error("Main Gate material prices must be greater than zero.");
      }
      by[key] = n;
    }
    if (Object.keys(by).length) {
      patch.materialPricesByPillar = by;
    } else {
      patch.materialPricesByPillar = deleteField();
    }
    const leg = resolveMainGateLegacyMaterialPricePerSqftFromMap(by);
    if (leg != null) {
      patch.materialPricePerSqft = leg;
    } else {
      patch.materialPricePerSqft = deleteField();
    }
    await updateDoc(doc(db, "products", id), patch);
    return;
  }
  if (payload.mode === "legacy") {
    patch.materialPricesByPillar = deleteField();
    const v = payload.legacyValue;
    if (v === null || v === undefined) {
      patch.materialPricePerSqft = deleteField();
    } else {
      const n = typeof v === "number" ? v : Number(v);
      if (Number.isNaN(n) || n <= 0) {
        throw new Error("Material price must be greater than zero (PKR / sqft).");
      }
      patch.materialPricePerSqft = n;
    }
    await updateDoc(doc(db, "products", id), patch);
    return;
  }
  throw new Error("Invalid material pricing patch.");
}

/**
 * Update `materialPricePerSqft` on `products/{productId}` (gallery mirror docs do not store it).
 * @param {string} productId
 * @param {number | null | undefined} raw — `null` or `undefined` clears the field
 */
export async function patchProductMaterialPricePerSqft(productId, raw) {
  const id = String(productId ?? "").trim();
  if (!id) throw new Error("Missing product id.");
  const patch = { updatedAt: serverTimestamp() };
  if (raw === null || raw === undefined || raw === "") {
    patch.materialPricePerSqft = deleteField();
  } else {
    const n = typeof raw === "number" ? raw : Number(raw);
    if (Number.isNaN(n) || n <= 0) {
      throw new Error("Material price must be greater than zero (PKR / sqft).");
    }
    patch.materialPricePerSqft = n;
  }
  await updateDoc(doc(db, "products", id), patch);
}

/**
 * Update listed checkout price on `products/{productId}.price` (Architecture cart).
 * @param {string} productId
 * @param {number | null | undefined} raw — `null` or `undefined` clears the field
 */
export async function patchProductListedPrice(productId, raw) {
  const id = String(productId ?? "").trim();
  if (!id) throw new Error("Missing product id.");
  const patch = { updatedAt: serverTimestamp() };
  if (raw === null || raw === undefined || raw === "") {
    patch.price = deleteField();
  } else {
    const n = typeof raw === "number" ? raw : Number(raw);
    if (Number.isNaN(n) || n < 0) throw new Error("Please enter a valid price.");
    patch.price = Math.round(n);
  }
  await updateDoc(doc(db, "products", id), patch);
}

/**
 * @param {string} itemId
 * @param {Record<string, unknown>} fields
 */
export async function updateProductDraft(itemId, fields, options = {}) {
  if (!itemId) throw new Error("Missing draft item id.");
  const sourceDocId = options.sourceDocId || itemId;
  const sourceCollection = options.sourceCollection === "drafts" ? "drafts" : PRODUCT_DRAFTS_COLLECTION;

  const patch = {};
  if (Object.prototype.hasOwnProperty.call(fields, "title")) patch.title = fields.title;
  if (Object.prototype.hasOwnProperty.call(fields, "description")) patch.description = fields.description;
  if (Object.prototype.hasOwnProperty.call(fields, "descriptionText")) patch.descriptionText = fields.descriptionText;
  if (Object.prototype.hasOwnProperty.call(fields, "descriptionHtml")) patch.descriptionHtml = fields.descriptionHtml;
  if (
    Object.prototype.hasOwnProperty.call(patch, "description") ||
    Object.prototype.hasOwnProperty.call(patch, "descriptionText") ||
    Object.prototype.hasOwnProperty.call(patch, "descriptionHtml")
  ) {
    patch.descriptionHtml = normalizeDescriptionHtml(
      patch.descriptionHtml,
      patch.descriptionText ?? patch.description,
    );
  }
  if (Object.prototype.hasOwnProperty.call(fields, "categoryId")) patch.categoryId = fields.categoryId;
  if (Object.prototype.hasOwnProperty.call(fields, "category")) patch.category = fields.category;
  if (Object.prototype.hasOwnProperty.call(fields, "subCategoryId")) patch.subCategoryId = fields.subCategoryId;
  if (Object.prototype.hasOwnProperty.call(fields, "subCategory")) patch.subCategory = fields.subCategory;
  if (Object.prototype.hasOwnProperty.call(fields, "status")) patch.status = fields.status;
  if (Object.prototype.hasOwnProperty.call(fields, "tags")) patch.tags = fields.tags;
  if (Object.prototype.hasOwnProperty.call(fields, "displayTags")) patch.displayTags = fields.displayTags;
  if (Object.prototype.hasOwnProperty.call(fields, "categoryTags")) patch.categoryTags = fields.categoryTags;
  if (Object.prototype.hasOwnProperty.call(fields, "searchKeywords")) patch.searchKeywords = fields.searchKeywords;
  if (Object.prototype.hasOwnProperty.call(fields, "tag")) patch.tag = fields.tag;
  if (Object.prototype.hasOwnProperty.call(fields, "imageUrls")) patch.imageUrls = fields.imageUrls;
  if (Object.prototype.hasOwnProperty.call(fields, "galleryImageUrls")) patch.galleryImageUrls = fields.galleryImageUrls;
  if (Object.prototype.hasOwnProperty.call(fields, "imageUrl")) patch.imageUrl = fields.imageUrl;
  if (Object.prototype.hasOwnProperty.call(fields, "primaryImageUrl")) patch.primaryImageUrl = fields.primaryImageUrl;
  if (Object.prototype.hasOwnProperty.call(fields, "thumbnailUrl")) patch.thumbnailUrl = fields.thumbnailUrl;

  Object.keys(patch).forEach((key) => {
    if (patch[key] === undefined) delete patch[key];
  });

  if (!Object.keys(patch).length) return;
  patch.updatedAt = serverTimestamp();
  await updateDoc(doc(db, sourceCollection, sourceDocId), patch);
}

export async function uploadProductDraftImage({ draftId, file }) {
  const id = String(draftId ?? "").trim();
  if (!id) throw new Error("Missing draft id.");
  if (!(file instanceof File)) throw new Error("Please choose an image file.");
  const imageFile = prepareProductImageFileForUpload(file);
  if (imageFile.size > 10 * 1024 * 1024) throw new Error("Choose an image smaller than 10 MB.");
  const imageBase64 = await new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(String(reader.result).split(",")[1]);
    reader.onerror = () => reject(new Error("Could not read the image."));
    reader.readAsDataURL(imageFile);
  });
  const upload = httpsCallable(functions, "uploadCatalogDraftMedia", { timeout: 120000 });
  return (await upload({draftId: id, imageBase64})).data;
}

/** Uploads the exact technical drawing used by dimensioned Windows estimate PDFs. */
export async function uploadInspirationWorkingDrawing({ itemId, file }) {
  const id = String(itemId ?? "").trim().replace(/[^a-zA-Z0-9._-]/g, "_");
  if (!id) throw new Error("Missing gallery item id.");
  if (!(file instanceof File)) throw new Error("Please choose a working drawing image.");
  const imageFile = prepareProductImageFileForUpload(file);
  const ext = storageExtensionForImage(file, imageFile);
  const path = `inspiration_gallery/${id}/working-drawing/${Date.now()}${ext}`;
  const { url, storagePath } = await uploadFileToStorage({
    file: imageFile,
    path,
    timeoutMs: 120000,
    contentType: imageFile.type || file.type || "image/png",
  });
  return { workingDrawingUrl: url, workingDrawingStoragePath: storagePath };
}

export async function deleteProductDraft(itemId, storagePath, options = {}) {
  const sourceDocId = options.sourceDocId || itemId;
  const sourceCollection = options.sourceCollection === "drafts" ? "drafts" : PRODUCT_DRAFTS_COLLECTION;
  if (!sourceDocId) throw new Error("Missing draft item id.");

  // Delete associated images from storage if storagePath provided
  if (storagePath) {
    try {
      const storageRef = ref(storage, storagePath);
      await deleteObject(storageRef);
    } catch (err) {
      console.warn("Failed to delete storage files:", err);
    }
  }

  // Delete the draft document
  await deleteDoc(doc(db, sourceCollection, sourceDocId));
}

export async function moveProductDraftToTrash(itemId, options = {}) {
  const sourceDocId = options.sourceDocId || itemId;
  const sourceCollection = options.sourceCollection === "drafts" ? "drafts" : PRODUCT_DRAFTS_COLLECTION;
  if (!sourceDocId) throw new Error("Missing draft item id.");
  await updateDoc(doc(db, sourceCollection, sourceDocId), {
    status: "trash",
    previousStatus: options.previousStatus || "draft",
    trashedAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  });
}

export async function restoreProductDraft(itemId, options = {}) {
  const sourceDocId = options.sourceDocId || itemId;
  if (!sourceDocId) throw new Error("Missing draft item id.");
  await updateDoc(doc(db, PRODUCT_DRAFTS_COLLECTION, sourceDocId), {
    status: options.status || "draft",
    previousStatus: deleteField(),
    trashedAt: deleteField(),
    updatedAt: serverTimestamp(),
  });
}

export async function publishProductDraft(itemId, options = {}) {
  const sourceDocId = options.sourceDocId || itemId;
  const sourceCollection = options.sourceCollection === "drafts" ? "drafts" : PRODUCT_DRAFTS_COLLECTION;
  if (!sourceDocId) throw new Error("Missing draft item id.");

  return runTransaction(db, async (transaction) => {
  const draftRef = doc(db, sourceCollection, sourceDocId);
  const draftDoc = await transaction.get(draftRef);
  if (!draftDoc.exists()) {
    throw new Error("Draft not found");
  }

  const draftData = draftDoc.data();
  if (draftData.publishedProductId) return draftData.publishedProductId;
  if (["trash", "rejected"].includes(draftData.status)) {
    throw new Error("Restore this draft to pending before publishing.");
  }
  const productId = `draft_${sourceCollection}_${sourceDocId}`;
  const productRef = doc(db, INSPIRATION_GALLERY_COLLECTION, productId);
  if ((await transaction.get(productRef)).exists()) {
    throw new Error("This draft already has a publication. Refresh before reviewing.");
  }
  const approverMeta = currentAdminActorMeta();
  const description = String(draftData.descriptionText ?? draftData.description ?? "").trim();
  const descriptionHtml = normalizeDescriptionHtml(draftData.descriptionHtml, description);
  const promotedCategory = homeownerPromotedCategoryForRow(draftData);
  const canonicalStorage = homeownerCanonicalStorageFields(
    promotedCategory?.id,
    {
      subCategoryId: draftData.subCategoryId,
      subCategoryLabel:
        draftData.subCategory ?? draftData.subCategoryLabel ?? "",
    },
  );
  const canonicalCategoryTag = homeownerCanonicalCategoryTag(promotedCategory?.id);
  const tags = withHomeownerCategoryContractTags(
    Array.isArray(draftData.tags) ? draftData.tags : draftData.tag ? [draftData.tag] : [],
    {
      promotedId: promotedCategory?.id,
      categoryId: draftData.categoryId,
      subCategoryId: draftData.subCategoryId,
    },
  );
  const draftPrimaryTag = String(draftData.tag ?? "").trim();
  const retainedPrimaryTag = tags.find(
    (tag) => String(tag).trim().toLowerCase() === draftPrimaryTag.toLowerCase(),
  );
  const primaryTag =
    retainedPrimaryTag ??
    canonicalCategoryTag ??
    tags[0] ??
    "";
  const imageUrls = orderedDraftImageUrlsFromDoc(draftData);
  const primaryImageUrl = imageUrls[0] || "";
  const isArchitectureDraft =
    String(draftData.categoryId ?? "").trim().toLowerCase() === "architecture" ||
    String(draftData.category ?? draftData.categoryLabel ?? "").trim().toLowerCase() === "architecture";
  const publishImages = Array.isArray(draftData.images)
    ? draftData.images.map((img) => {
        if (!img || typeof img !== "object" || isArchitectureDraft) return img;
        const { architectureImageKind, lockedUntilPurchase, ...rest } = img;
        void architectureImageKind;
        void lockedUntilPurchase;
        return rest;
      })
    : draftData.images;

  // Move to inspiration_gallery with active status
  const publishData = {
    ...draftData,
    sourceDraftId: sourceDocId,
    sourceDraftCollection: sourceCollection,
    ...(Array.isArray(publishImages) ? { images: publishImages } : {}),
    tag: primaryTag,
    tags,
    ...(canonicalStorage ?? {}),
    description,
    descriptionText: description,
    descriptionHtml,
    imageCode: "",
    imageUrl: primaryImageUrl,
    ...mediaDerivativeFieldsForImageUrl(publishImages, primaryImageUrl),
    ...(imageUrls.length ? { imageUrls, galleryImageUrls: imageUrls } : {}),
    status: "active",
    approvedBy: approverMeta.createdBy,
    approvedByUid: approverMeta.createdByUid,
    approvedByEmail: approverMeta.createdByEmail,
    approvedByName: approverMeta.createdByName,
    approvedAt: serverTimestamp(),
    publishedAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  };

  if (!isArchitectureDraft) {
    delete publishData.architectureImageKinds;
    delete publishData.architectureLayoutLocked;
    delete publishData.architectureImageKind;
    delete publishData.lockedUntilPurchase;
  }

  transaction.set(productRef, publishData);
  transaction.update(draftRef, {
    status: "approved",
    publishedProductId: productId,
    publishedAt: serverTimestamp(),
    reviewedAt: serverTimestamp(),
    reviewedByUid: approverMeta.createdByUid,
    updatedAt: serverTimestamp(),
  });
  return productId;
  });
}

export async function updateInspirationGalleryItem(itemId, fields, options = {}) {
  if (!itemId) throw new Error("Missing gallery item id.");
  const sourceCollection = options.sourceCollection === "products" ? "products" : INSPIRATION_GALLERY_COLLECTION;
  const sourceDocId = options.sourceDocId || itemId;

  if (sourceCollection === "products") {
    const patch = {};
    if (Object.prototype.hasOwnProperty.call(fields, "title")) patch.title = fields.title;
    if (Object.prototype.hasOwnProperty.call(fields, "description")) {
      patch.descriptionText = fields.description;
    }
    if (Object.prototype.hasOwnProperty.call(fields, "descriptionText")) {
      patch.descriptionText = fields.descriptionText;
    }
    if (Object.prototype.hasOwnProperty.call(fields, "descriptionHtml")) {
      patch.descriptionHtml = fields.descriptionHtml;
    }
    if (
      Object.prototype.hasOwnProperty.call(patch, "descriptionText") ||
      Object.prototype.hasOwnProperty.call(patch, "descriptionHtml")
    ) {
      patch.descriptionHtml = normalizeDescriptionHtml(patch.descriptionHtml, patch.descriptionText);
    }
    if (Object.prototype.hasOwnProperty.call(fields, "categoryId")) patch.categoryId = fields.categoryId;
    if (Object.prototype.hasOwnProperty.call(fields, "category")) patch.categoryLabel = fields.category;
    if (Object.prototype.hasOwnProperty.call(fields, "subCategoryId")) patch.subCategoryId = fields.subCategoryId;
    if (Object.prototype.hasOwnProperty.call(fields, "subCategory")) patch.subCategoryLabel = fields.subCategory;
    if (Object.prototype.hasOwnProperty.call(fields, "status")) patch.status = fields.status;
    if (Object.prototype.hasOwnProperty.call(fields, "tags")) patch.tags = fields.tags;
    if (Object.prototype.hasOwnProperty.call(fields, "displayTags")) patch.displayTags = fields.displayTags;
    if (Object.prototype.hasOwnProperty.call(fields, "categoryTags")) patch.categoryTags = fields.categoryTags;
    if (Object.prototype.hasOwnProperty.call(fields, "searchKeywords")) patch.searchKeywords = fields.searchKeywords;
    if (Object.prototype.hasOwnProperty.call(fields, "workingDrawingUrl")) {
      patch.workingDrawingUrl = fields.workingDrawingUrl;
    }
    if (Object.prototype.hasOwnProperty.call(fields, "workingDrawingStoragePath")) {
      patch.workingDrawingStoragePath = fields.workingDrawingStoragePath;
    }
    if (
      !Object.prototype.hasOwnProperty.call(fields, "tags") &&
      Object.prototype.hasOwnProperty.call(fields, "tag")
    ) {
      patch.tags = fields.tag ? [fields.tag] : [];
    }
    if (Object.prototype.hasOwnProperty.call(fields, "materialPricePerSqft")) {
      const raw = fields.materialPricePerSqft;
      if (raw === null || raw === undefined || raw === "") {
        patch.materialPricePerSqft = deleteField();
      } else {
        const n = Number(raw);
        if (!Number.isNaN(n) && n >= 0) patch.materialPricePerSqft = n;
      }
    }
    if (!Object.keys(patch).length) return;
    patch.updatedAt = serverTimestamp();
    await updateDoc(doc(db, "products", sourceDocId), patch);
    return;
  }

  const patch = {};
  const pick = [
    "title",
    "description",
    "descriptionText",
    "descriptionHtml",
    "category",
    "categoryId",
    "subCategory",
    "subCategoryId",
    "tag",
    "tags",
    "displayTags",
    "categoryTags",
    "searchKeywords",
    "targetApps",
    "status",
    "imageUrl",
    "imageCode",
    "imageUrls",
    "thumbnailUrl",
    "storagePath",
    "architectureImageKinds",
    "architectureLayoutLocked",
    "workingDrawingUrl",
    "workingDrawingStoragePath",
  ];
  for (const key of pick) {
    if (Object.prototype.hasOwnProperty.call(fields, key)) {
      patch[key] = fields[key];
    }
  }
  if (
    Object.prototype.hasOwnProperty.call(patch, "descriptionText") ||
    Object.prototype.hasOwnProperty.call(patch, "description") ||
    Object.prototype.hasOwnProperty.call(patch, "descriptionHtml")
  ) {
    patch.descriptionHtml = normalizeDescriptionHtml(
      patch.descriptionHtml,
      patch.descriptionText ?? patch.description,
    );
  }
  if (!Object.keys(patch).length) return;
  patch.updatedAt = serverTimestamp();
  await updateDoc(doc(db, INSPIRATION_GALLERY_COLLECTION, sourceDocId), patch);
}

/**
 * Build ordered slide rows from Firestore product data (prefer `images[]`; fallback to zipped URLs/codes).
 * @param {Record<string, unknown>} data
 * @returns {Record<string, unknown>[]}
 */
function productImageSlidesFromDocData(data) {
  const imgs = Array.isArray(data?.images) ? data.images : [];
  const objects = imgs.filter((im) => im && typeof im === "object");
  if (objects.length > 0) {
    return objects.map((im) => {
      const row = /** @type {Record<string, unknown>} */ (im);
      const rawUrl = String(row.url ?? row.imageCode ?? "").trim();
      const rawCode = String(row.imageCode ?? "").trim();
      return {
        ...row,
        imageCode: rawCode,
        url: rawUrl || rawCode,
        storagePath: String(row.storagePath ?? "").trim(),
        name: String(row.name ?? ""),
        type: String(row.type ?? ""),
        size: typeof row.size === "number" ? row.size : 0,
        external: Boolean(row.external),
        originalUrl: String(row.originalUrl ?? "").trim(),
      };
    });
  }
  const urls = Array.isArray(data?.imageUrls) ? data.imageUrls : [];
  const codes = Array.isArray(data?.imageCodes) ? data.imageCodes : [];
  const n = Math.max(urls.length, codes.length);
  /** @type {Record<string, unknown>[]} */
  const out = [];
  for (let i = 0; i < n; i++) {
    const url = String(urls[i] ?? "").trim();
    const code = String(codes[i] ?? "").trim();
    const display = url || code;
    if (!display) continue;
    out.push({
      imageCode: code,
      url: display,
      storagePath: "",
      name: "",
      type: "",
      size: 0,
      external: false,
      originalUrl: "",
    });
  }
  return out;
}

function productSlideMatchesRef(slide, ref) {
  const r = String(ref ?? "").trim();
  if (!r) return false;
  const u = String(slide.url ?? "").trim();
  const c = String(slide.imageCode ?? "").trim();
  return r === u || r === c;
}

function coerceArchLockBool(value) {
  return value === true || value === 1 || value === "true" || value === "1";
}

/** @param {Record<string, unknown>[]} pool */
function orderProductSlidesByDisplayRefs(pool, orderedDisplayRefs) {
  const refs = Array.isArray(orderedDisplayRefs)
    ? orderedDisplayRefs.map((r) => String(r ?? "").trim()).filter(Boolean)
    : [];
  const picked = [];
  const working = [...pool];
  for (const ref of refs) {
    const ix = working.findIndex((s) => productSlideMatchesRef(s, ref));
    if (ix >= 0) {
      picked.push(working[ix]);
      working.splice(ix, 1);
    }
  }
  return [...picked, ...working];
}

/**
 * Applies Architecture gallery metadata for homeowner blur-until-checkout (layout_plan slots after hero).
 * Writes per-row `architectureImageKind`, `lockedUntilPurchase`, and root `architectureImageKinds` /
 * `architectureLayoutLocked` aligned to `imageUrls` order.
 *
 * @param {string} productId
 * @param {string[]} orderedDisplayRefs
 * @param {Record<string, boolean | unknown>} [lockByDisplayRef] thumbnail URL → locked (hero URL ignored)
 * @returns {Promise<{ architectureImageKinds: string[]; architectureLayoutLocked: boolean[] } | null>}
 */
export async function syncProductArchitectureGalleryMetadata(productId, orderedDisplayRefs, lockByDisplayRef) {
  const id = String(productId ?? "").trim();
  if (!id) throw new Error("Missing product id.");
  const refs = Array.isArray(orderedDisplayRefs)
    ? orderedDisplayRefs.map((r) => String(r ?? "").trim()).filter(Boolean)
    : [];
  if (!refs.length) return null;

  const snap = await getDoc(doc(db, "products", id));
  if (!snap.exists()) throw new Error("Product not found.");
  const data = snap.data() ?? {};
  const pool = productImageSlidesFromDocData(data);
  if (!pool.length) return null;

  const newSlidesOrdered = orderProductSlidesByDisplayRefs(pool, refs);
  if (!newSlidesOrdered.length) return null;

  const locksMap = lockByDisplayRef && typeof lockByDisplayRef === "object" ? lockByDisplayRef : {};

  const enriched = newSlidesOrdered.map((raw, slideIndex) => {
    const s = raw && typeof raw === "object" ? { ...raw } : {};
    const refDisplay = String(s.url ?? s.imageCode ?? "").trim();
    if (slideIndex === 0) {
      s.architectureImageKind = "front_elevation";
      s.lockedUntilPurchase = false;
      return s;
    }
    s.architectureImageKind = "layout_plan";
    const wantLock = !!(refDisplay && coerceArchLockBool(locksMap[refDisplay]));
    s.lockedUntilPurchase = wantLock;
    return s;
  });

  const imageUrls = enriched.map((s) => String(s.url || s.imageCode || "").trim()).filter(Boolean);
  const architectureImageKinds = enriched.map((_, i) => (i === 0 ? "front_elevation" : "layout_plan"));
  const architectureLayoutLocked = enriched.map((s, i) =>
    i === 0 ? false : coerceArchLockBool(s.lockedUntilPurchase),
  );
  const primaryUrl = imageUrls[0] || "";

  await updateDoc(doc(db, "products", id), {
    images: enriched,
    imageCodes: imageUrls,
    imageUrls,
    primaryImageUrl: primaryUrl,
    primaryImageCode: "",
    architectureImageKinds,
    architectureLayoutLocked,
    updatedAt: serverTimestamp(),
  });

  return { architectureImageKinds, architectureLayoutLocked };
}

/** Hydrate Inspiration Gallery Architecture edit modal (locks keyed by thumbnail URL). */
export async function getArchitectureLayoutLockMap(productId, orderedUrls) {
  const id = String(productId ?? "").trim();
  if (!id || !Array.isArray(orderedUrls)) return {};

  /** @type {Record<string, boolean>} */
  const map = {};

  let snap = null;
  try {
    snap = await getDoc(doc(db, "products", id));
  } catch {
    return {};
  }
  if (!snap.exists()) return {};

  const data = snap.data() ?? {};
  const refs = orderedUrls.map((u) => String(u ?? "").trim()).filter(Boolean);
  if (!refs.length) return {};

  const rootKinds = data.architectureImageKinds;
  const rootLocks = data.architectureLayoutLocked;

  const rootMatches =
    Array.isArray(rootKinds) &&
    rootKinds.length >= refs.length &&
    Array.isArray(rootLocks) &&
    rootLocks.length >= refs.length;

  if (rootMatches) {
    for (let i = 1; i < refs.length; i++) {
      const ru = refs[i];
      const k = String(rootKinds[i] ?? "").trim().toLowerCase();
      map[ru] = k === "layout_plan" && coerceArchLockBool(rootLocks[i]);
    }
    return map;
  }

  const pool = productImageSlidesFromDocData(data);
  for (let i = 1; i < refs.length; i++) {
    const ru = refs[i];
    const slide = pool.find((s) => productSlideMatchesRef(s, ru));
    if (!slide || typeof slide !== "object") {
      map[ru] = false;
      continue;
    }
    const k = String(slide.architectureImageKind ?? "").trim().toLowerCase();
    map[ru] = k === "layout_plan" && coerceArchLockBool(slide.lockedUntilPurchase);
  }
  return map;
}

/**
 * Save `products/{productId}` gallery fields to exactly match `orderedDisplayRefs`.
 * Refs that do not match an existing slide are skipped, which allows edits to remove saved images.
 *
 * @param {string} productId
 * @param {string[]} orderedDisplayRefs
 */
export async function reorderProductGalleryImages(productId, orderedDisplayRefs) {
  const id = String(productId ?? "").trim();
  if (!id) throw new Error("Missing product id.");
  const refs = Array.isArray(orderedDisplayRefs)
    ? orderedDisplayRefs.map((r) => String(r ?? "").trim()).filter(Boolean)
    : [];
  if (!refs.length) throw new Error("A product must keep at least one image.");

  const snap = await getDoc(doc(db, "products", id));
  if (!snap.exists()) throw new Error("Product not found.");
  const data = snap.data() ?? {};
  const pool = productImageSlidesFromDocData(data);
  if (!pool.length) return;

  const newSlides = [];
  const working = [...pool];
  for (const displayRef of refs) {
    const index = working.findIndex((slide) => productSlideMatchesRef(slide, displayRef));
    if (index < 0) continue;
    newSlides.push(working[index]);
    working.splice(index, 1);
  }
  if (!newSlides.length) throw new Error("None of the selected images exist on this product.");

  const imageUrls = newSlides.map((s) => String(s.url || s.imageCode || "").trim()).filter(Boolean);
  const imageCodes = imageUrls;
  const primaryUrl = imageUrls[0] || "";

  const productPatch = {
    images: newSlides,
    imageCodes,
    imageUrls,
    imageUrl: primaryUrl,
    primaryImageUrl: primaryUrl,
    primaryImageCode: "",
    ...mediaDerivativeFields(newSlides[0], primaryUrl),
    updatedAt: serverTimestamp(),
  };

  const architectureGallery =
    String(data.categoryId ?? "").trim() === "architecture" ||
    Array.isArray(data.architectureImageKinds);
  if (architectureGallery) {
    productPatch.architectureImageKinds = newSlides.map((_, index) =>
      index === 0 ? "front_elevation" : "layout_plan",
    );
    productPatch.architectureLayoutLocked = newSlides.map((slide, index) =>
      index === 0 ? false : coerceArchLockBool(slide.lockedUntilPurchase),
    );
  }

  const mirrorSnapshot = await getDocs(
    query(collection(db, INSPIRATION_GALLERY_COLLECTION), where("productId", "==", id)),
  );
  const retainedStoragePaths = new Set(
    newSlides.map((slide) => String(slide.storagePath ?? "").trim()).filter(Boolean),
  );
  const removedStoragePaths = working
    .map((slide) => String(slide.storagePath ?? "").trim())
    .filter(
      (path) =>
        path &&
        !retainedStoragePaths.has(path) &&
        (path.startsWith("products/") || path.startsWith("inspiration_gallery/")),
    );
  const batch = writeBatch(db);
  batch.update(doc(db, "products", id), productPatch);
  mirrorSnapshot.docs.forEach((mirrorDoc) => {
    const mirrorPatch = {
      imageCode: "",
      imageUrl: primaryUrl,
      ...mediaDerivativeFields(newSlides[0], primaryUrl),
      imageUrls,
      storagePath: String(newSlides[0]?.storagePath ?? ""),
      updatedAt: serverTimestamp(),
    };
    if (architectureGallery) {
      mirrorPatch.architectureImageKinds = productPatch.architectureImageKinds;
      mirrorPatch.architectureLayoutLocked = productPatch.architectureLayoutLocked;
    }
    batch.update(mirrorDoc.ref, mirrorPatch);
  });
  await batch.commit();
  await Promise.all(
    removedStoragePaths.map(async (path) => {
      try {
        await deleteObject(ref(storage, path));
      } catch {
        // Database removal succeeded; ignore missing or already-removed Storage objects.
      }
    }),
  );
}

/**
 * Upload a new image for an existing gallery row; optionally removes prior file under `inspiration_gallery/`.
 * @param {string} itemId
 * @param {File} file
 * @param {string} [previousStoragePath]
 */
export async function replaceInspirationGalleryImage(itemId, file, previousStoragePath, options = {}) {
  if (!itemId || !file) throw new Error("Missing item or file.");
  if (options.sourceCollection === "products") {
    throw new Error("Replace image is only available for inspiration_gallery items.");
  }
  const sourceDocId = options.sourceDocId || itemId;
  const imageFile = prepareProductImageFileForUpload(file);
  const ext = storageExtensionForImage(file, imageFile);
  const path = `inspiration_gallery/${sourceDocId}/${Date.now()}${ext}`;
  const { url, storagePath } = await uploadFileToStorage({
    file: imageFile,
    path,
    timeoutMs: 120000,
    contentType: imageFile.type || file.type || "image/jpeg",
  });

  const galleryRef = doc(db, INSPIRATION_GALLERY_COLLECTION, sourceDocId);
  const gallerySnapshot = await getDoc(galleryRef);
  const galleryData = gallerySnapshot.exists() ? gallerySnapshot.data() ?? {} : {};
  const previousImageUrl = String(options.previousImageUrl ?? "").trim();
  const galleryUrls = inspirationGalleryDocImageRefs(galleryData);
  const galleryReplaceIndex = Math.max(
    0,
    galleryUrls.findIndex((imageRef) => imageRef === previousImageUrl),
  );
  if (galleryUrls.length) galleryUrls[galleryReplaceIndex] = url;
  else galleryUrls.push(url);

  const galleryPatch = {
    imageCode: "",
    imageUrl: url,
    ...mediaDerivativeFields(
      { storagePath, type: imageFile.type || file.type, size: imageFile.size },
      url,
    ),
    imageUrls: galleryUrls,
    storagePath,
    updatedAt: serverTimestamp(),
  };

  const productId = String(options.productId ?? galleryData.productId ?? "").trim();
  let replacedStoragePath = "";
  if (productId) {
    const productRef = doc(db, "products", productId);
    const productSnapshot = await getDoc(productRef);
    if (productSnapshot.exists()) {
      const slides = productImageSlidesFromDocData(productSnapshot.data() ?? {});
      let replaceIndex = slides.findIndex((slide) =>
        productSlideMatchesRef(slide, previousImageUrl),
      );
      if (replaceIndex < 0) replaceIndex = 0;
      const replacementSlide = {
        ...(slides[replaceIndex] ?? {}),
        imageCode: "",
        url,
        storagePath,
        name: file.name,
        type: imageFile.type || file.type || "image/jpeg",
        size: imageFile.size || file.size || 0,
        external: false,
        originalUrl: "",
      };
      if (slides.length) {
        replacedStoragePath = String(slides[replaceIndex]?.storagePath ?? "").trim();
        slides[replaceIndex] = replacementSlide;
      } else {
        slides.push(replacementSlide);
      }

      const productUrls = slides
        .map((slide) => String(slide.url || slide.imageCode || "").trim())
        .filter(Boolean);
      const primaryUrl = productUrls[0] || url;
      const mirrorSnapshot = await getDocs(
        query(collection(db, INSPIRATION_GALLERY_COLLECTION), where("productId", "==", productId)),
      );
      const batch = writeBatch(db);
      batch.update(productRef, {
        images: slides,
        imageCodes: productUrls,
        imageUrls: productUrls,
        imageUrl: primaryUrl,
        primaryImageCode: "",
        primaryImageUrl: primaryUrl,
        ...mediaDerivativeFields(slides[0], primaryUrl),
        updatedAt: serverTimestamp(),
      });
      mirrorSnapshot.docs.forEach((mirrorDoc) => {
        batch.update(mirrorDoc.ref, {
          imageCode: "",
          imageUrl: primaryUrl,
          ...mediaDerivativeFields(slides[0], primaryUrl),
          imageUrls: productUrls,
          storagePath: String(slides[0]?.storagePath ?? ""),
          updatedAt: serverTimestamp(),
        });
      });
      if (!mirrorSnapshot.docs.some((mirrorDoc) => mirrorDoc.id === sourceDocId)) {
        batch.update(galleryRef, galleryPatch);
      }
      await batch.commit();
    } else {
      await updateDoc(galleryRef, galleryPatch);
    }
  } else {
    await updateDoc(galleryRef, galleryPatch);
  }

  const prev = replacedStoragePath || String(previousStoragePath ?? "").trim();
  if (prev.startsWith("inspiration_gallery/") || prev.startsWith("products/")) {
    try {
      await deleteObject(ref(storage, prev));
    } catch {
      // Ignore missing or permission edge cases.
    }
  }
}

/**
 * Recursively delete every object under a Storage prefix. Web SDK `listAll`
 * only returns one level; subfolders surface in `prefixes` and must be walked.
 * Returns the count of objects successfully deleted. Never throws — per-file
 * failures are logged and counted as 0.
 */
async function _deleteStorageFolderRecursive(prefix) {
  let total = 0;
  let listing;
  try {
    listing = await listAll(ref(storage, prefix));
  } catch (err) {
    console.warn(`[deleteProduct] listAll failed for prefix ${prefix}:`, err);
    return 0;
  }
  await Promise.all(
    listing.items.map(async (itemRef) => {
      try {
        await deleteObject(itemRef);
        total++;
      } catch (err) {
        console.warn(`[deleteProduct] deleteObject failed for ${itemRef.fullPath}:`, err);
      }
    }),
  );
  for (const subPrefix of listing.prefixes) {
    total += await _deleteStorageFolderRecursive(`${subPrefix.fullPath}/`);
  }
  return total;
}

/**
 * Delete Firestore doc and remove Storage object when path is under admin-owned prefixes.
 *
 * For `sourceCollection === "products"` the order is:
 *   1. Delete the `products/{id}` Firestore doc (source of truth — must succeed).
 *   2. Best-effort: recursively wipe `products/{slug}/{productId}/` in Storage
 *      (catches both the originals and the generated `thumbnails/` subfolder),
 *      sweep any explicit legacy paths from `images[].storagePath`, then also
 *      try the predicted `products/thumbnails/{stem}_400x400.jpeg` companion
 *      for each legacy flat upload at `products/{filename}.{ext}`.
 *   3. Best-effort: delete the matching `inspiration_gallery` mirror doc(s)
 *      and any inspiration-gallery-owned storage objects they reference.
 *
 * Cleanup steps 2 and 3 never throw — the product is already "deleted" from
 * the admin's perspective once step 1 succeeds.
 *
 * @param {string|object} itemOrId
 * @param {string} [storagePath]
 * @param {{ sourceCollection?: string, sourceDocId?: string }} [options]
 */
export async function deleteInspirationGalleryItem(itemOrId, storagePath, options = {}) {
  const item = typeof itemOrId === "object" && itemOrId ? itemOrId : null;
  const sourceCollection =
    options.sourceCollection ??
    item?.sourceCollection ??
    INSPIRATION_GALLERY_COLLECTION;
  const sourceDocId = options.sourceDocId ?? item?.sourceDocId ?? (item ? item.id : itemOrId);
  if (!sourceDocId) throw new Error("Missing gallery item id.");

  if (sourceCollection === "products") {
    const productSnap = await getDoc(doc(db, "products", sourceDocId));
    const product = productSnap.exists() ? productSnap.data() : null;

    // Every storage path we know about: explicit images[] + optional fallback.
    const knownStoragePaths = new Set();
    const fallbackPath = String(storagePath ?? item?.storagePath ?? "").trim();
    if (fallbackPath) knownStoragePaths.add(fallbackPath);
    if (Array.isArray(product?.images)) {
      product.images.forEach((img) => {
        const p = String(img?.storagePath ?? "").trim();
        if (p) knownStoragePaths.add(p);
      });
    }

    // Derive the folder prefix `products/{slug}/{productId}/` from the first
    // known nested path; falls back to null for legacy flat uploads at
    // `products/{filename}.png`. When non-null this wipes the originals AND
    // the generated `thumbnails/` subfolder in one recursive call.
    let folderPrefix = null;
    for (const p of knownStoragePaths) {
      const segs = p.split("/");
      if (segs.length >= 4 && segs[0] === "products" && segs[2] === sourceDocId) {
        folderPrefix = `${segs[0]}/${segs[1]}/${segs[2]}/`;
        break;
      }
    }

    // STEP 1 — Firestore source-of-truth deletion. Must succeed; throws on failure.
    await deleteDoc(doc(db, "products", sourceDocId));

    // STEP 2 — Storage cleanup. Best-effort: log on failure, never throw.
    try {
      let deletedCount = 0;
      if (folderPrefix) {
        deletedCount += await _deleteStorageFolderRecursive(folderPrefix);
      }
      for (const p of knownStoragePaths) {
        if (!p.startsWith("products/") && !p.startsWith("inspiration_gallery/")) continue;
        // Skip paths already covered by the recursive folder wipe above.
        if (folderPrefix && p.startsWith(folderPrefix)) continue;
        try {
          await deleteObject(ref(storage, p));
          deletedCount++;
        } catch {
          // Object already gone or never existed — keep going.
        }
      }
      // Legacy flat uploads at `products/{filename}.{ext}` have their generated
      // thumbnail at `products/thumbnails/{stem}_400x400.jpeg`. The recursive
      // wipe can't cover that path (it's a shared folder), so delete per-file.
      for (const p of knownStoragePaths) {
        const segs = p.split("/");
        if (segs.length !== 2 || segs[0] !== "products") continue;
        const filename = segs[1];
        const dot = filename.lastIndexOf(".");
        if (dot <= 0) continue;
        const stem = filename.slice(0, dot);
        const thumbPath = `products/thumbnails/${stem}_400x400.jpeg`;
        try {
          await deleteObject(ref(storage, thumbPath));
          deletedCount++;
        } catch {
          // Thumbnail never generated, already removed, or path mismatch — ignore.
        }
      }
      console.log(`[deleteProduct] Deleted ${deletedCount} Storage file(s) for product ${sourceDocId}`);
    } catch (err) {
      console.warn(`[deleteProduct] Storage cleanup failed for product ${sourceDocId}:`, err);
    }

    // STEP 3 — Inspiration-gallery mirror cleanup. Best-effort: log on failure, never throw.
    try {
      const gallerySnap = await getDocs(
        query(
          collection(db, INSPIRATION_GALLERY_COLLECTION),
          where("productId", "==", sourceDocId),
        ),
      );
      await Promise.all(
        gallerySnap.docs.map(async (d) => {
          const linkedPath = String(d.data()?.storagePath ?? "").trim();
          if (linkedPath.startsWith("inspiration_gallery/")) {
            try {
              await deleteObject(ref(storage, linkedPath));
            } catch {
              // Object already gone — keep going.
            }
          }
          await deleteDoc(doc(db, INSPIRATION_GALLERY_COLLECTION, d.id));
        }),
      );
      console.log(`[deleteProduct] Deleted ${gallerySnap.size} inspiration_gallery mirror doc(s) for ${sourceDocId}`);
    } catch (err) {
      console.warn(`[deleteProduct] inspiration_gallery cleanup failed for product ${sourceDocId}:`, err);
    }

    return;
  }

  const path = String(storagePath ?? item?.storagePath ?? "").trim();
  if (path.startsWith("inspiration_gallery/") || path.startsWith("products/")) {
    try {
      await deleteObject(ref(storage, path));
    } catch {
      // Continue even if object already removed.
    }
  }
  await deleteDoc(doc(db, INSPIRATION_GALLERY_COLLECTION, sourceDocId));
}

export async function uploadProduct(files, metadata = {}) {
  const catalogMetadata = canonicalizeHomeownerCatalogMetadata(metadata);
  const list = Array.isArray(files) ? files.filter(Boolean) : files ? [files] : [];
  const external = Array.isArray(metadata.externalImageUrls)
    ? metadata.externalImageUrls.filter(Boolean).map((u) => String(u).trim()).filter(Boolean)
    : [];
  if (!list.length && !external.length) {
    throw new Error("Please choose at least one image file.");
  }

  const signal = metadata.signal;
  const onUploadProgress =
    typeof metadata.onProgress === "function" ? metadata.onProgress : undefined;
  const onUploadFailure =
    typeof metadata.onUploadFailure === "function" ? metadata.onUploadFailure : undefined;
  const uploadTimeoutMs =
    typeof metadata.timeoutMs === "number" && Number.isFinite(metadata.timeoutMs) && metadata.timeoutMs > 0
      ? metadata.timeoutMs
      : 480000;
  const uploadProgressKeys = Array.isArray(metadata.uploadProgressKeys) ? metadata.uploadProgressKeys : null;

  const productRef = doc(collection(db, "products"));
  const productId = productRef.id;

  const titleForSegment =
    typeof metadata.title === "string" && metadata.title.trim().length > 0
      ? metadata.title.trim()
      : list[0]?.name || "untitled";
  const titleSegment = slugifyId(titleForSegment.slice(0, 140)) || "untitled";

  uploadDebug("uploadProduct begin", {
    productId,
    fileCount: list.length,
    titleSegment,
    timeoutMs: uploadTimeoutMs,
  });
  const actorMeta = currentAdminActorMeta();

  const totalFiles = list.length;
  /** Same gallery index order `0 .. n` as before (paths use `fileIndex`). Parallel uploads shorten total wall time vs sequential. */
  const rows = await Promise.all(
    list.map((file, fileIndex) =>
      (async () => {
        if (signal?.aborted) {
          throw new DOMException("Upload aborted.", "AbortError");
        }
        const fileKey =
          uploadProgressKeys &&
          fileIndex < uploadProgressKeys.length &&
          uploadProgressKeys[fileIndex] != null &&
          String(uploadProgressKeys[fileIndex]).trim() !== ""
            ? String(uploadProgressKeys[fileIndex])
            : `${file.name}-${file.size}-${file.lastModified}`;
        try {
          const uploadFileBlob = prepareProductImageFileForUpload(file);
          const ext = storageExtensionForImage(file, uploadFileBlob);
          const safeStem = slugifyId(file.name.replace(/\.[^.]+$/, "")) || `image_${fileIndex}`;
          const path = `products/${titleSegment}/${productId}/gallery/${fileIndex}_${safeStem}${ext}`;
          uploadDebug("file slice", {
            productId,
            fileIndex,
            name: file.name,
            bytes: file.size,
            storagePath: path,
          });
          const { url, storagePath } = await uploadFileToStorage({
            file: uploadFileBlob,
            path,
            timeoutMs: uploadTimeoutMs,
            contentType:
              uploadFileBlob && typeof uploadFileBlob === "object" && "type" in uploadFileBlob && uploadFileBlob.type
                ? uploadFileBlob.type
                : file.type || "image/jpeg",
            signal,
            preferSimpleUploadIfSmall: true,
            onProgress:
              onUploadProgress != null
                ? (rawPct) => {
                    const pct = Math.min(100, Math.max(0, Math.round(Number(rawPct) || 0)));
                    const safeIdx = Math.min(Math.max(fileIndex, 0), Math.max(totalFiles - 1, 0));
                    onUploadProgress({ fileKey, fileIndex: safeIdx, totalFiles, percent: pct });
                  }
                : undefined,
          });
          uploadDebug("Storage slice ok", { productId, fileIndex, storagePath });
          return {
            idx: fileIndex,
            row: {
              imageCode: "",
              url,
              storagePath,
              name: file.name,
              type: file.type,
              size: file.size,
            },
          };
        } catch (err) {
          if (!isStorageOrAbortCancelledError(err)) {
            const message = String(err?.message ?? err ?? "Upload failed.");
            onUploadFailure?.({ fileKey, fileIndex, message });
          }
          throw err;
        }
      })(),
    ),
  );
  rows.sort((a, b) => a.idx - b.idx);
  const uploaded = rows.map((r) => r.row);

  const archKindsRaw = metadata.architectureImageKinds;
  const archKindsAligned =
    Array.isArray(archKindsRaw) && archKindsRaw.length === list.length
      ? archKindsRaw.map((k) => String(k ?? "").trim())
      : null;
  const archLocksRaw = metadata.architectureLayoutLockedFlags;
  const archLocksAligned =
    archKindsAligned !== null &&
    Array.isArray(archLocksRaw) &&
    archLocksRaw.length === list.length
      ? archLocksRaw.map(Boolean)
      : archKindsAligned !== null
        ? list.map(() => false)
        : null;

  const externalAsImages = [];
  for (const url of external) {
    externalAsImages.push({
      imageCode: "",
      url,
      storagePath: "",
      name: "",
      type: "external",
      size: 0,
      external: true,
      originalUrl: url,
    });
  }

  const allSlides = [...uploaded, ...externalAsImages];
  const rawPrimaryIdx = metadata.primaryImageIndex;
  const primaryIdx =
    typeof rawPrimaryIdx === "number" && !Number.isNaN(rawPrimaryIdx)
      ? Math.max(0, Math.floor(rawPrimaryIdx))
      : 0;
  const primary = allSlides[primaryIdx] ?? allSlides[0];
  const primaryUrl = primary?.url || "";

  const imageCodes = allSlides.map((s) => s.url || s.imageCode).filter(Boolean);
  const imageUrls = allSlides.map((s) => s.url || s.imageCode).filter(Boolean);

  const rawMat = metadata.materialPricePerSqft;
  const materialPricePerSqft =
    typeof rawMat === "number" && !Number.isNaN(rawMat) && rawMat >= 0 ? rawMat : null;

  /** Main Gate multi-path rates: keyed by pillar id (`with_ms_pillar`, …). Optional. */
  let materialPricesByPillar = undefined;
  const rawBy = metadata.materialPricesByPillar;
  if (rawBy != null && typeof rawBy === "object" && !Array.isArray(rawBy)) {
    /** @type {Record<string, number>} */
    const cleaned = {};
    for (const [k, val] of Object.entries(rawBy)) {
      const key = String(k ?? "").trim();
      if (!key) continue;
      const n =
        typeof val === "number" ? val : Number(typeof val === "string" ? val.trim() : val);
      if (!Number.isNaN(n) && n >= 0) cleaned[key] = n;
    }
    if (Object.keys(cleaned).length > 0) materialPricesByPillar = cleaned;
  }

  const payload = {
    title: metadata.title ?? list[0]?.name ?? "Untitled",
    descriptionText: metadata.descriptionText ?? "",
    descriptionHtml: normalizeDescriptionHtml(
      metadata.descriptionHtml,
      metadata.descriptionText,
    ),
    price: typeof metadata.price === "number" ? metadata.price : null,
    materialPricePerSqft,
    ...(materialPricesByPillar !== undefined ? { materialPricesByPillar } : {}),
    currency: metadata.currency ?? "PKR",
    tags: Array.isArray(catalogMetadata.tags) ? catalogMetadata.tags : [],
    categoryId: catalogMetadata.categoryId ?? "",
    category:
      catalogMetadata.category ?? catalogMetadata.categoryLabel ?? "",
    categoryLabel: catalogMetadata.categoryLabel ?? "",
    subCategoryId: catalogMetadata.subCategoryId ?? "",
    subCategory:
      catalogMetadata.subCategory ?? catalogMetadata.subCategoryLabel ?? "",
    subCategoryLabel: catalogMetadata.subCategoryLabel ?? "",
    materialId: metadata.materialId ?? "",
    imageCodes,
    imageUrls,
    images: allSlides.map((s, i) => ({
      imageCode: s.imageCode || "",
      url: s.url || s.imageCode || "",
      storagePath: s.storagePath ?? "",
      name: s.name ?? "",
      type: s.type ?? "",
      size: s.size ?? 0,
      external: Boolean(s.external),
      originalUrl: s.originalUrl ?? "",
      ...(archKindsAligned !== null && i < archKindsAligned.length
        ? {
            architectureImageKind: archKindsAligned[i],
            lockedUntilPurchase: Boolean(
              archLocksAligned?.[i] &&
                archKindsAligned[i] === "layout_plan",
            ),
          }
        : {}),
    })),
    primaryImageCode: "",
    primaryImageUrl: primaryUrl,
    ...mediaDerivativeFields(primary, primaryUrl),
    status: "active",
    source: "admin_panel",
    sku: String(metadata.sku ?? "").trim(),
    ...actorMeta,
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    ...(archKindsAligned !== null
      ? {
          architectureImageKinds: archKindsAligned,
          architectureLayoutLocked: archLocksAligned ?? [],
        }
      : {}),
  };

  try {
    uploadDebug("Firestore setDoc start", { productId });
    await withTimeout(setDoc(productRef, payload), 30000, "FIRESTORE_SETDOC_TIMEOUT: Saving product timed out.");
    uploadDebug("Firestore setDoc ok", { productId });
  } catch (e) {
    const paths = uploaded.map((u) => String(u.storagePath ?? "").trim()).filter(Boolean);
    uploadDebug("Firestore setDoc FAILED after Storage success", {
      productId,
      paths,
      error: e,
    });
    const err = new Error(
      `Images were uploaded to Storage, but saving the Firestore product document failed (${String(e?.message ?? e)}). ` +
        `You may need to delete orphan files manually. Draft product id (unused): ${productId}. Paths: ${paths.join(", ") || "(none)"}.`,
    );
    err.code = "FIRESTORE_AFTER_STORAGE";
    err.productId = productId;
    err.storagePaths = paths;
    err.firestorePhase = "setDoc";
    err.cause = e;
    throw err;
  }

  const _galleryTags = Array.isArray(payload.tags) ? payload.tags : [];
  const _categoryFallbackLabel = payload.categoryLabel || payload.categoryId || "General";
  const _subCategoryFallbackLabel = payload.subCategoryLabel || payload.subCategoryId || "";
  const primarySlide = allSlides[primaryIdx] ?? allSlides[0];
  const galleryMirrorBase = {
    title: payload.title,
    description: String(payload.descriptionText ?? "").slice(0, 800),
    descriptionText: payload.descriptionText,
    descriptionHtml: payload.descriptionHtml,
    category: _categoryFallbackLabel,
    categoryId: payload.categoryId,
    subCategory: _subCategoryFallbackLabel,
    subCategoryId: payload.subCategoryId ?? "",
    tag: _galleryTags.length ? _galleryTags[0] : _subCategoryFallbackLabel || _categoryFallbackLabel,
    tags: _galleryTags,
    targetApps: ["homeowner"],
    source: "admin_panel",
    productId,
    materialId: payload.materialId ?? "",
    imageCode: "",
    imageUrl: primaryUrl,
    ...mediaDerivativeFields(primarySlide, primaryUrl),
    imageUrls: payload.imageUrls,
    storagePath: primarySlide?.storagePath ? String(primarySlide.storagePath) : "",
    status: "active",
    sku: payload.sku,
    ...actorMeta,
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    ...(archKindsAligned !== null
      ? {
          architectureImageKinds: archKindsAligned,
          architectureLayoutLocked: archLocksAligned ?? [],
        }
      : {}),
  };

  // Mirror every product upload into inspiration_gallery so the homeowner app
  // gallery shows all admin-uploaded products regardless of category.
  if (payload.categoryId) {
    try {
      uploadDebug("Firestore inspiration_gallery addDoc start", { productId });
      await withTimeout(
        addDoc(collection(db, INSPIRATION_GALLERY_COLLECTION), galleryMirrorBase),
        30000,
        "FIRESTORE_INSPIRATION_TIMEOUT: Saving to inspiration gallery timed out.",
      );
      uploadDebug("Firestore inspiration_gallery addDoc ok", { productId });
    } catch (e) {
      uploadDebug("Firestore inspiration_gallery FAILED after product saved", {
        productId,
        error: e,
      });
      const err = new Error(
        `The product was saved, but syncing to Inspiration Gallery failed (${String(e?.message ?? e)}). ` +
          `Your product appears in Catalog; gallery list may not update until resolved. Product id: ${productId}.`,
      );
      err.code = "FIRESTORE_INSPIRATION_MIRROR";
      err.productId = productId;
      err.firestorePhase = "addDoc:inspiration_gallery";
      err.cause = e;
      throw err;
    }
  }

  uploadDebug("uploadProduct complete", { productId });
  return productRef;
}

/**
 * One-time migration: copies every document in `products` that is NOT yet
 * represented in `inspiration_gallery` (matched by `productId`) into
 * `inspiration_gallery` so the homeowner app can discover them.
 *
 * Returns { synced: number, skipped: number, errors: string[] }.
 */
export async function syncProductsToGallery() {
  // 1. Load all existing gallery docs to find already-mirrored productIds.
  const gallerySnap = await getDocs(collection(db, "inspiration_gallery"));
  const mirroredIds = new Set(
    gallerySnap.docs
      .map((d) => String(d.data().productId ?? "").trim())
      .filter(Boolean),
  );

  // 2. Load all products.
  const productsSnap = await getDocs(
    query(collection(db, "products"), orderBy("updatedAt", "desc")),
  );

  let synced = 0;
  let skipped = 0;
  const errors = [];

  for (const d of productsSnap.docs) {
    const pid = d.id;
    if (mirroredIds.has(pid)) { skipped++; continue; }

    const data = d.data();
    const sourceCategoryId = String(data.categoryId ?? "").trim();
    if (!sourceCategoryId) { skipped++; continue; }

    const promotedCategory = homeownerPromotedCategoryForRow(data);
    const canonicalStorage = homeownerCanonicalStorageFields(
      promotedCategory?.id,
      {
        subCategoryId: data.subCategoryId,
        subCategoryLabel: data.subCategory ?? data.subCategoryLabel ?? "",
      },
    );
    const categoryId = canonicalStorage?.categoryId ?? sourceCategoryId;
    const tags = withHomeownerCategoryContractTags(
      Array.isArray(data.tags) ? data.tags : data.tag ? [data.tag] : [],
      {
        promotedId: promotedCategory?.id,
        categoryId: sourceCategoryId,
        subCategoryId: data.subCategoryId,
      },
    );
    const galleryImageUrls = productGalleryRefsFromDoc(data);
    const primaryUrl = galleryImageUrls[0] ?? pickProductPrimaryImageUrl(data);

    const categoryLabel =
      canonicalStorage?.categoryLabel ??
      data.category ??
      data.categoryLabel ??
      categoryId;
    const subCategoryId =
      canonicalStorage?.subCategoryId ??
      String(data.subCategoryId ?? "").trim();
    const subCategoryLabel =
      canonicalStorage?.subCategoryLabel ??
      data.subCategory ??
      data.subCategoryLabel ??
      subCategoryId;

    const archKindsRaw = data.architectureImageKinds;
    const archKindsAligned =
      Array.isArray(archKindsRaw) && archKindsRaw.length
        ? archKindsRaw.map((k) => String(k ?? "").trim())
        : null;
    const archLocksRaw = data.architectureLayoutLocked;
    const archLocksAligned = Array.isArray(archLocksRaw) ? archLocksRaw : null;

    const descriptionText = String(data.descriptionText ?? data.description ?? "").trim();
    const descriptionHtml = normalizeDescriptionHtml(data.descriptionHtml, descriptionText);

    const galleryDoc = {
      title: data.title ?? "",
      description: descriptionText.slice(0, 800),
      descriptionText,
      descriptionHtml,
      category: categoryLabel,
      categoryId,
      subCategory: subCategoryLabel,
      subCategoryId,
      tag: tags.length ? tags[0] : subCategoryLabel || categoryLabel,
      tags,
      targetApps: ["homeowner"],
      source: "admin_panel",
      productId: pid,
      materialId: String(data.materialId ?? "").trim(),
      imageCode: "",
      imageUrl: primaryUrl,
      ...(galleryImageUrls.length ? { imageUrls: galleryImageUrls } : {}),
      storagePath: "",
      status: data.status ?? "active",
      sku: String(data.sku ?? "").trim(),
      createdBy: String(data.createdBy ?? "").trim(),
      createdByUid: String(data.createdByUid ?? "").trim(),
      createdByEmail: String(data.createdByEmail ?? "").trim().toLowerCase(),
      createdByName: String(data.createdByName ?? "").trim(),
      createdAt: data.createdAt ?? serverTimestamp(),
      updatedAt: serverTimestamp(),
      ...(archKindsAligned !== null
        ? {
            architectureImageKinds: archKindsAligned,
            architectureLayoutLocked: archLocksAligned ?? [],
          }
        : {}),
    };

    try {
      await withTimeout(
        addDoc(collection(db, "inspiration_gallery"), galleryDoc),
        30000,
        `Mirror of product ${pid} timed out.`,
      );
      synced++;
    } catch (err) {
      errors.push(`Product ${pid}: ${err?.message ?? err}`);
    }
  }

  return { synced, skipped, errors };
}

async function backfillCollectionDescriptionHtml(collectionName, maxItems) {
  const cap = Math.min(Math.max(1, Number(maxItems) || 500), 500);
  const snapshot = await getDocs(query(collection(db, collectionName), limit(cap)));
  let updated = 0;
  let skipped = 0;
  const errors = [];

  for (const itemDoc of snapshot.docs) {
    const data = itemDoc.data() ?? {};
    const existingHtml = String(data.descriptionHtml ?? "").trim();
    const descriptionText = String(data.descriptionText ?? data.description ?? "").trim();
    if (existingHtml || !descriptionText) {
      skipped++;
      continue;
    }

    try {
      await updateDoc(doc(db, collectionName, itemDoc.id), {
        descriptionText,
        descriptionHtml: normalizeDescriptionHtml("", descriptionText),
        updatedAt: serverTimestamp(),
      });
      updated++;
    } catch (err) {
      errors.push(`${collectionName}/${itemDoc.id}: ${err?.message ?? err}`);
    }
  }

  return { updated, skipped, errors };
}

export async function backfillGalleryDescriptionHtml(maxItems = 500) {
  const gallery = await backfillCollectionDescriptionHtml("inspiration_gallery", maxItems);
  const products = await backfillCollectionDescriptionHtml("products", maxItems);
  return {
    updated: gallery.updated + products.updated,
    skipped: gallery.skipped + products.skipped,
    errors: [...gallery.errors, ...products.errors],
    gallery,
    products,
  };
}

export async function getLatestBids(maxItems = 20) {
  const q = query(collection(db, "bids"), orderBy("createdAt", "desc"), limit(maxItems));
  const snapshot = await getDocs(q);
  return snapshot.docs.map((item) => ({ id: item.id, ...item.data() }));
}

function firstString(obj, keys, fallback = "") {
  for (const key of keys) {
    const v = obj?.[key];
    if (typeof v === "string" && v.trim()) return v.trim();
  }
  return fallback;
}

function firstNum(obj, keys) {
  for (const key of keys) {
    const v = obj?.[key];
    if (typeof v === "number") return v;
    if (typeof v === "string" && v.trim() && !Number.isNaN(Number(v))) return Number(v);
  }
  return null;
}

function firstTimestamp(obj, keys) {
  for (const key of keys) {
    const v = obj?.[key];
    if (!v) continue;
    return v;
  }
  return null;
}

/** Firestore `in` queries are capped; keep chunks conservative. */
async function fetchUserDocsByIds(uidList) {
  const unique = [...new Set(uidList.map((id) => String(id ?? "").trim()).filter(Boolean))];
  const map = new Map();
  if (!unique.length) return map;
  const chunkSize = 10;
  for (let i = 0; i < unique.length; i += chunkSize) {
    const chunk = unique.slice(i, i + chunkSize);
    const q = query(collection(db, "users"), where(documentId(), "in", chunk));
    const snap = await getDocs(q);
    for (const docSnap of snap.docs) {
      map.set(docSnap.id, docSnap.data() ?? {});
    }
  }
  return map;
}

/** Display names for Firebase Auth UIDs (e.g. chat senders). */
export async function fetchUserDisplayNamesByIds(uidList) {
  const map = await fetchUserDocsByIds(uidList);
  const names = new Map();
  map.forEach((data, id) => {
    names.set(id, firstString(data, ["fullName", "name", "displayName"], "") || id);
  });
  return names;
}

function pickHomeownerFromUserDoc(userData) {
  const name = firstString(
    userData,
    ["fullName", "name", "displayName", "firstName"],
    "",
  );
  const phone = firstString(userData, ["phoneNumber", "phone", "mobile"], "");
  return { name, phone };
}

function sumWindowEstimateTotalsFromPayload(ep) {
  if (!ep || typeof ep !== "object") return null;
  const we = ep.windowEstimates;
  if (!Array.isArray(we)) return null;
  let sum = 0;
  let any = false;
  for (const row of we) {
    if (row && typeof row === "object") {
      const n = Number(row.total);
      if (!Number.isNaN(n) && n > 0) {
        sum += n;
        any = true;
      }
    }
  }
  return any ? sum : null;
}

/** Budget / app estimate (aligned with homeowner app `bidProjectEstimatedAmountPkr`). */
function resolveBidProjectAppEstimatePkr(data) {
  const ep = data?.estimatePayload;
  if (ep && typeof ep === "object") {
    const fromPayload = firstNum(ep, ["budgetPkr", "totalBudget", "appBudgetPkr"]);
    if (fromPayload != null) return fromPayload;
    const fromWindows = sumWindowEstimateTotalsFromPayload(ep);
    if (fromWindows != null) return fromWindows;
  }
  return firstNum(data, [
    "estimatedAmountByApp",
    "estimatedAmount",
    "appEstimatedAmount",
    "estimate",
  ]);
}

export async function getBidProjects(maxItems = 200) {
  const cap = Math.min(Math.max(1, maxItems), 500);
  let snapshot;
  try {
    snapshot = await getDocs(
      query(collection(db, "bid_projects"), orderBy("createdAt", "desc"), limit(cap)),
    );
  } catch {
    snapshot = await getDocs(query(collection(db, "bid_projects"), limit(cap)));
  }

  let pricingMerged = null;
  try {
    pricingMerged = await getMaterialPricing();
  } catch {
    pricingMerged = null;
  }

  const rows = snapshot.docs.map((d) => {
    const data = d.data() ?? {};
    const projectTitle = firstString(data, ["projectTitle", "projectName", "title", "name"], "Untitled Project");
    const homeownerId = firstString(data, ["homeownerId", "homeOwnerId", "uid", "userId", "clientId"], "");
    let homeownerName = firstString(data, [
      "homeownerName",
      "homeOwnerName",
      "ownerName",
      "customerName",
      "clientName",
    ]);
    let homeownerPhone = firstString(data, [
      "homeownerPhone",
      "homeOwnerPhone",
      "phone",
      "clientPhone",
      "customerPhone",
    ]);
    // Avoid treating generic "name" on the project doc as title noise when homeowner fields exist elsewhere
    if (!homeownerName) {
      homeownerName = firstString(data, ["name"], "");
    }
    let estimatedAmount = resolveBidProjectAppEstimatePkr(data);
    const scopeStr = String(data.scope ?? "").trim();
    if (scopeStr === "windows" && pricingMerged) {
      const recomputed = computeWindowsBudgetPkrFromBidData(pricingMerged, data);
      if (recomputed != null && recomputed > 0) {
        estimatedAmount = recomputed;
      }
    }
    const acceptedAmount = firstNum(data, [
      "acceptedQuotationAmount",
      "acceptedAmount",
      "acceptedBidAmount",
    ]);
    const acceptedProposal = firstString(
      data,
      ["acceptedProposal", "acceptedProposalText", "acceptedBidProposal"],
      "",
    );
    const createdAt = firstTimestamp(data, ["createdAt", "postedAt", "updatedAt"]);
    const status = firstString(data, ["status"], "Live");
    const embeddedResponses = Array.isArray(data.responses) ? data.responses : [];

    return {
      id: d.id,
      homeownerId,
      projectTitle,
      homeownerName,
      homeownerPhone,
      estimatedAmount,
      acceptedAmount,
      acceptedProposal,
      createdAt,
      status,
      embeddedResponses,
      raw: data,
    };
  });

  const uidsToEnrich = [];
  for (const row of rows) {
    if (!row.homeownerId) continue;
    const hasName = Boolean(String(row.homeownerName ?? "").trim());
    const hasPhone = Boolean(String(row.homeownerPhone ?? "").trim());
    if (!hasName || !hasPhone) uidsToEnrich.push(row.homeownerId);
  }

  const userMap = await fetchUserDocsByIds(uidsToEnrich);

  return rows.map((row) => {
    const u = userMap.get(row.homeownerId);
    if (!u) return row;
    const { name, phone } = pickHomeownerFromUserDoc(u);
    const mergedName = String(row.homeownerName ?? "").trim() ? row.homeownerName : name;
    const mergedPhone = String(row.homeownerPhone ?? "").trim() ? row.homeownerPhone : phone;
    return {
      ...row,
      homeownerName: mergedName,
      homeownerPhone: mergedPhone,
    };
  });
}

export async function getBidProjectResponses(projectId, maxItems = 200) {
  if (!projectId) throw new Error("Missing project id.");
  const cap = Math.min(Math.max(1, maxItems), 500);
  let snapshot;
  try {
    snapshot = await getDocs(
      query(collection(db, "bid_projects", projectId, "responses"), orderBy("createdAt", "desc"), limit(cap)),
    );
  } catch {
    snapshot = await getDocs(query(collection(db, "bid_projects", projectId, "responses"), limit(cap)));
  }
  return snapshot.docs.map((d) => ({ id: d.id, ...(d.data() ?? {}) }));
}

function bidChatTimestampMs(t) {
  if (!t) return 0;
  if (typeof t.toMillis === "function") return t.toMillis();
  try {
    const d = typeof t.toDate === "function" ? t.toDate() : null;
    if (d instanceof Date && !Number.isNaN(d.getTime())) return d.getTime();
  } catch {
    /* ignore */
  }
  return 0;
}

/**
 * One row per (bid project, fabricator) pair that has a marketplace bid response — same threads the
 * homeowner sees under Messages when chatting from Proposals & Bids (`vendor_chats/{vendorId}/messages`).
 */
export async function getBidMarketplaceMessageThreads(maxProjects = 150) {
  const projects = await getBidProjects(maxProjects);
  const tasks = [];

  for (const p of projects) {
    let responses = [];
    try {
      responses = await getBidProjectResponses(p.id, 300);
    } catch {
      responses = [];
    }
    for (const r of responses) {
      const vendorId = String(r.vendorId ?? "").trim();
      if (!vendorId) continue;
      const vendorName = firstString(r, ["vendorName", "fabricatorName", "name"], "—");
      tasks.push(
        (async () => {
          let lastPreview = "";
          let lastAt = null;
          try {
            const mq = query(
              collection(db, "bid_projects", p.id, "vendor_chats", vendorId, "messages"),
              orderBy("createdAt", "desc"),
              limit(1),
            );
            const ms = await getDocs(mq);
            if (!ms.empty) {
              const data = ms.docs[0].data() ?? {};
              lastPreview = String(data.text ?? "").trim();
              lastAt = firstTimestamp(data, ["createdAt"]);
            }
          } catch {
            /* permission / index */
          }
          return {
            threadKey: `${p.id}::${vendorId}`,
            bidProjectId: p.id,
            projectTitle: p.projectTitle ?? "—",
            homeownerName: p.homeownerName ?? "—",
            homeownerPhone: p.homeownerPhone ?? "",
            homeownerId: String(p.homeownerId ?? "").trim(),
            vendorId,
            vendorName,
            lastMessagePreview: lastPreview || "(No messages yet)",
            lastMessageAt: lastAt,
          };
        })(),
      );
    }
  }

  const rows = await Promise.all(tasks);
  rows.sort((a, b) => bidChatTimestampMs(b.lastMessageAt) - bidChatTimestampMs(a.lastMessageAt));
  return rows;
}

/**
 * Full transcript for admin: `bid_projects/{projectId}/vendor_chats/{vendorId}/messages`.
 */
export async function getBidVendorChatMessages(projectId, vendorId, maxItems = 300) {
  const pid = String(projectId ?? "").trim();
  const vid = String(vendorId ?? "").trim();
  if (!pid || !vid) throw new Error("Missing project or vendor id.");
  const cap = Math.min(Math.max(1, maxItems), 500);
  let snapshot;
  try {
    snapshot = await getDocs(
      query(
        collection(db, "bid_projects", pid, "vendor_chats", vid, "messages"),
        orderBy("createdAt", "asc"),
        limit(cap),
      ),
    );
  } catch {
    snapshot = await getDocs(
      query(collection(db, "bid_projects", pid, "vendor_chats", vid, "messages"), limit(cap)),
    );
  }
  return snapshot.docs.map((d) => ({ id: d.id, ...(d.data() ?? {}) }));
}

/**
 * Live listener for `bid_projects/{projectId}/vendor_chats/{vendorId}/messages` (newest capped by [maxItems]).
 * @returns {() => void} Unsubscribe.
 */
export function subscribeBidVendorChatMessages(projectId, vendorId, maxItems, onNext, onError) {
  const pid = String(projectId ?? "").trim();
  const vid = String(vendorId ?? "").trim();
  if (!pid || !vid) {
    const err = new Error("Missing project or vendor id.");
    if (onError) onError(err);
    return () => {};
  }
  const cap = Math.min(Math.max(1, maxItems), 500);
  const base = collection(db, "bid_projects", pid, "vendor_chats", vid, "messages");
  const qOrdered = query(base, orderBy("createdAt", "asc"), limit(cap));
  return onSnapshot(
    qOrdered,
    (snap) => {
      const list = snap.docs.map((d) => ({ id: d.id, ...(d.data() ?? {}) }));
      onNext(list);
    },
    (err) => {
      if (onError) onError(err);
    },
  );
}

/**
 * Sends a chat message as the fabricator (`senderId` = vendor UID). Admin/support only; audited with `sentByUid`.
 */
export async function sendBidVendorChatMessageAsFabricator(projectId, vendorId, text) {
  const uid = auth.currentUser?.uid;
  if (!uid) throw new Error("Sign in to send a message.");
  const pid = String(projectId ?? "").trim();
  const vid = String(vendorId ?? "").trim();
  const body = String(text ?? "").trim();
  if (!pid || !vid) throw new Error("Missing project or vendor id.");
  if (!body) throw new Error("Enter a message.");
  if (body.length > 8000) throw new Error("Message must be 8000 characters or less.");

  await addDoc(collection(db, "bid_projects", pid, "vendor_chats", vid, "messages"), {
    senderId: vid,
    text: body,
    createdAt: serverTimestamp(),
    source: "admin_panel",
    sentByUid: uid,
  });
}

/**
 * Submits a fabricator-style bid to bid_projects/{projectId}/responses (same shape as fabricator app).
 * Uses the signed-in user as vendor (fabricator account), unless `vendorId` / `vendorName` are passed
 * (admin panel: bid on behalf of a fabricator from the `fabricators` directory).
 */
export async function submitBidProjectResponse(
  projectId,
  { quotationAmount, proposalText, customerBudget, vendorId: vendorIdOverride, vendorName: vendorNameOverride },
) {
  const uid = auth.currentUser?.uid;
  if (!uid) throw new Error("Sign in to submit a bid.");
  if (!projectId) throw new Error("Missing project id.");
  const quote = Number(quotationAmount);
  if (!Number.isFinite(quote) || quote <= 0) throw new Error("Enter a valid quoted price (PKR).");
  const proposal = String(proposalText ?? "").trim();
  if (!proposal) throw new Error("Proposal description is required.");

  const overrideId = String(vendorIdOverride ?? "").trim();
  const overrideName = String(vendorNameOverride ?? "").trim();

  let vendorId = uid;
  let vendorName = "";

  if (overrideId) {
    vendorId = overrideId;
    vendorName = overrideName || "Fabricator";
  } else {
    try {
      const snap = await getDoc(doc(db, "users", uid));
      const data = snap.data() ?? {};
      vendorName = String(data.fullName ?? data.name ?? data.displayName ?? "").trim();
    } catch {
      // ignore
    }
  }

  const budget = Number(customerBudget) || 0;
  const diff = quote - budget;
  const pct = budget > 0 ? (diff / budget) * 100 : 0;

  const row = {
    vendorId,
    vendorName: vendorName || "User",
    quotationAmount: quote,
    customerBudget: budget,
    differenceValue: diff,
    differencePercent: pct,
    proposalText: proposal,
    status: "Submitted",
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    source: "admin_panel",
  };

  if (overrideId && vendorId !== uid) {
    row.submittedByUid = uid;
  }

  await addDoc(collection(db, "bid_projects", projectId, "responses"), row);
}

export async function getSupportThreads(maxItems = 20) {
  const q = query(
    collection(db, "support_threads"),
    orderBy("updatedAt", "desc"),
    limit(maxItems),
  );
  const snapshot = await getDocs(q);
  return snapshot.docs.map((item) => {
    const data = item.data() ?? {};
    const threadType = String(data.threadType ?? "").trim();
    const requesterRole = String(data.requesterRole ?? "").trim();
    const homeownerId = String(data.homeownerId ?? "").trim();
    const fabricatorId = String(data.fabricatorId ?? "").trim();
    const requesterId =
      threadType === "fabricator_support" ? fabricatorId : homeownerId;
    const queueLabel =
      threadType === "fabricator_support"
        ? "Fabricator Support"
        : "Homeowner Support";

    return {
      id: item.id,
      ...data,
      threadType,
      requesterRole: requesterRole || (threadType === "fabricator_support" ? "fabricator" : "homeowner"),
      requesterId,
      queueLabel,
      subject: String(data.subject ?? "").trim() || queueLabel,
      preview: String(data.preview ?? "").trim() || String(data.lastMessage ?? "").trim(),
    };
  });
}

function dashboardTimestampMs(value) {
  if (!value) return 0;
  if (typeof value.toMillis === "function") return value.toMillis();
  if (typeof value.toDate === "function") {
    const date = value.toDate();
    return date instanceof Date && !Number.isNaN(date.getTime()) ? date.getTime() : 0;
  }
  if (value instanceof Date && !Number.isNaN(value.getTime())) return value.getTime();
  if (typeof value === "number" && Number.isFinite(value)) return value;
  if (typeof value === "string") {
    const ms = Date.parse(value);
    return Number.isFinite(ms) ? ms : 0;
  }
  return 0;
}

function dashboardFirstTimestamp(data, keys) {
  for (const key of keys) {
    const ms = dashboardTimestampMs(data?.[key]);
    if (ms > 0) return ms;
  }
  return 0;
}

function dashboardNumber(data, keys) {
  for (const key of keys) {
    const value = data?.[key];
    if (typeof value === "number" && Number.isFinite(value)) return value;
    if (typeof value === "string" && value.trim() && Number.isFinite(Number(value))) {
      return Number(value);
    }
  }
  return 0;
}

function dashboardMonthKey(date) {
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, "0")}`;
}

function dashboardMonthStart(date, offset = 0) {
  return new Date(date.getFullYear(), date.getMonth() + offset, 1, 0, 0, 0, 0);
}

function dashboardRoleKey(value) {
  return String(value ?? "")
    .trim()
    .toLowerCase()
    .replace(/[_\s-]/g, "");
}

function dashboardPercentDelta(current, previous) {
  if (previous <= 0) return current > 0 ? 100 : 0;
  return ((current - previous) / previous) * 100;
}

function dashboardSumByMonth(rows, valueGetter, monthKeys) {
  const out = Object.fromEntries(monthKeys.map((key) => [key, 0]));
  rows.forEach((row) => {
    if (!row.createdAtMs) return;
    const key = dashboardMonthKey(new Date(row.createdAtMs));
    if (Object.prototype.hasOwnProperty.call(out, key)) {
      out[key] += valueGetter(row);
    }
  });
  return monthKeys.map((key) => out[key]);
}

function dashboardCountByMonth(rows, monthKeys) {
  return dashboardSumByMonth(rows, () => 1, monthKeys);
}

function dashboardReadDocs(collectionName, maxItems, timestampKeys = ["createdAt", "updatedAt"]) {
  const cap = Math.min(Math.max(1, maxItems), 500);
  return (async () => {
    let snapshot;
    try {
      snapshot = await getDocs(
        query(collection(db, collectionName), orderBy(timestampKeys[0], "desc"), limit(cap)),
      );
    } catch {
      snapshot = await getDocs(query(collection(db, collectionName), limit(cap)));
    }
    return snapshot.docs.map((item) => {
      const data = item.data() ?? {};
      return {
        id: item.id,
        ...data,
        createdAtMs: dashboardFirstTimestamp(data, timestampKeys),
      };
    });
  })();
}

function dashboardReadAllDocs(collectionName, timestampKeys = ["createdAt", "updatedAt"]) {
  return (async () => {
    // Firestore orderBy omits documents that do not contain the ordered field.
    // Catalog imports span several schemas, so read the complete collection and
    // sort locally to keep legacy rows in dashboard totals.
    const snapshot = await getDocs(collection(db, collectionName));
    return snapshot.docs
      .map((item) => {
        const data = item.data() ?? {};
        return {
          id: item.id,
          ...data,
          createdAtMs: dashboardFirstTimestamp(data, timestampKeys),
        };
      })
      .sort((a, b) => b.createdAtMs - a.createdAtMs);
  })();
}

function dashboardBidAmount(row) {
  const direct = dashboardNumber(row, [
    "acceptedQuotationAmount",
    "acceptedAmount",
    "acceptedBidAmount",
    "estimatedAmountByApp",
    "estimatedAmount",
    "appEstimatedAmount",
    "estimate",
    "budget",
    "budgetPkr",
  ]);
  if (direct > 0) return direct;
  const payload = row.estimatePayload;
  if (payload && typeof payload === "object") {
    const payloadTotal = dashboardNumber(payload, ["budgetPkr", "totalBudget", "appBudgetPkr"]);
    if (payloadTotal > 0) return payloadTotal;
    if (Array.isArray(payload.windowEstimates)) {
      return payload.windowEstimates.reduce((sum, item) => sum + dashboardNumber(item, ["total"]), 0);
    }
  }
  return 0;
}

function dashboardStatusKey(value) {
  return String(value ?? "open").trim().toLowerCase() || "open";
}

function dashboardLabelDate(monthKey) {
  const [year, month] = monthKey.split("-").map(Number);
  return new Date(year, month - 1, 1).toLocaleDateString("en-US", { month: "short" });
}

export async function getAdminDashboardMetrics() {
  const now = new Date();
  const currentMonthStart = dashboardMonthStart(now, 0).getTime();
  const previousMonthStart = dashboardMonthStart(now, -1).getTime();
  const nextMonthStart = dashboardMonthStart(now, 1).getTime();
  const monthKeys = Array.from({ length: 6 }, (_, index) =>
    dashboardMonthKey(dashboardMonthStart(now, index - 5)),
  );

  const [users, bidProjects, supportThreads, vettingRequests, qrUsers] = await Promise.all([
    dashboardReadDocs("users", 500, ["createdAt", "signupDate", "updatedAt"]),
    dashboardReadDocs("bid_projects", 500, ["createdAt", "postedAt", "updatedAt"]),
    dashboardReadDocs("support_threads", 300, ["updatedAt", "createdAt"]),
    dashboardReadDocs("vetting_requests", 300, ["createdAt", "submittedAt", "requestedAt", "updatedAt"]),
    dashboardReadDocs("qr_users", 300, ["updatedAt", "createdAt"]),
  ]);

  const customerUsers = users.filter((user) => {
    const role = dashboardRoleKey(user.role);
    const email = String(user.email ?? "").trim().toLowerCase();
    const employeeId = String(user.employeeId ?? "").trim();
    const staffRoles = new Set([
      "admin",
      "superadmin",
      "support",
      "operationsmanager",
      "mag",
      "magmanager",
      "salesmanager",
      "fse",
      "qc",
      "vettingofficer",
      "cx",
      "hr",
      "financeaccounts",
      "technologydevelopment",
      "socialreporter",
    ]);
    return !user.isAdmin && !employeeId && !email.endsWith("@crm.pk") && !staffRoles.has(role);
  });

  const currentCustomers = customerUsers.filter((row) => row.createdAtMs >= currentMonthStart && row.createdAtMs < nextMonthStart).length;
  const previousCustomers = customerUsers.filter((row) => row.createdAtMs >= previousMonthStart && row.createdAtMs < currentMonthStart).length;

  const currentBids = bidProjects.filter((row) => row.createdAtMs >= currentMonthStart && row.createdAtMs < nextMonthStart);
  const previousBids = bidProjects.filter((row) => row.createdAtMs >= previousMonthStart && row.createdAtMs < currentMonthStart);
  const liveBids = bidProjects.filter((row) => !["closed", "cancelled", "canceled", "resolved"].includes(dashboardStatusKey(row.status)));
  const acceptedBids = bidProjects.filter((row) => dashboardBidAmount(row) > 0 && (
    dashboardNumber(row, ["acceptedQuotationAmount", "acceptedAmount", "acceptedBidAmount"]) > 0 ||
    dashboardStatusKey(row.status).includes("accept")
  ));

  const pipelineTotal = bidProjects.reduce((sum, row) => sum + dashboardBidAmount(row), 0);
  const currentPipeline = currentBids.reduce((sum, row) => sum + dashboardBidAmount(row), 0);
  const previousPipeline = previousBids.reduce((sum, row) => sum + dashboardBidAmount(row), 0);
  const acceptedTotal = acceptedBids.reduce((sum, row) => sum + dashboardBidAmount(row), 0);

  const openSupport = supportThreads.filter((row) => {
    const status = dashboardStatusKey(row.status);
    return !["resolved", "closed"].includes(status);
  });
  const openVetting = vettingRequests.filter((row) => {
    const status = dashboardStatusKey(row.status);
    return !["approved", "rejected", "closed", "completed"].includes(status);
  });

  const bidMonthCounts = dashboardCountByMonth(bidProjects, monthKeys);
  const userMonthCounts = dashboardCountByMonth(customerUsers, monthKeys);
  const pipelineByMonth = dashboardSumByMonth(bidProjects, dashboardBidAmount, monthKeys);
  const supportByMonth = dashboardCountByMonth(supportThreads, monthKeys);
  const vettingByMonth = dashboardCountByMonth(vettingRequests, monthKeys);

  const statusBuckets = { open: 0, "in progress": 0, resolved: 0, closed: 0 };
  supportThreads.forEach((thread) => {
    const status = dashboardStatusKey(thread.status);
    if (["resolved", "closed"].includes(status)) statusBuckets[status] += 1;
    else if (["pending", "in_progress", "in progress", "progress"].includes(status)) statusBuckets["in progress"] += 1;
    else statusBuckets.open += 1;
  });

  return {
    generatedAtIso: now.toISOString(),
    cards: {
      totalCustomers: {
        value: customerUsers.length,
        delta: dashboardPercentDelta(currentCustomers, previousCustomers),
        caption: `${currentCustomers} this month`,
      },
      newSignups: {
        value: currentCustomers,
        delta: dashboardPercentDelta(currentCustomers, previousCustomers),
        caption: `${previousCustomers} previous month`,
      },
      liveBids: {
        value: liveBids.length,
        delta: dashboardPercentDelta(currentBids.length, previousBids.length),
        caption: `${currentBids.length} posted this month`,
      },
      openSupport: {
        value: openSupport.length,
        delta: -dashboardPercentDelta(openSupport.length, Math.max(0, supportThreads.length - openSupport.length)),
        caption: `${supportThreads.length} recent threads`,
      },
    },
    totals: {
      pipelineTotal,
      currentPipeline,
      previousPipeline,
      acceptedTotal,
      bidProjects: bidProjects.length,
      supportThreads: supportThreads.length,
      openSupport: openSupport.length,
      vettingRequests: vettingRequests.length,
      openVetting: openVetting.length,
      qrUsers: qrUsers.length,
    },
    series: {
      labels: monthKeys.map(dashboardLabelDate),
      bidMonthCounts,
      userMonthCounts,
      pipelineByMonth,
      supportByMonth,
      vettingByMonth,
    },
    supportStatus: Object.entries(statusBuckets).map(([label, value]) => ({ label, value })),
    recentBids: bidProjects.slice(0, 6).map((row) => ({
      id: row.id,
      title: String(row.projectTitle ?? row.projectName ?? row.title ?? row.name ?? "Untitled Project"),
      homeowner: String(row.homeownerName ?? row.homeOwnerName ?? row.customerName ?? row.clientName ?? row.name ?? "Unknown"),
      amount: dashboardBidAmount(row),
      status: String(row.status ?? "Live"),
      createdAtMs: row.createdAtMs,
    })),
  };
}

async function dashboardCount(ref) {
  const snapshot = await getCountFromServer(ref);
  return snapshot.data().count ?? 0;
}

export async function getMagDashboardMetrics() {
  const now = new Date();
  const monthKeys = Array.from({ length: 6 }, (_, index) =>
    dashboardMonthKey(dashboardMonthStart(now, index - 5)),
  );

  const [products, gallery, drafts, publishedBlogs] = await Promise.all([
    dashboardReadAllDocs("products", ["updatedAt", "createdAt"]),
    dashboardReadAllDocs(INSPIRATION_GALLERY_COLLECTION, ["updatedAt", "createdAt"]),
    dashboardReadAllDocs(PRODUCT_DRAFTS_COLLECTION, ["updatedAt", "createdAt"]),
    dashboardCount(query(collection(db, BLOG_POSTS_COLLECTION), where("status", "==", "published"))),
  ]);

  const catalogRows = buildMagCatalogRows(products, gallery);
  const totalProducts = catalogRows.length;
  const galleryItems = gallery.length;
  const draftItems = drafts.length;
  const activeGalleryItems = gallery.filter(isMagCatalogRowActive).length;
  const { coverage, unassigned } = buildMagCategoryCoverage(catalogRows);
  const categoriesLive = coverage.filter((item) => item.value > 0).length;
  const draftStatus = { draft: 0, review: 0, other: 0 };
  drafts.forEach((row) => {
    const status = dashboardStatusKey(row.status);
    if (["pending", "pending_review", "review", "in_review"].includes(status)) draftStatus.review += 1;
    else if (status === "draft") draftStatus.draft += 1;
    else draftStatus.other += 1;
  });

  return {
    generatedAtIso: now.toISOString(),
    cards: {
      totalProducts: { value: totalProducts, caption: "products available for catalog management" },
      galleryItems: { value: galleryItems, caption: `${activeGalleryItems} currently active` },
      draftItems: { value: draftItems, caption: `${draftStatus.review} awaiting review` },
      publishedBlogs: { value: publishedBlogs, caption: "published website articles" },
    },
    totals: {
      categoriesLive,
      categoryCount: coverage.length,
      unassigned,
      activeGalleryItems,
      draftItems,
      publishedBlogs,
    },
    series: {
      labels: monthKeys.map(dashboardLabelDate),
      productMonthCounts: dashboardCountByMonth(catalogRows, monthKeys),
      galleryMonthCounts: dashboardCountByMonth(gallery.filter(isMagCatalogRowActive), monthKeys),
    },
    contentStatus: [
      { label: "Active gallery", value: activeGalleryItems },
      { label: "Draft queue", value: draftItems },
      { label: "Published blogs", value: publishedBlogs },
    ],
    categoryCoverage: coverage,
    recentProducts: catalogRows.slice(0, 8).map((row) => ({
      id: `${row.sourceCollection}:${row.sourceDocId || row.id}`,
      title: String(row.title ?? row.name ?? "Untitled Product").trim() || "Untitled Product",
      category: magCategoryLabelForRow(row),
      status: String(row.status ?? "active").trim() || "active",
      updatedAtMs: row.createdAtMs,
    })),
  };
}

export async function updateSupportThreadStatus(threadId, status) {
  return updateDoc(doc(db, "support_threads", threadId), {
    status,
    updatedAt: serverTimestamp(),
  });
}

export async function getRegisteredUsers(maxItems = 200) {
  const cap = Math.min(Math.max(1, maxItems), 500);
  let snapshot;
  try {
    snapshot = await getDocs(query(collection(db, "users"), orderBy("createdAt", "desc"), limit(cap)));
  } catch {
    snapshot = await getDocs(query(collection(db, "users"), limit(cap)));
  }
  const normalizeRole = (value) =>
    String(value ?? "")
      .trim()
      .toLowerCase()
      .replace(/[_\s-]/g, "");
  return snapshot.docs.map((item) => {
    const data = item.data() ?? {};
    const roleNormalized = normalizeRole(data.role);
    const isAdmin =
      Boolean(data.isAdmin) ||
      roleNormalized === "admin" ||
      roleNormalized === "superadmin" ||
      roleNormalized === "support";
    const employeeId = String(data.employeeId ?? "").trim();
    const email = String(data.email ?? "").trim().toLowerCase();
    const hasCorporateEmail = email.endsWith("@crm.pk");
    const phone = String(data.phoneNumber ?? data.phone ?? "").trim();
    const hasPhone = phone.length > 0;
    // Roles that are never "homeowner app customer" rows in this list.
    const excludedRoles = new Set([
      "fabricator",
      "architect",
      "admin",
      "superadmin",
      "support",
      "operationsmanager",
      "mag",
      "magmanager",
      "salesmanager",
      "fse",
      "qc",
      "vettingofficer",
      "cx",
      "hr",
      "financeaccounts",
    ]);
    const isStaffOrOtherApp =
      isAdmin ||
      Boolean(employeeId) ||
      hasCorporateEmail ||
      excludedRoles.has(roleNormalized);
    // App writes "homeOwner" → "homeowner". Older / partial profiles may omit role but have phone.
    const isHomeownerSignup =
      !isStaffOrOtherApp &&
      (roleNormalized === "homeowner" || (roleNormalized === "" && hasPhone));
    return {
      id: item.id,
      uid: data.uid ?? item.id,
      fullName: data.fullName ?? data.name ?? data.displayName ?? "",
      phoneNumber: data.phoneNumber ?? data.phone ?? "",
      createdAt: data.createdAt ?? data.signupDate ?? null,
      role: roleNormalized,
      isAdmin,
      isHomeownerSignup,
    };
  });
}

function pickFirstString(source, keys) {
  for (const key of keys) {
    const value = source?.[key];
    if (typeof value === "string" && value.trim()) {
      return value.trim();
    }
  }
  return "";
}

function pickFirstTimestampLike(source, keys) {
  for (const key of keys) {
    const value = source?.[key];
    if (value) return value;
  }
  return null;
}

export async function getVettingRequests(maxItems = 500) {
  const cap = Math.min(Math.max(1, maxItems), 500);
  let snapshot;
  try {
    snapshot = await getDocs(
      query(collection(db, "vetting_requests"), orderBy("createdAt", "desc"), limit(cap)),
    );
  } catch {
    snapshot = await getDocs(query(collection(db, "vetting_requests"), limit(cap)));
  }

  const rows = snapshot.docs.map((item) => ({ id: item.id, ...(item.data() ?? {}) }));

  const userIds = new Set();
  rows.forEach((row) => {
    const uid = pickFirstString(row, ["homeownerUid", "submittedBy", "userId", "uid", "createdBy"]);
    if (uid) userIds.add(uid);
  });

  const usersById = new Map();
  await Promise.all(
    [...userIds].map(async (uid) => {
      try {
        const userSnap = await getDoc(doc(db, "users", uid));
        if (userSnap.exists()) usersById.set(uid, userSnap.data() ?? {});
      } catch {
        // best-effort user enrichment only
      }
    }),
  );

  const SYSTEM_KEYS = new Set([
    "id",
    "uid",
    "createdAt",
    "updatedAt",
    "completedAt",
    "status",
    "assignedTo",
    "assignedToEmail",
    "createdBy",
    "leadId",
    "taskId",
    "clientName",
    "clientPhone",
    "homeownerName",
    "homeownerPhone",
    "name",
    "phone",
    "phoneNumber",
    "fullName",
    "displayName",
    "userId",
    "homeownerUid",
    "submittedBy",
  ]);

  return rows.map((row) => {
    const uid = pickFirstString(row, ["homeownerUid", "submittedBy", "userId", "uid", "createdBy"]);
    const user = uid ? usersById.get(uid) ?? {} : {};
    const fullName =
      pickFirstString(row, ["clientName", "homeownerName", "fullName", "name"]) ||
      pickFirstString(user, ["fullName", "name", "displayName"]);
    const phoneNumber =
      pickFirstString(row, ["clientPhone", "homeownerPhone", "phoneNumber", "phone"]) ||
      pickFirstString(user, ["phoneNumber", "phone"]);
    const createdAt = pickFirstTimestampLike(row, ["createdAt", "submittedAt", "requestedAt", "updatedAt"]);

    const selectedData = Object.fromEntries(
      Object.entries(row).filter(([key]) => !SYSTEM_KEYS.has(key)),
    );

    return {
      id: row.id,
      uid,
      fullName,
      phoneNumber,
      createdAt: createdAt ?? null,
      status: row.status ?? "",
      selectedData,
      raw: row,
    };
  });
}

export async function queueResetPasswordSmsRequest({ uid, phoneNumber }) {
  if (!uid) throw new Error("Missing UID.");
  const phone = String(phoneNumber ?? "").trim();
  if (!phone) throw new Error("Missing phone number.");
  await addDoc(collection(db, "password_reset_sms_requests"), {
    uid,
    phoneNumber: phone,
    channel: "sms",
    type: "password_reset_link",
    status: "queued",
    source: "admin_panel",
    createdAt: serverTimestamp(),
  });
}

export async function updateRegisteredUser(userId, fields = {}) {
  if (!userId) throw new Error("Missing user id.");
  const patch = {};
  if (Object.prototype.hasOwnProperty.call(fields, "fullName")) {
    patch.fullName = fields.fullName;
    patch.name = fields.fullName;
    patch.displayName = fields.fullName;
  }
  if (Object.prototype.hasOwnProperty.call(fields, "phoneNumber")) {
    patch.phoneNumber = fields.phoneNumber;
    patch.phone = fields.phoneNumber;
  }
  if (Object.prototype.hasOwnProperty.call(fields, "createdAt")) {
    patch.createdAt = fields.createdAt;
    patch.signupDate = fields.createdAt;
  }
  patch.updatedAt = serverTimestamp();
  await updateDoc(doc(db, "users", userId), patch);
}

function normalizeRoleKey(value) {
  return String(value ?? "")
    .trim()
    .toLowerCase()
    .replace(/[_\s-]/g, "");
}

function isAdminLikeRole(roleValue) {
  const key = normalizeRoleKey(roleValue);
  return key === "admin" || key === "superadmin" || key === "support" || key === "mag" || key === "magmanager";
}

function resolveAdminPanelRolePatch(role = "admin") {
  const roleKey = normalizeRoleKey(role);
  let targetRole = "admin";
  let isAdminUser = true;

  if (roleKey === "support") {
    targetRole = "support";
  } else if (roleKey === "superadmin") {
    targetRole = "super_admin";
  } else if (roleKey === "socialreporter") {
    targetRole = "social_reporter";
    isAdminUser = false;
  } else if (roleKey === "magmanager") {
    targetRole = "magmanager";
  } else if (roleKey === "mag" || roleKey === "maandg") {
    targetRole = "mag";
  }

  return {
    role: targetRole,
    adminPanelRole: targetRole,
    isAdmin: isAdminUser,
    adminPanel: true,
    adminScope: "admin_panel",
    portal: "admin_panel",
  };
}

export async function listAdminAccounts(maxItems = 500) {
  const cap = Math.min(Math.max(1, maxItems), 500);
  let snapshot;
  try {
    snapshot = await getDocs(query(collection(db, "users"), orderBy("createdAt", "desc"), limit(cap)));
  } catch {
    snapshot = await getDocs(query(collection(db, "users"), limit(cap)));
  }
  return snapshot.docs
    .map((item) => {
      const data = item.data() ?? {};
      const role = String(data.role ?? "").trim();
      const isAdmin = Boolean(data.isAdmin) || isAdminLikeRole(role);
      const email = String(data.email ?? "").trim().toLowerCase();
      const hasAdminPanelScope =
        data.adminPanel === true ||
        String(data.adminScope ?? "").trim().toLowerCase() === "admin_panel" ||
        String(data.portal ?? "").trim().toLowerCase() === "admin_panel";
      const isProjectOwner = (data.uid ?? item.id) === PROJECT_OWNER_UID;
      const isLikelyAdminPanelAccount = !email.endsWith("@crm.pk");
      const isReporter = normalizeRoleKey(role) === "socialreporter" && hasAdminPanelScope;
      const isAdminPanelAdmin =
        (isAdmin && (hasAdminPanelScope || isProjectOwner || isLikelyAdminPanelAccount)) || isReporter;
      return {
        id: item.id,
        uid: data.uid ?? item.id,
        fullName: data.fullName ?? data.name ?? data.displayName ?? "",
        email: data.email ?? "",
        phoneNumber: data.phoneNumber ?? data.phone ?? "",
        role: role || "admin",
        isAdmin: isAdminPanelAdmin,
        createdAt: data.createdAt ?? null,
      };
    })
    .filter((row) => row.isAdmin)
    .sort((a, b) => {
      const aMs = typeof a.createdAt?.toMillis === "function" ? a.createdAt.toMillis() : 0;
      const bMs = typeof b.createdAt?.toMillis === "function" ? b.createdAt.toMillis() : 0;
      return bMs - aMs;
    });
}

export async function createAdminAccount({ actorUid, fullName, email, password, role = "admin" }) {
  if (actorUid !== PROJECT_OWNER_UID) {
    throw new Error("Only the project owner can create admin accounts.");
  }
  const cleanedEmail = String(email ?? "").trim().toLowerCase();
  const cleanedName = String(fullName ?? "").trim();
  const cleanedPassword = String(password ?? "");
  const rolePatch = resolveAdminPanelRolePatch(role);
  if (!cleanedEmail) throw new Error("Email is required.");
  if (cleanedPassword.length < 6) throw new Error("Password must be at least 6 characters.");

  const secondaryApp = initializeApp(
    resolvedFirebaseConfig,
    `admin-create-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
  );
  const secondaryAuth = getAuth(secondaryApp);
  try {
    let uid;
    let isNewUser = false;

    // Check if user already exists in Firestore by email
    const existingUserQuery = await getDocs(query(collection(db, "users"), where("email", "==", cleanedEmail)));

    if (existingUserQuery.docs.length > 0) {
      // User exists, just update their record
      uid = existingUserQuery.docs[0].id;
    } else {
      // User doesn't exist, create new Firebase Auth account
      const credential = await createUserWithEmailAndPassword(secondaryAuth, cleanedEmail, cleanedPassword);
      uid = credential.user.uid;
      isNewUser = true;
    }

    await setDoc(doc(db, "users", uid), {
      uid,
      email: cleanedEmail,
      fullName: cleanedName || "Admin",
      name: cleanedName || "Admin",
      ...rolePatch,
      isActive: true,
      createdBy: actorUid,
      ...(isNewUser ? { createdAt: serverTimestamp() } : {}),
      updatedAt: serverTimestamp(),
    }, { merge: true });
    return uid;
  } finally {
    await signOut(secondaryAuth).catch(() => {});
    await deleteApp(secondaryApp).catch(() => {});
  }
}

export async function revokeAdminAccount({ actorUid, targetUid }) {
  if (actorUid !== PROJECT_OWNER_UID) {
    throw new Error("Only the project owner can remove admin accounts.");
  }
  if (!targetUid) throw new Error("Missing target uid.");
  if (targetUid === PROJECT_OWNER_UID) throw new Error("Project owner cannot be removed.");
  await updateDoc(doc(db, "users", targetUid), {
    role: "user",
    isAdmin: false,
    adminRevokedAt: serverTimestamp(),
    adminRevokedBy: actorUid,
    updatedAt: serverTimestamp(),
  });
}

export async function updateAdminUserRole({ actorUid, targetUid, newRole }) {
  if (actorUid !== PROJECT_OWNER_UID) {
    throw new Error("Only the project owner can update user roles.");
  }
  if (!targetUid) throw new Error("Missing target UID.");
  if (!newRole) throw new Error("Missing new role.");
  if (targetUid === PROJECT_OWNER_UID) throw new Error("Project owner's role cannot be changed.");
  await updateDoc(doc(db, "users", targetUid), {
    ...resolveAdminPanelRolePatch(newRole),
    updatedAt: serverTimestamp(),
  });
}

export async function findUserByEmail(email) {
  const q = query(collection(db, "users"), where("email", "==", String(email ?? "").trim().toLowerCase()));
  const snap = await getDocs(q);
  if (snap.empty) return null;
  const docObj = snap.docs[0];
  const data = docObj.data();
  return {
    id: docObj.id,
    uid: data.uid ?? docObj.id,
    fullName: data.fullName ?? data.name ?? data.displayName ?? "",
    email: data.email ?? "",
    phoneNumber: data.phoneNumber ?? data.phone ?? "",
    role: data.role ?? "admin",
    createdAt: data.createdAt ?? null,
  };
}

function _defaultMaterialPricingPayload() {
  return {
    pricingStructureVersion: MATERIAL_PRICING_V2_VERSION,
    unitNote: "All dimensions are in feet (ft). Area is calculated as L × H in sq ft.",
    baseInstallationFeePkr: 0,
    hardwarePkrSqft: 80,
    labourPkrSqft: 80,
    aluminumFrameDiscountPercent: 0,
    aluminumBrandDiscounts: {
      chawla: 3,
      prime: 5,
      pak_alco: 7,
      alcon: 8,
      metallife: 10,
      metallex: 12,
      premium: 15,
      pak_altech: 6,
    },
    lines: [
      { id: "windows.upvc.single", label: "Windows · UPVC · Single glazing (legacy fallback)", pricePerSqft: 2800 },
      { id: "windows.upvc.double", label: "Windows · UPVC · Double glazing (legacy fallback)", pricePerSqft: 3200 },
      ...SIMPLE_CATEGORY_PRICING_LINES,
    ],
    aluminumSectionPricesV2: defaultAluminumSectionPricesV2(),
    aluminumColorAddonRowsV2: defaultAluminumColorAddonRowsV2(),
    georgianBarRateRowsV2: defaultGeorgianBarRateRowsV2(),
    glassRateRowsV2: defaultGlassRateRowsV2(),
    aluminumRates: defaultAluminumRates(),
    aluminumColorAddons: defaultAluminumColorAddons(),
    aluminumPanelHandleProfiles: defaultAluminumPanelHandleProfiles(),
    glassPricing: defaultGlassPricing(),
    upvcPricing: defaultUpvcPricing(),
    meshZigzagHingedPkrSqft: 750,
    georgianBarPkrSqft: DEFAULT_GEORGIAN_BAR_PRICE_PER_SQFT,
    updatedAt: serverTimestamp(),
  };
}

export async function getMaterialPricing() {
  const refDoc = doc(db, APP_CONFIG_COLLECTION, MATERIAL_PRICING_DOC_ID);
  const snap = await getDoc(refDoc);
  const defaults = _defaultMaterialPricingPayload();
  if (!snap.exists()) {
    const payload = defaults;
    await setDoc(refDoc, payload, { merge: true });
    return payload;
  }
  const data = snap.data() ?? {};
  // Backward compatibility for earlier admin schema drafts.
  const migrated = { ...data };
  if (!migrated.aluminumRates && migrated.aluminumBrands) migrated.aluminumRates = migrated.aluminumBrands;
  if (!migrated.aluminumPanelHandleProfiles && migrated.aluminumPanelPricing?.handleProfiles) {
    migrated.aluminumPanelHandleProfiles = migrated.aluminumPanelPricing.handleProfiles;
  }
  const isEmptyObj = (v) => v && typeof v === "object" && !Array.isArray(v) && !Object.keys(v).length;
  const isEmptyList = (v) => Array.isArray(v) && v.length === 0;
  const pickMap = (key) => (migrated[key] == null || isEmptyObj(migrated[key]) ? defaults[key] : migrated[key]);
  const pickList = (key) => (migrated[key] == null || isEmptyList(migrated[key]) ? defaults[key] : migrated[key]);
  const savedBrandDiscounts = migrated.aluminumBrandDiscounts;
  const mergedBrandDiscounts = savedBrandDiscounts && typeof savedBrandDiscounts === "object" && !Array.isArray(savedBrandDiscounts) && Object.keys(savedBrandDiscounts).length
    ? { ...defaults.aluminumBrandDiscounts, ...savedBrandDiscounts }
    : defaults.aluminumBrandDiscounts;
  const distinctBrandDiscounts = new Set(
    Object.keys(defaults.aluminumBrandDiscounts).map((key) => Number(mergedBrandDiscounts[key]) || 0),
  );
  const aluminumBrandDiscounts = distinctBrandDiscounts.size > 1
    ? mergedBrandDiscounts
    : defaults.aluminumBrandDiscounts;

  // Merge with defaults, but protect against empty maps wiping defaults.
  return {
    ...defaults,
    ...migrated,
    pricingStructureVersion:
      Number(migrated.pricingStructureVersion ?? defaults.pricingStructureVersion) >= MATERIAL_PRICING_V2_VERSION
        ? Number(migrated.pricingStructureVersion)
        : MATERIAL_PRICING_V2_VERSION,
    lines: mergeMaterialPricingLines(migrated.lines, defaults.lines),
    aluminumBrandDiscounts,
    aluminumSectionPricesV2: pickList("aluminumSectionPricesV2"),
    aluminumColorAddonRowsV2: pickList("aluminumColorAddonRowsV2"),
    georgianBarRateRowsV2: pickList("georgianBarRateRowsV2"),
    glassRateRowsV2: pickList("glassRateRowsV2"),
    aluminumRates: pickMap("aluminumRates"),
    aluminumColorAddons: pickMap("aluminumColorAddons"),
    glassPricing: pickMap("glassPricing"),
    upvcPricing: pickMap("upvcPricing"),
    aluminumPanelHandleProfiles: pickMap("aluminumPanelHandleProfiles"),
  };
}

export async function saveMaterialPricing(payload) {
  const refDoc = doc(db, APP_CONFIG_COLLECTION, MATERIAL_PRICING_DOC_ID);
  const defaults = _defaultMaterialPricingPayload();
  const incoming = payload ?? {};
  const isEmptyObj = (v) => v && typeof v === "object" && !Array.isArray(v) && !Object.keys(v).length;
  const isEmptyList = (v) => Array.isArray(v) && v.length === 0;
  const pickMap = (key) => (incoming[key] == null || isEmptyObj(incoming[key]) ? defaults[key] : incoming[key]);
  const pickList = (key) => (incoming[key] == null || isEmptyList(incoming[key]) ? defaults[key] : incoming[key]);
  const patch = {
    ...defaults,
    ...incoming,
    pricingStructureVersion: MATERIAL_PRICING_V2_VERSION,
    lines: mergeMaterialPricingLines(incoming.lines, defaults.lines),
    aluminumSectionPricesV2: pickList("aluminumSectionPricesV2"),
    aluminumColorAddonRowsV2: pickList("aluminumColorAddonRowsV2"),
    georgianBarRateRowsV2: pickList("georgianBarRateRowsV2"),
    glassRateRowsV2: pickList("glassRateRowsV2"),
    aluminumRates: pickMap("aluminumRates"),
    aluminumColorAddons: pickMap("aluminumColorAddons"),
    glassPricing: pickMap("glassPricing"),
    upvcPricing: pickMap("upvcPricing"),
    aluminumPanelHandleProfiles: pickMap("aluminumPanelHandleProfiles"),
    updatedAt: serverTimestamp(),
  };
  await setDoc(refDoc, patch, { merge: true });
}

export async function getQrTrackingUsers(maxItems = 100) {
  const cap = Math.min(Math.max(1, maxItems), 300);

  async function readUserScans(uid, maxScans = 100) {
    let snapshot;
    try {
      snapshot = await getDocs(
        query(
          collection(db, "qr_users", uid, "scans"),
          orderBy("updatedAt", "desc"),
          limit(maxScans),
        ),
      );
    } catch {
      snapshot = await getDocs(query(collection(db, "qr_users", uid, "scans"), limit(maxScans)));
    }
    return snapshot.docs.map((item) => ({
      id: item.id,
      ...(item.data() ?? {}),
    }));
  }

  let usersSnapshot;
  try {
    usersSnapshot = await getDocs(query(collection(db, "qr_users"), orderBy("updatedAt", "desc"), limit(cap)));
  } catch {
    usersSnapshot = await getDocs(query(collection(db, "qr_users"), limit(cap)));
  }

  const rows = await Promise.all(
    usersSnapshot.docs.map(async (item) => {
      const data = item.data() ?? {};
      const scans = await readUserScans(item.id, 100);
      scans.sort((a, b) => {
        const aMs =
          typeof a.updatedAt?.toMillis === "function"
            ? a.updatedAt.toMillis()
            : typeof a.createdAt?.toMillis === "function"
              ? a.createdAt.toMillis()
              : 0;
        const bMs =
          typeof b.updatedAt?.toMillis === "function"
            ? b.updatedAt.toMillis()
            : typeof b.createdAt?.toMillis === "function"
              ? b.createdAt.toMillis()
              : 0;
        return bMs - aMs;
      });
      return {
        id: item.id,
        uid: item.id,
        ...(data ?? {}),
        scans,
      };
    }),
  );

  const mergedRows = new Map();

  function identityKey(row) {
    const email = String(row?.email ?? "").trim().toLowerCase();
    if (email) return `email:${email}`;
    const fullName = String(row?.fullName ?? row?.name ?? "").trim().toLowerCase();
    if (fullName) return `name:${fullName}`;
    return `uid:${String(row?.uid ?? row?.id ?? "").trim()}`;
  }

  for (const row of rows) {
    const key = identityKey(row);
    const existing = mergedRows.get(key);
    if (!existing) {
      mergedRows.set(key, {
        ...row,
        scans: Array.isArray(row?.scans) ? [...row.scans] : [],
      });
      continue;
    }

    const existingScans = Array.isArray(existing.scans) ? existing.scans : [];
    const nextScans = Array.isArray(row?.scans) ? row.scans : [];
    const existingUpdatedAtMs =
      typeof existing.updatedAt?.toMillis === "function"
        ? existing.updatedAt.toMillis()
        : typeof existing.createdAt?.toMillis === "function"
          ? existing.createdAt.toMillis()
          : 0;
    const rowUpdatedAtMs =
      typeof row?.updatedAt?.toMillis === "function"
        ? row.updatedAt.toMillis()
        : typeof row?.createdAt?.toMillis === "function"
          ? row.createdAt.toMillis()
          : 0;
    const preferred = rowUpdatedAtMs > existingUpdatedAtMs ? row : existing;

    mergedRows.set(key, {
      ...existing,
      ...preferred,
      uid: existing.uid || row.uid,
      id: existing.id || row.id,
      fullName: preferred.fullName || existing.fullName || row.fullName,
      email: preferred.email || existing.email || row.email,
      totalScans: Number(existing.totalScans ?? 0) + Number(row.totalScans ?? 0),
      instagramScans: Number(existing.instagramScans ?? 0) + Number(row.instagramScans ?? 0),
      facebookScans: Number(existing.facebookScans ?? 0) + Number(row.facebookScans ?? 0),
      scans: [...existingScans, ...nextScans],
    });
  }

  const dedupedRows = Array.from(mergedRows.values());
  dedupedRows.sort((a, b) => Number(b.totalScans ?? 0) - Number(a.totalScans ?? 0));
  return dedupedRows;
}

const SOCIAL_CALENDAR_DESIGNS_COLLECTION = "social_calendar_designs";

function localIsoDate(d) {
  const y = d.getFullYear();
  const mo = String(d.getMonth() + 1).padStart(2, "0");
  const da = String(d.getDate()).padStart(2, "0");
  return `${y}-${mo}-${da}`;
}

/** Stable doc id for a 16th–15th (local) period. */
export function socialCalendarDesignDocId(start, end) {
  return `${localIsoDate(start)}_${localIsoDate(end)}`;
}

/**
 * @returns {Promise<{ id: string, assignments: Record<string, string[]> | null, feasibilityPdfUrl: string | null, feasibilityPdfPath: string | null }>}
 */
export async function getSocialCalendarDesign(start, end) {
  const id = socialCalendarDesignDocId(start, end);
  const snap = await getDoc(doc(db, SOCIAL_CALENDAR_DESIGNS_COLLECTION, id));
  if (!snap.exists()) {
    return { id, assignments: null, feasibilityPdfUrl: null, feasibilityPdfPath: null };
  }
  const data = snap.data() ?? {};
  /** @type {Record<string, string[]> | null} */
  let assignments = null;
  const raw = data.assignments;
  if (raw && typeof raw === "object") {
    assignments = {};
    for (const [k, v] of Object.entries(raw)) {
      if (Array.isArray(v)) {
        assignments[k] = v.map((x) => String(x));
      }
    }
  }
  const feasibilityPdfUrl = typeof data.feasibilityPdfUrl === "string" ? data.feasibilityPdfUrl : null;
  const feasibilityPdfPath = typeof data.feasibilityPdfPath === "string" ? data.feasibilityPdfPath : null;
  return { id, assignments, feasibilityPdfUrl, feasibilityPdfPath };
}

export async function saveSocialCalendarDesign({
  start,
  end,
  assignments,
  feasibilityPdfUrl,
  feasibilityPdfPath,
} = {}) {
  if (!start || !end) throw new Error("Period start and end are required.");
  const id = socialCalendarDesignDocId(start, end);
  const patch = {
    periodStartLocal: localIsoDate(start),
    periodEndLocal: localIsoDate(end),
    assignments: assignments ?? {},
    updatedAt: serverTimestamp(),
  };
  if (feasibilityPdfUrl) {
    patch.feasibilityPdfUrl = feasibilityPdfUrl;
  }
  if (feasibilityPdfPath) {
    patch.feasibilityPdfPath = feasibilityPdfPath;
  }
  await setDoc(doc(db, SOCIAL_CALENDAR_DESIGNS_COLLECTION, id), patch, { merge: true });
}

const MAX_FEASIBILITY_PDF_BYTES = 15 * 1024 * 1024;

const SOCIAL_DAILY_PLATFORM_LINKS_COLLECTION = "social_daily_platform_links";

export const SOCIAL_PLATFORM_KEYS = [
  "facebook",
  "instagram",
  "threads",
  "x",
  "tiktok",
  "snapchat",
  "youtube",
  "linkedin",
  "google_business",
];

/** Labels for admin UI (daily checklist / super-admin monitoring). */
export const SOCIAL_PLATFORM_LABELS = {
  facebook: "Facebook",
  instagram: "Instagram",
  threads: "Threads",
  x: "X (Twitter)",
  tiktok: "Tiktok",
  snapchat: "Snapchat",
  youtube: "Youtube",
  linkedin: "Linked In",
  google_business: "Google Business Profile",
};

function emptySocialPlatformMap() {
  /** @type {Record<string, { checked: boolean, url: string }>} */
  const out = {};
  for (const k of SOCIAL_PLATFORM_KEYS) {
    out[k] = { checked: false, url: "" };
  }
  return out;
}

/**
 * @param {string} dateKey Local YYYY-MM-DD
 * @returns {Promise<{ dateKey: string, platforms: Record<string, { checked: boolean, url: string }>, contentHint: string }>}
 */
export async function getSocialDailyPlatformLinks(dateKey) {
  if (!dateKey || typeof dateKey !== "string") {
    throw new Error("Invalid date key.");
  }
  const snap = await getDoc(doc(db, SOCIAL_DAILY_PLATFORM_LINKS_COLLECTION, dateKey));
  const base = emptySocialPlatformMap();
  if (!snap.exists()) {
    return { dateKey, platforms: base, contentHint: "" };
  }
  const data = snap.data() ?? {};
  const raw = data.platforms;
  if (raw && typeof raw === "object") {
    for (const k of SOCIAL_PLATFORM_KEYS) {
      const row = raw[k];
      if (row && typeof row === "object") {
        base[k] = {
          checked: Boolean(row.checked),
          url: typeof row.url === "string" ? row.url : "",
        };
      }
    }
  }
  return {
    dateKey,
    platforms: base,
    contentHint: typeof data.contentHint === "string" ? data.contentHint : "",
  };
}

/**
 * @param {string} dateKey Local YYYY-MM-DD
 * @param {Record<string, { checked: boolean, url: string }>} platforms
 * @param {string} [contentHint] e.g. "post" | "reel"
 */
export async function saveSocialDailyPlatformLinks(dateKey, platforms, contentHint = "", submittedByUid = null) {
  if (!dateKey || typeof dateKey !== "string") {
    throw new Error("Invalid date key.");
  }
  const cleaned = emptySocialPlatformMap();
  for (const k of SOCIAL_PLATFORM_KEYS) {
    const row = platforms?.[k];
    cleaned[k] = {
      checked: Boolean(row?.checked),
      url: typeof row?.url === "string" ? row.url.trim() : "",
    };
  }
  const patch = {
    dateKey,
    platforms: cleaned,
    contentHint: String(contentHint ?? "").slice(0, 32),
    updatedAt: serverTimestamp(),
  };
  if (submittedByUid && typeof submittedByUid === "string") {
    patch.submittedByUid = submittedByUid;
  }
  await setDoc(doc(db, SOCIAL_DAILY_PLATFORM_LINKS_COLLECTION, dateKey), patch, { merge: true });
}

export async function uploadSocialCalendarFeasibilityPdf(periodDocId, file) {
  if (!periodDocId) throw new Error("Missing calendar period id.");
  if (!file || !(file instanceof Blob)) throw new Error("Choose a PDF file.");
  const name = String(file.name ?? "");
  const mime = String(file.type ?? "");
  const looksPdf = mime === "application/pdf" || name.toLowerCase().endsWith(".pdf");
  if (!looksPdf) throw new Error("Please upload a PDF document.");
  if (file.size > MAX_FEASIBILITY_PDF_BYTES) {
    throw new Error("PDF must be 15 MB or smaller.");
  }
  const storagePath = `admin_social_calendar/${periodDocId}/feasibility_${Date.now()}.pdf`;
  const storageRef = ref(storage, storagePath);
  await uploadBytes(storageRef, file, { contentType: "application/pdf" });
  const feasibilityPdfUrl = await getDownloadURL(storageRef);
  return { feasibilityPdfUrl, feasibilityPdfPath: storagePath };
}

const SOCIAL_REPORTER_WEEKLY_ROOT = "social_reporter_weekly";
const SOCIAL_REPORTER_MONTHLY_ROOT = "social_reporter_monthly";
const MAX_SOCIAL_REPORT_PDF_BYTES = 15 * 1024 * 1024;

/** Local Monday 00:00 of the ISO week containing `reference`. */
export function getMondayOfWeekLocal(reference = new Date()) {
  const x = new Date(reference.getFullYear(), reference.getMonth(), reference.getDate(), 12, 0, 0);
  const dow = x.getDay();
  const offset = dow === 0 ? -6 : 1 - dow;
  x.setDate(x.getDate() + offset);
  return x;
}

function isoDateParts(d) {
  const y = d.getFullYear();
  const mo = String(d.getMonth() + 1).padStart(2, "0");
  const da = String(d.getDate()).padStart(2, "0");
  return `${y}-${mo}-${da}`;
}

/** Monday date key YYYY-MM-DD for the week containing `reference`. */
export function currentWeekKeyLocal(reference = new Date()) {
  return isoDateParts(getMondayOfWeekLocal(reference));
}

/**
 * Monday YYYY-MM-DD that starts the calendar week *after* the week containing `reference`.
 * Used for social reporter weekly PDFs (submit for the upcoming week, not the partial current week).
 */
export function nextWeekMondayKeyLocal(reference = new Date()) {
  const thisMonday = getMondayOfWeekLocal(reference);
  const nextMonday = new Date(
    thisMonday.getFullYear(),
    thisMonday.getMonth(),
    thisMonday.getDate() + 7,
    12,
    0,
    0,
  );
  return isoDateParts(nextMonday);
}

/** Calendar month key YYYY-MM. */
export function currentMonthKeyLocal(reference = new Date()) {
  return `${reference.getFullYear()}-${String(reference.getMonth() + 1).padStart(2, "0")}`;
}

export async function getSocialReporterWeeklyReport(uid, reference = new Date()) {
  if (!uid) return null;
  const weekKey = nextWeekMondayKeyLocal(reference);
  const snap = await getDoc(doc(db, SOCIAL_REPORTER_WEEKLY_ROOT, uid, "weeks", weekKey));
  if (!snap.exists()) return null;
  const data = snap.data() ?? {};
  if (!data.pdfUrl) return null;
  return { weekKey, ...data };
}

export async function getSocialReporterMonthlyReport(uid, reference = new Date()) {
  if (!uid) return null;
  const monthKey = currentMonthKeyLocal(reference);
  const snap = await getDoc(doc(db, SOCIAL_REPORTER_MONTHLY_ROOT, uid, "months", monthKey));
  if (!snap.exists()) return null;
  const data = snap.data() ?? {};
  if (!data.pdfUrl) return null;
  return { monthKey, ...data };
}

function assertPdfFile(file) {
  if (!file || !(file instanceof Blob)) throw new Error("Choose a PDF file.");
  const name = String(file.name ?? "");
  const mime = String(file.type ?? "");
  const looksPdf = mime === "application/pdf" || name.toLowerCase().endsWith(".pdf");
  if (!looksPdf) throw new Error("Please upload a single PDF document.");
  if (file.size > MAX_SOCIAL_REPORT_PDF_BYTES) {
    throw new Error("PDF must be 15 MB or smaller.");
  }
}

export async function uploadSocialReporterWeeklyPdf(uid, file) {
  if (!uid) throw new Error("Not signed in.");
  assertPdfFile(file);
  const weekKey = nextWeekMondayKeyLocal(new Date());
  const storagePath = `social_reporter_compliance/${uid}/weekly_${weekKey}_${Date.now()}.pdf`;
  const storageRef = ref(storage, storagePath);
  await uploadBytes(storageRef, file, { contentType: "application/pdf" });
  const pdfUrl = await getDownloadURL(storageRef);
  await setDoc(
    doc(db, SOCIAL_REPORTER_WEEKLY_ROOT, uid, "weeks", weekKey),
    {
      uid,
      weekStartLocal: weekKey,
      pdfUrl,
      pdfPath: storagePath,
      submittedAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    },
    { merge: true },
  );
  return { weekKey, pdfUrl };
}

export async function uploadSocialReporterMonthlyPdf(uid, file) {
  if (!uid) throw new Error("Not signed in.");
  assertPdfFile(file);
  const monthKey = currentMonthKeyLocal(new Date());
  const storagePath = `social_reporter_compliance/${uid}/monthly_${monthKey}_${Date.now()}.pdf`;
  const storageRef = ref(storage, storagePath);
  await uploadBytes(storageRef, file, { contentType: "application/pdf" });
  const pdfUrl = await getDownloadURL(storageRef);
  await setDoc(
    doc(db, SOCIAL_REPORTER_MONTHLY_ROOT, uid, "months", monthKey),
    {
      uid,
      monthKey,
      pdfUrl,
      pdfPath: storagePath,
      submittedAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    },
    { merge: true },
  );
  return { monthKey, pdfUrl };
}

const SOCIAL_REPORTER_SETTINGS_COLLECTION = "social_reporter_settings";

/** First local calendar day of the month after `reference` (used after feasibility approval). */
export function firstDayOfNextCalendarMonthLocal(reference = new Date()) {
  const y = reference.getFullYear();
  const m = reference.getMonth();
  return new Date(y, m + 1, 1, 0, 0, 0, 0);
}

/**
 * @returns {Promise<{ canSubmit: boolean, message?: string }>}
 */
export async function getSocialReporterDailySubmissionGate(uid) {
  if (!uid) return { canSubmit: true };
  const snap = await getDoc(doc(db, SOCIAL_REPORTER_SETTINGS_COLLECTION, uid));
  if (!snap.exists()) return { canSubmit: true };
  const data = snap.data() ?? {};
  const from = data.dailySubmissionsAllowedFrom;
  if (typeof from !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(from)) {
    return { canSubmit: true };
  }
  const todayKey = localIsoDate(new Date());
  if (todayKey < from) {
    return {
      canSubmit: false,
      message: `Daily checklists unlock on ${from} (first day of the calendar month after feasibility approval).`,
    };
  }
  return { canSubmit: true };
}

/**
 * Super admin: after approving feasibility for a period, the reporter may submit daily checklists from the 1st of next calendar month onward.
 */
export async function approveReporterDailySubmissionsFromNextMonth(reporterUid, periodDocId) {
  if (!reporterUid) throw new Error("Reporter is required.");
  if (!periodDocId || typeof periodDocId !== "string") throw new Error("Period id is required.");
  const unlockDate = firstDayOfNextCalendarMonthLocal(new Date());
  const y = unlockDate.getFullYear();
  const mo = String(unlockDate.getMonth() + 1).padStart(2, "0");
  const da = String(unlockDate.getDate()).padStart(2, "0");
  const dailySubmissionsAllowedFrom = `${y}-${mo}-${da}`;
  await setDoc(
    doc(db, SOCIAL_REPORTER_SETTINGS_COLLECTION, reporterUid),
    {
      dailySubmissionsAllowedFrom,
      lastApprovedFeasibilityPeriodDocId: periodDocId,
      feasibilityApprovedAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    },
    { merge: true },
  );
  return { dailySubmissionsAllowedFrom };
}

/**
 * @returns {Promise<Array<{ id: string, weekKey: string, pdfUrl?: string, submittedAt?: unknown }>>}
 */
export async function listSocialReporterWeeklyReports(uid, maxItems = 120) {
  if (!uid) return [];
  const cap = Math.min(Math.max(1, maxItems), 500);
  const snap = await getDocs(query(collection(db, SOCIAL_REPORTER_WEEKLY_ROOT, uid, "weeks"), limit(cap)));
  return snap.docs
    .map((d) => {
      const data = d.data() ?? {};
      return {
        id: d.id,
        weekKey: d.id,
        pdfUrl: typeof data.pdfUrl === "string" ? data.pdfUrl : "",
        submittedAt: data.submittedAt ?? data.updatedAt ?? null,
      };
    })
    .filter((row) => row.pdfUrl)
    .sort((a, b) => String(b.weekKey).localeCompare(String(a.weekKey)));
}

/**
 * @returns {Promise<Array<{ id: string, monthKey: string, pdfUrl?: string, submittedAt?: unknown }>>}
 */
export async function listSocialReporterMonthlyReports(uid, maxItems = 120) {
  if (!uid) return [];
  const cap = Math.min(Math.max(1, maxItems), 500);
  const snap = await getDocs(query(collection(db, SOCIAL_REPORTER_MONTHLY_ROOT, uid, "months"), limit(cap)));
  return snap.docs
    .map((d) => {
      const data = d.data() ?? {};
      return {
        id: d.id,
        monthKey: d.id,
        pdfUrl: typeof data.pdfUrl === "string" ? data.pdfUrl : "",
        submittedAt: data.submittedAt ?? data.updatedAt ?? null,
      };
    })
    .filter((row) => row.pdfUrl)
    .sort((a, b) => String(b.monthKey).localeCompare(String(a.monthKey)));
}

/**
 * @returns {Promise<Array<{ id: string, periodStartLocal?: string, periodEndLocal?: string, feasibilityPdfUrl?: string, updatedAt?: unknown }>>}
 */
export async function listSocialCalendarDesigns(maxItems = 200) {
  const cap = Math.min(Math.max(1, maxItems), 500);
  const snap = await getDocs(query(collection(db, SOCIAL_CALENDAR_DESIGNS_COLLECTION), limit(cap)));
  return snap.docs
    .map((d) => {
      const data = d.data() ?? {};
      return {
        id: d.id,
        periodStartLocal: typeof data.periodStartLocal === "string" ? data.periodStartLocal : "",
        periodEndLocal: typeof data.periodEndLocal === "string" ? data.periodEndLocal : "",
        feasibilityPdfUrl: typeof data.feasibilityPdfUrl === "string" ? data.feasibilityPdfUrl : "",
        updatedAt: data.updatedAt ?? null,
      };
    })
    .filter((row) => row.feasibilityPdfUrl)
    .sort((a, b) => String(b.periodStartLocal || "").localeCompare(String(a.periodStartLocal || "")));
}

/**
 * Daily checklist docs saved by this reporter (requires submittedByUid on writes).
 */
function parsePlatformsFromDailyDocData(data) {
  const base = emptySocialPlatformMap();
  const raw = data?.platforms;
  if (raw && typeof raw === "object") {
    for (const k of SOCIAL_PLATFORM_KEYS) {
      const row = raw[k];
      if (row && typeof row === "object") {
        base[k] = {
          checked: Boolean(row.checked),
          url: typeof row.url === "string" ? row.url : "",
        };
      }
    }
  }
  return base;
}

/**
 * Daily checklist docs for a reporter, including full platform rows for display.
 * @returns {Promise<Array<{ dateKey: string, contentHint: string, updatedAt?: unknown, platforms: Record<string, { checked: boolean, url: string }> }>>}
 */
export async function getSocialDailyPlatformLinksForReporter(submittedByUid, maxItems = 200) {
  if (!submittedByUid) return [];
  const cap = Math.min(Math.max(1, maxItems), 500);
  const snap = await getDocs(
    query(
      collection(db, SOCIAL_DAILY_PLATFORM_LINKS_COLLECTION),
      where("submittedByUid", "==", submittedByUid),
      limit(cap),
    ),
  );
  return snap.docs
    .map((d) => {
      const data = d.data() ?? {};
      return {
        dateKey: d.id,
        updatedAt: data.updatedAt ?? null,
        contentHint: typeof data.contentHint === "string" ? data.contentHint : "",
        platforms: parsePlatformsFromDailyDocData(data),
      };
    })
    .sort((a, b) => String(b.dateKey).localeCompare(String(a.dateKey)));
}

const SOCIAL_CONTENT_PLANNER_DAYS_COLLECTION = "social_content_planner_days";
const SOCIAL_CONTENT_PLANNER_STORAGE_ROOT = "social_content_planner";
const MAX_SOCIAL_CONTENT_IMAGE_BYTES = 10 * 1024 * 1024;

export const SOCIAL_CONTENT_TYPES = [
  { key: "videos", label: "Videos" },
  { key: "reels", label: "Reels" },
  { key: "statics", label: "Statics" },
];

export const SOCIAL_CALENDAR_TYPE_OPTIONS = [
  ...SOCIAL_CONTENT_TYPES,
  { key: "day_off", label: "Day Off" },
  { key: "event", label: "Event" },
  { key: "custom", label: "Custom text" },
];

const SOCIAL_CONTENT_TYPE_KEYS = new Set(SOCIAL_CONTENT_TYPES.map((x) => x.key));
const SOCIAL_CALENDAR_TYPE_KEYS = new Set(SOCIAL_CALENDAR_TYPE_OPTIONS.map((x) => x.key));

function assertSocialContentTypeKey(value) {
  const key = String(value ?? "").trim();
  if (!SOCIAL_CONTENT_TYPE_KEYS.has(key)) {
    throw new Error("Invalid content type.");
  }
  return key;
}

function assertSocialCalendarTypeKey(value) {
  const key = String(value ?? "").trim();
  if (!SOCIAL_CALENDAR_TYPE_KEYS.has(key)) {
    throw new Error("Invalid calendar type.");
  }
  return key;
}

function cleanPlannerActor(actor = {}) {
  return {
    uid: String(actor.uid ?? "").trim(),
    name: String(actor.name ?? actor.fullName ?? actor.email ?? "Admin").trim().slice(0, 120) || "Admin",
    role: String(actor.role ?? "").trim().slice(0, 80),
  };
}

function normalizePlannerStringList(values, fallback = "") {
  const out = [];
  if (Array.isArray(values)) {
    for (const value of values) {
      const text = String(value ?? "").trim();
      if (text && !out.includes(text)) out.push(text);
    }
  }
  const fallbackText = String(fallback ?? "").trim();
  if (fallbackText && !out.includes(fallbackText)) out.unshift(fallbackText);
  return out.slice(0, 40);
}

function normalizePlannerSubmission(submission) {
  const imageUrls = normalizePlannerStringList(submission?.imageUrls, submission?.imageUrl);
  const imagePaths = normalizePlannerStringList(submission?.imagePaths, submission?.imagePath);
  return {
    imageUrl: imageUrls[0] ?? "",
    imagePath: imagePaths[0] ?? "",
    imageUrls,
    imagePaths,
    ideaText: typeof submission?.ideaText === "string" ? submission.ideaText : "",
    editedAt: typeof submission?.editedAt === "string" ? submission.editedAt : "",
    editedByUid: typeof submission?.editedByUid === "string" ? submission.editedByUid : "",
    editedByName: typeof submission?.editedByName === "string" ? submission.editedByName : "",
    editCount: Number.isFinite(Number(submission?.editCount)) ? Number(submission.editCount) : 0,
    updatedByUid: typeof submission?.updatedByUid === "string" ? submission.updatedByUid : "",
    updatedAt: submission?.updatedAt ?? null,
  };
}

function normalizePlannerSection(section) {
  const rawComments = Array.isArray(section?.comments) ? section.comments : [];
  const legacySubmission = normalizePlannerSubmission(section);
  const rawSubmissions = Array.isArray(section?.submissions) ? section.submissions : [];
  const submissions = rawSubmissions.slice(0, 20).map((submission) => normalizePlannerSubmission(submission));
  const hasLegacySubmission =
    legacySubmission.imageUrl || legacySubmission.imagePath || legacySubmission.ideaText.trim();
  if (hasLegacySubmission) {
    submissions[0] = {
      ...legacySubmission,
      ...(submissions[0] ?? {}),
      imageUrl: submissions[0]?.imageUrl || legacySubmission.imageUrl,
      imagePath: submissions[0]?.imagePath || legacySubmission.imagePath,
      imageUrls: submissions[0]?.imageUrls?.length ? submissions[0].imageUrls : legacySubmission.imageUrls,
      imagePaths: submissions[0]?.imagePaths?.length ? submissions[0].imagePaths : legacySubmission.imagePaths,
      ideaText: submissions[0]?.ideaText || legacySubmission.ideaText,
    };
  }
  return {
    imageUrl: typeof section?.imageUrl === "string" ? section.imageUrl : "",
    imagePath: typeof section?.imagePath === "string" ? section.imagePath : "",
    ideaText: typeof section?.ideaText === "string" ? section.ideaText : "",
    submissions,
    finalCommentId: typeof section?.finalCommentId === "string" ? section.finalCommentId : "",
    comments: rawComments
      .filter((comment) => comment && typeof comment === "object")
      .map((comment) => ({
        id: String(comment.id ?? ""),
        body: String(comment.body ?? ""),
        authorUid: String(comment.authorUid ?? ""),
        authorName: String(comment.authorName ?? "Admin"),
        authorRole: String(comment.authorRole ?? ""),
        createdAtIso: String(comment.createdAtIso ?? ""),
      }))
      .filter((comment) => comment.id && comment.body),
  };
}

function emptyPlannerSections() {
  return Object.fromEntries(SOCIAL_CONTENT_TYPES.map(({ key }) => [key, normalizePlannerSection(null)]));
}

function normalizePlannerDay(dateKey, data = {}) {
  const sections = emptyPlannerSections();
  const rawSections = data.sections && typeof data.sections === "object" ? data.sections : {};
  for (const { key } of SOCIAL_CONTENT_TYPES) {
    sections[key] = normalizePlannerSection(rawSections[key]);
  }
  const contentType = SOCIAL_CALENDAR_TYPE_KEYS.has(String(data.contentType ?? ""))
    ? String(data.contentType)
    : "";
  return {
    dateKey,
    contentType,
    customContentText: contentType === "custom" ? String(data.customContentText ?? "").trim().slice(0, 120) : "",
    sections,
    updatedAt: data.updatedAt ?? null,
    updatedByUid: typeof data.updatedByUid === "string" ? data.updatedByUid : "",
  };
}

function normalizePlannerSubmissionIndex(value) {
  const index = Number(value ?? 0);
  if (!Number.isInteger(index) || index < 0 || index > 19) {
    throw new Error("Invalid submission slot.");
  }
  return index;
}

function setPlannerSubmissionAt(section, index, patch) {
  const submissions = Array.isArray(section?.submissions)
    ? section.submissions.map((submission) => normalizePlannerSubmission(submission))
    : [];
  while (submissions.length <= index) {
    submissions.push(normalizePlannerSubmission(null));
  }
  submissions[index] = {
    ...normalizePlannerSubmission(submissions[index]),
    ...patch,
  };
  return submissions;
}

export async function getSocialContentPlannerDay(dateKey) {
  if (!dateKey || typeof dateKey !== "string") throw new Error("Invalid date key.");
  await waitForCurrentAuthUser();
  const snap = await getDoc(doc(db, SOCIAL_CONTENT_PLANNER_DAYS_COLLECTION, dateKey));
  return normalizePlannerDay(dateKey, snap.exists() ? snap.data() ?? {} : {});
}

export async function saveSocialContentPlannerDayType(dateKey, contentType, actor = {}, customContentText = "") {
  if (!dateKey || typeof dateKey !== "string") throw new Error("Invalid date key.");
  const key = contentType ? assertSocialCalendarTypeKey(contentType) : "";
  const cleanActor = cleanPlannerActor(actor);
  const cleanCustomContentText = key === "custom" ? String(customContentText ?? "").trim().slice(0, 120) : "";
  await setDoc(
    doc(db, SOCIAL_CONTENT_PLANNER_DAYS_COLLECTION, dateKey),
    {
      dateKey,
      contentType: key,
      customContentText: cleanCustomContentText,
      updatedByUid: cleanActor.uid,
      updatedAt: serverTimestamp(),
    },
    { merge: true },
  );
}

export async function saveSocialContentPlannerSectionIdea(dateKey, sectionKey, ideaText, actor = {}, submissionIndex = 0) {
  if (!dateKey || typeof dateKey !== "string") throw new Error("Invalid date key.");
  const key = assertSocialContentTypeKey(sectionKey);
  const index = normalizePlannerSubmissionIndex(submissionIndex);
  const cleanActor = cleanPlannerActor(actor);
  const text = String(ideaText ?? "").slice(0, 5000);
  const current = await getSocialContentPlannerDay(dateKey);
  const section = current.sections[key] ?? normalizePlannerSection(null);
  const existingSubmission = normalizePlannerSubmission(section.submissions?.[index]);
  const isEditedIdea = Boolean(existingSubmission.ideaText.trim()) && existingSubmission.ideaText !== text;
  const editedPatch = isEditedIdea
    ? {
        editedAt: new Date().toISOString(),
        editedByUid: cleanActor.uid,
        editedByName: cleanActor.name,
        editCount: (Number(existingSubmission.editCount) || 0) + 1,
      }
    : {
        editedAt: existingSubmission.editedAt,
        editedByUid: existingSubmission.editedByUid,
        editedByName: existingSubmission.editedByName,
        editCount: existingSubmission.editCount,
      };
  const sectionPatch = {
    submissions: setPlannerSubmissionAt(section, index, {
      ideaText: text,
      ...editedPatch,
      updatedByUid: cleanActor.uid,
      updatedAt: new Date().toISOString(),
    }),
    updatedByUid: cleanActor.uid,
    updatedAt: serverTimestamp(),
  };
  if (index === 0) {
    sectionPatch.ideaText = text;
    sectionPatch.editedAt = editedPatch.editedAt;
    sectionPatch.editedByUid = editedPatch.editedByUid;
    sectionPatch.editedByName = editedPatch.editedByName;
    sectionPatch.editCount = editedPatch.editCount;
  }
  await setDoc(
    doc(db, SOCIAL_CONTENT_PLANNER_DAYS_COLLECTION, dateKey),
    {
      dateKey,
      sections: {
        [key]: sectionPatch,
      },
      updatedByUid: cleanActor.uid,
      updatedAt: serverTimestamp(),
    },
    { merge: true },
  );
}

export async function uploadSocialContentPlannerSectionImage(dateKey, sectionKey, file, actor = {}, submissionIndex = 0) {
  if (!dateKey || typeof dateKey !== "string") throw new Error("Invalid date key.");
  const key = assertSocialContentTypeKey(sectionKey);
  const index = normalizePlannerSubmissionIndex(submissionIndex);
  const files = file instanceof Blob ? [file] : Array.from(file ?? []);
  if (files.length === 0) throw new Error("Choose at least one image file.");
  for (const item of files) {
    if (!item || !(item instanceof Blob)) throw new Error("Choose image files only.");
    const mime = String(item.type ?? "");
    if (!mime.startsWith("image/")) throw new Error("Please upload image files only.");
    if (item.size > MAX_SOCIAL_CONTENT_IMAGE_BYTES) {
      throw new Error("Each image must be 10 MB or smaller.");
    }
  }
  const cleanActor = cleanPlannerActor(actor);
  const uploaded = [];
  for (const [fileIndex, item] of files.entries()) {
    const mime = String(item.type ?? "");
    const ext = String(item.name ?? "").split(".").pop()?.toLowerCase().replace(/[^a-z0-9]/g, "") || "jpg";
    const storagePath = `${SOCIAL_CONTENT_PLANNER_STORAGE_ROOT}/${dateKey}/${key}/submission_${index + 1}_picture_${Date.now()}_${fileIndex + 1}.${ext}`;
    const storageRef = ref(storage, storagePath);
    await uploadBytes(storageRef, item, { contentType: mime || "image/jpeg" });
    uploaded.push({ imageUrl: await getDownloadURL(storageRef), imagePath: storagePath });
  }
  const current = await getSocialContentPlannerDay(dateKey);
  const section = current.sections[key] ?? normalizePlannerSection(null);
  const existingSubmission = normalizePlannerSubmission(section.submissions?.[index]);
  const imageUrls = normalizePlannerStringList([
    ...existingSubmission.imageUrls,
    ...uploaded.map((item) => item.imageUrl),
  ]);
  const imagePaths = normalizePlannerStringList([
    ...existingSubmission.imagePaths,
    ...uploaded.map((item) => item.imagePath),
  ]);
  const sectionPatch = {
    submissions: setPlannerSubmissionAt(section, index, {
      imageUrl: imageUrls[0] ?? "",
      imagePath: imagePaths[0] ?? "",
      imageUrls,
      imagePaths,
      updatedByUid: cleanActor.uid,
      updatedAt: new Date().toISOString(),
    }),
    updatedByUid: cleanActor.uid,
    updatedAt: serverTimestamp(),
  };
  if (index === 0) {
    sectionPatch.imageUrl = imageUrls[0] ?? "";
    sectionPatch.imagePath = imagePaths[0] ?? "";
    sectionPatch.imageUrls = imageUrls;
    sectionPatch.imagePaths = imagePaths;
  }
  await setDoc(
    doc(db, SOCIAL_CONTENT_PLANNER_DAYS_COLLECTION, dateKey),
    {
      dateKey,
      sections: {
        [key]: sectionPatch,
      },
      updatedByUid: cleanActor.uid,
      updatedAt: serverTimestamp(),
    },
    { merge: true },
  );
  return { imageUrls, imagePaths };
}

export async function removeSocialContentPlannerSubmissionImage(
  dateKey,
  sectionKey,
  submissionIndex,
  imageUrl,
  actor = {},
) {
  if (!dateKey || typeof dateKey !== "string") throw new Error("Invalid date key.");
  const key = assertSocialContentTypeKey(sectionKey);
  const index = normalizePlannerSubmissionIndex(submissionIndex);
  const targetUrl = String(imageUrl ?? "").trim();
  if (!targetUrl) throw new Error("Image is required.");
  const cleanActor = cleanPlannerActor(actor);
  const current = await getSocialContentPlannerDay(dateKey);
  const section = current.sections[key] ?? normalizePlannerSection(null);
  const submission = normalizePlannerSubmission(section.submissions?.[index]);
  const removeAt = submission.imageUrls.indexOf(targetUrl);
  if (removeAt < 0) throw new Error("Image was not found.");
  const removedPath = submission.imagePaths[removeAt] ?? "";
  const imageUrls = submission.imageUrls.filter((url) => url !== targetUrl);
  const imagePaths = submission.imagePaths.filter((_, pathIndex) => pathIndex !== removeAt);
  const sectionPatch = {
    submissions: setPlannerSubmissionAt(section, index, {
      imageUrl: imageUrls[0] ?? "",
      imagePath: imagePaths[0] ?? "",
      imageUrls,
      imagePaths,
      updatedByUid: cleanActor.uid,
      updatedAt: new Date().toISOString(),
    }),
    updatedByUid: cleanActor.uid,
    updatedAt: serverTimestamp(),
  };
  if (index === 0) {
    sectionPatch.imageUrl = imageUrls[0] ?? "";
    sectionPatch.imagePath = imagePaths[0] ?? "";
    sectionPatch.imageUrls = imageUrls;
    sectionPatch.imagePaths = imagePaths;
  }
  await setDoc(
    doc(db, SOCIAL_CONTENT_PLANNER_DAYS_COLLECTION, dateKey),
    {
      dateKey,
      sections: {
        [key]: sectionPatch,
      },
      updatedByUid: cleanActor.uid,
      updatedAt: serverTimestamp(),
    },
    { merge: true },
  );
  if (removedPath) {
    try {
      await deleteObject(ref(storage, removedPath));
    } catch {
      // Keep the planner document update even if the Storage object was already gone.
    }
  }
  return { imageUrls, imagePaths };
}

export async function addSocialContentPlannerSectionComment(dateKey, sectionKey, body, actor = {}) {
  if (!dateKey || typeof dateKey !== "string") throw new Error("Invalid date key.");
  const key = assertSocialContentTypeKey(sectionKey);
  const text = String(body ?? "").trim();
  if (!text) throw new Error("Comment is required.");
  const cleanActor = cleanPlannerActor(actor);
  const current = await getSocialContentPlannerDay(dateKey);
  const section = current.sections[key] ?? normalizePlannerSection(null);
  const comment = {
    id: `${Date.now()}_${Math.random().toString(36).slice(2, 8)}`,
    body: text.slice(0, 2000),
    authorUid: cleanActor.uid,
    authorName: cleanActor.name,
    authorRole: cleanActor.role,
    createdAtIso: new Date().toISOString(),
  };
  await setDoc(
    doc(db, SOCIAL_CONTENT_PLANNER_DAYS_COLLECTION, dateKey),
    {
      dateKey,
      sections: {
        [key]: {
          comments: [...section.comments, comment],
          updatedByUid: cleanActor.uid,
          updatedAt: serverTimestamp(),
        },
      },
      updatedByUid: cleanActor.uid,
      updatedAt: serverTimestamp(),
    },
    { merge: true },
  );
  return comment;
}

export async function markSocialContentPlannerFinalComment(dateKey, sectionKey, commentId, actor = {}) {
  if (!dateKey || typeof dateKey !== "string") throw new Error("Invalid date key.");
  const key = assertSocialContentTypeKey(sectionKey);
  const id = String(commentId ?? "").trim();
  if (!id) throw new Error("Comment is required.");
  const cleanActor = cleanPlannerActor(actor);
  await setDoc(
    doc(db, SOCIAL_CONTENT_PLANNER_DAYS_COLLECTION, dateKey),
    {
      dateKey,
      sections: {
        [key]: {
          finalCommentId: id,
          finalMarkedByUid: cleanActor.uid,
          finalMarkedAt: serverTimestamp(),
          updatedByUid: cleanActor.uid,
          updatedAt: serverTimestamp(),
        },
      },
      updatedByUid: cleanActor.uid,
      updatedAt: serverTimestamp(),
    },
    { merge: true },
  );
}
