import { useEffect, useMemo, useRef, useState } from "react";
import {
  fetchInspirationGallery,
  getFallbackInspirationGallery,
  subscribeInspirationGallery,
} from "../../lib/inspirationGalleryApi";
import { getGalleryRouteSeo } from "../../data/seoMetadata";
import { getInspirationFilterTags } from "../../data/inspirationFilterTaxonomy";
import {
  canonicalPath,
  getBreadcrumbStructuredData,
  getGalleryCollectionStructuredData,
  getGalleryItemListStructuredData,
  setSeo,
} from "../../lib/seo";
import { EstimatesNav } from "../estimates/EstimatesNav";

const GALLERY_SEARCH_EVENT = "get-estimates:gallery-search";
// Keep the first DOM/image batch small; additional cards are mounted only as the
// sentinel approaches the viewport during scrolling.
const INITIAL_RENDER_COUNT = 12;
const RENDER_BATCH_SIZE = 12;
const CATEGORY_OPTIONS = [
  { id: "doors_gate", label: "Doors & Gates", hidden: true },
  { id: "main_gate", label: "Main Gates" },
  { id: "entrance_door", label: "Entrance Doors" },
  { id: "room_door", label: "Room Doors" },
  { id: "windows", label: "Windows" },
  { id: "railings_and_grills", label: "Railings & Grills", hidden: true },
  { id: "railings", label: "Railings" },
  { id: "safety_grills", label: "Safety Grills" },
  { id: "wardrobe_panels", label: "Wardrobes & Panels", hidden: true },
  { id: "kitchen_wardrobe", label: "Kitchen Cabinets" },
  { id: "clothing_wardrobe", label: "Clothing Wardrobe" },
  { id: "aluminum_panel", label: "Wardrobe Panels" },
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
const CATEGORY_SLUGS = Object.fromEntries(
  CATEGORY_OPTIONS.map((option) => [option.id, option.id.replace(/_/g, "-")]),
);
const CATEGORY_IDS_BY_SLUG = Object.fromEntries(
  Object.entries(CATEGORY_SLUGS).map(([id, slug]) => [slug, id]),
);
const SUBCATEGORY_SLUGS = Object.fromEntries(
  Object.values(CATEGORY_SUBCATEGORY_OPTIONS)
    .flat()
    .map((option) => [option.id, option.id.replace(/_/g, "-")]),
);
const SUBCATEGORY_IDS_BY_SLUG = Object.fromEntries(
  Object.entries(SUBCATEGORY_SLUGS).map(([id, slug]) => [slug, id]),
);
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

function itemMatchesMainCategory(item, selectedCategoryId) {
  if (!selectedCategoryId) return true;
  const categoryId = normalizeFilterKey(item.categoryId);
  const subCategoryId = normalizeFilterKey(item.subCategoryId);
  if (selectedCategoryId === "safety_grills" && ["grill", "grills"].includes(categoryId)) {
    return true;
  }
  if (categoryId === selectedCategoryId) return true;

  const promotedParents = {
    main_gate: ["doors_gate", "main_gate"],
    entrance_door: ["doors_gate", "entrance_door"],
    room_door: ["doors_gate", "room_door"],
    railings: ["railings_and_grills", "railings"],
    safety_grills: ["railings_and_grills", "safety_grills"],
    kitchen_wardrobe: ["wardrobe_panels", "kitchen_wardrobes"],
    clothing_wardrobe: ["wardrobe_panels", "clothing_wardrobes"],
    aluminum_panel: ["wardrobe_panels", "aluminium_panels"],
  };
  const parent = promotedParents[selectedCategoryId];
  if (!parent) return false;
  return categoryId === parent[0] && subCategoryId === parent[1];
}

function buildFilterChips() {
  return ROOM_GALLERY_FILTERS;
}

function resolveGalleryFilterFromPhrase(phrase = "") {
  const normalizedPhrase = normalizeFilterKey(phrase);
  if (!normalizedPhrase) return null;

  const quickFilter = ROOM_GALLERY_FILTERS.find((filter) => {
    if (filter.id === "all") return false;
    const normalizedLabel = normalizeFilterKey(filter.label);
    return normalizedPhrase.includes(filter.id) || normalizedPhrase.includes(normalizedLabel);
  });
  if (quickFilter) {
    return { type: "quick", id: quickFilter.id, label: quickFilter.label };
  }

  const subCategory = Object.entries(CATEGORY_SUBCATEGORY_OPTIONS)
    .flatMap(([categoryId, options]) => options.map((option) => ({ ...option, categoryId })))
    .find((option) => {
      const normalizedLabel = normalizeFilterKey(option.label);
      return normalizedPhrase.includes(option.id) || normalizedPhrase.includes(normalizedLabel);
    });
  if (subCategory) {
    return {
      type: "subcategory",
      categoryId: subCategory.categoryId,
      id: subCategory.id,
      label: subCategory.label,
    };
  }

  const category = CATEGORY_OPTIONS.find((option) => {
    const normalizedLabel = normalizeFilterKey(option.label);
    return normalizedPhrase.includes(option.id) || normalizedPhrase.includes(normalizedLabel);
  });
  if (category) {
    return { type: "category", id: category.id, label: category.label };
  }

  return null;
}

function readGallerySearchQuery() {
  if (typeof window === "undefined") return "";
  return new URLSearchParams(window.location.search).get("q") ?? "";
}

function getCleanGalleryPath(categoryId = "", subCategoryId = "") {
  const categorySlug = CATEGORY_SLUGS[categoryId];
  const subCategorySlug = SUBCATEGORY_SLUGS[subCategoryId];

  if (categorySlug && subCategorySlug) {
    return `/inspiration-gallery/${categorySlug}/${subCategorySlug}/`;
  }

  if (categorySlug) {
    return `/inspiration-gallery/${categorySlug}/`;
  }

  return "/inspiration-gallery/";
}

function readGalleryPathFilters() {
  if (typeof window === "undefined") {
    return { categoryId: "", subCategoryId: "" };
  }

  const segments = window.location.pathname
    .replace(/\/+$/, "")
    .split("/")
    .filter(Boolean);
  if (segments[0] !== "inspiration-gallery") {
    return { categoryId: "", subCategoryId: "" };
  }

  const categoryId = CATEGORY_IDS_BY_SLUG[segments[1]] ?? "";
  const subCategoryId = SUBCATEGORY_IDS_BY_SLUG[segments[2]] ?? "";
  const subCategoryIsValid = (CATEGORY_SUBCATEGORY_OPTIONS[categoryId] ?? [])
    .some((option) => option.id === subCategoryId);

  return {
    categoryId,
    subCategoryId: subCategoryIsValid ? subCategoryId : "",
  };
}

function readGalleryCategoryQuery() {
  if (typeof window === "undefined") return "";
  const pathFilters = readGalleryPathFilters();
  if (pathFilters.categoryId) return pathFilters.categoryId;
  const category = normalizeFilterKey(new URLSearchParams(window.location.search).get("category"));
  return CATEGORY_OPTIONS.some((option) => option.id === category) ? category : "";
}

function readGallerySubCategoryQuery(categoryId = "") {
  if (typeof window === "undefined") return "";
  const pathFilters = readGalleryPathFilters();
  if (pathFilters.subCategoryId) return pathFilters.subCategoryId;
  const subCategory = normalizeFilterKey(new URLSearchParams(window.location.search).get("subcategory"));
  if (!subCategory) return "";

  const options = categoryId
    ? CATEGORY_SUBCATEGORY_OPTIONS[categoryId] ?? []
    : Object.values(CATEGORY_SUBCATEGORY_OPTIONS).flat();

  return options.some((option) => option.id === subCategory) ? subCategory : "";
}

export function InspirationGalleryPage() {
  // Render the bundled gallery immediately while Firestore refreshes in the background.
  // This keeps the first paint useful even on a cold connection.
  const [items, setItems] = useState(() => getFallbackInspirationGallery());
  const [loading, setLoading] = useState(false);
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
  const [searchAssistMessage, setSearchAssistMessage] = useState("");
  const [voiceListening, setVoiceListening] = useState(false);
  const [loadedImageIds, setLoadedImageIds] = useState(() => new Set());
  const [imageRatios, setImageRatios] = useState({});
  const [visibleCount, setVisibleCount] = useState(INITIAL_RENDER_COUNT);
  const [chipScrollState, setChipScrollState] = useState({ canScrollBack: false, canScrollForward: false });
  const loadMoreRef = useRef(null);
  const [locationSignature, setLocationSignature] = useState(() =>
    typeof window === "undefined" ? "" : `${window.location.pathname}${window.location.search}`,
  );
  const filterMenuRef = useRef(null);
  const chipRowRef = useRef(null);
  const chipDragRef = useRef({ active: false, moved: false, startX: 0, scrollLeft: 0 });
  const recognitionRef = useRef(null);
  const detailsOpenTimerRef = useRef(null);
  useEffect(() => {
    window.scrollTo(0, 0);
  }, []);

  useEffect(() => () => {
    recognitionRef.current?.abort?.();
    if (detailsOpenTimerRef.current) window.clearTimeout(detailsOpenTimerRef.current);
  }, []);

  useEffect(() => {
    const selectedCategory = CATEGORY_OPTIONS.find((option) => option.id === filterCategoryId);
    const selectedSubCategory = (CATEGORY_SUBCATEGORY_OPTIONS[filterCategoryId] ?? [])
      .find((option) => option.id === filterSubCategoryId);
    const categoryPath = getCleanGalleryPath(selectedCategory?.id, selectedSubCategory?.id);
    const hasSearchQuery = searchQuery.trim().length > 0;
    const hasLegacyFilterQuery =
      new URLSearchParams(window.location.search).has("category") ||
      new URLSearchParams(window.location.search).has("subcategory");
    const isCleanLandingPath =
      canonicalPath(window.location.pathname) === categoryPath && !hasSearchQuery && !hasLegacyFilterQuery;
    const categorySeo = getGalleryRouteSeo(filterCategoryId, filterSubCategoryId);
    const categoryTitle = categorySeo.title;
    const categoryDescription = categorySeo.description;

    setSeo({
      title: categoryTitle,
      description: categoryDescription,
      path: categoryPath,
      image: categorySeo.image,
      robots: isCleanLandingPath ? "index,follow" : "noindex,follow",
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
  }, [filterCategoryId, filterSubCategoryId, items, locationSignature, searchQuery]);

  useEffect(() => {
    const syncFiltersFromLocation = () => {
      setSearchQuery(readGallerySearchQuery());
      const nextCategory = readGalleryCategoryQuery();
      setFilterCategoryId(nextCategory);
      setFilterSubCategoryId(readGallerySubCategoryQuery(nextCategory));
      setFilterSelectedTags([]);
      setLocationSignature(`${window.location.pathname}${window.location.search}`);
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
    const applyResult = (result) => {
      if (cancelled) return;
      setItems(result.items ?? []);
      setLoading(false);
    };
    const unsubscribe = subscribeInspirationGallery(applyResult);

    const load = async () => {
      try {
        const result = await fetchInspirationGallery();
        applyResult(result);
      } catch {
        if (!cancelled) {
          // Keep the instantly rendered fallback gallery available if the refresh fails.
          setItems((current) => (current.length > 0 ? current : getFallbackInspirationGallery()));
        }
      } finally {
        if (!cancelled) setLoading(false);
      }
    };

    load();
    return () => {
      cancelled = true;
      unsubscribe();
    };
  }, []);

  useEffect(() => {
    if (typeof window === "undefined") return;

    const url = new URL(window.location.href);
    const nextQuery = searchQuery.trim();
    const nextPath = getCleanGalleryPath(filterCategoryId, filterSubCategoryId);

    if (nextQuery) {
      url.searchParams.set("q", nextQuery);
    } else {
      url.searchParams.delete("q");
    }

    url.searchParams.delete("category");
    url.searchParams.delete("subcategory");
    url.pathname = nextPath;

    const nextUrl = `${url.pathname}${url.search}${url.hash}`;
    const currentUrl = `${window.location.pathname}${window.location.search}${window.location.hash}`;

    if (nextUrl !== currentUrl) {
      window.history.replaceState(window.history.state, "", nextUrl);
      setLocationSignature(nextUrl);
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

  useEffect(() => {
    const row = chipRowRef.current;
    if (!row) return undefined;

    const updateChipScrollState = () => {
      const maxScrollLeft = Math.max(0, row.scrollWidth - row.clientWidth);
      setChipScrollState({
        canScrollBack: row.scrollLeft > 2,
        canScrollForward: row.scrollLeft < maxScrollLeft - 2,
      });
    };

    updateChipScrollState();
    row.addEventListener("scroll", updateChipScrollState, { passive: true });
    const resizeObserver = typeof ResizeObserver === "undefined"
      ? null
      : new ResizeObserver(updateChipScrollState);
    resizeObserver?.observe(row);

    return () => {
      row.removeEventListener("scroll", updateChipScrollState);
      resizeObserver?.disconnect();
    };
  }, [filters]);

  const scrollChipRow = (direction) => {
    const row = chipRowRef.current;
    if (!row) return;
    row.scrollBy({ left: direction * Math.max(260, row.clientWidth * 0.7), behavior: "smooth" });
  };

  const handleChipPointerDown = (event) => {
    if (event.pointerType !== "mouse" || event.button !== 0) return;

    const row = chipRowRef.current;
    if (!row) return;

    chipDragRef.current = {
      active: true,
      moved: false,
      startX: event.clientX,
      scrollLeft: row.scrollLeft,
    };
    row.setPointerCapture?.(event.pointerId);
  };

  const handleChipPointerMove = (event) => {
    if (event.pointerType !== "mouse") return;
    const row = chipRowRef.current;
    const drag = chipDragRef.current;
    if (!row || !drag.active) return;

    const distance = event.clientX - drag.startX;
    if (Math.abs(distance) > 5) drag.moved = true;
    row.scrollLeft = drag.scrollLeft - distance;
  };

  const handleChipPointerEnd = (event) => {
    const row = chipRowRef.current;
    chipDragRef.current.active = false;
    if (row?.hasPointerCapture?.(event.pointerId)) {
      row.releasePointerCapture(event.pointerId);
    }
    if (chipDragRef.current.moved) {
      window.setTimeout(() => {
        chipDragRef.current.moved = false;
      }, 0);
    }
  };

  const selectQuickFilter = (filterId) => {
    if (chipDragRef.current.moved) {
      chipDragRef.current.moved = false;
      return;
    }
    setActiveFilter(filterId);
  };

  const advancedFilterCount =
    (filterCategoryId ? 1 : 0) +
    (filterSubCategoryId ? 1 : 0) +
    filterSelectedTags.length;

  const availableCategoryOptions = useMemo(
    () => CATEGORY_OPTIONS.filter((option) => !option.hidden),
    [],
  );

  const availableSubCategoryOptions = useMemo(() => {
    if (draftCategoryId === "space_designer" || draftCategoryId === "ceilings") {
      return CATEGORY_SUBCATEGORY_OPTIONS[draftCategoryId] ?? [];
    }
    return [];
  }, [draftCategoryId]);

  const availableTagOptions = useMemo(() => {
    return getInspirationFilterTags(draftCategoryId, draftSubCategoryId);
  }, [draftCategoryId, draftSubCategoryId]);

  const filteredItems = useMemo(() => {
    const query = searchQuery.trim().toLowerCase();

    return items.filter((item) => {
      const quickFilterMatches =
        activeFilter === "all" ||
        [
          item.categoryId,
          item.categoryLabel,
          item.subCategoryId,
          item.subCategoryLabel,
          ...(item.tags ?? []),
          ...(item.allTags ?? []),
        ]
          .map(normalizeFilterKey)
          .some((value) => value === activeFilter);

      const matchesCategory = itemMatchesMainCategory(item, filterCategoryId);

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

  const visibleItems = useMemo(
    () => filteredItems.slice(0, visibleCount),
    [filteredItems, visibleCount],
  );

  useEffect(() => {
    setVisibleCount(INITIAL_RENDER_COUNT);
  }, [activeFilter, filterCategoryId, filterSelectedTags, filterSubCategoryId, searchQuery]);

  useEffect(() => {
    const target = loadMoreRef.current;
    if (!target || visibleCount >= filteredItems.length || typeof IntersectionObserver === "undefined") return undefined;
    const observer = new IntersectionObserver(
      (entries) => {
        if (entries.some((entry) => entry.isIntersecting)) {
          setVisibleCount((count) => Math.min(filteredItems.length, count + RENDER_BATCH_SIZE));
        }
      },
      { rootMargin: "800px 0px" },
    );
    observer.observe(target);
    return () => observer.disconnect();
  }, [filteredItems.length, visibleCount]);

  const hasAppliedFilters =
    activeFilter !== "all" || Boolean(searchQuery.trim()) || advancedFilterCount > 0;
  const selectedCategoryLabel = CATEGORY_OPTIONS.find((option) => option.id === filterCategoryId)?.label ?? "";
  const selectedSubCategoryLabel = (CATEGORY_SUBCATEGORY_OPTIONS[filterCategoryId] ?? [])
    .find((option) => option.id === filterSubCategoryId)?.label ?? "";
  const galleryHeading = selectedSubCategoryLabel
    ? `${selectedSubCategoryLabel} Designs & Project Estimates`
    : selectedCategoryLabel
      ? `${selectedCategoryLabel} Designs & Project Estimates`
      : "Home Design Inspiration & Project Estimates";
  const galleryIntroText = selectedSubCategoryLabel
    ? `Browse ${selectedSubCategoryLabel.toLowerCase()} ideas, compare real project looks, and open designs for estimate-ready details.`
    : selectedCategoryLabel
      ? `Browse ${selectedCategoryLabel.toLowerCase()} ideas, compare styles, and open designs for estimate-ready details.`
      : "Browse by room type, search ideas faster, and save the designs you want to revisit.";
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
    setSearchAssistMessage("");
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

  const openDetails = (itemId, openPreview = false) => {
    const previewQuery = openPreview ? "&preview=1" : "";
    const nextHref = `/inspiration-gallery/details/?id=${encodeURIComponent(itemId)}${previewQuery}`;
    window.history.pushState({}, "", nextHref);
    window.dispatchEvent(new PopStateEvent("popstate"));
    window.scrollTo(0, 0);
  };

  const scheduleOpenDetails = (itemId) => {
    if (detailsOpenTimerRef.current) window.clearTimeout(detailsOpenTimerRef.current);
    detailsOpenTimerRef.current = window.setTimeout(() => {
      detailsOpenTimerRef.current = null;
      openDetails(itemId);
    }, 260);
  };

  const openDetailsPreview = (event, itemId) => {
    event.preventDefault();
    event.stopPropagation();
    if (detailsOpenTimerRef.current) window.clearTimeout(detailsOpenTimerRef.current);
    detailsOpenTimerRef.current = null;
    openDetails(itemId, true);
  };

  const markGalleryImageLoaded = (itemId, event) => {
    const { naturalWidth, naturalHeight } = event.currentTarget;
    if (naturalWidth > 0 && naturalHeight > 0) {
      setImageRatios((current) => ({
        ...current,
        [itemId]: `${naturalWidth} / ${naturalHeight}`,
      }));
    }

    setLoadedImageIds((current) => {
      if (current.has(itemId)) return current;
      const next = new Set(current);
      next.add(itemId);
      return next;
    });
  };

  const startVoiceSearch = () => {
    const SpeechRecognition = window.SpeechRecognition || window.webkitSpeechRecognition;
    if (!SpeechRecognition) {
      setSearchAssistMessage("Voice search is not supported in this browser.");
      return;
    }

    recognitionRef.current?.abort?.();
    const recognition = new SpeechRecognition();
    recognitionRef.current = recognition;
    recognition.lang = "en-US";
    recognition.interimResults = false;
    recognition.maxAlternatives = 1;

    recognition.onstart = () => {
      setVoiceListening(true);
      setSearchAssistMessage("Listening for a design search...");
    };
    recognition.onresult = (event) => {
      const transcript = event.results?.[0]?.[0]?.transcript?.trim() ?? "";
      if (!transcript) return;
      const matchedFilter = resolveGalleryFilterFromPhrase(transcript);
      if (matchedFilter?.type === "quick") {
        setActiveFilter(matchedFilter.id);
        setSearchQuery("");
        setFilterCategoryId("");
        setFilterSubCategoryId("");
        setSearchAssistMessage(`Voice filter applied: ${matchedFilter.label}`);
        return;
      }
      if (matchedFilter?.type === "subcategory") {
        setActiveFilter("all");
        setSearchQuery("");
        setFilterCategoryId(matchedFilter.categoryId);
        setFilterSubCategoryId(matchedFilter.id);
        setSearchAssistMessage(`Voice filter applied: ${matchedFilter.label}`);
        return;
      }
      if (matchedFilter?.type === "category") {
        setActiveFilter("all");
        setSearchQuery("");
        setFilterCategoryId(matchedFilter.id);
        setFilterSubCategoryId("");
        setSearchAssistMessage(`Voice filter applied: ${matchedFilter.label}`);
        return;
      }

      setActiveFilter("all");
      setFilterCategoryId("");
      setFilterSubCategoryId("");
      setSearchQuery(transcript);
      setSearchAssistMessage(`Voice search applied: ${transcript}`);
    };
    recognition.onerror = () => {
      setSearchAssistMessage("Voice search could not hear a clear phrase.");
    };
    recognition.onend = () => {
      setVoiceListening(false);
    };

    recognition.start();
  };

  return (
    <div className="estimates-page inspiration-page">
      <EstimatesNav currentPath="/inspiration-gallery" />

      <main className="inspiration-page__main">
        <div className="inspiration-page__shell">
          <div className="inspiration-page__intro">
            <div className="inspiration-page__intro-copy">
              <p className="inspiration-page__intro-kicker">Curated inspiration</p>
              <h1 className="inspiration-page__intro-title">{galleryHeading}</h1>
              <p className="inspiration-page__intro-text">
                {galleryIntroText}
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
                className={`inspiration-page__search-action${voiceListening ? " inspiration-page__search-action--active" : ""}`}
                onClick={startVoiceSearch}
                aria-label="Search by voice"
                title="Search by voice"
              >
                <svg viewBox="0 0 24 24" aria-hidden="true">
                  <path d="M12 14a3 3 0 0 0 3-3V6a3 3 0 0 0-6 0v5a3 3 0 0 0 3 3zm5-3a5 5 0 0 1-10 0H5a7 7 0 0 0 6 6.92V21h2v-3.08A7 7 0 0 0 19 11h-2z" />
                </svg>
              </button>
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
            {searchAssistMessage ? (
              <p className="inspiration-page__search-assist" aria-live="polite">
                {searchAssistMessage}
              </p>
            ) : null}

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
                  <p className="inspiration-page__filter-label">Main Category</p>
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
                          setDraftSelectedTags([]);
                        }}
                      >
                        {option.label}
                      </button>
                    ))}
                  </div>
                </div>

                {availableSubCategoryOptions.length > 0 ? (
                  <div className="inspiration-page__filter-group">
                    <p className="inspiration-page__filter-label">Subcategory</p>
                    <div className="inspiration-page__filter-chip-set">
                      {availableSubCategoryOptions.map((option) => (
                      <button
                        key={option.id}
                        type="button"
                        className={`inspiration-page__filter-chip${
                          draftSubCategoryId === option.id ? " inspiration-page__filter-chip--selected" : ""
                        }`}
                        onClick={() => {
                          setDraftSubCategoryId((current) => (current === option.id ? "" : option.id));
                          setDraftSelectedTags([]);
                        }}
                      >
                        {option.label}
                      </button>
                      ))}
                    </div>
                  </div>
                ) : null}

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

          <div
            className={`inspiration-page__filters${
              chipScrollState.canScrollBack ? " inspiration-page__filters--can-scroll-back" : ""
            }${
              chipScrollState.canScrollForward ? " inspiration-page__filters--can-scroll-forward" : ""
            }`}
            aria-label="Gallery filters"
          >
            <button
              type="button"
              className="inspiration-page__chip-scroll inspiration-page__chip-scroll--back"
              aria-label="Show previous gallery filters"
              onClick={() => scrollChipRow(-1)}
              disabled={!chipScrollState.canScrollBack}
            >
              <span aria-hidden="true">‹</span>
            </button>
            <div
              className="inspiration-page__chip-row"
              ref={chipRowRef}
              onPointerDown={handleChipPointerDown}
              onPointerMove={handleChipPointerMove}
              onPointerUp={handleChipPointerEnd}
              onPointerCancel={handleChipPointerEnd}
            >
              {filters.map((filter) => (
                <button
                  key={filter.id}
                  type="button"
                  className={`inspiration-page__chip inspiration-page__chip--tag${
                    activeFilter === filter.id ? " inspiration-page__chip--active-light" : ""
                  }`}
                  onClick={() => selectQuickFilter(filter.id)}
                >
                  {filter.label}
                </button>
              ))}
            </div>
            <button
              type="button"
              className="inspiration-page__chip-scroll inspiration-page__chip-scroll--forward"
              aria-label="Show more gallery filters"
              onClick={() => scrollChipRow(1)}
              disabled={!chipScrollState.canScrollForward}
            >
              <span aria-hidden="true">›</span>
            </button>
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
                  {visibleItems.map((item, index) => {
                    const imageKey = item.documentId ?? item.id;
                    const imageLoaded = loadedImageIds.has(imageKey);
                    return (
                      <article
                        key={item.id}
                        className={`inspiration-page__card${imageLoaded ? " inspiration-page__card--loaded" : " inspiration-page__card--loading"}`}
                        style={imageRatios[imageKey] ? { "--inspiration-card-ratio": imageRatios[imageKey] } : undefined}
                      >
                        <button
                          type="button"
                          className="inspiration-page__card-hitarea"
                          aria-label={`Open ${item.title}`}
                          onClick={() => scheduleOpenDetails(item.documentId ?? item.id)}
                          onDoubleClick={(event) =>
                            openDetailsPreview(event, item.documentId ?? item.id)
                          }
                          onContextMenu={(event) => event.preventDefault()}
                          onDragStart={(event) => event.preventDefault()}
                        >
                          <img
                            className="inspiration-page__card-media"
                            src={item.imageUrl}
                            alt=""
                            loading={index < 2 ? "eager" : "lazy"}
                            fetchPriority={index < 2 ? "high" : "auto"}
                            decoding="async"
                            draggable="false"
                            onLoad={(event) => markGalleryImageLoaded(imageKey, event)}
                            onError={(event) => {
                              if (item.fallbackImageUrl && event.currentTarget.src !== item.fallbackImageUrl) {
                                event.currentTarget.src = item.fallbackImageUrl;
                              } else {
                                markGalleryImageLoaded(imageKey, event);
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
              {visibleCount < filteredItems.length ? (
                <div
                  ref={loadMoreRef}
                  className="inspiration-page__load-more"
                  style={{ minHeight: "1px" }}
                  aria-hidden="true"
                />
              ) : null}
            </>
          )}
        </div>
      </main>
    </div>
  );
}
