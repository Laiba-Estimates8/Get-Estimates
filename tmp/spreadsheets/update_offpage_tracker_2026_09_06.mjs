import fs from "node:fs/promises";
import { FileBlob, SpreadsheetFile } from "@oai/artifact-tool";

const root = "C:/Users/laiba/OneDrive/Desktop/Get-Estimates";
const inputPath = `${root}/outputs/01a05610-8cf0-7820-8524-067cf9b27e12/Get_Estimates_Off_Page_SEO_Master_Tracker.xlsx`;
const outputDir = `${root}/outputs/01a0754c-e2d0-7391-8b4f-b92763036ed2`;
const outputPath = `${outputDir}/Get_Estimates_Off_Page_SEO_Master_Tracker.xlsx`;
const previewDir = `${root}/tmp/spreadsheets/updated-previews-2026-09-06`;
const checked = new Date("2026-09-06T00:00:00+05:00");

const workbook = await SpreadsheetFile.importXlsx(await FileBlob.load(inputPath));

const dashboard = workbook.worksheets.getItem("Dashboard");
dashboard.getRange("A2").values = [["Live evidence baseline and operating tracker | 6 September 2026"]];
dashboard.getRange("C19:E19").values = [[
  "38 prospects qualified; 22 tailored messages prepared; 5 address failures; 0 editorial acceptances",
  "Review the two new pitches, then authorize exact recipients before any send",
  "Yes before sends/submissions",
]];

const backlinks = workbook.worksheets.getItem("Backlink Register");
backlinks.getRange("A6").values = [[checked]];
backlinks.getRange("A6").format.numberFormat = "yyyy-mm-dd";
backlinks.getRange("K6").values = [["Live source and search result checked 2026-09-06"]];

const entities = workbook.worksheets.getItem("Entity & Citations");
entities.getRange("I6").values = [[checked]];
entities.getRange("I8").values = [[checked]];
entities.getRange("I6:I8").format.numberFormat = "yyyy-mm-dd";

const opportunities = workbook.worksheets.getItem("Opportunity Pipeline");
opportunities.getRange("A2").values = [["Free and relevant routes only. Two pitches prepared; no message or form was submitted on 6 September 2026."]];
const opportunityTable = opportunities.tables.items[0];
opportunityTable.rows.add(null, [
  [
    "P1",
    "Property & Construction Point",
    "https://propertyandconstructionpoint.com/write-for-us",
    "Guest contribution",
    "High",
    "Pakistan homeowner construction-budget checklist",
    "https://getestimates.pk/",
    "Pitch prepared",
    "Yes",
    "Send only after approval to wali.traders.constructors@gmail.com",
  ],
  [
    "P1",
    "Archi Times / A+I",
    "https://architimesonline.com/contact-us/",
    "Editorial pitch",
    "High",
    "Homeowner estimate-readiness and design-briefing guide",
    "https://getestimates.pk/",
    "Pitch prepared",
    "Yes",
    "Send only after approval to architimes@gmail.com",
  ],
]);
opportunities.getRange("A14:J15").format.font = { name: "Arial", size: 10, color: "#24313D" };
opportunities.getRange("A14:J15").format.verticalAlignment = "top";
opportunities.getRange("A14:J15").format.wrapText = true;
opportunities.getRange("A14:J15").format.rowHeight = 62;

console.log((await workbook.inspect({
  kind: "table",
  sheetId: "Dashboard",
  range: "A13:E21",
  include: "values,formulas",
  tableMaxRows: 12,
  tableMaxCols: 8,
})).ndjson);
console.log((await workbook.inspect({
  kind: "table",
  sheetId: "Opportunity Pipeline",
  range: "A5:J15",
  include: "values,formulas",
  tableMaxRows: 15,
  tableMaxCols: 12,
})).ndjson);
console.log((await workbook.inspect({
  kind: "table",
  sheetId: "Backlink Register",
  range: "A5:N6",
  include: "values,formulas",
  tableMaxRows: 4,
  tableMaxCols: 14,
})).ndjson);
console.log((await workbook.inspect({
  kind: "match",
  searchTerm: "#REF!|#DIV/0!|#VALUE!|#NAME\\?|#N/A|#NUM!|#NULL!|#SPILL!|#CALC!",
  options: { useRegex: true, maxResults: 300 },
  summary: "final formula error scan",
})).ndjson);

await fs.mkdir(previewDir, { recursive: true });
for (const [sheetName, range, scale] of [
  ["Dashboard", "A1:E21", 0.9],
  ["Backlink Register", "A1:N14", 0.55],
  ["Opportunity Pipeline", "A1:J15", 0.6],
]) {
  const png = await workbook.render({ sheetName, range, scale, format: "png" });
  await fs.writeFile(
    `${previewDir}/${sheetName.replaceAll(" ", "_")}.png`,
    new Uint8Array(await png.arrayBuffer()),
  );
}

await fs.mkdir(outputDir, { recursive: true });
const output = await SpreadsheetFile.exportXlsx(workbook);
await output.save(outputPath);
console.log(`SAVED ${outputPath}`);
