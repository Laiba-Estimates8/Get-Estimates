import { useCallback, useState } from "react";
import { runCategoryImageMigration } from "../firebase/migrateCategoryImagesFromStorage";

/**
 * One-time tool: open `/tools/category-image-migration` (project owner only) to run the migration.
 */
export default function CategoryImageMigrationPage() {
  const [running, setRunning] = useState(false);
  const [lines, setLines] = useState([]);
  const [lastSummary, setLastSummary] = useState(null);

  const append = useCallback((line) => {
    setLines((prev) => [...prev, line]);
  }, []);

  const onRun = async () => {
    if (running) return;
    setRunning(true);
    setLastSummary(null);
    setLines([]);
    try {
      const result = await runCategoryImageMigration({ onLog: append });
      setLastSummary(result);
    } catch (e) {
      append(`Fatal: ${e instanceof Error ? e.message : String(e)}`);
    } finally {
      setRunning(false);
    }
  };

  return (
    <div className="stack max-w-3xl">
      <header className="section">
        <h2>Category image migration</h2>
        <p className="muted">
          Moves images from Firebase Storage (or remote <code className="mono text-sm">imageUrl</code>) into
          Firestore <code className="mono text-sm">imageCode</code>, removes legacy fields, then deletes Storage
          objects when possible. Safe to re-run: documents that already only have{" "}
          <code className="mono text-sm">imageCode</code> are skipped.
        </p>
      </header>

      <section className="card flex flex-col gap-4">
        <button
          type="button"
          className="btn btn-accent self-start"
          onClick={onRun}
          disabled={running}
        >
          {running ? "Running…" : "Run migration"}
        </button>

        {lastSummary ? (
          <p className="muted small">
            Last run — migrated: {lastSummary.migrated}, cleaned: {lastSummary.cleaned}, skipped:{" "}
            {lastSummary.skipped}, failed: {lastSummary.failed}, storage deleted: {lastSummary.storageDeleted}
          </p>
        ) : null}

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
