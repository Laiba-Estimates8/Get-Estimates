import fs from "node:fs/promises";
import { FileBlob, SpreadsheetFile } from "@oai/artifact-tool";

const inputPath = "C:/Users/laiba/OneDrive/Desktop/Get-Estimates/outputs/01a0754c-e2d0-7391-8b4f-b92763036ed2/Get_Estimates_Off_Page_SEO_Master_Tracker.xlsx";
const outputDir = "C:/Users/laiba/OneDrive/Desktop/Get-Estimates/outputs/01a07a14-ea55-75b2-a5cf-2252215ac8b6";
const outputPath = `${outputDir}/Get_Estimates_Off_Page_SEO_Master_Tracker.xlsx`;
const audit = JSON.parse(await fs.readFile(`${outputDir}/audit_132_backlinks.json`, "utf8"));

const workbook = await SpreadsheetFile.importXlsx(await FileBlob.load(inputPath));
const dashboard = workbook.worksheets.getItem("Dashboard");
const backlinks = workbook.worksheets.getItem("Backlink Register");
const entities = workbook.worksheets.getItem("Entity & Citations");
const pipeline = workbook.worksheets.getItem("Opportunity Pipeline");

dashboard.getRange("A2:E2").values = [["Live evidence baseline and operating tracker | 7 September 2026", null, null, null, null]];
dashboard.getRange("E9").values = [[132]];
dashboard.getRange("A10").values = [["Rejected supplied network URLs"]];
dashboard.getRange("B10").values = [[132]];
dashboard.getRange("C19").values = [["40 prospects qualified; 24 tailored messages prepared; 5 address failures; 0 editorial acceptances"]];
dashboard.getRange("D19").values = [["Review the four prepared pitches, then authorize exact recipients before any send"]];
dashboard.getRange("A14:E14").values = [[
  "Review 132 supplied network URLs",
  "Rejected",
  "132 pages return 2xx; 21 point to one malformed 404 URL, 99 are tier links, and 12 have no relevant link",
  "Do not count as direct backlinks; request corrected canonical destinations",
  "Provider correction required",
]];

backlinks.getRange("A6").values = [[46272]];
backlinks.getRange("K6").values = [["Live source, exact search result and destination checked 2026-09-07"]];
backlinks.getRange("A2:N2").values = [["132 supplied network URLs audited. A live source page is not counted unless it links to a working Get Estimates destination.", null, null, null, null, null, null, null, null, null, null, null, null, null]];
entities.getRange("I8").values = [[46272]];

function auditRow(result) {
  const malformed = result.directValid.length > 0;
  const tier = !malformed && result.suppliedTierLinks.length > 0;
  const destination = malformed
    ? "https://getestimates.pk/https://getestimates.pk/"
    : tier
      ? result.suppliedTierLinks[0].resolved
      : null;
  return [
    46272,
    new URL(result.url).hostname,
    result.url,
    result.status,
    malformed ? "Malformed" : tier ? "Tier link" : "No",
    destination,
    malformed ? 404 : tier ? 200 : null,
    malformed ? "Generated anchor" : tier ? "Network article" : null,
    "Not audited",
    malformed ? "Generated SEO article" : tier ? "Tier-2 network page" : "No relevant outbound link",
    "Live HTTP response only; no independent index evidence",
    "Not refreshed",
    "Reject",
    "No",
  ];
}

const suppliedRows = audit.results.map(auditRow);
backlinks.getRange("A7:N14").values = suppliedRows.slice(0, 8);
backlinks.tables.items[0].rows.add(null, suppliedRows.slice(8));
backlinks.getRange("A7:N138").format.wrapText = true;
backlinks.getRange("A7:N138").format.verticalAlignment = "center";
backlinks.getRange("A7:N138").format.rowHeightPx = 66;
backlinks.getRange("A7:A138").format.numberFormat = "yyyy-mm-dd";

pipeline.getRange("A2:J2").values = [["Free and relevant routes only. Four pitches prepared; no message or form was submitted on 7 September 2026.", null, null, null, null, null, null, null, null, null]];
pipeline.tables.items[0].rows.add(null, [
  ["P1", "Enic.Pk", "https://enic.pk/write_for_us.html", "Guest contribution", "High", "Pakistan homeowner project-scope and estimate-comparison checklist", "https://getestimates.pk/", "Pitch prepared", "Yes", "Send only after approval to admin@enic.pk"],
  ["P2", "Lahore Centre", "https://www.lahorecentre.com/pages/write-for-us", "Guest contribution", "Medium", "Room-by-room renovation estimate-readiness guide for Lahore homeowners", "https://getestimates.pk/", "Pitch prepared", "Yes", "Send only after approval to writeforus@lahorecentre.com"],
]);
pipeline.getRange("A16:J17").format.wrapText = true;
pipeline.getRange("A16:J17").format.verticalAlignment = "center";
pipeline.getRange("A16:J17").format.rowHeightPx = 76;

workbook.recalculate();

const checks = {};
for (const [sheetId, range] of [["Dashboard", "A1:E21"], ["Opportunity Pipeline", "A1:J17"], ["Backlink Register", "A1:N138"]]) {
  const result = await workbook.inspect({ kind: "table", sheetId, range, include: "values,formulas", tableMaxRows: 24, tableMaxCols: 16, maxChars: 18000 });
  checks[sheetId] = result.ndjson;
  console.log(`CHECK ${sheetId}\n${result.ndjson}`);
}

const errors = await workbook.inspect({
  kind: "match",
  searchTerm: "#REF!|#DIV/0!|#VALUE!|#NAME\\?|#N/A|#NUM!|#NULL!|#SPILL!|#CALC!",
  options: { useRegex: true, maxResults: 300 },
  summary: "final formula error scan",
});
console.log(`FORMULA_ERRORS\n${errors.ndjson}`);

for (const [name, range, suffix] of [
  ["Dashboard", "A1:E21", "Dashboard"],
  ["Opportunity Pipeline", "A1:J17", "Opportunity_Pipeline"],
  ["Backlink Register", "A1:N18", "Backlink_Register_top"],
  ["Backlink Register", "A125:N138", "Backlink_Register_bottom"],
]) {
  const preview = await workbook.render({ sheetName: name, range, scale: 1, format: "png" });
  await fs.writeFile(`${outputDir}/final_${suffix}.png`, new Uint8Array(await preview.arrayBuffer()));
}

await fs.mkdir(outputDir, { recursive: true });
const output = await SpreadsheetFile.exportXlsx(workbook);
await output.save(outputPath);
console.log(`SAVED ${outputPath}`);
