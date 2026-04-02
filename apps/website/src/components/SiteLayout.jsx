import { NavLink } from "react-router-dom";

export function SiteLayout({ children }) {
  return (
    <div className="min-h-screen flex flex-col bg-[var(--bg)] text-[var(--neutral-4)]">
      <header className="sticky top-0 z-50 bg-[var(--bg)] border-b border-[var(--border)]">
        <div className="max-w-[var(--max-w)] mx-auto px-[var(--gutter)] h-16 flex items-center justify-between gap-4">
          <NavLink
            to="/"
            className="font-bold tracking-tight text-[var(--neutral-4)] hover:text-[var(--brand)] transition-colors"
            aria-label="Get Estimates home"
          >
            Get Estimates
          </NavLink>

          <nav className="flex items-center gap-3" aria-label="Primary">
            <a
              className="text-[var(--text-base)] font-semibold text-[var(--neutral-4)] hover:text-[var(--brand)] transition-colors"
              href="#features"
            >
              Features
            </a>
            <a
              className="text-[var(--text-base)] font-semibold text-[var(--neutral-4)] hover:text-[var(--brand)] transition-colors"
              href="#gallery"
            >
              Gallery
            </a>
            <a
              className="inline-flex items-center justify-center bg-[var(--brand)] text-white font-bold rounded-full h-10 px-5 hover:bg-[var(--brand-hover)] transition-colors"
              href="#contact"
            >
              Contact
            </a>
          </nav>
        </div>
      </header>

      <main className="flex-1">
        <div className="max-w-[var(--max-w)] mx-auto px-[var(--gutter)] py-8">{children}</div>
      </main>

      <footer className="border-t border-[var(--divider)]">
        <div className="max-w-[var(--max-w)] mx-auto px-[var(--gutter)] py-5 flex flex-col sm:flex-row gap-2 sm:items-center sm:justify-between text-[var(--text-sm)] text-[var(--neutral-2)]">
          <span>© {new Date().getFullYear()} Get Estimates</span>
          <span>Built with React + Firebase</span>
        </div>
      </footer>
    </div>
  );
}

