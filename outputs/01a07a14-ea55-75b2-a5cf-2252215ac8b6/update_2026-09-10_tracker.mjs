import fs from "node:fs/promises";
import { FileBlob, SpreadsheetFile } from "@oai/artifact-tool";

const dir = "C:/Users/laiba/OneDrive/Desktop/Get-Estimates/outputs/01a07a14-ea55-75b2-a5cf-2252215ac8b6";
const path = `${dir}/Get_Estimates_Off_Page_SEO_Master_Tracker.xlsx`;
const workbook = await SpreadsheetFile.importXlsx(await FileBlob.load(path));
const dashboard = workbook.worksheets.getItem("Dashboard");
const backlinks = workbook.worksheets.getItem("Backlink Register");
const entities = workbook.worksheets.getItem("Entity & Citations");
const pipeline = workbook.worksheets.getItem("Opportunity Pipeline");

dashboard.getRange("A2:E2").values = [["Live evidence baseline and operating tracker | 10 September 2026", null, null, null, null]];
dashboard.getRange("B11").values = [[8]];
dashboard.getRange("A14:E14").values = [[
  "Monitor low-quality directory and supplied-network inventory",
  "Monitor",
  "Nishan.pk now exposes a live search-discoverable direct link, but its backlink-exchange positioning keeps it outside the accepted authority baseline. The 264 supplied pages and 21 direct network links remain monitor-only.",
  "Do not reciprocate or expand low-quality networks; refresh Search Console and prioritize editorial placements",
  "No action required",
]];
dashboard.getRange("C15").values = [["BeBee source, exact search result and Get Estimates destination reverified on 10 September; accepted authority total remains 1"]];
dashboard.getRange("D15").values = [["Recheck weekly and refresh Search Console external links"]];
dashboard.getRange("C19").values = [["42 prospects qualified; 26 tailored messages prepared; 22 historical email attempts; 5 address failures; 0 editorial acceptances. ADA pitch sent 9 September; no reply or bounce found through 10 September."]];
dashboard.getRange("D19").values = [["Monitor ADA response; complete author/evidence details for Developing Pakistan and MCS; authorize exact recipients before any further send"]];

backlinks.getRange("A6").values = [[46275]];
backlinks.getRange("D6:G6").values = [[200, "Yes", "https://getestimates.pk/", 200]];
backlinks.getRange("K6:N6").values = [["Live source, exact search result and destination checked 2026-09-10", "Not refreshed", "Accept", "Yes"]];
backlinks.getRange("A6").format.numberFormat = "yyyy-mm-dd";
backlinks.getRange("A271:N271").values = [[
  46275,
  "nishan.pk",
  "https://nishan.pk/?cat=Real+Estate",
  200,
  "Direct link",
  "https://getestimates.pk/",
  200,
  "https://getestimates.pk/",
  "Not verified",
  "Free directory / backlink exchange",
  "Live page and exact search result checked 2026-09-10; direct link present, but backlink-exchange positioning is low quality",
  "Not refreshed",
  "Monitor",
  "No",
]];
backlinks.getRange("A271").format.numberFormat = "yyyy-mm-dd";
backlinks.getRange("A271:N271").format.wrapText = true;
backlinks.getRange("A271:N271").format.verticalAlignment = "center";
backlinks.getRange("A271:N271").format.rowHeightPx = 82;

entities.getRange("I8").values = [[46275]];
entities.getRange("I8").format.numberFormat = "yyyy-mm-dd";
entities.getRange("A15:I15").values = [[
  "Nishan.pk",
  "https://nishan.pk/?cat=Real+Estate",
  "Free web directory",
  "Get Estimates",
  "https://getestimates.pk/",
  "Live",
  "Content quality concern",
  "Monitor only; do not reciprocate or expand this backlink-exchange route",
  46275,
]];
entities.getRange("I15").format.numberFormat = "yyyy-mm-dd";
entities.getRange("A15:I15").format.wrapText = true;
entities.getRange("A15:I15").format.verticalAlignment = "center";
entities.getRange("A15:I15").format.rowHeightPx = 64;

pipeline.getRange("A2:J2").values = [["Free and relevant routes only. Gmail confirms one ADA pitch was sent on 9 September; cumulative totals are 26 tailored messages and 22 email attempts. No message or form was submitted on 10 September 2026.", null, null, null, null, null, null, null, null, null]];
pipeline.getRange("H6:J6").values = [[
  "Sent 2026-09-09 - no reply/bounce",
  "Yes",
  "Monitor editor@adapk.com; follow up only if appropriate and approved",
]];
pipeline.getRange("A22:J23").values = [[
  "P1",
  "Developing Pakistan",
  "https://www.developingpakistan.com/about",
  "Data-led story pitch",
  "High",
  "Evidence-led analysis of homeowner scope gaps and estimate readiness in Pakistan",
  "https://getestimates.pk/",
  "Qualified - needs evidence and author",
  "Yes",
  "Build a sourced data angle, named author and reporting plan; seek approval before emailing hello@indoxus.com",
], [
  "P2",
  "Modern Contractor Solutions",
  "https://mcsmag.com/editorial/",
  "Educational construction article",
  "Medium",
  "Estimate-readiness workflow for contractors and homeowners",
  "https://getestimates.pk/",
  "Qualified - needs author details",
  "Yes",
  "Add a named author, bio, phone and photo plan; seek approval before emailing matt@mcsmag.com",
]];
pipeline.getRange("A22:J23").format.wrapText = true;
pipeline.getRange("A22:J23").format.verticalAlignment = "center";
pipeline.getRange("A22:J23").format.rowHeightPx = 82;

workbook.recalculate();

for (const [sheetId, range] of [
  ["Dashboard", "A1:E21"],
  ["Opportunity Pipeline", "A1:J23"],
  ["Backlink Register", "A1:N8"],
  ["Backlink Register", "A268:N273"],
  ["Entity & Citations", "A1:I15"],
]) {
  const inspected = await workbook.inspect({ kind: "table", sheetId, range, include: "values,formulas", tableMaxRows: 30, tableMaxCols: 16, maxChars: 30000 });
  console.log(`${sheetId} ${range}\n${inspected.ndjson}`);
}

const errors = await workbook.inspect({
  kind: "match",
  searchTerm: "#REF!|#DIV/0!|#VALUE!|#NAME\\?|#N/A|#NUM!|#NULL!|#SPILL!|#CALC!",
  options: { useRegex: true, maxResults: 300 },
  summary: "2026-09-10 formula error scan",
});
console.log(`FORMULA_ERRORS\n${errors.ndjson}`);

for (const [sheetName, range, fileName] of [
  ["Dashboard", "A1:E21", "final_2026-09-10_Dashboard.png"],
  ["Opportunity Pipeline", "A1:J23", "final_2026-09-10_Opportunity_Pipeline.png"],
  ["Backlink Register", "A268:N273", "final_2026-09-10_Backlink_Register_tail.png"],
  ["Entity & Citations", "A1:I15", "final_2026-09-10_Entity_Citations.png"],
]) {
  const preview = await workbook.render({ sheetName, range, scale: 1, format: "png" });
  await fs.writeFile(`${dir}/${fileName}`, new Uint8Array(await preview.arrayBuffer()));
}

const output = await SpreadsheetFile.exportXlsx(workbook);
await output.save(path);
console.log(`SAVED ${path}`);
