import { useCallback, useEffect, useMemo, useState } from "react";
import {
  deleteInspirationGalleryItem,
  getHomeownerAdminPanelTagVocabulary,
  getInspirationGalleryTaxonomy,
  listInspirationGalleryItems,
  replaceInspirationGalleryImage,
  updateInspirationGalleryItem,
} from "../firebase/services";

function parseTagsInput(value) {
  return String(value ?? "")
    .split(/[,;\n]/)
    .map((t) => t.trim())
    .filter(Boolean);
}

/** Main homeowner modules — same IDs as sidebar routes (`/homeowner/:categoryId`). */
const INSPIRATION_GALLERY_CATEGORY_FILTERS = [
  { id: "doors_gate", label: "Doors & Gate" },
  { id: "windows", label: "Windows" },
  { id: "safety_grills", label: "Safety Grills" },
  { id: "wardrobe_panels", label: "Wardrobe & Panels" },
  { id: "space_designer", label: "Space Designer" },
];

function InspirationGalleryManagePage() {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");
  const [search, setSearch] = useState("");
  const [categoryFilter, setCategoryFilter] = useState("");
  const [tagFilters, setTagFilters] = useState([]);
  const [taxonomy, setTaxonomy] = useState(null);
  const [adminPanelTags, setAdminPanelTags] = useState([]);
  const [editItem, setEditItem] = useState(null);
  const [deleteItem, setDeleteItem] = useState(null);
  const [saving, setSaving] = useState(false);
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
        const tax = await getInspirationGalleryTaxonomy();
        if (!cancelled) setTaxonomy(tax.homeowner ?? tax.fabricator ?? null);
      } catch {
        if (!cancelled) setTaxonomy(null);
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
    let cancelled = false;
    (async () => {
      try {
        const list = await getHomeownerAdminPanelTagVocabulary();
        if (!cancelled) setAdminPanelTags(list);
      } catch {
        if (!cancelled) setAdminPanelTags([]);
      }
    })();
    return () => {
      cancelled = true;
    };
  }, []);

  const mainCategories = taxonomy?.mainCategories ?? [];
  const subCategories = useMemo(() => {
    if (!editForm.mainCategoryId) return [];
    return taxonomy?.subCategoriesByMain?.[editForm.mainCategoryId] ?? [];
  }, [taxonomy, editForm.mainCategoryId]);

  const tagOptions = useMemo(() => {
    const set = new Set();
    adminPanelTags.forEach((t) => set.add(t));
    items.forEach((row) => {
      row.tags.forEach((t) => set.add(t));
      if (row.tag) set.add(row.tag);
    });
    return [...set].sort((a, b) => a.localeCompare(b));
  }, [adminPanelTags, items]);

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
  }, [items, search, categoryFilter, tagFilters]);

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

      await updateInspirationGalleryItem(editItem.id, {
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
      }, {
        sourceCollection: editItem.sourceCollection,
        sourceDocId: editItem.sourceDocId,
      });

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
      <header className="section section-row">
        <div>
          <h2>Inspiration Gallery</h2>
          <p className="muted">Browse, search, and curate items in Inspiration Gallery (homeowner app feed).</p>
        </div>
        <button className="btn btn-outline" type="button" onClick={() => loadItems()} disabled={loading}>
          Refresh
        </button>
      </header>

      {message ? <p className="mb-3 rounded-xl border border-emerald-200 bg-emerald-50 px-3 py-2 text-sm text-emerald-800">{message}</p> : null}
      {error ? <p className="error">{error}</p> : null}

      <div className="card">
        <div className="grid gap-3 md:grid-cols-3">
          <label className="grid gap-1">
            <span className="text-sm font-medium text-[var(--admin-text)]">Search</span>
            <input
              type="search"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Title, tag, category…"
            />
          </label>
          <label className="grid gap-1">
            <span className="text-sm font-medium text-[var(--admin-text)]">Category</span>
            <select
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
          <label className="grid gap-1">
            <span className="text-sm font-medium text-[var(--admin-text)]">Tag</span>
            <details className="relative">
              <summary className="cursor-pointer list-none rounded-[10px] border border-[var(--admin-border)] bg-white/90 px-3 py-2 text-sm text-[var(--admin-text)] shadow-sm">
                {tagFilters.length ? `${tagFilters.length} selected` : "All tags"}
              </summary>
              <div className="absolute z-20 mt-2 max-h-64 w-full overflow-auto rounded-xl border border-[var(--admin-border)] bg-white p-2 shadow-lg">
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
        <p className="muted small mt-3">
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
            <article key={row.id} className="overflow-hidden rounded-[14px] border border-[var(--admin-border)] bg-white/90">
              <div className="relative grid aspect-square place-items-center bg-black/[0.04]">
                {row.imageUrl ? (
                  <img src={row.imageUrl} alt="" className="h-full w-full object-contain" loading="lazy" />
                ) : (
                  <div className="grid h-full w-full place-items-center text-sm text-[var(--admin-text-muted)]">No image</div>
                )}
                <span
                  className={
                    row.status === "archived"
                      ? "absolute right-2 top-2 rounded-full bg-slate-600/90 px-2 py-1 text-[11px] font-semibold capitalize text-white"
                      : "absolute right-2 top-2 rounded-full bg-emerald-600/90 px-2 py-1 text-[11px] font-semibold capitalize text-white"
                  }
                >
                  {row.status || "active"}
                </span>
              </div>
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
                  <button type="button" className="btn btn-outline flex-1" onClick={() => openEdit(row)}>
                    Edit
                  </button>
                  <button
                    type="button"
                    className="btn btn-danger flex-1"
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
          className="fixed inset-0 z-50 flex items-start justify-center overflow-auto bg-black/40 p-6"
          role="presentation"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget) closeEdit();
          }}
        >
          <div className="card w-full max-w-2xl" role="dialog" aria-labelledby="ig-edit-title">
            <div className="mb-4 flex items-center justify-between gap-3">
              <h3 className="m-0 text-lg font-semibold" id="ig-edit-title">Edit gallery item</h3>
              <button type="button" className="btn btn-ghost" onClick={closeEdit}>
                Close
              </button>
            </div>
            <form className="grid gap-4" onSubmit={onSaveEdit}>
              <label className="grid gap-1">
                <span className="text-sm font-medium">Title</span>
                <input
                  value={editForm.title}
                  onChange={(e) => setEditForm((f) => ({ ...f, title: e.target.value }))}
                  required
                />
              </label>
              <label className="grid gap-1">
                <span className="text-sm font-medium">Description</span>
                <textarea
                  rows={3}
                  value={editForm.description}
                  onChange={(e) => setEditForm((f) => ({ ...f, description: e.target.value }))}
                />
              </label>
              <div className="grid gap-3 md:grid-cols-2">
                <label className="grid gap-1">
                  <span className="text-sm font-medium">Main category</span>
                  <select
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
                <label className="grid gap-1">
                  <span className="text-sm font-medium">Sub category</span>
                  <select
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
              </div>
              <label className="grid gap-1">
                <span className="text-sm font-medium">Tags (comma-separated)</span>
                <input
                  value={editForm.tagsText}
                  onChange={(e) => setEditForm((f) => ({ ...f, tagsText: e.target.value }))}
                  placeholder="e.g. Sliding, aluminum, wardrobe_subcat:aluminum_panel"
                />
              </label>
              <label className="grid gap-1">
                <span className="text-sm font-medium">Status</span>
                <select
                  value={editForm.status}
                  onChange={(e) => setEditForm((f) => ({ ...f, status: e.target.value }))}
                >
                  <option value="active">Active</option>
                  <option value="archived">Archived</option>
                </select>
              </label>
              {editItem.sourceCollection !== "products" ? (
                <>
                  <fieldset className="ig-fieldset">
                    <legend className="uploader-label">Visible in apps</legend>
                    <label className="ig-check">
                      <input
                        type="checkbox"
                        checked={editForm.targetHomeowner}
                        onChange={(e) => setEditForm((f) => ({ ...f, targetHomeowner: e.target.checked }))}
                      />
                      Homeowner
                    </label>
                    <label className="ig-check">
                      <input
                        type="checkbox"
                        checked={editForm.targetFabricator}
                        onChange={(e) => setEditForm((f) => ({ ...f, targetFabricator: e.target.checked }))}
                      />
                      Fabricator
                    </label>
                  </fieldset>
                  <section className="uploader-card" style={{ marginTop: 0 }}>
                    <p className="uploader-title" style={{ marginBottom: 10 }}>
                      Replace image (optional)
                    </p>
                    <div className="photo-upload">
                      <div className="photo-main">
                        <label className="photo-plus" htmlFor="ig-replace-image">
                          <span className="photo-plus-icon">＋</span>
                          <span className="photo-plus-text">Add photo</span>
                        </label>
                        <input
                          id="ig-replace-image"
                          className="photo-input"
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
                          <img src={replacePreviewUrl} alt="" className="photo-preview" />
                        ) : null}
                      </div>
                    </div>
                    <p className="muted small" style={{ marginBottom: 0 }}>
                      {editForm.replaceFile?.name || "No file selected"}
                    </p>
                  </section>
                </>
              ) : (
                <p className="muted small">
                  Editing source: <code>products/{editItem.sourceDocId}</code>
                </p>
              )}
              <div className="ig-modal-actions">
                <button type="button" className="btn btn-ghost" onClick={closeEdit}>
                  Cancel
                </button>
                <button type="submit" className="btn btn-accent" disabled={saving}>
                  {saving ? "Saving…" : "Save changes"}
                </button>
              </div>
            </form>
          </div>
        </div>
      ) : null}

      {deleteItem ? (
        <div
          className="ig-modal-backdrop"
          role="presentation"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget) setDeleteItem(null);
          }}
        >
          <div className="ig-modal card ig-modal-narrow" role="dialog" aria-labelledby="ig-del-title">
            <h3 id="ig-del-title">Delete gallery item?</h3>
            <p className="muted">
              This deletes <strong>{deleteItem.title || deleteItem.id}</strong>
              {deleteItem.sourceCollection === "products"
                ? " from products and linked inspiration gallery rows."
                : " from inspiration gallery."}
              {deleteItem.storagePath ? " It also attempts to delete its storage file." : ""}
            </p>
            <div className="ig-modal-actions">
              <button type="button" className="btn btn-ghost" onClick={() => setDeleteItem(null)}>
                Cancel
              </button>
              <button type="button" className="btn btn-danger" disabled={saving} onClick={onConfirmDelete}>
                {saving ? "Deleting…" : "Delete"}
              </button>
            </div>
          </div>
        </div>
      ) : null}
    </>
  );
}

export default InspirationGalleryManagePage;
