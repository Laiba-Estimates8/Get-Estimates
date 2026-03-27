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
      <section className="hero">
        <div className="heroCard">
          <span className="kicker">Fast quotes • Verified vendors • Clear pricing</span>
          <h1 className="h1">Get better fabrication estimates, faster.</h1>
          <p className="sub">
            Get Estimates connects homeowners with trusted fabricators so you can
            compare bids, track projects, and move from idea to installation with
            confidence.
          </p>

          <div className="heroActions">
            <Link className="btn btnPrimary" to="/contact">
              Request a callback
            </Link>
            <a className="btn" href="#gallery">
              See inspiration gallery
            </a>
          </div>
          <div className="muted">
            Firebase project: <strong>get-estimates-pk</strong>
          </div>
        </div>

        <aside className="panel">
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
          <div style={{ marginTop: 14 }} className="row">
            <span className="pill">Real-time bids</span>
            <span className="pill">Support chat</span>
            <span className="pill">Project tracking</span>
          </div>
          <div className="muted" style={{ marginTop: 12 }}>
            Built to integrate directly with your Firestore collections.
          </div>
        </aside>
      </section>

      <section>
        <h2 className="sectionTitle">What you can estimate</h2>
        <div className="row">
          {chips.map((c) => (
            <span key={c} className="pill">
              {c}
            </span>
          ))}
        </div>

        <div className="grid3">
          <div className="feature">
            <h3>Compare bids</h3>
            <p>
              Receive multiple offers, understand scope, and pick the best value
              without endless calls.
            </p>
          </div>
          <div className="feature">
            <h3>Keep everything organized</h3>
            <p>
              One place for designs, measurements, and project notes — ready for
              your app’s backend workflow.
            </p>
          </div>
          <div className="feature">
            <h3>Get help when you need it</h3>
            <p>
              Support threads map to your Firestore schema so your team can respond
              quickly.
            </p>
          </div>
        </div>
      </section>

      <section id="gallery" style={{ marginTop: 36 }}>
        <h2 className="sectionTitle">Inspiration gallery (live from Firestore)</h2>
        <div className="card">
          {loading && <p className="sub">Loading latest items…</p>}
          {!loading && error && <p className="error">Error: {error}</p>}
          {!loading && !error && (
            <div className="row">
              <span className="pill">
                Connected • Found <strong>{items.length}</strong> items
              </span>
              <span className="pill">Collection: inspiration_gallery</span>
            </div>
          )}
          <p className="muted" style={{ marginTop: 12 }}>
            Next step: we can render thumbnails/metadata once your documents include
            image URLs and fields you want to expose on the public site.
          </p>
        </div>
      </section>
    </>
  );
}

