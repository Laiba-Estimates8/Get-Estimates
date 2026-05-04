import fs from "fs";

const dartPath = new URL(
  "../../homeowner-app/lib/core/space_designer/space_designer_room_icons_base64.dart",
  import.meta.url,
);
const dart = fs.readFileSync(dartPath, "utf8");
const pairs = [
  ["kitchen", "kitchen"],
  ["living_room", "livingRoom"],
  ["bedroom", "bedroom"],
  ["home_office", "homeOffice"],
  ["bathroom", "bathroom"],
  ["dining_room", "diningRoom"],
  ["study_room", "studyRoom"],
  ["restaurant", "restaurant"],
  ["gaming_room", "gamingRoom"],
  ["attic", "attic"],
  ["toilet", "toilet"],
];
const lines = [];
for (const [id, dartName] of pairs) {
  const re = new RegExp(`static const String ${dartName} = '([^']+)';`);
  const m = dart.match(re);
  if (!m) throw new Error(`Missing ${dartName}`);
  lines.push(`  "${id}": "${m[1]}"`);
}
const out = `// Synced from apps/homeowner-app/lib/core/space_designer/space_designer_room_icons_base64.dart
// Regenerate: node scripts/gen-space-room-icons.mjs
function decodeSpaceRoomSvg(b64) {
  try {
    if (typeof atob === "function") return atob(b64);
  } catch {
    /* ignore */
  }
  return "";
}

const B64_BY_ROOM_ID = {
${lines.join(",\n")}
};

/** Room id -> raw SVG markup (same assets as homeowner Space Designer / Ceilings). */
export const DEFAULT_SPACE_DESIGNER_ROOM_ICON_SVG = Object.fromEntries(
  Object.entries(B64_BY_ROOM_ID).map(([roomId, b64]) => [roomId, decodeSpaceRoomSvg(b64)]),
);
`;
const outPath = new URL("../src/data/spaceDesignerRoomIconsFromApp.js", import.meta.url);
fs.mkdirSync(new URL("../src/data/", import.meta.url), { recursive: true });
fs.writeFileSync(outPath, out);
console.log("wrote", outPath.pathname, out.length);
