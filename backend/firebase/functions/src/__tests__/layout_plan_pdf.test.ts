import assert from "node:assert/strict";
import test from "node:test";
import {buildLayoutConceptPdf, LayoutPlanBriefInput} from "../layout_plan_pdf";
import {buildLayoutFloorPlan, LayoutPlanFeasibilityError, PlanRect} from "../layout_plan_geometry";

const brief: LayoutPlanBriefInput = {
  city: "Lahore",
  width: 35,
  depth: 70,
  unit: "ft",
  roadSide: "Not sure",
  floors: 2,
  bedrooms: 4,
  bathrooms: 3,
  kitchens: 1,
  parking: 1,
  household: 4,
  preferences: "Open family area",
};

test("automatic layout PDF includes a concept page for every requested floor", () => {
  const pdf = buildLayoutConceptPdf(brief).toString("ascii");
  assert.ok(pdf.startsWith("%PDF-1.4"));
  assert.match(pdf, /\/Count 2/);
  assert.match(pdf, /Floor 1 of 2/);
  assert.match(pdf, /Floor 2 of 2/);
  assert.match(pdf, /Lahore - preliminary room arrangement/);
  assert.match(pdf, /35 x 70 ft/);
  assert.match(pdf, /Bedroom/);
  assert.match(pdf, /Kitchen/);
  assert.match(pdf, /Parking/);
  assert.match(pdf, /not construction drawings/);
  assert.match(pdf, /qualified architect\/engineer/);
  assert.match(pdf, /startxref/);
});

test("concept PDF respects metric dimensions and unknown road orientation", () => {
  const pdf = buildLayoutConceptPdf({...brief, width: 10.668, depth: 21.336, unit: "m"}).toString("ascii");
  assert.match(pdf, /10.668 x 21.336 m/);
  assert.match(pdf, /Road-facing: Not sure/);
  assert.doesNotMatch(pdf, /\(ROAD\)/);
});

test("every page-tree child and content reference resolves to the correct PDF object type", () => {
  for (const floors of [1, 2, 3, 4]) {
    const pdf = buildLayoutConceptPdf({...brief, floors, bedrooms: floors * 2, bathrooms: floors * 2 - 1}).toString("ascii");
    const objects = new Map([...pdf.matchAll(/(?:^|\n)(\d+) 0 obj\n([\s\S]*?)\nendobj/g)]
      .map((match) => [Number(match[1]), match[2]]));
    const catalog = [...objects.values()].find((object) => /\/Type \/Catalog\b/.test(object))!;
    const tree = objects.get(Number(catalog.match(/\/Pages (\d+) 0 R/)![1]))!;
    const kids = [...tree.match(/\/Kids \[([^\]]+)\]/)![1].matchAll(/(\d+) 0 R/g)]
      .map((match) => Number(match[1]));
    assert.equal(kids.length, floors);
    for (const id of kids) {
      const page = objects.get(id)!;
      assert.match(page, /\/Type \/Page\b/, "page-tree children must be pages, never fonts or streams");
      assert.match(page, /\/MediaBox \[0 0 842 595\]/);
      const contentId = Number(page.match(/\/Contents (\d+) 0 R/)![1]);
      assert.notEqual(contentId, id, "a page cannot reference itself as its content");
      assert.match(objects.get(contentId)!, />>\nstream\n[\s\S]+\nendstream$/);
      for (const font of page.matchAll(/\/F\d (\d+) 0 R/g)) {
        assert.match(objects.get(Number(font[1]))!, /\/Type \/Font\b/);
      }
    }
  }
});

function intersects(a: PlanRect, b: PlanRect): boolean {
  return Math.min(a.x + a.width, b.x + b.width) - Math.max(a.x, b.x) > 1e-8 && Math.min(a.y + a.depth, b.y + b.depth) - Math.max(a.y, b.y) > 1e-8;
}

