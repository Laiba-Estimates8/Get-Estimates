import { useEffect, useMemo, useRef, useState } from "react";
import { useParams } from "react-router-dom";
import {
  addHomeownerSubCategoryOption,
  getHomeownerCategoriesAdminView,
  removeHomeownerSubCategoryOption,
  updateHomeownerSubCategoryOption,
  uploadAdminOptionImage,
  uploadProduct,
} from "../firebase/services";
import mainGateIconPng from "../../../../assets/images/home_owner_main_gate_icon.png";
import entranceDoorIconSvg from "../../../../assets/images/home_owner_entrance_door_icon.svg?raw";
import roomDoorIconSvg from "../../../../assets/images/home_owner_room_door_icon.svg?raw";
import slidingWindowIconSvg from "../../../../assets/images/SlidingWindowIcon.svg?raw";
import hingedWindowIconSvg from "../../../../assets/images/HingedWindowIcon.svg?raw";
import fixedWindowIconSvg from "../../../../assets/images/FixedWindowIcon.svg?raw";
import kitchenWardrobeIconSvg from "../../../../assets/images/home_owner_kitchen_wardrobe_icon.svg?raw";
import aluminumPanelIconSvg from "../../../../assets/images/home_owner_aluminium_panel_icon.svg?raw";
import wardrobePanelsIconSvg from "../../../../assets/images/home_owner_wardrobes_panels_icon.svg?raw";
import clothingWardrobeTintedIconSvg from "../../../../assets/images/home_owner_clothing_wardrobe_icon_tinted.svg?raw";
import italianElevationImg from "../../../../assets/images/front_elevation_italian.png";
import spanishElevationImg from "../../../../assets/images/front_elevation_spanish.png";
import victorianElevationImg from "../../../../assets/images/front_elevation_victorian.png";
import straightElevationImg from "../../../../assets/images/front_elevation_straight.png";

const CATEGORY_CONFIG = {
  doors_gate: { label: "Doors & Gate", scopeRoots: ["mainGate"] },
  windows: { label: "Windows", scopeRoots: ["windowEstimate"] },
  safety_grills: { label: "Safety Grills", scopeRoots: ["safetyGrills"] },
  wardrobe_panels: { label: "Wardrobe & Panels", scopeRoots: ["wardrobePanels"] },
  space_designer: { label: "Space Designer", scopeRoots: [] },
};

const SPACE_DESIGNER_ROOMS = [
  { id: "kitchen", label: "Kitchen", icon: "🍽" },
  { id: "living_room", label: "Living Room", icon: "🛋" },
  { id: "bedroom", label: "Bedroom", icon: "🛏" },
  { id: "home_office", label: "Home Office", icon: "🖥" },
  { id: "bathroom", label: "Bathroom", icon: "🛁" },
  { id: "dining_room", label: "Dining Room", icon: "📖" },
  { id: "study_room", label: "Study Room", icon: "📚" },
  { id: "restaurant", label: "Restaurant", icon: "🍴" },
  { id: "gaming_room", label: "Gaming Room", icon: "🎮" },
  { id: "office", label: "Office", icon: "💼" },
  { id: "attic", label: "Attic", icon: "🏠" },
  { id: "toilet", label: "Toilet", icon: "🚻" },
];

