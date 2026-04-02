import { useEffect, useMemo, useState } from "react";
import { Link } from "react-router-dom";
import heroPng from "../assets/hero.png";
import { getLatestGalleryItems } from "../firebase/services";

export function HomePage() {
  const [items, setItems] = useState([]);
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let cancelled = false;
    async function loadGallery() {
      try {
        const galleryItems = await getLatestGalleryItems(6);
        if (!cancelled) setItems(galleryItems);
      } catch (err) {
        if (!cancelled)
          setError(err instanceof Error ? err.message : "Failed to load gallery");
      } finally {
        if (!cancelled) setLoading(false);
      }
    }
    loadGallery();
    return () => {
      cancelled = true;
    };
  }, []);

  const chips = useMemo(
    () => [
      "Doors & gates",
      "Windows",
      "Wardrobes",
      "Aluminum panels",
      "Safety grills",
      "Fabricator bids",
    ],
    [],
  );

  return (
    <>
      <section className="max-w-[var(--max-w)] mx-auto px-[var(--gutter)] py-10 grid grid-cols-1 lg:grid-cols-2 gap-8 items-start">
        <div className="bg-white border border-[var(--border)] rounded-2xl p-7 shadow-[0_2px_12px_rgba(0,0,0,0.04)]">
          <span className="inline-flex text-xs font-semibold tracking-wide uppercase text-[var(--neutral-2)]">
            Fast quotes • Verified vendors • Clear pricing
          </span>
          <h1 className="text-4xl font-bold tracking-tight text-[var(--neutral-4)] mt-3 mb-3">
            Get better fabrication estimates, faster.
          </h1>
          <p className="text-[var(--neutral-3)] leading-7 m-0">
            Get Estimates connects homeowners with trusted fabricators so you can
            compare bids, track projects, and move from idea to installation with
            confidence.
          </p>

          <div className="flex flex-wrap items-center gap-3 mt-6">
            <Link className="inline-flex items-center justify-center bg-[var(--brand)] text-white font-bold rounded-full h-11 px-6 hover:bg-[var(--brand-hover)] transition-colors" to="/contact">
              Request a callback
            </Link>
            <a className="inline-flex items-center justify-center border border-[var(--border)] text-[var(--neutral-4)] font-semibold rounded-full h-11 px-6 hover:border-[var(--brand)] hover:text-[var(--brand)] transition-colors" href="#gallery">
              See inspiration gallery
            </a>
          </div>
          <div className="text-sm text-[var(--neutral-2)] mt-4">
            Firebase project: <strong>get-estimates-pk</strong>
          </div>
        </div>

        <aside className="bg-white border border-[var(--border)] rounded-2xl p-5 shadow-[0_2px_12px_rgba(0,0,0,0.04)]">
          <img
            src={heroPng}
            alt="Modern home inspiration preview"
            style={{
              width: "100%",
              height: 220,
              objectFit: "cover",
              borderRadius: 16,
              border: "1px solid rgba(226,232,240,.9)",
            }}
          />
          <div style={{ marginTop: 14 }} className="flex flex-wrap gap-2">
            <span className="inline-flex items-center rounded-full bg-[var(--bg-section)] px-3 py-1 text-sm text-[var(--neutral-3)]">
              Real-time bids
            </span>
            <span className="inline-flex items-center rounded-full bg-[var(--bg-section)] px-3 py-1 text-sm text-[var(--neutral-3)]">
              Support chat
            </span>
            <span className="inline-flex items-center rounded-full bg-[var(--bg-section)] px-3 py-1 text-sm text-[var(--neutral-3)]">
              Project tracking
            </span>
          </div>
          <div className="text-sm text-[var(--neutral-2)] mt-3">
            Built to integrate directly with your Firestore collections.
          </div>
        </aside>
      </section>

      <section className="max-w-[var(--max-w)] mx-auto px-[var(--gutter)] pb-12">
        <h2 className="text-2xl font-bold text-[var(--neutral-4)] m-0 mb-4">What you can estimate</h2>
        <div className="flex flex-wrap gap-2">
          {chips.map((c) => (
            <span key={c} className="inline-flex items-center rounded-full bg-[var(--bg-section)] px-3 py-1 text-sm text-[var(--neutral-3)]">
              {c}
            </span>
          ))}
        </div>

        <div className="grid grid-cols-1 lg:grid-cols-3 gap-5 mt-6">
          <div className="bg-white border border-[var(--border)] rounded-2xl p-6">
            <h3 className="font-bold text-[var(--neutral-4)] m-0 mb-2">Compare bids</h3>
            <p className="text-[var(--neutral-3)] m-0 leading-7">
              Receive multiple offers, understand scope, and pick the best value
              without endless calls.
            </p>
          </div>
          <div className="bg-white border border-[var(--border)] rounded-2xl p-6">
            <h3 className="font-bold text-[var(--neutral-4)] m-0 mb-2">Keep everything organized</h3>
            <p className="text-[var(--neutral-3)] m-0 leading-7">
              One place for designs, measurements, and project notes — ready for
              your app’s backend workflow.
            </p>
          </div>
          <div className="bg-white border border-[var(--border)] rounded-2xl p-6">
            <h3 className="font-bold text-[var(--neutral-4)] m-0 mb-2">Get help when you need it</h3>
            <p className="text-[var(--neutral-3)] m-0 leading-7">
              Support threads map to your Firestore schema so your team can respond
              quickly.
            </p>
          </div>
        </div>
      </section>

      <section id="gallery" className="max-w-[var(--max-w)] mx-auto px-[var(--gutter)] pb-16">
        <h2 className="text-2xl font-bold text-[var(--neutral-4)] m-0 mb-4">
          Inspiration gallery (live from Firestore)
        </h2>
        <div className="bg-white border border-[var(--border)] rounded-2xl p-6">
          {loading && <p className="text-[var(--neutral-3)] m-0">Loading latest items…</p>}
          {!loading && error && (
            <p className="text-red-700 bg-red-50 border border-red-200 rounded-xl px-4 py-3 m-0">
              Error: {error}
            </p>
          )}
          {!loading && !error && (
            <div className="flex flex-wrap gap-2">
              <span className="inline-flex items-center rounded-full bg-[var(--bg-section)] px-3 py-1 text-sm text-[var(--neutral-3)]">
                Connected • Found <strong>{items.length}</strong> items
              </span>
              <span className="inline-flex items-center rounded-full bg-[var(--bg-section)] px-3 py-1 text-sm text-[var(--neutral-3)]">
                Collection: inspiration_gallery
              </span>
            </div>
          )}
          <p className="text-sm text-[var(--neutral-2)] mt-3 mb-0">
            Next step: we can render thumbnails/metadata once your documents include
            image URLs and fields you want to expose on the public site.
          </p>
        </div>
      </section>
    </>
  );
}

