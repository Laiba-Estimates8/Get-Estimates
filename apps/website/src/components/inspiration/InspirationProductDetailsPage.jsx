import { useEffect, useMemo, useState } from "react";
import { FOOTER, FOOTER_LINKS } from "../../data/furnitureDemo";
import { fetchInspirationProductDetails } from "../../lib/inspirationGalleryApi";
import {
  getBreadcrumbStructuredData,
  getCreativeWorkStructuredData,
  getWebPageStructuredData,
  setSeo,
} from "../../lib/seo";
import { EstimatesNav } from "../estimates/EstimatesNav";
import { FooterLinkList } from "../furniture/FooterLinkList";
import {
  buildInspirationDetailPath,
  getInspirationDetailId,
} from "../../lib/inspirationRoutes";
import {
  buildInspirationDetailSeoDescription,
  buildInspirationDetailSeoTitle,
  isIndexableInspirationDescription,
} from "../../lib/seoText";
import { getInspirationDescriptionOverride } from "../../data/inspirationSeoOverrides";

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

const ALLOWED_DESCRIPTION_TAGS = new Set([
  "H1",
  "H2",
  "H3",
  "H4",
  "H5",
  "H6",
  "P",
  "BR",
  "STRONG",
  "B",
  "EM",
  "I",
  "U",
  "UL",
  "OL",
  "LI",
  "SPAN",
]);

const DESCRIPTION_SECTION_LABELS = new Set([
  "description",
  "recommendation",
  "feature",
  "features",
  "material specification",
  "materials specification",
  "material",
  "materials",
  "finish",
  "finishes",
  "specification",
  "specifications",
  "dimension",
  "dimensions",
  "application",
  "applications",
  "benefit",
  "benefits",
]);

function repairLegacyDescriptionMarkup(html) {
  return String(html ?? "")
    .replace(
      /&lt;(\/?)(h|h[1-6]|p|br|strong|b|em|i|u|ul|ol|li)(?:\s*\/?)&gt;/gi,
      (_, closing, tag) => {
        const normalizedTag = tag.toLowerCase() === "h" ? "h4" : tag.toLowerCase();
        return `<${closing}${normalizedTag}>`;
      },
    )
    .replace(/<\/?h>/gi, (tag) => (tag.startsWith("</") ? "</h4>" : "<h4>"));
}

