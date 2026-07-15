import { useEffect, useMemo, useState } from "react";
import { FOOTER } from "../../data/furnitureDemo";
import {
  fetchInspirationProductDetails,
  getFallbackInspirationGallery,
} from "../../lib/inspirationGalleryApi";
import {
  getBreadcrumbStructuredData,
  getCreativeWorkStructuredData,
  getWebPageStructuredData,
  setSeo,
} from "../../lib/seo";
import { EstimatesNav } from "../estimates/EstimatesNav";

function isLockedFloorPlanImage(imageUrl = "") {
  const value = imageUrl.toString().trim().toLowerCase();
  if (!value) return false;

  return [
    "ground-floor",
    "ground_floor",
    "groundfloor",
    "floor-plan",
    "floor_plan",
    "floorplan",
    "site-plan",
    "site_plan",
  ].some((token) => value.includes(token));
}

const DESCRIPTION_SECTION_RULES = [
  { title: "Material", pattern: /\bmaterials?\b/i },
  { title: "Specification", pattern: /\bspecifications?\b|\bgauge\b|\bsections?\b/i },
  { title: "Features", pattern: /\bfeatures?\b/i },
  { title: "Finish", pattern: /\bfinish(?:es)?\b|\bpaint\b|\bpolish\b|\blaminate\b|\bpowder coating\b|\btexture\b/i },
  { title: "Usage", pattern: /\buseful\b|\bsuitable\b|\bcustomers?\b|\bpractical product option\b/i },
  { title: "Recommendation", pattern: /\brecommend(?:ed|ation|ations)?\b/i },
];

function splitDescriptionSentences(text) {
  return text
    .split(/(?<=[.!?])\s+/)
    .map((sentence) => sentence.trim())
    .filter(Boolean);
}

function getDescriptionSectionTitle(sentence, index) {
  if (index === 0) return "Description";
  return DESCRIPTION_SECTION_RULES.find((rule) => rule.pattern.test(sentence))?.title || "Description";
}

function buildDescriptionSections(text) {
  const sentences = splitDescriptionSentences(text);
  if (!sentences.length) return [];

  return sentences.reduce((sections, sentence, index) => {
    const title = getDescriptionSectionTitle(sentence, index);
    const existing = sections.find((section) => section.title === title);
    if (existing) {
      existing.body = `${existing.body} ${sentence}`;
      return sections;
    }
    sections.push({ title, body: sentence });
    return sections;
  }, []);
}

function FormattedDescription({ text }) {
  const sections = buildDescriptionSections(text);
  if (!sections.length) return null;

  return (
    <div className="inspiration-detail__description">
      {sections.map((section, index) => (
        <section key={`${section.title}-${index}`} className="inspiration-detail__description-section">
          <h2 className="inspiration-detail__description-heading">{section.title}</h2>
          <p>{section.body}</p>
        </section>
      ))}
    </div>
  );
}

