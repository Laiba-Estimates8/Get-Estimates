import {buildLayoutFloorPlan, PlanRoom, PlanFurniture} from "./layout_plan_geometry";
import {buildArchitecturalWalls, buildArchitecturalDimensionChains} from "./layout_plan_drawing";

/** Builds a dimensioned, rule-based residential floor-plan concept PDF. */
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

const PAGE_WIDTH = 842;
const PAGE_HEIGHT = 595;
const DRAWING_WIDTH = 595;
const AUTO_VERSION = "rule-based-concept-v7";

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

function rect(c: string[], x: number, y: number, w: number, h: number, fill = false): void {
  c.push(`${x.toFixed(2)} ${y.toFixed(2)} ${w.toFixed(2)} ${h.toFixed(2)} re ${fill ? "f" : "S"}`);
}

function ellipse(c: string[], x: number, y: number, rx: number, ry: number): void {
  const k = 0.55228475;
  c.push(`${x + rx} ${y} m ${x + rx} ${y + ry * k} ${x + rx * k} ${y + ry} ${x} ${y + ry} c ${x - rx * k} ${y + ry} ${x - rx} ${y + ry * k} ${x - rx} ${y} c ${x - rx} ${y - ry * k} ${x - rx * k} ${y - ry} ${x} ${y - ry} c ${x + rx * k} ${y - ry} ${x + rx} ${y - ry * k} ${x + rx} ${y} c S`);
}

function dimension(value: number, unit: "ft" | "m"): string {
  if (unit === "m") return `${Number(value.toFixed(2))} m`;
  const inches = Math.round(value * 12);
  return `${Math.floor(inches / 12)}'${inches % 12}"`;
}

function dim(c: string[], a: number, b: number, at: number, label: string, vertical = false, size = 6): void {
  c.push("0.55 G 0.35 g");
  if (vertical) {
    line(c, at, a, at, b, 0.35);
    for (const y of [a, b]) line(c, at - 3, y - 2, at + 3, y + 2, 0.4);
    const y = (a + b) / 2 - label.length * size * 0.25;
    c.push(`BT /F1 ${size} Tf 0 1 -1 0 ${(at - 5).toFixed(2)} ${y.toFixed(2)} Tm (${escapePdf(label)}) Tj ET`);
  } else {
    line(c, a, at, b, at, 0.35);
    for (const x of [a, b]) line(c, x - 2, at - 3, x + 2, at + 3, 0.4);
    if (label) text(c, label, (a + b) / 2, at + 4, size, false, true);
  }
}

function door(c: string[], x: number, y: number, d: number, inward: number, wall: number, horizontal = false): void {
  // Cut the wall first; the leaf and quarter-circle swing show actual access.
  c.push("1 G");
  line(c, x, y, horizontal ? x + d : x, horizontal ? y : y + d, wall + 1.5);
  c.push("0.4 G");
  if (horizontal) {
    line(c, x, y, x, y + inward * d, 0.6);
    c.push(`0.45 w ${x + d} ${y} m ${x + d} ${y + inward * d * 0.5523} ${x + d * 0.5523} ${y + inward * d} ${x} ${y + inward * d} c S`);
  } else {
    line(c, x, y, x + inward * d, y, 0.6);
    c.push(`0.45 w ${x} ${y + d} m ${x + inward * d * 0.5523} ${y + d} ${x + inward * d} ${y + d * 0.5523} ${x + inward * d} ${y} c S`);
  }
}

