import type {LayoutPlanBriefInput} from "./layout_plan_pdf";

export interface PlanRect {x: number; y: number; width: number; depth: number}
export type RoomKind = "bedroom" | "bathroom" | "kitchen" | "living" | "dining" | "parking" | "stair" | "entry" | "terrace" | "hall" | "dressing" | "store" | "laundry" | "study" | "yard" | "open-below";
export interface PlanFurniture extends PlanRect {kind: "bed" | "sofa" | "table" | "chair" | "counter" | "sink" | "hob" | "shower" | "toilet" | "wardrobe" | "washer" | "car" | "stairs" | "paving"}
export interface PlanRoom extends PlanRect {
  id: string;
  label: string;
  kind: RoomKind;
  outdoor?: boolean;
  labelX: number;
  labelY: number;
  shortLabel?: boolean;
  furniture: PlanFurniture[];
}
export interface PlanOpening {
  from: string;
  to: string | null;
  kind: "door" | "open" | "gate" | "window";
  x: number;
  y: number;
  width: number;
  horizontal: boolean;
  inward: number;
  clearance?: PlanRect;
}
export interface LayoutFloorPlan {
  width: number;
  depth: number;
  rooms: PlanRoom[];
  openings: PlanOpening[];
  warnings: string[];
}
export class LayoutPlanFeasibilityError extends Error {
  constructor(message: string) {super(message); this.name = "LayoutPlanFeasibilityError";}
}
function count(total: number, floor: number, floors: number): number {
  return Math.floor(total / floors) + (floor < total % floors ? 1 : 0);
}
function overlap(a: PlanRect, b: PlanRect): boolean {
  return Math.min(a.x + a.width, b.x + b.width) - Math.max(a.x, b.x) > 0.01 && Math.min(a.y + a.depth, b.y + b.depth) - Math.max(a.y, b.y) > 0.01;
}

