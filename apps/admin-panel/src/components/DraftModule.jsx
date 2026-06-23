import React, { useState, useEffect, useMemo } from "react";
import {
  listInspirationGalleryItems,
  updateInspirationGalleryItem,
  deleteInspirationGalleryItem,
  getHomeownerCategoriesAdminView,
} from "../firebase/services";
import { toFriendlyError } from "../utils/format";

export default function DraftModule() {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [successMsg, setSuccessMsg] = useState("");
  const [searchQuery, setSearchQuery] = useState("");
  const [selectedCategory, setSelectedCategory] = useState("all");
  const [taxonomy, setTaxonomy] = useState(null);
  const [editItem, setEditItem] = useState(null);
  const [saving, setSaving] = useState(false);

  // Form state for editing
  const [editForm, setEditForm] = useState({
    title: "",
    description: "",
    categoryId: "",
    subCategoryId: "",
    tagsText: "",
  });

  // Fetch all drafts and taxonomy on mount
  useEffect(() => {
    loadDrafts();
    loadTaxonomy();
  }, []);

  const loadDrafts = async () => {
    setLoading(true);
    setError("");
    try {
      // Fetch the last 500 items, and we'll filter for "draft" in memory
      const allItems = await listInspirationGalleryItems(500, { includeProducts: false });
      const drafts = allItems.filter((item) => item.status === "draft");
      setItems(drafts);
    } catch (err) {
      setError(toFriendlyError(err, "Failed to load drafts."));
    } finally {
      setLoading(false);
    }
  };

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
    return items.filter((item) => {
      const matchesCategory =
        selectedCategory === "all" || item.categoryId === selectedCategory;

      const q = searchQuery.toLowerCase().trim();
      const matchesSearch =
        !q ||
        (item.title || "").toLowerCase().includes(q) ||
        (item.description || "").toLowerCase().includes(q) ||
        (item.category || "").toLowerCase().includes(q) ||
        (item.subCategory || "").toLowerCase().includes(q) ||
        (item.tags || []).some((t) => t.toLowerCase().includes(q));

      return matchesCategory && matchesSearch;
    });
  }, [items, selectedCategory, searchQuery]);

  const handleEditClick = (item) => {
    setEditItem(item);
    setEditForm({
      title: item.title || "",
      description: item.description || "",
      categoryId: item.categoryId || "",
      subCategoryId: item.subCategoryId || "",
      tagsText: (item.tags || []).join(", "),
    });
  };

  const handleFormChange = (field, value) => {
    setEditForm((prev) => {
      const next = { ...prev, [field]: value };
      // Reset subcategory if category changes
      if (field === "categoryId") {
        next.subCategoryId = "";
      }
      return next;
    });
  };

  const handleSave = async (publishImmediate = false) => {
    if (!editItem) return;
    setSaving(true);
    setError("");
    setSuccessMsg("");

    try {
      const parsedTags = editForm.tagsText
        .split(/[,;\n]/)
        .map((t) => t.trim())
        .filter(Boolean);

      const mainCategoryLabel =
        taxonomy?.mainCategories?.find((c) => c.id === editForm.categoryId)?.label ||
        editItem.category;

      const subCategoryLabel =
        taxonomy?.subCategoriesByMain?.[editForm.categoryId]?.find(
          (s) => s.id === editForm.subCategoryId
        )?.label || "";

      const patch = {
        title: editForm.title.trim(),
        description: editForm.description.trim(),
        categoryId: editForm.categoryId,
        category: mainCategoryLabel,
        subCategoryId: editForm.subCategoryId,
        subCategory: subCategoryLabel,
        tags: parsedTags,
        tag: parsedTags[0] || "",
        status: publishImmediate ? "active" : "draft",
      };

      await updateInspirationGalleryItem(editItem.id, patch, {
        sourceCollection: editItem.sourceCollection,
        sourceDocId: editItem.sourceDocId,
      });

      setSuccessMsg(
        publishImmediate
          ? `"${patch.title}" has been successfully published to the live gallery!`
          : `Changes to "${patch.title}" saved successfully.`
      );

      setEditItem(null);
      await loadDrafts();
    } catch (err) {
      setError(toFriendlyError(err, "Failed to save design details."));
    } finally {
      setSaving(false);
    }
  };

  const handlePublishDirect = async (item) => {
    if (!window.confirm(`Are you sure you want to publish "${item.title || "Untitled"}" to the live gallery?`)) {
      return;
    }
    setError("");
    setSuccessMsg("");
    try {
      await updateInspirationGalleryItem(item.id, { status: "active" }, {
        sourceCollection: item.sourceCollection,
        sourceDocId: item.sourceDocId,
      });
      setSuccessMsg(`"${item.title || "Untitled"}" published successfully!`);
      await loadDrafts();
    } catch (err) {
      setError(toFriendlyError(err, "Failed to publish draft."));
    }
  };

  const handleDeleteClick = async (item) => {
    if (!window.confirm(`Are you sure you want to discard/delete "${item.title || "Untitled"}"? This action cannot be undone.`)) {
      return;
    }
    setError("");
    setSuccessMsg("");
    try {
      await deleteInspirationGalleryItem(item.id, item.storagePath, {
        sourceCollection: item.sourceCollection,
        sourceDocId: item.sourceDocId,
      });
      setSuccessMsg(`"${item.title || "Untitled"}" deleted successfully.`);
      await loadDrafts();
    } catch (err) {
      setError(toFriendlyError(err, "Failed to delete item."));
    }
  };

  // Get active subcategories based on category form selection
  const activeSubCategories = useMemo(() => {
    if (!editForm.categoryId || !taxonomy) return [];
    return taxonomy.subCategoriesByMain?.[editForm.categoryId] || [];
  }, [editForm.categoryId, taxonomy]);

  return (
    <div className="space-y-6 max-w-7xl mx-auto p-4 md:p-6 text-[var(--admin-text)]">
      {/* Header section */}
      <div className="flex flex-col md:flex-row md:items-center md:justify-between gap-4 border-b border-[var(--admin-border)] pb-5">
        <div>
          <h2 className="m-0 text-2xl font-bold tracking-tight text-[var(--admin-text)]">
            Design Drafts Portal
          </h2>
          <p className="mt-1.5 text-[15px] leading-relaxed text-[var(--admin-text-muted)]">
            Review, refine, and approve designs generated automatically from Google Drive & Groq AI uploads.
          </p>
        </div>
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
      <div className="card grid grid-cols-1 md:grid-cols-3 gap-4 border border-[var(--admin-border)] bg-white/95 shadow-[0_8px_30px_rgba(22,34,42,0.07)] ring-1 ring-black/[0.04]">
        <div className="relative">
          <input
            type="text"
            placeholder="Search title, description, or tags..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="w-full pl-4 pr-4 py-2.5 rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-glass-strong)] text-[var(--admin-text)] text-sm focus:border-[var(--admin-accent)] outline-none transition"
          />
        </div>
        <div>
          <select
            value={selectedCategory}
            onChange={(e) => setSelectedCategory(e.target.value)}
            className="w-full px-4 py-2.5 rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-glass-strong)] text-[var(--admin-text)] text-sm focus:border-[var(--admin-accent)] outline-none transition"
          >
            <option value="all">All Categories</option>
            {taxonomy?.mainCategories?.map((cat) => (
              <option key={cat.id} value={cat.id}>
                {cat.label}
              </option>
            ))}
          </select>
        </div>
        <div className="flex items-center text-xs text-[var(--admin-text-muted)] md:justify-end">
          Showing {filteredDrafts.length} draft design{filteredDrafts.length === 1 ? "" : "s"}
        </div>
      </div>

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
          {filteredDrafts.map((item) => (
            <div
              key={item.id}
              className="group flex flex-col overflow-hidden rounded-2xl border border-[var(--admin-border)] bg-white shadow-sm ring-1 ring-black/[0.04] transition-[box-shadow,transform] duration-200 hover:-translate-y-0.5 hover:shadow-lg hover:ring-[var(--admin-accent)]/15"
            >
              {/* Image Preview Container */}
              <div className="relative aspect-[4/3] bg-gradient-to-b from-black/[0.01] to-black/[0.03] overflow-hidden border-b border-[var(--admin-border)]">
                {item.imageUrl ? (
                  <img
                    src={item.imageUrl}
                    alt={item.title}
                    className="w-full h-full object-cover group-hover:scale-105 transition-transform duration-500"
                    loading="lazy"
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
                {item.category && (
                  <div className="absolute bottom-3 left-3 bg-black/60 backdrop-blur-md text-white text-[11px] font-medium px-2.5 py-1 rounded-lg">
                    {item.category} {item.subCategory && `• ${item.subCategory}`}
                  </div>
                )}
              </div>

              {/* Card Body */}
              <div className="flex-1 p-5 flex flex-col justify-between space-y-4">
                <div className="space-y-2">
                  <h3 className="text-lg font-bold text-[var(--admin-text)] line-clamp-1 group-hover:text-[var(--admin-accent)] transition-colors">
                    {item.title || "Untitled Design"}
                  </h3>
                  <p className="text-xs text-[var(--admin-text-muted)] line-clamp-3 leading-relaxed">
                    {item.description || "No description provided."}
                  </p>
                </div>

                {/* Tags */}
                {item.tags && item.tags.length > 0 && (
                  <div className="flex flex-wrap gap-1.5 pt-1">
                    {item.tags.slice(0, 3).map((tag, idx) => (
                      <span
                        key={idx}
                        className="text-[10px] px-2 py-0.5 bg-[var(--admin-bg-deep)] border border-[var(--admin-border)] rounded-full text-[var(--admin-text-muted)]"
                      >
                        #{tag}
                      </span>
                    ))}
                    {item.tags.length > 3 && (
                      <span className="text-[10px] px-2 py-0.5 bg-[var(--admin-bg-deep)] border border-[var(--admin-border)] rounded-full text-[var(--admin-text-muted)]/60">
                        +{item.tags.length - 3} more
                      </span>
                    )}
                  </div>
                )}

                {/* Pricing / Estimates */}
                {item.materialPricePerSqft && (
                  <div className="text-xs text-[var(--admin-success)] font-semibold bg-[var(--admin-accent-soft)] border border-[var(--admin-accent)]/20 p-2.5 rounded-xl flex justify-between items-center">
                    <span>Est. Rate per Sqft:</span>
                    <span className="text-[var(--admin-text)] font-bold">PKR {item.materialPricePerSqft.toLocaleString()}</span>
                  </div>
                )}

                {/* Action Buttons */}
                <div className="grid grid-cols-3 gap-2 pt-2 border-t border-[var(--admin-border)]">
                  <button
                    onClick={() => handleEditClick(item)}
                    className="py-2 text-xs font-medium bg-slate-50 hover:bg-slate-100 border border-[var(--admin-border)] rounded-xl transition text-center text-[var(--admin-text)]"
                  >
                    Edit
                  </button>
                  <button
                    onClick={() => handlePublishDirect(item)}
                    className="py-2 text-xs font-semibold bg-[var(--admin-accent)] hover:bg-[var(--admin-accent-strong)] text-white rounded-xl transition text-center shadow-sm"
                  >
                    Publish
                  </button>
                  <button
                    onClick={() => handleDeleteClick(item)}
                    className="py-2 text-xs font-medium bg-red-50 hover:bg-red-100 border border-red-200 text-red-700 rounded-xl transition text-center"
                  >
                    Delete
                  </button>
                </div>
              </div>
            </div>
          ))}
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
                  Adjust metadata, categories, and tags before making this design live.
                </p>
              </div>
              <button
                onClick={() => setEditItem(null)}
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
                    value={editForm.categoryId}
                    onChange={(e) => handleFormChange("categoryId", e.target.value)}
                    className="w-full px-4 py-3 rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-glass-strong)] text-[var(--admin-text)] focus:border-[var(--admin-accent)] outline-none transition"
                  >
                    <option value="">Select Category</option>
                    {taxonomy?.mainCategories?.map((cat) => (
                      <option key={cat.id} value={cat.id}>
                        {cat.label}
                      </option>
                    ))}
                  </select>
                </div>

                <div className="space-y-1.5">
                  <label className="block text-xs font-bold text-[var(--admin-text-muted)] uppercase tracking-wider">
                    Subcategory
                  </label>
                  <select
                    value={editForm.subCategoryId}
                    onChange={(e) => handleFormChange("subCategoryId", e.target.value)}
                    className="w-full px-4 py-3 rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-glass-strong)] text-[var(--admin-text)] focus:border-[var(--admin-accent)] outline-none transition"
                    disabled={!editForm.categoryId}
                  >
                    <option value="">Select Subcategory</option>
                    {activeSubCategories.map((sub) => (
                      <option key={sub.id} value={sub.id}>
                        {sub.label}
                      </option>
                    ))}
                  </select>
                </div>
              </div>

              {/* Description Field */}
              <div className="space-y-1.5">
                <label className="block text-xs font-bold text-[var(--admin-text-muted)] uppercase tracking-wider">
                  Description
                </label>
                <textarea
                  value={editForm.description}
                  onChange={(e) => handleFormChange("description", e.target.value)}
                  rows={4}
                  className="w-full px-4 py-3 rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-glass-strong)] text-[var(--admin-text)] focus:border-[var(--admin-accent)] outline-none transition resize-none"
                  placeholder="Describe the key features, materials, and suitability of the design..."
                />
              </div>

              {/* Tags Field */}
              <div className="space-y-1.5">
                <label className="block text-xs font-bold text-[var(--admin-text-muted)] uppercase tracking-wider">
                  Tags (comma-separated)
                </label>
                <input
                  type="text"
                  value={editForm.tagsText}
                  onChange={(e) => handleFormChange("tagsText", e.target.value)}
                  className="w-full px-4 py-3 rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-glass-strong)] text-[var(--admin-text)] focus:border-[var(--admin-accent)] outline-none transition"
                  placeholder="modern gate, 2 kanal, steel, fluted"
                />
                <span className="text-[11px] text-[var(--admin-text-muted)] block">
                  Separate tags with commas. These help users search and filter designs.
                </span>
              </div>
            </div>

            {/* Modal Footer */}
            <div className="p-6 border-t border-[var(--admin-border)] bg-[var(--admin-bg-deep)]/40 flex flex-col sm:flex-row justify-end gap-3">
              <button
                type="button"
                onClick={() => setEditItem(null)}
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
                disabled={saving}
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
