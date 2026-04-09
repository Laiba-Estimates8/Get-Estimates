import { useEffect, useState } from "react";
import { estimatesAssets as a } from "../../figma/assets";

const LINKS = [
  { href: "#hero", label: "Homepages", active: true },
  { href: "#featured", label: "Pages", active: false },
  { href: "#popular", label: "Collections", active: false },
  { href: "#shop", label: "Shop", active: false },
  { href: "#footer", label: "Contact", active: false },
];

export function EstimatesNav() {
  const [open, setOpen] = useState(false);
  const [scrolled, setScrolled] = useState(false);

  useEffect(() => {
    const onScroll = () => {
      setScrolled(window.scrollY > 12);
    };
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  return (
    <header className={`est-nav${scrolled ? " est-nav--scrolled" : ""}`}>
      <div className="est-nav__inner">
        <a href="#hero" className="est-nav__logo">
          <img src={a.navLogo} alt="Estimates" width={88} height={66} />
        </a>

        <nav className="est-nav__center" aria-label="Primary">
          {LINKS.map((item) => (
            <a
              key={item.label}
              href={item.href}
              className={item.active ? "est-nav__link est-nav__link--active" : "est-nav__link"}
            >
              {item.label}
            </a>
          ))}
        </nav>

        <div className="est-nav__actions">
          <button
            type="button"
            className="est-nav__burger"
            aria-expanded={open}
            aria-label={open ? "Close menu" : "Open menu"}
            onClick={() => setOpen((v) => !v)}
          >
            <span className="est-nav__burger-icon" />
          </button>
        </div>
      </div>

      <div className={`est-nav__drawer${open ? " est-nav__drawer--open" : ""}`}>
        {LINKS.map((item) => (
          <a
            key={item.label}
            href={item.href}
            className={item.active ? "est-nav__link est-nav__link--active" : "est-nav__link"}
            onClick={() => setOpen(false)}
          >
            {item.label}
          </a>
        ))}
      </div>
    </header>
  );
}
