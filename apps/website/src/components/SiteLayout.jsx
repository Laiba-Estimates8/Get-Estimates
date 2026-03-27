import { NavLink } from "react-router-dom";

export function SiteLayout({ children }) {
  return (
    <div className="app">
      <header className="nav">
        <div className="container navInner">
          <NavLink to="/" className="brand" aria-label="Get Estimates home">
            <span className="brandMark" aria-hidden="true" />
            <span>Get Estimates</span>
          </NavLink>

          <nav className="navLinks" aria-label="Primary">
            <a className="btn" href="#features">
              Features
            </a>
            <a className="btn" href="#gallery">
              Gallery
            </a>
            <a className="btn btnPrimary" href="#contact">
              Contact
            </a>
          </nav>
        </div>
      </header>

      <main className="main">
        <div className="container">
          {children}
        </div>
      </main>

      <footer className="footer">
        <div className="container">
          <div className="row" style={{ justifyContent: "space-between" }}>
            <span>© {new Date().getFullYear()} Get Estimates</span>
            <span>Built with React + Firebase</span>
          </div>
        </div>
      </footer>
    </div>
  );
}

