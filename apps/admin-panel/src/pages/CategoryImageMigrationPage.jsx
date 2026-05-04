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
      append("—— Step 1: `products` collection ——");
      const p = await runProductImageMigration({ onLog: append });
      append("—— Step 2: `inspiration_gallery` (mirrors & standalone items) ——");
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

  const summaryLine =
    lastSummary &&
    (lastSummary.result.categories !== undefined &&
    lastSummary.result.gallery !== undefined &&
    lastSummary.result.products !== undefined ? (
      <p className="muted small">
        Last run — <strong>{lastSummary.label}</strong>
        <br />
        Categories: migrated {lastSummary.result.categories.migrated}, cleaned{" "}
        {lastSummary.result.categories.cleaned}, skipped {lastSummary.result.categories.skipped}, failed{" "}
        {lastSummary.result.categories.failed}, storage deleted{" "}
        {lastSummary.result.categories.storageDeleted}
        <br />
        Products: migrated {lastSummary.result.products.migrated}, cleaned {lastSummary.result.products.cleaned},
        skipped {lastSummary.result.products.skipped}, failed {lastSummary.result.products.failed}, storage
        deleted {lastSummary.result.products.storageDeleted}
        <br />
        Inspiration gallery: migrated {lastSummary.result.gallery.migrated}, cleaned{" "}
        {lastSummary.result.gallery.cleaned}, skipped {lastSummary.result.gallery.skipped}, failed{" "}
        {lastSummary.result.gallery.failed}, storage deleted {lastSummary.result.gallery.storageDeleted}
      </p>
    ) : lastSummary.result.products !== undefined && lastSummary.result.gallery !== undefined ? (
      <p className="muted small">
        Last run — <strong>{lastSummary.label}</strong>
        <br />
        Products: migrated {lastSummary.result.products.migrated}, cleaned {lastSummary.result.products.cleaned},
        skipped {lastSummary.result.products.skipped}, failed {lastSummary.result.products.failed}, storage
        deleted {lastSummary.result.products.storageDeleted}
        <br />
        Inspiration gallery: migrated {lastSummary.result.gallery.migrated}, cleaned{" "}
        {lastSummary.result.gallery.cleaned}, skipped {lastSummary.result.gallery.skipped}, failed{" "}
        {lastSummary.result.gallery.failed}, storage deleted {lastSummary.result.gallery.storageDeleted}
      </p>
    ) : (
      <p className="muted small">
        Last run — <strong>{lastSummary.label}</strong>: migrated {lastSummary.result.migrated}, cleaned{" "}
        {lastSummary.result.cleaned}, skipped {lastSummary.result.skipped}, failed {lastSummary.result.failed},
        storage deleted {lastSummary.result.storageDeleted}
      </p>
    ));

  return (
    <div className="stack max-w-3xl">
      <header className="section">
        <h2>Image migration (Storage → Firestore)</h2>
        <p className="muted">
          Moves images from Firebase Storage (or remote <code className="mono text-sm">imageUrl</code>) into
          Firestore <code className="mono text-sm">imageCode</code> (compressed base64), removes legacy fields,
          then deletes Storage objects when possible. Safe to re-run: documents that already only use base64 are
          skipped.
        </p>
        <p className="muted small">
          <strong>Note:</strong> Admin uploads create a <code className="mono text-sm">products</code> document
          and a separate <code className="mono text-sm">inspiration_gallery</code> row (with{" "}
          <code className="mono text-sm">productId</code>). <strong>Run products</strong> migrates both
          collections. If you only ran <code className="mono text-sm">products</code> before, gallery rows could
          still show Storage URLs until you run <strong>Run inspiration gallery</strong> or{" "}
          <strong>Run products</strong> again (now includes both steps).
        </p>
      </header>

      <section className="card flex flex-col gap-4">
        <div className="flex flex-wrap gap-2">
          <button
            type="button"
            className="btn btn-accent"
            onClick={onRunCategories}
            disabled={running}
          >
            {running ? "Running…" : "Run categories"}
          </button>
          <button
            type="button"
            className="btn btn-accent"
            onClick={onRunGallery}
            disabled={running}
          >
            {running ? "Running…" : "Run inspiration gallery"}
          </button>
          <button
            type="button"
            className="btn btn-accent"
            onClick={onRunProducts}
            disabled={running}
          >
            {running ? "Running…" : "Run products + gallery"}
          </button>
          <button
            type="button"
            className="btn border border-[var(--admin-border)] bg-[var(--admin-bg-deep)]"
            onClick={onRunAll}
            disabled={running}
          >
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
