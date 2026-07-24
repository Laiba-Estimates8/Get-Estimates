import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { useParams } from "react-router-dom";
import {
  addHomeownerSubCategoryOption,
  getCategoryDoc,
  getHomeownerCategoriesAdminView,
  removeHomeownerSubCategoryOption,
  uploadCategoryImageToStorage,
  updateHomeownerSubCategoryOption,
  uploadAdminOptionImage,
  uploadProduct,
  isStorageOrAbortCancelledError,
  swapHomeownerSubCategoryOptionPictures,
} from "../firebase/services";
import CategoryCardPriceField from "../components/CategoryCardPriceField.jsx";
import CategoryStylePictureUpload from "../components/CategoryStylePictureUpload.jsx";
import ProductImagesField from "../components/ProductImagesField.jsx";
import ProductPreviewDescription from "../components/ProductPreviewDescription.jsx";
import { toFriendlyError } from "../utils/format.js";
import mainGateIconPng from "../../../../apps/homeowner-app/assets/images/home_owner_main_gate_icon.png";
import entranceDoorIconSvg from "../../../../apps/homeowner-app/assets/images/home_owner_entrance_door_icon.svg?raw";
import roomDoorIconSvg from "../../../../apps/homeowner-app/assets/images/home_owner_room_door_icon.svg?raw";
import slidingWindowIconSvg from "../../../../apps/homeowner-app/assets/images/SlidingWindowIcon.svg?raw";
import hingedWindowIconSvg from "../../../../apps/homeowner-app/assets/images/HingedWindowIcon.svg?raw";
import fixedWindowIconSvg from "../../../../apps/homeowner-app/assets/images/FixedWindowIcon.svg?raw";
import kitchenWardrobeIconSvg from "../../../../apps/homeowner-app/assets/images/home_owner_kitchen_wardrobe_icon.svg?raw";
import aluminumPanelIconSvg from "../../../../apps/homeowner-app/assets/images/home_owner_aluminium_panel_icon.svg?raw";
import clothingWardrobeTintedIconSvg from "../../../../apps/homeowner-app/assets/images/home_owner_clothing_wardrobe_icon.svg?raw";
import railingsIconSvg from "../../../../apps/homeowner-app/assets/images/home_owner_safety_grills_icon.svg?raw";
import safetyGrillsTileIconSvg from "../../../../apps/homeowner-app/assets/images/home_owner_safety_grills_tile_icon.svg?raw";
import architecturePlotIconSvg from "../../../../apps/homeowner-app/assets/images/home_owner_architecture_plot_icon.svg?raw";
import { DEFAULT_SPACE_DESIGNER_ROOM_ICON_SVG } from "../data/spaceDesignerRoomIconsFromApp.js";
import {
  homeownerCanonicalStorageFields,
  homeownerPromotedCategory,
  withHomeownerCategoryContractTags,
} from "../data/homeownerPromotedCategories.js";

/** Aligns with homeowner app hub id (`railings_grills`). */
const RAILINGS_GRILLS_MAIN_ID = "railings_grills";

const CATEGORY_CONFIG = {
  doors_gate: { label: "Doors & Gate", scopeRoots: ["mainGate"] },
  windows: { label: "Windows", scopeRoots: ["windowEstimate"] },
  railings_grills: { label: "Railings & Grills", scopeRoots: ["safetyGrills"] },
  wardrobe_panels: { label: "Wardrobe & Panels", scopeRoots: ["wardrobePanels"] },
  space_designer: { label: "Space Designer", scopeRoots: [] },
  ceilings: { label: "Ceilings", scopeRoots: [] },
  architecture: { label: "Architecture", scopeRoots: [] },
};

/** Matches homeowner Ceilings / Space Designer: transparent tile behind SVG art; office uses app iconBg. */
const SPACE_ROOM_TILE_TRANSPARENT = "#00000000";

/** Generate unique SKU for products */
function generateProductSKU() {
  const now = new Date();
  const dateStr = now.getFullYear().toString().slice(-2) +
    String(now.getMonth() + 1).padStart(2, '0') +
    String(now.getDate()).padStart(2, '0');
  const randomStr = Math.random().toString(36).substring(2, 8).toUpperCase();
  return `SKU-${dateStr}-${randomStr}`;
}

const SPACE_DESIGNER_ROOMS = [
  { id: "kitchen", label: "Kitchen", icon: "🍽", defaultIconColor: SPACE_ROOM_TILE_TRANSPARENT },
  { id: "living_room", label: "Living Room", icon: "🛋", defaultIconColor: SPACE_ROOM_TILE_TRANSPARENT },
  { id: "bedroom", label: "Bedroom", icon: "🛏", defaultIconColor: SPACE_ROOM_TILE_TRANSPARENT },
  { id: "home_office", label: "Home Office", icon: "🖥", defaultIconColor: SPACE_ROOM_TILE_TRANSPARENT },
  { id: "bathroom", label: "Bathroom", icon: "🛁", defaultIconColor: SPACE_ROOM_TILE_TRANSPARENT },
  { id: "dining_room", label: "Dining Room", icon: "📖", defaultIconColor: SPACE_ROOM_TILE_TRANSPARENT },
  { id: "study_room", label: "Study Room", icon: "📚", defaultIconColor: SPACE_ROOM_TILE_TRANSPARENT },
  { id: "restaurant", label: "Restaurant", icon: "🍴", defaultIconColor: SPACE_ROOM_TILE_TRANSPARENT },
  { id: "gaming_room", label: "Gaming Room", icon: "🎮", defaultIconColor: SPACE_ROOM_TILE_TRANSPARENT },
  { id: "office", label: "Office", icon: "💼", defaultIconColor: "#eff6ffff" },
  { id: "attic", label: "Attic", icon: "🏠", defaultIconColor: SPACE_ROOM_TILE_TRANSPARENT },
  { id: "toilet", label: "Toilet", icon: "🚻", defaultIconColor: SPACE_ROOM_TILE_TRANSPARENT },
];

function mergeDefaultSpaceRoomFromDb(room, fromDb) {
  const dbSvg = typeof fromDb?.iconSvg === "string" ? fromDb.iconSvg.trim() : "";
  const dbColor = typeof fromDb?.iconColor === "string" ? fromDb.iconColor.trim() : "";
  const fallbackSvg = DEFAULT_SPACE_DESIGNER_ROOM_ICON_SVG[room.id] ?? "";
  return {
    id: room.id,
    label: fromDb?.label ?? room.label,
    icon: room.icon,
    imageUrl: fromDb?.imageUrl ?? "",
    storagePath: fromDb?.storagePath ?? "",
    iconSvg: dbSvg || fallbackSvg,
    iconColor: dbColor || (room.defaultIconColor ?? ""),
  };
}

const CEILINGS_ROOM_DEFAULTS = SPACE_DESIGNER_ROOMS;

const WINDOW_MATERIALS = [
  { id: "aluminum", label: "Aluminum" },
];

const WINDOW_GLAZING = [
  { id: "single", label: "Single Glaze" },
  { id: "double", label: "Double Glaze" },
];

const WINDOW_FRAME_WIDTHS = ["60mm", "70mm", "80mm"];

const WINDOW_PALETTE_COLORS = ["White", "Black", "Grey", "Wooden"];

const WINDOW_GLASS_TYPES = [
  { id: "tempered", label: "Tempered" },
  { id: "non_tempered", label: "Non Tempered" },
];

const WINDOW_GLASS_THICKNESS_OPTS = ["2mm", "3mm", "4mm", "6mm", "8mm"];

const WINDOW_GEORGIAN_BAR_OPTS = ["Yes", "No"];
const WINDOW_GEORGIAN_BAR_DESIGNS = [
  { id: "grid_2x2", label: "2 × 2", verticalLines: 1, horizontalLines: 1 },
  { id: "grid_3x3", label: "3 × 3", verticalLines: 2, horizontalLines: 2 },
  { id: "grid_2x3", label: "2 × 3", verticalLines: 1, horizontalLines: 2 },
  { id: "grid_3x2", label: "3 × 2", verticalLines: 2, horizontalLines: 1 },
];
const WINDOW_MESH_OPTS = ["Yes", "No"];

function GeorgianBarDesignIcon({ design }) {
  return (
    <span className="georgian-pattern" aria-hidden="true">
      {Array.from({ length: design.verticalLines }, (_, index) => (
        <span
          className="georgian-pattern-line georgian-pattern-line-vertical"
          key={`v-${index}`}
          style={{ left: `${((index + 1) * 100) / (design.verticalLines + 1)}%` }}
        />
      ))}
      {Array.from({ length: design.horizontalLines }, (_, index) => (
        <span
          className="georgian-pattern-line georgian-pattern-line-horizontal"
          key={`h-${index}`}
          style={{ top: `${((index + 1) * 100) / (design.horizontalLines + 1)}%` }}
        />
      ))}
    </span>
  );
}

/** Shown in Tags chips; `window_type:{id}` is appended on upload only (see combinedTags). */
const WINDOW_TYPE_TAG_LABELS = {
  sliding_window: "Sliding",
  open_hinged_window: "Hinged",
  fixed_window: "Fixed",
};

/** Main Gate product upload — pillar labels match homeowner estimate UI; IDs are Firestore keys in `materialPricesByPillar`. */
const MAIN_GATE_PILLAR_OPTIONS = [
  { id: "with_ms_pillar", label: "With MS Pillar" },
  { id: "without_ms_pillar", label: "Without MS Pillar" },
  { id: "automatic", label: "Automatic" },
];

function emptyMainGateMaterialPricesByPillar() {
  return Object.fromEntries(MAIN_GATE_PILLAR_OPTIONS.map((o) => [o.id, ""]));
}

/** Populate legacy `materialPricePerSqft`: Automatic when set; else first of With / Without with a value. */
function resolveMainGateLegacyMaterialPricePerSqft(by) {
  if (!by || typeof by !== "object") return null;
  const automatic = by.automatic;
  if (typeof automatic === "number" && !Number.isNaN(automatic) && automatic >= 0) return automatic;
  for (const o of MAIN_GATE_PILLAR_OPTIONS) {
    if (o.id === "automatic") continue;
    const v = by[o.id];
    if (typeof v === "number" && !Number.isNaN(v) && v >= 0) return v;
  }
  return null;
}

// Aluminum Panel selections must mirror homeowner app selections used for tags.
const ALU_HANDLE_PROFILES = [
  { id: "round_collar", label: "Round Collar" },
  { id: "straight_collar", label: "Straight Collar" },
  { id: "straight_collar_lines", label: "Straight Collar with lines" },
  { id: "straight_collar_grains", label: "Straight Collar with Grains (imported)" },
];

// Aluminum panels: only 6mm glass applies; color is derived from the same glass tables.
// Keep selection simplified to match requirements: Glass Color (Non Tampered / Tampered, 6mm).
const ALU_GLASS_TYPES = [
  { id: "non_tampered_6mm", label: "Non Tampered" },
  { id: "tampered_6mm", label: "Tampered" },
];

const ALU_GLASS_COLORS = [];

/** Product uploader: reject over-size / wrong type before upload (Storage stores original bytes up to cap). */
const MAX_PRODUCT_IMAGE_BYTES = 2 * 1024 * 1024;

function isAllowedProductImageFile(file) {
  if (!(file instanceof File)) return false;
  const type = (file.type || "").toLowerCase();
  const extOk = /\.(png|jpe?g)$/i.test(file.name);
  if (type === "image/png" || type === "image/jpeg" || type === "image/jpg") return true;
  if (!type && extOk) return true;
  return false;
}

function newProductImageSlotId() {
  if (typeof crypto !== "undefined" && crypto.randomUUID) return crypto.randomUUID();
  return `img_${Date.now()}_${Math.random().toString(36).slice(2, 11)}`;
}

/** Keep positions dense 1..n after add/remove. */
function renumberProductImageSlots(slots) {
  const sorted = [...slots].sort(
    (a, b) => a.position - b.position || String(a.id).localeCompare(String(b.id)),
  );
  return sorted.map((s, i) => ({ ...s, position: i + 1 }));
}

function toggleKeyInList(list, key, setList) {
  if (list.includes(key)) {
    setList(list.filter((k) => k !== key));
  } else {
    setList([...list, key]);
  }
}

function normalizeRouteId(value) {
  let v = String(value ?? "");
  try {
    v = decodeURIComponent(v);
  } catch {
    // Ignore invalid URI sequences.
  }
  // Remove zero-width characters that can break strict comparisons.
  v = v.replace(/[\u200B-\u200D\uFEFF]/g, "");
  v = v.trim().toLowerCase();
  // Normalize common separators to underscores to be resilient.
  v = v.replace(/[/\s-]+/g, "_");
  if (v === "safety_grills") return "railings_grills";
  return v;
}

function ensureArray(value) {
  return Array.isArray(value) ? value : [];
}

