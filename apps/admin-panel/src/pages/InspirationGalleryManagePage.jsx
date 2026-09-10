import { startTransition, useCallback, useDeferredValue, useEffect, useMemo, useRef, useState } from "react";
import { useOutletContext } from "react-router-dom";
import { successfulWithdrawalIds } from "../utils/catalogLifecycle.js";
import {
  deleteInspirationGalleryItem,
  backfillGalleryDescriptionHtml,
  countInspirationGalleryItems,
  ensureGalleryProductForPriceManagement,
  getHomeownerCategoriesAdminView,
  listInspirationGalleryItems,
  listProductsForPriceManagement,
  normalizeMaterialPricePerSqft,
  normalizeMaterialPricesByPillar,
  normalizeListedProductPrice,
  patchProductMaterialPricing,
  patchProductListedPrice,
  replaceInspirationGalleryImage,
  getArchitectureLayoutLockMap,
  reorderProductGalleryImages,
  syncProductArchitectureGalleryMetadata,
  syncProductsToGallery,
  uploadInspirationWorkingDrawing,
  updateInspirationGalleryItem,
} from "../firebase/services";
import { formatDate, toFriendlyError } from "../utils/format";
import RichDescriptionEditor from "../components/RichDescriptionEditor.jsx";
import {
  HOMEOWNER_PROMOTED_CATEGORIES,
  homeownerCanonicalStorageFields,
  homeownerPromotedCategory,
  homeownerPromotedCategoryForStorage,
  rowMatchesHomeownerPromotedCategory,
  withHomeownerCategoryContractTags,
} from "../data/homeownerPromotedCategories.js";
import {
  draftCategoryDisplayTagGroups,
  hasDraftCategoryTag,
  selectedDraftCategoryTags,
  toggleDraftCategoryTag,
} from "../data/draftCategoryDisplayTags.js";
import { buildWindowDraftTags, parseWindowDraftOptions, validateWindowDraftOptions } from "../utils/windowDraftMetadata.js";

const INITIAL_GALLERY_FETCH_ITEMS = 120;

function parseTagsInput(value) {
  return String(value ?? "")
    .split(/[,;\n]/)
    .map((t) => t.trim())
    .filter(Boolean);
}

function normalizeRoleKey(role) {
  return String(role ?? "").trim().toLowerCase();
}

function isMagScopedRole(role) {
  const key = normalizeRoleKey(role);
  return key === "mag" || key === "magmanager";
}

function normalizeOwnerValue(value) {
  return String(value ?? "").trim().toLowerCase();
}

function galleryRowHasExplicitOwner(row) {
  return Boolean(
    normalizeOwnerValue(row?.createdByUid) ||
      normalizeOwnerValue(row?.createdByEmail) ||
      normalizeOwnerValue(row?.createdBy),
  );
}

function galleryDeleteTargetForRow(row) {
  const linkedProductId =
    row?.sourceCollection === "products"
      ? String(row?.sourceDocId ?? "").trim()
      : String(row?.productId ?? "").trim();
  if (linkedProductId) {
    return {
      sourceCollection: "products",
      sourceDocId: linkedProductId,
    };
  }
  return {
    sourceCollection: row?.sourceCollection ?? "inspiration_gallery",
    sourceDocId: row?.sourceDocId ?? row?.id ?? "",
  };
}

function bulkDeleteKeyForRow(row) {
  const target = galleryDeleteTargetForRow(row);
  return `${target.sourceCollection}:${target.sourceDocId}`;
}

/** Stable compare for blur-lock maps keyed by image URL */
function inspirationArchLocksFingerprint(map) {
  return Object.entries(map || {})
    .sort(([a], [b]) => a.localeCompare(b))
    .map(([url, locked]) => `${url}:${locked ? 1 : 0}`)
    .join("|");
}

function collectTagsFromRows(rows) {
  const set = new Set();
  rows.forEach((row) => {
    (row.categoryTags ?? []).forEach((t) => set.add(t));
  });
  return set;
}

function compareGalleryTitles(a, b) {
  const titleCompare = String(a?.title ?? "").localeCompare(String(b?.title ?? ""), undefined, {
    sensitivity: "base",
    numeric: true,
  });
  if (titleCompare !== 0) return titleCompare;
  return String(a?.id ?? "").localeCompare(String(b?.id ?? ""), undefined, {
    sensitivity: "base",
    numeric: true,
  });
}

/** Homeowner hub ids (`HomeOwnerCategoryMap.railingsGrillsHubCategoryId`). */
function isRailingsGrillsHubCategoryId(categoryFilter) {
  return categoryFilter === "railings_grills" || categoryFilter === "safety_grills";
}

function isCeilingsHubCategoryId(categoryFilter) {
  return categoryFilter === "ceilings";
}

function isSpaceDesignerHubCategoryId(categoryFilter) {
  return categoryFilter === "space_designer";
}

/** Row aligns with Inspiration Gallery sub-category filter (ids + Flutter `railings_line:*` tags). */
function rowMatchesGallerySubCategoryFilter(row, categoryFilter, subCategoryFilter, filterSubCategoryOptions) {
  if (!subCategoryFilter) return true;
  if (subCategoryFilter === "__empty_sub__") {
    const sid = Boolean(String(row.subCategoryId ?? "").trim());
    const lab = Boolean(String(row.subCategory ?? "").trim());
    const railTagged = [...(row.tags ?? []), row.tag]
      .filter(Boolean)
      .some((t) => String(t).toLowerCase().startsWith("railings_line:"));
    const ceilingTagged = [...(row.tags ?? []), row.tag]
      .filter(Boolean)
      .some((t) => String(t).toLowerCase().startsWith("ceiling_room:"));
    const spaceTagged = [...(row.tags ?? []), row.tag]
      .filter(Boolean)
      .some((t) => String(t).toLowerCase().startsWith("space_room:"));
    if (isRailingsGrillsHubCategoryId(categoryFilter)) return !sid && !lab && !railTagged;
    if (isCeilingsHubCategoryId(categoryFilter)) return !sid && !lab && !ceilingTagged;
    if (isSpaceDesignerHubCategoryId(categoryFilter)) return !sid && !lab && !spaceTagged;
    return !sid && !lab;
  }
  const id = String(row.subCategoryId ?? "").trim();
  if (id === subCategoryFilter) return true;
  const opt = filterSubCategoryOptions.find((o) => o.id === subCategoryFilter);
  const rowLab = String(row.subCategory ?? "").trim();
  if (opt && rowLab === opt.label) return true;
  if (
    isRailingsGrillsHubCategoryId(categoryFilter) &&
    (subCategoryFilter === "railings" || subCategoryFilter === "safety_grills")
  ) {
    const needle = `railings_line:${subCategoryFilter}`.toLowerCase();
    return [...(row.tags ?? []), row.tag]
      .filter(Boolean)
      .some((t) => String(t).toLowerCase() === needle);
  }
  if (isCeilingsHubCategoryId(categoryFilter)) {
    const needle = `ceiling_room:${subCategoryFilter}`.toLowerCase();
    return [...(row.tags ?? []), row.tag]
      .filter(Boolean)
      .some((t) => String(t).toLowerCase() === needle);
  }
  if (isSpaceDesignerHubCategoryId(categoryFilter)) {
    const needle = `space_room:${subCategoryFilter}`.toLowerCase();
    return [...(row.tags ?? []), row.tag]
      .filter(Boolean)
      .some((t) => String(t).toLowerCase() === needle);
  }
  return false;
}

function rowMatchesGalleryCategoryFilter(row, categoryFilter) {
  if (!categoryFilter) return true;
  if (categoryFilter === "__empty_cat__") return !String(row.categoryId ?? "").trim();
  if (homeownerPromotedCategory(categoryFilter)) {
    return rowMatchesHomeownerPromotedCategory(row, categoryFilter);
  }
  const cid = String(row.categoryId ?? "").trim();
  if (categoryFilter === "railings_grills") {
    return cid === "railings_grills" || cid === "safety_grills";
  }
  return cid === categoryFilter;
}

/**
 * Tag checkboxes for the filter row: vocabulary from `tagsByScope` / `tagsByMainCategory`
 * for the selected main + sub category, falling back to tags used on matching rows.
 */
function resolveGalleryFilterTagOptions({
  categoryFilter,
  subCategoryFilter,
  filterSubCategoryOptions,
  tagsByScope,
  tagsByMainCategory,
  items,
}) {
  const promoted = homeownerPromotedCategory(categoryFilter);
  const effectiveCategoryFilter = promoted?.categoryId ?? categoryFilter;
  const effectiveSubCategoryFilter = promoted?.subCategoryId || subCategoryFilter;
  const tagsByMain = tagsByMainCategory ?? {};
  const scopeList = tagsByScope ?? [];

  const unionCombined = (scopes) => {
    const set = new Set();
    scopes.forEach((s) => (s.combined ?? []).forEach((t) => set.add(t)));
    return set;
  };

  const itemTagsForCategorySub = () => {
    const rows = items.filter((row) => {
      if (!rowMatchesGalleryCategoryFilter(row, categoryFilter)) return false;
      return rowMatchesGallerySubCategoryFilter(
        row,
        effectiveCategoryFilter,
        effectiveSubCategoryFilter,
        filterSubCategoryOptions,
      );
    });
    return collectTagsFromRows(rows);
  };

  if (!categoryFilter || categoryFilter === "__empty_cat__") {
    const set = new Set();
    scopeList.forEach((s) => (s.combined ?? []).forEach((t) => set.add(t)));
    Object.values(tagsByMain).forEach((arr) => {
      if (Array.isArray(arr)) arr.forEach((t) => set.add(t));
    });
    items.forEach((row) => {
      (row.categoryTags ?? []).forEach((t) => set.add(t));
    });
    return [...set].sort((a, b) => a.localeCompare(b));
  }

  let scopes = [];

  switch (effectiveCategoryFilter) {
    case "windows": {
      scopes = scopeList.filter(
        (s) =>
          s.scopePath?.[0] === "windowEstimate" &&
          (s.scopePath?.[1] === "upvc" || s.scopePath?.[1] === "aluminum"),
      );
      break;
    }
    case "wardrobe_panels": {
      scopes = scopeList.filter((s) => s.scopePath?.[0] === "wardrobePanels");
      break;
    }
    case "space_designer": {
      const set = new Set(tagsByMain.space_designer ?? []);
      itemTagsForCategorySub().forEach((t) => set.add(t));
      return [...set].sort((a, b) => a.localeCompare(b));
    }
    // doors_gate, railings_grills / legacy safety_grills hub id, ceilings
    // available tags fall through to whatever the existing items already use.
    default: {
      scopes = [];
    }
  }

  let allowed = unionCombined(scopes);
  const fromItems = itemTagsForCategorySub();
  if (!allowed.size) {
    allowed = fromItems;
  } else {
    fromItems.forEach((t) => allowed.add(t));
  }

  return [...allowed].sort((a, b) => a.localeCompare(b));
}

/** Same promoted homeowner categories used by the sidebar and app gallery. */
const INSPIRATION_GALLERY_CATEGORY_FILTERS = HOMEOWNER_PROMOTED_CATEGORIES;
const PRODUCT_MATERIAL_PRICING_EXCLUDED_PROMOTED_IDS = new Set([
  "windows",
  "kitchen_wardrobe",
  "clothing_wardrobe",
  "space_designer",
  "architecture",
]);

/** Same rules as homeowner product upload: material PKR/sqft for estimate math only. */
function categorySupportsMaterialPrice(mainCategoryId, subCategoryId) {
  const promoted = homeownerPromotedCategoryForStorage(
    String(mainCategoryId ?? "").trim(),
    String(subCategoryId ?? "").trim(),
  );
  return Boolean(
    promoted && !PRODUCT_MATERIAL_PRICING_EXCLUDED_PROMOTED_IDS.has(promoted.id),
  );
}

function normalizedCategoryToken(value) {
  return String(value ?? "")
    .trim()
    .toLowerCase()
    .replace(/&/g, " and ")
    .replace(/[^a-z0-9]+/g, "_")
    .replace(/^_+|_+$/g, "");
}

function promotedCategoryForGalleryRow(row) {
  const direct =
    HOMEOWNER_PROMOTED_CATEGORIES.find(({ id }) => rowMatchesHomeownerPromotedCategory(row, id)) ??
    homeownerPromotedCategoryForStorage(row?.categoryId, row?.subCategoryId);
  if (direct) return direct;

  const tokens = new Set(
    [
      row?.categoryId,
      row?.subCategoryId,
      row?.category,
      row?.subCategory,
      row?.tag,
      ...(row?.tags ?? []),
    ]
      .map(normalizedCategoryToken)
      .filter(Boolean),
  );
  return (
    HOMEOWNER_PROMOTED_CATEGORIES.find((promoted) => {
      const candidates = [
        promoted.id,
        promoted.label,
        promoted.subCategoryId,
        `home_category_${promoted.id}`,
        promoted.canonicalTagId ? `home_category_${promoted.canonicalTagId}` : "",
        ...(promoted.legacyCanonicalTagIds ?? []).map((id) => `home_category_${id}`),
      ]
        .map(normalizedCategoryToken)
        .filter(Boolean);
      return candidates.some((candidate) => tokens.has(candidate));
    }) ?? null
  );
}

/** Gallery rows are usually `inspiration_gallery` with `productId`; material lives on `products/{id}`. */
function canEditMaterialPriceOnRow(editItem, mainCategoryId, subCategoryId) {
  if (!categorySupportsMaterialPrice(mainCategoryId, subCategoryId)) return false;
  if (editItem.sourceCollection === "products") return true;
  if (editItem.sourceCollection === "inspiration_gallery") {
    return Boolean(String(editItem.productId ?? "").trim());
  }
  return false;
}

/** Architecture checkout price on `products/{id}.price` (not material / sqft). */
function categorySupportsListedProductPrice(mainCategoryId) {
  return String(mainCategoryId ?? "").trim() === "architecture";
}

function canEditListedProductPriceOnRow(editItem, mainCategoryId) {
  if (!categorySupportsListedProductPrice(mainCategoryId)) return false;
  if (editItem.sourceCollection === "products") return true;
  if (editItem.sourceCollection === "inspiration_gallery") {
    return Boolean(String(editItem.productId ?? "").trim());
  }
  return false;
}

/** Mirrors homeowner Main Gate pillar keys (`products.materialPricesByPillar`). */
const MAIN_GATE_EDIT_PILLAR_FIELDS = [
  { id: "with_ms_pillar", label: "With MS Pillar" },
  { id: "without_ms_pillar", label: "Without MS Pillar" },
  { id: "automatic", label: "Automatic (Fixed Add-on)" },
];

function isMainGateMaterialRow(mainCategoryId, subCategoryId) {
  return (
    String(mainCategoryId ?? "").trim() === "doors_gate" &&
    String(subCategoryId ?? "").trim() === "main_gate"
  );
}

function isMainGateProductPriceRow(row) {
  return promotedCategoryForGalleryRow(row)?.id === "main_gate";
}

