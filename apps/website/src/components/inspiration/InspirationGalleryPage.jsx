import { useEffect, useMemo, useRef, useState } from "react";
import { fetchInspirationGallery } from "../../lib/inspirationGalleryApi";
import {
  getBreadcrumbStructuredData,
  getGalleryCollectionStructuredData,
  getGalleryItemListStructuredData,
  setSeo,
} from "../../lib/seo";
import { EstimatesNav } from "../estimates/EstimatesNav";

const GALLERY_SEARCH_EVENT = "get-estimates:gallery-search";
const CATEGORY_OPTIONS = [
  { id: "doors_gate", label: "Doors & Gates" },
  { id: "windows", label: "Windows" },
  { id: "railings_and_grills", label: "Railings & Grills" },
  { id: "wardrobe_panels", label: "Wardrobes & Panels" },
  { id: "space_designer", label: "Space Designer" },
  { id: "ceilings", label: "Ceilings" },
  { id: "architecture", label: "Architecture" },
  { id: "furnishing", label: "Furnishing" },
  { id: "marble_tiles", label: "Marble & Tiles" },
];
const CATEGORY_SUBCATEGORY_OPTIONS = {
  doors_gate: [
    { id: "main_gate", label: "Main Gate" },
    { id: "room_door", label: "Room Door" },
    { id: "entrance_door", label: "Entrance Door" },
  ],
  railings_and_grills: [
    { id: "railings", label: "Railings" },
    { id: "safety_grills", label: "Safety Grills" },
  ],
  space_designer: [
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
  ],
  ceilings: [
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
  ],
  windows: [],
  architecture: [],
  furnishing: [],
  marble_tiles: [],
  wardrobe_panels: [
    { id: "kitchen_wardrobes", label: "Kitchen Wardrobes" },
    { id: "clothing_wardrobes", label: "Clothing Wardrobes" },
    { id: "aluminium_panels", label: "Aluminium Panels" },
  ],
};
const ROOM_GALLERY_FILTERS = [
  { id: "all", label: "All" },
  { id: "main_gate", label: "Main Gate" },
  { id: "room_door", label: "Room Door" },
  { id: "entrance_door", label: "Entrance Door" },
  { id: "railings", label: "Railings" },
  { id: "safety_grills", label: "Safety Grills" },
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
  { id: "kitchen_wardrobes", label: "Kitchen Wardrobes" },
  { id: "clothing_wardrobes", label: "Clothing Wardrobes" },
  { id: "aluminium_panels", label: "Aluminium Panels" },
];

function normalizeFilterKey(value) {
  return value?.toString().trim().toLowerCase().replace(/[\s-]+/g, "_") ?? "";
}

function buildFilterChips() {
  return ROOM_GALLERY_FILTERS;
}

function readGallerySearchQuery() {
  if (typeof window === "undefined") return "";
  return new URLSearchParams(window.location.search).get("q") ?? "";
}

function readGalleryCategoryQuery() {
  if (typeof window === "undefined") return "";
  const category = normalizeFilterKey(new URLSearchParams(window.location.search).get("category"));
  return CATEGORY_OPTIONS.some((option) => option.id === category) ? category : "";
}

function readGallerySubCategoryQuery(categoryId = "") {
  if (typeof window === "undefined") return "";
  const subCategory = normalizeFilterKey(new URLSearchParams(window.location.search).get("subcategory"));
  if (!subCategory) return "";

  const options = categoryId
    ? CATEGORY_SUBCATEGORY_OPTIONS[categoryId] ?? []
    : Object.values(CATEGORY_SUBCATEGORY_OPTIONS).flat();

  return options.some((option) => option.id === subCategory) ? subCategory : "";
}