function normalizeColorForPicker(value) {
  const raw = String(value ?? "").trim();
  if (/^#[0-9a-fA-F]{8}$/.test(raw)) return raw.toLowerCase();
  if (/^#[0-9a-fA-F]{6}$/.test(raw)) return `${raw.toLowerCase()}ff`;
  if (/^#[0-9a-fA-F]{4}$/.test(raw)) {
    const [, r, g, b, a] = raw;
    return `#${r}${r}${g}${g}${b}${b}${a}${a}`.toLowerCase();
  }
  if (/^#[0-9a-fA-F]{3}$/.test(raw)) {
    const [, r, g, b] = raw;
    return `#${r}${r}${g}${g}${b}${b}ff`.toLowerCase();
  }
  return "#3a7057ff";
}

function hexAlphaToRgba(value) {
  const hex = normalizeColorForPicker(value).slice(1);
  const r = parseInt(hex.slice(0, 2), 16);
  const g = parseInt(hex.slice(2, 4), 16);
  const b = parseInt(hex.slice(4, 6), 16);
  const a = parseInt(hex.slice(6, 8), 16) / 255;
  return { r, g, b, a: Number(a.toFixed(2)) };
}

function withRgbFromHex8(hex, nextRgb) {
  const n = normalizeColorForPicker(hex);
  const a = n.slice(7, 9);
  const clamp = (v) => Math.min(255, Math.max(0, Number(v) || 0));
  const r = clamp(nextRgb?.r).toString(16).padStart(2, "0");
  const g = clamp(nextRgb?.g).toString(16).padStart(2, "0");
  const b = clamp(nextRgb?.b).toString(16).padStart(2, "0");
  return `#${r}${g}${b}${a}`;
}

function withAlphaFromHex8(hex, alpha01) {
  const n = normalizeColorForPicker(hex);
  const rgb = n.slice(1, 7);
  const aByte = Math.round(Math.min(1, Math.max(0, alpha01)) * 255);
  return `#${rgb}${aByte.toString(16).padStart(2, "0")}`;
}

function hex8ToHex6ForNativeInput(hex) {
  return normalizeColorForPicker(hex).slice(0, 7);
}

function hex8ToRgbString(hex) {
  const n = normalizeColorForPicker(hex);
  const r = parseInt(n.slice(1, 3), 16);
  const g = parseInt(n.slice(3, 5), 16);
  const b = parseInt(n.slice(5, 7), 16);
  return `rgb(${r},${g},${b})`;
}

function hex8ToRgbaCss(hex) {
  const { r, g, b, a } = hexAlphaToRgba(hex);
  return `rgba(${r},${g},${b},${a})`;
}

/** Room badge background: 8-digit hex → rgba for reliable browser support. */
function roomIconColorToCss(value) {
  const raw = String(value ?? "").trim();
  if (!raw) return "";
  if (/^#[0-9a-fA-F]{8}$/.test(raw) || /^#[0-9a-fA-F]{6}$/.test(raw) || /^#[0-9a-fA-F]{3,4}$/.test(raw)) {
    return hex8ToRgbaCss(raw);
  }
  return raw;
}

function SpaceDesignerColorPicker({ color, setColor, disabled }) {
  const rgb = hexAlphaToRgba(color);
  const hexNorm = normalizeColorForPicker(color);
  return (
    <div className="picker-panel picker-panel--popover">
      <div className="picker-native-block">
        <span className="picker-native-title">Picker</span>
        <input
          type="color"
          className="picker-native-color"
          value={hex8ToHex6ForNativeInput(color)}
          onChange={(e) => {
            const rgb6 = e.target.value;
            const a = hexNorm.slice(7, 9);
            setColor(`${rgb6}${a}`);
          }}
          disabled={disabled}
          aria-label="Color"
        />
      </div>
      <div className="picker-field picker-field-hex">
        <span>HEX</span>
        <input
          type="text"
          className="mono"
          value={hexNorm}
          onChange={(e) => setColor(normalizeColorForPicker(e.target.value))}
          disabled={disabled}
          spellCheck={false}
          autoCapitalize="off"
          placeholder="#rrggbbaa"
        />
      </div>
      <div className="picker-field">
        <div className="picker-opacity-header">
          <span>Opacity</span>
          <label className="picker-opacity-pct-field">
            <input
              type="number"
              className="picker-opacity-input mono"
              min={0}
              max={100}
              step={1}
              value={Math.round(hexAlphaToRgba(color).a * 100)}
              onChange={(e) => {
                const raw = e.target.value;
                if (raw === "") return;
                const n = Number(raw);
                if (Number.isNaN(n)) return;
                setColor(withAlphaFromHex8(color, Math.min(100, Math.max(0, n)) / 100));
              }}
              disabled={disabled}
              aria-label="Opacity percent"
            />
            <span className="picker-opacity-suffix" aria-hidden>
              %
            </span>
          </label>
        </div>
        <div
          className="picker-opacity-shell"
          style={{
            backgroundImage: `linear-gradient(90deg, transparent, ${hex8ToRgbString(color)}), repeating-conic-gradient(#e5e7eb 0% 25%, #ffffff 0% 50%)`,
            backgroundSize: "100% 100%, 10px 10px",
          }}
        >
          <input
            type="range"
            className="picker-opacity-range"
            min={0}
            max={100}
            value={Math.round(hexAlphaToRgba(color).a * 100)}
            onChange={(e) => setColor(withAlphaFromHex8(color, Number(e.target.value) / 100))}
            disabled={disabled}
            aria-label={`Opacity ${Math.round(hexAlphaToRgba(color).a * 100)} percent`}
          />
        </div>
      </div>
      <div className="picker-fields">
        <div className="picker-field">
          <span>R</span>
          <input
            type="number"
            min={0}
            max={255}
            value={rgb.r}
            onChange={(e) => setColor(withRgbFromHex8(color, { ...rgb, r: e.target.value }))}
            disabled={disabled}
          />
        </div>
        <div className="picker-field">
          <span>G</span>
          <input
            type="number"
            min={0}
            max={255}
            value={rgb.g}
            onChange={(e) => setColor(withRgbFromHex8(color, { ...rgb, g: e.target.value }))}
            disabled={disabled}
          />
        </div>
        <div className="picker-field">
          <span>B</span>
          <input
            type="number"
            min={0}
            max={255}
            value={rgb.b}
            onChange={(e) => setColor(withRgbFromHex8(color, { ...rgb, b: e.target.value }))}
            disabled={disabled}
          />
        </div>
      </div>
    </div>
  );
}

/** Space Designer / Ceilings room art: keep embedded fills (matches Flutter `preserveSvgColors` behavior). */
function inlineSvgPreserveColors(svgText) {
  if (typeof svgText !== "string") return "";
  return svgText.trim();
}

function normalizeInlineSvg(svgText) {
  if (typeof svgText !== "string") return "";
  let svg = svgText;
  svg = svg.replace(/stroke="white"/gi, 'stroke="currentColor"');
  svg = svg.replace(/stroke="#161616"/gi, 'stroke="currentColor"');
  svg = svg.replace(/stroke="black"/gi, 'stroke="currentColor"');
  svg = svg.replace(/fill="#161616"/gi, 'fill="currentColor"');
  svg = svg.replace(/fill="black"/gi, 'fill="currentColor"');
  svg = svg.replace(/fill="white"/gi, 'fill="currentColor"');
  svg = svg.replace(/stroke='white'/gi, "stroke='currentColor'");
  svg = svg.replace(/fill='white'/gi, "fill='currentColor'");
  svg = svg.replace(/stroke='#fff(?:fff)?'/gi, "stroke='currentColor'");
  svg = svg.replace(/fill='#fff(?:fff)?'/gi, "fill='currentColor'");
  svg = svg.replace(/style="([^"]*)"/gi, (full, styleText) => {
    const nextStyle = String(styleText)
      .replace(/fill\s*:\s*(white|#fff(?:fff)?|rgb\(255,\s*255,\s*255\))/gi, "fill:currentColor")
      .replace(/stroke\s*:\s*(white|#fff(?:fff)?|rgb\(255,\s*255,\s*255\))/gi, "stroke:currentColor")
      .replace(/fill\s*:\s*(black|#0{3,6}\b|rgb\(\s*0\s*,\s*0\s*,\s*0\s*\))/gi, "fill:currentColor")
      .replace(/stroke\s*:\s*(black|#0{3,6}\b|rgb\(\s*0\s*,\s*0\s*,\s*0\s*\))/gi, "stroke:currentColor");
    return `style="${nextStyle}"`;
  });
  svg = svg.replace(/\sfill="(#0{3,6}|black)"/gi, ' fill="currentColor"');
  svg = svg.replace(/\sstroke="(#0{3,6}|black)"/gi, ' stroke="currentColor"');
  svg = svg.replace(/\sfill='(#0{3,6}|black)'/gi, " fill='currentColor'");
  svg = svg.replace(/\sstroke='(#0{3,6}|black)'/gi, " stroke='currentColor'");
  // Normalize any remaining hardcoded colors to currentColor so icons inherit Primary GR.
  // Keep "none" and paint servers like url(#gradient) intact.
  svg = svg.replace(/\sfill="(?!none\b)(?!currentColor\b)(?!url\()[^"]+"/gi, ' fill="currentColor"');
  svg = svg.replace(/\sstroke="(?!none\b)(?!currentColor\b)(?!url\()[^"]+"/gi, ' stroke="currentColor"');
  return svg;
}

function HomeownerCategoryModulePage() {
  const params = useParams();
  const routeCategoryId = normalizeRouteId(params.categoryId);
  const promotedCategory = homeownerPromotedCategory(routeCategoryId);
  const mainCategoryId = promotedCategory?.categoryId ?? routeCategoryId;
  const fixedSubCategoryId = promotedCategory?.subCategoryId ?? "";
  const categoryMeta = promotedCategory ?? CATEGORY_CONFIG[mainCategoryId] ?? null;
  const storageCategoryMeta = CATEGORY_CONFIG[mainCategoryId] ?? null;

  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");
  const [data, setData] = useState(null);
  const [activeSubCategoryId, setActiveSubCategoryId] = useState(fixedSubCategoryId);
  const [windowMaterials, setWindowMaterials] = useState(() => ["aluminum"]);
  const [windowGlazing, setWindowGlazing] = useState(() => ["single"]);
  const [windowGeorgianBar, setWindowGeorgianBar] = useState("");
  const [windowGeorgianBarDesign, setWindowGeorgianBarDesign] = useState("");
  const [windowMesh, setWindowMesh] = useState("No");
  const [windowGlassTypes, setWindowGlassTypes] = useState(() => []);
  const [windowPanelCount, setWindowPanelCount] = useState(0);
  const [aluPanelCount, setAluPanelCount] = useState(0);
  const [aluHandleProfiles, setAluHandleProfiles] = useState(() => []);
  const [aluGlassTypes, setAluGlassTypes] = useState(() => []);
  const [activeSpaceRoomId, setActiveSpaceRoomId] = useState("");
  const [activeCeilingsRoomId, setActiveCeilingsRoomId] = useState("");

  const [productImageSlots, setProductImageSlots] = useState([]);
  const [architectureFrontImageSlots, setArchitectureFrontImageSlots] = useState([]);
  const [architectureLayoutImageSlots, setArchitectureLayoutImageSlots] = useState([]);
  const [previewIndex, setPreviewIndex] = useState(-1);
  const [previewZoom, setPreviewZoom] = useState(1);
  const [previewReplaceDragId, setPreviewReplaceDragId] = useState("");
  const [previewDraggedSlotId, setPreviewDraggedSlotId] = useState("");
  const [previewPointerDragId, setPreviewPointerDragId] = useState("");
  const [previewPointerDragGhost, setPreviewPointerDragGhost] = useState(null);
  const [suppressPreviewThumbClickId, setSuppressPreviewThumbClickId] = useState("");
  const previewPointerDragRef = useRef({ id: "", startX: 0, startY: 0, moved: false });
  const [productTitle, setProductTitle] = useState("");
  const [productPrice, setProductPrice] = useState("");
  /** PKR per sqft for estimate math (products only; not shown in homeowner gallery UI). */
  const [productMaterialPrice, setProductMaterialPrice] = useState("");
  /** Main Gate only — PKR/sq ft per pillar path; saved as `products.materialPricesByPillar`. */
  const [mainGateMaterialPricesByPillar, setMainGateMaterialPricesByPillar] = useState(
    emptyMainGateMaterialPricesByPillar,
  );
  const [productExtraTags, setProductExtraTags] = useState([]);
  const [productExtraTagInput, setProductExtraTagInput] = useState("");
  const [uploading, setUploading] = useState(false);
  /** Slot id → 0–100 while that image uploads to Storage */
  const [productImageUploadProgress, setProductImageUploadProgress] = useState(() => ({}));
  /** Slot id → short error message when that image failed */
  const [productImageUploadErrors, setProductImageUploadErrors] = useState(() => ({}));
  /** Sequential overall bar: fileIndex N uploading at percent P (see productOverallUploadPercent). */
  const [productUploadOverallMeta, setProductUploadOverallMeta] = useState(null);
  /** Firestore `categories/{id}` picture upload in progress (leaf category doc id). */
  const [categoryImageUploadingId, setCategoryImageUploadingId] = useState(null);
  /** Cached PKR amounts from `categories/{docId}.price` for sub-category cards. */
  const [categoryPricesByDocId, setCategoryPricesByDocId] = useState(() => ({}));
  const editorRef = useRef(null);
  const previewStageRef = useRef(null);
  const previewViewportRef = useRef(null);
  /** Guards upload progress updates after unmount; cleared on dependency effect. */
  const isHomeownerUploadPageMountedRef = useRef(true);
  /** Cancel in-flight product Storage uploads when navigating away. */
  const productUploadAbortRef = useRef(null);
  /** Clears transient add-image validation errors (e.g. 0-byte) after a short delay. */
  const fileAddErrorClearTimerRef = useRef(null);
  const [optionModalOpen, setOptionModalOpen] = useState(false);
  const [optionBucketKey, setOptionBucketKey] = useState("");
  const [optionName, setOptionName] = useState("");
  const [optionFile, setOptionFile] = useState(null);
  const [optionSvg, setOptionSvg] = useState("");
  const [optionColor, setOptionColor] = useState("#3a7057ff");
  const [optionSaving, setOptionSaving] = useState(false);
  const [roomPictureDrag, setRoomPictureDrag] = useState(null);
  const [roomPictureDragTargetId, setRoomPictureDragTargetId] = useState("");
  const [roomPictureDragGhost, setRoomPictureDragGhost] = useState(null);
  const roomPictureDragRef = useRef({ bucketKey: "", room: null, startX: 0, startY: 0, moved: false });
  const [removeBucketKey, setRemoveBucketKey] = useState("");
  const [pendingRemoval, setPendingRemoval] = useState(null);
  const [editModalOpen, setEditModalOpen] = useState(false);
  const [editBucketKey, setEditBucketKey] = useState("");
  const [editOptionId, setEditOptionId] = useState("");
  const [editName, setEditName] = useState("");
  const [editFile, setEditFile] = useState(null);
  const [editSvg, setEditSvg] = useState("");
  const [editColor, setEditColor] = useState("#3a7057ff");
  const [editSaving, setEditSaving] = useState(false);
  const [optionSpaceColorOpen, setOptionSpaceColorOpen] = useState(false);
  const [editSpaceColorOpen, setEditSpaceColorOpen] = useState(false);
  const optionSpaceColorRef = useRef(null);
  const editSpaceColorRef = useRef(null);

  const optionFileUrl = useMemo(() => {
    if (!optionFile) return "";
    return URL.createObjectURL(optionFile);
  }, [optionFile]);

  useEffect(() => {
    return () => {
      if (optionFileUrl) URL.revokeObjectURL(optionFileUrl);
    };
  }, [optionFileUrl]);

  const editFileUrl = useMemo(() => {
    if (!editFile) return "";
    return URL.createObjectURL(editFile);
  }, [editFile]);

  useEffect(() => {
    return () => {
      if (editFileUrl) URL.revokeObjectURL(editFileUrl);
    };
  }, [editFileUrl]);

  const productImageThumbsSorted = useMemo(() => {
    return [...productImageSlots].sort(
      (a, b) => a.position - b.position || String(a.id).localeCompare(String(b.id)),
    );
  }, [productImageSlots]);

  const architectureFrontSorted = useMemo(
    () =>
      [...architectureFrontImageSlots].sort(
        (a, b) => a.position - b.position || String(a.id).localeCompare(String(b.id)),
      ),
    [architectureFrontImageSlots],
  );

  const architectureLayoutSorted = useMemo(
    () =>
      [...architectureLayoutImageSlots].sort(
        (a, b) => a.position - b.position || String(a.id).localeCompare(String(b.id)),
      ),
    [architectureLayoutImageSlots],
  );

  const allImageThumbs = useMemo(() => {
    return productImageThumbsSorted.map((slot) => ({
      kind: "file",
      file: slot.file,
      url: slot.previewUrl,
      id: slot.id,
      position: slot.position,
    }));
  }, [productImageThumbsSorted]);

  const previewThumbList = useMemo(() => {
    if (mainCategoryId === "architecture") {
      return [...architectureFrontSorted, ...architectureLayoutSorted].map((slot) => ({
        kind: "file",
        file: slot.file,
        url: slot.previewUrl,
        id: slot.id,
        position: slot.position,
      }));
    }
    return allImageThumbs;
  }, [mainCategoryId, architectureFrontSorted, architectureLayoutSorted, allImageThumbs]);

  const productOverallUploadPercent = useMemo(() => {
    const m = productUploadOverallMeta;
    if (!m || m.total < 1) return 0;
    return Math.min(100, Math.round((m.fileIndex * 100 + m.percent) / m.total));
  }, [productUploadOverallMeta]);

  function addProductImageFiles(picked) {
    const list = Array.from(picked ?? []);
    if (!list.length) return;
    const accepted = [];
    const problems = [];
    for (const f of list) {
      if (!isAllowedProductImageFile(f)) {
        problems.push(`"${f.name}" must be PNG or JPG.`);
        continue;
      }
      if (f.size <= 0) {
        problems.push(`"${f.name}" appears to be empty (0 bytes) and was not added.`);
        continue;
      }
      if (f.size > MAX_PRODUCT_IMAGE_BYTES) {
        problems.push(`"${f.name}" must be 2 MB or smaller.`);
        continue;
      }
      accepted.push(f);
    }
    if (problems.length) {
      window.clearTimeout(fileAddErrorClearTimerRef.current);
      const msg =
        problems.slice(0, 5).join(" ") + (problems.length > 5 ? ` (+${problems.length - 5} more)` : "");
      setError(msg);
      fileAddErrorClearTimerRef.current = window.setTimeout(() => {
        if (!isHomeownerUploadPageMountedRef.current) return;
        setError((prev) => (prev === msg ? "" : prev));
      }, 5000);
    }
    if (!accepted.length) return;
    window.clearTimeout(fileAddErrorClearTimerRef.current);
    setError("");
    setProductImageSlots((current) => {
      const base = current.length;
      const additions = accepted.map((f, i) => ({
        id: newProductImageSlotId(),
        file: f,
        position: base + i + 1,
        previewUrl: URL.createObjectURL(f),
      }));
      return [...current, ...additions];
    });
  }

  function showProductImageFileProblem(message) {
    window.clearTimeout(fileAddErrorClearTimerRef.current);
    setError(message);
    fileAddErrorClearTimerRef.current = window.setTimeout(() => {
      if (!isHomeownerUploadPageMountedRef.current) return;
      setError((prev) => (prev === message ? "" : prev));
    }, 5000);
  }

  function validateReplacementImageFile(file) {
    if (!file) return "Drop a PNG or JPG image to replace this photo.";
    if (!isAllowedProductImageFile(file)) return `"${file.name}" must be PNG or JPG.`;
    if (file.size <= 0) return `"${file.name}" appears to be empty (0 bytes) and was not added.`;
    if (file.size > MAX_PRODUCT_IMAGE_BYTES) return `"${file.name}" must be 2 MB or smaller.`;
    return "";
  }

  function clearProductImageSlotStatus(id) {
    setProductImageUploadErrors((prev) => {
      if (!(id in prev)) return prev;
      const next = { ...prev };
      delete next[id];
      return next;
    });
    setProductImageUploadProgress((prev) => {
      if (!(id in prev)) return prev;
      const next = { ...prev };
      delete next[id];
      return next;
    });
  }

  function replaceProductImageSlot(id, file) {
    const problem = validateReplacementImageFile(file);
    if (problem) {
      showProductImageFileProblem(problem);
      return;
    }
    window.clearTimeout(fileAddErrorClearTimerRef.current);
    setError("");
    setProductImageSlots((prev) =>
      prev.map((slot) => {
        if (slot.id !== id) return slot;
        revokeBlobPreview(slot);
        return { ...slot, file, previewUrl: URL.createObjectURL(file) };
      }),
    );
    clearProductImageSlotStatus(id);
  }

  function replaceArchitectureImageSlot(id, file, setSlots) {
    const problem = validateReplacementImageFile(file);
    if (problem) {
      showProductImageFileProblem(problem);
      return;
    }
    window.clearTimeout(fileAddErrorClearTimerRef.current);
    setError("");
    setSlots((prev) =>
      prev.map((slot) => {
        if (slot.id !== id) return slot;
        revokeBlobPreview(slot);
        return { ...slot, file, previewUrl: URL.createObjectURL(file) };
      }),
    );
    clearProductImageSlotStatus(id);
  }

  function removeProductImageSlot(id) {
    setProductImageSlots((prev) => {
      const victim = prev.find((s) => s.id === id);
      if (victim?.previewUrl?.startsWith("blob:")) {
        try {
          URL.revokeObjectURL(victim.previewUrl);
        } catch {
          // ignore
        }
      }
      const next = prev.filter((s) => s.id !== id);
      return renumberProductImageSlots(next);
    });
    setProductImageUploadErrors((prev) => {
      if (!(id in prev)) return prev;
      const next = { ...prev };
      delete next[id];
      return next;
    });
    setProductImageUploadProgress((prev) => {
      if (!(id in prev)) return prev;
      const next = { ...prev };
      delete next[id];
      return next;
    });
  }

  function changeProductSlotPosition(id, newPos) {
    setProductImageSlots((prev) => {
      const n = prev.length;
      if (n < 1) return prev;
      const p = Math.min(n, Math.max(1, Number(newPos) || 1));
      const row = prev.find((s) => s.id === id);
      if (!row) return prev;
      const current = row.position;
      if (p === current) return prev;
      const other = prev.find((s) => s.id !== id && s.position === p);
      if (!other) {
        return prev.map((s) => (s.id === id ? { ...s, position: p } : s));
      }
      return prev.map((s) => {
        if (s.id === id) return { ...s, position: p };
        if (s.id === other.id) return { ...s, position: current };
        return s;
      });
    });
  }

  function ingestArchitectureImageBatch(accepted, setSlots, defaultLocked = false) {
    setSlots((current) => {
      const base = current.length;
      const additions = accepted.map((f, i) => ({
        id: newProductImageSlotId(),
        file: f,
        position: base + i + 1,
        previewUrl: URL.createObjectURL(f),
        locked: defaultLocked,
      }));
      return [...current, ...additions];
    });
  }

  function addArchitectureFrontImageFiles(picked) {
    const list = Array.from(picked ?? []);
    if (!list.length) return;
    const accepted = [];
    const problems = [];
    for (const f of list) {
      if (!isAllowedProductImageFile(f)) {
        problems.push(`"${f.name}" must be PNG or JPG.`);
        continue;
      }
      if (f.size <= 0) {
        problems.push(`"${f.name}" appears to be empty (0 bytes) and was not added.`);
        continue;
      }
      if (f.size > MAX_PRODUCT_IMAGE_BYTES) {
        problems.push(`"${f.name}" must be 2 MB or smaller.`);
        continue;
      }
      accepted.push(f);
    }
    if (problems.length) {
      window.clearTimeout(fileAddErrorClearTimerRef.current);
      const msg =
        problems.slice(0, 5).join(" ") + (problems.length > 5 ? ` (+${problems.length - 5} more)` : "");
      setError(msg);
      fileAddErrorClearTimerRef.current = window.setTimeout(() => {
        if (!isHomeownerUploadPageMountedRef.current) return;
        setError((prev) => (prev === msg ? "" : prev));
      }, 5000);
    }
    if (!accepted.length) return;
    window.clearTimeout(fileAddErrorClearTimerRef.current);
    setError("");
    ingestArchitectureImageBatch(accepted, setArchitectureFrontImageSlots);
  }

  function addArchitectureLayoutImageFiles(picked) {
    const list = Array.from(picked ?? []);
    if (!list.length) return;
    const accepted = [];
    const problems = [];
    for (const f of list) {
      if (!isAllowedProductImageFile(f)) {
        problems.push(`"${f.name}" must be PNG or JPG.`);
        continue;
      }
      if (f.size <= 0) {
        problems.push(`"${f.name}" appears to be empty (0 bytes) and was not added.`);
        continue;
      }
      if (f.size > MAX_PRODUCT_IMAGE_BYTES) {
        problems.push(`"${f.name}" must be 2 MB or smaller.`);
        continue;
      }
      accepted.push(f);
    }
    if (problems.length) {
      window.clearTimeout(fileAddErrorClearTimerRef.current);
      const msg =
        problems.slice(0, 5).join(" ") + (problems.length > 5 ? ` (+${problems.length - 5} more)` : "");
      setError(msg);
      fileAddErrorClearTimerRef.current = window.setTimeout(() => {
        if (!isHomeownerUploadPageMountedRef.current) return;
        setError((prev) => (prev === msg ? "" : prev));
      }, 5000);
    }
    if (!accepted.length) return;
    window.clearTimeout(fileAddErrorClearTimerRef.current);
    setError("");
    ingestArchitectureImageBatch(accepted, setArchitectureLayoutImageSlots, true);
  }

  function revokeBlobPreview(slot) {
    if (slot?.previewUrl?.startsWith("blob:")) {
      try {
        URL.revokeObjectURL(slot.previewUrl);
      } catch {
        // ignore
      }
    }
  }

  function removeArchitectureFrontSlot(id) {
    setArchitectureFrontImageSlots((prev) => {
      const victim = prev.find((s) => s.id === id);
      revokeBlobPreview(victim);
      const next = prev.filter((s) => s.id !== id);
      return renumberProductImageSlots(next);
    });
    setProductImageUploadErrors((prev) => {
      if (!(id in prev)) return prev;
      const next = { ...prev };
      delete next[id];
      return next;
    });
    setProductImageUploadProgress((prev) => {
      if (!(id in prev)) return prev;
      const next = { ...prev };
      delete next[id];
      return next;
    });
  }

  function removeArchitectureLayoutSlot(id) {
    setArchitectureLayoutImageSlots((prev) => {
      const victim = prev.find((s) => s.id === id);
      revokeBlobPreview(victim);
      const next = prev.filter((s) => s.id !== id);
      return renumberProductImageSlots(next);
    });
    setProductImageUploadErrors((prev) => {
      if (!(id in prev)) return prev;
      const next = { ...prev };
      delete next[id];
      return next;
    });
    setProductImageUploadProgress((prev) => {
      if (!(id in prev)) return prev;
      const next = { ...prev };
      delete next[id];
      return next;
    });
  }

  function changeArchitectureFrontSlotPosition(id, newPos) {
    setArchitectureFrontImageSlots((prev) => {
      const n = prev.length;
      if (n < 1) return prev;
      const p = Math.min(n, Math.max(1, Number(newPos) || 1));
      const row = prev.find((s) => s.id === id);
      if (!row) return prev;
      const current = row.position;
      if (p === current) return prev;
      const other = prev.find((s) => s.id !== id && s.position === p);
      if (!other) {
        return prev.map((s) => (s.id === id ? { ...s, position: p } : s));
      }
      return prev.map((s) => {
        if (s.id === id) return { ...s, position: p };
        if (s.id === other.id) return { ...s, position: current };
        return s;
      });
    });
  }

  function changeArchitectureLayoutSlotPosition(id, newPos) {
    setArchitectureLayoutImageSlots((prev) => {
      const n = prev.length;
      if (n < 1) return prev;
      const p = Math.min(n, Math.max(1, Number(newPos) || 1));
      const row = prev.find((s) => s.id === id);
      if (!row) return prev;
      const current = row.position;
      if (p === current) return prev;
      const other = prev.find((s) => s.id !== id && s.position === p);
      if (!other) {
        return prev.map((s) => (s.id === id ? { ...s, position: p } : s));
      }
      return prev.map((s) => {
        if (s.id === id) return { ...s, position: p };
        if (s.id === other.id) return { ...s, position: current };
        return s;
      });
    });
  }

  function toggleArchitectureLayoutSlotLock(id) {
    setArchitectureLayoutImageSlots((prev) =>
      prev.map((s) => (s.id === id ? { ...s, locked: !s.locked } : s)),
    );
  }

  async function load() {
    try {
      setLoading(true);
      setError("");
      const view = await getHomeownerCategoriesAdminView();
      setData(view);
    } catch (err) {
      setError(toFriendlyError(err, "Failed to load category."));
    } finally {
      setLoading(false);
    }
  }

  const subCategoryGridDocId = useCallback((subId) => {
    return [mainCategoryId, String(subId ?? "").trim()].filter(Boolean).join("__");
  }, [mainCategoryId]);

  async function handleCategoryUpload(event, categoryId) {
    const id = String(categoryId ?? "").trim();
    const file = event.target.files?.[0];
    if (event.target) event.target.value = "";
    if (!file || !id) return;
    try {
      setCategoryImageUploadingId(id);
      setError("");
      setMessage("");
      await uploadCategoryImageToStorage({ categoryId: id, file });
      setMessage("Picture saved.");
    } catch (err) {
      setError(toFriendlyError(err, "Failed to save picture."));
    } finally {
      setCategoryImageUploadingId(null);
    }
  }

  useEffect(() => {
    load();
  }, []);

  useEffect(() => {
    isHomeownerUploadPageMountedRef.current = true;
    return () => {
      isHomeownerUploadPageMountedRef.current = false;
      window.clearTimeout(fileAddErrorClearTimerRef.current);
      productUploadAbortRef.current?.abort?.();
    };
  }, []);

  useEffect(() => {
    setArchitectureFrontImageSlots((prev) => {
      for (const s of prev) {
        if (s?.previewUrl?.startsWith("blob:")) {
          try {
            URL.revokeObjectURL(s.previewUrl);
          } catch {
            /* ignore */
          }
        }
      }
      return [];
    });
    setArchitectureLayoutImageSlots((prev) => {
      for (const s of prev) {
        if (s?.previewUrl?.startsWith("blob:")) {
          try {
            URL.revokeObjectURL(s.previewUrl);
          } catch {
            /* ignore */
          }
        }
      }
      return [];
    });
    setPreviewIndex(-1);
  }, [mainCategoryId]);

  useEffect(() => {
    if (!optionSpaceColorOpen && !editSpaceColorOpen) return;
    function onPointerDown(e) {
      const t = e.target;
      if (optionSpaceColorOpen && optionSpaceColorRef.current && !optionSpaceColorRef.current.contains(t)) {
        setOptionSpaceColorOpen(false);
      }
      if (editSpaceColorOpen && editSpaceColorRef.current && !editSpaceColorRef.current.contains(t)) {
        setEditSpaceColorOpen(false);
      }
    }
    document.addEventListener("mousedown", onPointerDown);
    return () => document.removeEventListener("mousedown", onPointerDown);
  }, [optionSpaceColorOpen, editSpaceColorOpen]);

  useEffect(() => {
    if (!optionModalOpen) setOptionSpaceColorOpen(false);
  }, [optionModalOpen]);

  useEffect(() => {
    if (!editModalOpen) setEditSpaceColorOpen(false);
  }, [editModalOpen]);

  useEffect(() => {
    window.clearTimeout(fileAddErrorClearTimerRef.current);
    productUploadAbortRef.current?.abort?.();
    setUploading(false);
    setProductImageUploadProgress({});
    setProductImageUploadErrors({});
    setProductUploadOverallMeta({ total: 0, fileIndex: 0, percent: 0 });

    setMessage("");
    setError("");
    setActiveSubCategoryId(fixedSubCategoryId);
    setWindowMaterials(["aluminum"]);
    setWindowGlazing(["single"]);
    setWindowGeorgianBar("");
    setWindowGeorgianBarDesign("");
    setWindowMesh("No");
    setWindowGlassTypes([]);
    setWindowPanelCount(0);
    setAluPanelCount(0);
    setAluHandleProfiles([]);
    setAluGlassTypes([]);
    setActiveSpaceRoomId("");
    setProductImageSlots((prev) => {
      for (const s of prev) {
        if (!s.previewUrl?.startsWith("blob:")) continue;
        try {
          URL.revokeObjectURL(s.previewUrl);
        } catch {
          // ignore
        }
      }
      return [];
    });
    setPreviewIndex(-1);
    setProductTitle("");
    setProductPrice("");
    setProductExtraTags([]);
    setProductExtraTagInput("");
    setOptionModalOpen(false);
    setOptionBucketKey("");
    setOptionName("");
    setOptionFile(null);
    setOptionSvg("");
    setOptionColor("#3a7057ff");
    setOptionSpaceColorOpen(false);
    setEditSpaceColorOpen(false);
    setRemoveBucketKey("");
    setMainGateMaterialPricesByPillar(emptyMainGateMaterialPricesByPillar());
    if (editorRef.current) {
      editorRef.current.innerHTML = "";
    }
  }, [mainCategoryId, fixedSubCategoryId]);

  useEffect(() => {
    if (activeSubCategoryId !== "main_gate") {
      setMainGateMaterialPricesByPillar(emptyMainGateMaterialPricesByPillar());
    }
  }, [activeSubCategoryId]);

  useEffect(() => {
    const completed = Object.entries(productImageUploadProgress).filter(([, v]) => v === 100);
    if (completed.length === 0) return undefined;
    const timer = window.setTimeout(() => {
      if (!isHomeownerUploadPageMountedRef.current) return;
      setProductImageUploadProgress((prev) => {
        const next = { ...prev };
        for (const [k] of completed) {
          delete next[k];
        }
        return next;
      });
    }, 1000);
    return () => window.clearTimeout(timer);
  }, [productImageUploadProgress]);

  useEffect(() => {
    const hasAny =
      mainCategoryId === "architecture"
        ? architectureFrontSorted.length > 0 || architectureLayoutSorted.length > 0
        : productImageSlots.length > 0;
    if (!hasAny) {
      setPreviewIndex(-1);
      return;
    }
    setPreviewIndex((current) =>
      current === -1 ? -1 : Math.min(current, Math.max(0, previewThumbList.length - 1)),
    );
  }, [
    mainCategoryId,
    productImageSlots.length,
    architectureFrontSorted.length,
    architectureLayoutSorted.length,
    previewThumbList.length,
  ]);

  const mainCategory = useMemo(() => {
    const list = ensureArray(data?.mainCategories);
    const found = list.find((c) => c.id === mainCategoryId);
    if (found != null) return found;
    if (mainCategoryId === RAILINGS_GRILLS_MAIN_ID) {
      return list.find((c) => c.id === "safety_grills") ?? null;
    }
    return null;
  }, [data, mainCategoryId]);

  const subCategories = useMemo(() => {
    const map = data?.subCategoriesByMain ?? {};
    if (mainCategoryId === RAILINGS_GRILLS_MAIN_ID) {
      const railingsRows = ensureArray(map[RAILINGS_GRILLS_MAIN_ID]);
      return railingsRows.length ? railingsRows : ensureArray(map.safety_grills);
    }
    return ensureArray(map[mainCategoryId]);
  }, [data, mainCategoryId]);

  const doorsGateButtons = useMemo(() => {
    if (mainCategoryId !== "doors_gate") return [];
    const byId = new Map(subCategories.map((s) => [s.id, s]));
    const buttons = [
      {
        id: "main_gate",
        label: byId.get("main_gate")?.label ?? "Main Gate",
        iconImg: mainGateIconPng,
        flowKind: byId.get("main_gate")?.flowKind ?? "mainGate",
        flowLabel: byId.get("main_gate")?.flowLabel ?? "Main Gate",
      },
      {
        id: "entrance_door",
        label: byId.get("entrance_door")?.label ?? "Entrance Door",
        iconSvg: entranceDoorIconSvg,
        flowKind: byId.get("entrance_door")?.flowKind ?? "entranceDoor",
        flowLabel: byId.get("entrance_door")?.flowLabel ?? "Entrance Door",
      },
      {
        id: "room_door",
        label: byId.get("room_door")?.label ?? "Room Door",
        iconSvg: roomDoorIconSvg,
        flowKind: byId.get("room_door")?.flowKind ?? "roomDoor",
        flowLabel: byId.get("room_door")?.flowLabel ?? "Room Door",
      },
    ];
    return fixedSubCategoryId ? buttons.filter((item) => item.id === fixedSubCategoryId) : buttons;
  }, [mainCategoryId, subCategories, fixedSubCategoryId]);

  const windowsButtons = useMemo(() => {
    if (mainCategoryId !== "windows") return [];
    const byId = new Map(subCategories.map((s) => [s.id, s]));
    return [
      {
        id: "sliding_window",
        label: byId.get("sliding_window")?.label ?? "Sliding",
        iconSvg: slidingWindowIconSvg,
      },
      {
        id: "open_hinged_window",
        label: byId.get("open_hinged_window")?.label ?? "Open Hinged",
        iconSvg: hingedWindowIconSvg,
      },
      {
        id: "fixed_window",
        label: byId.get("fixed_window")?.label ?? "Fixed",
        iconSvg: fixedWindowIconSvg,
      },
    ];
  }, [mainCategoryId, subCategories]);

  const wardrobeButtons = useMemo(() => {
    if (mainCategoryId !== "wardrobe_panels") return [];
    const byId = new Map(subCategories.map((s) => [s.id, s]));
    const buttons = [
      {
        id: "kitchen_wardrobe",
        label: byId.get("kitchen_wardrobe")?.label ?? "Kitchen Wardrobe",
        iconSvg: kitchenWardrobeIconSvg,
      },
      {
        id: "clothing_wardrobe",
        label: byId.get("clothing_wardrobe")?.label ?? "Clothing Wardrobe",
        iconSvg: clothingWardrobeTintedIconSvg,
      },
      {
        id: "aluminum_panel",
        label: byId.get("aluminum_panel")?.label ?? "Aluminum Panel",
        iconSvg: aluminumPanelIconSvg,
      },
    ];
    return fixedSubCategoryId ? buttons.filter((item) => item.id === fixedSubCategoryId) : buttons;
  }, [mainCategoryId, subCategories, fixedSubCategoryId]);

  /** Tiles for Railings & Grills: source from Firestore, fall back to defaults. */
  const safetyGrillsButtons = useMemo(() => {
    if (mainCategoryId !== RAILINGS_GRILLS_MAIN_ID) return [];
    const byId = new Map(subCategories.map((s) => [s.id, s]));
    const buttons = [
      {
        id: "railings",
        label: byId.get("railings")?.label ?? "Railings",
        iconSvg: railingsIconSvg,
      },
      {
        id: "safety_grills",
        label: byId.get("safety_grills")?.label ?? "Safety Grills",
        iconSvg: safetyGrillsTileIconSvg,
      },
    ];
    return fixedSubCategoryId ? buttons.filter((item) => item.id === fixedSubCategoryId) : buttons;
  }, [mainCategoryId, subCategories, fixedSubCategoryId]);

  /** Plot sizes for Architecture — matches homeowner [HomeOwnerExteriorPlotSizesPage] + `exterior_plot:*` tags. */
  const architectureButtons = useMemo(() => {
    if (mainCategoryId !== "architecture") return [];
    const byId = new Map(subCategories.map((s) => [s.id, s]));
    const fallbackLabels = {
      "5_marla": "5 Marla",
      "8_marla": "8 Marla",
      "10_marla": "10 Marla",
      "1_kanal": "1 Kanal",
      "2_kanal": "2 Kanal",
    };
    return Object.keys(fallbackLabels).map((id) => ({
      id,
      label: String(byId.get(id)?.label ?? "").trim() || fallbackLabels[id],
      iconSvg: architecturePlotIconSvg,
    }));
  }, [mainCategoryId, subCategories]);

  /** Firestore `categories/{id}` doc ids that need `price` loaded — sub-category cards only (not style tiles). */
  const categoryPriceDocIds = useMemo(() => {
    const out = [];
    subCategories.forEach((s) => {
      const docId = subCategoryGridDocId(s.id);
      if (docId) out.push(docId);
    });
    return [...new Set(out)];
  }, [subCategories, subCategoryGridDocId]);

  useEffect(() => {
    let cancelled = false;
    (async () => {
      if (!categoryPriceDocIds.length) {
        if (!cancelled) setCategoryPricesByDocId({});
        return;
      }
      const entries = await Promise.all(
        categoryPriceDocIds.map(async (docId) => {
          try {
            const docData = await getCategoryDoc(docId);
            const p = docData?.price;
            const num = typeof p === "number" && !Number.isNaN(p) ? p : null;
            return [docId, num];
          } catch {
            return [docId, null];
          }
        }),
      );
      if (!cancelled) {
        setCategoryPricesByDocId(Object.fromEntries(entries));
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [categoryPriceDocIds]);

  async function onAddOption() {
    try {
      setOptionSaving(true);
      setError("");
      setMessage("");
      const bucket = optionBucketKey;
      const name = optionName.trim();
      if (!bucket) throw new Error("Missing option scope.");
      if (!name) throw new Error("Please enter a name.");
      const isSpace = bucket === "space_designer" || bucket === "ceilings";
      if (!isSpace && !optionFile) throw new Error("Please choose an image.");

      const uploaded = !isSpace
        ? await uploadAdminOptionImage({ scopeKey: bucket, file: optionFile })
        : { imageUrl: "", storagePath: "" };
      await addHomeownerSubCategoryOption({
        bucketKey: bucket,
        label: name,
        imageUrl: uploaded.imageUrl,
        storagePath: uploaded.storagePath,
        iconSvg: isSpace ? optionSvg : "",
        iconColor: isSpace ? optionColor : "",
      });
      setMessage("Added.");
      setOptionModalOpen(false);
      setOptionName("");
      setOptionFile(null);
      setOptionSvg("");
      setOptionColor("#3a7057ff");
      await load();
    } catch (err) {
      setError(toFriendlyError(err, "Failed to add option."));
    } finally {
      setOptionSaving(false);
    }
  }

  async function onRemoveOption({ bucketKey, optionId }) {
    try {
      setError("");
      setMessage("");
      await removeHomeownerSubCategoryOption({ bucketKey, optionId });
      setMessage("Removed.");
      await load();
    } catch (err) {
      setError(toFriendlyError(err, "Failed to remove option."));
    }
  }

  function openAddModal(bucketKey) {
    setRemoveBucketKey("");
    setPendingRemoval(null);
    setEditModalOpen(false);
    setOptionBucketKey(bucketKey);
    setOptionName("");
    setOptionFile(null);
    setOptionSvg("");
    setOptionColor("#3a7057ff");
    setOptionModalOpen(true);
  }

  function openEditModal({ bucketKey, optionId, optionLabel, iconSvg, iconColor }) {
    setRemoveBucketKey("");
    setPendingRemoval(null);
    setOptionModalOpen(false);
    setEditBucketKey(bucketKey);
    setEditOptionId(optionId);
    setEditName(optionLabel ?? "");
    setEditFile(null);
    setEditSvg(typeof iconSvg === "string" ? iconSvg : "");
    setEditColor(normalizeColorForPicker(iconColor));
    setEditModalOpen(true);
  }

  async function onSaveEdit() {
    try {
      setEditSaving(true);
      setError("");
      setMessage("");
      if (!editBucketKey || !editOptionId) throw new Error("Missing edit target.");
      const nextName = editName.trim();
      if (!nextName) throw new Error("Please enter a name.");
      const isSpace = editBucketKey === "space_designer" || editBucketKey === "ceilings";

      if (!isSpace && editFile) {
        const uploaded = await uploadAdminOptionImage({ scopeKey: editBucketKey, file: editFile });
        await updateHomeownerSubCategoryOption({
          bucketKey: editBucketKey,
          optionId: editOptionId,
          label: nextName,
          imageUrl: uploaded.imageUrl,
          storagePath: uploaded.storagePath,
        });
      } else {
        await updateHomeownerSubCategoryOption({
          bucketKey: editBucketKey,
          optionId: editOptionId,
          label: nextName,
          iconSvg: isSpace ? editSvg : undefined,
          iconColor: isSpace ? editColor : undefined,
        });
      }

      setMessage("Updated.");
      setEditModalOpen(false);
      await load();
    } catch (err) {
      setError(toFriendlyError(err, "Failed to update option."));
    } finally {
      setEditSaving(false);
    }
  }

  function updateRoomPictureDrag(event) {
    const drag = roomPictureDragRef.current;
    if (!drag.room?.id) return;
    const dx = Math.abs(event.clientX - drag.startX);
    const dy = Math.abs(event.clientY - drag.startY);
    const moved = drag.moved || dx > 5 || dy > 5;
    if (moved !== drag.moved) {
      roomPictureDragRef.current = { ...drag, moved };
    }
    setRoomPictureDragGhost({ x: event.clientX, y: event.clientY });
    const target = document
      .elementFromPoint(event.clientX, event.clientY)
      ?.closest?.("[data-room-picture-id]");
    const targetId = target?.getAttribute?.("data-room-picture-id") ?? drag.room.id;
    setRoomPictureDragTargetId(targetId);
  }

  async function finishRoomPictureDrag(event) {
    const drag = roomPictureDragRef.current;
    if (!drag.room?.id) return;
    const target = document
      .elementFromPoint(event.clientX, event.clientY)
      ?.closest?.("[data-room-picture-id]");
    const targetId = target?.getAttribute?.("data-room-picture-id") ?? "";
    const rooms = drag.bucketKey === "ceilings" ? ceilingsButtons : spaceDesignerButtons;
    const targetRoom = rooms.find((room) => room.id === targetId);

    roomPictureDragRef.current = { bucketKey: "", room: null, startX: 0, startY: 0, moved: false };
    setRoomPictureDrag(null);
    setRoomPictureDragTargetId("");
    setRoomPictureDragGhost(null);

    if (!drag.moved || !targetRoom || targetRoom.id === drag.room.id) return;

    try {
      setError("");
      setMessage("");
      await swapHomeownerSubCategoryOptionPictures({
        bucketKey: drag.bucketKey,
        fromOption: drag.room,
        toOption: targetRoom,
      });
      setMessage("Pictures swapped.");
      await load();
    } catch (err) {
      setError(toFriendlyError(err, "Failed to swap pictures."));
    }
  }

  function onRoomPicturePointerDown(e, bucketKey, room) {
    if (removeBucketKey || optionSaving || editSaving || uploading || e.button !== 0) return;
    roomPictureDragRef.current = {
      bucketKey,
      room,
      startX: e.clientX,
      startY: e.clientY,
      moved: false,
    };
    setRoomPictureDrag({ bucketKey, room });
    setRoomPictureDragTargetId(room.id);
    setRoomPictureDragGhost({ x: e.clientX, y: e.clientY });
  }

  function onRoomPicturePointerEnter(roomId) {
    if (!roomPictureDrag) return;
    setRoomPictureDragTargetId(roomId);
  }

  function onRoomPictureDragStart(e, bucketKey, room) {
    if (removeBucketKey || optionSaving || editSaving || uploading) {
      e.preventDefault();
      return;
    }
    roomPictureDragRef.current = {
      bucketKey,
      room,
      startX: e.clientX,
      startY: e.clientY,
      moved: true,
    };
    setRoomPictureDrag({ bucketKey, room });
    setRoomPictureDragTargetId(room.id);
    setRoomPictureDragGhost({ x: e.clientX, y: e.clientY });
    if (e.dataTransfer) {
      e.dataTransfer.effectAllowed = "move";
      e.dataTransfer.setData("application/x-room-picture-bucket", bucketKey);
      e.dataTransfer.setData("application/x-room-picture-id", room.id);
      e.dataTransfer.setData("text/plain", room.id);
    }
  }

  function onRoomPictureDragEnd() {
    roomPictureDragRef.current = { bucketKey: "", room: null, startX: 0, startY: 0, moved: false };
    setRoomPictureDrag(null);
    setRoomPictureDragTargetId("");
    setRoomPictureDragGhost(null);
  }

  function onRoomPictureDragEnter(e, roomId) {
    e.preventDefault();
    e.stopPropagation();
    if (!roomPictureDrag) return;
    setRoomPictureDragTargetId(roomId);
  }

  function onRoomPictureDragOver(e) {
    e.preventDefault();
    e.stopPropagation();
    if (e.dataTransfer) e.dataTransfer.dropEffect = "move";
  }

  async function onRoomPictureDrop(e, bucketKey, targetRoom) {
    e.preventDefault();
    e.stopPropagation();
    const drag = roomPictureDragRef.current;
    const sourceId =
      e.dataTransfer?.getData("application/x-room-picture-id") ||
      e.dataTransfer?.getData("text/plain") ||
      drag.room?.id;
    const sourceBucket =
      e.dataTransfer?.getData("application/x-room-picture-bucket") || drag.bucketKey || bucketKey;
    const rooms = sourceBucket === "ceilings" ? ceilingsButtons : spaceDesignerButtons;
    const sourceRoom = rooms.find((room) => room.id === sourceId);

    onRoomPictureDragEnd();

    if (!sourceRoom || !targetRoom || sourceRoom.id === targetRoom.id || sourceBucket !== bucketKey) return;
    try {
      setError("");
      setMessage("");
      await swapHomeownerSubCategoryOptionPictures({
        bucketKey,
        fromOption: sourceRoom,
        toOption: targetRoom,
      });
      setMessage("Pictures swapped.");
      await load();
    } catch (err) {
      setError(toFriendlyError(err, "Failed to swap pictures."));
    }
  }

  const activeSubCategory = useMemo(() => {
    if (!activeSubCategoryId) return null;
    return subCategories.find((s) => s.id === activeSubCategoryId) ?? null;
  }, [activeSubCategoryId, subCategories]);

  const spaceDesignerButtons = useMemo(() => {
    const raw = ensureArray(data?.subCategoriesByMain?.space_designer);
    const byId = new Map(
      raw.filter((item) => item?.id).map((item) => [item.id, item])
    );
    const defaultIds = new Set(SPACE_DESIGNER_ROOMS.map((r) => r.id));

    // Always show the full default room list; overlay labels / images / SVG / color from Firestore.
    const merged = SPACE_DESIGNER_ROOMS.map((room) => {
      const fromDb = byId.get(room.id);
      return mergeDefaultSpaceRoomFromDb(room, fromDb);
    });

    // Admin-added rooms not in the default list (skip bucket id "space_designer").
    raw.forEach((item) => {
      const id = item?.id;
      if (!id || id === "space_designer" || defaultIds.has(id)) return;
      const dbSvg = typeof item?.iconSvg === "string" ? item.iconSvg.trim() : "";
      const dbColor = typeof item?.iconColor === "string" ? item.iconColor.trim() : "";
      merged.push({
        id,
        label: item.label ?? id,
        icon: "🏷",
        imageUrl: item.imageUrl ?? "",
        storagePath: item.storagePath ?? "",
        iconSvg: dbSvg || (DEFAULT_SPACE_DESIGNER_ROOM_ICON_SVG[id] ?? ""),
        iconColor: dbColor || "",
      });
    });

    return merged;
  }, [data]);

  const ceilingsButtons = useMemo(() => {
    const raw = ensureArray(data?.subCategoriesByMain?.ceilings);
    const byId = new Map(
      raw.filter((item) => item?.id).map((item) => [item.id, item]),
    );
    const defaultIds = new Set(CEILINGS_ROOM_DEFAULTS.map((r) => r.id));
    const merged = CEILINGS_ROOM_DEFAULTS.map((room) => {
      const fromDb = byId.get(room.id);
      return mergeDefaultSpaceRoomFromDb(room, fromDb);
    });
    raw.forEach((item) => {
      const id = item?.id;
      if (!id || id === "ceilings" || defaultIds.has(id)) return;
      const dbSvg = typeof item?.iconSvg === "string" ? item.iconSvg.trim() : "";
      const dbColor = typeof item?.iconColor === "string" ? item.iconColor.trim() : "";
      merged.push({
        id,
        label: item.label ?? id,
        icon: "🏷",
        imageUrl: item.imageUrl ?? "",
        storagePath: item.storagePath ?? "",
        iconSvg: dbSvg || (DEFAULT_SPACE_DESIGNER_ROOM_ICON_SVG[id] ?? ""),
        iconColor: dbColor || "",
      });
    });
    return merged;
  }, [data]);

  const activeSpaceRoom = useMemo(() => {
    if (!activeSpaceRoomId) return null;
    return spaceDesignerButtons.find((r) => r.id === activeSpaceRoomId) ?? null;
  }, [activeSpaceRoomId, spaceDesignerButtons]);

  const activeCeilingsRoom = useMemo(() => {
    if (!activeCeilingsRoomId) return null;
    return ceilingsButtons.find((r) => r.id === activeCeilingsRoomId) ?? null;
  }, [activeCeilingsRoomId, ceilingsButtons]);

  const activePickerRoom = useMemo(() => {
    if (mainCategoryId === "ceilings") return activeCeilingsRoom;
    if (mainCategoryId === "space_designer") return activeSpaceRoom;
    return null;
  }, [mainCategoryId, activeCeilingsRoom, activeSpaceRoom]);

  useEffect(() => {
    if (!roomPictureDrag) return undefined;
    window.addEventListener("pointermove", updateRoomPictureDrag);
    window.addEventListener("pointerup", finishRoomPictureDrag);
    window.addEventListener("pointercancel", finishRoomPictureDrag);
    return () => {
      window.removeEventListener("pointermove", updateRoomPictureDrag);
      window.removeEventListener("pointerup", finishRoomPictureDrag);
      window.removeEventListener("pointercancel", finishRoomPictureDrag);
    };
  // Pointer completion uses the current category lists captured by this effect.
  // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [roomPictureDrag, ceilingsButtons, spaceDesignerButtons]);

  const derivedTags = useMemo(() => {
    const tags = [];
    if (categoryMeta?.label) tags.push(categoryMeta.label);
    if (mainCategoryId === "windows" && activeSubCategory) {
      const typeChip =
        WINDOW_TYPE_TAG_LABELS[activeSubCategory.id] ?? activeSubCategory.label ?? "";
      if (typeChip) tags.push(typeChip);
      WINDOW_MATERIALS.filter((m) => windowMaterials.includes(m.id)).forEach((m) =>
        tags.push(m.label),
      );
      WINDOW_GLAZING.filter((g) => windowGlazing.includes(g.id)).forEach((g) =>
        tags.push(g.label),
      );
      if (windowGlazing.includes("double") && windowGeorgianBar) {
        tags.push(`Georgian Bar: ${windowGeorgianBar}`);
        tags.push(
          `georgian_bar:${windowGeorgianBar.toLowerCase() === "yes" ? "yes" : "no"}`,
        );
        if (windowGeorgianBar === "Yes" && windowGeorgianBarDesign) {
          const design = WINDOW_GEORGIAN_BAR_DESIGNS.find(
            (item) => item.id === windowGeorgianBarDesign,
          );
          if (design) tags.push(`Georgian Bar Design: ${design.label}`);
          tags.push(`georgian_bar_design:${windowGeorgianBarDesign}`);
        }
      }
      if (activeSubCategory.id === "sliding_window") {
        tags.push(`Mesh: ${windowMesh}`);
        tags.push(`window_mesh:${windowMesh.toLowerCase() === "yes" ? "yes" : "no"}`);
      } else if (activeSubCategory.id === "open_hinged_window") {
        tags.push(`Zigzag Fly Mesh: ${windowMesh}`);
        tags.push(`window_fly_mesh:${windowMesh.toLowerCase() === "yes" ? "yes" : "no"}`);
      }
      WINDOW_GLASS_TYPES.filter((g) => windowGlassTypes.includes(g.id)).forEach((g) =>
        tags.push(g.label),
      );
      if (activeSubCategory.id !== "fixed_window" && windowPanelCount >= 2) {
        tags.push(`Panels: ${windowPanelCount}`);
        tags.push(`window_panels:${windowPanelCount}`);
      }
    } else if (mainCategoryId === "wardrobe_panels" && activeSubCategoryId === "aluminum_panel" && activeSubCategory) {
      tags.push(activeSubCategory.label);
      ALU_HANDLE_PROFILES.filter((h) => aluHandleProfiles.includes(h.id)).forEach((h) =>
        tags.push(h.label),
      );
      ALU_GLASS_TYPES.filter((g) => aluGlassTypes.includes(g.id)).forEach((g) => tags.push(g.label));
      if (aluPanelCount >= 1) {
        tags.push(`Panels: ${aluPanelCount}`);
        tags.push(`alu_panels:${aluPanelCount}`);
      }
    } else if (activeSubCategory?.label) {
      tags.push(activeSubCategory.label);
    }
    if (
      (mainCategoryId === "space_designer" || mainCategoryId === "ceilings") &&
      activePickerRoom?.label
    ) {
      tags.push(activePickerRoom.label);
    }
    return [...new Set(tags)].filter(Boolean);
  }, [
    activeSubCategory,
    categoryMeta?.label,
    mainCategoryId,
    activeSubCategoryId,
    activePickerRoom?.label,
    windowMaterials,
    windowGlazing,
    windowGeorgianBar,
    windowGeorgianBarDesign,
    windowMesh,
    windowGlassTypes,
    windowPanelCount,
    aluPanelCount,
    aluHandleProfiles,
    aluGlassTypes,
  ]);

  const combinedTags = useMemo(() => {
    const all = [...derivedTags, ...productExtraTags];
    if (mainCategoryId === "windows" && activeSubCategory?.id) {
      all.push(`window_type:${activeSubCategory.id}`);
    }
    if (mainCategoryId === "wardrobe_panels" && activeSubCategoryId === "aluminum_panel") {
      all.push("aluminum");
      aluHandleProfiles.forEach((id) => all.push(`alu_handle:${id}`));
      aluGlassTypes.forEach((id) => all.push(`alu_glass_type:${id}`));
    }
    if (mainCategoryId === "architecture" && activeSubCategoryId) {
      all.push(`exterior_plot:${activeSubCategoryId}`);
    }
    if (mainCategoryId === "space_designer" && activePickerRoom?.id) {
      all.push(`space_room:${activePickerRoom.id}`);
    }
    if (mainCategoryId === "ceilings" && activePickerRoom?.id) {
      all.push(`ceiling_room:${activePickerRoom.id}`);
    }
    return withHomeownerCategoryContractTags(all, {
      promotedId: routeCategoryId,
      categoryId: mainCategoryId,
      subCategoryId:
        mainCategoryId === "space_designer" || mainCategoryId === "ceilings"
          ? activePickerRoom?.id
          : activeSubCategoryId,
    });
  }, [
    derivedTags,
    productExtraTags,
    routeCategoryId,
    mainCategoryId,
    activeSubCategory?.id,
    activeSubCategoryId,
    activePickerRoom?.id,
    aluHandleProfiles,
    aluGlassTypes,
  ]);

  const previewDetailChips = useMemo(() => {
    const chips = [];
    if (categoryMeta?.label) chips.push(categoryMeta.label);
    if (mainCategoryId === "space_designer" || mainCategoryId === "ceilings") {
      if (activePickerRoom?.label) chips.push(activePickerRoom.label);
    } else if (activeSubCategory?.label) {
      chips.push(activeSubCategory.label);
    }
    return [...new Set(chips.map((chip) => String(chip ?? "").trim()).filter(Boolean))];
  }, [
    categoryMeta?.label,
    mainCategoryId,
    activePickerRoom?.label,
    activeSubCategory?.label,
  ]);

  const previewDisplayTags = useMemo(() => {
    return [...new Set([...derivedTags, ...productExtraTags].map((tag) => String(tag ?? "").trim()).filter(Boolean))];
  }, [derivedTags, productExtraTags]);

  function addExtraTag() {
    const normalized = String(productExtraTagInput ?? "").trim().replace(/\s+/g, " ");
    if (!normalized) return;
    setProductExtraTags((current) => [...new Set([...current, normalized])]);
    setProductExtraTagInput("");
  }

  function removeExtraTag(tag) {
    const normalized = String(tag ?? "").trim();
    if (!normalized) return;
    setProductExtraTags((current) => current.filter((t) => t !== normalized));
  }

  function renderMaterialPriceField(inputId) {
    return (
      <div className="uploader-field">
        <label className="uploader-label" htmlFor={inputId}>
          Material Price
        </label>
        <p className="muted small mt-0 mb-1 max-w-2xl">
          PKR per sqft — used on estimate summary only (not shown in the homeowner inspiration gallery or product
          page).
        </p>
        <div
          className={
            productMaterialPrice.trim() ? "price-input-wrap has-prefix" : "price-input-wrap"
          }
        >
          {productMaterialPrice.trim() ? (
            <span className="price-prefix" aria-hidden="true">
              PKR
            </span>
          ) : null}
          <input
            id={inputId}
            type="text"
            min="0"
            inputMode="decimal"
            value={productMaterialPrice}
            onChange={(e) => {
              const next = e.target.value.replace(/[^\d.]/g, "");
              setProductMaterialPrice(next);
            }}
            placeholder="Material Price"
          />
        </div>
        <p className="muted small">Optional · per sqft</p>
      </div>
    );
  }

  function renderMainGatePillarOptionsField() {
    return (
      <div className="uploader-field uploader-span-2">
        <div className="uploader-label" id="main-gate-pillar-group-label">
          Main Gate material price by pillar (PKR / sq ft)
        </div>
        <p className="muted small mt-0 mb-2 max-w-2xl leading-snug">
          Set all paths that apply. The app uses <span className="font-mono text-[11px]">materialPricesByPillar</span> per
          homeowner pillar choice. Each rate is optional; invalid numbers block save.
        </p>
        <div className="main-gate-pillar-group" role="group" aria-labelledby="main-gate-pillar-group-label">
          {MAIN_GATE_PILLAR_OPTIONS.map((o) => {
            const inputId = `main-gate-material-${o.id}`;
            const val = mainGateMaterialPricesByPillar[o.id] ?? "";
            return (
              <div key={o.id} className="main-gate-pillar-row">
                <label className="main-gate-pillar-heading" htmlFor={inputId}>
                  {o.label}
                </label>
                <span className="main-gate-pillar-dash" aria-hidden="true">
                  —
                </span>
                <div
                  className={
                    val.trim()
                      ? "price-input-wrap has-prefix main-gate-pillar-price"
                      : "price-input-wrap main-gate-pillar-price"
                  }
                >
                  {val.trim() ? (
                    <span className="price-prefix" aria-hidden="true">
                      PKR
                    </span>
                  ) : null}
                  <input
                    id={inputId}
                    type="text"
                    inputMode="decimal"
                    min="0"
                    value={val}
                    onChange={(e) => {
                      const next = e.target.value.replace(/[^\d.]/g, "");
                      setMainGateMaterialPricesByPillar((prev) => ({ ...prev, [o.id]: next }));
                    }}
                    placeholder="Optional"
                    aria-label={`Material price per sq ft for ${o.label}`}
                  />
                </div>
                <span className="muted small main-gate-pillar-suffix">per sqft</span>
              </div>
            );
          })}
        </div>
        <p className="muted small mt-1 mb-0">
          Legacy single field uses the Automatic rate when set; otherwise With MS Pillar, then Without MS Pillar.
        </p>
      </div>
    );
  }

  function runEditorCommand(command, value = null) {
    document.execCommand(command, false, value);
    editorRef.current?.focus();
  }

  function getEditorHtml() {
    return editorRef.current?.innerHTML ?? "";
  }

  function getEditorText() {
    return editorRef.current?.innerText ?? "";
  }

  async function onUploadProduct() {
    if (uploading) return;

    if (
      mainCategoryId !== "space_designer" &&
      mainCategoryId !== "ceilings"
    ) {
      if (!activeSubCategoryId) {
        setError("Please select a sub category first.");
        return;
      }
    }
    if (
      (mainCategoryId === "space_designer" || mainCategoryId === "ceilings") &&
      !activePickerRoom
    ) {
      setError("Please select a room first.");
      return;
    }

    if (mainCategoryId === "windows") {
      if (!windowMaterials.length) {
        setError("Select at least one material.");
        return;
      }
      if (!windowGlazing.length) {
        setError("Select at least one glazing type.");
        return;
      }
      if (windowGlazing.includes("double") && !windowGeorgianBar) {
        setError("Select Georgian bar (Yes or No) when Double Glaze is selected.");
        return;
      }
      if (windowGeorgianBar === "Yes" && !windowGeorgianBarDesign) {
        setError("Select one Georgian bar design.");
        return;
      }
      if (!windowGlassTypes.length) {
        setError("Select at least one glass type.");
        return;
      }
      if (
        activeSubCategoryId !== "fixed_window" &&
        (windowPanelCount < 2 || windowPanelCount > 4)
      ) {
        setError("Set the number of panels from 2 to 4.");
        return;
      }
    }
    if (mainCategoryId === "wardrobe_panels" && activeSubCategoryId === "aluminum_panel") {
      if (aluPanelCount < 1) {
        setError("Set the number of panels to at least 1.");
        return;
      }
      if (!aluHandleProfiles.length) {
        setError("Select at least one handle profile.");
        return;
      }
      if (!aluGlassTypes.length) {
        setError("Select at least one glass type.");
        return;
      }
    }
    if (mainCategoryId !== "architecture" && !productImageSlots.length) {
      setError("Please choose at least one product image.");
      return;
    }
    if (mainCategoryId === "architecture" && !architectureFrontSorted.length) {
      setError("Add at least one front elevation image (layout plans are optional).");
      return;
    }
    if (!productTitle.trim()) {
      setError("Please enter a product title.");
      return;
    }

    const priceNumber = productPrice.trim() ? Number(productPrice) : null;
    if (productPrice.trim() && (Number.isNaN(priceNumber) || priceNumber < 0)) {
      setError("Please enter a valid price.");
      return;
    }

    const useRailsOrCeilingsMaterialField =
      mainCategoryId === RAILINGS_GRILLS_MAIN_ID || mainCategoryId === "ceilings";
    const useMainGateMaterialMatrix =
      mainCategoryId === "doors_gate" && activeSubCategoryId === "main_gate";

    let materialPricePerSqft = null;
    /** @type {Record<string, number>|undefined} */
    let materialPricesByPillarMetadata = undefined;

    if (useRailsOrCeilingsMaterialField && productMaterialPrice.trim()) {
      const mp = Number(productMaterialPrice);
      if (Number.isNaN(mp) || mp <= 0) {
        setError("Enter a material price greater than zero (PKR / sqft), or leave it empty.");
        return;
      }
      materialPricePerSqft = mp;
    } else if (useMainGateMaterialMatrix) {
      /** @type {Record<string, number>} */
      const by = {};
      for (const o of MAIN_GATE_PILLAR_OPTIONS) {
        const t = String(mainGateMaterialPricesByPillar[o.id] ?? "").trim();
        if (!t) continue;
        const mpRow = Number(t);
        if (Number.isNaN(mpRow) || mpRow <= 0) {
          setError(`Enter a PKR/sq ft rate greater than zero for "${o.label}", or leave that row empty.`);
          return;
        }
        by[o.id] = mpRow;
      }
      if (Object.keys(by).length > 0) {
        materialPricesByPillarMetadata = by;
      }
      materialPricePerSqft = resolveMainGateLegacyMaterialPricePerSqft(by);
    }

    try {
      productUploadAbortRef.current?.abort?.();
      const abortController = new AbortController();
      productUploadAbortRef.current = abortController;

      setUploading(true);
      setProductImageUploadProgress({});
      setProductImageUploadErrors({});
      setProductUploadOverallMeta(null);
      setError("");
      setMessage("");
      const isArchitectureUpload = mainCategoryId === "architecture";
      const filesForUpload = isArchitectureUpload
        ? [...architectureFrontSorted.map((s) => s.file), ...architectureLayoutSorted.map((s) => s.file)]
        : productImageThumbsSorted.map((s) => s.file);
      const uploadProgressKeys = isArchitectureUpload
        ? [...architectureFrontSorted.map((s) => s.id), ...architectureLayoutSorted.map((s) => s.id)]
        : productImageThumbsSorted.map((s) => s.id);
      setProductUploadOverallMeta({
        total: filesForUpload.length,
        fileIndex: 0,
        percent: 2,
      });
      setMessage("Uploading images…");
      const sourceSubCategoryId =
        mainCategoryId === "space_designer" || mainCategoryId === "ceilings"
          ? activePickerRoom?.id ?? ""
          : activeSubCategoryId;
      const sourceSubCategoryLabel =
        mainCategoryId === "space_designer" || mainCategoryId === "ceilings"
          ? activePickerRoom?.label ?? ""
          : activeSubCategory?.label ?? "";
      const canonicalStorage = homeownerCanonicalStorageFields(
        routeCategoryId,
        {
          subCategoryId: sourceSubCategoryId,
          subCategoryLabel: sourceSubCategoryLabel,
        },
      );

      await uploadProduct(filesForUpload, {
        signal: abortController.signal,
        timeoutMs: 480000,
        uploadProgressKeys,
        onProgress: ({ fileKey, fileIndex, totalFiles, percent }) => {
          if (!isHomeownerUploadPageMountedRef.current) return;
          setProductImageUploadProgress((prev) => ({ ...prev, [fileKey]: percent }));
          setProductUploadOverallMeta({ total: totalFiles, fileIndex, percent });
        },
        onUploadFailure: ({ fileKey, message }) => {
          if (!isHomeownerUploadPageMountedRef.current) return;
          if (isStorageOrAbortCancelledError(String(message ?? ""))) {
            return;
          }
          setProductImageUploadErrors((prev) => ({
            ...prev,
            [fileKey]: String(message ?? "Upload failed.").slice(0, 160),
          }));
          setProductImageUploadProgress((prev) => {
            const next = { ...prev };
            delete next[fileKey];
            return next;
          });
        },
        title: productTitle.trim(),
        sku: generateProductSKU(),
        price: priceNumber,
        materialPricePerSqft,
        ...(materialPricesByPillarMetadata
          ? { materialPricesByPillar: materialPricesByPillarMetadata }
          : {}),
        tags: combinedTags,
        descriptionHtml: getEditorHtml(),
        descriptionText: getEditorText(),
        primaryImageIndex: 0,
        categoryId: canonicalStorage?.categoryId ?? mainCategoryId,
        category: canonicalStorage?.category ?? categoryMeta?.label ?? "",
        categoryLabel:
          canonicalStorage?.categoryLabel ??
          storageCategoryMeta?.label ??
          categoryMeta?.label ??
          "",
        subCategoryId:
          canonicalStorage?.subCategoryId ?? sourceSubCategoryId,
        subCategory:
          canonicalStorage?.subCategory ?? sourceSubCategoryLabel,
        subCategoryLabel:
          canonicalStorage?.subCategoryLabel ?? sourceSubCategoryLabel,
        materialId:
          mainCategoryId === "windows"
            ? [...windowMaterials].sort().join(",")
            : mainCategoryId === "wardrobe_panels" && activeSubCategoryId === "aluminum_panel"
              ? "aluminum"
              : "",
        externalImageUrls: [],
        ...(isArchitectureUpload
          ? {
              architectureImageKinds: [
                ...architectureFrontSorted.map(() => "front_elevation"),
                ...architectureLayoutSorted.map(() => "layout_plan"),
              ],
              architectureLayoutLockedFlags: [
                ...architectureFrontSorted.map(() => false),
                ...architectureLayoutSorted.map((s) => Boolean(s.locked)),
              ],
            }
          : {}),
      });
      setMessage("Product uploaded.");
      setProductImageUploadProgress({});
      setProductImageUploadErrors({});
      setProductUploadOverallMeta(null);
      setProductImageSlots((prev) => {
        for (const s of prev) {
          if (!s.previewUrl?.startsWith("blob:")) continue;
          try {
            URL.revokeObjectURL(s.previewUrl);
          } catch {
            // ignore
          }
        }
        return [];
      });
      setArchitectureFrontImageSlots((prev) => {
        for (const s of prev) {
          if (!s.previewUrl?.startsWith("blob:")) continue;
          try {
            URL.revokeObjectURL(s.previewUrl);
          } catch {
            // ignore
          }
        }
        return [];
      });
      setArchitectureLayoutImageSlots((prev) => {
        for (const s of prev) {
          if (!s.previewUrl?.startsWith("blob:")) continue;
          try {
            URL.revokeObjectURL(s.previewUrl);
          } catch {
            // ignore
          }
        }
        return [];
      });
      setProductTitle("");
      setProductPrice("");
      setProductMaterialPrice("");
      setMainGateMaterialPricesByPillar(emptyMainGateMaterialPricesByPillar());
      setProductExtraTags([]);
      setProductExtraTagInput("");
      if (mainCategoryId === "windows") {
        setWindowMaterials(["aluminum"]);
        setWindowGlazing(["single"]);
        setWindowGeorgianBar("");
        setWindowGeorgianBarDesign("");
        setWindowMesh("No");
        setWindowGlassTypes([]);
        setWindowPanelCount(0);
      }
      if (mainCategoryId === "wardrobe_panels" && activeSubCategoryId === "aluminum_panel") {
        setAluPanelCount(0);
        setAluHandleProfiles([]);
        setAluGlassTypes([]);
      }
      if (editorRef.current) {
        editorRef.current.innerHTML = "";
      }
    } catch (err) {
      setMessage("");
      setProductImageUploadProgress({});
      setProductUploadOverallMeta({ total: 0, fileIndex: 0, percent: 0 });
      if (!isStorageOrAbortCancelledError(err)) {
        setError(toFriendlyError(err, "Failed to upload product."));
      }
    } finally {
      setUploading(false);
      productUploadAbortRef.current = null;
    }
  }

  function closePreview() {
    setPreviewIndex(-1);
    setPreviewZoom(1);
    setPreviewReplaceDragId("");
    setPreviewDraggedSlotId("");
    setPreviewPointerDragId("");
    setPreviewPointerDragGhost(null);
    setSuppressPreviewThumbClickId("");
    previewPointerDragRef.current = { id: "", startX: 0, startY: 0, moved: false };
  }

  function showPrev() {
    setPreviewIndex((current) => {
      if (current <= 0) return current;
      return current - 1;
    });
    setPreviewZoom(1);
  }

  const showNext = useCallback(() => {
    setPreviewIndex((current) => {
      if (current === -1) return current;
      if (current >= previewThumbList.length - 1) return current;
      return current + 1;
    });
    setPreviewZoom(1);
  }, [previewThumbList.length]);

  function replacePreviewThumbImage(slotId, file) {
    if (mainCategoryId === "architecture") {
      if (architectureFrontImageSlots.some((slot) => slot.id === slotId)) {
        replaceArchitectureImageSlot(slotId, file, setArchitectureFrontImageSlots);
        return;
      }
      if (architectureLayoutImageSlots.some((slot) => slot.id === slotId)) {
        replaceArchitectureImageSlot(slotId, file, setArchitectureLayoutImageSlots);
        return;
      }
    }
    replaceProductImageSlot(slotId, file);
  }

  function movePreviewThumbToSlot(draggedId, targetId) {
    if (!draggedId || !targetId || draggedId === targetId) return;
    if (mainCategoryId === "architecture") {
      const frontTarget = architectureFrontImageSlots.find((slot) => slot.id === targetId);
      const frontDragged = architectureFrontImageSlots.find((slot) => slot.id === draggedId);
      if (frontTarget && frontDragged) {
        changeArchitectureFrontSlotPosition(draggedId, frontTarget.position);
        return;
      }
      const layoutTarget = architectureLayoutImageSlots.find((slot) => slot.id === targetId);
      const layoutDragged = architectureLayoutImageSlots.find((slot) => slot.id === draggedId);
      if (layoutTarget && layoutDragged) {
        changeArchitectureLayoutSlotPosition(draggedId, layoutTarget.position);
        return;
      }
      showProductImageFileProblem("Drag within the same image group to change order.");
      return;
    }
    const target = productImageSlots.find((slot) => slot.id === targetId);
    if (!target) return;
    changeProductSlotPosition(draggedId, target.position);
  }

  function updatePreviewPointerDrag(event) {
    const drag = previewPointerDragRef.current;
    if (!drag.id) return;
    const dx = Math.abs(event.clientX - drag.startX);
    const dy = Math.abs(event.clientY - drag.startY);
    const moved = drag.moved || dx > 5 || dy > 5;
    if (moved !== drag.moved) {
      previewPointerDragRef.current = { ...drag, moved };
    }
    setPreviewPointerDragGhost({ x: event.clientX, y: event.clientY });
    const target = document
      .elementFromPoint(event.clientX, event.clientY)
      ?.closest?.("[data-preview-image-slot-id]");
    const targetId = target?.getAttribute?.("data-preview-image-slot-id") ?? drag.id;
    setPreviewReplaceDragId(targetId);
  }

  function finishPreviewPointerDrag(event) {
    const drag = previewPointerDragRef.current;
    if (!drag.id) return;
    const target = document
      .elementFromPoint(event.clientX, event.clientY)
      ?.closest?.("[data-preview-image-slot-id]");
    const targetId = target?.getAttribute?.("data-preview-image-slot-id") ?? "";
    if (drag.moved) {
      setSuppressPreviewThumbClickId(drag.id);
      window.setTimeout(() => setSuppressPreviewThumbClickId(""), 0);
      movePreviewThumbToSlot(drag.id, targetId);
    }
    previewPointerDragRef.current = { id: "", startX: 0, startY: 0, moved: false };
    setPreviewPointerDragId("");
    setPreviewPointerDragGhost(null);
    setPreviewReplaceDragId("");
  }

  function onPreviewThumbPointerDown(e, slotId) {
    if (uploading || e.button !== 0) return;
    previewPointerDragRef.current = { id: slotId, startX: e.clientX, startY: e.clientY, moved: false };
    setPreviewPointerDragId(slotId);
    setPreviewPointerDragGhost({ x: e.clientX, y: e.clientY });
    setPreviewReplaceDragId(slotId);
  }

  function onPreviewThumbPointerMove(e) {
    const drag = previewPointerDragRef.current;
    if (!drag.id || drag.moved) return;
    const dx = Math.abs(e.clientX - drag.startX);
    const dy = Math.abs(e.clientY - drag.startY);
    if (dx > 5 || dy > 5) {
      previewPointerDragRef.current = { ...drag, moved: true };
    }
  }

  function onPreviewThumbPointerEnter(slotId) {
    if (!previewPointerDragId || uploading) return;
    setPreviewReplaceDragId(slotId);
  }

  function onPreviewThumbDragStart(e, slotId) {
    if (uploading) return;
    setPreviewDraggedSlotId(slotId);
    setPreviewReplaceDragId(slotId);
    if (e.dataTransfer) {
      e.dataTransfer.effectAllowed = "move";
      e.dataTransfer.setData("text/plain", slotId);
      e.dataTransfer.setData("application/x-product-image-slot", slotId);
    }
  }

  function onPreviewThumbDragEnd() {
    setPreviewDraggedSlotId("");
    setPreviewReplaceDragId("");
  }

  function onPreviewThumbDragEnter(e, slotId) {
    e.preventDefault();
    e.stopPropagation();
    if (uploading) return;
    setPreviewReplaceDragId(slotId);
  }

  function onPreviewThumbDragOver(e) {
    e.preventDefault();
    e.stopPropagation();
    if (e.dataTransfer) {
      const hasFiles = Array.from(e.dataTransfer.types ?? []).includes("Files");
      e.dataTransfer.dropEffect = uploading ? "none" : hasFiles ? "copy" : "move";
    }
  }

  function onPreviewThumbDragLeave(e, slotId) {
    e.preventDefault();
    e.stopPropagation();
    const nextTarget = e.relatedTarget;
    if (nextTarget instanceof Node && e.currentTarget.contains(nextTarget)) return;
    setPreviewReplaceDragId((current) => (current === slotId ? "" : current));
  }

  function onPreviewThumbDrop(e, slotId) {
    e.preventDefault();
    e.stopPropagation();
    if (uploading) return;
    setPreviewReplaceDragId("");
    const file = Array.from(e.dataTransfer?.files ?? []).find(Boolean);
    if (file) {
      replacePreviewThumbImage(slotId, file);
      return;
    }
    const draggedId =
      e.dataTransfer?.getData("application/x-product-image-slot") ||
      e.dataTransfer?.getData("text/plain") ||
      previewDraggedSlotId;
    movePreviewThumbToSlot(draggedId, slotId);
  }

  useEffect(() => {
    if (!previewPointerDragId) return undefined;
    window.addEventListener("pointermove", updatePreviewPointerDrag);
    window.addEventListener("pointerup", finishPreviewPointerDrag);
    window.addEventListener("pointercancel", finishPreviewPointerDrag);
    return () => {
      window.removeEventListener("pointermove", updatePreviewPointerDrag);
      window.removeEventListener("pointerup", finishPreviewPointerDrag);
      window.removeEventListener("pointercancel", finishPreviewPointerDrag);
    };
  // Pointer completion reads the latest drag state from refs.
  // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [previewPointerDragId]);

  function renderProductImagePreviewModal() {
    if (previewIndex === -1 || !previewThumbList[previewIndex]) return null;
    const isCover = previewIndex === 0;
    const thumb = previewThumbList[previewIndex];
    const previewTitle = productTitle.trim() || "Untitled Design";
    const previewDescription =
      getEditorText()
        .split(/\n+/)
        .map((line) => line.trim())
        .filter(Boolean)
        .join(" ") || "Add a short description and it will appear here before publish.";
    const previewPriceLabel = productPrice.trim() ? `PKR ${productPrice.trim()}` : "";
    return (
      <div
        className="img-modal"
        role="dialog"
        aria-modal="true"
        aria-label="Image preview"
        onMouseDown={(e) => {
          if (e.target === e.currentTarget) closePreview();
        }}
      >
        <div className="img-modal-panel img-modal-panel--product-preview">
          <div className="img-modal-top">
            <div className="flex min-w-0 flex-wrap items-center gap-2">
              <span className="text-sm font-semibold text-[var(--admin-text)]">Product preview</span>
              {isCover ? (
                <span className="rounded-full border border-[rgba(63,127,98,0.35)] bg-[rgba(63,127,98,0.1)] px-2 py-0.5 text-xs font-medium text-[var(--admin-accent-strong)]">
                  Cover (order 1)
                </span>
              ) : null}
            </div>
            <div className="flex flex-wrap items-center justify-end gap-2">
              <div className="img-modal-actions">
                <button
                  type="button"
                  className="btn btn-ghost"
                  onClick={showPrev}
                  disabled={previewIndex <= 0}
                >
                  Prev
                </button>
                <button
                  type="button"
                  className="btn btn-ghost"
                  onClick={showNext}
                  disabled={previewIndex >= previewThumbList.length - 1}
                >
                  Next
                </button>
              </div>
              <div className="img-modal-zoom">
                <button
                  type="button"
                  className="btn btn-ghost"
                  onClick={() => setPreviewZoom((z) => Math.max(1, z - 0.25))}
                  disabled={previewZoom <= 1}
                >
                  −
                </button>
                <span className="muted small mono">{Math.round(previewZoom * 100)}%</span>
                <button
                  type="button"
                  className="btn btn-ghost"
                  onClick={() => setPreviewZoom((z) => Math.min(4, z + 0.25))}
                  disabled={previewZoom >= 4}
                >
                  +
                </button>
              </div>
              <button type="button" className="btn btn-outline" onClick={closePreview}>
                Close
              </button>
            </div>
          </div>
          <div className="img-modal-preview-shell">
            <div className="img-modal-preview-gallery">
              <div className="img-modal-stage img-modal-stage--product" ref={previewStageRef}>
                <div className="img-modal-viewport img-modal-viewport--product" ref={previewViewportRef}>
                  <img
                    className="img-modal-img"
                    src={thumb.url}
                    alt={previewTitle}
                    style={{ transform: `scale(${previewZoom})` }}
                  />
                </div>
              </div>
              {previewThumbList.length > 1 ? (
                <div className="img-modal-thumb-rail" aria-label="Preview image thumbnails">
                  {previewThumbList.map((item, idx) => (
                    <button
                      key={item.id}
                      type="button"
                      className={[
                        "img-modal-thumb-btn",
                        idx === previewIndex ? "img-modal-thumb-btn--active" : "",
                        previewPointerDragId === item.id ? "img-modal-thumb-btn--drag-source" : "",
                        previewReplaceDragId === item.id ? "img-modal-thumb-btn--replace-target" : "",
                      ]
                        .filter(Boolean)
                        .join(" ")}
                      data-preview-image-slot-id={item.id}
                      draggable={!uploading}
                      onClick={(e) => {
                        if (suppressPreviewThumbClickId === item.id) {
                          e.preventDefault();
                          return;
                        }
                        setPreviewZoom(1);
                        setPreviewIndex(idx);
                      }}
                      onPointerDown={(e) => onPreviewThumbPointerDown(e, item.id)}
                      onPointerMove={onPreviewThumbPointerMove}
                      onPointerEnter={() => onPreviewThumbPointerEnter(item.id)}
                      onDragStart={(e) => onPreviewThumbDragStart(e, item.id)}
                      onDragEnd={onPreviewThumbDragEnd}
                      onDragEnter={(e) => onPreviewThumbDragEnter(e, item.id)}
                      onDragOver={onPreviewThumbDragOver}
                      onDragLeave={(e) => onPreviewThumbDragLeave(e, item.id)}
                      onDrop={(e) => onPreviewThumbDrop(e, item.id)}
                      title="Preview, drag to reorder, or drop an image to replace"
                    >
                      <img
                        src={item.url}
                        alt={`${previewTitle} ${idx + 1}`}
                        className="img-modal-thumb-img"
                        draggable={false}
                      />
                      {previewReplaceDragId === item.id ? (
                        <span className="img-modal-thumb-replace-hint">Move / Replace</span>
                      ) : null}
                    </button>
                  ))}
                  {previewPointerDragId && previewPointerDragGhost ? (
                    <div
                      className="img-modal-thumb-drag-ghost"
                      style={{
                        left: previewPointerDragGhost.x,
                        top: previewPointerDragGhost.y,
                      }}
                      aria-hidden
                    >
                      {(() => {
                        const draggedThumb = previewThumbList.find((item) => item.id === previewPointerDragId);
                        return draggedThumb?.url ? (
                          <img src={draggedThumb.url} alt="" draggable={false} />
                        ) : null;
                      })()}
                    </div>
                  ) : null}
                </div>
              ) : null}
            </div>
            <aside className="img-modal-preview-details">
              <p className="img-modal-preview-kicker">Live product details</p>
              <h3 className="img-modal-preview-title">{previewTitle}</h3>
              {previewDetailChips.length ? (
                <div className="img-modal-preview-chip-row">
                  {previewDetailChips.map((chip) => (
                    <span key={chip} className="img-modal-preview-chip">
                      {chip}
                    </span>
                  ))}
                </div>
              ) : null}
              <ProductPreviewDescription text={previewDescription} />
              {previewDisplayTags.length ? (
                <div className="img-modal-preview-tag-row">
                  {previewDisplayTags.slice(0, 6).map((tag) => (
                    <span key={tag} className="img-modal-preview-tag">
                      {tag}
                    </span>
                  ))}
                </div>
              ) : null}
              {previewPriceLabel ? (
                <div className="img-modal-preview-price">
                  <span>Listed price</span>
                  <strong>{previewPriceLabel}</strong>
                </div>
              ) : null}
            </aside>
          </div>
        </div>
      </div>
    );
  }

  function renderProductImagesUploader(inputId) {
    return (
      <div className="uploader-field uploader-span-2">
        <label className="uploader-label">Product images</label>
        <p className="muted small mt-1 mb-2 max-w-2xl leading-snug">
          PNG or JPG, up to 2 MB each; use the Upload button when you are ready. Position 1 is the cover image. Storage
          paths include a folder derived from the title for easier browsing.
        </p>
        <ProductImagesField
          inputId={inputId}
          slots={productImageSlots}
          onAddFiles={addProductImageFiles}
          onRemove={removeProductImageSlot}
          onPositionChange={changeProductSlotPosition}
          onReplaceFile={replaceProductImageSlot}
          onPreview={(slotId) => {
            const idx = previewThumbList.findIndex((s) => s.id === slotId);
            if (idx >= 0) {
              setPreviewZoom(1);
              setPreviewIndex(idx);
            }
          }}
          disabled={uploading}
          isUploading={uploading}
          uploadProgress={productImageUploadProgress}
          uploadErrors={productImageUploadErrors}
          overallUploadPercent={productOverallUploadPercent}
          showOverallUploadProgress={Boolean(uploading && (productUploadOverallMeta?.total ?? 0) > 0)}
          maxFileBytes={MAX_PRODUCT_IMAGE_BYTES}
        />
      </div>
    );
  }

  useEffect(() => {
    if (previewIndex === -1) return;
    if (previewZoom !== 1) return;
    const el = previewViewportRef.current ?? previewStageRef.current;
    if (!el) return;
    requestAnimationFrame(() => {
      try {
        el.scrollTo({ top: 0, left: 0, behavior: "auto" });
      } catch {
        el.scrollTop = 0;
        el.scrollLeft = 0;
      }
    });
  }, [previewIndex, previewZoom]);

  useEffect(() => {
    function onKeyDown(event) {
      if (previewIndex === -1) return;
      if (event.key === "Escape") closePreview();
      if (event.key === "ArrowLeft") showPrev();
      if (event.key === "ArrowRight") showNext();
      if (event.key === "+" || event.key === "=") setPreviewZoom((z) => Math.min(4, z + 0.25));
      if (event.key === "-" || event.key === "_") setPreviewZoom((z) => Math.max(1, z - 0.25));
    }
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [previewIndex, previewThumbList.length, showNext]);

  useEffect(() => {
    if (mainCategoryId !== "windows") return;
    if (!windowGlazing.includes("double")) {
      setWindowGeorgianBar("");
      setWindowGeorgianBarDesign("");
    }
  }, [mainCategoryId, windowGlazing]);

  useEffect(() => {
    if (windowGeorgianBar !== "Yes") setWindowGeorgianBarDesign("");
  }, [windowGeorgianBar]);

  if (!categoryMeta) {
    return (
      <div className="stack">
        <header className="section">
          <h2>Category</h2>
          <p className="error">Unknown category module.</p>
        </header>
      </div>
    );
  }

  return (
    <div className="stack">
      <header className="section section-row">
        <div>
          <h2>{categoryMeta.label}</h2>
          <p className="muted">Manage products and tags for this homeowner category.</p>
        </div>
        <button className="btn btn-outline" type="button" onClick={load} disabled={loading}>
          Refresh
        </button>
      </header>

      <section className="card">
        {loading ? (
          <p className="admin-loading">
            <span className="admin-spinner" aria-hidden="true" />
            Loading…
          </p>
        ) : null}
        {!loading && error ? <p className="error">{error}</p> : null}
        {!loading && message ? <p className="success">{message}</p> : null}

        {!loading && !error ? (
          <article className="category-card">
            {mainCategoryId === "doors_gate" ? (
              <>
                <div className="rounded-xl border border-[var(--admin-border)] bg-white p-2 sm:p-3">
                  <div className="flex w-full flex-col gap-3 sm:flex-row sm:items-stretch">
                  {doorsGateButtons.map((item) => {
                    const isActive = item.id === activeSubCategoryId;
                    return (
                      <button
                        className={[
                          "flex min-h-[72px] w-full flex-1 items-center gap-3 rounded-xl border px-4 py-3 text-left text-sm font-semibold transition sm:min-h-[80px]",
                          isActive
                            ? "border-transparent bg-[rgba(63,127,98,0.14)] text-[var(--admin-text)]"
                            : "border-[var(--admin-border)] bg-white text-[var(--admin-text)] hover:bg-[rgba(63,127,98,0.08)]",
                        ].join(" ")}
                        type="button"
                        key={item.id}
                        onClick={() => setActiveSubCategoryId(item.id)}
                        aria-pressed={isActive}
                      >
                    {item.iconImg ? (
                      <span
                            className="h-6 w-6 shrink-0"
                        aria-hidden="true"
                        style={{
                              background: "var(--admin-primary-gr)",
                              WebkitMaskRepeat: "no-repeat",
                              maskRepeat: "no-repeat",
                              WebkitMaskPosition: "center",
                              maskPosition: "center",
                              WebkitMaskSize: "contain",
                              maskSize: "contain",
                          WebkitMaskImage: `url(${item.iconImg})`,
                          maskImage: `url(${item.iconImg})`,
                        }}
                      />
                    ) : item.iconSvg ? (
                      <span
                            className="h-6 w-6 shrink-0 text-[var(--admin-primary-gr-start)] [&_svg]:h-6 [&_svg]:w-6 [&_svg]:block [&_svg]:max-h-full [&_svg]:max-w-full"
                        aria-hidden="true"
                        dangerouslySetInnerHTML={{ __html: normalizeInlineSvg(item.iconSvg) }}
                      />
                    ) : null}
                        <span className="min-w-0 truncate">{item.label}</span>
                  </button>
                    );
                  })}
                  </div>
                </div>

                {activeSubCategoryId ? (
                  <div className="elevation-section">
                    <section className="uploader-card">
                            <div className="row-spread">
                              <div>
                                <h3 className="uploader-title">Upload product</h3>
                                <p className="muted small">
                                  {activeSubCategory?.label ?? ""}
                                </p>
                              </div>
                              <button
                                className={`btn btn-accent btn-upload${uploading ? " btn-upload--disabled" : ""}`}
                                type="button"
                                onClick={onUploadProduct}
                                disabled={uploading}
                              >
                                {uploading ? "Uploading..." : "Upload"}
                              </button>
                            </div>

                            <div className="uploader-grid">
                              {renderProductImagesUploader("product-images-doors-gate")}

                              <div className="uploader-field uploader-span-2">
                                <label className="uploader-label">Tags</label>
                                <div className="chip-row" aria-label="Pre-selected tags">
                                  {derivedTags.map((tag) => (
                                    <span className="chip chip-preselected" key={tag}>
                                      {tag}
                                    </span>
                                  ))}
                                </div>
                              </div>

                              <div className="uploader-field uploader-span-2">
                                <label className="uploader-label" htmlFor="extra-tags">
                                  Other tags
                                </label>
                                <div className="tag-row">
                                  <input
                                    id="extra-tags"
                                    type="text"
                                    value={productExtraTagInput}
                                    onChange={(e) => setProductExtraTagInput(e.target.value)}
                                    placeholder="Type a tag and press Add"
                                    onKeyDown={(e) => {
                                      if (e.key === "Enter") {
                                        e.preventDefault();
                                        addExtraTag();
                                      }
                                    }}
                                  />
                                  <button type="button" className="btn btn-outline" onClick={addExtraTag}>
                                    Add
                                  </button>
                                </div>
                                {productExtraTags.length ? (
                                  <div className="chip-row" aria-label="Other tags">
                                    {productExtraTags.map((tag) => (
                                      <span className="chip chip-custom" key={tag}>
                                        {tag}
                                        <button
                                          type="button"
                                          className="chip-remove"
                                          aria-label={`Remove tag ${tag}`}
                                          onClick={() => removeExtraTag(tag)}
                                        >
                                          ×
                                        </button>
                                      </span>
                                    ))}
                                  </div>
                                ) : null}
                              </div>

                              {activeSubCategoryId === "main_gate"
                                ? renderMainGatePillarOptionsField()
                                : null}

                              <div className="uploader-field uploader-span-2">
                                <label className="uploader-label" htmlFor="product-title">
                                  Title
                                </label>
                                <input
                                  id="product-title"
                                  type="text"
                                  value={productTitle}
                                  onChange={(e) => setProductTitle(e.target.value)}
                                  placeholder="e.g. Premium main gate – Modern"
                                />
                              </div>

                              <div className="uploader-field">
                                <label className="uploader-label" htmlFor="product-price">
                                  Price
                                </label>
                                <div
                                  className={
                                    productPrice.trim() ? "price-input-wrap has-prefix" : "price-input-wrap"
                                  }
                                >
                                  {productPrice.trim() ? (
                                    <span className="price-prefix" aria-hidden="true">
                                      PKR
                                    </span>
                                  ) : null}
                                  <input
                                    id="product-price"
                                    type="text"
                                    min="0"
                                    inputMode="decimal"
                                    value={productPrice}
                                    onChange={(e) => {
                                      const next = e.target.value.replace(/[^\d.]/g, "");
                                      setProductPrice(next);
                                    }}
                                    placeholder="Leave empty for Free"
                                  />
                                </div>
                                <p className="muted small">
                                  {productPrice.trim() ? "Charged" : "Free"}
                                </p>
                              </div>

                              <div className="uploader-field uploader-span-2">
                                <label className="uploader-label">Description</label>
                                <div className="rte-shell">
                                  <div className="rte-toolbar" role="toolbar" aria-label="Editor">
                                    <button
                                      type="button"
                                      className="rte-btn"
                                      onClick={() => runEditorCommand("bold")}
                                      aria-label="Bold"
                                    >
                                      B
                                    </button>
                                    <button
                                      type="button"
                                      className="rte-btn"
                                      onClick={() => runEditorCommand("italic")}
                                      aria-label="Italic"
                                    >
                                      I
                                    </button>
                                    <button
                                      type="button"
                                      className="rte-btn"
                                      onClick={() => runEditorCommand("underline")}
                                      aria-label="Underline"
                                    >
                                      U
                                    </button>
                                    <button
                                      type="button"
                                      className="rte-btn"
                                      onClick={() => runEditorCommand("insertText", "🙂")}
                                      aria-label="Emoji"
                                    >
                                      🙂
                                    </button>
                                    <button
                                      type="button"
                                      className="rte-btn"
                                      onClick={() => {
                                        const url = window.prompt("Enter link URL");
                                        if (url) runEditorCommand("createLink", url);
                                      }}
                                      aria-label="Link"
                                    >
                                      🔗
                                    </button>
                                    <span className="rte-sep" aria-hidden />
                                    <button
                                      type="button"
                                      className="rte-btn"
                                      onClick={() => runEditorCommand("insertUnorderedList")}
                                      aria-label="Bullets"
                                    >
                                      •
                                    </button>
                                    <button
                                      type="button"
                                      className="rte-btn"
                                      onClick={() => runEditorCommand("justifyLeft")}
                                      aria-label="Align left"
                                    >
                                      ⟸
                                    </button>
                                    <button
                                      type="button"
                                      className="rte-btn"
                                      onClick={() => runEditorCommand("justifyCenter")}
                                      aria-label="Align center"
                                    >
                                      ≡
                                    </button>
                                    <button
                                      type="button"
                                      className="rte-btn"
                                      onClick={() => runEditorCommand("justifyRight")}
                                      aria-label="Align right"
                                    >
                                      ⟹
                                    </button>
                                    <span className="rte-spacer" />
                                    <button
                                      type="button"
                                      className="rte-btn"
                                      onClick={() => runEditorCommand("undo")}
                                      aria-label="Undo"
                                    >
                                      ↶
                                    </button>
                                    <button
                                      type="button"
                                      className="rte-btn"
                                      onClick={() => runEditorCommand("redo")}
                                      aria-label="Redo"
                                    >
                                      ↷
                                    </button>
                                  </div>
                                  <div
                                    className="rte-editor"
                                    ref={editorRef}
                                    contentEditable
                                    role="textbox"
                                    aria-multiline="true"
                                    data-placeholder="Describe your product, materials, features, and specifications..."
                                    suppressContentEditableWarning
                                  />
                                </div>
                              </div>
                            </div>

                            {renderProductImagePreviewModal()}
                          </section>
                  </div>
                ) : null}
              </>
            ) : mainCategoryId === RAILINGS_GRILLS_MAIN_ID ? (
              <>
                <div className="rounded-xl border border-[var(--admin-border)] bg-white p-2 sm:p-3">
                  <div className="flex w-full flex-col gap-3 sm:flex-row sm:items-stretch">
                    {safetyGrillsButtons.map((item) => {
                      const isActive = item.id === activeSubCategoryId;
                      return (
                        <button
                          className={[
                            "flex min-h-[120px] w-full flex-1 flex-col items-center justify-center gap-2 rounded-xl border px-4 py-4 text-center text-sm font-semibold transition sm:min-h-[132px]",
                            isActive
                              ? "border-transparent bg-[rgba(63,127,98,0.14)] text-[var(--admin-text)]"
                              : "border-[var(--admin-border)] bg-white text-[var(--admin-text)] hover:bg-[rgba(63,127,98,0.08)]",
                          ].join(" ")}
                          type="button"
                          key={item.id}
                          onClick={() => setActiveSubCategoryId(item.id)}
                          aria-pressed={isActive}
                        >
                          <span
                            className="h-8 w-8 shrink-0 text-[var(--admin-primary-gr-start)] [&_svg]:h-8 [&_svg]:w-8 [&_svg]:block [&_svg]:max-h-full [&_svg]:max-w-full"
                            aria-hidden="true"
                            dangerouslySetInnerHTML={{ __html: normalizeInlineSvg(item.iconSvg) }}
                          />
                          <span className="leading-tight">{item.label}</span>
                        </button>
                      );
                    })}
                  </div>
                </div>

                {activeSubCategoryId ? (
                <div className="elevation-section">
                      <section className="uploader-card">
                          <div className="row-spread">
                            <div>
                              <h3 className="uploader-title">Upload product</h3>
                              <p className="muted small">{activeSubCategory?.label ?? ""}</p>
                            </div>
                            <button
                              className={`btn btn-accent btn-upload${uploading ? " btn-upload--disabled" : ""}`}
                              type="button"
                              onClick={onUploadProduct}
                              disabled={uploading}
                            >
                              {uploading ? "Uploading..." : "Upload"}
                            </button>
                          </div>

                          <div className="uploader-grid">
                            {renderProductImagesUploader("product-images-safety-grills")}

                            <div className="uploader-field uploader-span-2">
                              <label className="uploader-label">Tags</label>
                              <div className="chip-row" aria-label="Pre-selected tags">
                                {derivedTags.map((tag) => (
                                  <span className="chip chip-preselected" key={tag}>
                                    {tag}
                                  </span>
                                ))}
                              </div>
                            </div>

                            <div className="uploader-field uploader-span-2">
                              <label className="uploader-label" htmlFor="extra-tags">
                                Other tags
                              </label>
                              <div className="tag-row">
                                <input
                                  id="extra-tags"
                                  type="text"
                                  value={productExtraTagInput}
                                  onChange={(e) => setProductExtraTagInput(e.target.value)}
                                  placeholder="Type a tag and press Add"
                                  onKeyDown={(e) => {
                                    if (e.key === "Enter") {
                                      e.preventDefault();
                                      addExtraTag();
                                    }
                                  }}
                                />
                                <button type="button" className="btn btn-outline" onClick={addExtraTag}>
                                  Add
                                </button>
                              </div>
                              {productExtraTags.length ? (
                                <div className="chip-row" aria-label="Other tags">
                                  {productExtraTags.map((tag) => (
                                    <span className="chip chip-custom" key={tag}>
                                      {tag}
                                      <button
                                        type="button"
                                        className="chip-remove"
                                        aria-label={`Remove tag ${tag}`}
                                        onClick={() => removeExtraTag(tag)}
                                      >
                                        ×
                                      </button>
                                    </span>
                                  ))}
                                </div>
                              ) : null}
                            </div>

                            <div className="uploader-field uploader-span-2">
                              <label className="uploader-label" htmlFor="product-title">
                                Title
                              </label>
                              <input
                                id="product-title"
                                type="text"
                                value={productTitle}
                                onChange={(e) => setProductTitle(e.target.value)}
                                placeholder="e.g. Premium Railings & Grills design"
                              />
                            </div>

                            <div className="uploader-field">
                              <label className="uploader-label" htmlFor="product-price">
                                Price
                              </label>
                              <div
                                className={
                                  productPrice.trim() ? "price-input-wrap has-prefix" : "price-input-wrap"
                                }
                              >
                                {productPrice.trim() ? (
                                  <span className="price-prefix" aria-hidden="true">
                                    PKR
                                  </span>
                                ) : null}
                                <input
                                  id="product-price"
                                  type="text"
                                  min="0"
                                  inputMode="decimal"
                                  value={productPrice}
                                  onChange={(e) => {
                                    const next = e.target.value.replace(/[^\d.]/g, "");
                                    setProductPrice(next);
                                  }}
                                  placeholder="Leave empty for Free"
                                />
                              </div>
                              <p className="muted small">{productPrice.trim() ? "Charged" : "Free"}</p>
                            </div>

                            {renderMaterialPriceField("product-material-price-sg")}

                            <div className="uploader-field uploader-span-2">
                              <label className="uploader-label">Description</label>
                              <div className="rte-shell">
                                <div className="rte-toolbar" role="toolbar" aria-label="Editor">
                                  <button
                                    type="button"
                                    className="rte-btn"
                                    onClick={() => runEditorCommand("bold")}
                                    aria-label="Bold"
                                  >
                                    B
                                  </button>
                                  <button
                                    type="button"
                                    className="rte-btn"
                                    onClick={() => runEditorCommand("italic")}
                                    aria-label="Italic"
                                  >
                                    I
                                  </button>
                                  <button
                                    type="button"
                                    className="rte-btn"
                                    onClick={() => runEditorCommand("underline")}
                                    aria-label="Underline"
                                  >
                                    U
                                  </button>
                                  <button
                                    type="button"
                                    className="rte-btn"
                                    onClick={() => runEditorCommand("insertText", "🙂")}
                                    aria-label="Emoji"
                                  >
                                    🙂
                                  </button>
                                  <button
                                    type="button"
                                    className="rte-btn"
                                    onClick={() => {
                                      const url = window.prompt("Enter link URL");
                                      if (url) runEditorCommand("createLink", url);
                                    }}
                                    aria-label="Link"
                                  >
                                    🔗
                                  </button>
                                  <span className="rte-sep" aria-hidden />
                                  <button
                                    type="button"
                                    className="rte-btn"
                                    onClick={() => runEditorCommand("insertUnorderedList")}
                                    aria-label="Bullets"
                                  >
                                    •
                                  </button>
                                  <button
                                    type="button"
                                    className="rte-btn"
                                    onClick={() => runEditorCommand("justifyLeft")}
                                    aria-label="Align left"
                                  >
                                    ⟸
                                  </button>
                                  <button
                                    type="button"
                                    className="rte-btn"
                                    onClick={() => runEditorCommand("justifyCenter")}
                                    aria-label="Align center"
                                  >
                                    ≡
                                  </button>
                                  <button
                                    type="button"
                                    className="rte-btn"
                                    onClick={() => runEditorCommand("justifyRight")}
                                    aria-label="Align right"
                                  >
                                    ⟹
                                  </button>
                                  <span className="rte-spacer" />
                                  <button
                                    type="button"
                                    className="rte-btn"
                                    onClick={() => runEditorCommand("undo")}
                                    aria-label="Undo"
                                  >
                                    ↶
                                  </button>
                                  <button
                                    type="button"
                                    className="rte-btn"
                                    onClick={() => runEditorCommand("redo")}
                                    aria-label="Redo"
                                  >
                                    ↷
                                  </button>
                                </div>
                                <div
                                  className="rte-editor"
                                  ref={editorRef}
                                  contentEditable
                                  role="textbox"
                                  aria-multiline="true"
                                  data-placeholder="Describe your product, materials, features, and specifications..."
                                  suppressContentEditableWarning
                                />
                              </div>
                            </div>
                          </div>

                          {renderProductImagePreviewModal()}
                        </section>
                </div>
                ) : null}
              </>
                        ) : mainCategoryId === "architecture" ? (
              <>
                <div className="rounded-xl border border-[var(--admin-border)] bg-white p-2 sm:p-3">
                  <p className="muted small mb-3 max-w-3xl leading-relaxed">
                    Matches the homeowner Architecture plot sizes. Tags include{" "}
                    <code className="rounded bg-black/[0.06] px-1 py-0.5 text-[12px]">exterior_plot:8_marla</code>{" "}
                    style tags so gallery filters match the Architecture plot-size picker in the app.
                  </p>
                  <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
                    {architectureButtons.map((item) => {
                      const isActive = item.id === activeSubCategoryId;
                      return (
                        <button
                          className={[
                            "flex min-h-[100px] w-full flex-col items-center justify-center gap-2 rounded-xl border px-3 py-3 text-center text-sm font-semibold transition",
                            isActive
                              ? "border-transparent bg-[rgba(63,127,98,0.14)] text-[var(--admin-text)]"
                              : "border-[var(--admin-border)] bg-white text-[var(--admin-text)] hover:bg-[rgba(63,127,98,0.08)]",
                          ].join(" ")}
                          type="button"
                          key={item.id}
                          onClick={() => setActiveSubCategoryId(item.id)}
                          aria-pressed={isActive}
                        >
                          <span
                            className="h-8 w-8 shrink-0 text-[var(--admin-primary-gr-start)] [&_svg]:h-8 [&_svg]:w-8 [&_svg]:block [&_svg]:max-h-full [&_svg]:max-w-full"
                            aria-hidden="true"
                            dangerouslySetInnerHTML={{ __html: normalizeInlineSvg(item.iconSvg) }}
                          />
                          <span className="leading-tight">{item.label}</span>
                        </button>
                      );
                    })}
                  </div>
                </div>

                {activeSubCategoryId ? (
                <div className="elevation-section">
                      <section className="uploader-card">
                          <div className="row-spread">
                            <div>
                              <h3 className="uploader-title">Upload product</h3>
                              <p className="muted small">{activeSubCategory?.label ?? ""}</p>
                            </div>
                            <button
                              className={`btn btn-accent btn-upload${uploading ? " btn-upload--disabled" : ""}`}
                              type="button"
                              onClick={onUploadProduct}
                              disabled={uploading}
                            >
                              {uploading ? "Uploading..." : "Upload"}
                            </button>
                          </div>

                          <div className="uploader-grid">
                            <div className="uploader-field uploader-span-2">
                              <label className="uploader-label">Front elevation images</label>
                              <p className="muted small mt-1 mb-2 max-w-2xl leading-snug">
                                PNG or JPG, up to 2 MB each. Order 1 is the cover hero in the homeowner app (upload all
                                front views here before layout drawings).
                              </p>
                              <ProductImagesField
                                inputId="product-images-architecture-front"
                                slots={architectureFrontImageSlots}
                                onAddFiles={addArchitectureFrontImageFiles}
                                onRemove={removeArchitectureFrontSlot}
                                onPositionChange={changeArchitectureFrontSlotPosition}
                                onReplaceFile={(slotId, file) =>
                                  replaceArchitectureImageSlot(slotId, file, setArchitectureFrontImageSlots)
                                }
                                onPreview={(slotId) => {
                                  const idx = previewThumbList.findIndex((s) => s.id === slotId);
                                  if (idx >= 0) {
                                    setPreviewZoom(1);
                                    setPreviewIndex(idx);
                                  }
                                }}
                                disabled={uploading}
                                isUploading={uploading}
                                uploadProgress={productImageUploadProgress}
                                uploadErrors={productImageUploadErrors}
                                overallUploadPercent={productOverallUploadPercent}
                                showOverallUploadProgress={
                                  Boolean(uploading && (productUploadOverallMeta?.total ?? 0) > 0)
                                }
                                maxFileBytes={MAX_PRODUCT_IMAGE_BYTES}
                              />
                            </div>

                            <div className="uploader-field uploader-span-2">
                              <label className="uploader-label">Layout plans</label>
                              <p className="muted small mt-1 mb-2 max-w-2xl leading-snug">
                                Blueprints / floor layouts. Toggle <strong>lock</strong> on a thumbnail — locked
                                images appear blurred until the shopper completes checkout and submits payment proof
                                including this product on the receipt flow.
                              </p>
                              <ProductImagesField
                                inputId="product-images-architecture-layout"
                                slots={architectureLayoutImageSlots}
                                onAddFiles={addArchitectureLayoutImageFiles}
                                onRemove={removeArchitectureLayoutSlot}
                                onPositionChange={changeArchitectureLayoutSlotPosition}
                                onReplaceFile={(slotId, file) =>
                                  replaceArchitectureImageSlot(slotId, file, setArchitectureLayoutImageSlots)
                                }
                                onPreview={(slotId) => {
                                  const idx = previewThumbList.findIndex((s) => s.id === slotId);
                                  if (idx >= 0) {
                                    setPreviewZoom(1);
                                    setPreviewIndex(idx);
                                  }
                                }}
                                disabled={uploading}
                                isUploading={uploading}
                                uploadProgress={productImageUploadProgress}
                                uploadErrors={productImageUploadErrors}
                                overallUploadPercent={productOverallUploadPercent}
                                showOverallUploadProgress={
                                  Boolean(uploading && (productUploadOverallMeta?.total ?? 0) > 0)
                                }
                                maxFileBytes={MAX_PRODUCT_IMAGE_BYTES}
                                showLayoutPlanLockToggle
                                isLayoutLocked={(slotId) =>
                                  Boolean(architectureLayoutImageSlots.find((x) => x.id === slotId)?.locked)
                                }
                                onToggleLayoutLock={toggleArchitectureLayoutSlotLock}
                              />
                            </div>

                            <div className="uploader-field uploader-span-2">
                              <label className="uploader-label">Tags</label>
                              <div className="chip-row" aria-label="Pre-selected tags">
                                {derivedTags.map((tag) => (
                                  <span className="chip chip-preselected" key={tag}>
                                    {tag}
                                  </span>
                                ))}
                              </div>
                            </div>

                            <div className="uploader-field uploader-span-2">
                              <label className="uploader-label" htmlFor="extra-tags-arch">
                                Other tags
                              </label>
                              <div className="tag-row">
                                <input
                                  id="extra-tags-arch"
                                  type="text"
                                  value={productExtraTagInput}
                                  onChange={(e) => setProductExtraTagInput(e.target.value)}
                                  placeholder="Type a tag and press Add"
                                  onKeyDown={(e) => {
                                    if (e.key === "Enter") {
                                      e.preventDefault();
                                      addExtraTag();
                                    }
                                  }}
                                />
                                <button type="button" className="btn btn-outline" onClick={addExtraTag}>
                                  Add
                                </button>
                              </div>
                              {productExtraTags.length ? (
                                <div className="chip-row" aria-label="Other tags">
                                  {productExtraTags.map((tag) => (
                                    <span className="chip chip-custom" key={tag}>
                                      {tag}
                                      <button
                                        type="button"
                                        className="chip-remove"
                                        aria-label={`Remove tag ${tag}`}
                                        onClick={() => removeExtraTag(tag)}
                                      >
                                        ×
                                      </button>
                                    </span>
                                  ))}
                                </div>
                              ) : null}
                            </div>

                            <div className="uploader-field uploader-span-2">
                              <label className="uploader-label" htmlFor="product-title-arch">
                                Title
                              </label>
                              <input
                                id="product-title-arch"
                                type="text"
                                value={productTitle}
                                onChange={(e) => setProductTitle(e.target.value)}
                                placeholder="e.g. Contemporary facade — 5 Marla"
                              />
                            </div>

                            <div className="uploader-field">
                              <label className="uploader-label" htmlFor="product-price-arch">
                                Price
                              </label>
                              <div
                                className={
                                  productPrice.trim() ? "price-input-wrap has-prefix" : "price-input-wrap"
                                }
                              >
                                {productPrice.trim() ? (
                                  <span className="price-prefix" aria-hidden="true">
                                    PKR
                                  </span>
                                ) : null}
                                <input
                                  id="product-price-arch"
                                  type="text"
                                  min="0"
                                  inputMode="decimal"
                                  value={productPrice}
                                  onChange={(e) => {
                                    const next = e.target.value.replace(/[^\d.]/g, "");
                                    setProductPrice(next);
                                  }}
                                  placeholder="Leave empty for Free"
                                />
                              </div>
                              <p className="muted small">{productPrice.trim() ? "Charged" : "Free"}</p>
                            </div>

                            <div className="uploader-field uploader-span-2">
                              <label className="uploader-label">Description</label>
                              <div className="rte-shell">
                                <div className="rte-toolbar" role="toolbar" aria-label="Editor">
                                  <button
                                    type="button"
                                    className="rte-btn"
                                    onClick={() => runEditorCommand("bold")}
                                    aria-label="Bold"
                                  >
                                    B
                                  </button>
                                  <button
                                    type="button"
                                    className="rte-btn"
                                    onClick={() => runEditorCommand("italic")}
                                    aria-label="Italic"
                                  >
                                    I
                                  </button>
                                  <button
                                    type="button"
                                    className="rte-btn"
                                    onClick={() => runEditorCommand("underline")}
                                    aria-label="Underline"
                                  >
                                    U
                                  </button>
                                </div>
                                <div
                                  className="rte-editor"
                                  ref={editorRef}
                                  contentEditable
                                  role="textbox"
                                  aria-multiline="true"
                                  data-placeholder="Describe layout, materials, and services…"
                                  suppressContentEditableWarning
                                />
                              </div>
                            </div>
                          </div>

                          {renderProductImagePreviewModal()}
                        </section>
                </div>
                ) : null}
              </>

) : mainCategoryId === "windows" ? (
              <>
                <div className="rounded-xl border border-[var(--admin-border)] bg-white p-2 sm:p-3">
                  <div className="flex w-full flex-col gap-3 sm:flex-row sm:items-stretch">
                  {windowsButtons.map((item) => {
                    const isActive = item.id === activeSubCategoryId;
                    return (
                      <button
                        className={[
                          "flex min-h-[120px] w-full flex-1 flex-col items-center justify-center gap-2 rounded-xl border px-4 py-4 text-center text-sm font-semibold transition sm:min-h-[132px]",
                          isActive
                            ? "border-transparent bg-[rgba(63,127,98,0.14)] text-[var(--admin-text)]"
                            : "border-[var(--admin-border)] bg-white text-[var(--admin-text)] hover:bg-[rgba(63,127,98,0.08)]",
                        ].join(" ")}
                        type="button"
                        key={item.id}
                        onClick={() => setActiveSubCategoryId(item.id)}
                        aria-pressed={isActive}
                      >
                        <span
                          className="h-8 w-8 shrink-0 text-[var(--admin-primary-gr-start)] [&_svg]:h-8 [&_svg]:w-8 [&_svg]:block [&_svg]:max-h-full [&_svg]:max-w-full"
                          aria-hidden="true"
                          dangerouslySetInnerHTML={{ __html: normalizeInlineSvg(item.iconSvg) }}
                        />
                        <span className="leading-tight">{item.label}</span>
                      </button>
                    );
                  })}
                  </div>
                </div>

                {activeSubCategory ? (
                  <div className="elevation-section">
                  <section className="uploader-card">
                        <div className="row-spread">
                          <div>
                            <h3 className="uploader-title">Upload product</h3>
                            <p className="muted small">
                              {activeSubCategory.label}
                              {" · "}
                              {WINDOW_MATERIALS.filter((m) => windowMaterials.includes(m.id))
                                .map((m) => m.label)
                                .join(", ") || "—"}
                              {" · "}
                              {windowPanelCount < 1
                                ? "panels —"
                                : `${windowPanelCount} panel${windowPanelCount === 1 ? "" : "s"}`}
                            </p>
                          </div>
                          <button
                            className={`btn btn-accent btn-upload${uploading ? " btn-upload--disabled" : ""}`}
                            type="button"
                            onClick={onUploadProduct}
                            disabled={uploading}
                          >
                            {uploading ? "Uploading..." : "Upload"}
                          </button>
                        </div>

                    <div className="uploader-grid">

                      {renderProductImagesUploader("product-images-windows")}

                      <div className="uploader-field uploader-span-2 window-config-block">
                        <h4 className="window-config-title">Window options</h4>
                        <p className="muted small">
                          These choices are added as product tags for the homeowner app. All windows
                          use Aluminum framework and one glazing type.
                        </p>

                        <div className="window-config-group">
                          <span className="uploader-label">Material</span>
                          <div className="multi-opt-grid" role="group" aria-label="Material">
                            {WINDOW_MATERIALS.map((m) => (
                              <button
                                key={m.id}
                                type="button"
                                className="multi-opt active"
                                aria-pressed="true"
                                disabled
                              >
                                {m.label}
                              </button>
                            ))}
                          </div>
                        </div>

                        <div className="window-config-group">
                          <span className="uploader-label">Glazing type</span>
                          <div className="multi-opt-grid" role="group" aria-label="Glazing type">
                            {WINDOW_GLAZING.map((g) => (
                              <button
                                key={g.id}
                                type="button"
                                className={
                                  windowGlazing.includes(g.id) ? "multi-opt active" : "multi-opt"
                                }
                                onClick={() => setWindowGlazing([g.id])}
                                aria-pressed={windowGlazing.includes(g.id)}
                              >
                                {g.label}
                              </button>
                            ))}
                          </div>
                        </div>

                        {windowGlazing.includes("double") ? (
                          <div className="window-config-group">
                            <span className="uploader-label">Georgian bar</span>
                            <div className="multi-opt-grid" role="group" aria-label="Georgian bar">
                              {WINDOW_GEORGIAN_BAR_OPTS.map((opt) => (
                                <button
                                  key={opt}
                                  type="button"
                                  className={
                                    windowGeorgianBar === opt ? "multi-opt active" : "multi-opt"
                                  }
                                  onClick={() => setWindowGeorgianBar(opt)}
                                >
                                  {opt}
                                </button>
                              ))}
                            </div>
                            {windowGeorgianBar === "Yes" ? (
                              <div className="georgian-design-grid" role="group" aria-label="Georgian bar design">
                                {WINDOW_GEORGIAN_BAR_DESIGNS.map((design) => (
                                  <button
                                    key={design.id}
                                    type="button"
                                    className={
                                      windowGeorgianBarDesign === design.id
                                        ? "georgian-design-option active"
                                        : "georgian-design-option"
                                    }
                                    onClick={() => setWindowGeorgianBarDesign(design.id)}
                                    aria-label={`Georgian bar ${design.label}`}
                                    aria-pressed={windowGeorgianBarDesign === design.id}
                                    title={design.label}
                                  >
                                    <GeorgianBarDesignIcon design={design} />
                                  </button>
                                ))}
                              </div>
                            ) : null}
                          </div>
                        ) : null}

                        {activeSubCategoryId !== "fixed_window" ? (
                          <div className="window-config-group">
                            <span className="uploader-label">
                              {activeSubCategoryId === "open_hinged_window"
                                ? "Zigzag fly mesh"
                                : "Mesh"}
                            </span>
                            <div className="multi-opt-grid" role="group" aria-label="Window mesh">
                              {WINDOW_MESH_OPTS.map((opt) => (
                                <button
                                  key={opt}
                                  type="button"
                                  className={windowMesh === opt ? "multi-opt active" : "multi-opt"}
                                  onClick={() => setWindowMesh(opt)}
                                  aria-pressed={windowMesh === opt}
                                >
                                  {opt}
                                </button>
                              ))}
                            </div>
                          </div>
                        ) : null}

                        <div className="window-config-group">
                          <span className="uploader-label">Glass type</span>
                          <div className="multi-opt-grid" role="group" aria-label="Glass type">
                            {WINDOW_GLASS_TYPES.map((g) => (
                              <button
                                key={g.id}
                                type="button"
                                className={
                                  windowGlassTypes.includes(g.id) ? "multi-opt active" : "multi-opt"
                                }
                                onClick={() =>
                                  toggleKeyInList(windowGlassTypes, g.id, setWindowGlassTypes)
                                }
                              >
                                {g.label}
                              </button>
                            ))}
                          </div>
                        </div>

                        {activeSubCategoryId !== "fixed_window" ? (
                        <div className="window-config-group">
                          <span className="uploader-label">Number of panels</span>
                          <div className="panel-stepper" role="group" aria-label="Number of panels">
                            <button
                              type="button"
                              className="btn btn-outline panel-stepper-btn"
                              onClick={() =>
                                setWindowPanelCount((n) => (n > 2 ? n - 1 : 2))
                              }
                              aria-label="Decrease panels"
                            >
                              −
                            </button>
                            <span className="panel-stepper-value">
                              {windowPanelCount < 1 ? "—" : windowPanelCount}
                            </span>
                            <button
                              type="button"
                              className="btn btn-outline panel-stepper-btn"
                              onClick={() =>
                                setWindowPanelCount((n) => (n < 2 ? 2 : n < 4 ? n + 1 : 4))
                              }
                              aria-label="Increase panels"
                            >
                              +
                            </button>
                          </div>
                        </div>
                        ) : null}
                      </div>

                      <div className="uploader-field uploader-span-2">
                        <label className="uploader-label" htmlFor="extra-tags-windows">
                          Other tags
                        </label>
                        <div className="tag-row">
                          <input
                            id="extra-tags-windows"
                            type="text"
                            value={productExtraTagInput}
                            onChange={(e) => setProductExtraTagInput(e.target.value)}
                            placeholder="Type a tag and press Add"
                            onKeyDown={(e) => {
                              if (e.key === "Enter") {
                                e.preventDefault();
                                addExtraTag();
                              }
                            }}
                          />
                          <button type="button" className="btn btn-outline" onClick={addExtraTag}>
                            Add
                          </button>
                        </div>
                        {productExtraTags.length ? (
                          <div className="chip-row" aria-label="Other tags">
                            {productExtraTags.map((tag) => (
                              <span className="chip chip-custom" key={tag}>
                                {tag}
                                <button
                                  type="button"
                                  className="chip-remove"
                                  aria-label={`Remove tag ${tag}`}
                                  onClick={() => removeExtraTag(tag)}
                                >
                                  ×
                                </button>
                              </span>
                            ))}
                          </div>
                        ) : null}
                      </div>

                      <div className="uploader-field uploader-span-2">
                        <label className="uploader-label" htmlFor="product-title">
                          Title
                        </label>
                        <input
                          id="product-title"
                          type="text"
                          value={productTitle}
                          onChange={(e) => setProductTitle(e.target.value)}
                          placeholder="e.g. Premium window design"
                        />
                      </div>

                      <div className="uploader-field">
                        <label className="uploader-label" htmlFor="product-price">
                          Price
                        </label>
                        <div
                          className={productPrice.trim() ? "price-input-wrap has-prefix" : "price-input-wrap"}
                        >
                          {productPrice.trim() ? (
                            <span className="price-prefix" aria-hidden="true">
                              PKR
                            </span>
                          ) : null}
                          <input
                            id="product-price"
                            type="text"
                            min="0"
                            inputMode="decimal"
                            value={productPrice}
                            onChange={(e) => {
                              const next = e.target.value.replace(/[^\d.]/g, "");
                              setProductPrice(next);
                            }}
                            placeholder="Leave empty for Free"
                          />
                        </div>
                        <p className="muted small">{productPrice.trim() ? "Charged" : "Free"}</p>
                      </div>

                      <div className="uploader-field uploader-span-2">
                        <label className="uploader-label">Tags</label>
                        <div className="chip-row" aria-label="Pre-selected tags">
                          {derivedTags.length ? (
                            derivedTags.map((tag) => (
                              <span className="chip chip-preselected" key={tag}>
                                {tag}
                              </span>
                            ))
                          ) : (
                            <span className="muted small">
                              Tags from Window options and subcategory appear here.
                            </span>
                          )}
                        </div>
                      </div>

                      <div className="uploader-field uploader-span-2">
                        <label className="uploader-label">Description</label>
                        <div className="rte-shell">
                          <div className="rte-toolbar" role="toolbar" aria-label="Editor">
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("bold")}
                              aria-label="Bold"
                            >
                              B
                            </button>
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("italic")}
                              aria-label="Italic"
                            >
                              I
                            </button>
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("underline")}
                              aria-label="Underline"
                            >
                              U
                            </button>
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("insertText", "🙂")}
                              aria-label="Emoji"
                            >
                              🙂
                            </button>
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => {
                                const url = window.prompt("Enter link URL");
                                if (url) runEditorCommand("createLink", url);
                              }}
                              aria-label="Link"
                            >
                              🔗
                            </button>
                            <span className="rte-sep" aria-hidden />
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("insertUnorderedList")}
                              aria-label="Bullets"
                            >
                              •
                            </button>
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("justifyLeft")}
                              aria-label="Align left"
                            >
                              ⟸
                            </button>
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("justifyCenter")}
                              aria-label="Align center"
                            >
                              ≡
                            </button>
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("justifyRight")}
                              aria-label="Align right"
                            >
                              ⟹
                            </button>
                            <span className="rte-spacer" />
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("undo")}
                              aria-label="Undo"
                            >
                              ↶
                            </button>
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("redo")}
                              aria-label="Redo"
                            >
                              ↷
                            </button>
                          </div>
                          <div
                            className="rte-editor"
                            ref={editorRef}
                            contentEditable
                            role="textbox"
                            aria-multiline="true"
                            data-placeholder="Describe your product, materials, features, and specifications..."
                            suppressContentEditableWarning
                          />
                        </div>
                      </div>
                    </div>

                    {renderProductImagePreviewModal()}
                  </section>
                  </div>
                ) : null}
              </>
            ) : mainCategoryId === "wardrobe_panels" ? (
              <>
                <div className="rounded-xl border border-[var(--admin-border)] bg-white p-2 sm:p-3">
                  <div className="flex w-full flex-col gap-3 sm:flex-row sm:items-stretch">
                  {wardrobeButtons.map((item) => {
                    const isActive = item.id === activeSubCategoryId;
                    return (
                      <button
                          className={[
                            "flex min-h-[120px] w-full flex-1 flex-col items-center justify-center gap-2 rounded-xl border px-4 py-4 text-center text-sm font-semibold transition sm:min-h-[132px]",
                            isActive
                              ? "border-transparent bg-[rgba(63,127,98,0.14)] text-[var(--admin-text)]"
                              : "border-[var(--admin-border)] bg-white text-[var(--admin-text)] hover:bg-[rgba(63,127,98,0.08)]",
                          ].join(" ")}
                        type="button"
                        key={item.id}
                        onClick={() => setActiveSubCategoryId(item.id)}
                        aria-pressed={isActive}
                      >
                        <span
                            className="h-8 w-8 shrink-0 text-[var(--admin-primary-gr-start)] [&_svg]:h-8 [&_svg]:w-8 [&_svg]:block [&_svg]:max-h-full [&_svg]:max-w-full"
                          aria-hidden="true"
                          dangerouslySetInnerHTML={{ __html: normalizeInlineSvg(item.iconSvg) }}
                        />
                          <span className="leading-tight">{item.label}</span>
                      </button>
                    );
                  })}
                  </div>
                </div>

                {activeSubCategory ? (
                  <>
                    {activeSubCategoryId === "aluminum_panel" ? (
                      <div className="elevation-section">
                      <section className="uploader-card">
                            <div className="row-spread">
                              <div>
                                <h3 className="uploader-title">Upload product</h3>
                                <p className="muted small">
                                  {activeSubCategory.label}
                                  {" · "}
                                  {aluPanelCount < 1 ? "panels —" : `${aluPanelCount} panel${aluPanelCount === 1 ? "" : "s"}`}
                                </p>
                              </div>
                              <button
                                className={`btn btn-accent btn-upload${uploading ? " btn-upload--disabled" : ""}`}
                                type="button"
                                onClick={onUploadProduct}
                                disabled={uploading}
                              >
                                {uploading ? "Uploading..." : "Upload"}
                              </button>
                            </div>

                        <div className="uploader-grid">

                          {renderProductImagesUploader("product-images-alu-panel")}

                          <div className="uploader-field uploader-span-2 window-config-block">
                            <h4 className="window-config-title">Aluminum panel options</h4>
                            <p className="muted small">
                              Selections are added as product tags for the homeowner app. Click to toggle.
                            </p>
                            <div className="window-config-group">
                              <span className="uploader-label">Number of panels</span>
                              <div className="panel-stepper" role="group" aria-label="Number of panels">
                                <button
                                  type="button"
                                  className="btn btn-outline panel-stepper-btn"
                                  onClick={() => setAluPanelCount((n) => (n > 0 ? n - 1 : 0))}
                                  aria-label="Decrease panels"
                                >
                                  −
                                </button>
                                <span className="panel-stepper-value">
                                  {aluPanelCount < 1 ? "—" : aluPanelCount}
                                </span>
                                <button
                                  type="button"
                                  className="btn btn-outline panel-stepper-btn"
                                  onClick={() => setAluPanelCount((n) => (n < 99 ? n + 1 : 99))}
                                  aria-label="Increase panels"
                                >
                                  +
                                </button>
                              </div>
                            </div>
                            <div className="window-config-group">
                              <span className="uploader-label">Handle profile</span>
                              <div className="multi-opt-grid" role="group" aria-label="Handle profile">
                                {ALU_HANDLE_PROFILES.map((h) => (
                                  <button
                                    key={h.id}
                                    type="button"
                                    className={
                                      aluHandleProfiles.includes(h.id) ? "multi-opt active" : "multi-opt"
                                    }
                                    onClick={() =>
                                      toggleKeyInList(aluHandleProfiles, h.id, setAluHandleProfiles)
                                    }
                                  >
                                    {h.label}
                                  </button>
                                ))}
                              </div>
                            </div>
                            <div className="window-config-group">
                              <span className="uploader-label">Glass type</span>
                              <div className="multi-opt-grid" role="group" aria-label="Glass type">
                                {ALU_GLASS_TYPES.map((g) => (
                                  <button
                                    key={g.id}
                                    type="button"
                                    className={
                                      aluGlassTypes.includes(g.id) ? "multi-opt active" : "multi-opt"
                                    }
                                    onClick={() =>
                                      toggleKeyInList(aluGlassTypes, g.id, setAluGlassTypes)
                                    }
                                  >
                                    {g.label}
                                  </button>
                                ))}
                              </div>
                            </div>
                          </div>

                          <div className="uploader-field uploader-span-2">
                            <label className="uploader-label" htmlFor="extra-tags-alu-panel">
                              Other tags
                            </label>
                            <div className="tag-row">
                              <input
                                id="extra-tags-alu-panel"
                                type="text"
                                value={productExtraTagInput}
                                onChange={(e) => setProductExtraTagInput(e.target.value)}
                                placeholder="Type a tag and press Add"
                                onKeyDown={(e) => {
                                  if (e.key === "Enter") {
                                    e.preventDefault();
                                    addExtraTag();
                                  }
                                }}
                              />
                              <button type="button" className="btn btn-outline" onClick={addExtraTag}>
                                Add
                              </button>
                            </div>
                            {productExtraTags.length ? (
                              <div className="chip-row" aria-label="Other tags">
                                {productExtraTags.map((tag) => (
                                  <span className="chip chip-custom" key={tag}>
                                    {tag}
                                    <button
                                      type="button"
                                      className="chip-remove"
                                      aria-label={`Remove tag ${tag}`}
                                      onClick={() => removeExtraTag(tag)}
                                    >
                                      ×
                                    </button>
                                  </span>
                                ))}
                              </div>
                            ) : null}
                          </div>

                          <div className="uploader-field uploader-span-2">
                            <label className="uploader-label" htmlFor="product-title-alu">
                              Title
                            </label>
                            <input
                              id="product-title-alu"
                              type="text"
                              value={productTitle}
                              onChange={(e) => setProductTitle(e.target.value)}
                              placeholder="e.g. Aluminum panel design"
                            />
                          </div>

                          <div className="uploader-field">
                            <label className="uploader-label" htmlFor="product-price-alu">
                              Price
                            </label>
                            <div
                              className={
                                productPrice.trim() ? "price-input-wrap has-prefix" : "price-input-wrap"
                              }
                            >
                              {productPrice.trim() ? (
                                <span className="price-prefix" aria-hidden="true">
                                  PKR
                                </span>
                              ) : null}
                              <input
                                id="product-price-alu"
                                type="text"
                                min="0"
                                inputMode="decimal"
                                value={productPrice}
                                onChange={(e) => {
                                  const next = e.target.value.replace(/[^\d.]/g, "");
                                  setProductPrice(next);
                                }}
                                placeholder="Leave empty for Free"
                              />
                            </div>
                            <p className="muted small">{productPrice.trim() ? "Charged" : "Free"}</p>
                          </div>

                          <div className="uploader-field uploader-span-2">
                            <label className="uploader-label">Tags</label>
                            <div className="chip-row" aria-label="Pre-selected tags">
                              {derivedTags.length ? (
                                derivedTags.map((tag) => (
                                  <span className="chip chip-preselected" key={tag}>
                                    {tag}
                                  </span>
                                ))
                              ) : (
                                <span className="muted small">
                                  Tags from Aluminum panel options appear here.
                                </span>
                              )}
                            </div>
                          </div>

                          <div className="uploader-field uploader-span-2">
                            <label className="uploader-label">Description</label>
                            <div className="rte-shell">
                              <div className="rte-toolbar" role="toolbar" aria-label="Editor">
                                <button
                                  type="button"
                                  className="rte-btn"
                                  onClick={() => runEditorCommand("bold")}
                                  aria-label="Bold"
                                >
                                  B
                                </button>
                                <button
                                  type="button"
                                  className="rte-btn"
                                  onClick={() => runEditorCommand("italic")}
                                  aria-label="Italic"
                                >
                                  I
                                </button>
                                <button
                                  type="button"
                                  className="rte-btn"
                                  onClick={() => runEditorCommand("underline")}
                                  aria-label="Underline"
                                >
                                  U
                                </button>
                                <button
                                  type="button"
                                  className="rte-btn"
                                  onClick={() => runEditorCommand("insertText", "🙂")}
                                  aria-label="Emoji"
                                >
                                  🙂
                                </button>
                                <button
                                  type="button"
                                  className="rte-btn"
                                  onClick={() => {
                                    const url = window.prompt("Enter link URL");
                                    if (url) runEditorCommand("createLink", url);
                                  }}
                                  aria-label="Link"
                                >
                                  🔗
                                </button>
                                <span className="rte-sep" aria-hidden />
                                <button
                                  type="button"
                                  className="rte-btn"
                                  onClick={() => runEditorCommand("insertUnorderedList")}
                                  aria-label="Bullets"
                                >
                                  •
                                </button>
                                <button
                                  type="button"
                                  className="rte-btn"
                                  onClick={() => runEditorCommand("justifyLeft")}
                                  aria-label="Align left"
                                >
                                  ⟸
                                </button>
                                <button
                                  type="button"
                                  className="rte-btn"
                                  onClick={() => runEditorCommand("justifyCenter")}
                                  aria-label="Align center"
                                >
                                  ≡
                                </button>
                                <button
                                  type="button"
                                  className="rte-btn"
                                  onClick={() => runEditorCommand("justifyRight")}
                                  aria-label="Align right"
                                >
                                  ⟹
                                </button>
                                <span className="rte-spacer" />
                                <button
                                  type="button"
                                  className="rte-btn"
                                  onClick={() => runEditorCommand("undo")}
                                  aria-label="Undo"
                                >
                                  ↶
                                </button>
                                <button
                                  type="button"
                                  className="rte-btn"
                                  onClick={() => runEditorCommand("redo")}
                                  aria-label="Redo"
                                >
                                  ↷
                                </button>
                              </div>
                              <div
                                className="rte-editor"
                                ref={editorRef}
                                contentEditable
                                role="textbox"
                                aria-multiline="true"
                                data-placeholder="Describe your product, materials, features, and specifications..."
                                suppressContentEditableWarning
                              />
                            </div>
                          </div>
                        </div>

                        {renderProductImagePreviewModal()}
                      </section>
                      </div>
                    ) : (
                      <div className="elevation-section">
                      <section className="uploader-card">
                        <div className="row-spread">
                          <div>
                            <h3 className="uploader-title">Upload product</h3>
                            <p className="muted small">{activeSubCategory.label}</p>
                          </div>
                          <button
                            className={`btn btn-accent btn-upload${uploading ? " btn-upload--disabled" : ""}`}
                            type="button"
                            onClick={onUploadProduct}
                            disabled={uploading}
                          >
                            {uploading ? "Uploading..." : "Upload"}
                          </button>
                        </div>

                        <div className="uploader-grid">
                      {renderProductImagesUploader("product-images-wardrobe")}

                      <div className="uploader-field uploader-span-2">
                        <label className="uploader-label">Tags</label>
                        <div className="chip-row" aria-label="Pre-selected tags">
                          {derivedTags.map((tag) => (
                            <span className="chip chip-preselected" key={tag}>
                              {tag}
                            </span>
                          ))}
                        </div>
                      </div>

                      <div className="uploader-field uploader-span-2">
                        <label className="uploader-label" htmlFor="extra-tags">
                          Other tags
                        </label>
                        <div className="tag-row">
                          <input
                            id="extra-tags"
                            type="text"
                            value={productExtraTagInput}
                            onChange={(e) => setProductExtraTagInput(e.target.value)}
                            placeholder="Type a tag and press Add"
                            onKeyDown={(e) => {
                              if (e.key === "Enter") {
                                e.preventDefault();
                                addExtraTag();
                              }
                            }}
                          />
                          <button type="button" className="btn btn-outline" onClick={addExtraTag}>
                            Add
                          </button>
                        </div>
                        {productExtraTags.length ? (
                          <div className="chip-row" aria-label="Other tags">
                            {productExtraTags.map((tag) => (
                              <span className="chip chip-custom" key={tag}>
                                {tag}
                                <button
                                  type="button"
                                  className="chip-remove"
                                  aria-label={`Remove tag ${tag}`}
                                  onClick={() => removeExtraTag(tag)}
                                >
                                  ×
                                </button>
                              </span>
                            ))}
                          </div>
                        ) : null}
                      </div>

                      <div className="uploader-field uploader-span-2">
                        <label className="uploader-label" htmlFor="product-title">
                          Title
                        </label>
                        <input
                          id="product-title"
                          type="text"
                          value={productTitle}
                          onChange={(e) => setProductTitle(e.target.value)}
                          placeholder="e.g. Wardrobe panel design"
                        />
                      </div>

                      <div className="uploader-field">
                        <label className="uploader-label" htmlFor="product-price">
                          Price
                        </label>
                        <div
                          className={productPrice.trim() ? "price-input-wrap has-prefix" : "price-input-wrap"}
                        >
                          {productPrice.trim() ? (
                            <span className="price-prefix" aria-hidden="true">
                              PKR
                            </span>
                          ) : null}
                          <input
                            id="product-price"
                            type="text"
                            min="0"
                            inputMode="decimal"
                            value={productPrice}
                            onChange={(e) => {
                              const next = e.target.value.replace(/[^\d.]/g, "");
                              setProductPrice(next);
                            }}
                            placeholder="Leave empty for Free"
                          />
                        </div>
                        <p className="muted small">{productPrice.trim() ? "Charged" : "Free"}</p>
                      </div>

                      <div className="uploader-field uploader-span-2">
                        <label className="uploader-label">Description</label>
                        <div className="rte-shell">
                          <div className="rte-toolbar" role="toolbar" aria-label="Editor">
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("bold")}
                              aria-label="Bold"
                            >
                              B
                            </button>
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("italic")}
                              aria-label="Italic"
                            >
                              I
                            </button>
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("underline")}
                              aria-label="Underline"
                            >
                              U
                            </button>
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("insertText", "🙂")}
                              aria-label="Emoji"
                            >
                              🙂
                            </button>
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => {
                                const url = window.prompt("Enter link URL");
                                if (url) runEditorCommand("createLink", url);
                              }}
                              aria-label="Link"
                            >
                              🔗
                            </button>
                            <span className="rte-sep" aria-hidden />
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("insertUnorderedList")}
                              aria-label="Bullets"
                            >
                              •
                            </button>
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("justifyLeft")}
                              aria-label="Align left"
                            >
                              ⟸
                            </button>
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("justifyCenter")}
                              aria-label="Align center"
                            >
                              ≡
                            </button>
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("justifyRight")}
                              aria-label="Align right"
                            >
                              ⟹
                            </button>
                            <span className="rte-spacer" />
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("undo")}
                              aria-label="Undo"
                            >
                              ↶
                            </button>
                            <button
                              type="button"
                              className="rte-btn"
                              onClick={() => runEditorCommand("redo")}
                              aria-label="Redo"
                            >
                              ↷
                            </button>
                          </div>
                          <div
                            className="rte-editor"
                            ref={editorRef}
                            contentEditable
                            role="textbox"
                            aria-multiline="true"
                            data-placeholder="Describe your product, materials, features, and specifications..."
                            suppressContentEditableWarning
                          />
                        </div>
                      </div>
                    </div>

                        {renderProductImagePreviewModal()}
                  </section>
                      </div>
                    )}
                  </>
                ) : null}
              </>
            ) : mainCategoryId === "space_designer" || mainCategoryId === "ceilings" ? (
              <>
                <section className="card admin-room-picker-card">
                <div className="row-spread">
                  <div>
                    <h3 className="gate-style-title">
                      {mainCategoryId === "ceilings" ? "Ceiling room" : "Room"}
                    </h3>
                    <p className="muted">Choose your room</p>
                  </div>
                  <div className="row-inline">
                    <button
                      type="button"
                      className="btn btn-ghost"
                      onClick={() =>
                        openAddModal(mainCategoryId === "ceilings" ? "ceilings" : "space_designer")
                      }
                      title="Add room"
                    >
                      +
                    </button>
                    <button
                      type="button"
                      className={
                        removeBucketKey === "space_designer" || removeBucketKey === "ceilings"
                          ? "btn btn-outline"
                          : "btn btn-ghost"
                      }
                      onClick={() =>
                        setRemoveBucketKey((current) => {
                          const bucket = mainCategoryId === "ceilings" ? "ceilings" : "space_designer";
                          const next = current === bucket ? "" : bucket;
                          if (!next) setPendingRemoval(null);
                          return next;
                        })
                      }
                      title="Remove room"
                    >
                      −
                    </button>
                  </div>
                </div>

                <div className="subcat-grid">
                  {(mainCategoryId === "ceilings" ? ceilingsButtons : spaceDesignerButtons).map((room) => {
                    const activeRoomId =
                      mainCategoryId === "ceilings" ? activeCeilingsRoomId : activeSpaceRoomId;
                    const roomBucket = mainCategoryId === "ceilings" ? "ceilings" : "space_designer";
                    const isActive = room.id === activeRoomId;
                    return (
                      <div className="opt-wrap" key={room.id}>
                        <button
                          className={
                            removeBucketKey === roomBucket &&
                            pendingRemoval?.bucketKey === roomBucket &&
                            pendingRemoval?.optionId === room.id
                              ? "subcat-btn active elevation-remove-pick"
                              : isActive
                                ? [
                                    "subcat-btn space-room-btn active",
                                    roomPictureDrag?.room?.id === room.id ? "room-picture-drag-source" : "",
                                    roomPictureDragTargetId === room.id ? "room-picture-drag-target" : "",
                                  ].filter(Boolean).join(" ")
                                : [
                                    "subcat-btn space-room-btn",
                                    roomPictureDrag?.room?.id === room.id ? "room-picture-drag-source" : "",
                                    roomPictureDragTargetId === room.id ? "room-picture-drag-target" : "",
                                  ].filter(Boolean).join(" ")
                          }
                          type="button"
                          data-room-picture-id={room.id}
                          draggable={!removeBucketKey && !optionSaving && !editSaving && !uploading}
                          onPointerDown={(e) => onRoomPicturePointerDown(e, roomBucket, room)}
                          onPointerEnter={() => onRoomPicturePointerEnter(room.id)}
                          onDragStart={(e) => onRoomPictureDragStart(e, roomBucket, room)}
                          onDragEnd={onRoomPictureDragEnd}
                          onDragEnter={(e) => onRoomPictureDragEnter(e, room.id)}
                          onDragOver={onRoomPictureDragOver}
                          onDrop={(e) => onRoomPictureDrop(e, roomBucket, room)}
                          onClick={() => {
                            if (roomPictureDrag?.room?.id === room.id) return;
                            if (removeBucketKey === roomBucket) {
                              setPendingRemoval({
                                bucketKey: roomBucket,
                                optionId: room.id,
                                optionLabel: room.label,
                              });
                              return;
                            }
                            if (mainCategoryId === "ceilings") {
                              setActiveCeilingsRoomId(room.id);
                            } else {
                            setActiveSpaceRoomId(room.id);
                            }
                          }}
                          aria-pressed={isActive}
                        >
                          {room.imageUrl ? (
                            <img className="space-room-image" src={room.imageUrl} alt={room.label} loading="lazy" decoding="async" draggable={false} />
                          ) : room.iconSvg ? (
                            <span
                              className="space-room-icon-svg-wrap space-room-icon-svg-wrap--preserve"
                              aria-hidden="true"
                              dangerouslySetInnerHTML={{ __html: inlineSvgPreserveColors(room.iconSvg) }}
                            />
                          ) : (
                            <span
                              className="space-room-icon-svg-wrap space-room-emoji-badge"
                              aria-hidden="true"
                              style={{
                                background:
                                  roomIconColorToCss(room.iconColor) || "var(--admin-primary-gr-start)",
                              }}
                            >
                              <span className="space-room-emoji">{room.icon}</span>
                            </span>
                          )}
                          <span className="subcat-label">{room.label}</span>
                        </button>
                        {removeBucketKey === "" ? (
                          <button
                            type="button"
                            className="opt-edit"
                            title="Edit"
                            onClick={() =>
                              openEditModal({
                                bucketKey: roomBucket,
                                optionId: room.id,
                                optionLabel: room.label,
                                iconSvg: room.iconSvg ?? "",
                                iconColor: room.iconColor ?? "",
                              })
                            }
                          >
                            <span className="opt-edit-glyph" aria-hidden>✎</span>
                          </button>
                        ) : null}
                      </div>
                    );
                  })}
                  {roomPictureDrag?.room && roomPictureDragGhost ? (
                    <div
                      className="room-picture-drag-ghost"
                      style={{
                        left: roomPictureDragGhost.x,
                        top: roomPictureDragGhost.y,
                      }}
                      aria-hidden
                    >
                      {roomPictureDrag.room.imageUrl ? (
                        <img src={roomPictureDrag.room.imageUrl} alt="" draggable={false} />
                      ) : roomPictureDrag.room.iconSvg ? (
                        <span
                          className="space-room-icon-svg-wrap space-room-icon-svg-wrap--preserve"
                          dangerouslySetInnerHTML={{ __html: inlineSvgPreserveColors(roomPictureDrag.room.iconSvg) }}
                        />
                      ) : null}
                    </div>
                  ) : null}
                </div>
                </section>

                {activePickerRoom ? (
              <div className="elevation-section">
              <section className="uploader-card">
                <div className="row-spread">
                  <div>
                    <h3 className="uploader-title">Upload product</h3>
                    <p className="muted small">{activePickerRoom.label}</p>
                  </div>
                  <button
                    className={`btn btn-accent btn-upload${uploading ? " btn-upload--disabled" : ""}`}
                    type="button"
                    onClick={onUploadProduct}
                    disabled={uploading}
                  >
                    {uploading ? "Uploading..." : "Upload"}
                  </button>
                </div>

                <div className="uploader-grid">
                  {renderProductImagesUploader(
                    mainCategoryId === "ceilings"
                      ? "product-images-ceilings"
                      : "product-images-space-designer",
                  )}

                  <div className="uploader-field uploader-span-2">
                    <label className="uploader-label">Tags</label>
                    <div className="chip-row" aria-label="Pre-selected tags">
                      {derivedTags.map((tag) => (
                        <span className="chip chip-preselected" key={tag}>
                          {tag}
                        </span>
                      ))}
                    </div>
                  </div>

                  <div className="uploader-field uploader-span-2">
                    <label className="uploader-label" htmlFor="extra-tags">
                      Other tags
                    </label>
                    <div className="tag-row">
                      <input
                        id="extra-tags"
                        type="text"
                        value={productExtraTagInput}
                        onChange={(e) => setProductExtraTagInput(e.target.value)}
                        placeholder="Type a tag and press Add"
                        onKeyDown={(e) => {
                          if (e.key === "Enter") {
                            e.preventDefault();
                            addExtraTag();
                          }
                        }}
                      />
                      <button type="button" className="btn btn-outline" onClick={addExtraTag}>
                        Add
                      </button>
                    </div>
                    {productExtraTags.length ? (
                      <div className="chip-row" aria-label="Other tags">
                        {productExtraTags.map((tag) => (
                          <span className="chip chip-custom" key={tag}>
                            {tag}
                            <button
                              type="button"
                              className="chip-remove"
                              aria-label={`Remove tag ${tag}`}
                              onClick={() => removeExtraTag(tag)}
                            >
                              ×
                            </button>
                          </span>
                        ))}
                      </div>
                    ) : null}
                  </div>

                  <div className="uploader-field uploader-span-2">
                    <label className="uploader-label" htmlFor="product-title">
                      Title
                    </label>
                    <input
                      id="product-title"
                      type="text"
                      value={productTitle}
                      onChange={(e) => setProductTitle(e.target.value)}
                      placeholder="e.g. Space designer inspiration"
                    />
                  </div>

                  <div className="uploader-field">
                    <label className="uploader-label" htmlFor="product-price">
                      Price
                    </label>
                    <div className={productPrice.trim() ? "price-input-wrap has-prefix" : "price-input-wrap"}>
                      {productPrice.trim() ? (
                        <span className="price-prefix" aria-hidden="true">
                          PKR
                        </span>
                      ) : null}
                      <input
                        id="product-price"
                        type="text"
                        min="0"
                        inputMode="decimal"
                        value={productPrice}
                        onChange={(e) => {
                          const next = e.target.value.replace(/[^\d.]/g, "");
                          setProductPrice(next);
                        }}
                        placeholder="Leave empty for Free"
                      />
                    </div>
                    <p className="muted small">{productPrice.trim() ? "Charged" : "Free"}</p>
                  </div>

                  {mainCategoryId === "ceilings"
                    ? renderMaterialPriceField("product-material-price-cl")
                    : null}

                  <div className="uploader-field uploader-span-2">
                    <label className="uploader-label">Description</label>
                    <div className="rte-shell">
                      <div className="rte-toolbar" role="toolbar" aria-label="Editor">
                        <button
                          type="button"
                          className="rte-btn"
                          onClick={() => runEditorCommand("bold")}
                          aria-label="Bold"
                        >
                          B
                        </button>
                        <button
                          type="button"
                          className="rte-btn"
                          onClick={() => runEditorCommand("italic")}
                          aria-label="Italic"
                        >
                          I
                        </button>
                        <button
                          type="button"
                          className="rte-btn"
                          onClick={() => runEditorCommand("underline")}
                          aria-label="Underline"
                        >
                          U
                        </button>
                        <button
                          type="button"
                          className="rte-btn"
                          onClick={() => runEditorCommand("insertText", "🙂")}
                          aria-label="Emoji"
                        >
                          🙂
                        </button>
                        <button
                          type="button"
                          className="rte-btn"
                          onClick={() => {
                            const url = window.prompt("Enter link URL");
                            if (url) runEditorCommand("createLink", url);
                          }}
                          aria-label="Link"
                        >
                          🔗
                        </button>
                        <span className="rte-sep" aria-hidden />
                        <button
                          type="button"
                          className="rte-btn"
                          onClick={() => runEditorCommand("insertUnorderedList")}
                          aria-label="Bullets"
                        >
                          •
                        </button>
                        <button
                          type="button"
                          className="rte-btn"
                          onClick={() => runEditorCommand("justifyLeft")}
                          aria-label="Align left"
                        >
                          ⟸
                        </button>
                        <button
                          type="button"
                          className="rte-btn"
                          onClick={() => runEditorCommand("justifyCenter")}
                          aria-label="Align center"
                        >
                          ≡
                        </button>
                        <button
                          type="button"
                          className="rte-btn"
                          onClick={() => runEditorCommand("justifyRight")}
                          aria-label="Align right"
                        >
                          ⟹
                        </button>
                        <span className="rte-spacer" />
                        <button
                          type="button"
                          className="rte-btn"
                          onClick={() => runEditorCommand("undo")}
                          aria-label="Undo"
                        >
                          ↶
                        </button>
                        <button
                          type="button"
                          className="rte-btn"
                          onClick={() => runEditorCommand("redo")}
                          aria-label="Redo"
                        >
                          ↷
                        </button>
                      </div>
                      <div
                        className="rte-editor"
                        ref={editorRef}
                        contentEditable
                        role="textbox"
                        aria-multiline="true"
                        data-placeholder="Describe your product, materials, features, and specifications..."
                        suppressContentEditableWarning
                      />
                    </div>
                  </div>
                </div>

                {renderProductImagePreviewModal()}
              </section>
              </div>
                ) : null}
              </>
            ) : subCategories.length ? (
              <>
                <div className="row-spread">
                  <div>
                    <p className="card-label">{mainCategory?.label ?? categoryMeta.label}</p>
                  </div>
                  <span className="pill neutral">
                    {subCategories.length}{" "}
                    {subCategories.length === 1 ? "sub-category" : "sub-categories"}
                  </span>
                </div>
                <div className="grid gap-3 sm:grid-cols-2">
                  {subCategories.map((sub) => {
                    const docId = subCategoryGridDocId(sub.id);
                    return (
                      <div
                        key={sub.id}
                        className="relative flex flex-col gap-2 rounded-xl border border-[var(--admin-border)] bg-white/90 p-3 pr-4"
                        title={sub.id}
                      >
                        <span className="font-semibold text-[var(--admin-text)]">{sub.label}</span>
                        <CategoryCardPriceField
                          categoryDocId={docId}
                          savedPrice={categoryPricesByDocId[docId] ?? null}
                          label="PKR"
                          onSaved={(id, price) =>
                            setCategoryPricesByDocId((prev) => ({ ...prev, [id]: price }))
                          }
                        />
                        <CategoryStylePictureUpload
                          categoryDocId={docId}
                          uploading={categoryImageUploadingId === docId}
                          disabled={false}
                          onUpload={handleCategoryUpload}
                          layout="inline"
                        />
                      </div>
                    );
                  })}
                </div>
              </>
            ) : (
              <p className="muted small">No sub-categories.</p>
            )}
          </article>
        ) : null}
      </section>

      {optionModalOpen ? (
        <div
          className="img-modal"
          role="dialog"
          aria-modal="true"
          aria-label="Add option"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget && !optionSaving) setOptionModalOpen(false);
          }}
        >
          <div className="opt-modal-panel">
            <div className="opt-modal-top">
              <div>
                <h3 className="uploader-title">
                  Add{" "}
                  {optionBucketKey === "space_designer" || optionBucketKey === "ceilings"
                    ? "Room"
                    : "Option"}
                </h3>
                <p className="muted small">
                  {optionBucketKey === "space_designer" || optionBucketKey === "ceilings"
                    ? "Paste an SVG icon and pick a color."
                    : "Recommended image size: 1200×665 (aspect 343:190)"}
                </p>
              </div>
              <button
                type="button"
                className="btn btn-outline"
                onClick={() => setOptionModalOpen(false)}
                disabled={optionSaving}
              >
                Close
              </button>
            </div>

            <div className="opt-form">
              {optionBucketKey === "space_designer" || optionBucketKey === "ceilings" ? (
                <div className="uploader-field">
                  <label className="uploader-label">Icon SVG + color</label>
                  <div className="opt-row">
                    <textarea
                      className="opt-textarea"
                      value={optionSvg}
                      onChange={(e) => setOptionSvg(e.target.value)}
                      placeholder={`Paste SVG markup here (e.g. <svg ...>...</svg>)`}
                      disabled={optionSaving}
                      rows={6}
                    />
                    <div className="space-color-column" ref={optionSpaceColorRef}>
                      <div className="space-color-trigger-row">
                        <span
                          className="space-color-preview"
                          style={{ background: hex8ToRgbaCss(optionColor) }}
                          aria-hidden
                        />
                        <button
                          type="button"
                          className="btn btn-accent"
                          onClick={() => setOptionSpaceColorOpen((o) => !o)}
                          disabled={optionSaving}
                          aria-expanded={optionSpaceColorOpen}
                          aria-controls="space-color-picker-add"
                        >
                          Select Color
                        </button>
                      </div>
                      {optionSpaceColorOpen ? (
                        <div id="space-color-picker-add" className="space-color-popover">
                          <SpaceDesignerColorPicker
                            color={optionColor}
                            setColor={setOptionColor}
                            disabled={optionSaving}
                          />
                        </div>
                      ) : null}
                    </div>
                  </div>
                </div>
              ) : (
                <div className="uploader-field">
                  <label className="uploader-label">Button image</label>
                  <label className="opt-drop">
                    {optionFileUrl ? (
                      <img className="opt-drop-img" src={optionFileUrl} alt="Selected" />
                    ) : (
                      <div className="opt-drop-plus" aria-hidden>
                        +
                      </div>
                    )}
                    <input
                      className="opt-drop-input"
                      type="file"
                      accept="image/*"
                      onChange={(e) => setOptionFile(e.target.files?.[0] ?? null)}
                      disabled={optionSaving}
                    />
                  </label>
                  <p className="muted small">Aspect: 343:190</p>
                </div>
              )}
              <div className="uploader-field">
                <label className="uploader-label">Name</label>
                <input
                  type="text"
                  value={optionName}
                  onChange={(e) => setOptionName(e.target.value)}
                  placeholder={
                    optionBucketKey === "space_designer" || optionBucketKey === "ceilings"
                      ? "e.g. Kitchen"
                      : "e.g. Option name"
                  }
                  disabled={optionSaving}
                />
              </div>
              <div className="row-inline">
                <button type="button" className="btn btn-accent" onClick={onAddOption} disabled={optionSaving}>
                  {optionSaving ? "Saving..." : "Add"}
                </button>
                <button
                  type="button"
                  className="btn btn-ghost"
                  onClick={() => setOptionModalOpen(false)}
                  disabled={optionSaving}
                >
                  Cancel
                </button>
              </div>
            </div>
          </div>
        </div>
      ) : null}

      {pendingRemoval ? (
        <div
          className="img-modal"
          role="dialog"
          aria-modal="true"
          aria-label="Confirm removal"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget) setPendingRemoval(null);
          }}
        >
          <div className="opt-modal-panel">
            <div className="opt-modal-top">
              <div>
                <h3 className="uploader-title">Remove item</h3>
                <p className="muted small">Are you sure you want to remove “{pendingRemoval.optionLabel}”?</p>
              </div>
              <button type="button" className="btn btn-outline" onClick={() => setPendingRemoval(null)}>
                Close
              </button>
            </div>
            <div className="opt-form">
              <div className="row-inline">
                <button
                  type="button"
                  className="btn btn-accent"
                  onClick={async () => {
                    const { bucketKey, optionId } = pendingRemoval;
                    setPendingRemoval(null);
                    await onRemoveOption({ bucketKey, optionId });
                  }}
                >
                  Yes, remove
                </button>
                <button type="button" className="btn btn-ghost" onClick={() => setPendingRemoval(null)}>
                  Cancel
                </button>
              </div>
            </div>
          </div>
        </div>
      ) : null}

      {editModalOpen ? (
        <div
          className="img-modal"
          role="dialog"
          aria-modal="true"
          aria-label="Edit option"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget && !editSaving) setEditModalOpen(false);
          }}
        >
          <div className="opt-modal-panel">
            <div className="opt-modal-top">
              <div>
                <h3 className="uploader-title">
                  Edit{" "}
                  {editBucketKey === "space_designer" || editBucketKey === "ceilings"
                    ? "Room"
                    : "Option"}
                </h3>
                <p className="muted small">
                  {editBucketKey === "space_designer" || editBucketKey === "ceilings"
                    ? "Paste an SVG icon and pick a color."
                    : "Recommended image size: 1200×665 (aspect 343:190)"}
                </p>
              </div>
              <button
                type="button"
                className="btn btn-outline"
                onClick={() => setEditModalOpen(false)}
                disabled={editSaving}
              >
                Close
              </button>
            </div>

            <div className="opt-form">
              {editBucketKey === "space_designer" || editBucketKey === "ceilings" ? (
                <div className="uploader-field">
                  <label className="uploader-label">Icon SVG + color</label>
                  <div className="opt-row">
                    <textarea
                      className="opt-textarea"
                      value={editSvg}
                      onChange={(e) => setEditSvg(e.target.value)}
                      placeholder={`Paste SVG markup here (e.g. <svg ...>...</svg>)`}
                      disabled={editSaving}
                      rows={6}
                    />
                    <div className="space-color-column" ref={editSpaceColorRef}>
                      <div className="space-color-trigger-row">
                        <span
                          className="space-color-preview"
                          style={{ background: hex8ToRgbaCss(editColor) }}
                          aria-hidden
                        />
                        <button
                          type="button"
                          className="btn btn-accent"
                          onClick={() => setEditSpaceColorOpen((o) => !o)}
                          disabled={editSaving}
                          aria-expanded={editSpaceColorOpen}
                          aria-controls="space-color-picker-edit"
                        >
                          Select Color
                        </button>
                      </div>
                      {editSpaceColorOpen ? (
                        <div id="space-color-picker-edit" className="space-color-popover">
                          <SpaceDesignerColorPicker
                            color={editColor}
                            setColor={setEditColor}
                            disabled={editSaving}
                          />
                        </div>
                      ) : null}
                    </div>
                  </div>
                </div>
              ) : (
                <div className="uploader-field">
                  <label className="uploader-label">Change image</label>
                  <label className="opt-drop">
                    {editFileUrl ? (
                      <img className="opt-drop-img" src={editFileUrl} alt="Selected" />
                    ) : (
                      <div className="opt-drop-plus" aria-hidden>
                        +
                      </div>
                    )}
                    <input
                      className="opt-drop-input"
                      type="file"
                      accept="image/*"
                      onChange={(e) => setEditFile(e.target.files?.[0] ?? null)}
                      disabled={editSaving}
                    />
                  </label>
                </div>
              )}

              <div className="uploader-field">
                <label className="uploader-label">Name</label>
                <input
                  type="text"
                  value={editName}
                  onChange={(e) => setEditName(e.target.value)}
                  disabled={editSaving}
                />
              </div>

              <div className="row-inline">
                <button type="button" className="btn btn-accent" onClick={onSaveEdit} disabled={editSaving}>
                  {editSaving ? "Saving..." : "Save"}
                </button>
                <button
                  type="button"
                  className="btn btn-ghost"
                  onClick={() => setEditModalOpen(false)}
                  disabled={editSaving}
                >
                  Cancel
                </button>
              </div>
            </div>
          </div>
        </div>
      ) : null}

    </div>
  );
}

export default HomeownerCategoryModulePage;
