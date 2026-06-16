import { useEffect, useMemo, useRef, useState } from "react";
import { fetchInspirationGallery } from "../../lib/inspirationGalleryApi";
import { EstimatesNav } from "../estimates/EstimatesNav";

const LIKED_STORAGE_KEY = "get-estimates-inspiration-likes";
const CATEGORY_OPTIONS = [
  { id: "doors_gate", label: "Doors & Gates" },
  { id: "windows", label: "Windows" },
  { id: "railings_and_grills", label: "Railings & Grills" },
  { id: "wardrobe_panels", label: "Wardrobe & Panels" },
  { id: "space_designer", label: "Space Designer" },
  { id: "ceilings", label: "Ceilings" },
];
const ROOM_GALLERY_FILTERS = [
  { id: "all", label: "All" },
  { id: "kitchen", label: "Kitchen" },
  { id: "living_room", label: "Living Room" },
  { id: "bedroom", label: "Bedroom" },
  { id: "home_office", label: "Home Office" },
  { id: "bathroom", label: "Bathroom" },
  { id: "dining_room", label: "Dining Room" },
  { id: "study_room", label: "Study Room" },
  { id: "restaurant", label: "Restaurant" },
  { id: "gaming_room", label: "Gaming Room" },
  { id: "office", label: "Office" },
  { id: "attic", label: "Attic" },
  { id: "toilet", label: "Toilet" },
];

function readLikedItems() {
  if (typeof window === "undefined") return [];

  try {
    const raw = window.localStorage.getItem(LIKED_STORAGE_KEY);
    const parsed = JSON.parse(raw ?? "[]");
    return Array.isArray(parsed) ? parsed : [];
  } catch {
    return [];
  }
}

function normalizeFilterKey(value) {
  return value?.toString().trim().toLowerCase().replace(/[\s-]+/g, "_") ?? "";
}

function buildFilterChips(items) {
  return ROOM_GALLERY_FILTERS;
}

function humanizeLabel(value) {
  return value
    ?.toString()
    .trim()
    .replace(/[_-]+/g, " ")
    .replace(/\b\w/g, (match) => match.toUpperCase()) ?? "";
}