function emptyMainGateMaterialPillarInputs() {
  return Object.fromEntries(MAIN_GATE_EDIT_PILLAR_FIELDS.map((o) => [o.id, ""]));
}

function formatMaterialPriceBadge(row) {
  const listed = normalizeListedProductPrice(row.price);
  if (listed != null && listed > 0) {
    return `PKR ${listed.toLocaleString()}`;
  }
  const pillars = row.materialPricesByPillar;
  const isMainGate = isMainGateMaterialRow(row.categoryId, row.subCategoryId);
  if (isMainGate && pillars && typeof pillars === "object") {
    const perSqftVals = [pillars.with_ms_pillar, pillars.without_ms_pillar].filter(
      (v) => typeof v === "number" && !Number.isNaN(v) && v >= 0,
    );
    const automatic = pillars.automatic;
    if (perSqftVals.length || (typeof automatic === "number" && automatic >= 0)) {
      const min = perSqftVals.length ? Math.min(...perSqftVals) : null;
      const max = perSqftVals.length ? Math.max(...perSqftVals) : null;
      const text = min == null ? "—" : min === max ? min.toLocaleString() : `${min.toLocaleString()}–${max.toLocaleString()}`;
      const addOn = typeof automatic === "number" && automatic >= 0 ? ` · Auto +PKR ${automatic.toLocaleString()}` : "";
      return `Material · PKR/SFT ${text}${addOn}`;
    }
  }
  const mp = normalizeMaterialPricePerSqft(row.materialPricePerSqft);
  if (mp == null) return null;
  return `Material · PKR/SFT ${mp.toLocaleString()}`;
}

function mergeGalleryProductPrices(rows, products) {
  const productsById = new Map(
    products
      .map((product) => [String(product.sourceDocId ?? product.productId ?? "").trim(), product])
      .filter(([productId]) => Boolean(productId)),
  );
  return rows.map((row) => {
    const product = productsById.get(String(row.productId ?? "").trim());
    if (!product) return row;
    return {
      ...row,
      price: product.price,
      materialPricePerSqft: product.materialPricePerSqft,
      materialPricesByPillar: product.materialPricesByPillar,
    };
  });
}

function linkedProductIdFromRow(row) {
  if (!row) return "";
  if (row.sourceCollection === "products") return String(row.sourceDocId ?? "").trim();
  return String(row.productId ?? "").trim();
}

function productPriceRowKey(row) {
  return (
    linkedProductIdFromRow(row) ||
    `${String(row?.sourceCollection ?? "gallery")}:${String(row?.sourceDocId ?? row?.id ?? "")}`
  );
}

function productPriceDraftFromRow(row) {
  const pillars = normalizeMaterialPricesByPillar(row?.materialPricesByPillar);
  const perSqft = normalizeMaterialPricePerSqft(row?.materialPricePerSqft);
  return {
    automatic: pillars.automatic == null ? "" : String(pillars.automatic),
    with_ms_pillar: pillars.with_ms_pillar == null ? "" : String(pillars.with_ms_pillar),
    without_ms_pillar: pillars.without_ms_pillar == null ? "" : String(pillars.without_ms_pillar),
    perSqft: perSqft == null ? "" : String(perSqft),
  };
}

function productPriceRowHasSavedPrice(row) {
  if (isMainGateProductPriceRow(row)) {
    const pillars = normalizeMaterialPricesByPillar(row?.materialPricesByPillar);
    const hasPillarPrice = MAIN_GATE_EDIT_PILLAR_FIELDS.some(
      ({ id }) => typeof pillars[id] === "number" && Number.isFinite(pillars[id]) && pillars[id] > 0,
    );
    const legacy = normalizeMaterialPricePerSqft(row?.materialPricePerSqft);
    return hasPillarPrice || (legacy != null && legacy > 0);
  }
  const perSqft = normalizeMaterialPricePerSqft(row?.materialPricePerSqft);
  return perSqft != null && perSqft > 0;
}

/** Shared inputs/selects/textarea in the edit modal (aligned single-column layout). */
const igEditFieldClass =
  "w-full min-w-0 rounded-[10px] border border-[var(--admin-border)] bg-white px-3 py-2.5 text-sm text-[var(--admin-text)] shadow-[inset_0_1px_1px_rgba(22,34,42,0.04)] outline-none transition focus:border-[rgba(63,127,98,0.65)] focus:shadow-[0_0_0_3px_rgba(63,127,98,0.18)] disabled:cursor-not-allowed disabled:opacity-60";

const igEditLabelClass = "text-sm font-medium text-[var(--admin-text)]";

/**
 * Stable key per slide — remount `<img>` on each index/url so the decoder does not
 * keep drawing the previous bitmap while a new heavy `src` (e.g. long data: URLs)
 * is still decoding.
 */
function inspirationLightboxSlideKey(urls, index) {
  const s = String(urls?.[index] ?? "");
  if (!s) return `empty:${index}`;
  let h = 0;
  const probe = `${s.slice(0, 64)}\0${s.slice(-64)}\0${s.length}`;
  for (let i = 0; i < probe.length; i++) {
    h = (Math.imul(31, h) + probe.charCodeAt(i)) | 0;
  }
  return `${index}:${s.length}:${h}`;
}

const LIGHTBOX_MIN_ZOOM = 0.5;
const LIGHTBOX_MAX_ZOOM = 4;
const LIGHTBOX_ZOOM_STEP = 0.25;

function clampLightboxZoom(value) {
  return Math.min(LIGHTBOX_MAX_ZOOM, Math.max(LIGHTBOX_MIN_ZOOM, value));
}

function GalleryImageViewer({ lightbox, setLightbox }) {
  const currentUrl = lightbox.urls[lightbox.index] || "";
  const zoom = Number(lightbox.zoom) || 1;
  const hasMultiple = lightbox.urls.length > 1;
  const stageRef = useRef(null);
  const zoomCenterRef = useRef(null);

  useEffect(() => {
    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    return () => {
      document.body.style.overflow = previousOverflow;
    };
  }, []);

  useEffect(() => {
    const stage = stageRef.current;
    const center = zoomCenterRef.current;
    if (!stage || !center) return;

    const animationFrame = window.requestAnimationFrame(() => {
      stage.scrollLeft = center.x * stage.scrollWidth - stage.clientWidth / 2;
      stage.scrollTop = center.y * stage.scrollHeight - stage.clientHeight / 2;
      zoomCenterRef.current = null;
    });

    return () => window.cancelAnimationFrame(animationFrame);
  }, [zoom]);

  function changeSlide(delta) {
    setLightbox((current) =>
      current
        ? {
            ...current,
            index: (current.index + delta + current.urls.length) % current.urls.length,
            zoom: 1,
          }
        : current,
    );
  }

  function changeZoom(delta) {
    const stage = stageRef.current;
    if (stage) {
      zoomCenterRef.current = {
        x: (stage.scrollLeft + stage.clientWidth / 2) / Math.max(stage.scrollWidth, 1),
        y: (stage.scrollTop + stage.clientHeight / 2) / Math.max(stage.scrollHeight, 1),
      };
    }
    setLightbox((current) =>
      current
        ? { ...current, zoom: clampLightboxZoom((Number(current.zoom) || 1) + delta) }
        : current,
    );
  }

  return (
    <div
      className="ig-viewer"
      role="dialog"
      aria-modal="true"
      aria-label="Product image viewer"
    >
      <header className="ig-viewer-toolbar">
        <div className="ig-viewer-heading">
          <strong>{lightbox.title || "Product image"}</strong>
          <span className="tabular-nums">{lightbox.index + 1} of {lightbox.urls.length}</span>
        </div>
        <div className="ig-viewer-actions" aria-label="Image controls">
          <button type="button" title="Zoom out (-)" aria-label="Zoom out" onClick={() => changeZoom(-LIGHTBOX_ZOOM_STEP)} disabled={zoom <= LIGHTBOX_MIN_ZOOM}>−</button>
          <span className="ig-viewer-zoom-value">{Math.round(zoom * 100)}%</span>
          <button type="button" title="Zoom in (+)" aria-label="Zoom in" onClick={() => changeZoom(LIGHTBOX_ZOOM_STEP)} disabled={zoom >= LIGHTBOX_MAX_ZOOM}>+</button>
          <button type="button" title="Fit image (0)" aria-label="Reset zoom to fit image" onClick={() => setLightbox((current) => current ? { ...current, zoom: 1 } : current)}>Fit</button>
          <a href={currentUrl} target="_blank" rel="noreferrer" title="Open original image" aria-label="Open original image">↗</a>
          <a href={currentUrl} download target="_blank" rel="noreferrer" title="Download image" aria-label="Download image">↓</a>
          <button type="button" className="ig-viewer-close" title="Close (Esc)" aria-label="Close image viewer" onClick={() => setLightbox(null)}>×</button>
        </div>
      </header>

      <main
        ref={stageRef}
        className="ig-viewer-stage"
        onWheel={(event) => {
          if (!event.ctrlKey && !event.metaKey) return;
          event.preventDefault();
          changeZoom(event.deltaY < 0 ? LIGHTBOX_ZOOM_STEP : -LIGHTBOX_ZOOM_STEP);
        }}
      >
        <div
          className="ig-viewer-canvas"
          style={{
            width: `${Math.max(1, zoom) * 100}%`,
            height: `${Math.max(1, zoom) * 100}%`,
          }}
        >
          <img
            key={inspirationLightboxSlideKey(lightbox.urls, lightbox.index)}
            src={currentUrl}
            alt={lightbox.title || "Product image"}
            loading="eager"
            decoding="async"
            draggable={false}
            className="ig-viewer-image"
            style={{
              width: `${Math.min(1, zoom) * 100}%`,
              height: `${Math.min(1, zoom) * 100}%`,
              maxWidth: "none",
              maxHeight: "none",
            }}
          />
        </div>

        {hasMultiple ? (
          <>
            <button type="button" className="ig-viewer-arrow ig-viewer-arrow-left" title="Previous image (Left arrow)" aria-label="Previous image" onClick={() => changeSlide(-1)}>‹</button>
            <button type="button" className="ig-viewer-arrow ig-viewer-arrow-right" title="Next image (Right arrow)" aria-label="Next image" onClick={() => changeSlide(1)}>›</button>
          </>
        ) : null}
      </main>

      {hasMultiple ? (
        <footer className="ig-viewer-filmstrip" aria-label="Product images">
          {lightbox.urls.map((url, index) => (
            <button
              type="button"
              key={inspirationLightboxSlideKey(lightbox.urls, index)}
              className={index === lightbox.index ? "ig-viewer-thumb ig-viewer-thumb-active" : "ig-viewer-thumb"}
              onClick={() => setLightbox((current) => current ? { ...current, index, zoom: 1 } : current)}
              aria-label={`Show image ${index + 1}`}
              aria-current={index === lightbox.index ? "true" : undefined}
            >
              <img src={url} alt="" loading="lazy" decoding="async" />
              <span>{index + 1}</span>
            </button>
          ))}
        </footer>
      ) : null}
    </div>
  );
}

function moveGalleryThumbOrder(list, fromIndex, toIndex) {
  if (fromIndex === toIndex) return list;
  const next = [...list];
  const [removed] = next.splice(fromIndex, 1);
  next.splice(toIndex, 0, removed);
  return next;
}

