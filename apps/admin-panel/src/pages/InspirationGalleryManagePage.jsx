import { useCallback, useEffect, useMemo, useState } from "react";
import {
  deleteInspirationGalleryItem,
  getHomeownerCategoriesAdminView,
  listInspirationGalleryItems,
  normalizeMaterialPricePerSqft,
  patchProductMaterialPricing,
  replaceInspirationGalleryImage,
  syncProductsToGallery,
  updateInspirationGalleryItem,
} from "../firebase/services";
import { toFriendlyError } from "../utils/format";

function parseTagsInput(value) {
  return String(value ?? "")
    .split(/[,;\n]/)
    .map((t) => t.trim())
    .filter(Boolean);
}

function collectTagsFromRows(rows) {
  const set = new Set();
  rows.forEach((row) => {
    (row.tags ?? []).forEach((t) => set.add(t));
    if (row.tag) set.add(row.tag);
  });
  return set;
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
      return rowMatchesGallerySubCategoryFilter(row, categoryFilter, subCategoryFilter, filterSubCategoryOptions);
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
      (row.tags ?? []).forEach((t) => set.add(t));
      if (row.tag) set.add(row.tag);
    });
    return [...set].sort((a, b) => a.localeCompare(b));
  }

  let scopes = [];

  switch (categoryFilter) {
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

/** Main homeowner modules — same IDs as sidebar routes (`/homeowner/:categoryId`). */
const INSPIRATION_GALLERY_CATEGORY_FILTERS = [
  { id: "doors_gate", label: "Doors & Gate" },
  { id: "windows", label: "Windows" },
  { id: "railings_grills", label: "Railings & Grills" },
  { id: "wardrobe_panels", label: "Wardrobe & Panels" },
  { id: "space_designer", label: "Space Designer" },
  { id: "ceilings", label: "Ceilings" },
];

/** Same rules as homeowner product upload: material PKR/sqft for estimate math only. */
function categorySupportsMaterialPrice(mainCategoryId, subCategoryId) {
  const m = String(mainCategoryId ?? "").trim();
  const s = String(subCategoryId ?? "").trim();
  if (m === "railings_grills" || m === "safety_grills" || m === "ceilings")
    return true;
  if (m === "doors_gate" && s === "main_gate") return true;
  return false;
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

/** Mirrors homeowner Main Gate pillar keys (`products.materialPricesByPillar`). */
const MAIN_GATE_EDIT_PILLAR_FIELDS = [
  { id: "with_ms_pillar", label: "With MS Pillar" },
  { id: "without_ms_pillar", label: "Without MS Pillar" },
  { id: "automatic", label: "Automatic" },
];

function isMainGateMaterialRow(mainCategoryId, subCategoryId) {
  return (
    String(mainCategoryId ?? "").trim() === "doors_gate" &&
    String(subCategoryId ?? "").trim() === "main_gate"
  );
}

function emptyMainGateMaterialPillarInputs() {
  return Object.fromEntries(MAIN_GATE_EDIT_PILLAR_FIELDS.map((o) => [o.id, ""]));
}

function formatMaterialPriceBadge(row) {
  const pillars = row.materialPricesByPillar;
  const isMainGate =
    row.categoryId === "doors_gate" && row.subCategoryId === "main_gate";
  if (isMainGate && pillars && typeof pillars === "object") {
    const vals = Object.values(pillars).filter(
      (v) => typeof v === "number" && !Number.isNaN(v) && v >= 0,
    );
    if (vals.length) {
      const min = Math.min(...vals);
      const max = Math.max(...vals);
      const text =
        min === max ? min.toLocaleString() : `${min.toLocaleString()}–${max.toLocaleString()}`;
      return `Material · PKR ${text}`;
    }
  }
  const mp = normalizeMaterialPricePerSqft(row.materialPricePerSqft);
  if (mp == null) return null;
  return `Material · PKR ${mp.toLocaleString()}`;
}

/** Shared inputs/selects/textarea in the edit modal (aligned single-column layout). */
const igEditFieldClass =
  "w-full min-w-0 rounded-[10px] border border-[var(--admin-border)] bg-white px-3 py-2.5 text-sm text-[var(--admin-text)] shadow-[inset_0_1px_1px_rgba(22,34,42,0.04)] outline-none transition focus:border-[rgba(63,127,98,0.65)] focus:shadow-[0_0_0_3px_rgba(63,127,98,0.18)] disabled:cursor-not-allowed disabled:opacity-60";

const igEditLabelClass = "text-sm font-medium text-[var(--admin-text)]";

/** Center icon for image preview overlay (glass / focus metaphor). */
function PreviewLensIcon() {
  return (
    <svg
      className="h-9 w-9 text-white/95"
      viewBox="0 0 24 24"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      aria-hidden="true"
    >
      <path
        d="M10.5 18a7.5 7.5 0 1 1 0-15 7.5 7.5 0 0 1 0 15Z"
        stroke="currentColor"
        strokeWidth="1.75"
      />
      <path
        d="M16.5 16.5 21 21"
        stroke="currentColor"
        strokeWidth="1.75"
        strokeLinecap="round"
      />
      <circle cx="10.5" cy="10.5" r="3" stroke="currentColor" strokeWidth="1.5" />
    </svg>
  );
}

function InspirationGalleryManagePage() {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);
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
  const [saving, setSaving] = useState(false);
  const [syncing, setSyncing] = useState(false);
  const [replacePreviewUrl, setReplacePreviewUrl] = useState("");
  const [editForm, setEditForm] = useState({
    title: "",
    description: "",
    mainCategoryId: "",
    subCategoryId: "",
    tagsText: "",
    status: "active",
    targetHomeowner: true,
    targetFabricator: false,
    replaceFile: null,
    materialPricePerSqft: "",
    materialPricesByPillar: emptyMainGateMaterialPillarInputs(),
  });

  const loadItems = useCallback(async () => {
    setLoading(true);
    setError("");
    try {
      const list = await listInspirationGalleryItems(500);
      setItems(list);
    } catch (err) {
      setError(toFriendlyError(err, "Failed to load gallery."));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadItems();
  }, [loadItems]);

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
    if (!lightbox) return undefined;
    function onKeyDown(e) {
      if (e.key === "Escape") setLightbox(null);
      if (e.key === "ArrowLeft" && lightbox.urls.length > 1) {
        e.preventDefault();
        setLightbox((lb) =>
          lb ? { ...lb, index: (lb.index + lb.urls.length - 1) % lb.urls.length } : lb,
        );
      }
      if (e.key === "ArrowRight" && lightbox.urls.length > 1) {
        e.preventDefault();
        setLightbox((lb) =>
          lb ? { ...lb, index: (lb.index + 1) % lb.urls.length } : lb,
        );
      }
    }
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [lightbox]);

  const mainCategories = taxonomy?.mainCategories ?? [];
  const subCategories = useMemo(() => {
    if (!editForm.mainCategoryId) return [];
    return taxonomy?.subCategoriesByMain?.[editForm.mainCategoryId] ?? [];
  }, [taxonomy, editForm.mainCategoryId]);

  /** Sub-categories for the gallery filter row (driven by selected main category). */
  const filterSubCategoryOptions = useMemo(() => {
    if (!categoryFilter || categoryFilter === "__empty_cat__") return [];
    return taxonomy?.subCategoriesByMain?.[categoryFilter] ?? [];
  }, [taxonomy, categoryFilter]);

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

  const filteredItems = useMemo(() => {
    const q = search.trim().toLowerCase();
    return items.filter((row) => {
      if (!rowMatchesGalleryCategoryFilter(row, categoryFilter)) return false;
      if (!rowMatchesGallerySubCategoryFilter(row, categoryFilter, subCategoryFilter, filterSubCategoryOptions))
        return false;
      if (tagFilters.length) {
        const rowTags = new Set([...(row.tags ?? []), row.tag].filter(Boolean));
        const hasAny = tagFilters.some((selectedTag) => rowTags.has(selectedTag));
        if (!hasAny) return false;
      }
      if (!q) return true;
      if (row.title.toLowerCase().includes(q)) return true;
      if (row.category.toLowerCase().includes(q)) return true;
      if (row.subCategory.toLowerCase().includes(q)) return true;
      if (row.tags.some((t) => t.toLowerCase().includes(q))) return true;
      if (row.tag.toLowerCase().includes(q)) return true;
      return false;
    });
  }, [items, search, categoryFilter, subCategoryFilter, filterSubCategoryOptions, tagFilters]);

  function openEdit(row) {
    const mainId = row.categoryId || "";
    const subId = row.subCategoryId || "";
    setEditForm({
      title: row.title,
      description: row.description,
      mainCategoryId: mainId,
      subCategoryId: subId,
      tagsText: row.tags.length ? row.tags.join(", ") : row.tag,
      status: row.status || "active",
      targetHomeowner: row.targetApps.length === 0 || row.targetApps.includes("homeowner"),
      targetFabricator: row.targetApps.includes("fabricator"),
      replaceFile: null,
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
    });
    setEditItem(row);
    setReplacePreviewUrl(
      (Array.isArray(row.galleryImageUrls) && row.galleryImageUrls[0]) || row.imageUrl || "",
    );
    setMessage("");
    setError("");
  }

  function closeEdit() {
    if (replacePreviewUrl.startsWith("blob:")) {
      URL.revokeObjectURL(replacePreviewUrl);
    }
    setReplacePreviewUrl("");
    setEditItem(null);
    setEditForm({
      title: "",
      description: "",
      mainCategoryId: "",
      subCategoryId: "",
      tagsText: "",
      status: "active",
      targetHomeowner: true,
      targetFabricator: false,
      replaceFile: null,
      materialPricePerSqft: "",
      materialPricesByPillar: emptyMainGateMaterialPillarInputs(),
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
      const tags = [...new Set(parseTagsInput(editForm.tagsText))];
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
            if (Number.isNaN(mp) || mp < 0) {
              throw new Error("Enter a valid material price (PKR / sqft), or leave it empty.");
            }
            legacyValue = mp;
          }
          materialPricingPatch = { mode: "legacy", legacyValue };
        }
      }

      const patch = {
        title: editForm.title.trim(),
        description: editForm.description.trim(),
        categoryId: editForm.mainCategoryId,
        category: main?.label ?? editItem.category ?? "General",
        subCategoryId: editForm.subCategoryId,
        subCategory: sub?.label ?? editItem.subCategory ?? "",
        tags,
        tag: tags[0] ?? editItem.tag ?? "General",
        status: editForm.status,
        targetApps,
      };

      await updateInspirationGalleryItem(editItem.id, patch, {
        sourceCollection: editItem.sourceCollection,
        sourceDocId: editItem.sourceDocId,
      });

      if (materialPricingPatch !== undefined) {
        await patchProductMaterialPricing(linkedProductId, materialPricingPatch);
      }

      if (editForm.replaceFile && editItem.sourceCollection !== "products") {
        await replaceInspirationGalleryImage(
          editItem.id,
          editForm.replaceFile,
          editItem.storagePath,
          {
            sourceCollection: editItem.sourceCollection,
            sourceDocId: editItem.sourceDocId,
          },
        );
      }

      setMessage("Gallery item updated.");
      closeEdit();
      await loadItems();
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
      await deleteInspirationGalleryItem(deleteItem);
      setMessage("Item removed.");
      setDeleteItem(null);
      await loadItems();
    } catch (err) {
      setError(toFriendlyError(err, "Delete failed."));
    } finally {
      setSaving(false);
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
        <div className="flex shrink-0 gap-2">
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
        <p className="muted small mt-3 text-right">
          Showing {filteredItems.length} of {items.length} loaded
          {loading ? " · Loading…" : ""}
        </p>
      </div>

      {loading && !items.length ? (
        <p className="admin-loading">
          <span className="admin-spinner" aria-hidden="true" />
          Loading gallery…
        </p>
      ) : filteredItems.length === 0 ? (
        <p className="muted card">No items match your filters.</p>
      ) : (
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 items-start">
          {filteredItems.map((row) => (
            <article
              key={row.id}
              className="group overflow-hidden rounded-2xl border border-[var(--admin-border)] bg-white shadow-sm ring-1 ring-black/[0.04] transition-[box-shadow,transform] duration-200 hover:-translate-y-0.5 hover:shadow-lg hover:ring-[var(--admin-accent)]/15"
            >
              <button
                type="button"
                className="relative flex aspect-[1/1] w-full shrink-0 items-center justify-center overflow-hidden bg-gradient-to-b from-black/[0.03] to-black/[0.06] text-left outline-none ring-inset ring-transparent transition hover:ring-2 hover:ring-[var(--admin-accent)]/25 focus-visible:ring-2 focus-visible:ring-[var(--admin-accent)]/40 disabled:cursor-not-allowed disabled:opacity-90 enabled:cursor-zoom-in"
                onClick={() => {
                  const urls =
                    Array.isArray(row.galleryImageUrls) && row.galleryImageUrls.length > 0
                      ? row.galleryImageUrls.filter(Boolean)
                      : row.imageUrl
                        ? [row.imageUrl]
                        : [];
                  if (urls.length) {
                    setLightbox({ urls, index: 0, title: row.title ?? "" });
                  }
                }}
                disabled={!(row.galleryImageUrls?.length > 0) && !row.imageUrl}
                aria-label={row.imageUrl || row.galleryImageUrls?.length ? "View images larger" : "No image"}
              >
                {(row.galleryImageUrls?.length > 0 || row.imageUrl) ? (
                  <img
                    src={row.galleryImageUrls?.[0] || row.imageUrl}
                    alt=""
                    className="block max-h-full max-w-full object-contain object-center"
                    loading="lazy"
                  />
                ) : (
                  <span className="text-sm text-[var(--admin-text-muted)]">No image</span>
                )}
                {(() => {
                  const label = formatMaterialPriceBadge(row);
                  if (!label) return null;
                  return (
                    <span
                      className="pointer-events-none absolute left-2 top-2 z-20 max-w-[calc(100%-5.5rem)] truncate rounded-full bg-teal-600/90 px-2 py-1 text-[11px] font-semibold text-white shadow-sm"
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
              <div className="flex flex-col gap-2 p-4">
                <h3 className="m-0 text-[15px] font-semibold leading-snug text-[var(--admin-text)]">{row.title || "Untitled"}</h3>
                <p className="muted small m-0">
                  {[row.category, row.subCategory].filter(Boolean).join(" · ") || "—"}
                </p>
                <div className="flex flex-wrap gap-1.5">
                  {(row.tags.length ? row.tags : [row.tag]).filter(Boolean).slice(0, 6).map((t) => (
                    <span
                      className="max-w-full truncate rounded-full bg-[rgba(63,127,98,0.10)] px-2 py-1 text-[11px] text-[var(--admin-text)]"
                      key={`${row.id}-${t}`}
                    >
                      {t}
                    </span>
                  ))}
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
              <label className="grid w-full gap-1.5">
                <span className={igEditLabelClass}>Description</span>
                <textarea
                  className={`${igEditFieldClass} min-h-[88px] resize-y`}
                  rows={3}
                  value={editForm.description}
                  onChange={(e) => setEditForm((f) => ({ ...f, description: e.target.value }))}
                />
              </label>
              <label className="grid w-full gap-1.5">
                <span className={igEditLabelClass}>Main category</span>
                <select
                  className={igEditFieldClass}
                  value={editForm.mainCategoryId}
                  onChange={(e) =>
                    setEditForm((f) => ({
                      ...f,
                      mainCategoryId: e.target.value,
                      subCategoryId: "",
                    }))
                  }
                >
                  <option value="">—</option>
                  {mainCategories.map((c) => (
                    <option key={c.id} value={c.id}>
                      {c.label}
                    </option>
                  ))}
                </select>
              </label>
              <label className="grid w-full gap-1.5">
                <span className={igEditLabelClass}>Sub category</span>
                <select
                  className={igEditFieldClass}
                  value={editForm.subCategoryId}
                  onChange={(e) => setEditForm((f) => ({ ...f, subCategoryId: e.target.value }))}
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
              <label className="grid w-full gap-1.5">
                <span className={igEditLabelClass}>Tags (comma-separated)</span>
                <input
                  className={igEditFieldClass}
                  value={editForm.tagsText}
                  onChange={(e) => setEditForm((f) => ({ ...f, tagsText: e.target.value }))}
                  placeholder="e.g. Sliding, Aluminum"
                />
              </label>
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
                    <p className={`${igEditLabelClass} mb-3`}>Replace image (optional)</p>
                    {editItem.galleryImageUrls?.length > 1 ? (
                      <p className="muted m-0 mb-3 text-xs leading-relaxed">
                        {editItem.galleryImageUrls.length} images linked from this item (hero updates here; full multi-upload is in
                        Homeowner Modules).
                      </p>
                    ) : null}
                    {editItem.galleryImageUrls?.length ? (
                      <div className="mb-4 flex gap-2 overflow-x-auto pb-1">
                        {editItem.galleryImageUrls.map((u, i) => (
                          <img
                            key={`${u}-${i}`}
                            src={u}
                            alt=""
                            className="h-24 w-24 shrink-0 rounded-[10px] border border-[var(--admin-border)] object-cover shadow-sm"
                          />
                        ))}
                      </div>
                    ) : null}
                    <div className="flex flex-wrap items-start gap-4">
                      <label
                        htmlFor="ig-replace-image"
                        className="inline-flex min-h-[100px] min-w-[120px] cursor-pointer flex-col items-center justify-center rounded-[10px] border border-[var(--admin-border)] bg-white px-4 py-5 text-center text-sm text-[var(--admin-text-muted)] shadow-[inset_0_1px_1px_rgba(22,34,42,0.04)] transition hover:border-[rgba(63,127,98,0.45)] hover:bg-[rgba(63,127,98,0.06)] hover:text-[var(--admin-text)]"
                      >
                        <span className="text-2xl leading-none text-[var(--admin-accent)]">＋</span>
                        <span className="mt-1.5 font-medium">Add photo</span>
                      </label>
                      <input
                        id="ig-replace-image"
                        className="sr-only"
                        type="file"
                        accept="image/*"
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
                      {replacePreviewUrl ? (
                        <img
                          src={replacePreviewUrl}
                          alt=""
                          className="h-28 w-28 rounded-[10px] border border-[var(--admin-border)] object-cover shadow-sm"
                        />
                      ) : null}
                    </div>
                    <p className="muted small mb-0 mt-3">
                      {editForm.replaceFile?.name || "No file selected"}
                    </p>
                  </section>
                </>
              ) : (
                <div className="rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-deep)]/70 px-3 py-3 text-sm leading-relaxed text-[var(--admin-text-muted)]">
                  <p className="m-0 mb-3">
                  Editing source:{" "}
                  <code className="rounded bg-white/80 px-1.5 py-0.5 text-[13px] text-[var(--admin-text)] ring-1 ring-[var(--admin-border)]">
                    products/{editItem.sourceDocId}
                  </code>
                  </p>
                  {editItem.galleryImageUrls?.length ? (
                    <div className="flex gap-2 overflow-x-auto pb-1">
                      {editItem.galleryImageUrls.map((u, i) => (
                        <img
                          key={`${u}-${i}`}
                          src={u}
                          alt=""
                          className="h-24 w-24 shrink-0 rounded-[10px] border border-[var(--admin-border)] object-cover shadow-sm"
                        />
                      ))}
                    </div>
                  ) : (
                    <p className="m-0 mt-2 text-xs">No images detected on product document.</p>
                  )}
                </div>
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

      {lightbox ? (
        <div
          className="fixed inset-0 z-[100] flex flex-col items-center justify-center bg-slate-950/65 p-4 backdrop-blur-md"
          role="dialog"
          aria-modal="true"
          aria-label="Image preview"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget) setLightbox(null);
          }}
        >
          <button
            type="button"
            className="absolute right-4 top-4 z-10 rounded-full border border-white/20 bg-white/10 px-3 py-1.5 text-sm font-medium text-white shadow-lg backdrop-blur-md transition hover:bg-white/20 active:scale-95"
            onClick={() => setLightbox(null)}
          >
            Close
          </button>
          <div className="flex max-h-[min(88vh,900px)] w-full max-w-5xl flex-col items-center justify-center gap-6">
            <div className="flex h-20 w-20 shrink-0 items-center justify-center rounded-2xl bg-white/12 shadow-xl ring-2 ring-white/25 backdrop-blur-xl">
              <PreviewLensIcon />
            </div>
            {lightbox.urls[lightbox.index] ? (
              <img
                src={lightbox.urls[lightbox.index]}
                alt={lightbox.title || ""}
                className="max-h-[min(72vh,820px)] w-auto max-w-full rounded-2xl object-contain shadow-2xl ring-1 ring-white/10"
              />
            ) : null}
            {lightbox.urls.length > 1 ? (
              <>
                <p className="tabular-nums text-xs font-semibold uppercase tracking-wide text-white/85">
                  {lightbox.index + 1} / {lightbox.urls.length}
                </p>
                <div className="flex flex-wrap items-center justify-center gap-4">
                  <button
                    type="button"
                    className="rounded-full border border-white/25 bg-white/10 px-6 py-2 text-sm font-medium text-white transition hover:bg-white/20 disabled:opacity-35"
                    onClick={() =>
                      setLightbox((lb) =>
                        lb
                          ? {
                              ...lb,
                              index: (lb.index + lb.urls.length - 1) % lb.urls.length,
                            }
                          : lb,
                      )
                    }
                  >
                    Prev
                  </button>
                  <button
                    type="button"
                    className="rounded-full border border-white/25 bg-white/10 px-6 py-2 text-sm font-medium text-white transition hover:bg-white/20 disabled:opacity-35"
                    onClick={() =>
                      setLightbox((lb) =>
                        lb ? { ...lb, index: (lb.index + 1) % lb.urls.length } : lb,
                      )
                    }
                  >
                    Next
                  </button>
                </div>
              </>
            ) : null}
            {lightbox.title ? (
              <p className="max-w-2xl text-center text-sm font-medium text-white/90 drop-shadow-md">{lightbox.title}</p>
            ) : null}
          </div>
        </div>
      ) : null}
    </>
  );
}

export default InspirationGalleryManagePage;
