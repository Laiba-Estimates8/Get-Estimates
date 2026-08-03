import React, { useState, useEffect, useMemo, useCallback, useRef } from "react";
import {
  listProductDrafts,
  countProductDrafts,
  updateProductDraft,
  deleteProductDraft,
  publishProductDraft,
  getHomeownerCategoriesAdminView,
  uploadProductDraftImage,
} from "../firebase/services";
import ProductPreviewDescription from "./ProductPreviewDescription.jsx";
import RichDescriptionEditor from "./RichDescriptionEditor.jsx";
import {
  HOMEOWNER_PROMOTED_CATEGORIES,
  homeownerCanonicalStorageFields,
  homeownerPromotedCategory,
  homeownerPromotedCategoryForRow,
  homeownerPromotedCategoryForStorage,
  rowMatchesHomeownerPromotedCategory,
  withHomeownerCategoryContractTags,
} from "../data/homeownerPromotedCategories.js";
import {
  draftCategoryDisplayTagGroups,
  hasDraftCategoryTag,
  removeManagedDraftCategoryTags,
  retainDraftTagsForCategory,
  selectedDraftCategoryTags,
  toggleDraftCategoryTag,
} from "../data/draftCategoryDisplayTags.js";
import { toFriendlyError } from "../utils/format";
import {
  draftCategoryRequiresSubcategory,
  validateDraftPublishSubcategory,
} from "../utils/draftPublishValidation";
import {
  WINDOW_DRAFT_GEORGIAN_DESIGNS,
  WINDOW_DRAFT_GLAZING_OPTIONS,
  WINDOW_DRAFT_SUBCATEGORIES,
  buildWindowDraftTags,
  isWindowsDraft,
  parseWindowDraftOptions,
  validateWindowDraftOptions,
} from "../utils/windowDraftMetadata";

const INITIAL_DRAFT_FETCH_ITEMS = 120;
const INITIAL_DRAFT_RENDER_ITEMS = 36;
const DRAFT_RENDER_BATCH_SIZE = 36;
const DRAFT_CACHE_TTL_MS = 5 * 60 * 1000;

let draftListCache = { items: [], total: null, cachedAt: 0 };

function moveDraftImageOrder(list, fromIndex, toIndex) {
  if (fromIndex === toIndex) return list;
  const next = [...list];
  const [removed] = next.splice(fromIndex, 1);
  next.splice(toIndex, 0, removed);
  return next;
}

function firstDraftTextValue(...values) {
  for (const value of values) {
    const text = String(value ?? "").trim();
    if (text) return text;
  }
  return "";
}

function parseDraftTagsText(value) {
  return [...new Set(
    String(value ?? "")
      .split(/[,;\n]/)
      .map((tag) => tag.trim())
      .filter(Boolean),
  )];
}

function normalizeDraftFilterText(value) {
  return String(value ?? "").trim().toLowerCase();
}

function draftPublishCategoryId(item) {
  if (isWindowsDraft(item)) return "windows";
  const storedCategoryId = String(item?.categoryId ?? "").trim();
  const promotedCategory =
    homeownerPromotedCategoryForRow(item) ||
    homeownerPromotedCategoryForStorage(storedCategoryId, item?.subCategoryId || "");
  return promotedCategory?.categoryId || storedCategoryId;
}

function draftPublishSubcategoryMissing(item) {
  return validateDraftPublishSubcategory({
    categoryId: draftPublishCategoryId(item),
    subCategoryId: item?.subCategoryId,
  });
}

function draftCategoryTokens(...values) {
  const tokens = new Set();
  for (const value of values) {
    const raw = normalizeDraftFilterText(value);
    if (!raw) continue;
    const spaced = raw
      .replace(/&/g, " and ")
      .replace(/[_-]+/g, " ")
      .replace(/[^a-z0-9]+/g, " ")
      .replace(/\s+/g, " ")
      .trim();
    const compact = spaced.replace(/\s+/g, "");
    const snake = spaced.replace(/\s+/g, "_");
    for (const token of [raw, spaced, compact, snake]) {
      if (token) tokens.add(token);
    }
    const words = spaced.split(" ").filter(Boolean);
    if (words.length) {
      const last = words[words.length - 1];
      if (last.length > 3 && last.endsWith("s")) {
        const singular = [...words.slice(0, -1), last.slice(0, -1)].join(" ");
        tokens.add(singular);
        tokens.add(singular.replace(/\s+/g, ""));
        tokens.add(singular.replace(/\s+/g, "_"));
      }
    }
    const withoutAnd = spaced.replace(/\band\b/g, " ").replace(/\s+/g, " ").trim();
    if (withoutAnd && withoutAnd !== spaced) {
      tokens.add(withoutAnd);
      tokens.add(withoutAnd.replace(/\s+/g, ""));
      tokens.add(withoutAnd.replace(/\s+/g, "_"));
    }
  }
  return tokens;
}

function shouldShowDraftSubcategoryOptions(category) {
  const tokens = draftCategoryTokens(category?.id, category?.label);
  return !(
    tokens.has("space designer") ||
    tokens.has("spacedesigner") ||
    tokens.has("space_designer") ||
    tokens.has("ceilings") ||
    tokens.has("ceiling") ||
    tokens.has("architecture")
  );
}

