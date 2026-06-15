import { useEffect, useMemo, useState } from "react";
import { fetchInspirationGallery } from "../../lib/inspirationGalleryApi";

const LIKED_STORAGE_KEY = "get-estimates-inspiration-likes";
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

export function InspirationGalleryPage() {
  const [items, setItems] = useState([]);
  const [source, setSource] = useState("fallback");
  const [loading, setLoading] = useState(true);
  const [activeFilter, setActiveFilter] = useState("all");
  const [searchQuery, setSearchQuery] = useState("");
  const [likedIds, setLikedIds] = useState(() => readLikedItems());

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

  const filters = useMemo(() => buildFilterChips(items), [items]);

  const filteredItems = useMemo(() => {
    const query = searchQuery.trim().toLowerCase();

    return items.filter((item) => {
      const matchesFilter =
        activeFilter === "all" ||
        [
          item.subCategoryId,
          item.subCategoryLabel,
          ...(item.tags ?? []),
          ...(item.allTags ?? []),
        ]
          .map(normalizeFilterKey)
          .some((value) => value === activeFilter);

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

      return matchesFilter && matchesSearch;
    });
  }, [activeFilter, items, searchQuery]);

  const toggleLike = (itemId) => {
    setLikedIds((current) =>
      current.includes(itemId)
        ? current.filter((value) => value !== itemId)
        : [...current, itemId],
    );
  };

  return (
    <div className="estimates-page inspiration-page">
      <header className="inspiration-page__topbar">
        <div className="inspiration-page__topbar-inner">
          <a href="/" className="inspiration-page__back" aria-label="Back to home">
            <span aria-hidden="true">←</span>
          </a>
          <h1 className="inspiration-page__topbar-title">Inspiration Gallery</h1>
          <div className="inspiration-page__topbar-spacer" />
        </div>
      </header>

      <main className="inspiration-page__main">
        <div className="inspiration-page__shell">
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
            <span className="inspiration-page__search-filter" aria-hidden="true">
              <svg viewBox="0 0 24 24">
                <path d="M3 7h10v2H3V7zm0 8h18v2H3v-2zm14-10h4v2h-4V5zm-6 8h4v2h-4v-2zM9 5h2v6H9V5zm6 8h2v6h-2v-6z" />
              </svg>
            </span>
          </label>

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
