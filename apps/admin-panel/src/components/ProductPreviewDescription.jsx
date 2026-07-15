const ALLOWED_DESCRIPTION_TAGS = new Set([
  "H1",
  "H2",
  "H3",
  "H4",
  "H5",
  "H6",
  "P",
  "BR",
  "STRONG",
  "B",
  "EM",
  "I",
  "UL",
  "OL",
  "LI",
  "SPAN",
]);

function sanitizeDescriptionHtml(html) {
  if (typeof html !== "string" || !html.trim()) return "";
  const parser = new DOMParser();
  const doc = parser.parseFromString(html, "text/html");

  doc.body.querySelectorAll("*").forEach((node) => {
    if (!ALLOWED_DESCRIPTION_TAGS.has(node.tagName)) {
      node.replaceWith(...node.childNodes);
      return;
    }
    [...node.attributes].forEach((attr) => node.removeAttribute(attr.name));
  });

  return doc.body.innerHTML.trim();
}

export default function ProductPreviewDescription({ text, html }) {
  const safeHtml = sanitizeDescriptionHtml(html);
  if (safeHtml) {
    return (
      <div
        className="img-modal-preview-text img-modal-preview-text--html"
        dangerouslySetInnerHTML={{ __html: safeHtml }}
      />
    );
  }

  const cleanText = typeof text === "string" && text.trim() ? text.trim() : "No description provided yet.";

  return (
    <div className="img-modal-preview-text">
      <p>{cleanText}</p>
    </div>
  );
}
