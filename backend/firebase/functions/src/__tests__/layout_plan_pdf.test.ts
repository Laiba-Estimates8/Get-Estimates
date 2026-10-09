import assert from "node:assert/strict";
import test from "node:test";
import {buildLayoutConceptPdf, LayoutPlanBriefInput} from "../layout_plan_pdf";

const brief: LayoutPlanBriefInput = {
  city: "Lahore",
  width: 25,
  depth: 37,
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
  assert.match(pdf, /25 x 37 ft/);
  assert.match(pdf, /Bedroom/);
  assert.match(pdf, /Kitchen/);
  assert.match(pdf, /Parking/);
  assert.match(pdf, /not construction drawings/);
  assert.match(pdf, /qualified architect\/engineer/);
  assert.match(pdf, /startxref/);
});

test("concept PDF respects metric dimensions and unknown road orientation", () => {
  const pdf = buildLayoutConceptPdf({...brief, width: 8, depth: 12, unit: "m"}).toString("ascii");
  assert.match(pdf, /8 x 12 m/);
  assert.match(pdf, /Road-facing: Not sure/);
  assert.doesNotMatch(pdf, /\(ROAD\)/);
});