function furniture(c: string[], f: PlanFurniture, x: number, y: number, scale: number): void {
  const fx = x + f.x * scale, fy = y + f.y * scale, w = f.width * scale, h = f.depth * scale;
  if (f.kind === "paving") {
    c.push("0.75 G 0.3 w [2 2] 0 d");
    rect(c, fx, fy, w, h);
    c.push("[] 0 d 0.25 G");
    const cx = fx + w / 2, top = fy + h * 0.5;
    line(c, cx, fy + 2, cx, top, 0.7);
    line(c, cx, top, cx - 3, top - 5, 0.7);
    line(c, cx, top, cx + 3, top - 5, 0.7);
    return;
  }
  c.push("0.52 G 0.35 w");
  if (f.kind === "chair") {
    ellipse(c,fx+w/2,fy+h/2,w*0.46,h*0.46);
    line(c,fx+w*0.2,fy+h*0.15,fx+w*0.8,fy+h*0.15,0.3);
    return;
  }
  rect(c, fx, fy, w, h);
  switch (f.kind) {
    case "rooflight":
      line(c, fx, fy, fx + w, fy + h, 0.3);
      line(c, fx + w, fy, fx, fy + h, 0.3); break;
    case "bed":
      for (const left of [0.08,0.54]) rect(c, fx + w*left, fy + h * 0.8, w*0.38, h * 0.15);
      line(c, fx, fy + h * 0.72, fx + w, fy + h * 0.72, 0.35); break;
    case "sofa":
      rect(c, fx + 2, fy + 2, w - 4, h - 4);
      for (let i = 1; i < 3; i++)line(c, fx + 2, fy + h * i / 3, fx + w - 2, fy + h * i / 3, 0.3); break;
    case "shower": line(c, fx, fy, fx + w, fy + h, 0.25); ellipse(c, fx + w / 2, fy + h / 2, 1, 1); break;
    case "toilet": ellipse(c, fx + w / 2, fy + h * 0.4, w * 0.35, h * 0.3); line(c, fx, fy + h * 0.8, fx + w, fy + h * 0.8, 0.3); break;
    case "sink": ellipse(c, fx + w / 2, fy + h / 2, w * 0.35, h * 0.3); break;
    case "hob":
      for (const cx of [fx + w * 0.28, fx + w * 0.72]) for (const cy of [fy + h * 0.28, fy + h * 0.72]) ellipse(c, cx, cy, w * 0.16, w * 0.16); break;
    case "car":
      rect(c, fx + w * 0.08, fy + h * 0.26, w * 0.84, h * 0.46);
      line(c, fx, fy + h * 0.8, fx + w, fy + h * 0.8, 0.3); break;
    case "stairs": {
      const gap = w / 6, half = (w - gap) / 2;
      for (let i = 1; i <= 9; i++) {
        line(c, fx, fy + h * i / 10, fx + half, fy + h * i / 10, 0.35);
        line(c, fx + half + gap, fy + h * i / 10, fx + w, fy + h * i / 10, 0.35);
      }
      line(c, fx + half, fy, fx + half, fy + h, 0.4); line(c, fx + half + gap, fy, fx + half + gap, fy + h, 0.4);
      line(c, fx + half / 2, fy + 3, fx + half / 2, fy + h - 3, 0.6);
      line(c, fx + half / 2, fy + h - 3, fx + half / 2 - 2, fy + h - 7, 0.6);
      line(c, fx + half / 2, fy + h - 3, fx + half / 2 + 2, fy + h - 7, 0.6); break;
    }
    case "washer": ellipse(c, fx + w / 2, fy + h / 2, w * 0.35, h * 0.35); break;
    case "wardrobe":
      for (let i = 1; i < 3; i++)line(c, fx, fy + h * i / 3, fx + w, fy + h * i / 3, 0.3); break;
    default: break;
  }
}