test("confirmed two-floor program preserves counts, plot footprint, compact wet rooms and reasonable room proportions", () => {
  const plans = [buildLayoutFloorPlan(brief, 0), buildLayoutFloorPlan(brief, 1)];
  const totals = {bedroom: 0, bathroom: 0, kitchen: 0};
  for (const plan of plans) {
    let area = 0;
    for (const r of plan.rooms) {
      area += r.width * r.depth;
      if (r.kind in totals) totals[r.kind as keyof typeof totals]++;
      assert.ok(r.x >= -1e-8 && r.y >= 0 && r.x + r.width <= brief.width + 1e-8 && r.y + r.depth <= brief.depth + 1e-8);
      if (r.kind === "bedroom") {
        assert.ok(Math.min(r.width, r.depth) >= 10);
        assert.ok(Math.max(r.width, r.depth) <= 18);
        assert.ok(r.width * r.depth <= 220);
      }
      if (r.kind === "bathroom") assert.ok(r.width * r.depth >= 40 && r.width * r.depth <= 64);
      if (r.kind === "stair") assert.ok(r.width >= 7 && r.depth >= 15 && r.width * r.depth <= 120);
      if (r.kind === "hall") assert.ok(r.depth >= 4 && r.width <= 30 && r.width * r.depth <= 120);
    }
    assert.ok(Math.abs(area - brief.width * brief.depth) < 1e-8, "nominal room/outdoor footprints partition the plot without hidden residual blocks");
    for (let i = 0; i < plan.rooms.length; i++)for (const other of plan.rooms.slice(i + 1)) assert.equal(intersects(plan.rooms[i], other), false, "room interiors overlap");
  }
  assert.deepEqual(totals, {bedroom: 4, bathroom: 3, kitchen: 1});
  assert.deepEqual(plans.map(p => p.rooms.filter(r => r.kind === "bedroom").length), [2, 2]);
  assert.deepEqual(plans.map(p => p.rooms.filter(r => r.kind === "bathroom").length), [2, 1]);
  const a = plans[0].rooms.find(r => r.kind === "stair")!, b = plans[1].rooms.find(r => r.kind === "stair")!;
  assert.deepEqual([a.x, a.y, a.width, a.depth], [b.x, b.y, b.width, b.depth]);
});

test("every occupied space has real access and bathrooms are reached without passing through kitchens or bedrooms", () => {
  for (const floor of [0, 1]) {
    const p = buildLayoutFloorPlan(brief, floor);
    function reachable(root: string, blocked: Set<string> = new Set()): Set<string> {
      const found = new Set([root]), queue = [root];
      while (queue.length) {
        const id = queue.shift()!;
        for (const o of p.openings.filter(o => o.kind !== "window")) {
          const left = o.from, right = o.to ?? "outside";
          const next = left === id ? right : right === id ? left : undefined;
          if (next && !blocked.has(next) && !found.has(next)) {found.add(next); queue.push(next);}
        }
      }
      return found;
    }
    const all = reachable(floor === 0 ? "outside" : "stair");
    for (const r of p.rooms.filter(r => r.kind !== "open-below")) assert.ok(all.has(r.id), `inaccessible space ${r.id}`);
    const publicRoute = reachable("foyer", new Set(p.rooms.filter(r => r.kind === "bedroom" || r.kind === "kitchen").map(r => r.id)));
    for (const r of p.rooms.filter(r => r.kind === "bathroom")) assert.ok(publicRoute.has(r.id));
    assert.ok(p.openings.some(o => o.from === "living" && o.to === "dining" && o.kind === "open" && o.width >= 12));
  }
});

test("furniture fits at physical size and no door swing hits furniture, another door or a window opening", () => {
  for (const floor of [0, 1]) {
    const p = buildLayoutFloorPlan(brief, floor);
    const doors = p.openings.filter(o => o.clearance);
    for (const r of p.rooms) for (const f of r.furniture) {
      assert.ok(f.x >= r.x && f.y >= r.y && f.x + f.width <= r.x + r.width + 1e-8 && f.y + f.depth <= r.y + r.depth + 1e-8);
      for (const d of doors) assert.equal(intersects(f, d.clearance!), false, `${r.id} furniture blocks ${d.from}/${d.to}`);
      if (f.kind === "bed") assert.deepEqual([f.width, f.depth], [5, 6.5]);
      if (f.kind === "car") assert.deepEqual([f.width, f.depth], [6, 14]);
    }
    for (let i = 0; i < doors.length; i++)for (const other of doors.slice(i + 1)) assert.equal(intersects(doors[i].clearance!, other.clearance!), false, "door swings collide");
    for (let i = 0; i < p.openings.length; i++)for (const b of p.openings.slice(i + 1)) {
      const a = p.openings[i];
      if (a.horizontal !== b.horizontal) continue;
      const sameWall = Math.abs(a.horizontal ? a.y - b.y : a.x - b.x) < 1e-8;
      const lo = Math.max(a.horizontal ? a.x : a.y, b.horizontal ? b.x : b.y);
      const hi = Math.min((a.horizontal ? a.x : a.y) + a.width, (b.horizontal ? b.x : b.y) + b.width);
      assert.ok(!sameWall || hi - lo <= 1e-8, "doors/windows overlap along a wall");
    }
  }
});

