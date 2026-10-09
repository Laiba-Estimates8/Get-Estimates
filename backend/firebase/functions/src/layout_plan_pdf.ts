/** Builds an intentionally schematic, rule-based residential layout concept PDF. */
export interface LayoutPlanBriefInput {
  city: string;
  width: number;
  depth: number;
  unit: "ft" | "m";
  roadSide: string;
  floors: number;
  bedrooms: number;
  bathrooms: number;
  kitchens: number;
  parking: number;
  household: number;
  preferences?: string;
}

const PAGE_WIDTH = 595;
const PAGE_HEIGHT = 842;
const AUTO_VERSION = "rule-based-concept-v1";

function clean(value: unknown, max = 120): string {
  return String(value ?? "")
    .normalize("NFKD")
    .replace(/[×]/g, "x")
    .replace(/[–—]/g, "-")
    .replace(/[’‘]/g, "'")
    .replace(/[^\x20-\x7e]/g, "")
    .replace(/\s+/g, " ")
    .trim()
    .slice(0, max);
}

function escapePdf(value: string): string {
  return clean(value).replace(/([\\()])/g, "\\$1");
}

function text(commands: string[], value: string, x: number, y: number,
  size = 10, bold = false, centered = false): void {
  const safe = escapePdf(value);
  const width = safe.length * size * (bold ? 0.54 : 0.5);
  const left = centered ? x - width / 2 : x;
  commands.push(`BT /${bold ? "F2" : "F1"} ${size} Tf 1 0 0 1 ${left.toFixed(2)} ${y.toFixed(2)} Tm (${safe}) Tj ET`);
}

function line(commands: string[], x1: number, y1: number, x2: number, y2: number,
  width = 0.8): void {
  commands.push(`${width} w ${x1.toFixed(2)} ${y1.toFixed(2)} m ${x2.toFixed(2)} ${y2.toFixed(2)} l S`);
}

function countForFloor(total: number, floor: number, floors: number): number {
  return Math.floor(total / floors) + (floor < total % floors ? 1 : 0);
}

function roomsForFloor(brief: LayoutPlanBriefInput, floor: number): string[] {
  const rooms: string[] = [];
  const bedroomCount = countForFloor(brief.bedrooms, floor, brief.floors);
  const bathCount = countForFloor(brief.bathrooms, floor, brief.floors);
  const kitchenCount = countForFloor(brief.kitchens, floor, brief.floors);
  if (floor === 0) {
    rooms.push("Entry / foyer", "Living area", "Dining area");
  }
  if (bedroomCount > 0) {
    const start = Array.from({length: floor}, (_, i) => countForFloor(brief.bedrooms, i, brief.floors)).reduce((a, b) => a + b, 0) + 1;
    rooms.push(bedroomCount === 1 ? `Bedroom ${start}` : `Bedrooms ${start}-${start + bedroomCount - 1}`);
  }
  if (bathCount > 0) rooms.push(bathCount === 1 ? "Bathroom" : `${bathCount} bathrooms`);
  if (kitchenCount > 0) rooms.push(kitchenCount === 1 ? "Kitchen" : `${kitchenCount} kitchens`);
  if (floor === 0 && brief.parking > 0) {
    rooms.push(brief.parking === 1 ? "Parking" : `${brief.parking} parking bays`);
  }
  rooms.push(floor === 0 ? "Stair / circulation" : "Stair / landing");
  if (floor > 0) rooms.push("Family lounge");
  return rooms;
}