interface LabelPosition {x:number; y:number; left:number; right:number; bottom:number; top:number}
function roomLabel(c: string[], room: PlanRoom, x: number, y: number, scale: number, unit: "ft" | "m", display?:LabelPosition): void {
  if (room.id.startsWith("side-")) return;
  const px = display?.x ?? x + room.labelX * scale;
  let py = display?.y ?? y + room.labelY * scale;
  if (room.kind === "hall" && room.depth > room.width * 2) {
    const label = `Private passage ${dimension(room.width - (unit === "m" ? 0.1524 : 0.5), unit)} clear`;
    c.push(`0.2 g BT /F1 7 Tf 0 1 -1 0 ${(x + (room.x + room.width / 2) * scale + 2).toFixed(2)} ${(y + (room.y + room.depth / 2) * scale - label.length * 1.75).toFixed(2)} Tm (${escapePdf(label)}) Tj ET`);
    return;
  }
  if (room.id === "airwell") {
    c.push(`BT /F1 6 Tf 0 1 -1 0 ${px + 2} ${py - 14} Tm (${escapePdf(room.label)}) Tj ET`);
    return;
  }
  const size = room.shortLabel ? 5.8 : 7;
  const maxWidth = display ? display.right-display.left-16 : room.kind === "parking" ? room.width * scale * 0.35 : room.width * scale - 7;
  const lines: string[] = [];
  for (const word of room.label.split(" ")) {
    const last = lines[lines.length - 1];
    if (last && (last.length + word.length + 1) * size * 0.5 <= maxWidth) lines[lines.length - 1] += " " + word;
    else lines.push(word);
  }
  if(display)py=Math.max(display.bottom+(lines.length+1)*(size+1)+3,Math.min(display.top-size-2,py));
  const labelText=(value:string,at:number,fontSize:number,bold=false)=>{
    const half=value.length*fontSize*(bold?0.54:0.5)/2;
    const centre=display?Math.max(display.left+half+8,Math.min(display.right-half-8,px)):px;
    text(c,value,centre,at,fontSize,bold,true);
  };
  c.push("0.12 g");
  lines.forEach((value, i) => labelText(value,py-i*(size+1),size,true));
  if (["hall", "open-below"].includes(room.kind)) return;
  const wall = room.outdoor ? 0 : unit === "m" ? 0.1524 : 0.5;
  const area = Math.max(0, room.width - wall) * Math.max(0, room.depth - wall);
  labelText(`${Math.round(area)} sq ${unit}`,py-lines.length*(size+1),size-0.5);
  if (!room.shortLabel || room.kind === "entry") labelText(`${dimension(room.width-wall,unit)} x ${dimension(room.depth-wall,unit)}`,py-(lines.length+1)*(size+1),size-1);
}

