const SECTION_RULES = [
  { title: "Material", pattern: /\bmaterials?\b/i },
  { title: "Specification", pattern: /\bspecifications?\b|\bgauge\b|\bsections?\b/i },
  { title: "Features", pattern: /\bfeatures?\b/i },
  { title: "Finish", pattern: /\bfinish(?:es)?\b|\bpaint\b|\bpolish\b|\blaminate\b|\bpowder coating\b|\btexture\b/i },
  { title: "Usage", pattern: /\buseful\b|\bsuitable\b|\bcustomers?\b|\bpractical product option\b/i },
  { title: "Recommendation", pattern: /\brecommend(?:ed|ation|ations)?\b/i },
];

function splitPreviewSentences(text) {
  return text
    .split(/(?<=[.!?])\s+/)
    .map((sentence) => sentence.trim())
    .filter(Boolean);
}

function getSectionTitle(sentence, index) {
  if (index === 0) return "Description";
  return SECTION_RULES.find((rule) => rule.pattern.test(sentence))?.title || "Description";
}

function buildDescriptionSections(text) {
  const sentences = splitPreviewSentences(text);
  if (!sentences.length) return [];

  return sentences.reduce((sections, sentence, index) => {
    const title = getSectionTitle(sentence, index);
    const existing = sections.find((section) => section.title === title);
    if (existing) {
      existing.body = `${existing.body} ${sentence}`;
      return sections;
    }
    sections.push({ title, body: sentence });
    return sections;
  }, []);
}

export default function ProductPreviewDescription({ text }) {
  const fallbackText = "No description provided yet.";
  const cleanText = typeof text === "string" && text.trim() ? text.trim() : fallbackText;
  const sections = buildDescriptionSections(cleanText);

  return (
    <div className="img-modal-preview-text">
      {sections.map((section, index) => (
        <section key={`${section.title}-${index}`} className="img-modal-preview-description-section">
          <h4 className="img-modal-preview-description-heading">{section.title}</h4>
          <p>{section.body}</p>
        </section>
      ))}
    </div>
  );
}