const WINDOW_MATERIALS = [
  { id: "aluminum", label: "Aluminum" },
  { id: "upvc", label: "uPVC" },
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

/** Shown in Tags chips; `window_type:{id}` is appended on upload only (see combinedTags). */
const WINDOW_TYPE_TAG_LABELS = {
  sliding_window: "Sliding",
  open_hinged_window: "Hinged",
  fixed_window: "Fixed",
};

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

function toggleKeyInList(list, key, setList) {
  if (list.includes(key)) {
    setList(list.filter((k) => k !== key));
  } else {
    setList([...list, key]);
  }
}

function toggleLabelInList(list, label, setList) {
  if (list.includes(label)) {
    setList(list.filter((l) => l !== label));
  } else {
    setList([...list, label]);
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
  v = v.replace(/[\/\s-]+/g, "_");
  return v;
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

async function compressImageFile(file, options = {}) {
  const maxBytes = Number(options.maxBytes ?? 1_200_000); // ~1.2MB
  const maxDim = Number(options.maxDim ?? 1600);
  const quality = Number(options.quality ?? 0.82);
  if (!(file instanceof File) || !file.type?.startsWith("image/")) return file;
  if (file.size <= maxBytes) return file;

  try {
    const bitmap = await createImageBitmap(file);
    const scale = Math.min(1, maxDim / Math.max(bitmap.width, bitmap.height));
    const w = Math.max(1, Math.round(bitmap.width * scale));
    const h = Math.max(1, Math.round(bitmap.height * scale));
    const canvas = document.createElement("canvas");
    canvas.width = w;
    canvas.height = h;
    const ctx = canvas.getContext("2d");
    if (!ctx) return file;
    ctx.drawImage(bitmap, 0, 0, w, h);
    bitmap.close?.();

    const blob = await new Promise((resolve) => {
      canvas.toBlob(
        (b) => resolve(b),
        "image/jpeg",
        Math.min(0.92, Math.max(0.6, quality)),
      );
    });
    if (!blob) return file;
    const nameBase = String(file.name || "image").replace(/\.[^.]+$/, "");
    return new File([blob], `${nameBase}.jpg`, { type: "image/jpeg" });
  } catch {
    return file;
  }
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
  const mainCategoryId = normalizeRouteId(params.categoryId);
  const categoryMeta = CATEGORY_CONFIG[mainCategoryId] ?? null;

  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");
  const [data, setData] = useState(null);
  const [activeSubCategoryId, setActiveSubCategoryId] = useState("");
  const [activeFrontElevationId, setActiveFrontElevationId] = useState("");
  const [activeStyleId, setActiveStyleId] = useState("");
  const [windowMaterials, setWindowMaterials] = useState(() => []);
  const [windowGlazing, setWindowGlazing] = useState(() => []);
  const [windowGeorgianBar, setWindowGeorgianBar] = useState("");
  const [windowGlassTypes, setWindowGlassTypes] = useState(() => []);
  const [windowPanelCount, setWindowPanelCount] = useState(0);
  const [aluPanelCount, setAluPanelCount] = useState(0);
  const [aluHandleProfiles, setAluHandleProfiles] = useState(() => []);
  const [aluGlassTypes, setAluGlassTypes] = useState(() => []);
  const [activeSpaceRoomId, setActiveSpaceRoomId] = useState("");

  const [productFiles, setProductFiles] = useState([]);
  const [productImageUrls, setProductImageUrls] = useState(() => []);
  const [productImageUrlInput, setProductImageUrlInput] = useState("");
  const [primaryImageIndex, setPrimaryImageIndex] = useState(0);
  const [previewIndex, setPreviewIndex] = useState(-1);
  const [previewZoom, setPreviewZoom] = useState(1);
  const [productTitle, setProductTitle] = useState("");
  const [productPrice, setProductPrice] = useState("");
  const [productExtraTags, setProductExtraTags] = useState([]);
  const [productExtraTagInput, setProductExtraTagInput] = useState("");
  const [uploading, setUploading] = useState(false);
  const editorRef = useRef(null);
  const previewStageRef = useRef(null);
  const previewViewportRef = useRef(null);
  const [optionModalOpen, setOptionModalOpen] = useState(false);
  const [optionBucketKey, setOptionBucketKey] = useState("");
  const [optionName, setOptionName] = useState("");
  const [optionFile, setOptionFile] = useState(null);
  const [optionSvg, setOptionSvg] = useState("");
  const [optionColor, setOptionColor] = useState("#3a7057ff");
  const [optionSaving, setOptionSaving] = useState(false);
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

  const productFileUrls = useMemo(() => {
    return productFiles.map((file) => ({
      file,
      url: URL.createObjectURL(file),
    }));
  }, [productFiles]);

  const allImageThumbs = useMemo(() => {
    const fromFiles = productFileUrls.map(({ file, url }) => ({ kind: "file", file, url }));
    const fromLinks = (Array.isArray(productImageUrls) ? productImageUrls : [])
      .filter(Boolean)
      .map((url) => ({ kind: "url", url }));
    return [...fromFiles, ...fromLinks];
  }, [productFileUrls, productImageUrls]);

  useEffect(() => {
    return () => {
      productFileUrls.forEach((item) => URL.revokeObjectURL(item.url));
    };
  }, [productFileUrls]);

  function addImageUrl() {
    const raw = String(productImageUrlInput ?? "").trim();
    if (!raw) return;
    setProductImageUrls((prev) => [...new Set([...(Array.isArray(prev) ? prev : []), raw])]);
    setProductImageUrlInput("");
  }

  function removeImageUrl(url) {
    const raw = String(url ?? "").trim();
    if (!raw) return;
    setProductImageUrls((prev) => (Array.isArray(prev) ? prev.filter((u) => u !== raw) : []));
  }

  async function load() {
    try {
      setLoading(true);
      setError("");
      const view = await getHomeownerCategoriesAdminView();
      setData(view);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to load category");
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load();
  }, []);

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
    setMessage("");
    setError("");
    setActiveSubCategoryId("");
    setActiveFrontElevationId("");
    setActiveStyleId("");
    setWindowMaterials([]);
    setWindowGlazing([]);
    setWindowGeorgianBar("");
    setWindowGlassTypes([]);
    setWindowPanelCount(0);
    setAluPanelCount(0);
    setAluHandleProfiles([]);
    setAluGlassTypes([]);
    setActiveSpaceRoomId("");
    setProductFiles([]);
    setPrimaryImageIndex(0);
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
    if (editorRef.current) {
      editorRef.current.innerHTML = "";
    }
  }, [mainCategoryId]);
  useEffect(() => {
    if (!productFiles.length) {
      setPrimaryImageIndex(0);
      setPreviewIndex(-1);
      return;
    }
    setPrimaryImageIndex((current) => Math.min(current, allImageThumbs.length - 1));
    setPreviewIndex((current) => (current === -1 ? -1 : Math.min(current, allImageThumbs.length - 1)));
  }, [allImageThumbs]);

  const mainCategory = useMemo(() => {
    const list = data?.mainCategories ?? [];
    return list.find((c) => c.id === mainCategoryId) ?? null;
  }, [data, mainCategoryId]);

  const subCategories = useMemo(() => {
    const map = data?.subCategoriesByMain ?? {};
    return map[mainCategoryId] ?? [];
  }, [data, mainCategoryId]);

  const doorsGateButtons = useMemo(() => {
    if (mainCategoryId !== "doors_gate") return [];
    const byId = new Map(subCategories.map((s) => [s.id, s]));
    return [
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
  }, [mainCategoryId, subCategories]);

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
    return [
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
  }, [mainCategoryId, subCategories]);

  const frontElevations = useMemo(() => {
    const raw = data?.subCategoriesByMain?.safety_grills_front_elevation ?? [];
    const imgById = {
      front_italian: italianElevationImg,
      front_spanish: spanishElevationImg,
      front_victorian: victorianElevationImg,
      front_straight: straightElevationImg,
    };
    return raw.map((item) => ({
      id: item.id,
      label: item.label,
      image: item.imageUrl ?? imgById[item.id] ?? null,
      storagePath: item.storagePath ?? "",
    }));
  }, [data]);

  const mainGateStyles = useMemo(() => {
    const raw = data?.subCategoriesByMain?.safety_grills_styles ?? [];
    return raw.map((item) => ({
      id: item.id,
      label: item.label,
      imageUrl: item.imageUrl ?? "",
      storagePath: item.storagePath ?? "",
    }));
  }, [data]);

  const wardrobeStyles = useMemo(() => {
    // Homeowner app reuses the Safety Grills Style screen for Wardrobe flows,
    // so wardrobe styles must come from `safety_grills_styles`.
    const raw = data?.subCategoriesByMain?.safety_grills_styles ?? [];
    return raw.map((item) => ({
      id: item.id,
      label: item.label,
      imageUrl: item.imageUrl ?? "",
      storagePath: item.storagePath ?? "",
    }));
  }, [data]);

  const activeFrontElevation = useMemo(() => {
    if (!activeFrontElevationId) return null;
    return frontElevations.find((e) => e.id === activeFrontElevationId) ?? null;
  }, [activeFrontElevationId, frontElevations]);

  const styleOptions = useMemo(() => {
    return mainCategoryId === "wardrobe_panels" ? wardrobeStyles : mainGateStyles;
  }, [mainCategoryId, mainGateStyles, wardrobeStyles]);

  const activeStyle = useMemo(() => {
    if (!activeStyleId) return null;
    return styleOptions.find((s) => s.id === activeStyleId) ?? null;
  }, [activeStyleId, styleOptions]);

  async function onAddOption() {
    try {
      setOptionSaving(true);
      setError("");
      setMessage("");
      const bucket = optionBucketKey;
      const name = optionName.trim();
      if (!bucket) throw new Error("Missing option scope.");
      if (!name) throw new Error("Please enter a name.");
      const isSpace = bucket === "space_designer";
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
      setError(err instanceof Error ? err.message : "Failed to add option");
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
      if (activeFrontElevationId === optionId) setActiveFrontElevationId("");
      if (activeStyleId === optionId) setActiveStyleId("");
      await load();
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to remove option");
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
      const isSpace = editBucketKey === "space_designer";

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
      setError(err instanceof Error ? err.message : "Failed to update option");
    } finally {
      setEditSaving(false);
    }
  }

  const activeSubCategory = useMemo(() => {
    if (!activeSubCategoryId) return null;
    return subCategories.find((s) => s.id === activeSubCategoryId) ?? null;
  }, [activeSubCategoryId, subCategories]);

  const spaceDesignerButtons = useMemo(() => {
    const raw = data?.subCategoriesByMain?.space_designer ?? [];
    const byId = new Map(
      raw.filter((item) => item?.id).map((item) => [item.id, item])
    );
    const defaultIds = new Set(SPACE_DESIGNER_ROOMS.map((r) => r.id));

    // Always show the full default room list; overlay labels / images / SVG / color from Firestore.
    const merged = SPACE_DESIGNER_ROOMS.map((room) => {
      const fromDb = byId.get(room.id);
      return {
        id: room.id,
        label: fromDb?.label ?? room.label,
        icon: room.icon,
        imageUrl: fromDb?.imageUrl ?? "",
        iconSvg: fromDb?.iconSvg ?? "",
        iconColor: fromDb?.iconColor ?? "",
      };
    });

    // Admin-added rooms not in the default list (skip bucket id "space_designer").
    raw.forEach((item) => {
      const id = item?.id;
      if (!id || id === "space_designer" || defaultIds.has(id)) return;
      merged.push({
        id,
        label: item.label ?? id,
        icon: "🏷",
        imageUrl: item.imageUrl ?? "",
        iconSvg: item.iconSvg ?? "",
        iconColor: item.iconColor ?? "",
      });
    });

    return merged;
  }, [data]);

  const activeSpaceRoom = useMemo(() => {
    if (!activeSpaceRoomId) return null;
    return spaceDesignerButtons.find((r) => r.id === activeSpaceRoomId) ?? null;
  }, [activeSpaceRoomId, spaceDesignerButtons]);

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
      }
      WINDOW_GLASS_TYPES.filter((g) => windowGlassTypes.includes(g.id)).forEach((g) =>
        tags.push(g.label),
      );
      if (windowPanelCount >= 1) {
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
    if (mainCategoryId === "space_designer" && activeSpaceRoom?.label) {
      tags.push(activeSpaceRoom.label);
    }
    if (activeFrontElevation?.label) tags.push(activeFrontElevation.label);
    if (activeStyle?.label) tags.push(activeStyle.label);
    return [...new Set(tags)].filter(Boolean);
  }, [
    activeFrontElevation?.label,
    activeStyle?.label,
    activeSubCategory,
    categoryMeta?.label,
    mainCategoryId,
    activeSpaceRoom?.label,
    windowMaterials,
    windowGlazing,
    windowGeorgianBar,
    windowGlassTypes,
    windowPanelCount,
    activeSubCategoryId,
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
      all.push("wardrobe_subcat:aluminum_panel");
      all.push("aluminum");
      aluHandleProfiles.forEach((id) => all.push(`alu_handle:${id}`));
      aluGlassTypes.forEach((id) => all.push(`alu_glass_type:${id}`));
    }
    return [...new Set(all.map((t) => String(t ?? "").trim()).filter(Boolean))];
  }, [
    derivedTags,
    productExtraTags,
    mainCategoryId,
    activeSubCategory?.id,
    activeSubCategoryId,
    aluHandleProfiles,
    aluGlassTypes,
  ]);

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

  function runEditorCommand(command, value = null) {
    // eslint-disable-next-line deprecation/deprecation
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
    const needsElevationAndStyle =
      mainCategoryId === "safety_grills" ||
      (mainCategoryId === "doors_gate" && activeSubCategoryId !== "room_door");
    const needsWardrobeStyle =
      mainCategoryId === "wardrobe_panels" &&
      (activeSubCategoryId === "kitchen_wardrobe" || activeSubCategoryId === "clothing_wardrobe");

    if (mainCategoryId !== "safety_grills" && mainCategoryId !== "space_designer") {
      if (!activeSubCategoryId) {
        setError("Please select a sub category first.");
        return;
      }
    }
    if (mainCategoryId === "space_designer" && !activeSpaceRoom) {
      setError("Please select a room first.");
      return;
    }

    if (needsElevationAndStyle && (!activeFrontElevation || !activeStyle)) {
      setError("Please select a front elevation and a style first.");
      return;
    }
    if (needsWardrobeStyle && !activeStyle) {
      setError("Please select a style first.");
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
      if (!windowGlassTypes.length) {
        setError("Select at least one glass type.");
        return;
      }
      if (windowPanelCount < 1) {
        setError("Set the number of panels to at least 1.");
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
    if (!productFiles.length && !productImageUrls.length) {
      setError("Please choose at least one product image or paste an image link.");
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

    try {
      setUploading(true);
      setError("");
      setMessage("");
      setMessage("Optimizing images...");
      const preparedFiles = await Promise.all(productFiles.map((f) => compressImageFile(f)));
      setMessage("");
      await uploadProduct(preparedFiles, {
        title: productTitle.trim(),
        price: priceNumber,
        tags: combinedTags,
        descriptionHtml: getEditorHtml(),
        descriptionText: getEditorText(),
        primaryImageIndex,
        categoryId: mainCategoryId,
        categoryLabel: categoryMeta?.label ?? "",
        subCategoryId: mainCategoryId === "space_designer" ? activeSpaceRoom?.id ?? "" : activeSubCategoryId,
        subCategoryLabel:
          mainCategoryId === "space_designer" ? activeSpaceRoom?.label ?? "" : activeSubCategory?.label ?? "",
        frontElevationId: activeFrontElevation?.id ?? "",
        frontElevationLabel: activeFrontElevation?.label ?? "",
        styleId: activeStyle?.id ?? "",
        styleLabel: activeStyle?.label ?? "",
        materialId:
          mainCategoryId === "windows"
            ? [...windowMaterials].sort().join(",")
            : mainCategoryId === "wardrobe_panels" && activeSubCategoryId === "aluminum_panel"
              ? "aluminum"
              : "",
        externalImageUrls: productImageUrls,
      });
      setMessage("Product uploaded.");
      setProductFiles([]);
      setProductImageUrls([]);
      setPrimaryImageIndex(0);
      setProductTitle("");
      setProductPrice("");
      setProductExtraTags([]);
      setProductExtraTagInput("");
      if (mainCategoryId === "windows") {
        setWindowMaterials([]);
        setWindowGlazing([]);
        setWindowGeorgianBar("");
        setWindowFrameWidths([]);
        setWindowFrameColors([]);
        setWindowGlassTypes([]);
        setWindowGlassThicknesses([]);
        setWindowGlassColors([]);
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
      setError(err instanceof Error ? err.message : "Failed to upload product");
    } finally {
      setUploading(false);
    }
  }

  function closePreview() {
    setPreviewIndex(-1);
    setPreviewZoom(1);
  }

  function showPrev() {
    setPreviewIndex((current) => {
      if (current <= 0) return current;
      return current - 1;
    });
    setPreviewZoom(1);
  }

  function showNext() {
    setPreviewIndex((current) => {
      if (current === -1) return current;
      if (current >= allImageThumbs.length - 1) return current;
      return current + 1;
    });
    setPreviewZoom(1);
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
  }, [previewIndex, allImageThumbs.length]);

  useEffect(() => {
    if (mainCategoryId !== "windows") return;
    if (!windowGlazing.includes("double")) {
      setWindowGeorgianBar("");
    }
  }, [mainCategoryId, windowGlazing]);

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
          <p className="muted">Manage sub-categories for this homeowner category.</p>
        </div>
        <button className="btn btn-outline" type="button" onClick={load} disabled={loading}>
          Refresh
        </button>
      </header>

      <section className="card">
        {loading ? <p>Loading...</p> : null}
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
                            ? "border-transparent bg-[rgba(30,111,159,0.14)] text-[var(--admin-text)]"
                            : "border-[var(--admin-border)] bg-white text-[var(--admin-text)] hover:bg-[rgba(30,111,159,0.08)]",
                        ].join(" ")}
                        type="button"
                        key={item.id}
                        onClick={() => {
                          setActiveSubCategoryId(item.id);
                          setActiveFrontElevationId("");
                          setActiveStyleId("");
                        }}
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
                    {activeSubCategoryId !== "room_door" ? (
                      <>
                    <div className="row-spread">
                      <div>
                        <h3 className="gate-style-title">Front Elevation Styles</h3>
                        <p className="muted">Select a style to manage or review.</p>
                      </div>
                      <div className="row-inline">
                        <button
                          type="button"
                          className="btn btn-ghost"
                          onClick={() => openAddModal("safety_grills_front_elevation")}
                          title="Add front elevation"
                        >
                          +
                        </button>
                        <button
                          type="button"
                          className={removeBucketKey === "safety_grills_front_elevation" ? "btn btn-outline" : "btn btn-ghost"}
                          onClick={() =>
                            setRemoveBucketKey((current) => {
                              const next =
                                current === "safety_grills_front_elevation" ? "" : "safety_grills_front_elevation";
                              if (!next) setPendingRemoval(null);
                              return next;
                            })
                          }
                          title="Remove front elevation"
                        >
                          −
                        </button>
                      </div>
                    </div>

                        <div className="elevation-grid">
                          {frontElevations.map((item) => (
                            <div className="opt-wrap" key={item.id}>
                              <button
                                className={
                                  removeBucketKey === "safety_grills_front_elevation" &&
                                  pendingRemoval?.bucketKey === "safety_grills_front_elevation" &&
                                  pendingRemoval?.optionId === item.id
                                    ? "elevation-btn elevation-remove-pick"
                                    : item.id === activeFrontElevationId
                                      ? "elevation-btn elevation-active"
                                      : "elevation-btn"
                                }
                                type="button"
                                onClick={() => {
                                  if (removeBucketKey === "safety_grills_front_elevation") {
                                    setPendingRemoval({
                                      bucketKey: "safety_grills_front_elevation",
                                      optionId: item.id,
                                      optionLabel: item.label,
                                    });
                                    return;
                                  }
                                  setActiveFrontElevationId(item.id);
                                  setActiveStyleId("");
                                }}
                                aria-pressed={item.id === activeFrontElevationId}
                              >
                                {item.image ? (
                                  <img className="elevation-img" src={item.image} alt={item.label} />
                                ) : (
                                  <div className="elevation-img elevation-img-fallback" aria-hidden />
                                )}
                                <span className="elevation-label">{item.label}</span>
                              </button>
                              {removeBucketKey === "" ? (
                                <button
                                  type="button"
                                  className="opt-edit"
                                  title="Edit"
                                  onClick={() =>
                                    openEditModal({
                                      bucketKey: "safety_grills_front_elevation",
                                      optionId: item.id,
                                      optionLabel: item.label,
                                    })
                                  }
                                >
                                  <span className="opt-edit-glyph" aria-hidden>✎</span>
                                </button>
                              ) : null}
                            </div>
                          ))}
                        </div>
                      </>
                    ) : null}

                    {activeSubCategoryId === "room_door" || activeFrontElevation ? (
                      <div className="gate-style-section">
                        <div className="row-spread">
                          <div>
                            <h3 className="gate-style-title">Style</h3>
                            <p className="muted">Choose your Style</p>
                          </div>
                          <div className="row-inline">
                            <button
                              type="button"
                              className="btn btn-ghost"
                              onClick={() => openAddModal("safety_grills_styles")}
                              title="Add style"
                            >
                              +
                            </button>
                            <button
                              type="button"
                              className={removeBucketKey === "safety_grills_styles" ? "btn btn-outline" : "btn btn-ghost"}
                              onClick={() =>
                                setRemoveBucketKey((current) => {
                                  const next = current === "safety_grills_styles" ? "" : "safety_grills_styles";
                                  if (!next) setPendingRemoval(null);
                                  return next;
                                })
                              }
                              title="Remove style"
                            >
                              −
                            </button>
                          </div>
                        </div>

                        <div className="gate-style-grid">
                          {mainGateStyles.map((style) => (
                            <div className="opt-wrap" key={style.id}>
                              <button
                                className={
                                  removeBucketKey === "safety_grills_styles" &&
                                  pendingRemoval?.bucketKey === "safety_grills_styles" &&
                                  pendingRemoval?.optionId === style.id
                                    ? "gate-style-btn gate-style-remove-pick"
                                    : style.id === activeStyleId
                                      ? "gate-style-btn gate-style-active"
                                      : "gate-style-btn"
                                }
                                type="button"
                                onClick={() => {
                                  if (removeBucketKey === "safety_grills_styles") {
                                    setPendingRemoval({
                                      bucketKey: "safety_grills_styles",
                                      optionId: style.id,
                                      optionLabel: style.label,
                                    });
                                    return;
                                  }
                                  setActiveStyleId(style.id);
                                }}
                                aria-pressed={style.id === activeStyleId}
                              >
                                <img
                                  className="gate-style-img"
                                  src={style.imageUrl || italianElevationImg}
                                  alt={style.label}
                                />
                                <span className="gate-style-label">{style.label}</span>
                              </button>
                              {removeBucketKey === "" ? (
                                <button
                                  type="button"
                                  className="opt-edit"
                                  title="Edit"
                                  onClick={() =>
                                    openEditModal({
                                      bucketKey: "safety_grills_styles",
                                      optionId: style.id,
                                      optionLabel: style.label,
                                    })
                                  }
                                >
                                  <span className="opt-edit-glyph" aria-hidden>✎</span>
                                </button>
                              ) : null}
                            </div>
                          ))}
                        </div>

                      {activeStyle ? (
                          <section className="uploader-card">
                            <div className="row-spread">
                              <div>
                                <h3 className="uploader-title">Upload product</h3>
                                <p className="muted small">
                                  {[
                                    activeSubCategory?.label,
                                    activeSubCategoryId !== "room_door"
                                      ? activeFrontElevation?.label
                                      : null,
                                    activeStyle?.label,
                                  ]
                                    .filter(Boolean)
                                    .join(" · ")}
                                </p>
                              </div>
                              <button
                                className="btn btn-accent"
                                type="button"
                                onClick={onUploadProduct}
                                disabled={uploading}
                              >
                                {uploading ? "Uploading..." : "Upload"}
                              </button>
                            </div>

                            <div className="uploader-grid">
                              <div className="uploader-field uploader-span-2">
                                <label className="uploader-label">Product images</label>
                                <div className="photo-upload">
                                  <div className="photo-gallery-strip">
                                    <div className="photo-main">
                                      <label className="photo-plus" htmlFor="product-images-doors-gate">
                                        <span className="photo-plus-icon">＋</span>
                                        <span className="photo-plus-text">Add photos</span>
                                      </label>
                                      <input
                                        id="product-images-doors-gate"
                                        className="photo-input"
                                        type="file"
                                        accept="image/*"
                                        multiple
                                        onChange={(e) => {
                                          const files = Array.from(e.target.files ?? []);
                                          if (!files.length) return;
                                          setProductFiles((current) => [...current, ...files]);
                                        }}
                                      />
                                    </div>
                                    <div className="photo-thumbs">
                                      {allImageThumbs.map((item, idx) => (
                                        <button
                                          key={`${item.kind}-${item.url}-${idx}`}
                                          type="button"
                                          className={idx === primaryImageIndex ? "thumb active" : "thumb"}
                                          onClick={() => {
                                            setPreviewZoom(1);
                                            setPreviewIndex(idx);
                                          }}
                                          title="Preview"
                                        >
                                          <img src={item.url} alt={`Preview ${idx + 1}`} />
                                        </button>
                                      ))}
                                    </div>
                                  </div>
                                  <div className="photo-link-section">
                                    <div className="photo-link-heading">Or paste image link</div>
                                    <div className="tag-row">
                                      <input
                                        type="url"
                                        value={productImageUrlInput}
                                        onChange={(e) => setProductImageUrlInput(e.target.value)}
                                        placeholder="https://..."
                                        onKeyDown={(e) => {
                                          if (e.key === "Enter") {
                                            e.preventDefault();
                                            addImageUrl();
                                          }
                                        }}
                                      />
                                      <button type="button" className="btn btn-outline" onClick={addImageUrl} disabled={uploading}>
                                        Add link
                                      </button>
                                    </div>
                                    {productImageUrls.length ? (
                                      <div className="chip-row" aria-label="Image links">
                                        {productImageUrls.map((u) => (
                                          <span className="chip chip-custom" key={u}>
                                            {u.length > 36 ? `${u.slice(0, 36)}…` : u}
                                            <button type="button" className="chip-remove" onClick={() => removeImageUrl(u)} aria-label="Remove image link">
                                              ×
                                            </button>
                                          </span>
                                        ))}
                                      </div>
                                    ) : null}
                                  </div>
                                </div>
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

                            {previewIndex !== -1 && allImageThumbs[previewIndex] ? (
                              <div
                                className="img-modal"
                                role="dialog"
                                aria-modal="true"
                                aria-label="Image preview"
                                onMouseDown={(e) => {
                                  if (e.target === e.currentTarget) closePreview();
                                }}
                              >
                                <div className="img-modal-panel">
                                  <div className="img-modal-top">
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
                                        disabled={previewIndex >= allImageThumbs.length - 1}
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
                                    <button
                                      type="button"
                                      className="btn btn-ghost"
                                      onClick={() => {
                                        setPrimaryImageIndex(previewIndex);
                                        closePreview();
                                      }}
                                    >
                                      Set primary
                                    </button>
                                    <button type="button" className="btn btn-outline" onClick={closePreview}>
                                      Close
                                    </button>
                                  </div>
                                  <div
                                    className="img-modal-stage"
                                    ref={previewStageRef}
                                  >
                                    <div className="img-modal-viewport" ref={previewViewportRef}>
                                      <img
                                        className="img-modal-img"
                                        src={allImageThumbs[previewIndex].url}
                                        alt="Full preview"
                                        style={{ transform: `scale(${previewZoom})` }}
                                      />
                                    </div>
                                  </div>
                                </div>
                              </div>
                            ) : null}
                          </section>
                        ) : null}
                      </div>
                    ) : null}
                    </div>
                ) : null}
              </>
            ) : mainCategoryId === "safety_grills" ? (
              <>
                <div className="elevation-section">
                        <div className="row-spread">
                          <div>
                            <h3 className="gate-style-title">Front Elevation Styles</h3>
                            <p className="muted">Select a style to manage or review.</p>
                          </div>
                          <div className="row-inline">
                            <button
                              type="button"
                              className="btn btn-ghost"
                              onClick={() => openAddModal("safety_grills_front_elevation")}
                              title="Add front elevation"
                            >
                              +
                            </button>
                            <button
                              type="button"
                              className={removeBucketKey === "safety_grills_front_elevation" ? "btn btn-outline" : "btn btn-ghost"}
                              onClick={() =>
                                setRemoveBucketKey((current) => {
                                  const next =
                                    current === "safety_grills_front_elevation"
                                      ? ""
                                      : "safety_grills_front_elevation";
                                  if (!next) setPendingRemoval(null);
                                  return next;
                                })
                              }
                              title="Remove front elevation"
                            >
                              −
                            </button>
                          </div>
                        </div>

                  <div className="elevation-grid">
                    {frontElevations.map((item) => (
                      <div className="opt-wrap" key={item.id}>
                        <button
                          className={
                            removeBucketKey === "safety_grills_front_elevation" &&
                            pendingRemoval?.bucketKey === "safety_grills_front_elevation" &&
                            pendingRemoval?.optionId === item.id
                              ? "elevation-btn elevation-remove-pick"
                              : item.id === activeFrontElevationId
                                ? "elevation-btn elevation-active"
                                : "elevation-btn"
                          }
                          type="button"
                          onClick={() => {
                            if (removeBucketKey === "safety_grills_front_elevation") {
                              setPendingRemoval({
                                bucketKey: "safety_grills_front_elevation",
                                optionId: item.id,
                                optionLabel: item.label,
                              });
                              return;
                            }
                            setActiveFrontElevationId(item.id);
                            setActiveStyleId("");
                          }}
                          aria-pressed={item.id === activeFrontElevationId}
                        >
                          {item.image ? (
                            <img className="elevation-img" src={item.image} alt={item.label} />
                          ) : (
                            <div className="elevation-img elevation-img-fallback" aria-hidden />
                          )}
                          <span className="elevation-label">{item.label}</span>
                        </button>
                        {removeBucketKey === "" ? (
                          <button
                            type="button"
                            className="opt-edit"
                            title="Edit"
                            onClick={() =>
                              openEditModal({
                                bucketKey: "safety_grills_front_elevation",
                                optionId: item.id,
                                optionLabel: item.label,
                              })
                            }
                          >
                            <span className="opt-edit-glyph" aria-hidden>✎</span>
                          </button>
                        ) : null}
                      </div>
                    ))}
                  </div>

                  {activeFrontElevation ? (
                    <div className="gate-style-section">
                      <div className="row-spread">
                        <div>
                          <h3 className="gate-style-title">Safety Grill Style</h3>
                          <p className="muted">Choose your style</p>
                        </div>
                        <div className="row-inline">
                          <button
                            type="button"
                            className="btn btn-ghost"
                            onClick={() => openAddModal("safety_grills_styles")}
                            title="Add style"
                          >
                            +
                          </button>
                          <button
                            type="button"
                            className={removeBucketKey === "safety_grills_styles" ? "btn btn-outline" : "btn btn-ghost"}
                            onClick={() =>
                              setRemoveBucketKey((current) => {
                                const next = current === "safety_grills_styles" ? "" : "safety_grills_styles";
                                if (!next) setPendingRemoval(null);
                                return next;
                              })
                            }
                            title="Remove style"
                          >
                            −
                          </button>
                        </div>
                      </div>

                      <div className="gate-style-grid">
                        {mainGateStyles.map((style) => (
                          <div className="opt-wrap" key={style.id}>
                            <button
                              className={
                                removeBucketKey === "safety_grills_styles" &&
                                pendingRemoval?.bucketKey === "safety_grills_styles" &&
                                pendingRemoval?.optionId === style.id
                                  ? "gate-style-btn gate-style-remove-pick"
                                  : style.id === activeStyleId
                                    ? "gate-style-btn gate-style-active"
                                    : "gate-style-btn"
                              }
                              type="button"
                              onClick={() => {
                                if (removeBucketKey === "safety_grills_styles") {
                                  setPendingRemoval({
                                    bucketKey: "safety_grills_styles",
                                    optionId: style.id,
                                    optionLabel: style.label,
                                  });
                                  return;
                                }
                                setActiveStyleId(style.id);
                              }}
                              aria-pressed={style.id === activeStyleId}
                            >
                              <img
                                className="gate-style-img"
                                src={style.imageUrl || italianElevationImg}
                                alt={style.label}
                              />
                              <span className="gate-style-label">{style.label}</span>
                            </button>
                            {removeBucketKey === "" ? (
                              <button
                                type="button"
                                className="opt-edit"
                                title="Edit"
                                onClick={() =>
                                  openEditModal({
                                    bucketKey: "safety_grills_styles",
                                    optionId: style.id,
                                    optionLabel: style.label,
                                  })
                                }
                              >
                                <span className="opt-edit-glyph" aria-hidden>✎</span>
                              </button>
                            ) : null}
                          </div>
                        ))}
                      </div>

                      {activeStyle ? (
                        <section className="uploader-card">
                          <div className="row-spread">
                            <div>
                              <h3 className="uploader-title">Upload product</h3>
                              <p className="muted small">
                                {[activeFrontElevation?.label, activeStyle?.label]
                                  .filter(Boolean)
                                  .join(" · ")}
                              </p>
                            </div>
                            <button
                              className="btn btn-accent"
                              type="button"
                              onClick={onUploadProduct}
                              disabled={uploading}
                            >
                              {uploading ? "Uploading..." : "Upload"}
                            </button>
                          </div>

                          <div className="uploader-grid">
                            <div className="uploader-field uploader-span-2">
                              <label className="uploader-label">Product images</label>
                              <div className="photo-upload">
                                <div className="photo-gallery-strip">
                                  <div className="photo-main">
                                    <label className="photo-plus" htmlFor="product-images-safety-grills">
                                      <span className="photo-plus-icon">＋</span>
                                      <span className="photo-plus-text">Add photos</span>
                                    </label>
                                    <input
                                      id="product-images-safety-grills"
                                      className="photo-input"
                                      type="file"
                                      accept="image/*"
                                      multiple
                                      onChange={(e) => {
                                        const files = Array.from(e.target.files ?? []);
                                        if (!files.length) return;
                                        setProductFiles((current) => [...current, ...files]);
                                      }}
                                    />
                                  </div>
                                  <div className="photo-thumbs">
                                    {allImageThumbs.map((item, idx) => (
                                      <button
                                        key={`${item.kind}-${item.url}-${idx}`}
                                        type="button"
                                        className={idx === primaryImageIndex ? "thumb active" : "thumb"}
                                        onClick={() => {
                                          setPreviewZoom(1);
                                          setPreviewIndex(idx);
                                        }}
                                        title="Preview"
                                      >
                                        <img src={item.url} alt={`Preview ${idx + 1}`} />
                                      </button>
                                    ))}
                                  </div>
                                </div>
                                <div className="photo-link-section">
                                  <div className="photo-link-heading">Or paste image link</div>
                                  <div className="tag-row">
                                    <input
                                      type="url"
                                      value={productImageUrlInput}
                                      onChange={(e) => setProductImageUrlInput(e.target.value)}
                                      placeholder="https://..."
                                      onKeyDown={(e) => {
                                        if (e.key === "Enter") {
                                          e.preventDefault();
                                          addImageUrl();
                                        }
                                      }}
                                    />
                                    <button
                                      type="button"
                                      className="btn btn-outline"
                                      onClick={addImageUrl}
                                      disabled={uploading}
                                    >
                                      Add link
                                    </button>
                                  </div>
                                  {productImageUrls.length ? (
                                    <div className="chip-row" aria-label="Image links">
                                      {productImageUrls.map((u) => (
                                        <span className="chip chip-custom" key={u}>
                                          {u.length > 36 ? `${u.slice(0, 36)}…` : u}
                                          <button
                                            type="button"
                                            className="chip-remove"
                                            onClick={() => removeImageUrl(u)}
                                            aria-label="Remove image link"
                                          >
                                            ×
                                          </button>
                                        </span>
                                      ))}
                                    </div>
                                  ) : null}
                                </div>
                              </div>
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
                                placeholder="e.g. Premium safety grill design"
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

                          {previewIndex !== -1 && allImageThumbs[previewIndex] ? (
                            <div
                              className="img-modal"
                              role="dialog"
                              aria-modal="true"
                              aria-label="Image preview"
                              onMouseDown={(e) => {
                                if (e.target === e.currentTarget) closePreview();
                              }}
                            >
                              <div className="img-modal-panel">
                                <div className="img-modal-top">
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
                                      disabled={previewIndex >= allImageThumbs.length - 1}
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
                                    <span className="muted small mono">
                                      {Math.round(previewZoom * 100)}%
                                    </span>
                                    <button
                                      type="button"
                                      className="btn btn-ghost"
                                      onClick={() => setPreviewZoom((z) => Math.min(4, z + 0.25))}
                                      disabled={previewZoom >= 4}
                                    >
                                      +
                                    </button>
                                  </div>
                                  <button
                                    type="button"
                                    className="btn btn-ghost"
                                    onClick={() => {
                                      setPrimaryImageIndex(previewIndex);
                                      closePreview();
                                    }}
                                  >
                                    Set primary
                                  </button>
                                  <button type="button" className="btn btn-outline" onClick={closePreview}>
                                    Close
                                  </button>
                                </div>
                                <div className="img-modal-stage" ref={previewStageRef}>
                                  <div className="img-modal-viewport" ref={previewViewportRef}>
                                    <img
                                      className="img-modal-img"
                                        src={allImageThumbs[previewIndex].url}
                                      alt="Full preview"
                                      style={{ transform: `scale(${previewZoom})` }}
                                    />
                                  </div>
                                </div>
                              </div>
                            </div>
                          ) : null}
                        </section>
                      ) : null}
                    </div>
                  ) : null}
                </div>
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
                            ? "border-transparent bg-[rgba(30,111,159,0.14)] text-[var(--admin-text)]"
                            : "border-[var(--admin-border)] bg-white text-[var(--admin-text)] hover:bg-[rgba(30,111,159,0.08)]",
                        ].join(" ")}
                        type="button"
                        key={item.id}
                        onClick={() => {
                          setActiveSubCategoryId(item.id);
                          setActiveStyleId("");
                        }}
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
                  <section className="uploader-card">
                    <div className="uploader-grid uploader-grid--source-order">
                      <div className="uploader-field uploader-span-2">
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
                            className="btn btn-accent"
                            type="button"
                            onClick={onUploadProduct}
                            disabled={uploading}
                          >
                            {uploading ? "Uploading..." : "Upload"}
                          </button>
                        </div>
                      </div>

                      <div className="uploader-field uploader-span-2">
                        <label className="uploader-label">Product images</label>
                        <div className="photo-upload">
                          <div className="photo-gallery-strip">
                            <div className="photo-main">
                              <label className="photo-plus" htmlFor="product-images-windows">
                                <span className="photo-plus-icon">＋</span>
                                <span className="photo-plus-text">Add photos</span>
                              </label>
                              <input
                                id="product-images-windows"
                                className="photo-input"
                                type="file"
                                accept="image/*"
                                multiple
                                onChange={(e) => {
                                  const files = Array.from(e.target.files ?? []);
                                  if (!files.length) return;
                                  setProductFiles((current) => [...current, ...files]);
                                }}
                              />
                            </div>
                            <div className="photo-thumbs">
                              {allImageThumbs.map((item, idx) => (
                                <button
                                  key={`${item.kind}-${item.url}-${idx}`}
                                  type="button"
                                  className={idx === primaryImageIndex ? "thumb active" : "thumb"}
                                  onClick={() => {
                                    setPreviewZoom(1);
                                    setPreviewIndex(idx);
                                  }}
                                  title="Preview"
                                >
                                  <img src={item.url} alt={`Preview ${idx + 1}`} />
                                </button>
                              ))}
                            </div>
                          </div>
                          <div className="photo-link-section">
                            <div className="photo-link-heading">Or paste image link</div>
                            <div className="tag-row">
                              <input
                                type="url"
                                value={productImageUrlInput}
                                onChange={(e) => setProductImageUrlInput(e.target.value)}
                                placeholder="https://..."
                                onKeyDown={(e) => {
                                  if (e.key === "Enter") {
                                    e.preventDefault();
                                    addImageUrl();
                                  }
                                }}
                              />
                              <button
                                type="button"
                                className="btn btn-outline"
                                onClick={addImageUrl}
                                disabled={uploading}
                              >
                                Add link
                              </button>
                            </div>
                            {productImageUrls.length ? (
                              <div className="chip-row" aria-label="Image links">
                                {productImageUrls.map((u) => (
                                  <span className="chip chip-custom" key={u}>
                                    {u.length > 36 ? `${u.slice(0, 36)}…` : u}
                                    <button
                                      type="button"
                                      className="chip-remove"
                                      onClick={() => removeImageUrl(u)}
                                      aria-label="Remove image link"
                                    >
                                      ×
                                    </button>
                                  </span>
                                ))}
                              </div>
                            ) : null}
                          </div>
                        </div>
                      </div>

                      <div className="uploader-field uploader-span-2 window-config-block">
                        <h4 className="window-config-title">Window options</h4>
                        <p className="muted small">
                          Choices below are added as product tags for the homeowner app. Click to toggle;
                          you can select all options in each group.
                        </p>

                        <div className="window-config-group">
                          <span className="uploader-label">Material</span>
                          <div className="multi-opt-grid" role="group" aria-label="Material">
                            {WINDOW_MATERIALS.map((m) => (
                              <button
                                key={m.id}
                                type="button"
                                className={
                                  windowMaterials.includes(m.id) ? "multi-opt active" : "multi-opt"
                                }
                                onClick={() => toggleKeyInList(windowMaterials, m.id, setWindowMaterials)}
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
                                onClick={() => toggleKeyInList(windowGlazing, g.id, setWindowGlazing)}
                              >
                                {g.label}
                              </button>
                            ))}
                          </div>
                        </div>

                        {windowGlazing.includes("double") ? (
                          <div className="window-config-group">
                            <span className="uploader-label">Georgian bar design</span>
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

                        <div className="window-config-group">
                          <span className="uploader-label">Number of panels</span>
                          <div className="panel-stepper" role="group" aria-label="Number of panels">
                            <button
                              type="button"
                              className="btn btn-outline panel-stepper-btn"
                              onClick={() =>
                                setWindowPanelCount((n) => (n > 0 ? n - 1 : 0))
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
                                setWindowPanelCount((n) => (n < 99 ? n + 1 : 99))
                              }
                              aria-label="Increase panels"
                            >
                              +
                            </button>
                          </div>
                        </div>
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

                    {previewIndex !== -1 && allImageThumbs[previewIndex] ? (
                      <div
                        className="img-modal"
                        role="dialog"
                        aria-modal="true"
                        aria-label="Image preview"
                        onMouseDown={(e) => {
                          if (e.target === e.currentTarget) closePreview();
                        }}
                      >
                        <div className="img-modal-panel">
                          <div className="img-modal-top">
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
                                disabled={previewIndex >= allImageThumbs.length - 1}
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
                            <button
                              type="button"
                              className="btn btn-ghost"
                              onClick={() => {
                                setPrimaryImageIndex(previewIndex);
                                closePreview();
                              }}
                            >
                              Set primary
                            </button>
                            <button type="button" className="btn btn-outline" onClick={closePreview}>
                              Close
                            </button>
                          </div>
                          <div className="img-modal-stage" ref={previewStageRef}>
                            <div className="img-modal-viewport" ref={previewViewportRef}>
                              <img
                                className="img-modal-img"
                                src={allImageThumbs[previewIndex].url}
                                alt="Full preview"
                                style={{ transform: `scale(${previewZoom})` }}
                              />
                            </div>
                          </div>
                        </div>
                      </div>
                    ) : null}
                  </section>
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
                              ? "border-transparent bg-[rgba(30,111,159,0.14)] text-[var(--admin-text)]"
                              : "border-[var(--admin-border)] bg-white text-[var(--admin-text)] hover:bg-[rgba(30,111,159,0.08)]",
                          ].join(" ")}
                          type="button"
                          key={item.id}
                          onClick={() => {
                            setActiveSubCategoryId(item.id);
                            setActiveStyleId("");
                          }}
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
                    {activeSubCategoryId === "kitchen_wardrobe" || activeSubCategoryId === "clothing_wardrobe" ? (
                      <div className="gate-style-section">
                        <div className="row-spread">
                          <div>
                            <h3 className="gate-style-title">Style</h3>
                            <p className="muted">Choose your style</p>
                          </div>
                          <div className="row-inline">
                            <button
                              type="button"
                              className="btn btn-ghost"
                              onClick={() => openAddModal("safety_grills_styles")}
                              title="Add style"
                            >
                              +
                            </button>
                            <button
                              type="button"
                              className={
                                removeBucketKey === "safety_grills_styles" ? "btn btn-outline" : "btn btn-ghost"
                              }
                              onClick={() =>
                                setRemoveBucketKey((current) => {
                                  const next = current === "safety_grills_styles" ? "" : "safety_grills_styles";
                                  if (!next) setPendingRemoval(null);
                                  return next;
                                })
                              }
                              title="Remove style"
                            >
                              −
                            </button>
                          </div>
                        </div>

                        <div className="gate-style-grid">
                          {wardrobeStyles.length === 0 ? (
                            <div className="uploader-field uploader-span-2">
                              <p className="muted small">
                                No styles found yet. Click <strong>+</strong> to add your first style.
                              </p>
                            </div>
                          ) : null}
                          {wardrobeStyles.map((style) => (
                            <div className="opt-wrap" key={style.id}>
                              <button
                                className={
                                  removeBucketKey === "safety_grills_styles" &&
                                  pendingRemoval?.bucketKey === "safety_grills_styles" &&
                                  pendingRemoval?.optionId === style.id
                                    ? "gate-style-btn gate-style-remove-pick"
                                    : style.id === activeStyleId
                                      ? "gate-style-btn gate-style-active"
                                      : "gate-style-btn"
                                }
                                type="button"
                                onClick={() => {
                                  if (removeBucketKey === "safety_grills_styles") {
                                    setPendingRemoval({
                                      bucketKey: "safety_grills_styles",
                                      optionId: style.id,
                                      optionLabel: style.label,
                                    });
                                    return;
                                  }
                                  setActiveStyleId(style.id);
                                }}
                                aria-pressed={style.id === activeStyleId}
                              >
                                <img
                                  className="gate-style-img"
                                  src={style.imageUrl || italianElevationImg}
                                  alt={style.label}
                                />
                                <span className="gate-style-label">{style.label}</span>
                              </button>
                              {removeBucketKey === "" ? (
                                <button
                                  type="button"
                                  className="opt-edit"
                                  title="Edit"
                                  onClick={() =>
                                    openEditModal({
                                      bucketKey: "safety_grills_styles",
                                      optionId: style.id,
                                      optionLabel: style.label,
                                    })
                                  }
                                >
                                  <span className="opt-edit-glyph" aria-hidden>✎</span>
                                </button>
                              ) : null}
                            </div>
                          ))}
                        </div>
                      </div>
                    ) : null}

                    {activeSubCategoryId === "aluminum_panel" ? (
                      <section className="uploader-card">
                        <div className="uploader-grid uploader-grid--source-order">
                          <div className="uploader-field uploader-span-2">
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
                                className="btn btn-accent"
                                type="button"
                                onClick={onUploadProduct}
                                disabled={uploading}
                              >
                                {uploading ? "Uploading..." : "Upload"}
                              </button>
                            </div>
                          </div>

                          <div className="uploader-field uploader-span-2">
                            <label className="uploader-label">Product images</label>
                            <div className="photo-upload">
                              <div className="photo-gallery-strip">
                                <div className="photo-main">
                                  <label className="photo-plus" htmlFor="product-images-alu-panel">
                                    <span className="photo-plus-icon">＋</span>
                                    <span className="photo-plus-text">Add photos</span>
                                  </label>
                                  <input
                                    id="product-images-alu-panel"
                                    className="photo-input"
                                    type="file"
                                    accept="image/*"
                                    multiple
                                    onChange={(e) => {
                                      const files = Array.from(e.target.files ?? []);
                                      if (!files.length) return;
                                      setProductFiles((current) => [...current, ...files]);
                                    }}
                                  />
                                </div>
                                <div className="photo-thumbs">
                                  {allImageThumbs.map((item, idx) => (
                                    <button
                                      key={`${item.kind}-${item.url}-${idx}`}
                                      type="button"
                                      className={idx === primaryImageIndex ? "thumb active" : "thumb"}
                                      onClick={() => {
                                        setPreviewZoom(1);
                                        setPreviewIndex(idx);
                                      }}
                                      title="Preview"
                                    >
                                      <img src={item.url} alt={`Preview ${idx + 1}`} />
                                    </button>
                                  ))}
                                </div>
                              </div>
                              <div className="photo-link-section">
                                <div className="photo-link-heading">Or paste image link</div>
                                <div className="tag-row">
                                  <input
                                    type="url"
                                    value={productImageUrlInput}
                                    onChange={(e) => setProductImageUrlInput(e.target.value)}
                                    placeholder="https://..."
                                    onKeyDown={(e) => {
                                      if (e.key === "Enter") {
                                        e.preventDefault();
                                        addImageUrl();
                                      }
                                    }}
                                  />
                                  <button
                                    type="button"
                                    className="btn btn-outline"
                                    onClick={addImageUrl}
                                    disabled={uploading}
                                  >
                                    Add link
                                  </button>
                                </div>
                                {productImageUrls.length ? (
                                  <div className="chip-row" aria-label="Image links">
                                    {productImageUrls.map((u) => (
                                      <span className="chip chip-custom" key={u}>
                                        {u.length > 36 ? `${u.slice(0, 36)}…` : u}
                                        <button
                                          type="button"
                                          className="chip-remove"
                                          onClick={() => removeImageUrl(u)}
                                          aria-label="Remove image link"
                                        >
                                          ×
                                        </button>
                                      </span>
                                    ))}
                                  </div>
                                ) : null}
                              </div>
                            </div>
                          </div>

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

                        {previewIndex !== -1 && allImageThumbs[previewIndex] ? (
                          <div
                            className="img-modal"
                            role="dialog"
                            aria-modal="true"
                            aria-label="Image preview"
                            onMouseDown={(e) => {
                              if (e.target === e.currentTarget) closePreview();
                            }}
                          >
                            <div className="img-modal-panel">
                              <div className="img-modal-top">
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
                                    disabled={previewIndex >= allImageThumbs.length - 1}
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
                                <button
                                  type="button"
                                  className="btn btn-ghost"
                                  onClick={() => {
                                    setPrimaryImageIndex(previewIndex);
                                    closePreview();
                                  }}
                                >
                                  Set primary
                                </button>
                                <button type="button" className="btn btn-outline" onClick={closePreview}>
                                  Close
                                </button>
                              </div>
                              <div className="img-modal-stage" ref={previewStageRef}>
                                <div className="img-modal-viewport" ref={previewViewportRef}>
                                  <img
                                    className="img-modal-img"
                                    src={allImageThumbs[previewIndex].url}
                                    alt="Full preview"
                                    style={{ transform: `scale(${previewZoom})` }}
                                  />
                                </div>
                              </div>
                            </div>
                          </div>
                        ) : null}
                      </section>
                    ) : activeStyle ? (
                      <section className="uploader-card">
                        <div className="row-spread">
                          <div>
                            <h3 className="uploader-title">Upload product</h3>
                            <p className="muted small">
                              {[activeSubCategory.label, activeStyle?.label]
                                .filter(Boolean)
                                .join(" · ")}
                            </p>
                          </div>
                          <button
                            className="btn btn-accent"
                            type="button"
                            onClick={onUploadProduct}
                            disabled={uploading}
                          >
                            {uploading ? "Uploading..." : "Upload"}
                          </button>
                        </div>

                        <div className="uploader-grid">
                      <div className="uploader-field uploader-span-2">
                        <label className="uploader-label">Product images</label>
                        <div className="photo-upload">
                          <div className="photo-gallery-strip">
                            <div className="photo-main">
                              <label className="photo-plus" htmlFor="product-images-wardrobe">
                                <span className="photo-plus-icon">＋</span>
                                <span className="photo-plus-text">Add photos</span>
                              </label>
                              <input
                                id="product-images-wardrobe"
                                className="photo-input"
                                type="file"
                                accept="image/*"
                                multiple
                                onChange={(e) => {
                                  const files = Array.from(e.target.files ?? []);
                                  if (!files.length) return;
                                  setProductFiles((current) => [...current, ...files]);
                                }}
                              />
                            </div>
                            <div className="photo-thumbs">
                              {allImageThumbs.map((item, idx) => (
                                <button
                                  key={`${item.kind}-${item.url}-${idx}`}
                                  type="button"
                                  className={idx === primaryImageIndex ? "thumb active" : "thumb"}
                                  onClick={() => {
                                    setPreviewZoom(1);
                                    setPreviewIndex(idx);
                                  }}
                                  title="Preview"
                                >
                                  <img src={item.url} alt={`Preview ${idx + 1}`} />
                                </button>
                              ))}
                            </div>
                          </div>
                          <div className="photo-link-section">
                            <div className="photo-link-heading">Or paste image link</div>
                            <div className="tag-row">
                              <input
                                type="url"
                                value={productImageUrlInput}
                                onChange={(e) => setProductImageUrlInput(e.target.value)}
                                placeholder="https://..."
                                onKeyDown={(e) => {
                                  if (e.key === "Enter") {
                                    e.preventDefault();
                                    addImageUrl();
                                  }
                                }}
                              />
                              <button
                                type="button"
                                className="btn btn-outline"
                                onClick={addImageUrl}
                                disabled={uploading}
                              >
                                Add link
                              </button>
                            </div>
                            {productImageUrls.length ? (
                              <div className="chip-row" aria-label="Image links">
                                {productImageUrls.map((u) => (
                                  <span className="chip chip-custom" key={u}>
                                    {u.length > 36 ? `${u.slice(0, 36)}…` : u}
                                    <button
                                      type="button"
                                      className="chip-remove"
                                      onClick={() => removeImageUrl(u)}
                                      aria-label="Remove image link"
                                    >
                                      ×
                                    </button>
                                  </span>
                                ))}
                              </div>
                            ) : null}
                          </div>
                        </div>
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

                        {previewIndex !== -1 && allImageThumbs[previewIndex] ? (
                      <div
                        className="img-modal"
                        role="dialog"
                        aria-modal="true"
                        aria-label="Image preview"
                        onMouseDown={(e) => {
                          if (e.target === e.currentTarget) closePreview();
                        }}
                      >
                        <div className="img-modal-panel">
                          <div className="img-modal-top">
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
                                disabled={previewIndex >= allImageThumbs.length - 1}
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
                            <button
                              type="button"
                              className="btn btn-ghost"
                              onClick={() => {
                                setPrimaryImageIndex(previewIndex);
                                closePreview();
                              }}
                            >
                              Set primary
                            </button>
                            <button type="button" className="btn btn-outline" onClick={closePreview}>
                              Close
                            </button>
                          </div>
                          <div className="img-modal-stage" ref={previewStageRef}>
                            <div className="img-modal-viewport" ref={previewViewportRef}>
                              <img
                                className="img-modal-img"
                                src={allImageThumbs[previewIndex].url}
                                alt="Full preview"
                                style={{ transform: `scale(${previewZoom})` }}
                              />
                            </div>
                          </div>
                        </div>
                      </div>
                    ) : null}
                  </section>
                    ) : null}
                  </>
                ) : null}
              </>
            ) : mainCategoryId === "space_designer" ? (
              <>
                <div className="row-spread">
                  <div>
                    <h3 className="gate-style-title">Room</h3>
                    <p className="muted">Choose your room</p>
                  </div>
                  <div className="row-inline">
                    <button
                      type="button"
                      className="btn btn-ghost"
                      onClick={() => openAddModal("space_designer")}
                      title="Add room"
                    >
                      +
                    </button>
                    <button
                      type="button"
                      className={removeBucketKey === "space_designer" ? "btn btn-outline" : "btn btn-ghost"}
                      onClick={() =>
                        setRemoveBucketKey((current) => {
                          const next = current === "space_designer" ? "" : "space_designer";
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
                  {spaceDesignerButtons.map((room) => {
                    const isActive = room.id === activeSpaceRoomId;
                    return (
                      <div className="opt-wrap" key={room.id}>
                        <button
                          className={
                            removeBucketKey === "space_designer" &&
                            pendingRemoval?.bucketKey === "space_designer" &&
                            pendingRemoval?.optionId === room.id
                              ? "subcat-btn active elevation-remove-pick"
                              : isActive
                                ? "subcat-btn space-room-btn active"
                                : "subcat-btn space-room-btn"
                          }
                          type="button"
                          onClick={() => {
                            if (removeBucketKey === "space_designer") {
                              setPendingRemoval({
                                bucketKey: "space_designer",
                                optionId: room.id,
                                optionLabel: room.label,
                              });
                              return;
                            }
                            setActiveSpaceRoomId(room.id);
                          }}
                          aria-pressed={isActive}
                        >
                          {room.imageUrl ? (
                            <img className="space-room-image" src={room.imageUrl} alt={room.label} />
                          ) : room.iconSvg ? (
                            <span
                              className="space-room-icon-svg-wrap"
                              aria-hidden="true"
                              style={{
                                background:
                                  roomIconColorToCss(room.iconColor) || "var(--admin-primary-gr-start)",
                              }}
                              dangerouslySetInnerHTML={{ __html: normalizeInlineSvg(room.iconSvg) }}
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
                                bucketKey: "space_designer",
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
                </div>

                {activeSpaceRoom ? (
              <section className="uploader-card">
                <div className="row-spread">
                  <div>
                    <h3 className="uploader-title">Upload product</h3>
                    <p className="muted small">{activeSpaceRoom.label}</p>
                  </div>
                  <button
                    className="btn btn-accent"
                    type="button"
                    onClick={onUploadProduct}
                    disabled={uploading}
                  >
                    {uploading ? "Uploading..." : "Upload"}
                  </button>
                </div>

                <div className="uploader-grid">
                  <div className="uploader-field uploader-span-2">
                    <label className="uploader-label">Product images</label>
                    <div className="photo-upload">
                      <div className="photo-gallery-strip">
                        <div className="photo-main">
                          <label className="photo-plus" htmlFor="product-images-space-designer">
                            <span className="photo-plus-icon">＋</span>
                            <span className="photo-plus-text">Add photos</span>
                          </label>
                          <input
                            id="product-images-space-designer"
                            className="photo-input"
                            type="file"
                            accept="image/*"
                            multiple
                            onChange={(e) => {
                              const files = Array.from(e.target.files ?? []);
                              if (!files.length) return;
                              setProductFiles((current) => [...current, ...files]);
                            }}
                          />
                        </div>
                        <div className="photo-thumbs">
                          {allImageThumbs.map((item, idx) => (
                            <button
                              key={`${item.kind}-${item.url}-${idx}`}
                              type="button"
                              className={idx === primaryImageIndex ? "thumb active" : "thumb"}
                              onClick={() => {
                                setPreviewZoom(1);
                                setPreviewIndex(idx);
                              }}
                              title="Preview"
                            >
                              <img src={item.url} alt={`Preview ${idx + 1}`} />
                            </button>
                          ))}
                        </div>
                      </div>
                      <div className="photo-link-section">
                        <div className="photo-link-heading">Or paste image link</div>
                        <div className="tag-row">
                          <input
                            type="url"
                            value={productImageUrlInput}
                            onChange={(e) => setProductImageUrlInput(e.target.value)}
                            placeholder="https://..."
                            onKeyDown={(e) => {
                              if (e.key === "Enter") {
                                e.preventDefault();
                                addImageUrl();
                              }
                            }}
                          />
                          <button
                            type="button"
                            className="btn btn-outline"
                            onClick={addImageUrl}
                            disabled={uploading}
                          >
                            Add link
                          </button>
                        </div>
                        {productImageUrls.length ? (
                          <div className="chip-row" aria-label="Image links">
                            {productImageUrls.map((u) => (
                              <span className="chip chip-custom" key={u}>
                                {u.length > 36 ? `${u.slice(0, 36)}…` : u}
                                <button
                                  type="button"
                                  className="chip-remove"
                                  onClick={() => removeImageUrl(u)}
                                  aria-label="Remove image link"
                                >
                                  ×
                                </button>
                              </span>
                            ))}
                          </div>
                        ) : null}
                      </div>
                    </div>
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

                {previewIndex !== -1 && allImageThumbs[previewIndex] ? (
                  <div
                    className="img-modal"
                    role="dialog"
                    aria-modal="true"
                    aria-label="Image preview"
                    onMouseDown={(e) => {
                      if (e.target === e.currentTarget) closePreview();
                    }}
                  >
                    <div className="img-modal-panel">
                      <div className="img-modal-top">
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
                            disabled={previewIndex >= allImageThumbs.length - 1}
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
                        <button
                          type="button"
                          className="btn btn-ghost"
                          onClick={() => {
                            setPrimaryImageIndex(previewIndex);
                            closePreview();
                          }}
                        >
                          Set primary
                        </button>
                        <button type="button" className="btn btn-outline" onClick={closePreview}>
                          Close
                        </button>
                      </div>
                      <div className="img-modal-stage" ref={previewStageRef}>
                        <div className="img-modal-viewport" ref={previewViewportRef}>
                          <img
                            className="img-modal-img"
                            src={allImageThumbs[previewIndex].url}
                            alt="Full preview"
                            style={{ transform: `scale(${previewZoom})` }}
                          />
                        </div>
                      </div>
                    </div>
                  </div>
                ) : null}
              </section>
                ) : null}
              </>
            ) : subCategories.length ? (
              <>
                <div className="row-spread">
                  <div>
                    <p className="card-label">{mainCategory?.label ?? categoryMeta.label}</p>
                    <p className="muted small mono">{mainCategoryId}</p>
                  </div>
                  <span className="pill neutral">{subCategories.length} sub</span>
                </div>
                <div className="chip-row">
                  {subCategories.map((sub) => (
                    <span className="chip" key={sub.id} title={sub.id}>
                      {sub.label}
                    </span>
                  ))}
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
                  {optionBucketKey === "space_designer"
                    ? "Room"
                    : optionBucketKey === "safety_grills_styles"
                      ? "Style"
                      : "Front Elevation"}
                </h3>
                <p className="muted small">
                  {optionBucketKey === "space_designer"
                    ? "Paste an SVG icon and pick a color."
                    : optionBucketKey === "safety_grills_styles"
                    ? "Recommended image size: 800×844 (aspect 128:135)"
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
              {optionBucketKey === "space_designer" ? (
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
                  <label
                    className={
                      optionBucketKey === "safety_grills_styles" ? "opt-drop opt-drop-style" : "opt-drop"
                    }
                  >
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
                  <p className="muted small">
                    {optionBucketKey === "safety_grills_styles" ? "Aspect: 128:135" : "Aspect: 343:190"}
                  </p>
                </div>
              )}
              <div className="uploader-field">
                <label className="uploader-label">Name</label>
                <input
                  type="text"
                  value={optionName}
                  onChange={(e) => setOptionName(e.target.value)}
                  placeholder={
                    optionBucketKey === "space_designer"
                      ? "e.g. Kitchen"
                      : optionBucketKey === "safety_grills_styles"
                        ? "e.g. Minimal"
                        : "e.g. Arabic"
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
                  {editBucketKey === "space_designer"
                    ? "Room"
                    : editBucketKey === "safety_grills_styles"
                      ? "Style"
                      : "Front Elevation"}
                </h3>
                <p className="muted small">
                  {editBucketKey === "space_designer"
                    ? "Paste an SVG icon and pick a color."
                    : editBucketKey === "safety_grills_styles"
                    ? "Recommended image size: 800×844 (aspect 128:135)"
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
              {editBucketKey === "space_designer" ? (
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
                  <label className={editBucketKey === "safety_grills_styles" ? "opt-drop opt-drop-style" : "opt-drop"}>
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