function pageContent(brief: LayoutPlanBriefInput, floor: number): string {
  const c: string[] = ["0 J 0 j", "0.12 G 0.12 g"];
  const city = clean(brief.city, 60) || "Home";
  text(c, "GET ESTIMATES", 30, PAGE_HEIGHT-28, 8, true);
  text(c, "RESIDENTIAL FLOOR PLAN", 30, PAGE_HEIGHT-47, 14, true);
  text(c, `Floor ${floor + 1} of ${brief.floors}`, PAGE_WIDTH-55, PAGE_HEIGHT-44, 8, true, true);
  text(c, `${city} - preliminary room arrangement`, 30, PAGE_HEIGHT-60, 7.5);
  text(c, `Plot: ${brief.width} x ${brief.depth} ${brief.unit} | Road-facing: ${clean(brief.roadSide, 24)}`, 420, PAGE_HEIGHT-60, 7.5);
  line(c,30,PAGE_HEIGHT-69,PAGE_WIDTH-30,PAGE_HEIGHT-69,0.5);

  const plan = buildLayoutFloorPlan(brief, floor);
  const scale = Math.min(300 / brief.width, 600 / brief.depth);
  const pw = brief.width * scale, ph = brief.depth * scale;
  const x = (DRAWING_WIDTH-pw)/2, y = 155+(600-ph)/2;
  const tx=PAGE_WIDTH/2-(y+ph/2-10),ty=305+DRAWING_WIDTH/2;
  // Rotate the drawing 90 degrees clockwise without changing the saved brief.
  // Dimensions/furniture rotate with geometry; room text is laid out upright.
  c.push(`q 0 -1 1 0 ${tx.toFixed(2)} ${ty.toFixed(2)} cm`);
  const ft = brief.unit === "m" ? 0.3048 : 1;
  const wall = 0.5 * ft * scale;
  c.push("0.7 G 0.5 w");
  rect(c, x, y, pw, ph);
  for (const room of plan.rooms.filter(r => r.outdoor)) {
    c.push("0.7 G 0.5 w"); rect(c, x + room.x * scale, y + room.y * scale, room.width * scale, room.depth * scale);
    if (room.kind === "open-below") {
      c.push("[2 3] 0 d");
      line(c, x + room.x * scale + 2, y + room.y * scale + 2, x + (room.x + room.width) * scale - 2, y + (room.y + room.depth) * scale - 2, 0.3);
      c.push("[] 0 d");
    }
  }
  const walls=buildArchitecturalWalls(plan,0.5*ft);
  c.push("0.62 g");
  for(const r of walls.fills)rect(c,x+r.x*scale,y+r.y*scale,r.width*scale,r.depth*scale,true);
  c.push("0.35 G");
  for(const e of walls.edges)line(c,x+e.x1*scale,y+e.y1*scale,x+e.x2*scale,y+e.y2*scale,0.25);
  for (const o of plan.openings) {
    const ox = x + o.x * scale, oy = y + o.y * scale, length = o.width * scale;
    if (o.kind === "door") {
      door(c, ox, oy, length, o.inward, wall, o.horizontal);
    }
    else if (o.kind === "window") {
      c.push("1 G"); line(c, ox, oy, o.horizontal ? ox + length : ox, o.horizontal ? oy : oy + length, wall + 2);
      c.push("0.45 G");
      for (const offset of [-wall / 2, 0, wall / 2]) line(c, o.horizontal ? ox : ox + offset, o.horizontal ? oy + offset : oy, o.horizontal ? ox + length : ox + offset, o.horizontal ? oy + offset : oy + length, 0.4);
    } else {
      c.push("1 G"); line(c, ox, oy, o.horizontal ? ox + length : ox, o.horizontal ? oy : oy + length, wall + 2);
      if (o.kind === "gate") {c.push("0.45 G"); line(c, ox, oy, o.horizontal ? ox + length : ox, o.horizontal ? oy : oy + length, 0.35);}
    }
    if(o.kind === "door" || o.kind === "window") {
      c.push("0.35 G");
      for(const end of [0,length]) {
        if(o.horizontal)line(c,ox+end,oy-wall/2,ox+end,oy+wall/2,0.35);
        else line(c,ox-wall/2,oy+end,ox+wall/2,oy+end,0.35);
      }
    }
  }
  for (const room of plan.rooms) {
    for (const f of room.furniture) furniture(c, f, x, y, scale);
    if(room.kind==="hall"||room.id==="airwell")roomLabel(c,room,x,y,scale,brief.unit);
  }
  if (floor === 0) {
    const pedestrian = plan.openings.find(o => o.from === "porch" && o.to === null && o.kind === "gate")!;
    const vehicle = plan.openings.find(o => o.from === "front-left" && o.to === null && o.kind === "gate");
    const entryX = x + (pedestrian.x + pedestrian.width / 2) * scale;
    c.push("0.15 G 0.15 g");
    line(c, entryX, y - 9, entryX, y - 1, 0.8);
    line(c, entryX, y - 1, entryX - 2, y - 4, 0.8);
    line(c, entryX, y - 1, entryX + 2, y - 4, 0.8);
    text(c, "MAIN ENTRANCE", entryX, y - 18, 7, true, true);
    if (vehicle) text(c, "Vehicle gate", x + (vehicle.x + vehicle.width / 2) * scale, y - 17, 6, false, true);
  }
  const chains=buildArchitecturalDimensionChains(plan);
  const chain=(values:number[],at:number,vertical=false,size=5.3)=>{
    for(let i=1;i<values.length;i++) {
      const length=values[i]-values[i-1];
      const label=length>=1.25*ft?dimension(length,brief.unit):"";
      dim(c,(vertical?y:x)+values[i-1]*scale,(vertical?y:x)+values[i]*scale,at,label,vertical,size);
    }
    for(const station of values) {
      c.push("0.72 G");
      if(vertical)line(c,at-2,y+station*scale,at+2,y+station*scale,0.25);
      else line(c,x+station*scale,at-2,x+station*scale,at+2,0.25);
    }
  };
  chain(chains.rear,y+ph+18);dim(c,x,x+pw,y+ph+35,dimension(brief.width,brief.unit));
  chain(chains.front,y-32);dim(c,x,x+pw,y-48,dimension(brief.width,brief.unit));
  chain(chains.leftOpenings,x-17,true,4.8);chain(chains.leftPartitions,x-33,true);
  dim(c,y,y+ph,x-50,dimension(brief.depth,brief.unit),true);
  chain(chains.rightOpenings,x+pw+17,true,4.8);chain(chains.rightPartitions,x+pw+33,true);
  dim(c,y,y+ph,x+pw+50,dimension(brief.depth,brief.unit),true);
  if (brief.roadSide !== "Not sure") text(c, `FRONT / ROAD - ${brief.roadSide.toUpperCase()}`, DRAWING_WIDTH / 2, y - 61, 7, true, true);
  else text(c, "FRONT / ENTRY - road orientation to be confirmed", DRAWING_WIDTH / 2, y - 61, 6, false, true);
  c.push("Q");
  for(const room of plan.rooms) {
    if(room.kind==="hall"||room.id==="airwell")continue;
    roomLabel(c,room,x,y,scale,brief.unit,{
      x:tx+y+room.labelY*scale,y:ty-x-room.labelX*scale,
      left:tx+y+room.y*scale,right:tx+y+(room.y+room.depth)*scale,
      bottom:ty-x-(room.x+room.width)*scale,top:ty-x-room.x*scale,
    });
  }
  const mainDoor=plan.openings.find(o=>o.from==="porch"&&o.to==="foyer"&&o.kind==="door");
  if(floor===0&&mainDoor) {
    c.push("0.2 g");
    text(c,`Main door ${dimension(mainDoor.width,brief.unit)}`,tx+y+mainDoor.y*scale+mainDoor.width*scale/2,ty-x-mainDoor.x*scale+1.5,4.5,false,true);
  }
  if (brief.roadSide !== "Not sure") {
    const directions: Record<string, [number, number]> = {South: [0, 1], North: [0, -1], East: [-1, 0], West: [1, 0]};
    const [oldX,oldY]=directions[brief.roadSide]??[0,1];
    const [nx,ny]=[oldY,-oldX];
    const cx = 780, cy = 488;
    c.push("0.25 G 0.25 g"); line(c, cx, cy, cx + nx * 15, cy + ny * 15, 0.8);
    line(c, cx + nx * 15, cy + ny * 15, cx + nx * 10 - ny * 3, cy + ny * 10 + nx * 3, 0.8);
    line(c, cx + nx * 15, cy + ny * 15, cx + nx * 10 + ny * 3, cy + ny * 10 - nx * 3, 0.8);
    text(c, "N", cx + nx * 23, cy + ny * 23 - 3, 8, true, true);
  }
  line(c,30,82,PAGE_WIDTH-30,82,0.5);
  text(c, "ARCHITECTURAL CONCEPT | Grey wall poche / openings / furniture / dimension chains", 30, 70, 7, true);
  text(c, `Concept ${AUTO_VERSION} | Drawing fitted to page; use printed dimensions.`, 30, 58, 6.5);
  const warning = "Draft assumes 3 ft side open strips. Setbacks, structure and site conditions need verification.";
  text(c, clean(warning, 125), 30, 46, 6.5);
  text(c, "Preliminary space study, not construction drawings. Areas allow an indicative 6-inch partition thickness.", 30, 34, 6.5);
  text(c, "Confirm dimensions, structure, ventilation, setbacks and local approvals with a qualified architect/engineer.", 30, 22, 6.5);
  if (plan.rooms.some(r => r.furniture.some(f => f.kind === "rooflight"))) {
    text(c, "Bath 2 cross symbol: proposed rooflight / exhaust.", 570, 58, 5.8);
  }
  return c.join("\n");
}

/** Returns a self-contained, multi-page PDF with one schematic page per floor. */
export function buildLayoutConceptPdf(brief: LayoutPlanBriefInput): Buffer {
  const pageStreams = Array.from({length: brief.floors}, (_, floor) => pageContent(brief, floor));
  // Objects 1-4 are the catalog, page tree and two fonts. Pages start at 5.
  const pageObjectIds = pageStreams.map((_, index) => 5 + index * 2);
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
