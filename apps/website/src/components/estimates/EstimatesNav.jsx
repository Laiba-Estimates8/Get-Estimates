import { useEffect, useState } from "react";

const LINKS = [
  { href: "#hero",     label: "Home" },
  { href: "#ways",     label: "About" },
  { href: "#features", label: "Features" },
  { href: "#popular",  label: "Catalogue" },
  { href: "/blog",     label: "Blog", isRoute: true },
  { href: "#contact",  label: "Contact" },
];

export function EstimatesNav() {
  const [scrolled, setScrolled] = useState(false);
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);

  useEffect(() => {
    const fn = () => setScrolled(window.scrollY > 120);
    fn();
    window.addEventListener("scroll", fn, { passive: true });
    return () => window.removeEventListener("scroll", fn);
  }, []);

  const toggleMobileMenu = () => {
    setMobileMenuOpen(!mobileMenuOpen);
  };

  const closeMobileMenu = () => {
    setMobileMenuOpen(false);
  };

  const handleLinkClick = (e, link) => {
    if (link.isRoute) {
      e.preventDefault();
      window.history.pushState({}, '', link.href);
      window.dispatchEvent(new PopStateEvent('popstate'));
      window.scrollTo(0, 0);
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
        <a href="#hero" className="est-nav__logo" aria-label="Get Estimates – Home" onClick={closeMobileMenu}>
          <img src="/murad-furnihome-logo.png" alt="Get Estimates" width={156} height={40} />
        </a>

        {/* Desktop Centre links */}
        <nav className="est-nav__center" aria-label="Primary">
          {LINKS.map((l) => (
            <a 
              key={l.label} 
              href={l.href} 
              className="est-nav__link"
              onClick={(e) => handleLinkClick(e, l)}
            >
              {l.label}
            </a>
          ))}
        </nav>

        {/* Desktop Right pills */}
        <div className="est-nav__actions">
          <a href="#contact"  className="est-nav__pill est-nav__pill--ghost">Contact sales</a>
          <a href="#get-started" className="est-nav__pill est-nav__pill--solid">Get started</a>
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
                href={l.href} 
                className="est-nav__mobile-link"
                onClick={(e) => handleLinkClick(e, l)}
              >
                {l.label}
              </a>
            ))}
          </div>
          <div className="est-nav__mobile-actions">
            <a href="#contact" className="est-nav__mobile-btn est-nav__mobile-btn--ghost" onClick={closeMobileMenu}>
              Contact sales
            </a>
            <a href="#get-started" className="est-nav__mobile-btn est-nav__mobile-btn--solid" onClick={closeMobileMenu}>
              Get started
            </a>
          </div>
        </div>
      </div>
    </header>
  );
}
