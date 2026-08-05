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
  "U",
  "UL",
  "OL",
  "LI",
  "SPAN",
]);

const DESCRIPTION_SECTION_LABELS = new Set([
  "description",
  "recommendation",
  "feature",
  "features",
  "key feature",
  "key features",
  "design feature",
  "design features",
  "material",
  "materials",
  "material specification",
  "materials specification",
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

function repairLegacyDescriptionMarkup(html) {
  return String(html ?? "")
    .replace(
      /&lt;(\/?)(h|h[1-6]|p|br|strong|b|em|i|u|ul|ol|li)(?:\s*\/?)&gt;/gi,
      (_, closing, tag) => {
        const normalizedTag = tag.toLowerCase() === "h" ? "h4" : tag.toLowerCase();
        return `<${closing}${normalizedTag}>`;
      },
    )
    .replace(/<\/?h>/gi, (tag) => (tag.startsWith("</") ? "</h4>" : "<h4>"));
}

function normalizedSectionLabel(value) {
  return String(value ?? "")
    .trim()
    .replace(/^#{1,6}\s*/, "")
    .replace(/^(?:\*\*|__)([\s\S]*?)(?:\*\*|__)$/, "$1")
    .replace(/:$/, "")
    .trim()
    .toLowerCase();
}

function cleanSectionHeadingText(value) {
  return String(value ?? "")
    .trim()
    .replace(/^#{1,6}\s*/, "")
    .replace(/:$/, "")
    .trim();
}

function promoteMarkdownEmphasis(doc) {
  const textNodes = [];
  const collectTextNodes = (node) => {
    [...node.childNodes].forEach((child) => {
      if (child.nodeType === 3) textNodes.push(child);
      else collectTextNodes(child);
    });
  };
  collectTextNodes(doc.body);

  textNodes.forEach((textNode) => {
    const value = textNode.nodeValue || "";
    const pattern = /(\*\*|__)(.+?)\1/g;
    if (!pattern.test(value)) return;

    pattern.lastIndex = 0;
    const replacement = doc.createDocumentFragment();
    let cursor = 0;
    let match;
    while ((match = pattern.exec(value)) !== null) {
      if (match.index > cursor) replacement.appendChild(doc.createTextNode(value.slice(cursor, match.index)));
      const strong = doc.createElement("strong");
      strong.textContent = match[2];
      replacement.appendChild(strong);
      cursor = pattern.lastIndex;
    }
    if (cursor < value.length) replacement.appendChild(doc.createTextNode(value.slice(cursor)));
    textNode.replaceWith(replacement);
  });
}

function isBoldOnlySectionLine(line) {
  const meaningfulNodes = line.filter(
    (node) => node.nodeType !== 3 || Boolean(node.textContent.trim()),
  );
  if (meaningfulNodes.length !== 1) return false;
  const node = meaningfulNodes[0];
  const text = node.textContent.trim();
  return (
    (node.nodeName === "STRONG" || node.nodeName === "B") &&
    DESCRIPTION_SECTION_LABELS.has(normalizedSectionLabel(text))
  );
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
  const headingLines = lines.map(
    (line, index) => DESCRIPTION_SECTION_LABELS.has(labels[index]) || isBoldOnlySectionLine(line),
  );
  const listLines = lines.map((line) => /^[-•]\s+/.test(line.map((node) => node.textContent).join("").trim()));
  if (!headingLines.some(Boolean) && !listLines.some(Boolean)) return false;

  const replacement = doc.createDocumentFragment();
  let contentParagraph = null;
  let contentList = null;

  lines.forEach((line, index) => {
    if (headingLines[index]) {
      contentParagraph = null;
      contentList = null;
      const heading = doc.createElement("h4");
      heading.textContent = cleanSectionHeadingText(line.map((node) => node.textContent).join(""));
      replacement.appendChild(heading);
      return;
    }

    const hasContent = line.some((node) => node.textContent.trim() || node.nodeType === Node.ELEMENT_NODE);
    if (!hasContent) {
      contentParagraph = null;
      contentList = null;
      return;
    }

    if (listLines[index]) {
      contentParagraph = null;
      if (!contentList) {
        contentList = doc.createElement("ul");
        replacement.appendChild(contentList);
      }
      const item = doc.createElement("li");
      item.textContent = line.map((node) => node.textContent).join("").trim().replace(/^[-•]\s+/, "");
      contentList.appendChild(item);
      return;
    }

    contentList = null;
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
  const doc = parser.parseFromString(repairLegacyDescriptionMarkup(html), "text/html");

  doc.body.querySelectorAll("*").forEach((node) => {
    if (!ALLOWED_DESCRIPTION_TAGS.has(node.tagName)) {
      node.replaceWith(...node.childNodes);
      return;
    }
    [...node.attributes].forEach((attr) => node.removeAttribute(attr.name));
  });

  promoteMarkdownEmphasis(doc);

  doc.body.querySelectorAll("p").forEach((paragraph) => {
    if (promoteEmbeddedSectionLabels(doc, paragraph)) return;

    const label = normalizedSectionLabel(paragraph.textContent);
    if (!DESCRIPTION_SECTION_LABELS.has(label) && !isBoldOnlySectionLine([...paragraph.childNodes])) return;

    const heading = doc.createElement("h4");
    heading.textContent = cleanSectionHeadingText(paragraph.textContent);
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
