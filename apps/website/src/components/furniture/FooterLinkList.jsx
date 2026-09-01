export function FooterLinkList({ label, links }) {
  return (
    <nav aria-label={label}>
      <ul className="est-furn-footer__links">
        {links.map((link) => (
          <li key={`${label}-${link.label}-${link.href}`}>
            <a href={link.href}>{link.label}</a>
          </li>
        ))}
      </ul>
    </nav>
  );
}