function pageContent(brief: LayoutPlanBriefInput, floor: number): string {
  const commands: string[] = ["1 J 1 j", "0.12 G 0.12 g"];
  const city = clean(brief.city, 60) || "Home";
  text(commands, "GET ESTIMATES | AUTOMATIC LAYOUT CONCEPT", 42, 800, 15, true);
  text(commands, `Floor ${floor + 1} of ${brief.floors}`, 553, 800, 10, true, true);
  line(commands, 42, 786, 553, 786, 1.2);
  text(commands, `${city} - preliminary room arrangement`, 42, 764, 12, true);
  text(commands, `Plot: ${brief.width} x ${brief.depth} ${brief.unit} | Road-facing: ${clean(brief.roadSide, 24)}`, 42, 744, 9);
  text(commands, `Household: ${brief.household} | Requested floors: ${brief.floors}`, 42, 728, 9);
  if (brief.preferences) text(commands, `Preference: ${clean(brief.preferences, 90)}`, 42, 710, 8);

  const rooms = roomsForFloor(brief, floor);
  const availableWidth = 430;
  const availableHeight = 490;
  const scale = Math.min(availableWidth / brief.width, availableHeight / brief.depth);
  const plotWidth = brief.width * scale;
  const plotHeight = brief.depth * scale;
  const x = (PAGE_WIDTH - plotWidth) / 2;
  const y = 166 + (availableHeight - plotHeight) / 2;
  const columns = Math.max(1, Math.min(3, Math.ceil(Math.sqrt(rooms.length * brief.width / brief.depth))));
  const rows = Math.ceil(rooms.length / columns);
  const cellWidth = plotWidth / columns;
  const cellHeight = plotHeight / rows;

  text(commands, `${brief.width} ${brief.unit}`, PAGE_WIDTH / 2, y + plotHeight + 16, 9, false, true);
  text(commands, `${brief.depth} ${brief.unit}`, x + plotWidth + 12, y + plotHeight / 2, 9, false, true);
  commands.push("0.96 g");
  commands.push(`${x.toFixed(2)} ${y.toFixed(2)} ${plotWidth.toFixed(2)} ${plotHeight.toFixed(2)} re f`);
  commands.push("0.12 G 0.12 g 1.4 w");
  commands.push(`${x.toFixed(2)} ${y.toFixed(2)} ${plotWidth.toFixed(2)} ${plotHeight.toFixed(2)} re S`);
  for (let column = 1; column < columns; column++) {
    line(commands, x + column * cellWidth, y, x + column * cellWidth, y + plotHeight, 1);
  }
  for (let row = 1; row < rows; row++) {
    line(commands, x, y + row * cellHeight, x + plotWidth, y + row * cellHeight, 1);
  }
  rooms.forEach((room, index) => {
    const column = index % columns;
    const rowFromBottom = rows - 1 - Math.floor(index / columns);
    const centerX = x + column * cellWidth + cellWidth / 2;
    const centerY = y + rowFromBottom * cellHeight + cellHeight / 2;
    const size = Math.max(7, Math.min(11, cellHeight / 5));
    text(commands, room, centerX, centerY - size / 3, size, true, true);
  });

  if (brief.roadSide !== "Not sure") {
    const side = brief.roadSide;
    if (side === "North") {
      line(commands, x, y + plotHeight + 28, x + plotWidth, y + plotHeight + 28, 1.4);
      text(commands, "ROAD", PAGE_WIDTH / 2, y + plotHeight + 33, 8, true, true);
    } else if (side === "South") {
      line(commands, x, y - 26, x + plotWidth, y - 26, 1.4);
      text(commands, "ROAD", PAGE_WIDTH / 2, y - 20, 8, true, true);
    } else if (side === "East") {
      line(commands, x + plotWidth + 31, y, x + plotWidth + 31, y + plotHeight, 1.4);
      text(commands, "ROAD", x + plotWidth + 35, y + plotHeight / 2, 8, true, true);
    } else if (side === "West") {
      line(commands, x - 31, y, x - 31, y + plotHeight, 1.4);
      text(commands, "ROAD", x - 27, y + plotHeight / 2, 8, true, true);
    }
  }

  line(commands, 42, 100, 553, 100, 0.8);
  text(commands, `Concept version ${AUTO_VERSION}`, 42, 82, 8);
  text(commands, "Automatically generated from your brief. Room blocks are schematic and not construction drawings.", 42, 66, 8);
  text(commands, "Confirm dimensions, structure, ventilation, setbacks and local approvals with a qualified architect/engineer.", 42, 52, 8);
  return commands.join("\n");
}

/** Returns a self-contained, multi-page PDF with one schematic page per floor. */
export function buildLayoutConceptPdf(brief: LayoutPlanBriefInput): Buffer {
  const pageStreams = Array.from({length: brief.floors}, (_, floor) => pageContent(brief, floor));
  const pageObjectIds = pageStreams.map((_, index) => 4 + index * 2);
  const objects: string[] = [
    "<< /Type /Catalog /Pages 2 0 R >>",
    `<< /Type /Pages /Kids [${pageObjectIds.map((id) => `${id} 0 R`).join(" ")}] /Count ${pageStreams.length} >>`,
    "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
    "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>",
  ];
  pageStreams.forEach((stream, index) => {
    const pageId = pageObjectIds[index];
    const contentId = pageId + 1;
    objects.push(`<< /Type /Page /Parent 2 0 R /MediaBox [0 0 ${PAGE_WIDTH} ${PAGE_HEIGHT}] /Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> /Contents ${contentId} 0 R >>`);
    objects.push(`<< /Length ${Buffer.byteLength(stream, "ascii")} >>\nstream\n${stream}\nendstream`);
  });

  let pdf = "%PDF-1.4\n";
  const offsets = [0];
  objects.forEach((object, index) => {
    offsets.push(Buffer.byteLength(pdf, "ascii"));
    pdf += `${index + 1} 0 obj\n${object}\nendobj\n`;
  });
  const xrefOffset = Buffer.byteLength(pdf, "ascii");
  pdf += `xref\n0 ${objects.length + 1}\n0000000000 65535 f \n`;
  for (const offset of offsets.slice(1)) pdf += `${String(offset).padStart(10, "0")} 00000 n \n`;
  pdf += `trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n${xrefOffset}\n%%EOF\n`;
  return Buffer.from(pdf, "ascii");
}

export const AUTO_LAYOUT_VERSION_ID = AUTO_VERSION;
