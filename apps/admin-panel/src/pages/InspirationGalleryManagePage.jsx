import { useCallback, useEffect, useMemo, useState } from "react";
import {
  deleteInspirationGalleryItem,
  getHomeownerCategoriesAdminView,
  listInspirationGalleryItems,
  normalizeMaterialPricePerSqft,
  patchProductMaterialPricePerSqft,
  replaceInspirationGalleryImage,
  syncProductsToGallery,
  updateInspirationGalleryItem,
} from "../firebase/services";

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
      if (categoryFilter === "__empty_cat__") {
        if (row.categoryId?.trim()) return false;
      } else if (categoryFilter && row.categoryId !== categoryFilter) {
        return false;
      }
      if (subCategoryFilter === "__empty_sub__") {
        const hasSub =
          Boolean(String(row.subCategoryId ?? "").trim()) ||
          Boolean(String(row.subCategory ?? "").trim());
        if (hasSub) return false;
      } else if (subCategoryFilter) {
        const sid = String(row.subCategoryId ?? "").trim();
        if (sid === subCategoryFilter) {
          /* ok */
        } else {
          const opt = filterSubCategoryOptions.find((o) => o.id === subCategoryFilter);
          const rowSub = String(row.subCategory ?? "").trim();
          if (!opt || rowSub !== opt.label) return false;
        }
      }
      return true;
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

  const opt =
    subCategoryFilter && subCategoryFilter !== "__empty_sub__"
      ? filterSubCategoryOptions.find((o) => o.id === subCategoryFilter)
      : null;

  let scopes = [];

  switch (categoryFilter) {
    case "doors_gate": {
      if (!subCategoryFilter || subCategoryFilter === "__empty_sub__") {
        scopes = scopeList.filter((s) => s.scopePath?.[0] === "mainGate");
      } else if (opt?.id === "main_gate") {
        scopes = scopeList.filter((s) => s.scopePath?.[0] === "mainGate");
      } else {
        scopes = [];
      }
      break;
    }
    case "windows": {
      scopes = scopeList.filter(
        (s) =>
          s.scopePath?.[0] === "windowEstimate" &&
          (s.scopePath?.[1] === "upvc" || s.scopePath?.[1] === "aluminum"),
      );
      break;
    }
    case "safety_grills": {
      if (!subCategoryFilter || subCategoryFilter === "__empty_sub__") {
        scopes = scopeList.filter((s) => s.scopePath?.[0] === "safetyGrills");
      } else if (opt?.safetyGrillsBucket === "frontElevation") {
        scopes = scopeList.filter(
          (s) => s.scopePath?.[0] === "safetyGrills" && s.scopePath?.[1] === "frontElevation",
        );
      } else if (opt?.safetyGrillsBucket === "style") {
        scopes = scopeList.filter(
          (s) => s.scopePath?.[0] === "safetyGrills" && s.scopePath?.[1] === "style",
        );
      } else {
        scopes = scopeList.filter((s) => s.scopePath?.[0] === "safetyGrills");
      }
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
    case "ceilings": {
      scopes = [];
      break;
    }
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
  { id: "safety_grills", label: "Railings & Grills" },
  { id: "wardrobe_panels", label: "Wardrobe & Panels" },
  { id: "space_designer", label: "Space Designer" },
  { id: "ceilings", label: "Ceilings" },
];

/** Same rules as homeowner product upload: material PKR/sqft for estimate math only. */
function categorySupportsMaterialPrice(mainCategoryId, subCategoryId) {
  const m = String(mainCategoryId ?? "").trim();
  const s = String(subCategoryId ?? "").trim();
  if (m === "safety_grills" || m === "ceilings") return true;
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

/** Shared inputs/selects/textarea in the edit modal (aligned single-column layout). */
const igEditFieldClass =
  "w-full min-w-0 rounded-[10px] border border-[var(--admin-border)] bg-white px-3 py-2.5 text-sm text-[var(--admin-text)] shadow-[inset_0_1px_1px_rgba(22,34,42,0.04)] outline-none transition focus:border-[rgba(30,111,159,0.65)] focus:shadow-[0_0_0_3px_rgba(30,111,159,0.18)] disabled:cursor-not-allowed disabled:opacity-60";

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
  /** Full-screen image preview (blurred backdrop + centered icon). */
  const [lightboxItem, setLightboxItem] = useState(null);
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
  });

  const loadItems = useCallback(async () => {
    setLoading(true);
    setError("");
    try {
      const list = await listInspirationGalleryItems(500);
      setItems(list);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to load gallery.");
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
    if (!lightboxItem) return undefined;
    function onKeyDown(e) {
      if (e.key === "Escape") setLightboxItem(null);
    }
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [lightboxItem]);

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
      if (categoryFilter) {
        if (categoryFilter === "__empty_cat__") {
          if (row.categoryId?.trim()) return false;
        } else if (row.categoryId !== categoryFilter) {
          return false;
        }
      }
      if (subCategoryFilter) {
        if (subCategoryFilter === "__empty_sub__") {
          const hasSub =
            Boolean(String(row.subCategoryId ?? "").trim()) ||
            Boolean(String(row.subCategory ?? "").trim());
          if (hasSub) return false;
        } else {
          const sid = String(row.subCategoryId ?? "").trim();
          if (sid === subCategoryFilter) {
            /* ok */
          } else {
            const opt = filterSubCategoryOptions.find((o) => o.id === subCategoryFilter);
            const rowSub = String(row.subCategory ?? "").trim();
            if (!opt || rowSub !== opt.label) return false;
          }
        }
      }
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
    });
    setEditItem(row);
    setReplacePreviewUrl(row.imageUrl || "");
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

      const linkedProductId =
        editItem.sourceCollection === "products"
          ? String(editItem.sourceDocId ?? "").trim()
          : String(editItem.productId ?? "").trim();

      /** `undefined` = leave product field unchanged; `null` = clear; `number` = set */
      let materialProductUpdate = undefined;
      if (
        linkedProductId &&
        (editItem.sourceCollection === "products" || editItem.sourceCollection === "inspiration_gallery")
      ) {
        if (nextMat) {
          const rawMp = String(editForm.materialPricePerSqft ?? "").trim();
          if (!rawMp) {
            materialProductUpdate = null;
          } else {
            const mp = Number(rawMp);
            if (Number.isNaN(mp) || mp < 0) {
              throw new Error("Enter a valid material price (PKR / sqft), or leave it empty.");
            }
            materialProductUpdate = mp;
          }
        } else if (prevMat) {
          materialProductUpdate = null;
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

      if (editItem.sourceCollection === "products" && materialProductUpdate !== undefined) {
        patch.materialPricePerSqft =
          materialProductUpdate === null ? null : materialProductUpdate;
      }

      await updateInspirationGalleryItem(editItem.id, patch, {
        sourceCollection: editItem.sourceCollection,
        sourceDocId: editItem.sourceDocId,
      });

      if (
        materialProductUpdate !== undefined &&
        editItem.sourceCollection === "inspiration_gallery" &&
        linkedProductId
      ) {
        await patchProductMaterialPricePerSqft(linkedProductId, materialProductUpdate);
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
      setError(err instanceof Error ? err.message : "Update failed.");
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
      setError(err instanceof Error ? err.message : "Delete failed.");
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
            Browse, search, and curate items in Inspiration Gallery (homeowner app feed).
          </p>
        </div>
        <div className="flex shrink-0 gap-2">
          <button
            className="btn btn-primary shrink-0 transition-colors duration-150 active:scale-[0.98] disabled:opacity-50"
            type="button"
            disabled={syncing || loading}
            onClick={async () => {
              if (!window.confirm("This will copy all products not yet in the gallery into Inspiration Gallery. Continue?")) return;
              setSyncing(true);
              setError("");
              setMessage("");
              try {
                const result = await syncProductsToGallery();
                const errNote = result.errors.length ? ` (${result.errors.length} error(s): ${result.errors[0]})` : "";
                setMessage(`Sync complete — ${result.synced} added, ${result.skipped} already present.${errNote}`);
                await loadItems();
              } catch (err) {
                setError(`Sync failed: ${err?.message ?? err}`);
              } finally {
                setSyncing(false);
              }
            }}
          >
            {syncing ? "Syncing…" : "Sync Products → Gallery"}
          </button>
          <button
            className="btn btn-outline shrink-0 transition-colors duration-150 hover:border-[var(--admin-accent)]/45 hover:bg-[rgba(30,111,159,0.07)] active:scale-[0.98] disabled:opacity-50 disabled:hover:bg-transparent"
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
        <p className="muted">Loading gallery…</p>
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
                onClick={() => row.imageUrl && setLightboxItem(row)}
                disabled={!row.imageUrl}
                aria-label={row.imageUrl ? "View image larger" : "No image"}
              >
                {row.imageUrl ? (
                  <img
                    src={row.imageUrl}
                    alt=""
                    className="block max-h-full max-w-full object-contain object-center"
                    loading="lazy"
                  />
                ) : (
                  <span className="text-sm text-[var(--admin-text-muted)]">No image</span>
                )}
                {(() => {
                  const mp = normalizeMaterialPricePerSqft(row.materialPricePerSqft);
                  if (mp == null) return null;
                  return (
                    <span
                      className="pointer-events-none absolute left-2 top-2 z-20 max-w-[calc(100%-5.5rem)] truncate rounded-full bg-teal-600/90 px-2 py-1 text-[11px] font-semibold text-white shadow-sm"
                      title={`Material price · PKR ${mp.toLocaleString()} / sqft`}
                    >
                      Material · PKR {mp.toLocaleString()}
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
                      className="max-w-full truncate rounded-full bg-[rgba(30,111,159,0.10)] px-2 py-1 text-[11px] text-[var(--admin-text)]"
                      key={`${row.id}-${t}`}
                    >
                      {t}
                    </span>
                  ))}
                </div>
                <div className="mt-1 flex gap-2">
                  <button
                    type="button"
                    className="btn btn-outline flex-1 transition-colors duration-150 hover:border-[var(--admin-accent)]/50 hover:bg-[rgba(30,111,159,0.08)] active:scale-[0.99]"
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
                  placeholder="e.g. Sliding, aluminum, wardrobe_subcat:aluminum_panel"
                />
              </label>
              {editItem && canEditMaterialPriceOnRow(editItem, editForm.mainCategoryId, editForm.subCategoryId) ? (
                <div className="grid w-full gap-1.5">
                  <span className={igEditLabelClass}>Material Price</span>
                  <p className="m-0 text-[13px] leading-relaxed text-[var(--admin-text-muted)]">
                    PKR per sqft — used on estimate summary only (not shown in the homeowner inspiration gallery or
                    product page).
                  </p>
                  {editItem.sourceCollection === "inspiration_gallery" &&
                  String(editItem.productId ?? "").trim() ? (
                    <p className="m-0 text-[12px] text-[var(--admin-text-muted)]">
                      Stored on linked product{" "}
                      <code className="rounded bg-[var(--admin-bg-deep)] px-1 py-0.5 text-[11px]">
                        products/{String(editItem.productId).trim()}
                      </code>
                    </p>
                  ) : null}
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
                    <div className="flex flex-wrap items-start gap-4">
                      <label
                        htmlFor="ig-replace-image"
                        className="inline-flex min-h-[100px] min-w-[120px] cursor-pointer flex-col items-center justify-center rounded-[10px] border border-[var(--admin-border)] bg-white px-4 py-5 text-center text-sm text-[var(--admin-text-muted)] shadow-[inset_0_1px_1px_rgba(22,34,42,0.04)] transition hover:border-[rgba(30,111,159,0.45)] hover:bg-[rgba(30,111,159,0.06)] hover:text-[var(--admin-text)]"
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
                  Editing source:{" "}
                  <code className="rounded bg-white/80 px-1.5 py-0.5 text-[13px] text-[var(--admin-text)] ring-1 ring-[var(--admin-border)]">
                    products/{editItem.sourceDocId}
                  </code>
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

      {lightboxItem ? (
        <div
          className="fixed inset-0 z-[100] flex flex-col items-center justify-center bg-slate-950/65 p-4 backdrop-blur-md"
          role="dialog"
          aria-modal="true"
          aria-label="Image preview"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget) setLightboxItem(null);
          }}
        >
          <button
            type="button"
            className="absolute right-4 top-4 z-10 rounded-full border border-white/20 bg-white/10 px-3 py-1.5 text-sm font-medium text-white shadow-lg backdrop-blur-md transition hover:bg-white/20 active:scale-95"
            onClick={() => setLightboxItem(null)}
          >
            Close
          </button>
          <div className="flex max-h-[min(88vh,900px)] w-full max-w-5xl flex-col items-center justify-center gap-6">
            <div className="flex h-20 w-20 shrink-0 items-center justify-center rounded-2xl bg-white/12 shadow-xl ring-2 ring-white/25 backdrop-blur-xl">
              <PreviewLensIcon />
            </div>
            {lightboxItem.imageUrl ? (
              <img
                src={lightboxItem.imageUrl}
                alt={lightboxItem.title || ""}
                className="max-h-[min(72vh,820px)] w-auto max-w-full rounded-2xl object-contain shadow-2xl ring-1 ring-white/10"
              />
            ) : null}
            {lightboxItem.title ? (
              <p className="max-w-2xl text-center text-sm font-medium text-white/90 drop-shadow-md">{lightboxItem.title}</p>
            ) : null}
          </div>
        </div>
      ) : null}
    </>
  );
}

export default InspirationGalleryManagePage;
