import { useEffect, useState } from "react";

const LINKS = [
  { href: "#hero",     label: "Home" },
  { href: "#ways",     label: "About" },
  { href: "#features", label: "Features" },
  { href: "#popular",  label: "Catalogue" },
  { href: "/blog",     label: "Blog", isRoute: true },
  { href: "#contact",  label: "Contact" },
];

function buildLinkHref(link, currentPath) {
  if (link.isRoute) return link.href;
  return currentPath === "/" ? link.href : `/${link.href}`;
}

function isLinkActive(link, currentPath) {
  if (currentPath === "/blog") {
    return link.isRoute && link.href === "/blog";
  }

  if (currentPath === "/inspiration-gallery" || currentPath === "/inspiration-gallery/details") {
    return link.href === "#popular";
  }

  if (link.isRoute) {
    return currentPath === link.href;
  }

  return link.href === "#hero";
}

export function EstimatesNav({ currentPath = "/" }) {
  const isInnerPage = currentPath !== "/";
  const [scrolled, setScrolled] = useState(isInnerPage);
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);

  useEffect(() => {
    const fn = () => setScrolled(isInnerPage || window.scrollY > 120);
    fn();
    window.addEventListener("scroll", fn, { passive: true });
    return () => window.removeEventListener("scroll", fn);
  }, [isInnerPage]);

  const toggleMobileMenu = () => {
    setMobileMenuOpen(!mobileMenuOpen);
  };

  const closeMobileMenu = () => {
    setMobileMenuOpen(false);
  };

  const handleLinkClick = (e, link) => {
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
          <img src="/murad-furnihome-logo.png" alt="Get Estimates" width={156} height={40} />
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
          <a href={currentPath === "/" ? "#contact" : "/#contact"} className="est-nav__pill est-nav__pill--ghost">
            Contact sales
          </a>
          <a href={currentPath === "/" ? "#get-started" : "/#get-started"} className="est-nav__pill est-nav__pill--solid">
            Get started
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
              href={currentPath === "/" ? "#contact" : "/#contact"}
              className="est-nav__mobile-btn est-nav__mobile-btn--ghost"
              onClick={closeMobileMenu}
            >
              Contact sales
            </a>
            <a
              href={currentPath === "/" ? "#get-started" : "/#get-started"}
              className="est-nav__mobile-btn est-nav__mobile-btn--solid"
              onClick={closeMobileMenu}
            >
              Get started
            </a>
          </div>
        </div>
      </div>
    </header>
  );
}