function DraftGeorgianBarIcon({ design }) {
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

function DraftQueueStat({ label, value, tone = "default" }) {
  const toneClass =
    tone === "accent"
      ? "border-[rgba(79,150,114,0.24)] bg-[rgba(79,150,114,0.10)] text-[var(--admin-accent-strong)]"
      : tone === "warn"
        ? "border-amber-200 bg-amber-50 text-amber-800"
        : "border-[var(--admin-border)] bg-white text-[var(--admin-text)]";
  return (
    <div className={`draft-luxury-stat min-w-0 border px-4 py-3 ${toneClass}`}>
      <p className="m-0 text-[11px] font-semibold uppercase tracking-wide opacity-75">{label}</p>
      <p className="m-0 mt-1 text-2xl font-black tabular-nums leading-none">{value}</p>
    </div>
  );
}

function DraftEditImageThumbnails({ urls, disabled, onReorder }) {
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
      ?.closest?.("[data-draft-edit-thumb-index]");
    const targetIndex = Number.parseInt(
      target?.getAttribute?.("data-draft-edit-thumb-index") ?? "",
      10,
    );
    setDropIndex(Number.isNaN(targetIndex) ? drag.index : targetIndex);
  }

  function finishPointerDrag(event) {
    const drag = pointerDragRef.current;
    if (drag.index < 0) return;
    const target = document
      .elementFromPoint(event.clientX, event.clientY)
      ?.closest?.("[data-draft-edit-thumb-index]");
    const targetIndex = Number.parseInt(
      target?.getAttribute?.("data-draft-edit-thumb-index") ?? "",
      10,
    );
    if (drag.moved && !Number.isNaN(targetIndex) && targetIndex !== drag.index) {
      onReorder(moveDraftImageOrder(urls, drag.index, targetIndex));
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
      {urls.map((url, index) => (
        <div
          key={`${url}-${index}`}
          data-draft-edit-thumb-index={index}
          draggable={!disabled}
          title="Drag to reorder. The first photo is the hero."
          onPointerDown={(e) => {
            if (disabled || e.button !== 0) return;
            pointerDragRef.current = { index, startX: e.clientX, startY: e.clientY, moved: false };
            setDragIndex(index);
            setDropIndex(index);
            setDragGhost({ x: e.clientX, y: e.clientY });
          }}
          onPointerEnter={() => {
            if (!disabled && dragIndex >= 0) setDropIndex(index);
          }}
          onDragStart={(e) => {
            dragIndexRef.current = index;
            setDragIndex(index);
            setDropIndex(index);
            e.dataTransfer.effectAllowed = "move";
            e.dataTransfer.setData("text/plain", String(index));
          }}
          onDragEnd={clearDragState}
          onDragOver={(e) => {
            e.preventDefault();
            e.dataTransfer.dropEffect = "move";
            setDropIndex(index);
          }}
          onDrop={(e) => {
            e.preventDefault();
            const parsed = Number.parseInt(e.dataTransfer.getData("text/plain"), 10);
            const from = dragIndexRef.current ?? (Number.isNaN(parsed) ? null : parsed);
            if (from != null && from !== index) onReorder(moveDraftImageOrder(urls, from, index));
            clearDragState();
          }}
          className={[
            "group relative flex h-24 w-24 shrink-0 overflow-hidden rounded-[10px] border border-[var(--admin-border)] bg-white shadow-sm",
            disabled ? "cursor-not-allowed opacity-60" : "cursor-grab active:cursor-grabbing",
            dragIndex === index ? "opacity-40" : "",
            dropIndex === index && dragIndex >= 0 ? "ring-2 ring-[var(--admin-accent)] ring-offset-2" : "",
          ].filter(Boolean).join(" ")}
        >
          <span className="pointer-events-none absolute left-1 top-1 z-10 rounded bg-black/60 px-1.5 py-0.5 text-[10px] font-bold tabular-nums text-white">
            {index + 1}
          </span>
          <img
            src={url}
            alt=""
            className="h-full w-full bg-white object-contain"
            draggable={false}
            loading="lazy"
            decoding="async"
          />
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

export default function DraftModule() {
  const hasFreshDraftCacheRef = useRef(
    draftListCache.items.length > 0 && Date.now() - draftListCache.cachedAt < DRAFT_CACHE_TTL_MS,
  );
  const [items, setItems] = useState(() => (hasFreshDraftCacheRef.current ? draftListCache.items : []));
  const [totalDraftCount, setTotalDraftCount] = useState(() =>
    hasFreshDraftCacheRef.current ? draftListCache.total : null,
  );
  const [loading, setLoading] = useState(() => !hasFreshDraftCacheRef.current);
  const [error, setError] = useState("");
  const [successMsg, setSuccessMsg] = useState("");
  const [searchQuery, setSearchQuery] = useState("");
  const [selectedCategory, setSelectedCategory] = useState("all");
  const [taxonomy, setTaxonomy] = useState(null);
  const selectAllFilteredRef = useRef(null);
  const draftLoadGenerationRef = useRef(0);
  const draftLoadMoreRef = useRef(null);
  const [visibleDraftCount, setVisibleDraftCount] = useState(INITIAL_DRAFT_RENDER_ITEMS);
  const [selectedIds, setSelectedIds] = useState({});
  const [editItem, setEditItem] = useState(null);
  const [previewItem, setPreviewItem] = useState(null);
  const [previewIndex, setPreviewIndex] = useState(0);
  const [saving, setSaving] = useState(false);
  const [editImageOrder, setEditImageOrder] = useState([]);
  const [editReplaceFile, setEditReplaceFile] = useState(null);
  const [editReplacePreviewUrl, setEditReplacePreviewUrl] = useState("");
  const [editValidationError, setEditValidationError] = useState("");

  // Form state for editing
  const [editForm, setEditForm] = useState({
    title: "",
    description: "",
    descriptionHtml: "",
    promotedCategoryId: "",
    categoryId: "",
    subCategoryId: "",
    tagsText: "",
    displayTagsText: "",
    windowGlazingAvailability: "",
    windowGeorgianBar: "",
    windowGeorgianBarDesign: "",
    windowPanelCount: null,
    windowMesh: "",
  });

  // Fetch all drafts and taxonomy on mount
  useEffect(() => {
    loadDrafts({ showLoading: !hasFreshDraftCacheRef.current });
    loadTaxonomy();
  }, []);

  const loadDrafts = async (options = {}) => {
    const showLoading = options?.showLoading !== false;
    const loadGeneration = ++draftLoadGenerationRef.current;
    if (showLoading) setLoading(true);
    setError("");
    try {
      const [draftCount, initialDrafts] = await Promise.all([
        countProductDrafts(),
        listProductDrafts(INITIAL_DRAFT_FETCH_ITEMS),
      ]);
      if (loadGeneration !== draftLoadGenerationRef.current) return;
      setItems(initialDrafts);
      setTotalDraftCount(draftCount);
      setLoading(false);

      if (draftCount > initialDrafts.length) {
        listProductDrafts(draftCount)
          .then((drafts) => {
            if (loadGeneration === draftLoadGenerationRef.current) setItems(drafts);
          })
          .catch(() => {
            // Keep the usable first batch visible if background loading fails.
          });
      }
    } catch (err) {
      if (loadGeneration !== draftLoadGenerationRef.current) return;
      setError(toFriendlyError(err, "Failed to load drafts."));
    } finally {
      if (loadGeneration === draftLoadGenerationRef.current) setLoading(false);
    }
  };

  useEffect(() => {
    draftListCache = { items, total: totalDraftCount, cachedAt: Date.now() };
  }, [items, totalDraftCount]);

  const loadTaxonomy = async () => {
    try {
      const view = await getHomeownerCategoriesAdminView();
      if (view) {
        setTaxonomy({
          mainCategories: view.mainCategories || [],
          subCategoriesByMain: view.subCategoriesByMain || {},
        });
      }
    } catch (err) {
      console.error("Failed to load category taxonomy:", err);
    }
  };

  // Filter drafts based on search query and category selector
  const filteredDrafts = useMemo(() => {
    const selectedMainCategory = taxonomy?.mainCategories?.find((cat) => cat.id === selectedCategory);
    const selectedSubCategories = Object.values(taxonomy?.subCategoriesByMain || {})
      .flat()
      .filter((cat) => cat?.id === selectedCategory || cat?.label === selectedMainCategory?.label);
    const selectedCategoryTokens = draftCategoryTokens(
      selectedCategory,
      selectedMainCategory?.id,
      selectedMainCategory?.label,
      ...selectedSubCategories.flatMap((cat) => [cat?.id, cat?.label]),
    );
    return items.filter((item) => {
      const itemCategoryTokens = draftCategoryTokens(
        item.categoryId,
        item.category,
        item.categoryLabel,
        item.subCategoryId,
        item.subCategory,
        item.subCategoryLabel,
        item.tag,
        ...(Array.isArray(item.tags) ? item.tags : []),
      );
      const selectedIsPromoted = HOMEOWNER_PROMOTED_CATEGORIES.some(
        (category) => category.id === selectedCategory,
      );
      const matchesCategory =
        selectedCategory === "all" ||
        (selectedIsPromoted
          ? rowMatchesHomeownerPromotedCategory(item, selectedCategory)
          : [...selectedCategoryTokens].some((selected) => itemCategoryTokens.has(selected)));

      const q = searchQuery.toLowerCase().trim();
      const searchable = [
        item.title,
        item.description,
        item.descriptionText,
        item.descriptionHtml,
        item.category,
        item.categoryId,
        item.categoryLabel,
        item.subCategory,
        item.subCategoryId,
        item.subCategoryLabel,
        item.tag,
        ...(Array.isArray(item.tags) ? item.tags : []),
      ]
        .map((part) => String(part ?? "").toLowerCase())
        .join(" ");
      const matchesSearch =
        !q || searchable.includes(q);

      return matchesCategory && matchesSearch;
    });
  }, [items, selectedCategory, searchQuery, taxonomy]);

  const visibleDrafts = useMemo(
    () => filteredDrafts.slice(0, visibleDraftCount),
    [filteredDrafts, visibleDraftCount],
  );

  useEffect(() => {
    setVisibleDraftCount(INITIAL_DRAFT_RENDER_ITEMS);
  }, [searchQuery, selectedCategory]);

  useEffect(() => {
    const target = draftLoadMoreRef.current;
    if (!target || visibleDraftCount >= filteredDrafts.length || typeof IntersectionObserver === "undefined") {
      return undefined;
    }
    const observer = new IntersectionObserver(
      (entries) => {
        if (entries.some((entry) => entry.isIntersecting)) {
          setVisibleDraftCount((count) =>
            Math.min(filteredDrafts.length, count + DRAFT_RENDER_BATCH_SIZE),
          );
        }
      },
      { rootMargin: "700px 0px" },
    );
    observer.observe(target);
    return () => observer.disconnect();
  }, [filteredDrafts.length, visibleDraftCount]);

  const categoryFilterOptions = useMemo(() => {
    const options = [];
    const seenValues = new Set();
    const seenLabels = new Set();

    const addOption = (id, label) => {
      const value = String(id ?? "").trim();
      const text = String(label ?? "").trim();
      const labelKey = normalizeDraftFilterText(text);
      if (!value || !text || seenValues.has(value) || seenLabels.has(labelKey)) return;
      seenValues.add(value);
      seenLabels.add(labelKey);
      options.push({ id: value, label: text });
    };

    for (const category of HOMEOWNER_PROMOTED_CATEGORIES) {
      addOption(category.id, category.label);
    }

    for (const category of taxonomy?.mainCategories || []) {
      if (!shouldShowDraftSubcategoryOptions(category)) continue;
      for (const subCategory of taxonomy?.subCategoriesByMain?.[category?.id] || []) {
        addOption(subCategory?.id, subCategory?.label);
      }
    }

    return options;
  }, [taxonomy]);

  const selectedDrafts = useMemo(() => {
    const chosen = Object.entries(selectedIds)
      .filter(([, v]) => v)
      .map(([id]) => id);
    if (!chosen.length) return [];
    const set = new Set(chosen);
    return filteredDrafts.filter((item) => set.has(item.id));
  }, [filteredDrafts, selectedIds]);

  const filteredSelectedCount = useMemo(() =>
    filteredDrafts.reduce((acc, item) => acc + (selectedIds[item.id] ? 1 : 0), 0),
    [filteredDrafts, selectedIds],
  );

  const allFilteredSelected = filteredDrafts.length > 0 && filteredSelectedCount === filteredDrafts.length;
  const selectionCount = selectedDrafts.length;
  const hasActiveFilters = searchQuery.trim() || selectedCategory !== "all";

  const queueStats = useMemo(() => {
    const withImages = items.reduce((acc, item) => acc + (item.imageUrl ? 1 : 0), 0);
    const categorySet = new Set(
      items
        .map((item) => String(item.category || item.categoryId || "").trim())
        .filter(Boolean),
    );
    return {
      total: items.length,
      totalAll: totalDraftCount ?? items.length,
      visible: filteredDrafts.length,
      selected: selectionCount,
      withImages,
      missingImages: Math.max(0, items.length - withImages),
      categories: categorySet.size,
    };
  }, [filteredDrafts.length, items, selectionCount, totalDraftCount]);

  useEffect(() => {
    const el = selectAllFilteredRef.current;
    if (!el) return;
    el.indeterminate = filteredSelectedCount > 0 && filteredSelectedCount < filteredDrafts.length;
  }, [filteredSelectedCount, filteredDrafts.length]);

  useEffect(() => {
    const valid = new Set(items.map((item) => item.id));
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

  const clearSelection = useCallback(() => setSelectedIds({}), []);

  const toggleSelectAllFiltered = useCallback((checked) => {
    setSelectedIds((prev) => {
      const next = { ...prev };
      for (const item of filteredDrafts) {
        if (checked) next[item.id] = true;
        else delete next[item.id];
      }
      return next;
    });
  }, [filteredDrafts]);

  const toggleRowSelected = useCallback((rowId, checked) => {
    setSelectedIds((prev) => {
      const next = { ...prev };
      if (checked) next[rowId] = true;
      else delete next[rowId];
      return next;
    });
  }, []);

  const handleEditClick = (item) => {
    const list = Array.isArray(item.galleryImageUrls) ? item.galleryImageUrls : [];
    const fallback = typeof item.imageUrl === "string" ? item.imageUrl.trim() : "";
    const images = [...new Set([...list, fallback].map((url) => String(url ?? "").trim()).filter(Boolean))];
    const tags = [...(Array.isArray(item.tags) ? item.tags : []), item.tag].filter(Boolean);
    const windowOptions = parseWindowDraftOptions(tags);
    const storedCategoryId = isWindowsDraft(item) ? "windows" : item.categoryId || "";
    const promotedCategory =
      homeownerPromotedCategoryForRow(item) ||
      homeownerPromotedCategoryForStorage(storedCategoryId, item.subCategoryId || "");
    const categoryId = promotedCategory?.categoryId || storedCategoryId;
    setEditItem(item);
    setEditImageOrder(images);
    setEditReplaceFile(null);
    setEditReplacePreviewUrl("");
    setEditValidationError("");
    const existingCategoryTags = Array.isArray(item.categoryTags)
      ? item.categoryTags
      : Array.isArray(item.displayTags)
        ? item.displayTags
        : [];
    const existingSearchKeywords = Array.isArray(item.searchKeywords)
      ? item.searchKeywords
      : removeManagedDraftCategoryTags(tags).filter((tag) => !String(tag).includes(":"));
    setEditForm({
      title: item.title || "",
      description: item.descriptionText || item.description || "",
      descriptionHtml: item.descriptionHtml || "",
      promotedCategoryId: promotedCategory?.id || "",
      categoryId,
      subCategoryId: promotedCategory?.subCategoryId || item.subCategoryId || "",
      tagsText: existingSearchKeywords.join(", "),
      displayTagsText: (existingCategoryTags.length
        ? existingCategoryTags
        : selectedDraftCategoryTags(tags, promotedCategory?.id, promotedCategory?.subCategoryId || item.subCategoryId || "", item.subCategory || item.subCategoryLabel || "")
      ).join(", "),
      windowGlazingAvailability: windowOptions.glazingAvailability,
      windowGeorgianBar: windowOptions.georgianBar,
      windowGeorgianBarDesign: windowOptions.georgianBarDesign,
      windowPanelCount: windowOptions.panelCount,
      windowMesh: windowOptions.meshAvailability,
    });
  };

  const closeEdit = () => {
    setEditItem(null);
    setEditValidationError("");
    setEditReplaceFile(null);
    setEditReplacePreviewUrl((prev) => {
      if (prev.startsWith("blob:")) URL.revokeObjectURL(prev);
      return "";
    });
  };

  useEffect(() => {
    return () => {
      if (editReplacePreviewUrl.startsWith("blob:")) URL.revokeObjectURL(editReplacePreviewUrl);
    };
  }, [editReplacePreviewUrl]);

  const handleFormChange = (field, value) => {
    setEditForm((prev) => {
      if (field === "promotedCategoryId") {
        const promotedCategory = homeownerPromotedCategory(value);
        return {
          ...prev,
          promotedCategoryId: value,
          categoryId: promotedCategory?.categoryId || "",
          subCategoryId: promotedCategory?.subCategoryId || "",
          windowGlazingAvailability: "",
          windowGeorgianBar: "",
          windowGeorgianBarDesign: "",
          windowPanelCount: null,
          windowMesh: "",
          tagsText: removeManagedDraftCategoryTags(parseDraftTagsText(prev.tagsText)).join(", "),
          displayTagsText: "",
        };
      }
      const next = { ...prev, [field]: value };
      if (field === "subCategoryId" && prev.promotedCategoryId === "space_designer") {
        next.tagsText = removeManagedDraftCategoryTags(parseDraftTagsText(prev.tagsText)).join(", ");
        next.displayTagsText = "";
      }
      if (field === "subCategoryId" && value === "fixed_window") {
        next.windowPanelCount = null;
        next.windowMesh = "";
      }
      if (field === "windowGlazingAvailability" && value === "single") {
        next.windowGeorgianBar = "";
        next.windowGeorgianBarDesign = "";
      }
      if (field === "windowGeorgianBar" && value !== "yes") {
        next.windowGeorgianBarDesign = "";
      }
      return next;
    });
    setEditValidationError("");
  };

  const handleCategoryDisplayTagToggle = (tag) => {
    setEditForm((prev) => ({
      ...prev,
      displayTagsText: toggleDraftCategoryTag(parseDraftTagsText(prev.displayTagsText), tag).join(", "),
    }));
    setEditValidationError("");
  };

  const handleSave = async (publishImmediate = false) => {
    if (!editItem) return;
    const editingWindows = editForm.categoryId === "windows";
    const subcategoryValidation = validateDraftPublishSubcategory({
      categoryId: editForm.categoryId,
      subCategoryId: editForm.subCategoryId,
    });
    const windowValidation = editingWindows
      ? validateWindowDraftOptions({
          subCategoryId: editForm.subCategoryId,
          glazingAvailability: editForm.windowGlazingAvailability,
          georgianBar: editForm.windowGeorgianBar,
          georgianBarDesign: editForm.windowGeorgianBarDesign,
          panelCount: editForm.windowPanelCount,
          meshAvailability: editForm.windowMesh,
        })
      : [];
    const publishValidation = [...new Set([...subcategoryValidation, ...windowValidation])];
    if (publishImmediate && publishValidation.length) {
      setEditValidationError(`Complete before publishing: ${publishValidation.join(", ")}.`);
      return;
    }
    setSaving(true);
    setError("");
    setSuccessMsg("");

    try {
      let parsedTags = parseDraftTagsText(editForm.tagsText);
      let displayTags = parseDraftTagsText(editForm.displayTagsText);
      const promotedCategory = homeownerPromotedCategory(editForm.promotedCategoryId);
      if (editingWindows) {
        const windowTagOptions = {
          subCategoryId: editForm.subCategoryId,
          glazingAvailability: editForm.windowGlazingAvailability,
          georgianBar: editForm.windowGeorgianBar,
          georgianBarDesign: editForm.windowGeorgianBarDesign,
          panelCount: editForm.windowPanelCount,
          meshAvailability: editForm.windowMesh,
        };
        parsedTags = buildWindowDraftTags(parsedTags, windowTagOptions);
        displayTags = buildWindowDraftTags([], windowTagOptions).filter((tag) => !tag.includes(":"));
      }

      const categoryId = String(editForm.categoryId ?? "").trim();
      const subCategoryId = String(editForm.subCategoryId ?? "").trim();
      const mainCategoryLabel = firstDraftTextValue(
        taxonomy?.mainCategories?.find((c) => c.id === categoryId)?.label,
        editItem.category,
        editItem.categoryLabel,
      );

      const subCategoryLabel = firstDraftTextValue(
        taxonomy?.subCategoriesByMain?.[categoryId]?.find((s) => s.id === subCategoryId)?.label,
        editItem.subCategory,
        editItem.subCategoryLabel,
      );
      parsedTags = retainDraftTagsForCategory(
        parsedTags,
        promotedCategory?.id,
        subCategoryId,
        subCategoryLabel,
      );
      if (!editingWindows) {
        displayTags = selectedDraftCategoryTags(
          displayTags,
          promotedCategory?.id,
          subCategoryId,
          subCategoryLabel,
        );
      }
      parsedTags = withHomeownerCategoryContractTags(parsedTags, {
        promotedId: promotedCategory?.id,
        categoryId,
        subCategoryId,
      });
      const canonicalStorage = homeownerCanonicalStorageFields(
        promotedCategory?.id,
        { subCategoryId, subCategoryLabel },
      );

      const nextDescription = editForm.description.trim();
      const patch = {
        title: editForm.title.trim(),
        description: nextDescription,
        descriptionText: nextDescription,
        descriptionHtml: editForm.descriptionHtml || "",
        categoryId: canonicalStorage?.categoryId ?? categoryId,
        category: canonicalStorage?.category ?? mainCategoryLabel,
        categoryLabel: canonicalStorage?.categoryLabel ?? mainCategoryLabel,
        subCategoryId: canonicalStorage?.subCategoryId ?? subCategoryId,
        subCategory: canonicalStorage?.subCategory ?? subCategoryLabel,
        subCategoryLabel:
          canonicalStorage?.subCategoryLabel ?? subCategoryLabel,
        tags: parsedTags,
        searchKeywords: parseDraftTagsText(editForm.tagsText),
        categoryTags: displayTags,
        displayTags,
        tag: parsedTags[0] || "",
        status: publishImmediate ? "active" : "draft",
      };

      let nextImageOrder = [...editImageOrder];
      if (editReplaceFile) {
        const uploaded = await uploadProductDraftImage({
          draftId: editItem.sourceDocId,
          file: editReplaceFile,
        });
        if (uploaded.imageUrl) {
          nextImageOrder = nextImageOrder.length
            ? [uploaded.imageUrl, ...nextImageOrder.slice(1)]
            : [uploaded.imageUrl];
        }
      }
      nextImageOrder = [...new Set(nextImageOrder.map((url) => String(url ?? "").trim()).filter(Boolean))];
      if (nextImageOrder.length) {
        patch.imageUrls = nextImageOrder;
        patch.galleryImageUrls = nextImageOrder;
        patch.imageUrl = nextImageOrder[0];
        patch.primaryImageUrl = nextImageOrder[0];
        patch.thumbnailUrl = nextImageOrder[0];
      }

      if (publishImmediate) {
        // Update draft with new data first, then publish
        await updateProductDraft(editItem.sourceDocId, patch);
        await publishProductDraft(editItem.sourceDocId);
      } else {
        // Just update the draft
        await updateProductDraft(editItem.sourceDocId, patch);
      }

      setSuccessMsg(
        publishImmediate
          ? `"${patch.title}" has been successfully published to the live gallery!`
          : `Changes to "${patch.title}" saved successfully.`
      );

      draftLoadGenerationRef.current += 1;
      closeEdit();
      if (publishImmediate) {
        setItems((current) => current.filter((row) => row.sourceDocId !== editItem.sourceDocId));
        setTotalDraftCount((count) => (typeof count === "number" ? Math.max(0, count - 1) : count));
      } else {
        setItems((current) =>
          current.map((row) =>
            row.sourceDocId === editItem.sourceDocId
              ? { ...row, ...patch, updatedAtMs: Date.now() }
              : row,
          ),
        );
      }
    } catch (err) {
      setError(toFriendlyError(err, "Failed to save design details."));
    } finally {
      setSaving(false);
    }
  };

  const handlePublishDirect = async (item) => {
    if (draftPublishSubcategoryMissing(item).length) {
      handleEditClick(item);
      setEditValidationError("Select a subcategory before approving and publishing this design.");
      return;
    }
    if (isWindowsDraft(item)) {
      handleEditClick(item);
      setEditValidationError("Review and complete the required Window options before publishing.");
      return;
    }
    if (!window.confirm(`Are you sure you want to publish "${item.title || "Untitled"}" to the live gallery?`)) {
      return;
    }
    setError("");
    setSuccessMsg("");
    try {
      await publishProductDraft(item.sourceDocId);
      draftLoadGenerationRef.current += 1;
      setItems((current) => current.filter((row) => row.sourceDocId !== item.sourceDocId));
      setTotalDraftCount((count) => (typeof count === "number" ? Math.max(0, count - 1) : count));
      setSuccessMsg(`"${item.title || "Untitled"}" published successfully!`);
    } catch (err) {
      setError(toFriendlyError(err, "Failed to publish draft."));
    }
  };

  const handleBulkPublish = async () => {
    const rows = selectedDrafts;
    if (!rows.length) return;
    const missingSubcategoryDraft = rows.find((row) => draftPublishSubcategoryMissing(row).length);
    if (missingSubcategoryDraft) {
      handleEditClick(missingSubcategoryDraft);
      setEditValidationError("Select a subcategory before approving and publishing this design.");
      return;
    }
    const windowDraft = rows.find(isWindowsDraft);
    if (windowDraft) {
      handleEditClick(windowDraft);
      setEditValidationError("Windows drafts must be reviewed and published individually after completing all required options.");
      return;
    }
    if (!window.confirm("Approve and publish " + rows.length + " selected draft" + (rows.length === 1 ? "" : "s") + " to the live gallery?")) {
      return;
    }
    setError("");
    setSuccessMsg("");
    setSaving(true);
    try {
      let ok = 0;
      let fail = 0;
      const publishedIds = [];
      const concurrency = 3;
      for (let i = 0; i < rows.length; i += concurrency) {
        const chunk = rows.slice(i, i + concurrency);
        const results = await Promise.allSettled(chunk.map((row) => publishProductDraft(row.sourceDocId)));
        for (let resultIndex = 0; resultIndex < results.length; resultIndex += 1) {
          const result = results[resultIndex];
          if (result.status === "fulfilled") {
            ok += 1;
            publishedIds.push(chunk[resultIndex].sourceDocId);
          } else {
            fail += 1;
          }
        }
      }
      clearSelection();
      if (publishedIds.length) {
        draftLoadGenerationRef.current += 1;
        const publishedIdSet = new Set(publishedIds);
        setItems((current) => current.filter((row) => !publishedIdSet.has(row.sourceDocId)));
        setTotalDraftCount((count) =>
          typeof count === "number" ? Math.max(0, count - publishedIds.length) : count,
        );
      }
      setSuccessMsg(fail > 0 ? "Published " + ok + " draft" + (ok === 1 ? "" : "s") + ". " + fail + " failed." : "Published " + ok + " draft" + (ok === 1 ? "" : "s") + " successfully.");
    } catch (err) {
      setError(toFriendlyError(err, "Bulk publish failed."));
    } finally {
      setSaving(false);
    }
  };

  const handleBulkDelete = async () => {
    const rows = selectedDrafts;
    if (!rows.length) return;
    const label = rows.length === 1 ? "selected draft" : `${rows.length} selected drafts`;
    if (!window.confirm(`Permanently delete ${label}? This action cannot be undone.`)) {
      return;
    }
    setError("");
    setSuccessMsg("");
    setSaving(true);
    try {
      let ok = 0;
      let fail = 0;
      const deletedIds = [];
      const concurrency = 3;
      for (let i = 0; i < rows.length; i += concurrency) {
        const chunk = rows.slice(i, i + concurrency);
        const results = await Promise.allSettled(
          chunk.map((row) => deleteProductDraft(row.sourceDocId, row.storagePath)),
        );
        for (let resultIndex = 0; resultIndex < results.length; resultIndex += 1) {
          const result = results[resultIndex];
          if (result.status === "fulfilled") {
            ok += 1;
            deletedIds.push(chunk[resultIndex].sourceDocId);
          } else {
            fail += 1;
          }
        }
      }
      clearSelection();
      if (deletedIds.length) {
        draftLoadGenerationRef.current += 1;
        const deletedIdSet = new Set(deletedIds);
        setItems((current) => current.filter((row) => !deletedIdSet.has(row.sourceDocId)));
        setTotalDraftCount((count) =>
          typeof count === "number" ? Math.max(0, count - deletedIds.length) : count,
        );
      }
      setSuccessMsg(
        fail > 0
          ? `Deleted ${ok} draft${ok === 1 ? "" : "s"}. ${fail} failed.`
          : `Deleted ${ok} draft${ok === 1 ? "" : "s"} successfully.`,
      );
    } catch (err) {
      setError(toFriendlyError(err, "Bulk delete failed."));
    } finally {
      setSaving(false);
    }
  };

  const handleDeleteClick = async (item) => {
    if (!window.confirm(`Are you sure you want to discard/delete "${item.title || "Untitled"}"? This action cannot be undone.`)) {
      return;
    }
    setError("");
    setSuccessMsg("");
    try {
      await deleteProductDraft(item.sourceDocId, item.storagePath);
      draftLoadGenerationRef.current += 1;
      setItems((current) => current.filter((row) => row.sourceDocId !== item.sourceDocId));
      setTotalDraftCount((count) => (typeof count === "number" ? Math.max(0, count - 1) : count));
      setSuccessMsg(`"${item.title || "Untitled"}" deleted successfully.`);
    } catch (err) {
      setError(toFriendlyError(err, "Failed to delete item."));
    }
  };

  // Get active subcategories based on category form selection
  const activeSubCategories = useMemo(() => {
    if (!editForm.categoryId || !taxonomy) return [];
    const promotedCategory = homeownerPromotedCategory(editForm.promotedCategoryId);
    if (promotedCategory?.subCategoryId) return [];
    const configured = taxonomy.subCategoriesByMain?.[editForm.categoryId] || [];
    if (editForm.categoryId !== "windows") return configured;
    const byId = new Map(configured.map((item) => [item.id, item]));
    return WINDOW_DRAFT_SUBCATEGORIES.map((fallback) => ({
      ...fallback,
      ...(byId.get(fallback.id) || {}),
    }));
  }, [editForm.categoryId, editForm.promotedCategoryId, taxonomy]);

  const selectedPromotedCategory = useMemo(
    () => homeownerPromotedCategory(editForm.promotedCategoryId),
    [editForm.promotedCategoryId],
  );

  const selectedSubCategoryLabel = useMemo(
    () => activeSubCategories.find((item) => item.id === editForm.subCategoryId)?.label || "",
    [activeSubCategories, editForm.subCategoryId],
  );

  const categoryDisplayTagGroups = useMemo(
    () => draftCategoryDisplayTagGroups(
      editForm.promotedCategoryId,
      editForm.subCategoryId,
      selectedSubCategoryLabel,
    ),
    [editForm.promotedCategoryId, editForm.subCategoryId, selectedSubCategoryLabel],
  );

  const selectedEditTags = useMemo(
    () => parseDraftTagsText(editForm.displayTagsText),
    [editForm.displayTagsText],
  );

  const windowPublishMissing = useMemo(() => {
    if (editForm.categoryId !== "windows") return [];
    return validateWindowDraftOptions({
      subCategoryId: editForm.subCategoryId,
      glazingAvailability: editForm.windowGlazingAvailability,
      georgianBar: editForm.windowGeorgianBar,
      georgianBarDesign: editForm.windowGeorgianBarDesign,
      panelCount: editForm.windowPanelCount,
      meshAvailability: editForm.windowMesh,
    });
  }, [editForm]);

  const subcategoryPublishMissing = useMemo(
    () => validateDraftPublishSubcategory({
      categoryId: editForm.categoryId,
      subCategoryId: editForm.subCategoryId,
    }),
    [editForm.categoryId, editForm.subCategoryId],
  );

  const editPublishMissing = useMemo(
    () => [...new Set([...subcategoryPublishMissing, ...windowPublishMissing])],
    [subcategoryPublishMissing, windowPublishMissing],
  );

  const previewImages = useMemo(() => {
    if (!previewItem) return [];
    const list = Array.isArray(previewItem.galleryImageUrls) ? previewItem.galleryImageUrls : [];
    const fallback = typeof previewItem.imageUrl === "string" ? previewItem.imageUrl.trim() : "";
    return [...new Set([...list, fallback].map((url) => String(url ?? "").trim()).filter(Boolean))];
  }, [previewItem]);

  const openPreview = (item, index = 0) => {
    const list = Array.isArray(item?.galleryImageUrls) ? item.galleryImageUrls : [];
    const fallback = typeof item?.imageUrl === "string" ? item.imageUrl.trim() : "";
    const images = [...new Set([...list, fallback].map((url) => String(url ?? "").trim()).filter(Boolean))];
    if (!images.length) return;
    setPreviewItem(item);
    setPreviewIndex(Math.max(0, Math.min(index, images.length - 1)));
  };

  const closePreview = () => {
    setPreviewItem(null);
    setPreviewIndex(0);
  };

  const showPreviewPrev = () => {
    setPreviewIndex((current) => (current <= 0 ? current : current - 1));
  };

  const showPreviewNext = () => {
    setPreviewIndex((current) => (current >= previewImages.length - 1 ? current : current + 1));
  };

  return (
    <div className="space-y-6 max-w-7xl mx-auto p-4 md:p-6 text-[var(--admin-text)]">
      {/* Header section */}
      <div className="draft-luxury-hero flex flex-col gap-5">
        <div className="flex flex-col gap-4 md:flex-row md:items-start md:justify-between">
          <div className="max-w-3xl">
            <p className="m-0 text-[11px] font-bold uppercase tracking-[0.18em] text-[var(--admin-accent-strong)]">
              Review queue
            </p>
          <h2 className="m-0 text-2xl font-black tracking-tight text-[var(--admin-text)] md:text-3xl">
            Design Drafts Portal
          </h2>
          <p className="mt-1.5 text-[15px] leading-relaxed text-[var(--admin-text-muted)]">
            Review, refine, and approve designs generated automatically from Google Drive & Groq AI uploads.
          </p>
          </div>
          <div className="flex shrink-0 justify-start md:justify-end">
        <button
          onClick={loadDrafts}
          className="btn btn-outline gap-2"
          disabled={loading}
        >
          {loading ? (
            <span className="h-4 w-4 border-2 border-[var(--admin-text-muted)]/30 border-t-[var(--admin-accent)] rounded-full animate-spin" />
          ) : (
            "🔄"
          )}
          Refresh Queue
        </button>
          </div>
        </div>
        <div className="grid grid-cols-2 gap-3 md:grid-cols-5">
          <DraftQueueStat label="All drafts" value={queueStats.totalAll} tone="accent" />
          <DraftQueueStat label="Visible" value={queueStats.visible} />
          <DraftQueueStat label="Selected" value={queueStats.selected} />
          <DraftQueueStat label="With images" value={queueStats.withImages} />
          <DraftQueueStat label="Needs image" value={queueStats.missingImages} tone={queueStats.missingImages ? "warn" : "default"} />
        </div>
      </div>

      {/* Alerts */}
      {error && (
        <div className="p-4 bg-red-500/10 border border-red-500/20 text-red-700 rounded-2xl text-sm flex items-center gap-3">
          <span>⚠️</span>
          <p>{error}</p>
        </div>
      )}
      {successMsg && (
        <div className="p-4 bg-emerald-500/10 border border-emerald-500/20 text-emerald-800 rounded-2xl text-sm flex items-center gap-3">
          <span>✅</span>
          <p>{successMsg}</p>
        </div>
      )}

      {/* Filter and Search Bar */}
      <div className="draft-luxury-filter grid grid-cols-1 gap-4 rounded-[22px] border p-4 ring-1 ring-black/[0.025] md:grid-cols-[minmax(0,1.35fr)_minmax(220px,0.75fr)_auto]">
        <div className="relative min-w-0">
          <label className="mb-1.5 block text-[11px] font-bold uppercase tracking-wide text-[var(--admin-text-muted)]">
            Search drafts
          </label>
          <input
            type="text"
            placeholder="Search title, description, or keywords..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="w-full pl-4 pr-4 py-2.5 rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-glass-strong)] text-[var(--admin-text)] text-sm focus:border-[var(--admin-accent)] outline-none transition"
          />
        </div>
        <div className="min-w-0">
          <label className="mb-1.5 block text-[11px] font-bold uppercase tracking-wide text-[var(--admin-text-muted)]">
            Category
          </label>
          <select
            value={selectedCategory}
            onChange={(e) => setSelectedCategory(e.target.value)}
            className="w-full px-4 py-2.5 rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-glass-strong)] text-[var(--admin-text)] text-sm focus:border-[var(--admin-accent)] outline-none transition"
          >
            <option value="all">All Categories</option>
            {categoryFilterOptions.map((cat) => (
              <option key={cat.id} value={cat.id}>
                {cat.label}
              </option>
            ))}
          </select>
        </div>
        <div className="flex min-w-[170px] flex-col justify-end gap-2 text-xs text-[var(--admin-text-muted)] md:items-end">
          <span>
            Showing {filteredDrafts.length} of {items.length} draft design{items.length === 1 ? "" : "s"}
          </span>
          {hasActiveFilters ? (
            <button
              type="button"
              className="btn btn-ghost px-3 py-1.5 text-xs"
              onClick={() => {
                setSearchQuery("");
                setSelectedCategory("all");
              }}
            >
              Reset filters
            </button>
          ) : (
            <span>{queueStats.categories} categor{queueStats.categories === 1 ? "y" : "ies"} in queue</span>
          )}
        </div>
      </div>

      {filteredDrafts.length > 0 ? (
        <div className="draft-luxury-selection mt-4 flex flex-col gap-3 rounded-2xl border px-4 py-3 sm:flex-row sm:flex-wrap sm:items-center sm:justify-between">
          <label className="flex cursor-pointer items-center gap-2 text-sm font-medium text-[var(--admin-text)]">
            <input
              ref={selectAllFilteredRef}
              type="checkbox"
              className="h-4 w-4 shrink-0 rounded border-[var(--admin-border)]"
              checked={allFilteredSelected}
              onChange={(e) => toggleSelectAllFiltered(e.target.checked)}
            />
            <span>Select all in view ({filteredDrafts.length})</span>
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
                  className="btn border border-red-200 bg-red-50 px-3 py-1.5 text-sm font-semibold text-red-700 hover:bg-red-100"
                  onClick={handleBulkDelete}
                  disabled={saving}
                >
                  {saving ? "Working…" : "Delete selected"}
                </button>
                <button
                  type="button"
                  className="btn btn-primary px-3 py-1.5 text-sm"
                  onClick={handleBulkPublish}
                  disabled={saving}
                >
                  {saving ? "Publishing…" : "Approve & publish selected"}
                </button>
              </>
            ) : (
              <span className="text-sm text-[var(--admin-text-muted)]">Select rows for bulk publish or deletion</span>
            )}
          </div>
        </div>
      ) : null}

      {/* Draft Grid */}
      {loading ? (
        <div className="flex flex-col items-center justify-center py-20 gap-4">
          <div className="h-12 w-12 border-4 border-[var(--admin-accent)]/30 border-t-[var(--admin-accent)] rounded-full animate-spin" />
          <span className="text-sm text-[var(--admin-text-muted)]">Loading ingest queue...</span>
        </div>
      ) : filteredDrafts.length === 0 ? (
        <div className="text-center py-16 border border-dashed border-[var(--admin-border)] rounded-3xl bg-white/50">
          <span className="text-4xl block mb-3">📂</span>
          <h3 className="text-lg font-bold text-[var(--admin-text)] mb-1">No drafts in queue</h3>
          <p className="text-sm text-[var(--admin-text-muted)] max-w-md mx-auto px-4">
            Upload new designs to Google Drive inside category folders to start the automated ingestion pipeline.
          </p>
        </div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
          {visibleDrafts.map((item, index) => (
            <div
              key={item.id}
              className={[
                "draft-luxury-card group flex flex-col overflow-hidden border bg-white ring-1 ring-black/[0.04] transition-[box-shadow,transform,border-color] duration-200 hover:-translate-y-0.5 hover:shadow-lg hover:ring-[var(--admin-accent)]/15",
                selectedIds[item.id]
                  ? "border-[var(--admin-accent)] shadow-[0_14px_34px_rgba(63,127,98,0.16)] ring-[rgba(63,127,98,0.24)]"
                  : "border-[var(--admin-border)]",
              ].filter(Boolean).join(" ")}
            >
              {/* Image Preview Container */}
              <div
                className="draft-luxury-image-frame relative flex aspect-[4/3] items-center justify-center overflow-hidden border-b border-[var(--admin-border)] bg-white p-4 cursor-zoom-in"
                style={{
                  backgroundColor: "#ffffff",
                  filter: "none",
                  opacity: 1,
                  mixBlendMode: "normal",
                  isolation: "isolate",
                }}
                onDoubleClick={() => openPreview(item)}
                title={item.title ? `Preview ${item.title}` : "Preview draft design"}
              >
                {item.imageUrl ? (
                  <img
                    src={item.imageUrl}
                    alt={item.title || "Draft design"}
                    className="block h-full w-full object-contain object-center"
                    style={{
                      backgroundColor: "#ffffff",
                      filter: "none",
                      opacity: 1,
                      mixBlendMode: "normal",
                      isolation: "isolate",
                      colorScheme: "light",
                    }}
                    loading={index < 6 ? "eager" : "lazy"}
                    decoding="async"
                    fetchPriority={index < 3 ? "high" : "auto"}
                  />
                ) : (
                  <div className="w-full h-full flex items-center justify-center text-[var(--admin-text-muted)] text-sm">
                    No image available
                  </div>
                )}
                {/* Badge Overlay */}
                <div className="absolute top-3 left-3 bg-amber-500 text-black text-[10px] font-extrabold uppercase px-2 py-1 rounded-md tracking-wider shadow-md">
                  Draft
                </div>
                {Array.isArray(item.galleryImageUrls) && item.galleryImageUrls.length > 1 ? (
                  <div className="absolute bottom-3 left-3 rounded-full bg-black/65 px-2.5 py-1 text-[11px] font-bold text-white shadow-sm">
                    {item.galleryImageUrls.length} photos
                  </div>
                ) : null}
                {item.imageUrl ? (
                  <button
                    type="button"
                    className="absolute bottom-3 right-3 rounded-full border border-white/30 bg-black/65 px-3 py-1 text-[11px] font-bold text-white shadow-sm transition hover:bg-black/80"
                    onClick={(e) => {
                      e.stopPropagation();
                      openPreview(item);
                    }}
                  >
                    Preview
                  </button>
                ) : null}
                <label
                  className="absolute right-3 top-3 z-20 flex h-9 w-9 cursor-pointer items-center justify-center rounded-lg bg-black/50 shadow-md ring-1 ring-white/15 backdrop-blur-[2px]"
                  title="Select for bulk publish"
                  onClick={(e) => e.stopPropagation()}
                >
                  <input
                    type="checkbox"
                    className="h-4 w-4 shrink-0 rounded border-white/70 text-[var(--admin-accent)] shadow"
                    checked={Boolean(selectedIds[item.id])}
                    onChange={(e) => toggleRowSelected(item.id, e.target.checked)}
                    onClick={(e) => e.stopPropagation()}
                    aria-label={`Select ${item.title || "draft design"}`}
                  />
                </label>
              </div>

              {/* Card Body */}
              <div className="flex-1 p-5 flex flex-col justify-between space-y-4">
                <div className="space-y-2">
                  <h3
                    className="text-lg font-black tracking-tight text-[var(--admin-text)] line-clamp-1 group-hover:text-[var(--admin-accent-strong)] transition-colors"
                    title={item.title || "Untitled Design"}
                  >
                    {item.title || "Untitled Design"}
                  </h3>
                  {item.category || item.subCategory ? (
                    <p className="m-0 text-[11px] font-bold uppercase tracking-[0.14em] text-[var(--admin-text-muted)] line-clamp-1">
                      {[item.category, item.subCategory].filter(Boolean).join(" · ")}
                    </p>
                  ) : null}
                  <p
                    className="text-xs text-[var(--admin-text-muted)] line-clamp-3 leading-relaxed"
                    title={item.description || "No description provided."}
                  >
                    {item.descriptionText || item.description || "No description provided."}
                  </p>
                </div>

                {/* Pricing / Estimates */}
                {item.materialPricePerSqft && (
                  <div className="text-xs text-[var(--admin-success)] font-semibold bg-[var(--admin-accent-soft)] border border-[var(--admin-accent)]/20 p-3 rounded-2xl flex justify-between items-center">
                    <span>Est. Rate per Sqft:</span>
                    <span className="text-[var(--admin-text)] font-bold">PKR {item.materialPricePerSqft.toLocaleString()}</span>
                  </div>
                )}

                {/* Action Buttons */}
                <div className="grid grid-cols-3 gap-2 pt-3 border-t border-[rgba(168,135,72,0.18)]">
                  <button
                    type="button"
                    onClick={() => handleEditClick(item)}
                    className="draft-luxury-action py-2 text-xs font-semibold bg-white hover:bg-slate-50 border border-[var(--admin-border)] transition text-center text-[var(--admin-text)] shadow-sm"
                    title={`Edit ${item.title || "draft design"}`}
                  >
                    Edit
                  </button>
                  <button
                    type="button"
                    onClick={() => handlePublishDirect(item)}
                    className="draft-luxury-action py-2 text-xs font-bold bg-[var(--admin-accent)] hover:bg-[var(--admin-accent-strong)] text-white transition text-center shadow-sm"
                    title={`Publish ${item.title || "draft design"}`}
                  >
                    Publish
                  </button>
                  <button
                    type="button"
                    onClick={() => handleDeleteClick(item)}
                    className="draft-luxury-action py-2 text-xs font-semibold bg-red-50 hover:bg-red-100 border border-red-200 text-red-700 transition text-center"
                    title={`Delete ${item.title || "draft design"}`}
                  >
                    Delete
                  </button>
                </div>
              </div>
            </div>
          ))}
          {visibleDraftCount < filteredDrafts.length ? (
            <div ref={draftLoadMoreRef} className="col-span-full min-h-px" aria-hidden="true" />
          ) : null}
        </div>
      )}

      {previewItem && previewImages[previewIndex] && (
        <div
          className="img-modal"
          role="dialog"
          aria-modal="true"
          aria-label="Draft preview"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget) closePreview();
          }}
        >
          <div className="img-modal-panel img-modal-panel--product-preview">
            <div className="img-modal-top">
              <div className="flex min-w-0 flex-wrap items-center gap-2">
                <span className="text-sm font-semibold text-[var(--admin-text)]">Product preview</span>
              </div>
              <div className="flex flex-wrap items-center justify-end gap-2">
                <div className="img-modal-actions">
                  <button type="button" className="btn btn-ghost" onClick={showPreviewPrev} disabled={previewIndex <= 0}>
                    Prev
                  </button>
                  <button
                    type="button"
                    className="btn btn-ghost"
                    onClick={showPreviewNext}
                    disabled={previewIndex >= previewImages.length - 1}
                  >
                    Next
                  </button>
                </div>
                <button type="button" className="btn btn-outline" onClick={closePreview}>
                  Close
                </button>
              </div>
            </div>
            <div className="img-modal-preview-shell">
              <div className="img-modal-preview-gallery">
                <div className="img-modal-stage img-modal-stage--product">
                  <div className="img-modal-viewport img-modal-viewport--product">
                    <img
                      className="img-modal-img"
                      src={previewImages[previewIndex]}
                      alt={previewItem.title || "Draft preview"}
                    />
                  </div>
                </div>
                {previewImages.length > 1 ? (
                  <div className="img-modal-thumb-rail img-modal-thumb-rail--scroll" aria-label="Draft preview image thumbnails">
                    {previewImages.map((url, idx) => (
                      <button
                        key={`${previewItem.id}-${idx}`}
                        type="button"
                        className={[
                          "img-modal-thumb-btn",
                          idx === previewIndex ? "img-modal-thumb-btn--active" : "",
                        ]
                          .filter(Boolean)
                          .join(" ")}
                        onClick={() => setPreviewIndex(idx)}
                      >
                        <img
                          src={url}
                          alt={`${previewItem.title || "Draft"} ${idx + 1}`}
                          className="img-modal-thumb-img"
                        />
                      </button>
                    ))}
                  </div>
                ) : null}
              </div>
              <aside className="img-modal-preview-details">
                <p className="img-modal-preview-kicker">Live product details</p>
                <h3 className="img-modal-preview-title">{previewItem.title || "Untitled Design"}</h3>
                {previewItem.category || previewItem.subCategory ? (
                  <div className="img-modal-preview-chip-row">
                    {previewItem.category ? <span className="img-modal-preview-chip">{previewItem.category}</span> : null}
                    {previewItem.subCategory ? (
                      <span className="img-modal-preview-chip">{previewItem.subCategory}</span>
                    ) : null}
                  </div>
                ) : null}
                <ProductPreviewDescription
                  text={previewItem.descriptionText || previewItem.description}
                  html={previewItem.descriptionHtml}
                />
                {previewItem.materialPricePerSqft ? (
                  <div className="img-modal-preview-price">
                    <span>Est. rate per sqft</span>
                    <strong>PKR {Number(previewItem.materialPricePerSqft).toLocaleString()}</strong>
                  </div>
                ) : null}
              </aside>
            </div>
          </div>
        </div>
      )}

      {/* Edit Details Overlay Modal */}
      {editItem && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-sm animate-fadeIn">
          <div className="w-full max-w-2xl bg-white border border-[var(--admin-border)] rounded-3xl overflow-hidden shadow-2xl flex flex-col max-h-[90vh]">
            {/* Modal Header */}
            <div className="p-6 border-b border-[var(--admin-border)] flex justify-between items-center bg-[var(--admin-bg-deep)]/40">
              <div>
                <h2 className="text-xl font-bold text-[var(--admin-text)]">Review & Refine Design</h2>
                <p className="text-xs text-[var(--admin-text-muted)] mt-1">
                  Adjust metadata, categories, and search keywords before making this design live.
                </p>
              </div>
              <button
                onClick={closeEdit}
                className="text-[var(--admin-text-muted)] hover:text-[var(--admin-text)] text-lg p-1.5 hover:bg-black/5 rounded-xl transition"
              >
                ✕
              </button>
            </div>

            {/* Modal Scrollable Body */}
            <div className="p-6 overflow-y-auto space-y-5 flex-1 text-sm text-[var(--admin-text)]">
              {/* Title Field */}
              <div className="space-y-1.5">
                <label className="block text-xs font-bold text-[var(--admin-text-muted)] uppercase tracking-wider">
                  Design Title
                </label>
                <input
                  type="text"
                  value={editForm.title}
                  onChange={(e) => handleFormChange("title", e.target.value)}
                  className="w-full px-4 py-3 rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-glass-strong)] text-[var(--admin-text)] focus:border-[var(--admin-accent)] outline-none transition"
                  placeholder="e.g. Contemporary Linear Main Gate"
                />
              </div>

              {/* Category & Subcategory Grid */}
              <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div className="space-y-1.5">
                  <label className="block text-xs font-bold text-[var(--admin-text-muted)] uppercase tracking-wider">
                    Category
                  </label>
                  <select
                    value={editForm.promotedCategoryId}
                    onChange={(e) => handleFormChange("promotedCategoryId", e.target.value)}
                    className="w-full px-4 py-3 rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-glass-strong)] text-[var(--admin-text)] focus:border-[var(--admin-accent)] outline-none transition"
                  >
                    <option value="">Select Category</option>
                    {HOMEOWNER_PROMOTED_CATEGORIES.map((cat) => (
                      <option key={cat.id} value={cat.id}>
                        {cat.label}
                      </option>
                    ))}
                  </select>
                </div>

                <div className="space-y-1.5">
                  <label className="block text-xs font-bold text-[var(--admin-text-muted)] uppercase tracking-wider">
                    Subcategory {draftCategoryRequiresSubcategory(editForm.categoryId) ? <span className="text-red-600">*</span> : null}
                  </label>
                  <select
                    value={editForm.subCategoryId}
                    onChange={(e) => handleFormChange("subCategoryId", e.target.value)}
                    className="w-full px-4 py-3 rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-glass-strong)] text-[var(--admin-text)] focus:border-[var(--admin-accent)] outline-none transition"
                    disabled={!editForm.promotedCategoryId || Boolean(selectedPromotedCategory?.subCategoryId)}
                  >
                    <option value={selectedPromotedCategory?.subCategoryId || ""}>
                      {selectedPromotedCategory?.subCategoryId
                        ? "Included in main category"
                        : "Select Subcategory"}
                    </option>
                    {activeSubCategories.map((sub) => (
                      <option key={sub.id} value={sub.id}>
                        {sub.label}
                      </option>
                    ))}
                  </select>
                </div>
              </div>

              {editForm.categoryId !== "windows" && subcategoryPublishMissing.length ? (
                <p className="m-0 rounded-xl border border-amber-200 bg-amber-50 px-3 py-2 text-xs font-medium text-amber-800">
                  Required before publishing: Subcategory.
                </p>
              ) : null}

              {editForm.categoryId === "windows" ? (
                <section className="space-y-5 rounded-2xl border border-[rgba(79,150,114,0.28)] bg-[rgba(79,150,114,0.06)] p-4">
                  <div>
                    <h3 className="m-0 text-sm font-bold text-[var(--admin-text)]">Window classification</h3>
                    <p className="m-0 mt-1 text-xs text-[var(--admin-text-muted)]">
                      These required choices create the product tags used by the Homeowner estimate flow.
                    </p>
                  </div>

                  <div className="space-y-2">
                    <span className="block text-xs font-bold uppercase tracking-wider text-[var(--admin-text-muted)]">
                      Glazing type <span className="text-red-600">*</span>
                    </span>
                    <div className="grid grid-cols-3 gap-2" role="group" aria-label="Glazing type">
                      {WINDOW_DRAFT_GLAZING_OPTIONS.map((option) => {
                        const selected = editForm.windowGlazingAvailability === option.id;
                        return (
                          <button
                            key={option.id}
                            type="button"
                            className={[
                              "min-h-11 rounded-xl border px-3 py-2 text-sm font-semibold transition",
                              selected
                                ? "border-[var(--admin-accent)] bg-[var(--admin-accent)] text-white"
                                : "border-[var(--admin-border)] bg-white text-[var(--admin-text)] hover:border-[var(--admin-accent)]",
                            ].join(" ")}
                            onClick={() => handleFormChange("windowGlazingAvailability", option.id)}
                            aria-pressed={selected}
                          >
                            {option.label}
                          </button>
                        );
                      })}
                    </div>
                  </div>

                  {["double", "both"].includes(editForm.windowGlazingAvailability) ? (
                    <div className="space-y-3">
                      <div className="space-y-2">
                        <span className="block text-xs font-bold uppercase tracking-wider text-[var(--admin-text-muted)]">
                          Georgian bar <span className="text-red-600">*</span>
                        </span>
                        <div className="grid grid-cols-2 gap-2" role="group" aria-label="Georgian bar">
                          {[{ id: "yes", label: "Yes" }, { id: "no", label: "No" }].map((option) => {
                            const selected = editForm.windowGeorgianBar === option.id;
                            return (
                              <button
                                key={option.id}
                                type="button"
                                className={[
                                  "min-h-11 rounded-xl border px-3 py-2 text-sm font-semibold transition",
                                  selected
                                    ? "border-[var(--admin-accent)] bg-[var(--admin-accent)] text-white"
                                    : "border-[var(--admin-border)] bg-white text-[var(--admin-text)] hover:border-[var(--admin-accent)]",
                                ].join(" ")}
                                onClick={() => handleFormChange("windowGeorgianBar", option.id)}
                                aria-pressed={selected}
                              >
                                {option.label}
                              </button>
                            );
                          })}
                        </div>
                      </div>

                      {editForm.windowGeorgianBar === "yes" ? (
                        <div className="space-y-2">
                          <span className="block text-xs font-bold uppercase tracking-wider text-[var(--admin-text-muted)]">
                            Georgian bar style <span className="text-red-600">*</span>
                          </span>
                          <div className="grid grid-cols-4 gap-2" role="group" aria-label="Georgian bar style">
                            {WINDOW_DRAFT_GEORGIAN_DESIGNS.map((design) => {
                              const selected = editForm.windowGeorgianBarDesign === design.id;
                              return (
                                <button
                                  key={design.id}
                                  type="button"
                                  className={[
                                    "draft-georgian-option flex aspect-square w-full items-center justify-center rounded-xl border border-[var(--admin-border)] bg-white transition hover:border-[var(--admin-accent)]",
                                    selected ? "active" : "",
                                  ].filter(Boolean).join(" ")}
                                  onClick={() => handleFormChange("windowGeorgianBarDesign", design.id)}
                                  aria-label={`Georgian bar ${design.label}`}
                                  aria-pressed={selected}
                                  title={design.label}
                                >
                                  <DraftGeorgianBarIcon design={design} />
                                </button>
                              );
                            })}
                          </div>
                        </div>
                      ) : null}
                    </div>
                  ) : null}

                  {editForm.subCategoryId && editForm.subCategoryId !== "fixed_window" ? (
                    <>
                      <div className="space-y-2">
                        <span className="block text-xs font-bold uppercase tracking-wider text-[var(--admin-text-muted)]">
                          {editForm.subCategoryId === "open_hinged_window" ? "Zigzag fly mesh" : "Mesh"}{" "}
                          <span className="text-red-600">*</span>
                        </span>
                        <div className="grid grid-cols-2 gap-2" role="group" aria-label="Window mesh">
                          {[{ id: "yes", label: "Yes" }, { id: "no", label: "No" }].map((option) => {
                            const selected = editForm.windowMesh === option.id;
                            return (
                              <button
                                key={option.id}
                                type="button"
                                className={[
                                  "min-h-11 rounded-xl border px-3 py-2 text-sm font-semibold transition",
                                  selected
                                    ? "border-[var(--admin-accent)] bg-[var(--admin-accent)] text-white"
                                    : "border-[var(--admin-border)] bg-white text-[var(--admin-text)] hover:border-[var(--admin-accent)]",
                                ].join(" ")}
                                onClick={() => handleFormChange("windowMesh", option.id)}
                                aria-pressed={selected}
                              >
                                {option.label}
                              </button>
                            );
                          })}
                        </div>
                      </div>

                      <div className="space-y-2">
                        <span className="block text-xs font-bold uppercase tracking-wider text-[var(--admin-text-muted)]">
                          Number of panels <span className="text-red-600">*</span>
                        </span>
                        <div className="grid grid-cols-3 gap-2" role="group" aria-label="Number of panels">
                          {[2, 3, 4].map((count) => {
                            const selected = editForm.windowPanelCount === count;
                            return (
                              <button
                                key={count}
                                type="button"
                                className={[
                                  "min-h-11 rounded-xl border px-3 py-2 text-sm font-bold transition",
                                  selected
                                    ? "border-[var(--admin-accent)] bg-[var(--admin-accent)] text-white"
                                    : "border-[var(--admin-border)] bg-white text-[var(--admin-text)] hover:border-[var(--admin-accent)]",
                                ].join(" ")}
                                onClick={() => handleFormChange("windowPanelCount", count)}
                                aria-pressed={selected}
                              >
                                {count}
                              </button>
                            );
                          })}
                        </div>
                      </div>
                    </>
                  ) : null}

                  {windowPublishMissing.length ? (
                    <p className="m-0 rounded-xl border border-amber-200 bg-amber-50 px-3 py-2 text-xs font-medium text-amber-800">
                      Required before publishing: {windowPublishMissing.join(", ")}.
                    </p>
                  ) : (
                    <p className="m-0 rounded-xl border border-emerald-200 bg-emerald-50 px-3 py-2 text-xs font-medium text-emerald-800">
                      Window classification is ready to publish.
                    </p>
                  )}
                </section>
              ) : null}

              {editForm.categoryId !== "windows" && categoryDisplayTagGroups.length ? (
                <section className="space-y-5 rounded-2xl border border-[rgba(79,150,114,0.28)] bg-[rgba(79,150,114,0.06)] p-4">
                  <div>
                    <h3 className="m-0 text-sm font-bold text-[var(--admin-text)]">
                      {selectedPromotedCategory?.label || "Category"} tags
                    </h3>
                    <p className="m-0 mt-1 text-xs text-[var(--admin-text-muted)]">
                      Choose every tag that describes this design. Selected tags are shown on the website only.
                    </p>
                  </div>

                  {categoryDisplayTagGroups.map((tagGroup) => (
                    <div key={tagGroup.label} className="space-y-2">
                      <span className="block text-xs font-bold uppercase tracking-wider text-[var(--admin-text-muted)]">
                        {tagGroup.label}
                      </span>
                      <div className="flex flex-wrap gap-2" role="group" aria-label={`${tagGroup.label} tags`}>
                        {tagGroup.options.map((tag) => {
                          const selected = hasDraftCategoryTag(selectedEditTags, tag);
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
                              onClick={() => handleCategoryDisplayTagToggle(tag)}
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
                    {selectedEditTags.filter((tag) => categoryDisplayTagGroups.some(
                      (tagGroup) => tagGroup.options.some((option) => option.toLowerCase() === tag.toLowerCase()),
                    )).length} category tag(s) selected.
                  </p>
                </section>
              ) : null}

              {editValidationError ? (
                <p className="m-0 rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm font-semibold text-red-700">
                  {editValidationError}
                </p>
              ) : null}

              {/* Description Field */}
              <div className="space-y-1.5">
                <label className="block text-xs font-bold text-[var(--admin-text-muted)] uppercase tracking-wider">
                  Description
                </label>
                <RichDescriptionEditor
                  text={editForm.description}
                  html={editForm.descriptionHtml}
                  onChange={(next) => setEditForm((form) => ({
                    ...form,
                    description: next.description,
                    descriptionHtml: next.descriptionHtml,
                  }))}
                />
              </div>

              {/* Search Keywords Field */}
              <div className="space-y-1.5">
                <label className="block text-xs font-bold text-[var(--admin-text-muted)] uppercase tracking-wider">
                  Search keywords
                </label>
                <input
                  type="text"
                  value={editForm.tagsText}
                  onChange={(e) => handleFormChange("tagsText", e.target.value)}
                  className="w-full px-4 py-3 rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-glass-strong)] text-[var(--admin-text)] focus:border-[var(--admin-accent)] outline-none transition"
                  placeholder="modern gate, 2 kanal, steel, fluted"
                />
                <span className="text-[11px] text-[var(--admin-text-muted)] block">
                  Separate search keywords with commas. These help users search and filter designs.
                </span>
              </div>

              <section className="rounded-xl border border-dashed border-[var(--admin-border)] bg-white/95 p-4">
                <p className="mb-3 text-sm font-semibold text-[var(--admin-text)]">Replace image (optional)</p>
                {editImageOrder.length > 1 ? (
                  <p className="muted m-0 mb-3 text-xs leading-relaxed">
                    Drag numbered thumbnails to reorder. The first is the hero. Order saves to this draft before publishing.
                  </p>
                ) : editImageOrder.length === 1 ? (
                  <p className="muted m-0 mb-3 text-xs leading-relaxed">
                    The first image is the hero. Choose a new photo to replace it before publishing.
                  </p>
                ) : (
                  <p className="muted m-0 mb-3 text-xs leading-relaxed">
                    Choose a photo to use as this draft's hero image.
                  </p>
                )}
                <DraftEditImageThumbnails
                  urls={editImageOrder}
                  disabled={saving}
                  onReorder={setEditImageOrder}
                />
                <div className="flex flex-wrap items-start gap-4">
                  <label
                    htmlFor="draft-edit-replace-image"
                    className="inline-flex min-h-[100px] min-w-[120px] cursor-pointer flex-col items-center justify-center rounded-[10px] border border-[var(--admin-border)] bg-white px-4 py-5 text-center text-sm text-[var(--admin-text-muted)] shadow-[inset_0_1px_1px_rgba(22,34,42,0.04)] transition hover:border-[rgba(63,127,98,0.45)] hover:bg-[rgba(63,127,98,0.06)] hover:text-[var(--admin-text)]"
                  >
                    <span className="text-2xl leading-none text-[var(--admin-accent)]">+</span>
                    <span className="mt-1.5 font-medium">Replace hero photo</span>
                  </label>
                  <input
                    id="draft-edit-replace-image"
                    className="sr-only"
                    type="file"
                    accept="image/*"
                    disabled={saving}
                    onChange={(e) => {
                      const file = e.target.files?.[0] ?? null;
                      setEditReplaceFile(file);
                      setEditReplacePreviewUrl((prev) => {
                        if (prev.startsWith("blob:")) URL.revokeObjectURL(prev);
                        return file ? URL.createObjectURL(file) : "";
                      });
                    }}
                  />
                  {editReplacePreviewUrl ? (
                    <img
                      src={editReplacePreviewUrl}
                      alt=""
                      className="h-28 w-28 rounded-[10px] border border-[var(--admin-border)] bg-white object-contain shadow-sm"
                      style={{ filter: "none", opacity: 1, mixBlendMode: "normal" }}
                    />
                  ) : null}
                </div>
                <p className="muted small mb-0 mt-3">
                  {editReplaceFile?.name || "No file selected"}
                </p>
              </section>
            </div>

            {/* Modal Footer */}
            <div className="p-6 border-t border-[var(--admin-border)] bg-[var(--admin-bg-deep)]/40 flex flex-col sm:flex-row justify-end gap-3">
              <button
                type="button"
                onClick={closeEdit}
                className="px-5 py-2.5 rounded-xl border border-[var(--admin-border)] text-[var(--admin-text-muted)] hover:text-[var(--admin-text)] bg-slate-50 hover:bg-slate-100 font-medium transition order-3 sm:order-1 text-center"
                disabled={saving}
              >
                Cancel
              </button>
              <button
                type="button"
                onClick={() => handleSave(false)}
                className="px-5 py-2.5 rounded-xl bg-slate-100 hover:bg-slate-200 text-[var(--admin-text)] border border-[var(--admin-border)] font-medium transition order-2 text-center"
                disabled={saving}
              >
                {saving && !editForm.status ? "Saving..." : "Save Draft"}
              </button>
              <button
                type="button"
                onClick={() => handleSave(true)}
                className="btn btn-accent px-6 py-2.5 font-bold transition order-1 text-center"
                disabled={saving || editPublishMissing.length > 0}
              >
                {saving ? "Publishing..." : "Approve & Publish Live"}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