/** A bounded courtyard-and-suites template. Unsupported programs require manual planning, never compressed rooms. */
export function buildLayoutFloorPlan(brief: LayoutPlanBriefInput, floor: number): LayoutFloorPlan {
  const unit = brief.unit === "m" ? 0.3048 : 1;
  const plotWidth = Math.round(brief.width / unit * 1e6) / 1e6;
  const W = plotWidth - 6, D = Math.round(brief.depth / unit * 1e6) / 1e6;
  const beds = count(brief.bedrooms, floor, brief.floors);
  const baths = count(brief.bathrooms, floor, brief.floors);
  const kitchens = count(brief.kitchens, floor, brief.floors);
  if (plotWidth < 35 || plotWidth > 38 || D < 70 || D > 85 || beds !== 2 || baths > 2 || kitchens > 1 || brief.parking > 1) {
    throw new LayoutPlanFeasibilityError("This brief does not fit the reviewed courtyard template. Manual space planning is required; room sizes will not be compressed to fit.");
  }
  const commonDepth = Math.min(21, D - 47);
  const livingDepth = Math.min(11, commonDepth - 8);
  const privateStart = 16 + commonDepth, serviceStart = privateStart + 4, bedStart = serviceStart + 8, rearStart = bedStart + 14;
  const frontLeft = 11, stairX = W - 10, kitchenX = W - 13, half = W / 2;
  const rooms: PlanRoom[] = [];
  const openings: PlanOpening[] = [];
  const add = (id: string, label: string, kind: RoomKind, x: number, y: number, width: number, depth: number, labelX: number, labelY: number, outdoor = false, shortLabel = false): PlanRoom => {
    const room = {id, label, kind, x, y, width, depth, labelX, labelY, outdoor, shortLabel, furniture: [] as PlanFurniture[]};
    rooms.push(room); return room;
  };
  const item = (room: PlanRoom, kind: PlanFurniture["kind"], x: number, y: number, width: number, depth: number) => room.furniture.push({kind, x, y, width, depth});
  const room = (id: string) => rooms.find(r => r.id === id)!;
  const connect = (from: string, to: string, kind: PlanOpening["kind"] = "door", center?: number, span = 2.75, into = to) => {
    const a = room(from), b = room(to);
    let horizontal = false, x = 0, y = 0, min = 0, max = 0;
    const eq = (v: number, w: number) => Math.abs(v - w) < 0.001;
    if (eq(a.y + a.depth, b.y) || eq(b.y + b.depth, a.y)) {
      horizontal = true; y = eq(a.y + a.depth, b.y) ? b.y : a.y; min = Math.max(a.x, b.x); max = Math.min(a.x + a.width, b.x + b.width);
    } else if (eq(a.x + a.width, b.x) || eq(b.x + b.width, a.x)) {
      x = eq(a.x + a.width, b.x) ? b.x : a.x; min = Math.max(a.y, b.y); max = Math.min(a.y + a.depth, b.y + b.depth);
    } else throw new Error(`Non-adjacent spaces: ${from}/${to}`);
    const length = Math.min(span, max - min - 1);
    if (length < 2.5) throw new LayoutPlanFeasibilityError(`Insufficient access width: ${from}/${to}`);
    const middle = Math.max(min + 0.5 + length / 2, Math.min(max - 0.5 - length / 2, center ?? (min + max) / 2));
    if (horizontal) x = middle - length / 2; else y = middle - length / 2;
    const target = room(into);
    const inward = horizontal ? (target.y >= y - 0.001 ? 1 : -1) : (target.x >= x - 0.001 ? 1 : -1);
    const clearance = kind === "door" ? (horizontal ? {x, y: inward > 0 ? y : y - length, width: length, depth: length} : {x: inward > 0 ? x : x - length, y, width: length, depth: length}) : undefined;
    openings.push({from, to, kind, x, y, width: length, horizontal, inward, clearance});
  };
  const exterior = (id: string, edge: "bottom" | "top" | "left" | "right", kind: PlanOpening["kind"], center: number, width: number, inward = 1) => {
    const r = room(id), horizontal = edge === "bottom" || edge === "top";
    const x = horizontal ? center - width / 2 : edge === "left" ? r.x : r.x + r.width;
    const y = horizontal ? (edge === "bottom" ? r.y : r.y + r.depth) : center - width / 2;
    const clearance = kind === "door" ? (horizontal ? {x, y: inward > 0 ? y : y - width, width, depth: width} : {x: inward > 0 ? x : x - width, y, width, depth: width}) : undefined;
    openings.push({from: id, to: null, kind, x, y, width, horizontal, inward, clearance});
  };

  const parking = add("front-left", floor === 0 && brief.parking > 0 ? "Parking (1)" : "Front terrace", floor === 0 && brief.parking > 0 ? "parking" : "terrace", 0, 0, frontLeft, 16, floor === 0 && brief.parking > 0 ? 9 : 5.5, floor === 0 && brief.parking > 0 ? 13 : 14.5, true, true);
  if (parking.kind === "parking") item(parking, "car", 1, 0.75, 6, 14);
  const porch = add("porch", floor === 0 ? "Porch" : "Balcony", "terrace", frontLeft, 0, stairX - frontLeft, 8, (frontLeft + stairX) / 2, 5.2, true, true);
  if (floor === 0) item(porch, "paving", (frontLeft + stairX) / 2 - 2, 0.5, 4, 6);
  const foyer = add("foyer", floor === 0 ? "Entrance lobby" : "Upper landing", "entry", frontLeft, 8, stairX - frontLeft, 8, (frontLeft + stairX) / 2, 14.6, false, true);
  item(foyer, "wardrobe", stairX - 1.5, 8.5, 1.25, 3);
  const stair = add("stair", "Stair", "stair", stairX, 0, 7, 16, stairX + 3.5, 2.2, false, true);
  item(stair, "stairs", stairX + 0.5, 3, 6, 9.5);
  add("airwell", floor === 0 ? "Open strip" : "Open below", floor === 0 ? "yard" : "open-below", stairX + 7, 0, 3, 16, stairX + 8.5, 8, true, true);
  const living = add("living", floor === 0 ? "Living room" : "Family lounge", "living", 0, 16, kitchenX, livingDepth, kitchenX * 0.64, 16 + livingDepth - 2);
  item(living, "sofa", 1, 17, 3, 7); item(living, "table", 6, 18, 2.5, 3.5);
  const dining = add("dining", floor === 0 ? "Dining room" : "Family dining", "dining", 0, 16 + livingDepth, kitchenX, commonDepth - livingDepth, kitchenX - 4, 16 + livingDepth + 4.7);
  item(dining, "table", 1.5, 16 + livingDepth + 2.4, 6, 3);
  for (const offset of [0.6, 3.8]) {
    item(dining, "chair", 1.5 + offset, 16 + livingDepth + 0.9, 1.4, 1.4);
    item(dining, "chair", 1.5 + offset, 16 + livingDepth + 5.5, 1.4, 1.4);
  }
  const kitchen = add("kitchen", kitchens ? "Kitchen" : "Study", kitchens ? "kitchen" : "study", kitchenX, 16, 13, 13, kitchenX + 6, 24.7);
  if (kitchens) {
    item(kitchen, "counter", W - 2, 16, 2, 13); item(kitchen, "counter", kitchenX, 16, 11, 2);
    item(kitchen, "sink", kitchenX + 5, 16.25, 2, 1.5); item(kitchen, "hob", W - 1.75, 21, 1.5, 2);
  } else {item(kitchen, "table", W - 7, 17, 5, 2.5); item(kitchen, "chair", W - 5.5, 20, 1.5, 1.5);}
  const pantry = add("store", kitchens ? "Pantry" : "Linen store", "store", kitchenX, 29, 7, privateStart - 29, kitchenX + 3.5, privateStart - 3, false, true);
  item(pantry, "wardrobe", kitchenX + 0.5, privateStart - 2, 6, 1.5);
  const laundry = add("laundry", "Laundry", "laundry", W - 6, 29, 6, privateStart - 29, W - 3, 32.9, false, true);
  item(laundry, "washer", W - 5.5, 29.25, 2.5, 2.5);
  add("hall", "Private hall", "hall", 0, privateStart, W, 4, W * 0.23, privateStart + 2.6, false, true);
  for (let i = 0; i < 2; i++) {
    const x = i === 0 ? 0 : W - 6;
    const service = add(`bath-${i}`, i < baths ? `Bath ${Array.from({length: floor}, (_, f) => count(brief.bathrooms, f, brief.floors)).reduce((a, b) => a + b, 0) + i + 1}` : "Storage", i < baths ? "bathroom" : "store", x, serviceStart, 6, 8, x + 3, serviceStart + 3.8, false, true);
    if (i < baths) {
      item(service, "shower", x + 0.25, serviceStart + 4.75, 3, 3);
      item(service, "toilet", x + 4, serviceStart + 5, 1.75, 2.5);
      item(service, "sink", x + 4.25, serviceStart + 0.5, 1.5, 1.5);
    } else item(service, "wardrobe", x + 0.5, serviceStart + 5.5, 5, 2);
    const dx = i === 0 ? 6 : half, dw = half - 6;
    const dressing = add(`dress-${i}`, "Dressing", "dressing", dx, serviceStart, dw, 8, dx + dw / 2, serviceStart + 4.8, false, true);
    item(dressing, "wardrobe", i === 0 ? dx + 0.25 : dx + dw - 2.25, serviceStart + 1, 2, 6);
    const bedX = i * half;
    const start = Array.from({length: floor}, (_, f) => count(brief.bedrooms, f, brief.floors)).reduce((a, b) => a + b, 0);
    const bed = add(`bed-${i}`, `Bedroom ${start + i + 1}`, "bedroom", bedX, bedStart, half, 14, i === 0 ? bedX + half - 4 : bedX + 4, bedStart + 9);
    const bx = i === 0 ? bedX + 2 : bedX + half - 5.25;
    item(bed, "bed", bx, bedStart + 7, 5, 6.5);
    item(bed, "table", i === 0 ? bx + 5.5 : bx - 2, bedStart + 11.5, 1.5, 1.5);
  }
  add("rear", floor === 0 ? "Rear garden" : "Open to rear garden", floor === 0 ? "yard" : "open-below", 0, rearStart, W, D - rearStart, W / 2, rearStart + (D - rearStart) * 0.72, true, true);

  add("side-left", "Side open strip", floor === 0 ? "yard" : "open-below", -3, 0, 3, D, -1.5, D / 2, true, true);
  add("side-right", "Side open strip", floor === 0 ? "yard" : "open-below", W, 0, 3, D, W + 1.5, D / 2, true, true);
  connect("front-left", "porch", "open", 4.5, 5);
  connect("porch", "foyer", "door", (frontLeft + stairX) / 2, 4);
  connect("foyer", "living", "open", (frontLeft + stairX) / 2, 5);
  connect("foyer", "stair", "door", 14, 2.75);
  if (floor > 0) connect("front-left", "foyer", "door", 12.5, 2.75, "front-left");
  connect("living", "dining", "open", kitchenX / 2, kitchenX - 2);
  connect("living", "kitchen", "door", 22, 2.75);
  connect("dining", "hall", "door", W / 2, 3.25, "dining");
  connect("kitchen", "store", "door", kitchenX + 3.5, 2.75);
  connect("laundry", "hall", "door", W - 3, 2.75, "laundry");
  for (let i = 0; i < 2; i++) {
    connect("hall", `bath-${i}`, "door", (i === 0 ? 0 : W - 6) + 2.5, 2.75);
    connect("hall", `dress-${i}`, "open", i === 0 ? (6 + half) / 2 : (half + W - 6) / 2, 3.5);
    connect(`dress-${i}`, `bed-${i}`, "door", i === 0 ? (6 + half) / 2 : (half + W - 6) / 2, 3.25);
    exterior(`bed-${i}`, "top", "window", i === 0 ? half - 5 : half + 7, i === 0 ? 4 : 3.5);
    exterior(`bath-${i}`, i === 0 ? "left" : "right", "window", serviceStart + 6, 2);
  }
  if (floor === 0) {
    exterior("front-left", "bottom", brief.parking > 0 ? "gate" : "open", 5.5, 9);
    exterior("porch", "bottom", "gate", (frontLeft + stairX) / 2, 4);
    exterior("airwell", "bottom", "open", W - 1.5, 2.5);
    exterior("side-left", "bottom", "open", -1.5, 2.5);
    exterior("side-right", "bottom", "open", W + 1.5, 2.5);
    connect("side-left", "rear", "open", D - 3.5, 5);
    connect("rear", "side-right", "open", D - 3.5, 5);
    connect("airwell", "side-right", "open", 8, 5);
    connect("bed-1", "rear", "door", half + 3, 3.25, "rear");
  }
  exterior("laundry", "right", "window", 33, 2);
  exterior("stair", "right", "window", 8, 4);
  exterior("living", "left", "window", 22, 5);
  exterior("dining", "left", "window", privateStart - 5, 4);
  exterior("kitchen", "right", "window", 24.5, 4);
  for (const r of rooms) for (const f of r.furniture) {
    if (f.x < r.x || f.y < r.y || f.x + f.width > r.x + r.width + 0.01 || f.y + f.depth > r.y + r.depth + 0.01) throw new LayoutPlanFeasibilityError(`Furniture does not fit ${r.label}.`);
    for (const o of openings) if (o.clearance && overlap(f, o.clearance)) throw new LayoutPlanFeasibilityError(`Door clearance obstructed in ${r.label}.`);
  }
  const convertRect = (r: PlanRect) => ({x: (r.x + 3) * unit, y: r.y * unit, width: r.width * unit, depth: r.depth * unit});
  return {
    width: brief.width, depth: brief.depth,
    rooms: rooms.map(r => ({...r, ...convertRect(r), labelX: (r.labelX + 3) * unit, labelY: r.labelY * unit, furniture: r.furniture.map(f => ({...f, ...convertRect(f)}))})),
    openings: openings.map(o => ({...o, x: (o.x + 3) * unit, y: o.y * unit, width: o.width * unit, clearance: o.clearance ? convertRect(o.clearance) : undefined})),
    warnings: ["Proposed 3 ft side strips and rear open area require site/bylaw verification."],
  };
}
