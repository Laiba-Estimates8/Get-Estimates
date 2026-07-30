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

const DESCRIPTION_SECTION_LABELS = new Set([
  "description",
  "feature",
  "features",
  "key feature",
  "key features",
  "design feature",
  "design features",
  "material",
  "materials",
  "finish",
  "finishes",
  "specification",
  "specifications",
  "dimension",
  "dimensions",
  "application",
  "applications",
  "suitability",
  "benefit",
  "benefits",
]);

function normalizedSectionLabel(value) {
  return String(value ?? "")
    .trim()
    .replace(/:$/, "")
    .trim()
    .toLowerCase();
}

function promoteEmbeddedSectionLabels(doc, paragraph) {
  const lines = [[]];
  [...paragraph.childNodes].forEach((node) => {
    if (node.nodeName === "BR") {
      lines.push([]);
      return;
    }
    lines[lines.length - 1].push(node);
  });

  const labels = lines.map((line) =>
    normalizedSectionLabel(line.map((node) => node.textContent).join("")),
  );
  if (!labels.some((label) => DESCRIPTION_SECTION_LABELS.has(label))) return false;

  const replacement = doc.createDocumentFragment();
  let contentParagraph = null;

  lines.forEach((line, index) => {
    const label = labels[index];
    if (DESCRIPTION_SECTION_LABELS.has(label)) {
      contentParagraph = null;
      const heading = doc.createElement("h4");
      heading.textContent = line
        .map((node) => node.textContent)
        .join("")
        .trim()
        .replace(/:$/, "");
      replacement.appendChild(heading);
      return;
    }

    const hasContent = line.some((node) => node.textContent.trim() || node.nodeType === Node.ELEMENT_NODE);
    if (!hasContent) {
      contentParagraph = null;
      return;
    }

    if (!contentParagraph) {
      contentParagraph = doc.createElement("p");
      replacement.appendChild(contentParagraph);
    } else {
      contentParagraph.appendChild(doc.createElement("br"));
    }
    line.forEach((node) => contentParagraph.appendChild(node));
  });

  paragraph.replaceWith(replacement);
  return true;
}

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

  doc.body.querySelectorAll("p").forEach((paragraph) => {
    if (promoteEmbeddedSectionLabels(doc, paragraph)) return;

    const label = normalizedSectionLabel(paragraph.textContent);
    if (!DESCRIPTION_SECTION_LABELS.has(label)) return;

    const heading = doc.createElement("h4");
    heading.textContent = paragraph.textContent.trim().replace(/:$/, "");
    paragraph.replaceWith(heading);
  });

  return doc.body.innerHTML.trim();
}

export default function ProductPreviewDescription({ text, html }) {
  const safeHtml = sanitizeDescriptionHtml(html);
  if (safeHtml) {
    const hasHeading = /<h[1-6](?:\s|>)/i.test(safeHtml);
    return (
      <section className="img-modal-preview-description-section">
        {!hasHeading ? <h4 className="img-modal-preview-description-heading">Description</h4> : null}
        <div
          className="img-modal-preview-text img-modal-preview-text--html"
          dangerouslySetInnerHTML={{ __html: safeHtml }}
        />
      </section>
    );
  }

  const cleanText = typeof text === "string" && text.trim() ? text.trim() : "No description provided yet.";

  return (
    <section className="img-modal-preview-description-section">
      <h4 className="img-modal-preview-description-heading">Description</h4>
      <div className="img-modal-preview-text">
        <p>{cleanText}</p>
      </div>
    </section>
  );
}
