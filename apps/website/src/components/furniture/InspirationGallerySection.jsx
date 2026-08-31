import { useEffect, useMemo, useState } from "react";
import { INSPIRATION_GALLERY } from "../../data/furnitureDemo";
import { useScrollRevealProgress } from "../../hooks/useScrollRevealProgress";
import { fetchInspirationGallery, subscribeInspirationGallery } from "../../lib/inspirationGalleryApi";
import { buildInspirationDetailPath } from "../../lib/inspirationRoutes";

const PREVIEW_LIMIT = 6;

function mapFallbackPreviewItem(item) {
  return {
    id: item.id,
    documentId: item.id,
    title: item.title,
    description: item.body,
    imageUrl: item.image,
    fallbackImageUrl: "",
    primaryTag: item.tag,
    meta: item.meta,
  };
}

export function InspirationGallerySection() {
  const [outerRef, progress, slideUnit] = useScrollRevealProgress();
  const [liveItems, setLiveItems] = useState([]);
  const [source, setSource] = useState("fallback");
  const tx = (1 - progress) * 120;
  const motionStyle = {
    transform: `translateX(${tx}${slideUnit}) translateY(${(1 - progress) * 20}px) scale(${0.94 + progress * 0.06}) rotate(${(1 - progress) * 0.8}deg)`,
    opacity: 0.2 + progress * 0.8,
  };

  useEffect(() => {
    let cancelled = false;
    const applyResult = (result) => {
      if (cancelled) return;
      setLiveItems(result.items ?? []);
      setSource(result.source ?? "fallback");
    };
    const unsubscribe = subscribeInspirationGallery(applyResult);

    fetchInspirationGallery()
      .then(applyResult)
      .catch(() => {
        if (!cancelled) {
          setLiveItems([]);
          setSource("fallback");
        }
      });

    return () => {
      cancelled = true;
      unsubscribe();
    };
  }, []);

  const previewItems = useMemo(() => {
    const fallbackItems = INSPIRATION_GALLERY.map(mapFallbackPreviewItem);
    const items = liveItems.length > 0 ? liveItems : fallbackItems;
    return items.slice(0, PREVIEW_LIMIT);
  }, [liveItems]);

  return (
    <div ref={outerRef} className="est-inspiration-outer">
      <section
        className="est-inspiration"
        id="inspiration"
        aria-labelledby="est-inspiration-title"
        style={motionStyle}
      >
        <div className="est-inspiration__head">
          <div>
            <p className="est-ways__kicker">Inspiration gallery</p>
            <h2 id="est-inspiration-title" className="est-inspiration__title">
              Live ideas from current gallery media
            </h2>
          </div>
          <p className="est-inspiration__sub">
            Browse {source === "firebase" ? "live" : "curated"} room-first inspiration, save the looks you love,
            and move straight from moodboard to estimate.
          </p>
        </div>

        <div className="est-inspiration__grid">
          {previewItems.map((item, index) => (
            <article
              key={item.id}
              className={`est-inspiration-card est-inspiration-card--${index === 0 ? "hero" : "tile"}`}
            >
              <img
                className="est-inspiration-card__media"
                src={item.imageUrl}
                alt=""
                loading={index < 2 ? "eager" : "lazy"}
                decoding="async"
                draggable="false"
                onError={(event) => {
                  if (item.fallbackImageUrl && event.currentTarget.src !== item.fallbackImageUrl) {
                    event.currentTarget.src = item.fallbackImageUrl;
                  }
                }}
              />
              <div className="est-inspiration-card__shade" aria-hidden="true" />
              <div className="est-inspiration-card__content">
                <div className="est-inspiration-card__topline">
                  <span className="est-inspiration-card__tag">{item.primaryTag}</span>
                  <span className="est-inspiration-card__meta">
                    {source === "firebase" ? "Live" : item.meta}
                  </span>
                </div>
                <h3 className="est-inspiration-card__title">{item.title}</h3>
                <p className="est-inspiration-card__body">
                  {item.description || "Explore this look in the live inspiration gallery."}
                </p>
                <a
                  href={buildInspirationDetailPath(item.documentId ?? item.id)}
                  className="est-inspiration-card__link"
                >
                  View details <span aria-hidden="true">-&gt;</span>
                </a>
              </div>
            </article>
          ))}
        </div>
      </section>
    </div>
  );
}
