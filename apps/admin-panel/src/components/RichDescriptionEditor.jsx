import { useCallback, useEffect, useRef } from "react";

const ALLOWED_TAGS = new Set([
  "H1", "H2", "H3", "H4", "H5", "H6", "P", "BR", "STRONG", "B",
  "EM", "I", "U", "UL", "OL", "LI", "SPAN",
]);

function sanitizeRichDescriptionHtml(html) {
  if (typeof html !== "string" || !html.trim()) return "";
  const parser = new DOMParser();
  const doc = parser.parseFromString(html, "text/html");
  doc.body.querySelectorAll("*").forEach((node) => {
    if (!ALLOWED_TAGS.has(node.tagName)) {
      node.replaceWith(...node.childNodes);
      return;
    }
    [...node.attributes].forEach((attribute) => node.removeAttribute(attribute.name));
  });
  return doc.body.innerHTML.trim();
}

function plainTextToHtml(text) {
  const value = String(text ?? "").trim();
  if (!value) return "";
  const doc = document.implementation.createHTMLDocument("");
  return value
    .split(/\n{2,}/)
    .map((part) => part.trim())
    .filter(Boolean)
    .map((part) => {
      const paragraph = doc.createElement("p");
      part.split("\n").forEach((line, index) => {
        if (index) paragraph.appendChild(doc.createElement("br"));
        paragraph.appendChild(doc.createTextNode(line));
      });
      return paragraph.outerHTML;
    })
    .join("");
}

function editorText(element) {
  return String(element?.innerText ?? "")
    .replace(/\u00a0/g, " ")
    .replace(/\n{3,}/g, "\n\n")
    .trim();
}

const TOOLBAR_ACTIONS = [
  { command: "bold", label: "B", title: "Bold", className: "font-black" },
  { command: "italic", label: "I", title: "Italic", className: "italic" },
  { command: "underline", label: "U", title: "Underline", className: "underline" },
  { command: "insertUnorderedList", label: "• List", title: "Bulleted list" },
  { command: "insertOrderedList", label: "1. List", title: "Numbered list" },
  { command: "formatBlock", value: "h3", label: "Heading", title: "Section heading" },
  { command: "formatBlock", value: "p", label: "Paragraph", title: "Paragraph" },
];

export default function RichDescriptionEditor({ html, text, className = "", onChange }) {
  const editorRef = useRef(null);
  const lastHtmlRef = useRef("");
  const selectionRef = useRef(null);
  const sourceHtml = sanitizeRichDescriptionHtml(html) || plainTextToHtml(text);

  useEffect(() => {
    const editor = editorRef.current;
    if (!editor || lastHtmlRef.current === sourceHtml) return;
    editor.innerHTML = sourceHtml;
    lastHtmlRef.current = sourceHtml;
  }, [sourceHtml]);

  const emitChange = useCallback(() => {
    const editor = editorRef.current;
    if (!editor) return;
    const nextHtml = sanitizeRichDescriptionHtml(editor.innerHTML);
    if (nextHtml !== editor.innerHTML.trim()) editor.innerHTML = nextHtml;
    lastHtmlRef.current = nextHtml;
    onChange({ description: editorText(editor), descriptionHtml: nextHtml });
  }, [onChange]);

  const captureSelection = () => {
    const editor = editorRef.current;
    const selection = window.getSelection();
    if (!editor || !selection?.rangeCount) return;
    const range = selection.getRangeAt(0);
    if (!editor.contains(range.commonAncestorContainer)) return;
    selectionRef.current = range.cloneRange();
  };

  const applyFormat = (command, value) => {
    const editor = editorRef.current;
    if (!editor) return;
    editor.focus();
    if (selectionRef.current) {
      const selection = window.getSelection();
      selection.removeAllRanges();
      selection.addRange(selectionRef.current);
    }
    const selection = window.getSelection();
    if (!selection?.rangeCount) return;
    const range = selection.getRangeAt(0);
    if (range.collapsed || !editor.contains(range.commonAncestorContainer)) return;

    if (["bold", "italic", "underline"].includes(command)) {
      const tagName = command === "bold" ? "strong" : command === "italic" ? "em" : "u";
      const wrapper = document.createElement(tagName);
      wrapper.appendChild(range.extractContents());
      range.insertNode(wrapper);
      range.selectNodeContents(wrapper);
    } else if (["insertUnorderedList", "insertOrderedList"].includes(command)) {
      const list = document.createElement(command === "insertOrderedList" ? "ol" : "ul");
      String(range.toString() || "")
        .split(/\n+/)
        .map((line) => line.trim())
        .filter(Boolean)
        .forEach((line) => {
          const item = document.createElement("li");
          item.textContent = line;
          list.appendChild(item);
        });
      if (!list.childNodes.length) return;
      range.deleteContents();
      range.insertNode(list);
      range.selectNodeContents(list);
    } else if (command === "formatBlock") {
      const block = document.createElement(value === "h3" ? "h3" : "p");
      block.appendChild(range.extractContents());
      range.insertNode(block);
      range.selectNodeContents(block);
    }
    selection.removeAllRanges();
    selection.addRange(range);
    captureSelection();
    emitChange();
  };

  return (
    <div className="overflow-hidden rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-glass-strong)] focus-within:border-[var(--admin-accent)]">
      <div className="flex flex-wrap gap-1 border-b border-[var(--admin-border)] bg-black/[0.025] p-2" role="toolbar" aria-label="Description formatting">
        {TOOLBAR_ACTIONS.map((action) => (
          <button
            key={`${action.command}-${action.value || ""}`}
            type="button"
            className={`min-h-8 rounded-lg border border-[var(--admin-border)] bg-white px-2.5 text-xs font-semibold text-[var(--admin-text)] hover:border-[var(--admin-accent)] ${action.className || ""}`}
            title={action.title}
            aria-label={action.title}
            onMouseDown={(event) => {
              event.preventDefault();
              applyFormat(action.command, action.value);
            }}
          >
            {action.label}
          </button>
        ))}
      </div>
      <div
        ref={editorRef}
        className={`admin-rich-description-editor min-h-36 max-h-80 overflow-auto px-4 py-3 text-sm leading-6 text-[var(--admin-text)] outline-none [&_h3]:mb-2 [&_h3]:mt-3 [&_h3]:font-bold [&_ol]:list-decimal [&_ol]:pl-6 [&_p]:mb-3 [&_u]:underline [&_ul]:list-disc [&_ul]:pl-6 ${className}`}
        contentEditable
        role="textbox"
        aria-label="Description"
        aria-multiline="true"
        data-placeholder="Describe the key features, materials, and suitability of the design..."
        onInput={emitChange}
        onBlur={emitChange}
        onKeyUp={captureSelection}
        onMouseUp={captureSelection}
        onSelect={captureSelection}
        suppressContentEditableWarning
      />
    </div>
  );
}