test("metric conversion preserves the confirmed plan, including openings and physical furniture", () => {
  const a = buildLayoutFloorPlan(brief, 0), b = buildLayoutFloorPlan({...brief, width: 35 * 0.3048, depth: 70 * 0.3048, unit: "m"}, 0);
  assert.equal(a.rooms.length, b.rooms.length);
  a.rooms.forEach((r, i) => {
    for (const key of ["x", "y", "width", "depth"] as const) assert.ok(Math.abs(r[key] * 0.3048 - b.rooms[i][key]) < 1e-8);
    r.furniture.forEach((f, j) => {for (const key of ["x", "y", "width", "depth"] as const) assert.ok(Math.abs(f[key] * 0.3048 - b.rooms[i].furniture[j][key]) < 1e-8);});
  });
  a.openings.forEach((o, i) => {for (const key of ["x", "y", "width"] as const) assert.ok(Math.abs(o[key] * 0.3048 - b.openings[i][key]) < 1e-8);});
});

test("unsupported briefs fail explicitly instead of publishing compressed or oversized room blocks", () => {
  assert.throws(() => buildLayoutConceptPdf({...brief, width: 25, depth: 37}), LayoutPlanFeasibilityError);
  assert.throws(() => buildLayoutConceptPdf({...brief, bedrooms: 6}), LayoutPlanFeasibilityError);
  const pdf = buildLayoutConceptPdf(brief).toString("ascii");
  assert.match(pdf, /Private hall/);
  assert.match(pdf, /Rear garden/);
  assert.match(pdf, /3 ft side open strips/);
  assert.doesNotMatch(pdf, /Compact layout/);
});

test("single-floor four-bedroom brief has a complete usable program without an invented staircase", () => {
  const b = {...brief, floors: 1};
  const p = buildLayoutFloorPlan(b, 0);
  assert.equal(p.rooms.filter(r => r.kind === "bedroom").length, 4);
  assert.equal(p.rooms.filter(r => r.kind === "bathroom").length, 3);
  assert.equal(p.rooms.filter(r => r.kind === "kitchen").length, 1);
  assert.equal(p.rooms.filter(r => r.kind === "parking").length, 1);
  assert.equal(p.rooms.some(r => r.kind === "stair"), false);
  assert.ok(p.rooms.some(r => r.id === "drawing"));
  const hall = p.rooms.find(r => r.id === "hall")!;
  assert.equal(hall.width, 4.5);
  assert.equal(hall.depth, 36);
  assert.ok(Math.abs(p.rooms.reduce((a,r) => a + r.width * r.depth, 0) - b.width * b.depth) < 1e-8);
  for (let i = 0; i < p.rooms.length; i++) for (const r of p.rooms.slice(i + 1)) assert.equal(intersects(p.rooms[i], r), false);
  const pdf = buildLayoutConceptPdf(b).toString("ascii");
  assert.match(pdf, /\/Count 1/);
  assert.match(pdf, /Bedroom 4/);
  assert.match(pdf, /Drawing room/);
  assert.match(pdf, /Private passage/);
});