export function InspirationGalleryPage() {
  const [items, setItems] = useState([]);
  const [source, setSource] = useState("fallback");
  const [loading, setLoading] = useState(true);
  const [activeFilter, setActiveFilter] = useState("all");
  const [searchQuery, setSearchQuery] = useState("");
  const [likedIds, setLikedIds] = useState(() => readLikedItems());
  const [filterMenuOpen, setFilterMenuOpen] = useState(false);
  const [filterCategoryId, setFilterCategoryId] = useState("");
  const [filterSubCategoryId, setFilterSubCategoryId] = useState("");
  const [filterSelectedTags, setFilterSelectedTags] = useState([]);
  const [draftCategoryId, setDraftCategoryId] = useState("");
  const [draftSubCategoryId, setDraftSubCategoryId] = useState("");
  const [draftSelectedTags, setDraftSelectedTags] = useState([]);
  const filterMenuRef = useRef(null);

  useEffect(() => {
    document.title = "Inspiration Gallery | Get Estimates";
    window.scrollTo(0, 0);
  }, []);

  useEffect(() => {
    let cancelled = false;

    const load = async () => {
      try {
        const result = await fetchInspirationGallery();
        if (cancelled) return;
        setItems(result.items);
        setSource(result.source);
      } catch {
        if (!cancelled) {
          setItems([]);
          setSource("fallback");
        }
      } finally {
        if (!cancelled) setLoading(false);
      }
    };

    load();
    return () => {
      cancelled = true;
    };
  }, []);

  useEffect(() => {
    if (typeof window === "undefined") return;
    window.localStorage.setItem(LIKED_STORAGE_KEY, JSON.stringify(likedIds));
  }, [likedIds]);

  useEffect(() => {
    if (!filterMenuOpen) return undefined;

    const handlePointerDown = (event) => {
      if (!filterMenuRef.current?.contains(event.target)) {
        setFilterMenuOpen(false);
      }
    };

    const handleEscape = (event) => {
      if (event.key === "Escape") {
        setFilterMenuOpen(false);
      }
    };

    document.addEventListener("mousedown", handlePointerDown);
    document.addEventListener("keydown", handleEscape);
    return () => {
      document.removeEventListener("mousedown", handlePointerDown);
      document.removeEventListener("keydown", handleEscape);
    };
  }, [filterMenuOpen]);

  const filters = useMemo(() => buildFilterChips(items), [items]);
  const advancedFilterCount =
    (filterCategoryId ? 1 : 0) +
    (filterSubCategoryId ? 1 : 0) +
    filterSelectedTags.length;

  const availableCategoryOptions = useMemo(() => {
    const seen = new Set(items.map((item) => normalizeFilterKey(item.categoryId)).filter(Boolean));
    return CATEGORY_OPTIONS.filter((option) => seen.has(option.id));
  }, [items]);

  const availableSubCategoryOptions = useMemo(() => {
    const sourceItems = draftCategoryId
      ? items.filter((item) => normalizeFilterKey(item.categoryId) === draftCategoryId)
      : items;
    const subCategoryMap = new Map();

    sourceItems.forEach((item) => {
      const id = normalizeFilterKey(item.subCategoryId);
      if (!id) return;
      if (!subCategoryMap.has(id)) {
        subCategoryMap.set(id, item.subCategoryLabel || humanizeLabel(id));
      }
    });

    return [...subCategoryMap.entries()]
      .map(([id, label]) => ({ id, label }))
      .sort((left, right) => left.label.localeCompare(right.label));
  }, [draftCategoryId, items]);

  const availableTagOptions = useMemo(() => {
    const tagMap = new Map();
    const sourceItems = draftCategoryId || draftSubCategoryId
      ? items.filter((item) => {
          const categoryMatches =
            !draftCategoryId || normalizeFilterKey(item.categoryId) === draftCategoryId;
          const subCategoryMatches =
            !draftSubCategoryId || normalizeFilterKey(item.subCategoryId) === draftSubCategoryId;
          return categoryMatches && subCategoryMatches;
        })
      : items;

    sourceItems.forEach((item) => {
      [...(item.tags ?? []), item.primaryTag].filter(Boolean).forEach((tag) => {
        const key = normalizeFilterKey(tag);
        if (key && !tagMap.has(key)) {
          tagMap.set(key, tag);
        }
      });
    });

    return [...tagMap.entries()]
      .map(([id, label]) => ({ id, label }))
      .sort((left, right) => left.label.localeCompare(right.label));
  }, [draftCategoryId, draftSubCategoryId, items]);

  const filteredItems = useMemo(() => {
    const query = searchQuery.trim().toLowerCase();

    return items.filter((item) => {
      const quickFilterMatches =
        activeFilter === "all" ||
        [
          item.subCategoryId,
          item.subCategoryLabel,
          ...(item.tags ?? []),
          ...(item.allTags ?? []),
        ]
          .map(normalizeFilterKey)
          .some((value) => value === activeFilter);

      const matchesCategory =
        !filterCategoryId || normalizeFilterKey(item.categoryId) === filterCategoryId;

      const matchesSubCategory =
        !filterSubCategoryId || normalizeFilterKey(item.subCategoryId) === filterSubCategoryId;

      const matchesAdvancedTags =
        filterSelectedTags.length === 0 ||
        filterSelectedTags.some((selectedTag) =>
          [item.primaryTag, ...(item.tags ?? []), ...(item.allTags ?? [])]
            .map(normalizeFilterKey)
            .includes(selectedTag),
        );

      const matchesSearch =
        !query ||
        [
          item.title,
          item.description,
          item.categoryLabel,
          item.subCategoryLabel,
          item.primaryTag,
          ...(item.tags ?? []),
          ...(item.allTags ?? []),
        ]
          .filter(Boolean)
          .some((value) => value.toLowerCase().includes(query));

      return (
        quickFilterMatches &&
        matchesCategory &&
        matchesSubCategory &&
        matchesAdvancedTags &&
        matchesSearch
      );
    });
  }, [activeFilter, filterCategoryId, filterSelectedTags, filterSubCategoryId, items, searchQuery]);

  const syncDraftFiltersFromApplied = () => {
    setDraftCategoryId(filterCategoryId);
    setDraftSubCategoryId(filterSubCategoryId);
    setDraftSelectedTags(filterSelectedTags);
  };

  const toggleFilterMenu = () => {
    if (!filterMenuOpen) {
      syncDraftFiltersFromApplied();
    }
    setFilterMenuOpen((current) => !current);
  };

  const toggleDraftTag = (tagId) => {
    setDraftSelectedTags((current) =>
      current.includes(tagId)
        ? current.filter((value) => value !== tagId)
        : [...current, tagId],
    );
  };

  const clearDraftFilters = () => {
    setDraftCategoryId("");
    setDraftSubCategoryId("");
    setDraftSelectedTags([]);
  };

  const applyDraftFilters = () => {
    setFilterCategoryId(draftCategoryId);
    setFilterSubCategoryId(draftSubCategoryId);
    setFilterSelectedTags(draftSelectedTags);
    setFilterMenuOpen(false);
  };

  const toggleLike = (itemId) => {
    setLikedIds((current) =>
      current.includes(itemId)
        ? current.filter((value) => value !== itemId)
        : [...current, itemId],
    );
  };

  return (
    <div className="estimates-page inspiration-page">
      <EstimatesNav currentPath="/inspiration-gallery" />

      <main className="inspiration-page__main">
        <div className="inspiration-page__shell">
          <div className="inspiration-page__intro">
            <div className="inspiration-page__intro-copy">
              <p className="inspiration-page__intro-kicker">Curated inspiration</p>
              <h1 className="inspiration-page__intro-title">Inspiration Gallery</h1>
              <p className="inspiration-page__intro-text">
                Browse by room type, search ideas faster, and save the designs you want to revisit.
              </p>
            </div>
            <a href="/" className="inspiration-page__back-home">
              Back to home
            </a>
          </div>

          <div className="inspiration-page__search-wrap" ref={filterMenuRef}>
            <label className="inspiration-page__search" aria-label="Search designs">
              <svg className="inspiration-page__search-icon" viewBox="0 0 24 24" aria-hidden="true">
                <path
                  fill="currentColor"
                  d="M10.5 3a7.5 7.5 0 1 1 0 15a7.5 7.5 0 0 1 0-15m0 2a5.5 5.5 0 1 0 0 11a5.5 5.5 0 0 0 0-11M20.7 19.3l-3.1-3.1l1.4-1.4l3.1 3.1z"
                />
              </svg>
              <input
                type="search"
                value={searchQuery}
                onChange={(event) => setSearchQuery(event.target.value)}
                placeholder="Search Designs..."
              />
              {searchQuery ? (
                <button
                  type="button"
                  className="inspiration-page__search-clear"
                  onClick={() => setSearchQuery("")}
                  aria-label="Clear search"
                >
                  ×
                </button>
              ) : null}
              <button
                type="button"
                className={`inspiration-page__search-filter${advancedFilterCount > 0 ? " inspiration-page__search-filter--active" : ""}`}
                onClick={toggleFilterMenu}
                aria-label="Open advanced filters"
                aria-expanded={filterMenuOpen}
              >
                <svg viewBox="0 0 24 24">
                  <path d="M3 7h10v2H3V7zm0 8h18v2H3v-2zm14-10h4v2h-4V5zm-6 8h4v2h-4v-2zM9 5h2v6H9V5zm6 8h2v6h-2v-6z" />
                </svg>
                {advancedFilterCount > 0 ? (
                  <span className="inspiration-page__search-filter-badge">
                    {advancedFilterCount}
                  </span>
                ) : null}
              </button>
            </label>

            {filterMenuOpen ? (
              <div className="inspiration-page__filter-menu" role="dialog" aria-label="Advanced filters">
                <div className="inspiration-page__filter-menu-head">
                  <div>
                    <p className="inspiration-page__filter-menu-kicker">Refine designs</p>
                    <h2 className="inspiration-page__filter-menu-title">Filter options</h2>
                  </div>
                  <button
                    type="button"
                    className="inspiration-page__filter-menu-clear"
                    onClick={clearDraftFilters}
                  >
                    Clear All
                  </button>
                </div>

                <div className="inspiration-page__filter-group">
                  <p className="inspiration-page__filter-label">Category</p>
                  <div className="inspiration-page__filter-chip-set">
                    {availableCategoryOptions.map((option) => (
                      <button
                        key={option.id}
                        type="button"
                        className={`inspiration-page__filter-chip${
                          draftCategoryId === option.id ? " inspiration-page__filter-chip--selected" : ""
                        }`}
                        onClick={() => {
                          const isSame = draftCategoryId === option.id;
                          setDraftCategoryId(isSame ? "" : option.id);
                          setDraftSubCategoryId("");
                        }}
                      >
                        {option.label}
                      </button>
                    ))}
                  </div>
                </div>

                <div className="inspiration-page__filter-group">
                  <p className="inspiration-page__filter-label">Sub-category</p>
                  <div className="inspiration-page__filter-chip-set">
                    {availableSubCategoryOptions.length > 0 ? availableSubCategoryOptions.map((option) => (
                      <button
                        key={option.id}
                        type="button"
                        className={`inspiration-page__filter-chip${
                          draftSubCategoryId === option.id ? " inspiration-page__filter-chip--selected" : ""
                        }`}
                        onClick={() =>
                          setDraftSubCategoryId((current) => (current === option.id ? "" : option.id))
                        }
                      >
                        {option.label}
                      </button>
                    )) : (
                      <p className="inspiration-page__filter-empty">No sub-categories available yet.</p>
                    )}
                  </div>
                </div>

                <div className="inspiration-page__filter-group">
                  <p className="inspiration-page__filter-label">Tags</p>
                  <div className="inspiration-page__filter-chip-set">
                    {availableTagOptions.length > 0 ? availableTagOptions.map((option) => (
                      <button
                        key={option.id}
                        type="button"
                        className={`inspiration-page__filter-chip${
                          draftSelectedTags.includes(option.id) ? " inspiration-page__filter-chip--selected" : ""
                        }`}
                        onClick={() => toggleDraftTag(option.id)}
                      >
                        {option.label}
                      </button>
                    )) : (
                      <p className="inspiration-page__filter-empty">No tags available yet.</p>
                    )}
                  </div>
                </div>

                <div className="inspiration-page__filter-menu-actions">
                  <button
                    type="button"
                    className="inspiration-page__filter-apply"
                    onClick={applyDraftFilters}
                  >
                    Apply Filters
                  </button>
                </div>
              </div>
            ) : null}
          </div>

          <div className="inspiration-page__filters" aria-label="Gallery filters">
            <div className="inspiration-page__chip-row">
              {filters.map((filter) => (
                <button
                  key={filter.id}
                  type="button"
                  className={`inspiration-page__chip inspiration-page__chip--tag${
                    activeFilter === filter.id ? " inspiration-page__chip--active-light" : ""
                  }`}
                  onClick={() => setActiveFilter(filter.id)}
                >
                  {filter.label}
                </button>
              ))}
            </div>
          </div>

          {loading ? (
            <div className="inspiration-page__loading" aria-label="Loading inspiration gallery">
              <div className="inspiration-page__spinner" />
            </div>
          ) : (
            <>
              <p className="inspiration-page__status">
                {filteredItems.length} designs
              </p>

              {filteredItems.length === 0 ? (
                <div className="inspiration-page__empty">
                  <div className="inspiration-page__empty-icon">⌕</div>
                  <h2>No designs found</h2>
                  <p>Images matching your search or filter will appear here once available.</p>
                </div>
              ) : (
                <div className="inspiration-page__grid">
                  {filteredItems.map((item) => {
                    const liked = likedIds.includes(item.id);

                    return (
                      <article
                        key={item.id}
                        className={`inspiration-page__card inspiration-page__card--${item.height ?? "medium"}`}
                      >
                        <a
                          href={`/inspiration-gallery/details?id=${encodeURIComponent(item.id)}`}
                          aria-label={`Open ${item.title}`}
                        >
                          <button
                            type="button"
                            className={`inspiration-page__like${liked ? " inspiration-page__like--active" : ""}`}
                            onClick={(event) => {
                              event.preventDefault();
                              toggleLike(item.id);
                            }}
                            aria-label={liked ? "Remove from saved designs" : "Save design"}
                          >
                            {liked ? "♥" : "♡"}
                          </button>

                          <div
                            className="inspiration-page__card-media"
                            style={{
                              backgroundImage: `url(${item.imageUrl})`,
                            }}
                          />
                          <div className="inspiration-page__card-overlay" />
                        </a>
                      </article>
                    );
                  })}
                </div>
              )}
            </>
          )}
        </div>
      </main>
    </div>
  );
}