export function InspirationProductDetailsPage() {
  const [item, setItem] = useState(null);
  const [product, setProduct] = useState(null);
  const [loading, setLoading] = useState(true);
  const [activeImageIndex, setActiveImageIndex] = useState(0);
  const [expanded, setExpanded] = useState(false);
  const url = useMemo(() => new URL(window.location.href), []);
  const itemId = url.searchParams.get("id") ?? "";

  useEffect(() => {
    window.scrollTo(0, 0);
  }, [itemId]);

  useEffect(() => {
    let cancelled = false;

    const load = async () => {
      try {
        const result = await fetchInspirationProductDetails(itemId);
        if (cancelled) return;
        setItem(result.item);
        setProduct(result.product);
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
    setActiveImageIndex(0);
  }, [itemId]);

  const fallbackItem = getFallbackInspirationGallery().find((entry) => entry.id === itemId) ?? null;
  const displayItem = item ?? fallbackItem;
  const images = useMemo(() => {
    if (product?.imageUrls?.length > 0) return product.imageUrls;
    if (displayItem?.galleryImageUrls?.length > 0) return displayItem.galleryImageUrls;
    if (displayItem?.imageUrl) return [displayItem.imageUrl];
    return [];
  }, [displayItem, product]);
  const activeImageUrl = images[activeImageIndex] ?? "";
  const activeImageLocked = isLockedFloorPlanImage(activeImageUrl);
  const activeMarkupUrl =
    product?.markupImageUrlsByImage?.[activeImageUrl] ??
    displayItem?.markupImageUrlsByImage?.[activeImageUrl] ??
    "";
  const detailTags = useMemo(
    () => [...new Set([
      displayItem?.categoryLabel,
      displayItem?.primaryTag,
      ...(displayItem?.tags ?? []),
      ...(product?.tags ?? []),
    ].filter(Boolean))],
    [displayItem, product],
  );
  const detailDescription =
    product?.description ||
    displayItem?.description ||
    "Thoughtfully selected inspiration for your next project.";
  const shouldCollapse = detailDescription.length > 220;
  const shownDescription =
    expanded || !shouldCollapse
      ? detailDescription
      : `${detailDescription.slice(0, 220).trim()}...`;

  useEffect(() => {
    const title = displayItem?.title
      ? `${displayItem.title} | Inspiration Design | Get Estimates`
      : "Inspiration Design Details | Get Estimates";
    const description = detailDescription.slice(0, 155);
    const path = `/inspiration-gallery/details/${itemId ? `?id=${encodeURIComponent(itemId)}` : ""}`;
    const image = images[0] || "/home-space-designer.jpg";

    setSeo({
      title,
      description,
      path,
      image,
      type: "article",
      robots: displayItem ? "index,follow" : "noindex,follow",
      keywords: detailTags,
      structuredData: [
        getBreadcrumbStructuredData([
          { name: "Home", path: "/" },
          { name: "Inspiration Gallery", path: "/inspiration-gallery/" },
          { name: displayItem?.title || "Design Details", path },
        ]),
        ...(displayItem
          ? [
              getWebPageStructuredData({
                title,
                description,
                path,
                image,
                type: "ItemPage",
              }),
              getCreativeWorkStructuredData({
                title: displayItem.title,
                description: detailDescription,
                image,
                path,
                keywords: detailTags,
              }),
            ]
          : []),
      ],
    });
  }, [detailDescription, detailTags, displayItem, images, itemId]);

  const goBackToGallery = () => {
    window.history.pushState({}, "", "/inspiration-gallery/");
    window.dispatchEvent(new PopStateEvent("popstate"));
    window.scrollTo(0, 0);
  };

  const preventMediaActions = (event) => {
    event.preventDefault();
  };

  return (
    <div className="estimates-page inspiration-detail">
      <EstimatesNav currentPath="/inspiration-gallery/details" />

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
          <section className="inspiration-detail__main">
            <div className="inspiration-detail__main-inner">
              <div className="inspiration-detail__gallery-toolbar-row">
                <div className="inspiration-detail__gallery-toolbar">
                  <button
                    type="button"
                    className="inspiration-detail__gallery-back"
                    aria-label="Back to inspiration gallery"
                    onClick={goBackToGallery}
                  >
                    <span aria-hidden="true">←</span>
                    Back to gallery
                  </button>
                </div>
              </div>

              <div className="inspiration-detail__gallery-column">
                <div className="inspiration-detail__hero-frame">
                  {images.length > 0 ? (
                    <>
                      <div className="inspiration-detail__hero-stage">
                        <img
                          src={activeImageUrl}
                          alt={displayItem.title}
                          className={`inspiration-detail__hero-image${
                            activeImageLocked ? " inspiration-detail__hero-image--locked" : ""
                          }`}
                          draggable="false"
                          onContextMenu={preventMediaActions}
                          onDragStart={preventMediaActions}
                        />
                        {activeMarkupUrl && !activeImageLocked ? (
                          <img
                            src={activeMarkupUrl}
                            alt=""
                            className="inspiration-detail__hero-markup"
                            draggable="false"
                            onContextMenu={preventMediaActions}
                            onDragStart={preventMediaActions}
                            aria-hidden="true"
                          />
                        ) : null}
                        {activeImageLocked ? (
                          <div className="inspiration-detail__hero-lock" aria-hidden="true">
                            <div className="inspiration-detail__hero-lock-badge">
                              <span className="inspiration-detail__hero-lock-icon">🔒</span>
                              <span>Floor plan locked</span>
                            </div>
                          </div>
                        ) : null}
                        <div className="inspiration-detail__hero-watermark" aria-hidden="true">
                          <img src="/favicon-180.png" alt="" />
                        </div>
                      </div>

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
                  <div className="inspiration-detail__thumbs" aria-label="Product image thumbnails">
                    {images.map((image, index) => {
                      const thumbLocked = isLockedFloorPlanImage(image);
                      return (
                        <button
                          key={`${image}-${index}`}
                          type="button"
                          className={`inspiration-detail__thumb${
                            index === activeImageIndex ? " inspiration-detail__thumb--active" : ""
                          }${thumbLocked ? " inspiration-detail__thumb--locked" : ""}`}
                          onClick={() => setActiveImageIndex(index)}
                          aria-label={`Show image ${index + 1}`}
                        >
                          <img
                            src={image}
                            alt=""
                            draggable="false"
                            onContextMenu={preventMediaActions}
                            onDragStart={preventMediaActions}
                          />
                          {thumbLocked ? (
                            <div className="inspiration-detail__thumb-lock" aria-hidden="true">
                              <span>🔒</span>
                            </div>
                          ) : null}
                        </button>
                      );
                    })}
                  </div>
                ) : null}
              </div>

              <aside className="inspiration-detail__content-column">
                <div className="inspiration-detail__card">
                  <div className="inspiration-detail__head">
                    <div className="inspiration-detail__title-wrap">
                      <p className="inspiration-detail__eyebrow">Product details</p>
                      <h1 className="inspiration-detail__title">{displayItem.title}</h1>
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

                  <FormattedDescription text={shownDescription} />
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
              </aside>
            </div>
          </section>

          <footer className="est-furn-footer inspiration-page__footer" id="footer">
            <div className="est-furn-footer__inner">
              <div className="est-furn-footer__brand">
                <div className="est-furn-footer__logo">
                  <img src="/estimates-logo-white-text-transparent.png?v=1" alt="Get Estimates" className="est-furn-footer__logo-img" />
                </div>
                <p className="est-furn-footer__tagline">
                  {FOOTER.tagline}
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