test("single-floor program has connected access, unobstructed doors and ventilation to outdoor space or a rooflight", () => {
  for (const width of [35,38]) for (const depth of [70,85]) {
    const p = buildLayoutFloorPlan({...brief, floors:1, width, depth}, 0);
    const found = new Set(["outside"]), queue = ["outside"];
    while(queue.length) {
      const id = queue.shift()!;
      for(const o of p.openings.filter(o => o.kind !== "window")) {
        const a=o.from,b=o.to??"outside",next=a===id?b:b===id?a:undefined;
        if(next&&!found.has(next)){found.add(next);queue.push(next);}
      }
    }
    for(const r of p.rooms)assert.ok(found.has(r.id), `no access to ${r.id}`);
    const doors=p.openings.filter(o=>o.clearance);
    for(let i=0;i<doors.length;i++)for(const other of doors.slice(i+1))assert.equal(intersects(doors[i].clearance!,other.clearance!),false,"door swings overlap");
    for(const r of p.rooms)for(const f of r.furniture) {
      assert.ok(f.x>=r.x&&f.y>=r.y&&f.x+f.width<=r.x+r.width+1e-8&&f.y+f.depth<=r.y+r.depth+1e-8);
      for(const o of doors)assert.equal(intersects(f,o.clearance!),false,`${r.id}: door blocked`);
    }
    for(const r of p.rooms.filter(r=>r.kind==="bedroom"||r.kind==="bathroom"||r.kind==="kitchen")) {
      const windows=p.openings.filter(o=>o.from===r.id&&o.kind==="window");
      assert.ok(windows.length||r.furniture.some(f=>f.kind==="rooflight"),`${r.id}: no ventilation provision`);
      for(const o of windows)assert.ok(p.rooms.some(out=>out.outdoor&&(
        o.horizontal ? (Math.abs(out.y-o.y)<1e-8||Math.abs(out.y+out.depth-o.y)<1e-8)&&o.x>=out.x&&o.x+o.width<=out.x+out.width+1e-8
          : (Math.abs(out.x-o.x)<1e-8||Math.abs(out.x+out.width-o.x)<1e-8)&&o.y>=out.y&&o.y+o.width<=out.y+out.depth+1e-8
      )),`${r.id}: window does not face open space`);
    }
  }
});

test("the bounded template keeps furniture and access clear at its reviewed size limits", () => {
  for (const width of [35, 36, 37, 38]) for (const depth of [70, 75, 85]) for (const floor of [0, 1]) {
    const p = buildLayoutFloorPlan({...brief, width, depth}, floor);
    assert.equal(p.rooms.filter(r => r.kind === "bedroom").length, 2);
    const doors = p.openings.filter(o => o.clearance);
    for (let i = 0; i < doors.length; i++) for (const other of doors.slice(i + 1)) {
      assert.equal(intersects(doors[i].clearance!, other.clearance!), false);
    }
    for (let i = 0; i < p.rooms.length; i++) for (const other of p.rooms.slice(i + 1)) {
      assert.equal(intersects(p.rooms[i], other), false);
    }
  }
});

test("the street entrance has its own gate, generous lobby and a direct route into living spaces", () => {
  const p = buildLayoutFloorPlan(brief, 0);
  const pedestrian = p.openings.find(o => o.from === "porch" && o.to === null && o.kind === "gate")!;
  const vehicle = p.openings.find(o => o.from === "front-left" && o.to === null && o.kind === "gate")!;
  const mainDoor = p.openings.find(o => o.from === "porch" && o.to === "foyer" && o.kind === "door")!;
  const livingAccess = p.openings.find(o => o.from === "foyer" && o.to === "living")!;
  const lobby = p.rooms.find(r => r.id === "foyer")!;
  assert.ok(pedestrian.width >= 4 && mainDoor.width >= 4 && livingAccess.width >= 4);
  assert.ok(lobby.width >= 8 && lobby.depth >= 8);
  assert.ok(pedestrian.x >= vehicle.x + vehicle.width + 2, "pedestrians enter separately from the driveway");
  assert.equal(pedestrian.y, 0);
  assert.equal(mainDoor.y, p.rooms.find(r => r.id === "porch")!.depth);
  assert.equal(livingAccess.y, lobby.y + lobby.depth);
  assert.ok(p.rooms.find(r => r.id === "porch")!.furniture.some(f => f.kind === "paving" && f.width >= 4));
  const pdf = buildLayoutConceptPdf(brief).toString("ascii");
  assert.match(pdf, /MAIN ENTRANCE/);
  assert.match(pdf, /Main door 4'0"/);
  assert.match(pdf, /Entrance lobby/);
  assert.match(pdf, /Vehicle gate/);
});
