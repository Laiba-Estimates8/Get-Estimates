/**
 * Inlines Illustrator-exported `.stN { fill: ... }` (and optional `clip-path:`) into
 * element attributes so flutter_svg renders them (it skips `<style>` in `<defs>`).
 * Preserves other `<defs>` children (e.g. `<clipPath>`).
 * Usage: node tool_inline_illustrator_svg_fills.mjs <file.svg> [...]
 */
import fs from "fs";

function inlineSvg(xml) {
  const styleMatch = xml.match(/<style>([\s\S]*?)<\/style>/);
  if (!styleMatch) return { xml, rules: 0, clips: 0 };

  const css = styleMatch[1];
  const fillMap = new Map();
  let m;
  const fillRe = /\.(st\d+)\s*\{\s*fill:\s*([^;]+);/g;
  while ((m = fillRe.exec(css)) !== null) {
    fillMap.set(m[1], m[2].trim());
  }

  const clipMap = new Map();
  const clipRe = /\.(st\d+)\s*\{\s*clip-path:\s*([^;]+);/g;
  while ((m = clipRe.exec(css)) !== null) {
    clipMap.set(m[1], m[2].trim());
  }

  let out = xml.replace(/<style>[\s\S]*?<\/style>\s*/m, "");

  // Fill first (elements with Illustrator fill classes).
  out = out.replace(/<([a-zA-Z][a-zA-Z0-9:-]*) class="(st\d+)"/g, (full, tag, cls) => {
    const fill = fillMap.get(cls);
    if (!fill) return full;
    return `<${tag} fill="${fill}"`;
  });

  // clip-path only classes (e.g. .st537 { clip-path: url(#clippath); })
  out = out.replace(/<([a-zA-Z][a-zA-Z0-9:-]*) class="(st\d+)"/g, (full, tag, cls) => {
    const cp = clipMap.get(cls);
    if (!cp) return full;
    return `<${tag} clip-path="${cp}"`;
  });

  return { xml: out, rules: fillMap.size, clips: clipMap.size };
}

const files = process.argv.slice(2);
if (files.length === 0) {
  console.error("Usage: node tool_inline_illustrator_svg_fills.mjs <file.svg> [...]");
  process.exit(1);
}

for (const f of files) {
  const raw = fs.readFileSync(f, "utf8");
  const { xml, rules, clips } = inlineSvg(raw);
  fs.writeFileSync(f, xml, "utf8");
  console.log(`${f}: inlined ${rules} fill rules, ${clips} clip-path rules`);
}
