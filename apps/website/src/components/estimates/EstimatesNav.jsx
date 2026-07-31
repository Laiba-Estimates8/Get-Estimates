import { useEffect, useState } from "react";

const GALLERY_SEARCH_EVENT = "get-estimates:gallery-search";
const SEARCH_HINTS = [
  "Main Gate",
  "Room Door",
  "Kitchen",
  "Bedroom",
  "Living Room",
  "Entrance Door",
  "Safety Grills",
];
const LINKS = [
  { href: "#hero",     label: "Home" },
  { href: "/inspiration-gallery/", label: "Inspiration Gallery", isRoute: true },
  { href: "#ways",     label: "About" },
  { href: "/blog",     label: "Blog", isRoute: true },
  { href: "#faqs",     label: "FAQs" },
  { href: "#contact",  label: "Contact" },
  {
    href: "#ai-assistant",
    label: "AI Assistant",
    isAssistant: true,
  },
];

function readGallerySearchQuery() {
  if (typeof window === "undefined") return "";
  return new URLSearchParams(window.location.search).get("q") ?? "";
}

function buildLinkHref(link, currentPath) {
  if (link.isAssistant) return link.href;
  if (link.isRoute) return link.href;
  return currentPath === "/" ? link.href : `/${link.href}`;
}

function isLinkActive(link, currentPath) {
  if (link.isAssistant) return false;
  if (currentPath === "/blog") {
    return link.isRoute && link.href === "/blog";
  }

  if (currentPath === "/inspiration-gallery" || currentPath === "/inspiration-gallery/details") {
    return link.href === "/inspiration-gallery/";
  }

  if (link.isRoute) {
    return currentPath === link.href;
  }

  return link.href === "#hero";
}

