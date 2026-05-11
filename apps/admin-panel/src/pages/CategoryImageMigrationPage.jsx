import { useCallback, useState } from "react";
import {
  runCategoryImageMigration,
  runInspirationGalleryImageMigration,
  runProductImageMigration,
} from "../firebase/migrateCategoryImagesFromStorage";

/**
 * One-time tools: open `/tools/category-image-migration` (project owner only).
 */
export default function CategoryImageMigrationPage() {
  const [running, setRunning] = useState(false);
  const [lines, setLines] = useState([]);
  const [lastSummary, setLastSummary] = useState(null);

  const append = useCallback((line) => {
    setLines((prev) => [...prev, line]);
  }, []);

  const runOne = async (label, fn) => {
    if (running) return;
    setRunning(true);
    setLastSummary(null);
    setLines([]);
    append(`—— ${label} ——`);
    try {
      const result = await fn({ onLog: append });
      setLastSummary({ label, result });
    } catch (e) {
      append(`Fatal: ${e instanceof Error ? e.message : String(e)}`);
    } finally {
      setRunning(false);
    }
  };

  const onRunCategories = () =>
    runOne("Categories", runCategoryImageMigration);
  const onRunGallery = () =>
    runOne("Inspiration gallery", runInspirationGalleryImageMigration);
  /** `products` docs + `inspiration_gallery` rows (mirrors use Storage URLs until migrated). */
  const onRunProducts = async () => {
    if (running) return;
    setRunning(true);
    setLastSummary(null);
    setLines([]);
    try {
      append("—— Step 1: Products ——");
      const p = await runProductImageMigration({ onLog: append });
      append("—— Step 2: Inspiration gallery ——");
      const g = await runInspirationGalleryImageMigration({ onLog: append });
      setLastSummary({
        label: "Products + inspiration gallery",
        result: { products: p, gallery: g },
      });
    } catch (e) {
      append(`Fatal: ${e instanceof Error ? e.message : String(e)}`);
    } finally {
      setRunning(false);
    }
  };

  const onRunAll = async () => {
    if (running) return;
    setRunning(true);
    setLastSummary(null);
    setLines([]);
    try {
      append("—— All: categories ——");
      const c = await runCategoryImageMigration({ onLog: append });
      append("—— All: products collection ——");
      const p = await runProductImageMigration({ onLog: append });
      append("—— All: inspiration gallery ——");
      const g = await runInspirationGalleryImageMigration({ onLog: append });
      setLastSummary({
        label: "All (categories + products + inspiration gallery)",
        result: { categories: c, gallery: g, products: p },
      });
    } catch (e) {
      append(`Fatal: ${e instanceof Error ? e.message : String(e)}`);
    } finally {
      setRunning(false);
    }
  };

  const renderRunStats = (label, r) => (
    <span>
      <strong>{label}:</strong> {r.migrated} migrated · {r.cleaned} cleaned · {r.skipped} skipped
      {r.failed ? ` · ${r.failed} failed` : ""}
    </span>
  );

  const summaryLine =
    lastSummary &&
    (lastSummary.result.categories !== undefined &&
    lastSummary.result.gallery !== undefined &&
    lastSummary.result.products !== undefined ? (
      <p className="muted small">
        Last run — <strong>{lastSummary.label}</strong>
        <br />
        {renderRunStats("Categories", lastSummary.result.categories)}
        <br />
        {renderRunStats("Products", lastSummary.result.products)}
        <br />
        {renderRunStats("Inspiration gallery", lastSummary.result.gallery)}
      </p>
    ) : lastSummary.result.products !== undefined && lastSummary.result.gallery !== undefined ? (
      <p className="muted small">
        Last run — <strong>{lastSummary.label}</strong>
        <br />
        {renderRunStats("Products", lastSummary.result.products)}
        <br />
        {renderRunStats("Inspiration gallery", lastSummary.result.gallery)}
      </p>
    ) : (
      <p className="muted small">
        Last run — <strong>{lastSummary.label}</strong>:{" "}
        {lastSummary.result.migrated} migrated · {lastSummary.result.cleaned} cleaned ·{" "}
        {lastSummary.result.skipped} skipped
        {lastSummary.result.failed ? ` · ${lastSummary.result.failed} failed` : ""}
      </p>
    ));

  return (
    <div className="stack max-w-3xl">
      <header className="section">
        <h2>Image migration</h2>
        <p className="muted">
          Optimizes legacy images so the homeowner app loads them instantly. Safe to re-run; already-optimized
          items are skipped automatically.
        </p>
        <p className="muted small">
          <strong>Tip:</strong> Run <strong>Products</strong> first — it covers both product photos and the
          inspiration gallery. Use <strong>Inspiration gallery</strong> only if you need to re-process gallery
          rows on their own.
        </p>
      </header>

      <section className="card flex flex-col gap-4">
        <div className="flex flex-wrap gap-2">
          <button type="button" className="btn btn-outline" onClick={onRunCategories} disabled={running}>
            {running ? "Running…" : "Categories"}
          </button>
          <button type="button" className="btn btn-outline" onClick={onRunGallery} disabled={running}>
            {running ? "Running…" : "Inspiration gallery"}
          </button>
          <button type="button" className="btn btn-accent" onClick={onRunProducts} disabled={running}>
            {running ? "Running…" : "Products"}
          </button>
          <button type="button" className="btn btn-outline" onClick={onRunAll} disabled={running}>
            {running ? "Running…" : "Run all"}
          </button>
        </div>

        {lastSummary ? summaryLine : null}

        {lines.length ? (
          <div className="rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-3">
            <pre className="m-0 max-h-[min(420px,50vh)] overflow-auto whitespace-pre-wrap break-words font-mono text-xs leading-relaxed text-[var(--admin-text)]">
              {lines.join("\n")}
            </pre>
          </div>
        ) : (
          <p className="muted small">Logs will appear here.</p>
        )}
      </section>
    </div>
  );
}
