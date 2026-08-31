const INSPIRATION_DETAIL_PREFIX = "/inspiration-gallery/details/";

export function buildInspirationDetailPath(itemId) {
  const cleanId = itemId?.toString().trim() ?? "";
  return cleanId
    ? `${INSPIRATION_DETAIL_PREFIX}${encodeURIComponent(cleanId)}/`
    : INSPIRATION_DETAIL_PREFIX;
}

export function getInspirationDetailId(pathname = "", search = "") {
  const normalizedPath = pathname.endsWith("/") ? pathname : `${pathname}/`;

  if (normalizedPath.startsWith(INSPIRATION_DETAIL_PREFIX)) {
    const encodedId = normalizedPath.slice(INSPIRATION_DETAIL_PREFIX.length).split("/")[0];
    if (encodedId) {
      try {
        return decodeURIComponent(encodedId).trim();
      } catch {
        return "";
      }
    }
  }

  return new URLSearchParams(search).get("id")?.trim() ?? "";
}

export function isInspirationDetailPath(pathname = "") {
  const normalizedPath = pathname === "/" ? "/" : pathname.replace(/\/+$/, "");
  return (
    normalizedPath === INSPIRATION_DETAIL_PREFIX.replace(/\/$/, "") ||
    normalizedPath.startsWith(INSPIRATION_DETAIL_PREFIX)
  );
}