/** @param {{ urls: string[]; disabled?: boolean; onReorder: (next: string[]) => void; onDelete?: (index: number) => void; onSetMain?: (index: number) => void; showArchitectureLocks?: boolean; lockByUrl?: Record<string, boolean>; onToggleLayoutLock?: (url: string) => void }} props */
function GalleryEditDraggableThumbnails({
  urls,
  disabled,
  onReorder,
  onDelete,
  onSetMain,
  showArchitectureLocks,
  lockByUrl,
  onToggleLayoutLock,
}) {
  const dragIndexRef = useRef(null);
  const pointerDragRef = useRef({ index: -1, startX: 0, startY: 0, moved: false });
  const [dragIndex, setDragIndex] = useState(-1);
  const [dropIndex, setDropIndex] = useState(-1);
  const [dragGhost, setDragGhost] = useState(null);

  function clearDragState() {
    dragIndexRef.current = null;
    pointerDragRef.current = { index: -1, startX: 0, startY: 0, moved: false };
    setDragIndex(-1);
    setDropIndex(-1);
    setDragGhost(null);
  }

  function updatePointerDrag(event) {
    const drag = pointerDragRef.current;
    if (drag.index < 0) return;
    const dx = Math.abs(event.clientX - drag.startX);
    const dy = Math.abs(event.clientY - drag.startY);
    const moved = drag.moved || dx > 5 || dy > 5;
    pointerDragRef.current = { ...drag, moved };
    setDragGhost({ x: event.clientX, y: event.clientY });
    const target = document
      .elementFromPoint(event.clientX, event.clientY)
      ?.closest?.("[data-gallery-edit-thumb-index]");
    const targetIndex = Number.parseInt(
      target?.getAttribute?.("data-gallery-edit-thumb-index") ?? "",
      10,
    );
    setDropIndex(Number.isNaN(targetIndex) ? drag.index : targetIndex);
  }

  function finishPointerDrag(event) {
    const drag = pointerDragRef.current;
    if (drag.index < 0) return;
    const target = document
      .elementFromPoint(event.clientX, event.clientY)
      ?.closest?.("[data-gallery-edit-thumb-index]");
    const targetIndex = Number.parseInt(
      target?.getAttribute?.("data-gallery-edit-thumb-index") ?? "",
      10,
    );
    if (drag.moved && !Number.isNaN(targetIndex) && targetIndex !== drag.index) {
      onReorder(moveGalleryThumbOrder(urls, drag.index, targetIndex));
    }
    clearDragState();
  }

  useEffect(() => {
    if (dragIndex < 0) return undefined;
    window.addEventListener("pointermove", updatePointerDrag);
    window.addEventListener("pointerup", finishPointerDrag);
    window.addEventListener("pointercancel", finishPointerDrag);
    return () => {
      window.removeEventListener("pointermove", updatePointerDrag);
      window.removeEventListener("pointerup", finishPointerDrag);
      window.removeEventListener("pointercancel", finishPointerDrag);
    };
  // Pointer completion reads the latest drag data from refs and current URLs.
  // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [dragIndex, urls]);

  if (!urls.length) return null;
  return (
    <div className="mb-4 flex flex-wrap gap-2">
      {urls.map((u, i) => (
        <div
          key={inspirationLightboxSlideKey(urls, i)}
          data-gallery-edit-thumb-index={i}
          draggable={!disabled}
          onPointerDown={(e) => {
            if (disabled || e.button !== 0) return;
            pointerDragRef.current = { index: i, startX: e.clientX, startY: e.clientY, moved: false };
            setDragIndex(i);
            setDropIndex(i);
            setDragGhost({ x: e.clientX, y: e.clientY });
          }}
          onPointerEnter={() => {
            if (!disabled && dragIndex >= 0) setDropIndex(i);
          }}
          title="Drag to reorder — first photo is the hero"
          onDragStart={(e) => {
            dragIndexRef.current = i;
            setDragIndex(i);
            setDropIndex(i);
            e.dataTransfer.effectAllowed = "move";
            e.dataTransfer.setData("text/plain", String(i));
          }}
          onDragEnd={() => {
            clearDragState();
          }}
          onDragOver={(e) => {
            e.preventDefault();
            e.dataTransfer.dropEffect = "move";
            setDropIndex(i);
          }}
          onDrop={(e) => {
            e.preventDefault();
            const raw = e.dataTransfer.getData("text/plain");
            const parsed = Number.parseInt(raw, 10);
            const from = dragIndexRef.current ?? (Number.isNaN(parsed) ? null : parsed);
            if (from == null || from === i) return;
            onReorder(moveGalleryThumbOrder(urls, from, i));
            clearDragState();
          }}
          className={`group relative flex h-24 w-24 shrink-0 flex-col overflow-hidden rounded-[10px] border border-[var(--admin-border)] bg-white shadow-sm ${
            disabled
              ? "cursor-not-allowed opacity-60"
              : "cursor-grab active:cursor-grabbing"
          } ${dragIndex === i ? "opacity-40" : ""} ${
            dropIndex === i && dragIndex >= 0 ? "ring-2 ring-[var(--admin-accent)] ring-offset-2" : ""
          }`}
        >
          <span className="pointer-events-none absolute left-1 top-1 z-10 rounded bg-black/70 px-1.5 py-0.5 text-[10px] font-bold tabular-nums text-white">
            {i === 0 ? "Main" : i + 1}
          </span>
          <img
            src={u}
            alt=""
            className="h-full w-full bg-white object-contain"
            draggable={false}
            loading="lazy"
            decoding="async"
          />
          {typeof onDelete === "function" && urls.length > 1 ? (
            <button
              type="button"
              className="absolute right-1 top-1 z-20 flex h-6 w-6 items-center justify-center rounded-md bg-red-600 text-xs font-bold text-white shadow-sm transition hover:bg-red-700 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white"
              title="Remove this image"
              aria-label={`Remove image ${i + 1}`}
              disabled={disabled}
              onPointerDown={(e) => e.stopPropagation()}
              onClick={(e) => {
                e.preventDefault();
                e.stopPropagation();
                onDelete(i);
              }}
            >
              ×
            </button>
          ) : null}
          {i > 0 && typeof onSetMain === "function" ? (
            <button
              type="button"
              className="absolute bottom-1 left-1 z-20 inline-flex h-6 items-center gap-1 rounded-md bg-black/75 px-2 text-[10px] font-semibold text-white shadow-sm transition hover:bg-black focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white"
              title="Set as main thumbnail"
              aria-label={`Set image ${i + 1} as main thumbnail`}
              disabled={disabled}
              onPointerDown={(e) => e.stopPropagation()}
              onClick={(e) => {
                e.preventDefault();
                e.stopPropagation();
                onSetMain(i);
              }}
            >
              ★ Main
            </button>
          ) : null}
          {showArchitectureLocks && i > 0 && typeof onToggleLayoutLock === "function" ? (
            <button
              type="button"
              className="photo-thumb-lock-toggle"
              title={
                lockByUrl?.[u]
                  ? "Locked: homeowner sees heavy blur until payment proof"
                  : "Unlocked: visible before checkout"
              }
              aria-pressed={!!lockByUrl?.[u]}
              aria-label={
                lockByUrl?.[u] ? "Image locked behind purchase gate" : "Image does not require purchase gate"
              }
              disabled={disabled}
              onClick={(e) => {
                e.preventDefault();
                e.stopPropagation();
                onToggleLayoutLock(u);
              }}
            >
              {lockByUrl?.[u] ? "🔒" : "🔓"}
            </button>
          ) : null}
        </div>
      ))}
      {dragIndex >= 0 && dragGhost ? (
        <div
          className="pointer-events-none fixed z-[9999] h-24 w-24 -translate-x-1/2 -translate-y-1/2 overflow-hidden rounded-[10px] border-2 border-[var(--admin-accent)] bg-white shadow-2xl"
          style={{ left: dragGhost.x, top: dragGhost.y }}
          aria-hidden
        >
          <img src={urls[dragIndex]} alt="" className="h-full w-full bg-white object-contain" draggable={false} />
        </div>
      ) : null}
    </div>
  );
}

function InspirationGalleryManagePage() {
  const INITIAL_VISIBLE_GALLERY_ITEMS = 24;
  const GALLERY_ITEMS_PER_BATCH = 24;
  const { userProfile } = useOutletContext() ?? {};
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);
  const [loadingMore, setLoadingMore] = useState(false);
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");
  const [search, setSearch] = useState("");
  const [categoryFilter, setCategoryFilter] = useState("");
  const [subCategoryFilter, setSubCategoryFilter] = useState("");
  const [tagFilters, setTagFilters] = useState([]);
  const [taxonomy, setTaxonomy] = useState(null);
  const [tagsByScope, setTagsByScope] = useState([]);
  const [editItem, setEditItem] = useState(null);
  const [deleteItem, setDeleteItem] = useState(null);
  /** Full-screen image preview (supports multiple images when linked product has slots). */
  const [lightbox, setLightbox] = useState(null);
  /** Ordered image URLs while editing; drag thumbnails to reorder, saved to product + mirrored gallery docs. */
  const [editGalleryImageOrder, setEditGalleryImageOrder] = useState([]);
  const editGalleryOrderBaselineRef = useRef(/** @type {string[]} */ ([]));
  /** Architecture non-hero slots: keyed by thumbnail URL (`lockedUntilPurchase` on linked product slide). */
  const [editArchLockByUrl, setEditArchLockByUrl] = useState(() => (/** @type {Record<string, boolean>} */ ({})));
  const editArchLockBaselineRef = useRef(/** @type {Record<string, boolean>} */ ({}));
  const editModalOpenGenerationRef = useRef(0);
  /** @type {React.MutableRefObject<HTMLInputElement | null>} */
  const selectAllFilteredRef = useRef(null);
  /** Checkbox selection keyed by gallery row id (`row.id`). */
  const [selectedIds, setSelectedIds] = useState(() => ({}));
  const [bulkDeleteOpen, setBulkDeleteOpen] = useState(false);
  const [productPricesOpen, setProductPricesOpen] = useState(false);
  const [pricingItems, setPricingItems] = useState([]);
  const [pricingItemsLoaded, setPricingItemsLoaded] = useState("");
  const [pricingItemsLoading, setPricingItemsLoading] = useState(false);
  const [productPriceDrafts, setProductPriceDrafts] = useState(() => ({}));
  const [productPriceSavingId, setProductPriceSavingId] = useState("");
  const [saving, setSaving] = useState(false);
  const [syncing, setSyncing] = useState(false);
  const [replacePreviewUrl, setReplacePreviewUrl] = useState("");
  const [workingDrawingPreviewUrl, setWorkingDrawingPreviewUrl] = useState("");
  const [visibleCount, setVisibleCount] = useState(INITIAL_VISIBLE_GALLERY_ITEMS);
  const [editForm, setEditForm] = useState({
    title: "",
    description: "",
    descriptionHtml: "",
    mainCategoryId: "",
    subCategoryId: "",
    categoryTagsText: "",
    searchKeywordsText: "",
    status: "active",
    targetHomeowner: true,
    targetFabricator: false,
    replaceFile: null,
    workingDrawingFile: null,
    workingDrawingUrl: "",
    materialPricePerSqft: "",
    materialPricesByPillar: emptyMainGateMaterialPillarInputs(),
    windowPanelCount: null,
    windowGlazingAvailability: "",
    windowGeorgianBar: "",
    windowMeshAvailability: "",
    productPrice: "",
  });

  const loadItems = useCallback(async () => {
    setLoading(true);
    setLoadingMore(false);
    setError("");
    try {
      const galleryCountPromise = countInspirationGalleryItems();
      const initialList = await listInspirationGalleryItems(INITIAL_GALLERY_FETCH_ITEMS, {
        includeProducts: false,
        hydrateLinkedProducts: true,
      });
      setItems(initialList);
      setLoading(false);

      const galleryCount = await galleryCountPromise;
      if (galleryCount > initialList.length) {
        setLoadingMore(true);
        try {
          const completeList = await listInspirationGalleryItems(Math.max(galleryCount, initialList.length), {
            includeProducts: false,
            hydrateLinkedProducts: false,
          });
          setItems(completeList);
        } catch (err) {
          setError(toFriendlyError(err, "Gallery loaded, but the remaining designs could not be refreshed."));
        } finally {
          setLoadingMore(false);
        }
      }

      setPricingItemsLoading(true);
      setPricingItems([]);
      try {
        const products = await listProductsForPriceManagement(5000, {
          onBatch: (batch, loadedCount) => {
            setItems((current) => mergeGalleryProductPrices(current, batch));
            setPricingItems((current) => (loadedCount === batch.length ? batch : [...current, ...batch]));
          },
        });
        setItems((current) => mergeGalleryProductPrices(current, products));
        setPricingItems(products);
        setPricingItemsLoaded("direct_products_v2");
      } catch (err) {
        setError(toFriendlyError(err, "Gallery loaded, but product prices could not be refreshed."));
      } finally {
        setPricingItemsLoading(false);
      }
    } catch (err) {
      setError(toFriendlyError(err, "Failed to load gallery."));
    } finally {
      setLoading(false);
    }
  }, []);

  const loadPricingItems = useCallback(async () => {
    setPricingItemsLoading(true);
    setPricingItems([]);
    setError("");
    try {
      const list = await listProductsForPriceManagement(5000, {
        onBatch: (batch, loadedCount) => {
          setPricingItems((current) => (loadedCount === batch.length ? batch : [...current, ...batch]));
        },
      });
      setPricingItems(list);
      setPricingItemsLoaded("direct_products_v2");
    } catch (err) {
      setError(toFriendlyError(err, "Failed to load product prices."));
    } finally {
      setPricingItemsLoading(false);
    }
  }, []);

  useEffect(() => {
    loadItems();
  }, [loadItems]);

  useEffect(() => {
    if (productPricesOpen && pricingItemsLoaded !== "direct_products_v2" && !pricingItemsLoading) {
      loadPricingItems();
    }
  }, [productPricesOpen, pricingItemsLoaded, pricingItemsLoading, loadPricingItems]);

  useEffect(() => {
    let cancelled = false;
    (async () => {
      try {
        const view = await getHomeownerCategoriesAdminView();
        if (cancelled || !view) return;
        setTaxonomy({
          mainCategories: view.mainCategories,
          subCategoriesByMain: view.subCategoriesByMain,
          tagsByMainCategory: view.tagsByMainCategory,
        });
        setTagsByScope(view.tagsByScope ?? []);
      } catch {
        if (!cancelled) {
          setTaxonomy(null);
          setTagsByScope([]);
        }
      }
    })();
    return () => {
      cancelled = true;
    };
  }, []);

  useEffect(() => {
    return () => {
      if (replacePreviewUrl.startsWith("blob:")) {
        URL.revokeObjectURL(replacePreviewUrl);
      }
    };
  }, [replacePreviewUrl]);

  useEffect(() => {
    return () => {
      if (workingDrawingPreviewUrl.startsWith("blob:")) {
        URL.revokeObjectURL(workingDrawingPreviewUrl);
      }
    };
  }, [workingDrawingPreviewUrl]);

  useEffect(() => {
    if (!lightbox) return undefined;
    function onKeyDown(e) {
      if (e.key === "Escape") setLightbox(null);
      if (e.key === "ArrowLeft" && lightbox.urls.length > 1) {
        e.preventDefault();
        setLightbox((lb) =>
          lb ? { ...lb, index: (lb.index + lb.urls.length - 1) % lb.urls.length, zoom: 1 } : lb,
        );
      }
      if (e.key === "ArrowRight" && lightbox.urls.length > 1) {
        e.preventDefault();
        setLightbox((lb) =>
          lb ? { ...lb, index: (lb.index + 1) % lb.urls.length, zoom: 1 } : lb,
        );
      }
      if (e.key === "+" || e.key === "=") {
        e.preventDefault();
        setLightbox((lb) => lb ? { ...lb, zoom: clampLightboxZoom((Number(lb.zoom) || 1) + LIGHTBOX_ZOOM_STEP) } : lb);
      }
      if (e.key === "-") {
        e.preventDefault();
        setLightbox((lb) => lb ? { ...lb, zoom: clampLightboxZoom((Number(lb.zoom) || 1) - LIGHTBOX_ZOOM_STEP) } : lb);
      }
      if (e.key === "0") {
        e.preventDefault();
        setLightbox((lb) => lb ? { ...lb, zoom: 1 } : lb);
      }
    }
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [lightbox]);

  useEffect(() => {
    if (!lightbox?.urls?.length || lightbox.urls.length < 2) return;
    const { urls } = lightbox;
    const ix = Math.max(0, Math.min(lightbox.index, urls.length - 1));
    const n = urls.length;
    const neighborIdx = [(ix + 1) % n, (ix + n - 1) % n];
    neighborIdx.forEach((i) => {
      const href = urls[i];
      if (!href) return;
      const pre = new Image();
      pre.decoding = "async";
      pre.src = href;
    });
  }, [lightbox]);

  const mainCategories = taxonomy?.mainCategories ?? [];
  const subCategories = useMemo(() => {
    if (!editForm.mainCategoryId) return [];
    return taxonomy?.subCategoriesByMain?.[editForm.mainCategoryId] ?? [];
  }, [taxonomy, editForm.mainCategoryId]);
  const editPromotedCategory = useMemo(
    () =>
      homeownerPromotedCategoryForStorage(
        editForm.mainCategoryId,
        editForm.subCategoryId,
      ),
    [editForm.mainCategoryId, editForm.subCategoryId],
  );
  const editSubCategoryLabel = useMemo(
    () => subCategories.find((item) => item.id === editForm.subCategoryId)?.label ?? editItem?.subCategory ?? "",
    [editForm.subCategoryId, editItem?.subCategory, subCategories],
  );
  const editCategoryTagGroups = useMemo(
    () =>
      draftCategoryDisplayTagGroups(
        editPromotedCategory?.id,
        editForm.subCategoryId,
        editSubCategoryLabel,
      ),
    [editForm.subCategoryId, editPromotedCategory?.id, editSubCategoryLabel],
  );
  const selectedEditCategoryTags = useMemo(
    () => parseTagsInput(editForm.categoryTagsText),
    [editForm.categoryTagsText],
  );

  /** Sub-categories for the gallery filter row (driven by selected main category). */
  const filterSubCategoryOptions = useMemo(() => {
    if (!categoryFilter || categoryFilter === "__empty_cat__") return [];
    const promoted = homeownerPromotedCategory(categoryFilter);
    if (promoted?.subCategoryId) return [];
    return taxonomy?.subCategoriesByMain?.[promoted?.categoryId ?? categoryFilter] ?? [];
  }, [taxonomy, categoryFilter]);

  const editLinkedProductId = useMemo(() => {
    if (!editItem) return "";
    return editItem.sourceCollection === "products"
      ? String(editItem.sourceDocId ?? "").trim()
      : String(editItem.productId ?? "").trim();
  }, [editItem]);

  /** Linked product exists, multi-slide gallery, and category is Architecture (matches homeowner blur gates). */
  const showArchitectureLockControlsInEdit = useMemo(() => {
    if (!editLinkedProductId || editGalleryImageOrder.length <= 1) return false;
    return categorySupportsListedProductPrice(editForm.mainCategoryId);
  }, [editLinkedProductId, editGalleryImageOrder.length, editForm.mainCategoryId]);

  useEffect(() => {
    if (!editItem || !editLinkedProductId) return;
    if (!categorySupportsListedProductPrice(editForm.mainCategoryId)) {
      setEditArchLockByUrl({});
      editArchLockBaselineRef.current = {};
      return;
    }
    if (editGalleryImageOrder.length <= 1) return;

    let cancelled = false;
    (async () => {
      try {
        const locks = await getArchitectureLayoutLockMap(editLinkedProductId, editGalleryImageOrder);
        if (cancelled) return;
        setEditArchLockByUrl((prev) => {
          const base = editArchLockBaselineRef.current ?? {};
          if (Object.keys(base).length > 0) return prev;
          editArchLockBaselineRef.current = { ...locks };
          return { ...locks };
        });
      } catch {
        /* ignore */
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [editItem, editLinkedProductId, editForm.mainCategoryId, editGalleryImageOrder]);

  useEffect(() => {
    setSubCategoryFilter("");
  }, [categoryFilter]);

  const tagOptions = useMemo(
    () =>
      resolveGalleryFilterTagOptions({
        categoryFilter,
        subCategoryFilter,
        filterSubCategoryOptions,
        tagsByScope,
        tagsByMainCategory: taxonomy?.tagsByMainCategory,
        items,
      }),
    [
      categoryFilter,
      subCategoryFilter,
      filterSubCategoryOptions,
      tagsByScope,
      taxonomy?.tagsByMainCategory,
      items,
    ],
  );

  useEffect(() => {
    setTagFilters((prev) => prev.filter((t) => tagOptions.includes(t)));
  }, [tagOptions]);

  const deferredSearch = useDeferredValue(search);
  const filteredItems = useMemo(() => {
    const q = deferredSearch.trim().toLowerCase();
    return items
      .filter((row) => {
        if (!rowMatchesGalleryCategoryFilter(row, categoryFilter)) return false;
        if (!rowMatchesGallerySubCategoryFilter(row, categoryFilter, subCategoryFilter, filterSubCategoryOptions))
          return false;
        if (tagFilters.length) {
          const rowTags = new Set((row.categoryTags ?? []).filter(Boolean));
          const hasAny = tagFilters.some((selectedTag) => rowTags.has(selectedTag));
          if (!hasAny) return false;
        }
        if (!q) return true;
        if (row.title.toLowerCase().includes(q)) return true;
        if (row.category.toLowerCase().includes(q)) return true;
        if (row.subCategory.toLowerCase().includes(q)) return true;
        if ((row.categoryTags ?? []).some((t) => t.toLowerCase().includes(q))) return true;
        if ((row.searchKeywords ?? row.tags ?? []).some((t) => t.toLowerCase().includes(q))) return true;
        return false;
      })
      .sort(compareGalleryTitles);
  }, [items, deferredSearch, categoryFilter, subCategoryFilter, filterSubCategoryOptions, tagFilters]);

  useEffect(() => {
    setVisibleCount(INITIAL_VISIBLE_GALLERY_ITEMS);
  }, [deferredSearch, categoryFilter, subCategoryFilter, tagFilters, items.length]);

  useEffect(() => {
    if (filteredItems.length <= visibleCount) return undefined;
    const timer = window.setTimeout(() => {
      startTransition(() => {
        setVisibleCount((prev) => Math.min(filteredItems.length, prev + GALLERY_ITEMS_PER_BATCH));
      });
    }, 120);
    return () => window.clearTimeout(timer);
  }, [filteredItems.length, visibleCount]);

  const visibleItems = useMemo(
    () => filteredItems.slice(0, visibleCount),
    [filteredItems, visibleCount],
  );

  const productPriceRows = useMemo(() => {
    const productsById = new Map();
    for (const product of pricingItems) {
      const productId = linkedProductIdFromRow(product);
      if (productId) productsById.set(productId, product);
    }

    const selectedPromoted = homeownerPromotedCategory(categoryFilter);
    const uniqueRows = new Map();
    for (const galleryRow of filteredItems) {
      const promoted = selectedPromoted ?? promotedCategoryForGalleryRow(galleryRow);
      if (!promoted || PRODUCT_MATERIAL_PRICING_EXCLUDED_PROMOTED_IDS.has(promoted.id)) continue;
      const linkedProduct = productsById.get(String(galleryRow.productId ?? "").trim());
      const row = linkedProduct
        ? {
            ...galleryRow,
            productId: linkedProduct.sourceDocId,
            materialPricePerSqft: linkedProduct.materialPricePerSqft,
            materialPricesByPillar: linkedProduct.materialPricesByPillar,
          }
        : galleryRow;
      const key = productPriceRowKey(row);
      if (!key || uniqueRows.has(key)) continue;
      uniqueRows.set(key, row);
    }
    return [...uniqueRows.values()].sort((a, b) =>
      String(a.title ?? "").localeCompare(String(b.title ?? "")),
    );
  }, [filteredItems, pricingItems, categoryFilter]);

  const productPriceTableHasMainGates = useMemo(
    () => productPriceRows.some((row) => isMainGateProductPriceRow(row)),
    [productPriceRows],
  );
  const productPriceTableHasPerSqft = useMemo(
    () => productPriceRows.some((row) => !isMainGateProductPriceRow(row)),
    [productPriceRows],
  );

  const updateProductPriceDraft = useCallback((row, field, value) => {
    const productId = productPriceRowKey(row);
    if (!productId) return;
    setProductPriceDrafts((current) => ({
      ...current,
      [productId]: {
        ...productPriceDraftFromRow(row),
        ...(current[productId] ?? {}),
        [field]: value,
      },
    }));
  }, []);

  const selectedRows = useMemo(() => {
    const chosen = Object.entries(selectedIds)
      .filter(([, v]) => v)
      .map(([id]) => id);
    if (!chosen.length) return [];
    const set = new Set(chosen);
    return items.filter((r) => set.has(r.id));
  }, [items, selectedIds]);

  const filteredSelectedCount = useMemo(
    () => filteredItems.reduce((acc, r) => acc + (selectedIds[r.id] ? 1 : 0), 0),
    [filteredItems, selectedIds],
  );

  const selectionCount = selectedRows.length;
  const allFilteredSelected =
    filteredItems.length > 0 && filteredSelectedCount === filteredItems.length;

  useEffect(() => {
    const el = selectAllFilteredRef.current;
    if (!el) return;
    el.indeterminate =
      filteredSelectedCount > 0 && filteredSelectedCount < filteredItems.length;
  }, [filteredSelectedCount, filteredItems.length]);

  useEffect(() => {
    const valid = new Set(items.map((r) => r.id));
    setSelectedIds((prev) => {
      let changed = false;
      const next = { ...prev };
      for (const id of Object.keys(next)) {
        if (!valid.has(id)) {
          delete next[id];
          changed = true;
        }
      }
      return changed ? next : prev;
    });
  }, [items]);

  const toggleSelectAllFiltered = useCallback(
    /** @param {boolean} checked */ (checked) => {
      setSelectedIds((prev) => {
        const next = { ...prev };
        for (const r of filteredItems) {
          if (checked) next[r.id] = true;
          else delete next[r.id];
        }
        return next;
      });
    },
    [filteredItems],
  );

  const clearSelection = useCallback(() => setSelectedIds({}), []);

  /** @param {string} rowId */
  const toggleRowSelected = useCallback((rowId, checked) => {
    setSelectedIds((prev) => {
      const next = { ...prev };
      if (checked) next[rowId] = true;
      else delete next[rowId];
      return next;
    });
  }, []);

  const openEdit = useCallback(async (row) => {
    editModalOpenGenerationRef.current += 1;
    const modalGen = editModalOpenGenerationRef.current;

    const mainId = row.categoryId || "";
    const subId = row.subCategoryId || "";
    const promoted = homeownerPromotedCategoryForStorage(mainId, subId);
    const savedCategoryTags = Array.isArray(row.categoryTags) ? row.categoryTags : [];
    const categoryTags = savedCategoryTags.length
      ? savedCategoryTags
      : selectedDraftCategoryTags(
          row.tags,
          promoted?.id,
          subId,
          row.subCategory || "",
        );
    setEditArchLockByUrl({});
    editArchLockBaselineRef.current = {};
    setEditForm({
      title: row.title,
      description: row.descriptionText || row.description,
      descriptionHtml: row.descriptionHtml || "",
      mainCategoryId: mainId,
      subCategoryId: subId,
      categoryTagsText: categoryTags.join(", "),
      searchKeywordsText: (row.searchKeywords ?? row.tags ?? []).join(", "),
      status: row.status || "active",
      targetHomeowner: row.targetApps.length === 0 || row.targetApps.includes("homeowner"),
      targetFabricator: row.targetApps.includes("fabricator"),
      replaceFile: null,
      workingDrawingFile: null,
      workingDrawingUrl: String(row.workingDrawingUrl ?? "").trim(),
      materialPricePerSqft: (() => {
        const n = normalizeMaterialPricePerSqft(row.materialPricePerSqft);
        return n != null ? String(n) : "";
      })(),
      materialPricesByPillar: (() => {
        const form = emptyMainGateMaterialPillarInputs();
        const p = row.materialPricesByPillar;
        if (!p || typeof p !== "object") return form;
        for (const { id } of MAIN_GATE_EDIT_PILLAR_FIELDS) {
          const v = p[id];
          if (typeof v === "number" && !Number.isNaN(v) && v >= 0) {
            form[id] = String(v);
          }
        }
        return form;
      })(),
      windowPanelCount: parseWindowDraftOptions(row.tags).panelCount,
      windowGlazingAvailability: parseWindowDraftOptions(row.tags).glazingAvailability,
      windowGeorgianBar: parseWindowDraftOptions(row.tags).georgianBar,
      windowMeshAvailability: parseWindowDraftOptions(row.tags).meshAvailability,
      productPrice: (() => {
        const n = normalizeListedProductPrice(row.price);
        return n != null && n > 0 ? String(n) : "";
      })(),
    });
    setEditItem(row);
    const initialOrder =
      Array.isArray(row.galleryImageUrls) && row.galleryImageUrls.length > 0
        ? row.galleryImageUrls.filter(Boolean)
        : row.imageUrl
          ? [String(row.imageUrl).trim()].filter(Boolean)
          : [];
    setEditGalleryImageOrder(initialOrder);
    editGalleryOrderBaselineRef.current = [...initialOrder];
    setReplacePreviewUrl("");
    setWorkingDrawingPreviewUrl(String(row.workingDrawingUrl ?? "").trim());
    setMessage("");
    setError("");

    const linkedPid =
      row.sourceCollection === "products"
        ? String(row.sourceDocId ?? "").trim()
        : String(row.productId ?? "").trim();
    let locks = {};
    if (
      categorySupportsListedProductPrice(mainId) &&
      linkedPid &&
      initialOrder.length > 1
    ) {
      try {
        locks = await getArchitectureLayoutLockMap(linkedPid, initialOrder);
      } catch {
        locks = {};
      }
    }
    if (modalGen !== editModalOpenGenerationRef.current) return;
    setEditArchLockByUrl({ ...locks });
    editArchLockBaselineRef.current = { ...locks };
  }, []);

  function closeEdit() {
    editModalOpenGenerationRef.current += 1;
    if (replacePreviewUrl.startsWith("blob:")) {
      URL.revokeObjectURL(replacePreviewUrl);
    }
    setReplacePreviewUrl("");
    setWorkingDrawingPreviewUrl("");
    setEditItem(null);
    setEditGalleryImageOrder([]);
    editGalleryOrderBaselineRef.current = [];
    setEditArchLockByUrl({});
    editArchLockBaselineRef.current = {};
    setEditForm({
      title: "",
      description: "",
      descriptionHtml: "",
      mainCategoryId: "",
      subCategoryId: "",
      categoryTagsText: "",
      searchKeywordsText: "",
      status: "active",
      targetHomeowner: true,
      targetFabricator: false,
      replaceFile: null,
      workingDrawingFile: null,
      workingDrawingUrl: "",
      materialPricePerSqft: "",
      materialPricesByPillar: emptyMainGateMaterialPillarInputs(),
      windowPanelCount: null,
      windowGlazingAvailability: "",
      windowGeorgianBar: "",
      windowMeshAvailability: "",
      productPrice: "",
    });
  }

  async function onSaveEdit(e) {
    e.preventDefault();
    if (!editItem) return;
    setSaving(true);
    setError("");
    setMessage("");
    try {
      const main = mainCategories.find((c) => c.id === editForm.mainCategoryId);
      const sub = subCategories.find((s) => s.id === editForm.subCategoryId);
      const promoted = homeownerPromotedCategoryForStorage(
        editForm.mainCategoryId,
        editForm.subCategoryId,
      );
      const canonicalStorage = homeownerCanonicalStorageFields(
        promoted?.id,
        {
          subCategoryId: editForm.subCategoryId,
          subCategoryLabel: sub?.label ?? editItem.subCategory ?? "",
        },
      );
      const categoryTags = parseTagsInput(editForm.categoryTagsText);
      const searchKeywords = parseTagsInput(editForm.searchKeywordsText);
      const isWindowEdit = editForm.mainCategoryId === "windows";
      if (isWindowEdit) {
        const missingWindowOptions = validateWindowDraftOptions({
          subCategoryId: editForm.subCategoryId,
          glazingAvailability: editForm.windowGlazingAvailability,
          georgianBar: editForm.windowGeorgianBar,
          panelCount: editForm.windowPanelCount,
          meshAvailability: editForm.windowMeshAvailability,
        });
        if (missingWindowOptions.length) {
          throw new Error(`Complete Windows options: ${missingWindowOptions.join(", ")}.`);
        }
      }
      const windowTags = isWindowEdit
        ? buildWindowDraftTags(searchKeywords, {
            subCategoryId: editForm.subCategoryId,
            glazingAvailability: editForm.windowGlazingAvailability,
            georgianBar: editForm.windowGeorgianBar,
            panelCount: editForm.windowPanelCount,
            meshAvailability: editForm.windowMeshAvailability,
          })
        : searchKeywords;
      const tags = withHomeownerCategoryContractTags(windowTags, {
        promotedId: promoted?.id,
        categoryId: editForm.mainCategoryId,
        subCategoryId: editForm.subCategoryId,
      });
      const targetApps = [];
      if (editForm.targetHomeowner) targetApps.push("homeowner");
      if (editForm.targetFabricator) targetApps.push("fabricator");
      if (!targetApps.length) targetApps.push("homeowner");

      const prevMat = categorySupportsMaterialPrice(editItem.categoryId, editItem.subCategoryId);
      const nextMat = categorySupportsMaterialPrice(editForm.mainCategoryId, editForm.subCategoryId);
      const nextMainGate = isMainGateMaterialRow(editForm.mainCategoryId, editForm.subCategoryId);

      const linkedProductId =
        editItem.sourceCollection === "products"
          ? String(editItem.sourceDocId ?? "").trim()
          : String(editItem.productId ?? "").trim();

      let materialPricingPatch = undefined;
      if (
        linkedProductId &&
        (editItem.sourceCollection === "products" || editItem.sourceCollection === "inspiration_gallery")
      ) {
        if (!nextMat && prevMat) {
          materialPricingPatch = { mode: "clearAll" };
        } else if (nextMat && nextMainGate) {
          materialPricingPatch = {
            mode: "mainGate",
            pillars: { ...editForm.materialPricesByPillar },
          };
        } else if (nextMat) {
          const rawMp = String(editForm.materialPricePerSqft ?? "").trim();
          let legacyValue = null;
          if (!rawMp) {
            legacyValue = null;
          } else {
            const mp = Number(rawMp);
            if (Number.isNaN(mp) || mp <= 0) {
              throw new Error("Enter a material price greater than zero, or leave it empty.");
            }
            legacyValue = mp;
          }
          materialPricingPatch = { mode: "legacy", legacyValue };
        }
      }

      let listedPricePatch = undefined;
      if (
        linkedProductId &&
        categorySupportsListedProductPrice(editForm.mainCategoryId) &&
        (editItem.sourceCollection === "products" || editItem.sourceCollection === "inspiration_gallery")
      ) {
        const rawPrice = String(editForm.productPrice ?? "").trim();
        if (!rawPrice) {
          listedPricePatch = null;
        } else {
          const n = Number(rawPrice);
          if (Number.isNaN(n) || n < 0) {
            throw new Error("Please enter a valid price.");
          }
          listedPricePatch = Math.round(n);
        }
      }

      const baseline = editGalleryOrderBaselineRef.current ?? [];
      const galleryOrderDirty =
        JSON.stringify(editGalleryImageOrder) !== JSON.stringify(baseline);

      const archLocksBaselineSnap = editArchLockBaselineRef.current ?? {};
      const archLocksDirty =
        inspirationArchLocksFingerprint(editArchLockByUrl) !== inspirationArchLocksFingerprint(archLocksBaselineSnap);

      const isArchSave = categorySupportsListedProductPrice(editForm.mainCategoryId);
      const archSyncEligible =
        isArchSave && !!linkedProductId && editGalleryImageOrder.length > 1;
      const needArchReorderAndMeta =
        archSyncEligible && (galleryOrderDirty || archLocksDirty);
      const needGalleryProductReorderPlain =
        !needArchReorderAndMeta &&
        galleryOrderDirty &&
        linkedProductId &&
        editGalleryImageOrder.length > 0;

      const nextDescription = editForm.description.trim();
      const originalDescription = (editItem.descriptionText || editItem.description || "").trim();
      const nextDescriptionHtml = String(editForm.descriptionHtml ?? "").trim();
      const patch = {
        title: editForm.title.trim(),
        description: nextDescription,
        descriptionText: nextDescription,
        descriptionHtml: nextDescriptionHtml || (nextDescription === originalDescription ? editItem.descriptionHtml || "" : ""),
        categoryId:
          canonicalStorage?.categoryId ?? editForm.mainCategoryId,
        category:
          canonicalStorage?.category ??
          main?.label ??
          editItem.category ??
          "General",
        categoryLabel:
          canonicalStorage?.categoryLabel ??
          main?.label ??
          editItem.categoryLabel ??
          "General",
        subCategoryId:
          canonicalStorage?.subCategoryId ?? editForm.subCategoryId,
        subCategory:
          canonicalStorage?.subCategory ??
          sub?.label ??
          editItem.subCategory ??
          "",
        subCategoryLabel:
          canonicalStorage?.subCategoryLabel ??
          sub?.label ??
          editItem.subCategoryLabel ??
          "",
        tags,
        categoryTags,
        displayTags: categoryTags,
        searchKeywords,
        tag: tags[0] ?? editItem.tag ?? "General",
        status: editForm.status,
        targetApps,
      };

      if (editForm.mainCategoryId === "windows" && editForm.workingDrawingFile) {
        const drawing = await uploadInspirationWorkingDrawing({
          itemId: editItem.sourceDocId || editItem.id,
          file: editForm.workingDrawingFile,
        });
        patch.workingDrawingUrl = drawing.workingDrawingUrl;
        patch.workingDrawingStoragePath = drawing.workingDrawingStoragePath;
      }

      if (isMagScopedRole(userProfile?.role) && !galleryRowHasExplicitOwner(editItem)) {
        patch.createdBy = userProfile?.uid || userProfile?.email || "";
        patch.createdByUid = userProfile?.uid || "";
        patch.createdByEmail = userProfile?.email || "";
        patch.createdByName = userProfile?.displayName || "";
      }

      if (galleryOrderDirty && editGalleryImageOrder.length && editItem.sourceCollection !== "products") {
        patch.imageUrls = [...editGalleryImageOrder];
        patch.imageUrl = String(editGalleryImageOrder[0] ?? "");
        patch.thumbnailUrl = "";
        patch.previewImageUrl = "";
        patch.thumbnailStoragePath = "";
        patch.previewStoragePath = "";
        patch.imageCode = "";
      }

      await updateInspirationGalleryItem(editItem.id, patch, {
        sourceCollection: editItem.sourceCollection,
        sourceDocId: editItem.sourceDocId,
      });

      if (
        editItem.sourceCollection === "inspiration_gallery" &&
        linkedProductId
      ) {
        await updateInspirationGalleryItem(editItem.id, patch, {
          sourceCollection: "products",
          sourceDocId: linkedProductId,
        });
      }

      /** @type {{ architectureImageKinds?: string[]; architectureLayoutLocked?: boolean[] }} */
      let archMirrorFollowUp = {};

      if (needArchReorderAndMeta) {
        if (galleryOrderDirty) {
          await reorderProductGalleryImages(linkedProductId, editGalleryImageOrder);
        }
        const archMeta = await syncProductArchitectureGalleryMetadata(
          linkedProductId,
          editGalleryImageOrder,
          editArchLockByUrl,
        );
        if (archMeta && editItem.sourceCollection === "inspiration_gallery") {
          archMirrorFollowUp = {
            architectureImageKinds: archMeta.architectureImageKinds,
            architectureLayoutLocked: archMeta.architectureLayoutLocked,
          };
        }
      } else if (needGalleryProductReorderPlain) {
        await reorderProductGalleryImages(linkedProductId, editGalleryImageOrder);
      }

      if (Object.keys(archMirrorFollowUp).length && editItem.sourceCollection !== "products") {
        await updateInspirationGalleryItem(editItem.id, archMirrorFollowUp, {
          sourceCollection: editItem.sourceCollection,
          sourceDocId: editItem.sourceDocId,
        });
      }
      if (materialPricingPatch !== undefined) {
        await patchProductMaterialPricing(linkedProductId, materialPricingPatch);
      }
      if (listedPricePatch !== undefined && linkedProductId) {
        await patchProductListedPrice(linkedProductId, listedPricePatch);
      }

      if (editForm.replaceFile && editItem.sourceCollection !== "products") {
        await replaceInspirationGalleryImage(
          editItem.id,
          editForm.replaceFile,
          editItem.storagePath,
          {
            sourceCollection: editItem.sourceCollection,
            sourceDocId: editItem.sourceDocId,
            productId: linkedProductId,
            previousImageUrl: String(editGalleryImageOrder[0] ?? ""),
          },
        );
      }

      setMessage("Gallery item updated.");
      closeEdit();
      if (editForm.replaceFile) {
        // The replacement URL is generated by Storage; refresh only for this uncommon path.
        await loadItems();
      } else {
        const localPatch = {
          ...patch,
          ...archMirrorFollowUp,
          ...(materialPricingPatch?.mode === "mainGate"
            ? {
                materialPricesByPillar: Object.fromEntries(
                  Object.entries(materialPricingPatch.pillars ?? {}).filter(([, value]) => String(value ?? "").trim()),
                ),
                materialPricePerSqft:
                  materialPricingPatch.pillars?.with_ms_pillar || materialPricingPatch.pillars?.without_ms_pillar || null,
              }
            : materialPricingPatch?.mode === "legacy"
              ? { materialPricePerSqft: materialPricingPatch.legacyValue ?? null }
              : {}),
          ...(listedPricePatch !== undefined ? { price: listedPricePatch } : {}),
        };
        setItems((current) =>
          current.map((item) => (item.id === editItem.id ? { ...item, ...localPatch } : item)),
        );
      }
    } catch (err) {
      setError(toFriendlyError(err, "Update failed."));
    } finally {
      setSaving(false);
    }
  }

  async function onConfirmDelete() {
    if (!deleteItem) return;
    setSaving(true);
    setError("");
    setMessage("");
    try {
      const deleteTarget = galleryDeleteTargetForRow(deleteItem);
      await deleteInspirationGalleryItem(deleteItem, deleteItem.storagePath, deleteTarget);
      setMessage("Item removed.");
      setDeleteItem(null);
      setSelectedIds((prev) => {
        if (!prev[deleteItem.id]) return prev;
        const next = { ...prev };
        delete next[deleteItem.id];
        return next;
      });
      setItems((current) => current.filter((item) => item.id !== deleteItem.id));
    } catch (err) {
      setError(toFriendlyError(err, "Delete failed."));
    } finally {
      setSaving(false);
    }
  }

  async function onBulkDeleteConfirm() {
    const rows = selectedRows;
    if (!rows.length) {
      setBulkDeleteOpen(false);
      return;
    }
    const uniqueRows = [];
    const seenDeleteKeys = new Set();
    for (const row of rows) {
      const key = bulkDeleteKeyForRow(row);
      if (seenDeleteKeys.has(key)) continue;
      seenDeleteKeys.add(key);
      uniqueRows.push(row);
    }
    setSaving(true);
    setError("");
    setMessage("");
    let ok = 0;
    let fail = 0;
    const deletedKeys = new Set();
    try {
      const concurrency = 4;
      for (let i = 0; i < uniqueRows.length; i += concurrency) {
        const chunk = uniqueRows.slice(i, i + concurrency);
        setMessage(
          `Deleting ${Math.min(i + 1, uniqueRows.length)}-${Math.min(i + chunk.length, uniqueRows.length)} of ${uniqueRows.length}…`,
        );
        const results = await Promise.allSettled(
          chunk.map(async (row) => {
            const deleteTarget = galleryDeleteTargetForRow(row);
            await deleteInspirationGalleryItem(row, row.storagePath, deleteTarget);
            return row.id;
          }),
        );
        for (const result of results) {
          if (result.status === "fulfilled") {
            ok += 1;
          } else {
            fail += 1;
          }
        }
        for (const id of successfulWithdrawalIds(results)) deletedKeys.add(id);
      }
      setBulkDeleteOpen(false);
      clearSelection();
      if (ok > 0) {
        setItems((current) => current.filter((item) => !deletedKeys.has(item.id)));
      }
      if (fail > 0) {
        setMessage(`Removed ${ok} item${ok === 1 ? "" : "s"}. ${fail} could not be removed.`);
      } else {
        setMessage(`Removed ${ok} item${ok === 1 ? "" : "s"}.`);
      }
    } catch (err) {
      setError(toFriendlyError(err, "Bulk delete failed."));
    } finally {
      setSaving(false);
    }
  }

  async function saveProductPriceRow(row) {
    const rowKey = productPriceRowKey(row);
    if (!rowKey) return;
    const draft = productPriceDrafts[rowKey] ?? productPriceDraftFromRow(row);
    const fields = isMainGateProductPriceRow(row)
      ? ["automatic", "with_ms_pillar", "without_ms_pillar"]
      : ["perSqft"];
    for (const field of fields) {
      const raw = String(draft[field] ?? "").trim();
      if (!raw) continue;
      const value = Number(raw);
      if (!Number.isFinite(value) || value <= 0) {
        setError("Enter prices greater than zero or leave a price empty to clear it.");
        return;
      }
    }

    setProductPriceSavingId(rowKey);
    setError("");
    setMessage("");
    try {
      const productId = await ensureGalleryProductForPriceManagement(row);
      if (isMainGateProductPriceRow(row)) {
        await patchProductMaterialPricing(productId, {
          mode: "mainGate",
          pillars: {
            automatic: draft.automatic,
            with_ms_pillar: draft.with_ms_pillar,
            without_ms_pillar: draft.without_ms_pillar,
          },
        });
      } else {
        const raw = String(draft.perSqft ?? "").trim();
        await patchProductMaterialPricing(productId, {
          mode: "legacy",
          legacyValue: raw ? Number(raw) : null,
        });
      }

      // Keep the visible table in sync from the saved values instead of
      // reloading the entire gallery and up to 5,000 products after every row.
      const nextPricingFields = isMainGateProductPriceRow(row)
        ? (() => {
            const materialPricesByPillar = {};
            for (const key of ["automatic", "with_ms_pillar", "without_ms_pillar"]) {
              const value = Number(String(draft[key] ?? "").trim());
              if (Number.isFinite(value) && value > 0) materialPricesByPillar[key] = value;
            }
            const legacyValue =
              materialPricesByPillar.with_ms_pillar ??
              materialPricesByPillar.without_ms_pillar ??
              null;
            return { materialPricesByPillar, materialPricePerSqft: legacyValue };
          })()
        : {
            materialPricesByPillar: null,
            materialPricePerSqft: String(draft.perSqft ?? "").trim()
              ? Number(draft.perSqft)
              : null,
          };
      setPricingItems((current) => {
        let matched = false;
        const next = current.map((item) => {
          if (linkedProductIdFromRow(item) !== productId) return item;
          matched = true;
          return { ...item, ...nextPricingFields };
        });
        if (!matched) {
          next.push({
            ...row,
            id: `products:${productId}`,
            sourceCollection: "products",
            sourceDocId: productId,
            productId,
            ...nextPricingFields,
          });
        }
        return next;
      });
      setItems((current) =>
        current.map((item) => {
          if (item.id !== row.id && linkedProductIdFromRow(item) !== productId) return item;
          return { ...item, productId, ...nextPricingFields };
        }),
      );
      setProductPriceDrafts((current) => {
        const next = { ...current };
        delete next[rowKey];
        return next;
      });
      setMessage(`Saved prices for ${row.title || "product"}.`);
    } catch (err) {
      setError(toFriendlyError(err, "Failed to save product prices."));
    } finally {
      setProductPriceSavingId("");
    }
  }

  return (
    <>
      <header className="section section-row mb-1 flex flex-col gap-4 sm:flex-row sm:items-start sm:justify-between">
        <div className="min-w-0">
          <h2 className="m-0 text-2xl font-bold tracking-tight text-[var(--admin-text)]">Inspiration Gallery</h2>
          <p className="muted mt-1.5 max-w-2xl text-[15px] leading-relaxed">
            Browse, search, and curate items shown in the homeowner app feed.
          </p>
        </div>
        <div className="flex shrink-0 flex-wrap justify-end gap-2">
          <button
            className="btn btn-primary shrink-0 transition-colors duration-150 active:scale-[0.98] disabled:opacity-50"
            type="button"
            disabled={syncing || loading}
            onClick={async () => {
              if (!window.confirm("Add any products that are not yet in the gallery. Continue?")) return;
              setSyncing(true);
              setError("");
              setMessage("");
              try {
                const result = await syncProductsToGallery();
                const errNote = result.errors.length ? ` (${result.errors.length} item${result.errors.length === 1 ? "" : "s"} could not be synced)` : "";
                setMessage(`Sync complete — ${result.synced} added, ${result.skipped} already present.${errNote}`);
                await loadItems();
              } catch {
                setError("Sync failed. Please try again.");
              } finally {
                setSyncing(false);
              }
            }}
          >
            {syncing ? "Syncing…" : "Sync from Products"}
          </button>
          <button
            className="btn btn-accent shrink-0"
            type="button"
            onClick={() => setProductPricesOpen((open) => !open)}
            aria-expanded={productPricesOpen}
          >
            {productPricesOpen ? "Close prices" : "Manage prices"}
          </button>
          <button
            className="btn btn-outline shrink-0 transition-colors duration-150 hover:border-[var(--admin-accent)]/45 hover:bg-[rgba(63,127,98,0.07)] active:scale-[0.98] disabled:opacity-50 disabled:hover:bg-transparent"
            type="button"
            disabled={syncing || loading}
            onClick={async () => {
              if (!window.confirm("Fill missing description HTML for old gallery and product items?")) return;
              setSyncing(true);
              setError("");
              setMessage("");
              try {
                const result = await backfillGalleryDescriptionHtml();
                const errNote = result.errors.length ? ` (${result.errors.length} item${result.errors.length === 1 ? "" : "s"} failed)` : "";
                setMessage(
                  `HTML fill complete — ${result.updated} updated, ${result.skipped} skipped. ` +
                    `Gallery: ${result.gallery.updated} updated. Products: ${result.products.updated} updated.${errNote}`,
                );
                await loadItems();
              } catch {
                setError("HTML fill failed. Please try again.");
              } finally {
                setSyncing(false);
              }
            }}
          >
            Fill old HTML
          </button>
          <button
            className="btn btn-outline shrink-0 transition-colors duration-150 hover:border-[var(--admin-accent)]/45 hover:bg-[rgba(63,127,98,0.07)] active:scale-[0.98] disabled:opacity-50 disabled:hover:bg-transparent"
            type="button"
            onClick={() => loadItems()}
            disabled={loading}
          >
            Refresh
          </button>
        </div>
      </header>

      {message ? <p className="mb-3 rounded-xl border border-emerald-200 bg-emerald-50 px-3 py-2 text-sm text-emerald-800">{message}</p> : null}
      {error ? <p className="error">{error}</p> : null}

      <div className="card rounded-2xl border border-[var(--admin-border)] bg-white/95 shadow-[0_8px_30px_rgba(22,34,42,0.07)] ring-1 ring-black/[0.04]">
        <div className="flex flex-col gap-3 sm:flex-row sm:flex-wrap sm:items-center sm:gap-x-4 sm:gap-y-3">
          <label className="flex min-w-0 flex-1 items-center gap-2 sm:basis-[min(100%,280px)] sm:min-w-[200px]">
            <span className="shrink-0 text-sm font-medium text-[var(--admin-text)]">Search</span>
            <input
              className="min-w-0 flex-1"
              type="search"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Title, tag, category…"
            />
          </label>
          <label className="flex min-w-0 flex-1 items-center gap-2 sm:basis-[min(100%,220px)] sm:min-w-[180px]">
            <span className="shrink-0 text-sm font-medium text-[var(--admin-text)]">Category</span>
            <select
              className="min-w-0 flex-1"
              value={categoryFilter}
              onChange={(e) => setCategoryFilter(e.target.value)}
            >
              <option value="">All categories</option>
              {INSPIRATION_GALLERY_CATEGORY_FILTERS.map(({ id, label }) => (
                <option key={id} value={id}>
                  {label}
                </option>
              ))}
              <option value="__empty_cat__">Uncategorized</option>
            </select>
          </label>
          <label className="flex min-w-0 flex-1 items-center gap-2 sm:basis-[min(100%,220px)] sm:min-w-[180px]">
            <span className="shrink-0 text-sm font-medium text-[var(--admin-text)]">Sub category</span>
            <select
              className="min-w-0 flex-1"
              value={subCategoryFilter}
              onChange={(e) => setSubCategoryFilter(e.target.value)}
              disabled={!categoryFilter || categoryFilter === "__empty_cat__"}
              title={
                !categoryFilter || categoryFilter === "__empty_cat__"
                  ? "Select a category first"
                  : "Filter by sub-category"
              }
            >
              <option value="">
                {!categoryFilter || categoryFilter === "__empty_cat__"
                  ? "—"
                  : "All sub-categories"}
              </option>
              {filterSubCategoryOptions.map((s) => (
                <option key={s.id} value={s.id}>
                  {s.label}
                </option>
              ))}
              <option value="__empty_sub__">No sub-category</option>
            </select>
          </label>
          <label className="flex min-w-0 flex-1 items-center gap-2 sm:basis-[min(100%,240px)] sm:min-w-[200px]">
            <span className="shrink-0 text-sm font-medium text-[var(--admin-text)]">Tag</span>
            <details className="relative min-w-0 flex-1">
              <summary className="cursor-pointer list-none rounded-[10px] border border-[var(--admin-border)] bg-white/90 px-3 py-2 text-sm text-[var(--admin-text)] shadow-sm">
                {tagFilters.length ? `${tagFilters.length} selected` : "All tags"}
              </summary>
              <div className="absolute left-0 right-0 z-20 mt-2 max-h-64 overflow-auto rounded-xl border border-[var(--admin-border)] bg-white p-2 shadow-lg">
                {tagOptions.map((t) => {
                  const checked = tagFilters.includes(t);
                  return (
                    <label key={t} className="flex cursor-pointer items-center gap-2 rounded-lg px-2 py-1 text-sm hover:bg-black/5">
                      <input
                        type="checkbox"
                        checked={checked}
                        onChange={() => {
                          setTagFilters((current) =>
                            checked ? current.filter((v) => v !== t) : [...current, t],
                          );
                        }}
                      />
                      <span>{t}</span>
                    </label>
                  );
                })}
              </div>
            </details>
          </label>
        </div>
        {filteredItems.length > 0 && !productPricesOpen ? (
          <div className="mt-4 flex flex-col gap-3 border-t border-[var(--admin-border)]/80 pt-4 sm:flex-row sm:flex-wrap sm:items-center sm:justify-between">
            <label className="flex cursor-pointer items-center gap-2 text-sm font-medium text-[var(--admin-text)]">
              <input
                ref={selectAllFilteredRef}
                type="checkbox"
                className="h-4 w-4 shrink-0 rounded border-[var(--admin-border)]"
                checked={allFilteredSelected}
                onChange={(e) => toggleSelectAllFiltered(e.target.checked)}
              />
              <span>Select all in view ({filteredItems.length})</span>
            </label>
            <div className="flex flex-wrap items-center gap-2">
              {selectionCount > 0 ? (
                <>
                  <span className="text-sm text-[var(--admin-text-muted)]">{selectionCount} selected</span>
                  <button type="button" className="btn btn-ghost px-3 py-1.5 text-sm" onClick={clearSelection}>
                    Clear
                  </button>
                  <button
                    type="button"
                    className="btn btn-danger px-3 py-1.5 text-sm"
                    onClick={() => {
                      setBulkDeleteOpen(true);
                      setError("");
                    }}
                  >
                    Delete selected…
                  </button>
                </>
              ) : (
                <span className="text-sm text-[var(--admin-text-muted)]">Select rows for bulk actions</span>
              )}
            </div>
          </div>
        ) : null}
        <p className="muted small mt-3 text-right">
          Showing {Math.min(visibleItems.length, filteredItems.length)} of {filteredItems.length} filtered · {items.length} loaded
          {loading ? " · Loading…" : loadingMore ? " · Loading remaining items…" : ""}
        </p>
      </div>

      {productPricesOpen ? (
        <section className="mt-5 overflow-hidden rounded-2xl border border-[var(--admin-border)] bg-white/95 shadow-[0_8px_30px_rgba(22,34,42,0.07)] ring-1 ring-black/[0.04]">
          <div className="border-b border-[var(--admin-border)] px-4 py-4 sm:px-5">
            <h2 className="m-0 text-lg font-semibold text-[var(--admin-text)]">Manage product prices</h2>
            <p className="muted m-0 mt-1 text-sm">
              Main Gates use three estimate rates. Other eligible products use one PKR per square foot rate.
            </p>
          </div>

          {pricingItemsLoading && pricingItemsLoaded !== "direct_products_v2" ? (
            <p className="admin-loading m-0 px-5 py-6">
              <span className="admin-spinner" aria-hidden="true" />
              Loading products and prices…
            </p>
          ) : productPriceRows.length ? (
            <div className="overflow-x-auto">
              <table className="w-full min-w-[860px] border-collapse text-left text-sm">
                <thead className="sticky top-0 z-10 bg-[var(--admin-bg-deep)] text-[var(--admin-text)] shadow-sm">
                  <tr>
                    <th className="px-4 py-3">Product Title</th>
                    {productPriceTableHasMainGates ? <th className="px-4 py-3">Automation</th> : null}
                    {productPriceTableHasMainGates ? <th className="px-4 py-3">With MS Pillar</th> : null}
                    {productPriceTableHasMainGates ? <th className="px-4 py-3">Without MS Pillar</th> : null}
                    {productPriceTableHasPerSqft ? <th className="px-4 py-3">Price/SFT</th> : null}
                    <th className="px-4 py-3 text-right">Action</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[var(--admin-border)]">
                  {productPriceRows.map((row) => {
                    const productId = productPriceRowKey(row);
                    const mainGate = isMainGateProductPriceRow(row);
                    const hasSavedPrice = productPriceRowHasSavedPrice(row);
                    const draft = productPriceDrafts[productId] ?? productPriceDraftFromRow(row);
                    const rowSaving = productPriceSavingId === productId;
                    const priceInput = (field, label) => (
                      <input
                        className="input min-w-[120px]"
                        type="number"
                        min="1"
                        step="any"
                        inputMode="decimal"
                        value={draft[field]}
                        onChange={(e) => updateProductPriceDraft(row, field, e.target.value)}
                        placeholder="Not set"
                        aria-label={`${label} for ${row.title || "product"}`}
                        disabled={rowSaving}
                      />
                    );
                    return (
                      <tr key={productId} className="align-middle hover:bg-[rgba(63,127,98,0.04)]">
                        <td className="px-4 py-3">
                          <span className="block min-w-[260px] font-semibold text-[var(--admin-text)]">
                            {row.title || "Untitled"}
                          </span>
                        </td>
                        {productPriceTableHasMainGates ? (
                          <td className="px-4 py-3">{mainGate ? priceInput("automatic", "Automation price") : "—"}</td>
                        ) : null}
                        {productPriceTableHasMainGates ? (
                          <td className="px-4 py-3">{mainGate ? priceInput("with_ms_pillar", "With MS Pillar price") : "—"}</td>
                        ) : null}
                        {productPriceTableHasMainGates ? (
                          <td className="px-4 py-3">{mainGate ? priceInput("without_ms_pillar", "Without MS Pillar price") : "—"}</td>
                        ) : null}
                        {productPriceTableHasPerSqft ? (
                          <td className="px-4 py-3">{mainGate ? "—" : priceInput("perSqft", "Price per square foot")}</td>
                        ) : null}
                        <td className="px-4 py-3 text-right">
                          <button
                            type="button"
                            className={
                              hasSavedPrice
                                ? "btn pricing-update-button whitespace-nowrap px-3 py-1.5 text-sm"
                                : "btn btn-accent whitespace-nowrap px-3 py-1.5 text-sm"
                            }
                            onClick={() => saveProductPriceRow(row)}
                            disabled={rowSaving || Boolean(productPriceSavingId && !rowSaving)}
                          >
                            {rowSaving ? "Saving…" : hasSavedPrice ? "Update" : "Save price"}
                          </button>
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          ) : (
            <p className="muted m-0 px-5 py-6 text-sm">
              No products in this category use the product price manager.
            </p>
          )}
        </section>
      ) : null}

      {!productPricesOpen ? (
      <div className="mt-6 md:mt-8">
        {loading && !items.length ? (
          <p className="admin-loading m-0">
            <span className="admin-spinner" aria-hidden="true" />
            Loading gallery…
          </p>
        ) : filteredItems.length === 0 ? (
          <p className="muted card m-0">No items match your filters.</p>
        ) : (
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 items-start">
          {visibleItems.map((row, index) => (
            <article
              key={row.id}
              className="group overflow-hidden rounded-2xl border border-[var(--admin-border)] bg-white shadow-sm ring-1 ring-black/[0.04] transition-[box-shadow,transform] duration-200 hover:-translate-y-0.5 hover:shadow-lg hover:ring-[var(--admin-accent)]/15"
              style={{
                backgroundColor: "#ffffff",
                filter: "none",
                opacity: 1,
                mixBlendMode: "normal",
                isolation: "isolate",
              }}
            >
              <div className="relative">
                <label
                  className="absolute left-2 top-2 z-30 flex h-9 w-9 cursor-pointer items-center justify-center rounded-lg bg-black/50 shadow-md ring-1 ring-white/15 backdrop-blur-[2px]"
                  title="Select for bulk actions"
                  onClick={(e) => e.stopPropagation()}
                >
                  <input
                    type="checkbox"
                    className="h-4 w-4 shrink-0 rounded border-white/70 text-[var(--admin-accent)] shadow"
                    checked={Boolean(selectedIds[row.id])}
                    onChange={(e) => toggleRowSelected(row.id, e.target.checked)}
                    onClick={(e) => e.stopPropagation()}
                    aria-label={`Select ${row.title || "gallery item"}`}
                  />
                </label>
                <button
                  type="button"
                  className="relative flex aspect-[1/1] w-full shrink-0 items-center justify-center overflow-hidden bg-white text-left outline-none ring-inset ring-transparent transition hover:ring-2 hover:ring-[var(--admin-accent)]/25 focus-visible:ring-2 focus-visible:ring-[var(--admin-accent)]/40 disabled:cursor-not-allowed disabled:opacity-90 enabled:cursor-zoom-in"
                  style={{
                    backgroundColor: "#ffffff",
                    filter: "none",
                    opacity: 1,
                    mixBlendMode: "normal",
                    isolation: "isolate",
                  }}
                  onClick={() => {
                    const urls =
                      Array.isArray(row.galleryImageUrls) && row.galleryImageUrls.length > 0
                        ? row.galleryImageUrls.filter(Boolean)
                        : row.imageUrl
                          ? [row.imageUrl]
                          : [];
                    if (urls.length) {
                      setLightbox({ urls, index: 0, zoom: 1, title: row.title ?? "" });
                    }
                  }}
                  disabled={!(row.galleryImageUrls?.length > 0) && !row.thumbnailUrl && !row.imageUrl}
                  aria-label={row.imageUrl || row.thumbnailUrl || row.galleryImageUrls?.length ? "View images larger" : "No image"}
                >
                  {(row.galleryImageUrls?.length > 0 || row.thumbnailUrl || row.imageUrl) ? (
                    <img
                      src={row.thumbnailUrl || row.galleryImageUrls?.[0] || row.imageUrl}
                      alt=""
                      className="block max-h-full max-w-full object-contain object-center"
                      style={{
                        backgroundColor: "#ffffff",
                        filter: "none",
                        opacity: 1,
                        mixBlendMode: "normal",
                        isolation: "isolate",
                        colorScheme: "light",
                      }}
                      loading={index < 4 ? "eager" : "lazy"}
                      decoding="async"
                      fetchPriority={index < 2 ? "high" : "auto"}
                    />
                  ) : (
                    <span className="text-sm text-[var(--admin-text-muted)]">No image</span>
                  )}
                  {(() => {
                    const label = formatMaterialPriceBadge(row);
                    if (!label) return null;
                    return (
                      <span
                        className="pointer-events-none absolute left-2 bottom-2 z-20 max-w-[calc(100%-5.5rem)] truncate rounded-full bg-teal-600/90 px-2 py-1 text-[11px] font-semibold text-white shadow-sm"
                        title={label}
                      >
                        {label}
                      </span>
                    );
                  })()}
                  <span
                    className={
                      row.status === "archived"
                        ? "absolute right-2 top-2 z-10 rounded-full bg-slate-600/90 px-2 py-1 text-[11px] font-semibold capitalize text-white"
                        : "absolute right-2 top-2 z-10 rounded-full bg-emerald-600/90 px-2 py-1 text-[11px] font-semibold capitalize text-white"
                    }
                  >
                    {row.status || "active"}
                  </span>
                </button>
              </div>
              <div className="flex flex-col gap-2 p-4">
                <h3
                  className="m-0 line-clamp-2 text-[15px] font-semibold leading-snug text-[var(--admin-text)]"
                  title={row.title || "Untitled"}
                >
                  {row.title || "Untitled"}
                </h3>
                <p className="muted small m-0 line-clamp-1" title={[row.category, row.subCategory].filter(Boolean).join(" · ") || "No category"}>
                  {[row.category, row.subCategory].filter(Boolean).join(" · ") || "—"}
                </p>
                {row.description ? (
                  <p className="m-0 line-clamp-2 text-xs leading-relaxed text-[var(--admin-text-muted)]" title={row.description}>
                    {row.description}
                  </p>
                ) : null}
                <p className="muted text-[11px] m-0">
                  Uploaded by: <span className="text-[var(--admin-text)]">{row.createdByEmail || row.createdBy || "—"}</span>
                </p>
                <p className="muted text-[11px] m-0">
                  Approved by: <span className="text-[var(--admin-text)]">{row.approvedByEmail || row.approvedByName || row.approvedBy || row.createdByEmail || row.createdBy || "—"}</span>
                </p>
                <p className="muted text-[11px] m-0">
                  Approved on: <span className="text-[var(--admin-text)]">{row.approvedAtMs ? formatDate(row.approvedAtMs) : "—"}</span>
                </p>
                <p className="muted text-[11px] m-0 font-mono">
                  SKU: <span className="text-[var(--admin-text)]">{row.sku || "—"}</span>
                </p>
                <div className="flex flex-wrap gap-1.5">
                  {(row.categoryTags ?? []).map((t) => (
                    <span
                      className="max-w-full truncate rounded-full bg-[rgba(63,127,98,0.10)] px-2 py-1 text-[11px] text-[var(--admin-text)]"
                      key={`${row.id}-${t}`}
                    >
                      {t}
                    </span>
                  ))}
                  {(row.categoryTags ?? []).length === 0 ? (
                    <span className="text-[11px] text-[var(--admin-text-muted)]">No category tags selected</span>
                  ) : null}
                </div>
                <div className="mt-1 flex gap-2">
                  <button
                    type="button"
                    className="btn btn-outline flex-1 transition-colors duration-150 hover:border-[var(--admin-accent)]/50 hover:bg-[rgba(63,127,98,0.08)] active:scale-[0.99]"
                    onClick={() => openEdit(row)}
                  >
                    <span className="admin-edit-glyph admin-edit-glyph--with-label" aria-hidden>
                      ✎
                    </span>
                    Edit
                  </button>
                  <button
                    type="button"
                    className="btn btn-danger flex-1 transition-colors duration-150 hover:border-red-400 hover:bg-red-100/90 active:scale-[0.99]"
                    onClick={() => {
                      setDeleteItem(row);
                      setError("");
                    }}
                  >
                    Delete
                  </button>
                </div>
              </div>
            </article>
          ))}
        </div>
        )}
        {!loading && visibleItems.length < filteredItems.length ? (
          <div className="mt-4 flex justify-center">
            <button
              type="button"
              className="btn btn-outline px-4 py-2 text-sm"
              onClick={() =>
                startTransition(() => {
                  setVisibleCount((prev) => Math.min(filteredItems.length, prev + GALLERY_ITEMS_PER_BATCH));
                })
              }
            >
              Load more
            </button>
          </div>
        ) : null}
      </div>
      ) : null}

      {editItem ? (
        <div
          className="fixed inset-0 z-50 flex items-start justify-center overflow-auto bg-slate-950/45 p-6 backdrop-blur-[2px]"
          role="presentation"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget) closeEdit();
          }}
        >
          <div
            className="w-full max-w-2xl rounded-2xl border border-[var(--admin-border)] bg-[var(--admin-bg-elevated)] p-6 shadow-2xl ring-1 ring-black/5"
            role="dialog"
            aria-labelledby="ig-edit-title"
          >
            <div className="mb-6 flex items-center justify-between gap-3 border-b border-[var(--admin-border)] pb-4">
              <h3 className="m-0 text-lg font-semibold text-[var(--admin-text)]" id="ig-edit-title">
                Edit gallery item
              </h3>
              <button type="button" className="btn btn-ghost shrink-0" onClick={closeEdit}>
                Close
              </button>
            </div>
            <form className="grid w-full max-w-full grid-cols-1 gap-5" onSubmit={onSaveEdit}>
              <label className="grid w-full gap-1.5">
                <span className={igEditLabelClass}>Title</span>
                <input
                  className={igEditFieldClass}
                  value={editForm.title}
                  onChange={(e) => setEditForm((f) => ({ ...f, title: e.target.value }))}
                  required
                />
              </label>
              <div className="grid w-full gap-1.5">
                <span className={igEditLabelClass}>Description</span>
                <RichDescriptionEditor
                  text={editForm.description}
                  html={editForm.descriptionHtml || editItem?.descriptionHtml || ""}
                  onChange={(next) =>
                    setEditForm((f) => ({
                      ...f,
                      description: next.description,
                      descriptionHtml: next.descriptionHtml,
                    }))
                  }
                />
              </div>
              <label className="grid w-full gap-1.5">
                <span className={igEditLabelClass}>Main category</span>
                <select
                  className={igEditFieldClass}
                  value={editPromotedCategory?.id ?? editForm.mainCategoryId}
                  onChange={(e) => {
                    const promoted = homeownerPromotedCategory(e.target.value);
                    setEditForm((f) => ({
                      ...f,
                      mainCategoryId: promoted?.categoryId ?? e.target.value,
                      subCategoryId: promoted?.subCategoryId ?? "",
                      categoryTagsText: "",
                    }));
                  }}
                >
                  <option value="">—</option>
                  {HOMEOWNER_PROMOTED_CATEGORIES.map((c) => (
                    <option key={c.id} value={c.id}>
                      {c.label}
                    </option>
                  ))}
                </select>
              </label>
              {!editPromotedCategory?.subCategoryId ? (
                <label className="grid w-full gap-1.5">
                <span className={igEditLabelClass}>Sub category</span>
                <select
                  className={igEditFieldClass}
                  value={editForm.subCategoryId}
                  onChange={(e) => setEditForm((f) => ({
                    ...f,
                    subCategoryId: e.target.value,
                    categoryTagsText: "",
                  }))}
                  disabled={!subCategories.length}
                >
                  <option value="">—</option>
                  {subCategories.map((s) => (
                    <option key={s.id} value={s.id}>
                      {s.label}
                    </option>
                  ))}
                </select>
                </label>
              ) : null}
              {editCategoryTagGroups.length ? (
                <section className="space-y-5 rounded-2xl border border-[rgba(79,150,114,0.28)] bg-[rgba(79,150,114,0.06)] p-4">
                  <div>
                    <h3 className="m-0 text-sm font-bold text-[var(--admin-text)]">
                      {editPromotedCategory?.label || "Category"} tags
                    </h3>
                    <p className="m-0 mt-1 text-xs text-[var(--admin-text-muted)]">
                      Choose every tag that describes this design. Selected tags are shown on the website only.
                    </p>
                  </div>
                  {editCategoryTagGroups.map((tagGroup) => (
                    <div key={tagGroup.label} className="space-y-2">
                      <span className="block text-xs font-bold uppercase tracking-wider text-[var(--admin-text-muted)]">
                        {tagGroup.label}
                      </span>
                      <div className="flex flex-wrap gap-2" role="group" aria-label={`${tagGroup.label} tags`}>
                        {tagGroup.options.map((tag) => {
                          const selected = hasDraftCategoryTag(selectedEditCategoryTags, tag);
                          return (
                            <button
                              key={tag}
                              type="button"
                              className={[
                                "min-h-9 rounded-full border px-3 py-1.5 text-xs font-semibold transition",
                                selected
                                  ? "border-[var(--admin-accent)] bg-[var(--admin-accent)] text-white"
                                  : "border-[var(--admin-border)] bg-white text-[var(--admin-text)] hover:border-[var(--admin-accent)]",
                              ].join(" ")}
                              onClick={() => setEditForm((form) => ({
                                ...form,
                                categoryTagsText: toggleDraftCategoryTag(
                                  parseTagsInput(form.categoryTagsText),
                                  tag,
                                ).join(", "),
                              }))}
                              aria-pressed={selected}
                            >
                              {tag}
                            </button>
                          );
                        })}
                      </div>
                    </div>
                  ))}
                  <p className="m-0 text-xs font-medium text-[var(--admin-text-muted)]">
                    {selectedEditCategoryTags.length} category tag(s) selected.
                  </p>
                </section>
              ) : (
                <label className="grid w-full gap-1.5">
                  <span className={igEditLabelClass}>Category tags (shown on website)</span>
                  <input
                    className={igEditFieldClass}
                    value={editForm.categoryTagsText}
                    onChange={(e) => setEditForm((f) => ({ ...f, categoryTagsText: e.target.value }))}
                    placeholder="e.g. Sliding, Aluminum"
                  />
                </label>
              )}
              <label className="grid w-full gap-1.5">
                <span className={igEditLabelClass}>Search keywords (not displayed)</span>
                <input
                  className={igEditFieldClass}
                  value={editForm.searchKeywordsText}
                  onChange={(e) => setEditForm((f) => ({ ...f, searchKeywordsText: e.target.value }))}
                  placeholder="Keywords used only for search"
                />
              </label>
              {editForm.mainCategoryId === "windows" && editForm.subCategoryId !== "fixed_window" ? (
                <div className="grid w-full gap-1.5 rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-deep)]/60 p-4">
                  <span className={igEditLabelClass}>Number of panels</span>
                  <p className="m-0 text-[13px] leading-relaxed text-[var(--admin-text-muted)]">
                    Update the panel count used by the homeowner Windows filters and tags.
                  </p>
                  <select
                    className={igEditFieldClass}
                    value={editForm.windowPanelCount ?? ""}
                    onChange={(e) =>
                      setEditForm((prev) => ({
                        ...prev,
                        windowPanelCount: e.target.value ? Number(e.target.value) : null,
                      }))
                    }
                    required
                    aria-label="Number of window panels"
                  >
                    <option value="">Select panels</option>
                    {[2, 3, 4].map((count) => (
                      <option key={count} value={count}>{count} panels</option>
                    ))}
                  </select>
                </div>
              ) : null}
              {editItem && canEditMaterialPriceOnRow(editItem, editForm.mainCategoryId, editForm.subCategoryId) ? (
                isMainGateMaterialRow(editForm.mainCategoryId, editForm.subCategoryId) ? (
                  <div className="grid w-full gap-3">
                    <span className={igEditLabelClass}>Material price (PKR / sqft)</span>
                    <p className="m-0 text-[13px] leading-relaxed text-[var(--admin-text-muted)]">
                      Set each pillar path saved as{" "}
                      <span className="font-mono text-[11px]">materialPricesByPillar</span> on the linked product. Legacy{" "}
                      <span className="font-mono text-[11px]">materialPricePerSqft</span> is derived for older clients.
                    </p>
                    <div className="grid gap-3 sm:grid-cols-3">
                      {MAIN_GATE_EDIT_PILLAR_FIELDS.map((f) => (
                        <label key={f.id} className="grid w-full min-w-0 gap-1">
                          <span className="text-xs font-medium text-[var(--admin-text-muted)]">{f.label}</span>
                          <input
                            className={igEditFieldClass}
                            type="text"
                            inputMode="decimal"
                            value={editForm.materialPricesByPillar[f.id] ?? ""}
                            onChange={(e) =>
                              setEditForm((prev) => ({
                                ...prev,
                                materialPricesByPillar: {
                                  ...prev.materialPricesByPillar,
                                  [f.id]: e.target.value,
                                },
                              }))
                            }
                            placeholder="Optional"
                            autoComplete="off"
                          />
                        </label>
                      ))}
                    </div>
                  </div>
                ) : (
                  <div className="grid w-full gap-1.5">
                    <span className={igEditLabelClass}>Material Price</span>
                    <p className="m-0 text-[13px] leading-relaxed text-[var(--admin-text-muted)]">
                      PKR per sqft — used on the estimate summary only.
                    </p>
                    <input
                      className={igEditFieldClass}
                      type="text"
                      inputMode="decimal"
                      value={editForm.materialPricePerSqft}
                      onChange={(e) => setEditForm((f) => ({ ...f, materialPricePerSqft: e.target.value }))}
                      placeholder="Material Price"
                      autoComplete="off"
                    />
                    <p className="muted m-0 text-xs">Optional · per sqft</p>
                  </div>
                )
              ) : null}
              {editItem && canEditListedProductPriceOnRow(editItem, editForm.mainCategoryId) ? (
                <div className="grid w-full gap-1.5">
                  <span className={igEditLabelClass}>Price</span>
                  <p className="m-0 text-[13px] leading-relaxed text-[var(--admin-text-muted)]">
                    Listed PKR price for Architecture checkout. Leave empty for free.
                  </p>
                  <div
                    className={
                      editForm.productPrice.trim() ? "price-input-wrap has-prefix" : "price-input-wrap"
                    }
                  >
                    {editForm.productPrice.trim() ? (
                      <span className="price-prefix" aria-hidden="true">
                        PKR
                      </span>
                    ) : null}
                    <input
                      className={igEditFieldClass}
                      type="text"
                      inputMode="decimal"
                      value={editForm.productPrice}
                      onChange={(e) => {
                        const next = e.target.value.replace(/[^\d.]/g, "");
                        setEditForm((f) => ({ ...f, productPrice: next }));
                      }}
                      placeholder="Leave empty for Free"
                      autoComplete="off"
                    />
                  </div>
                  <p className="muted m-0 text-xs">
                    {editForm.productPrice.trim() ? "Charged at checkout" : "Free"}
                  </p>
                </div>
              ) : null}
              {editForm.mainCategoryId === "windows" ? (
                <section className="rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-deep)]/60 p-4">
                  <p className={`${igEditLabelClass} mb-1`}>Working drawing override (optional)</p>
                  <p className="m-0 mb-3 text-xs leading-relaxed text-[var(--admin-text-muted)]">
                    The app automatically builds the dimensioned elevation from the selected window configuration. Upload a technical elevation only when this design needs a custom outline.
                  </p>
                  {workingDrawingPreviewUrl ? (
                    <div className="mb-3 overflow-hidden rounded-xl border border-[var(--admin-border)] bg-white p-2">
                      <img
                        src={workingDrawingPreviewUrl}
                        alt="Exact working drawing preview"
                        className="h-44 w-full object-contain"
                      />
                    </div>
                  ) : (
                    <p className="m-0 mb-3 rounded-lg border border-dashed border-[var(--admin-border)] bg-white px-3 py-4 text-center text-xs text-[var(--admin-text-muted)]">
                      Automatic vector drawing will be used for this design.
                    </p>
                  )}
                  <label className="btn btn-outline inline-flex cursor-pointer items-center gap-2 px-4 py-2 text-sm">
                    Choose drawing
                    <input
                      className="sr-only"
                      type="file"
                      accept="image/png,image/jpeg,image/webp"
                      onClick={(e) => { e.currentTarget.value = ""; }}
                      onChange={(e) => {
                        const file = e.target.files?.[0] ?? null;
                        setEditForm((form) => ({ ...form, workingDrawingFile: file }));
                        if (file) {
                          const nextUrl = URL.createObjectURL(file);
                          setWorkingDrawingPreviewUrl(nextUrl);
                        }
                      }}
                    />
                  </label>
                  <span className="ml-3 text-xs text-[var(--admin-text-muted)]">
                    {editForm.workingDrawingFile?.name || "PNG preferred"}
                  </span>
                </section>
              ) : null}
              <label className="grid w-full gap-1.5">
                <span className={igEditLabelClass}>Status</span>
                <select
                  className={igEditFieldClass}
                  value={editForm.status}
                  onChange={(e) => setEditForm((f) => ({ ...f, status: e.target.value }))}
                >
                  <option value="active">Active</option>
                  <option value="archived">Archived</option>
                </select>
              </label>
              {editItem.sourceCollection !== "products" ? (
                <>
                  <fieldset className="rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-deep)]/80 p-4">
                    <legend className={`${igEditLabelClass} px-1`}>Visible in apps</legend>
                    <div className="mt-3 flex flex-col gap-3 sm:flex-row sm:flex-wrap sm:gap-6">
                      <label className="flex cursor-pointer items-center gap-2 text-sm text-[var(--admin-text)]">
                        <input
                          type="checkbox"
                          className="h-4 w-4 rounded border-[var(--admin-border)] text-[var(--admin-accent)] focus:ring-[var(--admin-accent)]"
                          checked={editForm.targetHomeowner}
                          onChange={(e) => setEditForm((f) => ({ ...f, targetHomeowner: e.target.checked }))}
                        />
                        Homeowner
                      </label>
                      <label className="flex cursor-pointer items-center gap-2 text-sm text-[var(--admin-text)]">
                        <input
                          type="checkbox"
                          className="h-4 w-4 rounded border-[var(--admin-border)] text-[var(--admin-accent)] focus:ring-[var(--admin-accent)]"
                          checked={editForm.targetFabricator}
                          onChange={(e) => setEditForm((f) => ({ ...f, targetFabricator: e.target.checked }))}
                        />
                        Fabricator
                      </label>
                    </div>
                  </fieldset>
                  <section className="rounded-xl border border-dashed border-[var(--admin-border)] bg-white/95 p-4">
                    <p className={`${igEditLabelClass} mb-3`}>Manage images</p>
                    {editGalleryImageOrder.length > 1 ? (
                      <p className="muted m-0 mb-3 text-xs leading-relaxed">
                        Drag to reorder, use ★ Main to choose the thumbnail, or × to remove an image.{" "}
                        {editItem.productId
                          ? "Order syncs to the linked product document and this gallery row."
                          : "Saved on this gallery row."}{" "}
                        Additional uploads: Homeowner Modules.
                      </p>
                    ) : editGalleryImageOrder.length === 1 ? (
                      <p className="muted m-0 mb-3 text-xs leading-relaxed">
                        The remaining image is the main thumbnail. You can replace it below.
                      </p>
                    ) : null}
                    {showArchitectureLockControlsInEdit ? (
                      <p className="muted m-0 mb-3 text-[11px] leading-relaxed">
                        Architecture · Non-hero slots: 🔒 blur in the homeowner app until payment proof (same gate as Homeowner Modules layout uploads). Hero stays visible.
                      </p>
                    ) : null}
                    {editGalleryImageOrder.length ? (
                      <GalleryEditDraggableThumbnails
                        urls={editGalleryImageOrder}
                        disabled={saving}
                        onReorder={(next) => setEditGalleryImageOrder(next)}
                        onSetMain={(index) =>
                          setEditGalleryImageOrder((prev) => moveGalleryThumbOrder(prev, index, 0))
                        }
                        onDelete={(index) => {
                          setEditGalleryImageOrder((prev) => prev.filter((_, i) => i !== index));
                          setEditArchLockByUrl((prev) => {
                            const next = { ...prev };
                            const urlToDelete = editGalleryImageOrder[index];
                            delete next[urlToDelete];
                            return next;
                          });
                        }}
                        showArchitectureLocks={showArchitectureLockControlsInEdit}
                        lockByUrl={editArchLockByUrl}
                        onToggleLayoutLock={(url) =>
                          setEditArchLockByUrl((prev) => ({
                            ...prev,
                            [url]: !prev[url],
                          }))
                        }
                      />
                    ) : null}
                    <div className="flex flex-wrap items-start gap-4">
                      <label
                        htmlFor="ig-replace-image"
                        className="inline-flex min-h-[100px] min-w-[120px] cursor-pointer flex-col items-center justify-center rounded-[10px] border border-[var(--admin-border)] bg-white px-4 py-5 text-center text-sm text-[var(--admin-text-muted)] shadow-[inset_0_1px_1px_rgba(22,34,42,0.04)] transition hover:border-[rgba(63,127,98,0.45)] hover:bg-[rgba(63,127,98,0.06)] hover:text-[var(--admin-text)]"
                      >
                        <span className="text-2xl leading-none text-[var(--admin-accent)]">＋</span>
                        <span className="mt-1.5 font-medium">Replace main</span>
                      </label>
                      <input
                        id="ig-replace-image"
                        className="sr-only"
                        type="file"
                        accept="image/*"
                        onClick={(e) => {
                          e.currentTarget.value = "";
                        }}
                        onChange={(e) => {
                          const file = e.target.files?.[0] ?? null;
                          setEditForm((f) => ({ ...f, replaceFile: file }));
                          if (file) {
                            const nextUrl = URL.createObjectURL(file);
                            setReplacePreviewUrl((prev) => {
                              if (prev.startsWith("blob:")) URL.revokeObjectURL(prev);
                              return nextUrl;
                            });
                          }
                        }}
                      />
                      {replacePreviewUrl && editForm.replaceFile ? (
                        <div className="relative h-28 w-28 overflow-hidden rounded-[10px] border border-[var(--admin-border)] bg-white shadow-sm">
                          <img
                            src={replacePreviewUrl}
                            alt="Selected replacement"
                            className="h-full w-full bg-white object-contain"
                            style={{ filter: "none", opacity: 1, mixBlendMode: "normal" }}
                          />
                          <button
                            type="button"
                            className="absolute right-1 top-1 flex h-7 w-7 items-center justify-center rounded-md bg-red-600 text-sm font-bold text-white shadow-sm transition hover:bg-red-700 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white"
                            title="Remove selected upload"
                            aria-label="Remove selected upload"
                            onClick={() => {
                              setEditForm((prev) => ({ ...prev, replaceFile: null }));
                              setReplacePreviewUrl((prev) => {
                                if (prev.startsWith("blob:")) URL.revokeObjectURL(prev);
                                return "";
                              });
                            }}
                          >
                            ×
                          </button>
                        </div>
                      ) : null}
                    </div>
                    <p className="muted small mb-0 mt-3">
                      {editForm.replaceFile?.name || "No file selected"}
                    </p>
                  </section>
                </>
              ) : (
                <section className="rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-deep)]/70 px-3 py-3 text-sm leading-relaxed text-[var(--admin-text-muted)]">
                  <p className="m-0 mb-3">
                    Editing source:{" "}
                    <code className="rounded bg-white/80 px-1.5 py-0.5 text-[13px] text-[var(--admin-text)] ring-1 ring-[var(--admin-border)]">
                      products/{editItem.sourceDocId}
                    </code>
                  </p>
                  {editGalleryImageOrder.length > 1 ? (
                    <p className="muted m-0 mb-3 text-[13px] leading-relaxed text-[var(--admin-text-muted)]">
                      Drag numbered thumbnails to change order on this product. The first stays the primary preview.
                    </p>
                  ) : null}
                  {editItem.sourceCollection === "products" && showArchitectureLockControlsInEdit ? (
                    <p className="muted m-0 mb-3 text-[11px] leading-relaxed">
                      Architecture · Non-hero slots: 🔒 blur until payment proof. Hero stays visible.
                    </p>
                  ) : null}
                  {editGalleryImageOrder.length ? (
                    <GalleryEditDraggableThumbnails
                      urls={editGalleryImageOrder}
                      disabled={saving}
                      onReorder={(next) => setEditGalleryImageOrder(next)}
                      onSetMain={(index) =>
                        setEditGalleryImageOrder((prev) => moveGalleryThumbOrder(prev, index, 0))
                      }
                      onDelete={(index) => {
                        setEditGalleryImageOrder((prev) => prev.filter((_, i) => i !== index));
                        setEditArchLockByUrl((prev) => {
                          const next = { ...prev };
                          const urlToDelete = editGalleryImageOrder[index];
                          delete next[urlToDelete];
                          return next;
                        });
                      }}
                      showArchitectureLocks={showArchitectureLockControlsInEdit}
                      lockByUrl={editArchLockByUrl}
                      onToggleLayoutLock={(url) =>
                        setEditArchLockByUrl((prev) => ({
                          ...prev,
                          [url]: !prev[url],
                        }))
                      }
                    />
                  ) : (
                    <p className="m-0 mt-2 text-xs">No images detected on product document.</p>
                  )}
                </section>
              )}
              <div className="flex flex-wrap items-center justify-end gap-2 border-t border-[var(--admin-border)] pt-5">
                <button type="button" className="btn btn-ghost transition hover:bg-black/5" onClick={closeEdit}>
                  Cancel
                </button>
                <button type="submit" className="btn btn-accent transition hover:brightness-105 active:scale-[0.99]" disabled={saving}>
                  {saving ? "Saving…" : "Save changes"}
                </button>
              </div>
            </form>
          </div>
        </div>
      ) : null}

      {bulkDeleteOpen ? (
        <div
          className="fixed inset-0 z-[61] flex items-center justify-center bg-slate-950/50 p-4 backdrop-blur-sm"
          role="presentation"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget && !saving) setBulkDeleteOpen(false);
          }}
        >
          <div
            className="card w-full max-w-md rounded-2xl border border-[var(--admin-border)] bg-white p-6 shadow-2xl ring-1 ring-black/5"
            role="dialog"
            aria-labelledby="ig-bulk-del-title"
          >
            <h3 id="ig-bulk-del-title" className="m-0 text-lg font-semibold text-[var(--admin-text)]">
              Delete {selectionCount} selected item{selectionCount === 1 ? "" : "s"}?
            </h3>
            <p className="muted mt-3 text-[15px] leading-relaxed">
              This runs the same delete action as each card&apos;s Delete button for every selected gallery
              row — including product-linked items (which remove the product-side gallery linkage as handled
              server-side).
            </p>
            <div className="mt-6 flex flex-wrap items-center justify-end gap-2">
              <button
                type="button"
                className="btn btn-ghost transition hover:bg-black/5"
                disabled={saving}
                onClick={() => setBulkDeleteOpen(false)}
              >
                Cancel
              </button>
              <button
                type="button"
                className="btn btn-danger transition hover:border-red-400 hover:bg-red-100/90 active:scale-[0.99]"
                disabled={saving || selectionCount === 0}
                onClick={() => void onBulkDeleteConfirm()}
              >
                {saving ? "Deleting…" : "Delete all selected"}
              </button>
            </div>
          </div>
        </div>
      ) : null}

      {deleteItem ? (
        <div
          className="fixed inset-0 z-[60] flex items-center justify-center bg-slate-950/50 p-4 backdrop-blur-sm"
          role="presentation"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget) setDeleteItem(null);
          }}
        >
          <div
            className="card w-full max-w-md rounded-2xl border border-[var(--admin-border)] bg-white shadow-2xl ring-1 ring-black/5"
            role="dialog"
            aria-labelledby="ig-del-title"
          >
            <h3 id="ig-del-title" className="m-0 text-lg font-semibold text-[var(--admin-text)]">
              Delete gallery item?
            </h3>
            <p className="muted mt-3 text-[15px] leading-relaxed">
              This deletes <strong>{deleteItem.title || deleteItem.id}</strong>
              {deleteItem.sourceCollection === "products"
                ? " from products and linked inspiration gallery rows."
                : " from inspiration gallery."}
              {deleteItem.storagePath ? " It also attempts to delete its storage file." : ""}
            </p>
            <div className="mt-6 flex flex-wrap items-center justify-end gap-2">
              <button
                type="button"
                className="btn btn-ghost transition hover:bg-black/5"
                onClick={() => setDeleteItem(null)}
              >
                Cancel
              </button>
              <button
                type="button"
                className="btn btn-danger transition hover:border-red-400 hover:bg-red-100/90 active:scale-[0.99]"
                disabled={saving}
                onClick={onConfirmDelete}
              >
                {saving ? "Deleting…" : "Delete"}
              </button>
            </div>
          </div>
        </div>
      ) : null}

      {lightbox ? <GalleryImageViewer lightbox={lightbox} setLightbox={setLightbox} /> : null}
    </>
  );
}

export default InspirationGalleryManagePage;
