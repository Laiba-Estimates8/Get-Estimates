import { useEffect, useMemo, useState } from "react";
import { FOOTER } from "../../data/furnitureDemo";
import {
  fetchInspirationProductDetails,
  getFallbackInspirationGallery,
} from "../../lib/inspirationGalleryApi";

const LIKED_STORAGE_KEY = "get-estimates-inspiration-likes";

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

export function InspirationProductDetailsPage() {
  const [item, setItem] = useState(null);
  const [product, setProduct] = useState(null);
  const [loading, setLoading] = useState(true);
  const [activeImageIndex, setActiveImageIndex] = useState(0);
  const [likedIds, setLikedIds] = useState(() => readLikedItems());
  const [expanded, setExpanded] = useState(false);
  const [source, setSource] = useState("fallback");

  const url = useMemo(() => new URL(window.location.href), []);
  const itemId = url.searchParams.get("id") ?? "";

  useEffect(() => {
    document.title = "Inspiration Details | Get Estimates";
    window.scrollTo(0, 0);
  }, []);

  useEffect(() => {
    let cancelled = false;

    const load = async () => {
      try {
        const result = await fetchInspirationProductDetails(itemId);
        if (cancelled) return;
        setItem(result.item);
        setProduct(result.product);
        setSource(result.source);
      } finally {
        if (!cancelled) setLoading(false);
      }
    };

    load();
    return () => {
      cancelled = true;
    };
  }, [itemId]);

  useEffect(() => {
    if (typeof window === "undefined") return;
    window.localStorage.setItem(LIKED_STORAGE_KEY, JSON.stringify(likedIds));
  }, [likedIds]);

  const fallbackItem = getFallbackInspirationGallery().find((entry) => entry.id === itemId) ?? null;
  const displayItem = item ?? fallbackItem;
  const images =
    product?.imageUrls?.length > 0
      ? product.imageUrls
      : displayItem?.galleryImageUrls?.length > 0
      ? displayItem.galleryImageUrls
      : displayItem?.imageUrl
      ? [displayItem.imageUrl]
      : [];
  const detailTags = [...new Set([
    displayItem?.categoryLabel,
    displayItem?.primaryTag,
    ...(displayItem?.tags ?? []),
    ...(product?.tags ?? []),
  ].filter(Boolean))];
  const detailDescription =
    product?.description ||
    displayItem?.description ||
    "Thoughtfully selected inspiration for your next project.";
  const shouldCollapse = detailDescription.length > 220;
  const shownDescription =
    expanded || !shouldCollapse
      ? detailDescription
      : `${detailDescription.slice(0, 220).trim()}...`;

  const liked = displayItem ? likedIds.includes(displayItem.id) : false;

  const toggleLike = () => {
    if (!displayItem) return;
    setLikedIds((current) =>
      current.includes(displayItem.id)
        ? current.filter((value) => value !== displayItem.id)
        : [...current, displayItem.id],
    );
  };

  return (
    <div className="estimates-page inspiration-detail">
      {loading && !displayItem ? (
        <div className="inspiration-page__loading" aria-label="Loading product details">
          <div className="inspiration-page__spinner" />
        </div>
      ) : !displayItem ? (
        <div className="inspiration-page__empty">
          <div className="inspiration-page__empty-icon">⌕</div>
          <h2>Design not found</h2>
          <p>This inspiration item could not be loaded.</p>
        </div>
      ) : (
        <>
          <section className="inspiration-detail__hero">
            <div className="inspiration-detail__hero-inner">
              <a href="/inspiration-gallery" className="inspiration-detail__back" aria-label="Back to inspiration gallery">
                <span aria-hidden="true">←</span>
              </a>
              <button
                type="button"
                className={`inspiration-detail__like${liked ? " inspiration-detail__like--active" : ""}`}
                onClick={toggleLike}
                aria-label={liked ? "Remove from saved designs" : "Save design"}
              >
                {liked ? "♥" : "♡"}
              </button>

              <div className="inspiration-detail__hero-frame">
                {images.length > 0 ? (
                  <>
                    <img
                      src={images[activeImageIndex]}
                      alt={displayItem.title}
                      className="inspiration-detail__hero-image"
                    />
                    {images.length > 1 ? (
                      <>
                        <button
                          type="button"
                          className="inspiration-detail__nav inspiration-detail__nav--prev"
                          onClick={() =>
                            setActiveImageIndex((current) =>
                              current === 0 ? images.length - 1 : current - 1,
                            )
                          }
                          aria-label="Previous image"
                        >
                          ‹
                        </button>
                        <button
                          type="button"
                          className="inspiration-detail__nav inspiration-detail__nav--next"
                          onClick={() =>
                            setActiveImageIndex((current) =>
                              current === images.length - 1 ? 0 : current + 1,
                            )
                          }
                          aria-label="Next image"
                        >
                          ›
                        </button>
                      </>
                    ) : null}
                  </>
                ) : null}
              </div>

              {images.length > 1 ? (
                <div className="inspiration-detail__dots" aria-label="Image gallery">
                  {images.map((image, index) => (
                    <button
                      key={`${image}-${index}`}
                      type="button"
                      className={`inspiration-detail__dot${index === activeImageIndex ? " inspiration-detail__dot--active" : ""}`}
                      onClick={() => setActiveImageIndex(index)}
                      aria-label={`Show image ${index + 1}`}
                    />
                  ))}
                </div>
              ) : null}
            </div>
          </section>

          <section className="inspiration-detail__body">
            <div className="inspiration-detail__card">
              <div className="inspiration-detail__head">
                <div className="inspiration-detail__title-wrap">
                  <h1 className="inspiration-detail__title">{displayItem.title}</h1>
                  {source === "firebase" ? (
                    <p className="inspiration-detail__meta">Live product details</p>
                  ) : null}
                </div>
                <div className="inspiration-detail__price-wrap">
                  {(product?.price || product?.materialPricePerSqft) && (
                    <p className="inspiration-detail__price">
                      {product?.price
                        ? `PKR ${Number(product.price).toLocaleString()}`
                        : `PKR ${Number(product.materialPricePerSqft).toLocaleString()}/sq ft`}
                    </p>
                  )}
                </div>
              </div>

              <div className="inspiration-detail__tags">
                {detailTags.slice(0, 6).map((tag, index) => (
                  <span
                    key={tag}
                    className={`inspiration-detail__tag${index === 0 ? " inspiration-detail__tag--primary" : ""}`}
                  >
                    {tag}
                  </span>
                ))}
              </div>

              <p className="inspiration-detail__description">{shownDescription}</p>
              {shouldCollapse ? (
                <button
                  type="button"
                  className="inspiration-detail__readmore"
                  onClick={() => setExpanded((current) => !current)}
                >
                  {expanded ? "Read Less" : "Read More"}
                </button>
              ) : null}
            </div>

            <div className="inspiration-detail__actions">
              <a href="/inspiration-gallery" className="inspiration-detail__btn inspiration-detail__btn--ghost">
                More Designs
              </a>
              <a href="#footer" className="inspiration-detail__btn inspiration-detail__btn--solid">
                Select Design
              </a>
              <button type="button" className="inspiration-detail__btn inspiration-detail__btn--solid inspiration-detail__btn--secondary">
                Apply On Wall
              </button>
            </div>
          </section>

          <footer className="est-furn-footer inspiration-page__footer" id="footer">
            <div className="est-furn-footer__inner">
              <div className="est-furn-footer__brand">
                <div className="est-furn-footer__logo">
                  <img src="/murad-furnihome-logo.png" alt="Murad Furnihome" className="est-furn-footer__logo-img" />
                </div>
                <p className="est-furn-footer__tagline">
                  Elegant furniture, clear estimates, and white-glove delivery for rooms that feel thoughtfully finished.
                </p>
              </div>
              <div className="est-furn-footer__cols">
                <div className="est-furn-footer__col">
                  <h3 className="est-furn-footer__h">Collections</h3>
                  <p className="est-furn-footer__text">{FOOTER.collections}</p>
                </div>
                <div className="est-furn-footer__col">
                  <h3 className="est-furn-footer__h">Top selling</h3>
                  <p className="est-furn-footer__text">{FOOTER.topSelling}</p>
                </div>
                <div className="est-furn-footer__col">
                  <h3 className="est-furn-footer__h">Quick links</h3>
                  <p className="est-furn-footer__text">{FOOTER.quickLinks}</p>
                </div>
                <div className="est-furn-footer__col">
                  <h3 className="est-furn-footer__h">Support</h3>
                  <p className="est-furn-footer__text">{FOOTER.support}</p>
                </div>
              </div>
            </div>
          </footer>
        </>
      )}
    </div>
  );
}
