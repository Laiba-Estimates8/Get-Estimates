import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));

/**
 * vector_graphics' SVG compiler does not apply <style> class rules reliably;
 * shapes fall back to default black. Inline fills from .st0/.st1 etc. and
 * remove the <defs><style/></defs> block.
 */
function inlineSvgClassFills(xml) {
  const rules = [...xml.matchAll(/\.(st\d+)\s*\{\s*fill:\s*#([0-9a-fA-F]{3,8})/g)];
  if (rules.length === 0) return xml;
  for (const [, cls, hex] of rules) {
    const fill = `#${hex}`;
    xml = xml.split(`class="${cls}"`).join(`fill="${fill}"`);
  }
  xml = xml.replace(/<defs>\s*<style>[\s\S]*?<\/style>\s*<\/defs>\s*/g, "");
  return xml;
}

const srcPath = path.join(
  __dirname,
  "..",
  "lib",
  "core",
  "space_designer",
  "space_designer_room_icons_base64.dart",
);
const text = fs.readFileSync(srcPath, "utf8");
const re =
  /(\n  static const String \w+ = ')([^']+)(';)/g;
const out = text.replace(re, (match, pre, b64, post) => {
  const raw = Buffer.from(b64, "base64").toString("utf8");
  if (!raw.includes("<style>")) {
    return pre + b64 + post;
  }
  const fixed = inlineSvgClassFills(raw);
  return pre + Buffer.from(fixed, "utf8").toString("base64") + post;
});
fs.writeFileSync(srcPath, out);
console.log("Updated", srcPath);