function normalizedSectionLabel(value) {
  return String(value ?? "")
    .trim()
    .replace(/^#{1,6}\s*/, "")
    .replace(/^(?:\*\*|__)([\s\S]*?)(?:\*\*|__)$/, "$1")
    .replace(/:$/, "")
    .trim()
    .toLowerCase();
}

function promoteMarkdownEmphasis(doc) {
  const textNodes = [];
  const collectTextNodes = (node) => {
    [...node.childNodes].forEach((child) => {
      if (child.nodeType === 3) textNodes.push(child);
      else collectTextNodes(child);
    });
  };
  collectTextNodes(doc.body);

  textNodes.forEach((textNode) => {
    const value = textNode.nodeValue || "";
    const pattern = /(\*\*|__)(.+?)\1/g;
    if (!pattern.test(value)) return;
    pattern.lastIndex = 0;
    const replacement = doc.createDocumentFragment();
    let cursor = 0;
    let match;
    while ((match = pattern.exec(value)) !== null) {
      if (match.index > cursor) replacement.appendChild(doc.createTextNode(value.slice(cursor, match.index)));
      const strong = doc.createElement("strong");
      strong.textContent = match[2];
      replacement.appendChild(strong);
      cursor = pattern.lastIndex;
    }
    if (cursor < value.length) replacement.appendChild(doc.createTextNode(value.slice(cursor)));
    textNode.replaceWith(replacement);
  });
}

function isHeadingLine(line) {
  const meaningful = line.filter((node) => node.nodeType !== 3 || Boolean(node.textContent.trim()));
  if (meaningful.length !== 1) return false;
  const node = meaningful[0];
  const label = normalizedSectionLabel(node.textContent);
  return DESCRIPTION_SECTION_LABELS.has(label) ||
    ((node.nodeName === "STRONG" || node.nodeName === "B") && node.textContent.trim().length <= 80);
}

function appendLegacyContentLine(doc, fragment, state, line) {
  const text = line.map((node) => node.textContent).join("").trim();
  if (!text) {
    state.paragraph = null;
    state.list = null;
    return;
  }

  if (/^[-•]\s+/.test(text)) {
    state.paragraph = null;
    if (!state.list) {
      state.list = doc.createElement("ul");
      fragment.appendChild(state.list);
    }
    const item = doc.createElement("li");
    item.textContent = text.replace(/^[-•]\s+/, "");
    state.list.appendChild(item);
    return;
  }

  state.list = null;
  if (!state.paragraph) {
    state.paragraph = doc.createElement("p");
    fragment.appendChild(state.paragraph);
  } else {
    state.paragraph.appendChild(doc.createElement("br"));
  }
  line.forEach((node) => state.paragraph.appendChild(node));
}

function promoteLegacyParagraphStructure(doc, paragraph) {
  const lines = [[]];
  [...paragraph.childNodes].forEach((node) => {
    if (node.nodeName === "BR") lines.push([]);
    else lines[lines.length - 1].push(node);
  });
  if (!lines.some((line) => isHeadingLine(line) || /^[-•]\s+/.test(line.map((node) => node.textContent).join("").trim()))) {
    return;
  }

  const fragment = doc.createDocumentFragment();
  const state = { paragraph: null, list: null };
  lines.forEach((line) => {
    if (isHeadingLine(line)) {
      state.paragraph = null;
      state.list = null;
      const heading = doc.createElement("h4");
      heading.textContent = line.map((node) => node.textContent).join("").trim().replace(/:$/, "");
      fragment.appendChild(heading);
      return;
    }
    appendLegacyContentLine(doc, fragment, state, line);
  });
  paragraph.replaceWith(fragment);
}

function sanitizeDescriptionHtml(html) {
  if (typeof html !== "string" || !html.trim()) return "";
  const parser = new DOMParser();
  const doc = parser.parseFromString(repairLegacyDescriptionMarkup(html), "text/html");
  doc.body.querySelectorAll("*").forEach((node) => {
    if (!ALLOWED_DESCRIPTION_TAGS.has(node.tagName)) {
      node.replaceWith(...node.childNodes);
      return;
    }
    [...node.attributes].forEach((attr) => node.removeAttribute(attr.name));
  });
  promoteMarkdownEmphasis(doc);
  doc.body.querySelectorAll("p").forEach((paragraph) => promoteLegacyParagraphStructure(doc, paragraph));
  return doc.body.innerHTML.trim();
}

function FormattedDescription({ text, html }) {
  const safeHtml = sanitizeDescriptionHtml(html);
  if (safeHtml) {
    return (
      <div
        className="inspiration-detail__description inspiration-detail__description--html"
        dangerouslySetInnerHTML={{ __html: safeHtml }}
      />
    );
  }

  if (!text?.trim()) return null;

  return (
    <div className="inspiration-detail__description">
      <p>{text}</p>
    </div>
  );
}

export function InspirationProductDetailsPage() {
  const [item, setItem] = useState(null);
  const [product, setProduct] = useState(null);
  const [loading, setLoading] = useState(true);
  const [loadError, setLoadError] = useState("");
  const [activeImageIndex, setActiveImageIndex] = useState(0);
  const [expanded, setExpanded] = useState(false);
  const [isPreviewOpen, setPreviewOpen] = useState(false);
  const url = useMemo(() => new URL(window.location.href), []);
  const itemId = getInspirationDetailId(url.pathname, url.search);
  const previewRequested = url.searchParams.get("preview") === "1";

  useEffect(() => {
    const legacyItemId = url.searchParams.get("id")?.trim() ?? "";
    if (!legacyItemId || url.pathname !== "/inspiration-gallery/details/") return;

    const previewQuery = previewRequested ? "?preview=1" : "";
    window.history.replaceState(
      {},
      "",
      `${buildInspirationDetailPath(legacyItemId)}${previewQuery}`,
    );
  }, [previewRequested, url]);

  useEffect(() => {
    window.scrollTo(0, 0);
  }, [itemId]);

  useEffect(() => {
    let cancelled = false;

    const load = async () => {
      setLoading(true);
      setLoadError("");
      try {
        const result = await fetchInspirationProductDetails(itemId);
        if (cancelled) return;
        setItem(result.item);
        setProduct(result.product);
        if (!result.item) setLoadError("This inspiration design could not be loaded.");
      } catch (error) {
        if (cancelled) return;
        setItem(null);
        setProduct(null);
        setLoadError("We could not load this inspiration design. Please try again.");
        console.error("Failed to load inspiration product details", error);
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

  useEffect(() => {
    setPreviewOpen(false);
  }, [itemId]);

  const displayItem = item;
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

  useEffect(() => {
    if (previewRequested && images.length > 0) {
      setPreviewOpen(true);
    }
  }, [images.length, previewRequested]);
  const detailTags = useMemo(
    () => [...new Set([
      ...(displayItem?.tags ?? []),
      ...(product?.tags ?? []),
    ].filter(Boolean))],
    [displayItem, product],
  );
  const originalDetailDescription =
    product?.descriptionText ||
    product?.description ||
    displayItem?.descriptionText ||
    displayItem?.description ||
    "Thoughtfully selected inspiration for your next project.";
  const detailDescription = isIndexableInspirationDescription(originalDetailDescription)
    ? originalDetailDescription
    : getInspirationDescriptionOverride(itemId) || originalDetailDescription;
  const detailDescriptionHtml =
    product?.descriptionHtml ||
    displayItem?.descriptionHtml ||
    "";
  const hasDescriptionHtml = Boolean(detailDescriptionHtml.trim());
  const shouldCollapse = !hasDescriptionHtml && detailDescription.length > 220;
  const shownDescription =
    expanded || !shouldCollapse
      ? detailDescription
      : `${detailDescription.slice(0, 220).trim()}...`;

  useEffect(() => {
    const title = displayItem?.title
      ? buildInspirationDetailSeoTitle(displayItem.title, itemId)
      : "Inspiration Design Details | Get Estimates";
    const description = buildInspirationDetailSeoDescription(
      detailDescription,
      displayItem?.title,
      itemId,
    );
    const path = buildInspirationDetailPath(itemId);
    const image = images[0] || "";

    setSeo({
      title,
      description,
      path,
      image,
      type: "article",
      robots: displayItem && isIndexableInspirationDescription(detailDescription)
        ? "index,follow"
        : "noindex,follow",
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

  const openPreview = () => {
    if (!images.length) return;
    setPreviewOpen(true);
  };

  const closePreview = () => {
    setPreviewOpen(false);
  };

  useEffect(() => {
    if (!isPreviewOpen) return undefined;

    const handleKeyDown = (event) => {
      if (event.key === "Escape") {
        setPreviewOpen(false);
      }
    };

    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    window.addEventListener("keydown", handleKeyDown);
    return () => {
      document.body.style.overflow = previousOverflow;
      window.removeEventListener("keydown", handleKeyDown);
    };
  }, [isPreviewOpen]);

  return (
    <div className="estimates-page inspiration-detail">
      <EstimatesNav currentPath="/inspiration-gallery/details" />

      {loading ? (
        <div className="inspiration-page__loading" aria-live="polite" aria-busy="true">
          <div className="inspiration-page__spinner" aria-hidden="true" />
          <p>Loading design details...</p>
        </div>
      ) : !displayItem ? (
        <div className="inspiration-page__empty">
          <div className="inspiration-page__empty-icon">⌕</div>
          <h2>Design not found</h2>
          <p>{loadError || "This inspiration item could not be loaded."}</p>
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
                      <div
                        className="inspiration-detail__hero-stage"
                        onDoubleClick={openPreview}
                        title="Double click to preview"
                      >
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

              {isPreviewOpen ? (
                <div
                  className="inspiration-detail__preview"
                  role="dialog"
                  aria-modal="true"
                  aria-label={`${displayItem.title} preview`}
                  onClick={closePreview}
                >
                  <div className="inspiration-detail__preview-card" onClick={(event) => event.stopPropagation()}>
                    <button
                      type="button"
                      className="inspiration-detail__preview-close"
                      aria-label="Close preview"
                      onClick={closePreview}
                    >
                      ×
                    </button>
                    <div className="inspiration-detail__preview-stage">
                      <img
                        src={activeImageUrl}
                        alt={displayItem.title}
                        className="inspiration-detail__preview-image"
                        draggable="false"
                        onContextMenu={preventMediaActions}
                        onDragStart={preventMediaActions}
                      />
                      {activeMarkupUrl && !activeImageLocked ? (
                        <img
                          src={activeMarkupUrl}
                          alt=""
                          className="inspiration-detail__preview-markup"
                          draggable="false"
                          onContextMenu={preventMediaActions}
                          onDragStart={preventMediaActions}
                          aria-hidden="true"
                        />
                      ) : null}
                      <div className="inspiration-detail__preview-watermark" aria-hidden="true">
                        <img src="/favicon-180.png" alt="" />
                      </div>
                    </div>
                  </div>
                </div>
              ) : null}

              <aside className="inspiration-detail__content-column">
                <div className="inspiration-detail__card">
                  <div className="inspiration-detail__head">
                    <div className="inspiration-detail__title-wrap">
                      <p className="inspiration-detail__eyebrow">Product details</p>
                      <h1 className="inspiration-detail__title">{displayItem.title}</h1>
                    </div>
                  </div>

                  <div className="inspiration-detail__tags">
                    {detailTags.map((tag, index) => (
                      <span
                        key={tag}
                        className={`inspiration-detail__tag${index === 0 ? " inspiration-detail__tag--primary" : ""}`}
                      >
                        {tag}
                      </span>
                    ))}
                  </div>

                  <FormattedDescription
                    text={shownDescription}
                    html={detailDescriptionHtml}
                  />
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
                  <img src="/get-estimates-logo-white.png?v=1" alt="Get Estimates" className="est-furn-footer__logo-img" />
                </div>
                <p className="est-furn-footer__tagline">
                  {FOOTER.tagline}
                </p>
              </div>
              <div className="est-furn-footer__cols">
                <div className="est-furn-footer__col">
                  <h3 className="est-furn-footer__h">Collections</h3>
                  <FooterLinkList label="Footer collections" links={FOOTER_LINKS.collections} />
                </div>
                <div className="est-furn-footer__col">
                  <h3 className="est-furn-footer__h">Top selling</h3>
                  <FooterLinkList label="Top-selling inspiration" links={FOOTER_LINKS.topSelling} />
                </div>
                <div className="est-furn-footer__col">
                  <h3 className="est-furn-footer__h">Quick links</h3>
                  <FooterLinkList label="Footer quick links" links={FOOTER_LINKS.quickLinks} />
                </div>
                <div className="est-furn-footer__col">
                  <h3 className="est-furn-footer__h">Support</h3>
                  <FooterLinkList label="Footer support" links={FOOTER_LINKS.support} />
                </div>
              </div>
            </div>
          </footer>
        </>
      )}
    </div>
  );
}