export function EstimatesNav({ currentPath = "/" }) {
  const isInnerPage = currentPath !== "/";
  const isGalleryPage = currentPath === "/inspiration-gallery";
  const [scrolled, setScrolled] = useState(isInnerPage);
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const [navSearchQuery, setNavSearchQuery] = useState(() => readGallerySearchQuery());
  const [searchHintIndex, setSearchHintIndex] = useState(0);
  const logoSrc = !scrolled && !isInnerPage
    ? "/get-estimates-logo-white.png?v=1"
    : "/get-estimates-logo.png?v=2";

  useEffect(() => {
    const fn = () => {
      const nextScrolled = isInnerPage || window.scrollY > 120;
      setScrolled((current) => (current === nextScrolled ? current : nextScrolled));
    };
    fn();
    window.addEventListener("scroll", fn, { passive: true });
    return () => window.removeEventListener("scroll", fn);
  }, [isInnerPage]);

  useEffect(() => {
    const syncSearch = () => {
      setNavSearchQuery(readGallerySearchQuery());
    };

    syncSearch();
    window.addEventListener("popstate", syncSearch);
    window.addEventListener(GALLERY_SEARCH_EVENT, syncSearch);
    return () => {
      window.removeEventListener("popstate", syncSearch);
      window.removeEventListener(GALLERY_SEARCH_EVENT, syncSearch);
    };
  }, []);

  useEffect(() => {
    if (navSearchQuery.trim()) return undefined;

    const timer = window.setInterval(() => {
      setSearchHintIndex((current) => (current + 1) % SEARCH_HINTS.length);
    }, 1800);

    return () => window.clearInterval(timer);
  }, [navSearchQuery]);

  const toggleMobileMenu = () => {
    setMobileMenuOpen(!mobileMenuOpen);
  };

  const closeMobileMenu = () => {
    setMobileMenuOpen(false);
  };

  const handleLinkClick = (e, link) => {
    if (link.isAssistant) {
      e.preventDefault();
      window.dispatchEvent(new CustomEvent("gechat:open"));
      closeMobileMenu();
      return;
    }

    const nextHref = buildLinkHref(link, currentPath);

    if (nextHref.startsWith("/")) {
      e.preventDefault();
      window.history.pushState({}, "", nextHref);
      window.dispatchEvent(new PopStateEvent("popstate"));
      if (nextHref.includes("#")) {
        requestAnimationFrame(() => {
          const targetId = nextHref.split("#")[1];
          const target = targetId ? document.getElementById(targetId) : null;
          if (target) {
            target.scrollIntoView({ behavior: "smooth", block: "start" });
            return;
          }
          window.scrollTo(0, 0);
        });
      } else {
        window.scrollTo(0, 0);
      }
    }
    closeMobileMenu();
  };

  const handleSearchSubmit = (e) => {
    e.preventDefault();

    const trimmedQuery = navSearchQuery.trim();
    const targetUrl = trimmedQuery
      ? `/inspiration-gallery/?q=${encodeURIComponent(trimmedQuery)}`
      : "/inspiration-gallery/";

    window.history.pushState({}, "", targetUrl);

    if (isGalleryPage) {
      window.dispatchEvent(new CustomEvent(GALLERY_SEARCH_EVENT));
      window.scrollTo({ top: 0, behavior: "smooth" });
      return;
    }

    window.dispatchEvent(new PopStateEvent("popstate"));
  };

  return (
    <header
      className={`est-nav${scrolled ? " est-nav--scrolled" : ""}`}
      aria-label="Main navigation"
    >
      <div className="est-nav__inner">
        {/* Logo */}
        <a
          href={currentPath === "/" ? "#hero" : "/"}
          className="est-nav__logo"
          aria-label="Get Estimates – Home"
          onClick={currentPath === "/" ? closeMobileMenu : undefined}
        >
          <img src={logoSrc} alt="Get Estimates" width={280} height={54} />
        </a>

        {/* Desktop Centre links */}
        <nav className="est-nav__center" aria-label="Primary">
          {LINKS.map((l) => (
            <a 
              key={l.label} 
              href={buildLinkHref(l, currentPath)}
              className={`est-nav__link${isLinkActive(l, currentPath) ? " est-nav__link--active" : ""}`}
              aria-current={isLinkActive(l, currentPath) ? "page" : undefined}
              onClick={(e) => handleLinkClick(e, l)}
            >
              {l.label}
            </a>
          ))}
        </nav>

        {/* Desktop Right pills */}
        <div className="est-nav__actions">
          <form
            className="est-nav__search"
            role="search"
            onSubmit={handleSearchSubmit}
          >
            <span className="est-nav__search-icon" aria-hidden="true">
              <svg viewBox="0 0 24 24" focusable="false">
                <path
                  d="M10.5 4a6.5 6.5 0 1 0 4.03 11.6l4.43 4.43 1.41-1.41-4.43-4.43A6.5 6.5 0 0 0 10.5 4Zm0 2a4.5 4.5 0 1 1 0 9 4.5 4.5 0 0 1 0-9Z"
                  fill="currentColor"
                />
              </svg>
            </span>
            <input
              type="search"
              className="est-nav__search-input"
              value={navSearchQuery}
              onChange={(event) => setNavSearchQuery(event.target.value)}
              placeholder=""
              aria-label="Search subcategories like main gate, room door, and kitchen"
            />
            {!navSearchQuery ? (
              <span className="est-nav__search-placeholder" aria-hidden="true">
                {SEARCH_HINTS[searchHintIndex]}
              </span>
            ) : null}
          </form>
          <a href={currentPath === "/" ? "#get-started" : "/#get-started"} className="est-nav__pill est-nav__pill--solid">
            Fabricator?
          </a>
        </div>

        {/* Mobile menu toggle */}
        <button 
          className="est-nav__mobile-toggle"
          onClick={toggleMobileMenu}
          aria-label="Toggle mobile menu"
          aria-expanded={mobileMenuOpen}
        >
          <span></span>
          <span></span>
          <span></span>
        </button>

        {/* Mobile menu */}
        <div className={`est-nav__mobile-menu ${mobileMenuOpen ? 'est-nav__mobile-menu--open' : ''}`}>
          <div className="est-nav__mobile-links">
            {LINKS.map((l) => (
              <a 
                key={l.label} 
                href={buildLinkHref(l, currentPath)}
                className={`est-nav__mobile-link${isLinkActive(l, currentPath) ? " est-nav__mobile-link--active" : ""}`}
                onClick={(e) => handleLinkClick(e, l)}
              >
                {l.label}
              </a>
            ))}
          </div>
          <div className="est-nav__mobile-actions">
            <a
              href={currentPath === "/" ? "#get-started" : "/#get-started"}
              className="est-nav__mobile-btn est-nav__mobile-btn--solid"
              onClick={closeMobileMenu}
            >
              Fabricator?
            </a>
          </div>
        </div>
      </div>
    </header>
  );
}