export function InspirationGalleryPage() {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);
  const [imageAspectRatios, setImageAspectRatios] = useState({});
  const [activeFilter, setActiveFilter] = useState("all");
  const [searchQuery, setSearchQuery] = useState(() => readGallerySearchQuery());
  const [filterMenuOpen, setFilterMenuOpen] = useState(false);
  const [filterCategoryId, setFilterCategoryId] = useState(() => readGalleryCategoryQuery());
  const [filterSubCategoryId, setFilterSubCategoryId] = useState(() =>
    readGallerySubCategoryQuery(readGalleryCategoryQuery()),
  );
  const [filterSelectedTags, setFilterSelectedTags] = useState([]);
  const [draftCategoryId, setDraftCategoryId] = useState("");
  const [draftSubCategoryId, setDraftSubCategoryId] = useState("");
  const [draftSelectedTags, setDraftSelectedTags] = useState([]);
  const filterMenuRef = useRef(null);
  useEffect(() => {
    window.scrollTo(0, 0);
  }, []);

  useEffect(() => {
    const selectedCategory = CATEGORY_OPTIONS.find((option) => option.id === filterCategoryId);
    const selectedSubCategory = (CATEGORY_SUBCATEGORY_OPTIONS[filterCategoryId] ?? [])
      .find((option) => option.id === filterSubCategoryId);
    const categoryParams = new URLSearchParams();
    if (selectedCategory) categoryParams.set("category", selectedCategory.id);
    if (selectedSubCategory) categoryParams.set("subcategory", selectedSubCategory.id);
    const categoryPath = categoryParams.toString()
      ? `/inspiration-gallery?${categoryParams.toString()}`
      : "/inspiration-gallery";
    const categoryTitle = selectedSubCategory
      ? `${selectedSubCategory.label} Design Inspiration | Get Estimates`
      : selectedCategory
        ? `${selectedCategory.label} Design Inspiration | Get Estimates`
        : "Inspiration Gallery | Live Home Design Ideas | Get Estimates";
    const categoryDescription = selectedSubCategory
      ? `Browse ${selectedSubCategory.label.toLowerCase()} inspiration, real project images, and estimate-ready design references from Get Estimates.`
      : selectedCategory
        ? `Browse ${selectedCategory.label.toLowerCase()} inspiration, project ideas, real images, and estimate-ready design references from Get Estimates.`
        : "Browse live home design inspiration for doors, windows, railings, wardrobes, ceilings, room design, furnishing, and marble or tile projects.";

    setSeo({
      title: categoryTitle,
      description: categoryDescription,
      path: categoryPath,
      image: "/home-space-designer.jpg",
      keywords: [
        "inspiration gallery",
        "home design ideas",
        "furniture inspiration",
        "project estimate ideas",
        ...(selectedCategory ? [selectedCategory.label.toLowerCase()] : CATEGORY_OPTIONS.map((option) => option.label.toLowerCase())),
      ],
      structuredData: [
        getBreadcrumbStructuredData([
          { name: "Home", path: "/" },
          { name: "Inspiration Gallery", path: "/inspiration-gallery" },
          ...(selectedCategory ? [{ name: selectedCategory.label, path: categoryPath }] : []),
          ...(selectedSubCategory ? [{ name: selectedSubCategory.label, path: categoryPath }] : []),
        ]),
        getGalleryCollectionStructuredData({
          title: categoryTitle,
          description: categoryDescription,
          path: categoryPath,
          items,
        }),
        ...(items.length > 0 ? [getGalleryItemListStructuredData(items)] : []),
      ],
    });
  }, [filterCategoryId, filterSubCategoryId, items]);

  useEffect(() => {
    const syncFiltersFromLocation = () => {
      setSearchQuery(readGallerySearchQuery());
      const nextCategory = readGalleryCategoryQuery();
      setFilterCategoryId(nextCategory);
      setFilterSubCategoryId(readGallerySubCategoryQuery(nextCategory));
      setFilterSelectedTags([]);
    };

    window.addEventListener("popstate", syncFiltersFromLocation);
    window.addEventListener(GALLERY_SEARCH_EVENT, syncFiltersFromLocation);
    return () => {
      window.removeEventListener("popstate", syncFiltersFromLocation);
      window.removeEventListener(GALLERY_SEARCH_EVENT, syncFiltersFromLocation);
    };
  }, []);

  useEffect(() => {
    let cancelled = false;

    const load = async () => {
      try {
        const result = await fetchInspirationGallery();
        if (cancelled) return;
        setItems(result.items);
      } catch {
        if (!cancelled) {
          setItems([]);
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

    const url = new URL(window.location.href);
    const nextQuery = searchQuery.trim();

    if (nextQuery) {
      url.searchParams.set("q", nextQuery);
    } else {
      url.searchParams.delete("q");
    }

    if (filterCategoryId) {
      url.searchParams.set("category", filterCategoryId);
    } else {
      url.searchParams.delete("category");
    }

    if (filterSubCategoryId) {
      url.searchParams.set("subcategory", filterSubCategoryId);
    } else {
      url.searchParams.delete("subcategory");
    }

    const nextUrl = `${url.pathname}${url.search}${url.hash}`;
    const currentUrl = `${window.location.pathname}${window.location.search}${window.location.hash}`;

    if (nextUrl !== currentUrl) {
      window.history.replaceState(window.history.state, "", nextUrl);
      window.dispatchEvent(new CustomEvent(GALLERY_SEARCH_EVENT));
    }
  }, [filterCategoryId, filterSubCategoryId, searchQuery]);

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

  const filters = useMemo(() => buildFilterChips(), []);

  const getFallbackAspectRatio = (item) => {
    if (item.height === "tall") return "4 / 5";
    if (item.height === "short") return "4 / 3";
    return "1 / 1";
  };

  const getResolvedAspectRatio = (item) => imageAspectRatios[item.id] ?? getFallbackAspectRatio(item);

  const rememberImageAspectRatio = (itemId, event) => {
    const { naturalWidth, naturalHeight } = event.currentTarget;
    if (!naturalWidth || !naturalHeight) return;

    const normalizedWidth = Math.max(1, Math.round(naturalWidth));
    const normalizedHeight = Math.max(1, Math.round(naturalHeight));
    const nextRatio = `${normalizedWidth} / ${normalizedHeight}`;

    setImageAspectRatios((current) => (
      current[itemId] === nextRatio
        ? current
        : { ...current, [itemId]: nextRatio }
    ));
  };
  const advancedFilterCount =
    (filterCategoryId ? 1 : 0) +
    (filterSubCategoryId ? 1 : 0) +
    filterSelectedTags.length;

  const availableCategoryOptions = useMemo(() => CATEGORY_OPTIONS, []);

  const availableSubCategoryOptions = useMemo(() => {
    if (draftCategoryId) {
      return CATEGORY_SUBCATEGORY_OPTIONS[draftCategoryId] ?? [];
    }

    return Object.values(CATEGORY_SUBCATEGORY_OPTIONS)
      .flat()
      .filter((option, index, collection) => collection.findIndex((entry) => entry.id === option.id) === index);
  }, [draftCategoryId]);

  const availableTagOptions = useMemo(() => {
    const baseTags = ROOM_GALLERY_FILTERS.filter((filter) => filter.id !== "all");

    if (draftCategoryId) {
      const categoryTags = CATEGORY_SUBCATEGORY_OPTIONS[draftCategoryId] ?? [];
      return categoryTags.length > 0 ? categoryTags : baseTags;
    }

    return baseTags;
  }, [draftCategoryId]);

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

  const hasAppliedFilters =
    activeFilter !== "all" || Boolean(searchQuery.trim()) || advancedFilterCount > 0;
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

  const clearAllFilters = () => {
    setActiveFilter("all");
    setSearchQuery("");
    setFilterCategoryId("");
    setFilterSubCategoryId("");
    setFilterSelectedTags([]);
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

  const openDetails = (itemId) => {
    const nextHref = `/inspiration-gallery/details?id=${encodeURIComponent(itemId)}`;
    window.history.pushState({}, "", nextHref);
    window.dispatchEvent(new PopStateEvent("popstate"));
    window.scrollTo(0, 0);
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
            <div className="inspiration-page__skeleton-grid" aria-label="Loading inspiration gallery">
              {Array.from({ length: 12 }).map((_, index) => {
                const size = ["tall", "medium", "short"][index % 3];
                return (
                  <div
                    key={size + index}
                    className={`inspiration-page__skeleton-card inspiration-page__skeleton-card--${size}`}
                  />
                );
              })}
            </div>
          ) : (
            <>
              <p className="inspiration-page__status">
                <span>{filteredItems.length} designs</span>
                {hasAppliedFilters ? (
                  <button type="button" onClick={clearAllFilters}>
                    Clear filters
                  </button>
                ) : null}
              </p>

              {filteredItems.length === 0 ? (
                <div className="inspiration-page__empty">
                  <div className="inspiration-page__empty-icon">⌕</div>
                  <h2>No designs found</h2>
                  <p>Images matching your search or filter will appear here once available.</p>
                </div>
              ) : (
                <div className="inspiration-page__grid">
                  {filteredItems.map((item, index) => {
                    return (
                      <article
                        key={item.id}
                        className="inspiration-page__card"
                        style={{ "--inspiration-card-ratio": getResolvedAspectRatio(item) }}
                      >
                        <button
                          type="button"
                          className="inspiration-page__card-hitarea"
                          aria-label={`Open ${item.title}`}
                          onClick={() => openDetails(item.documentId ?? item.id)}
                          onContextMenu={(event) => event.preventDefault()}
                          onDragStart={(event) => event.preventDefault()}
                        >
                          <img
                            className="inspiration-page__card-media"
                            src={item.imageUrl}
                            alt=""
                            loading={index < 8 ? "eager" : "lazy"}
                            fetchPriority={index < 4 ? "high" : "auto"}
                            decoding="async"
                            draggable="false"
                            onLoad={(event) => rememberImageAspectRatio(item.id, event)}
                            onError={(event) => {
                              if (item.fallbackImageUrl && event.currentTarget.src !== item.fallbackImageUrl) {
                                event.currentTarget.src = item.fallbackImageUrl;
                              }
                            }}
                            onContextMenu={(event) => event.preventDefault()}
                            onDragStart={(event) => event.preventDefault()}
                          />
                          <div className="inspiration-page__card-overlay" />
                          <div className="inspiration-page__card-caption">
                            <span>{item.primaryTag || item.subCategoryLabel || item.categoryLabel || "Design"}</span>
                            <strong>{item.title}</strong>
                          </div>
                        </button>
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
