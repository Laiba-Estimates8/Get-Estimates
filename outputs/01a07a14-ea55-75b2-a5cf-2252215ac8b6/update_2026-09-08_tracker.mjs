import fs from "node:fs/promises";
import { FileBlob, SpreadsheetFile } from "@oai/artifact-tool";

const outputDir = "C:/Users/laiba/OneDrive/Desktop/Get-Estimates/outputs/01a07a14-ea55-75b2-a5cf-2252215ac8b6";
const workbookPath = `${outputDir}/Get_Estimates_Off_Page_SEO_Master_Tracker.xlsx`;
const comparison = JSON.parse(await fs.readFile(`${outputDir}/compare_2026-09-08_inventory.json`, "utf8"));

const workbook = await SpreadsheetFile.importXlsx(await FileBlob.load(workbookPath));
const dashboard = workbook.worksheets.getItem("Dashboard");
const backlinks = workbook.worksheets.getItem("Backlink Register");
const pipeline = workbook.worksheets.getItem("Opportunity Pipeline");

dashboard.getRange("A2:E2").values = [["Live evidence baseline and operating tracker | 8 September 2026", null, null, null, null]];
dashboard.getRange("E9").values = [[264]];
dashboard.getRange("A10").values = [["Supplied network URLs excluded from authority count"]];
dashboard.getRange("B10").values = [[264]];
dashboard.getRange("D10").values = [["Supplied direct links working"]];
dashboard.getRange("E10").values = [[21]];
dashboard.getRange("A14:E14").values = [[
  "Review 264 supplied network URLs",
  "Monitor",
  "Today's 132 pages return 200: 21 direct links, 99 tier links, 12 without a direct or tier link; 124 URLs are new",
  "Monitor the 21 direct links; stop further network generation and prioritize independent editorial and citation sources",
  "No action required",
]];
dashboard.getRange("C15").values = [["BeBee remains the only accepted authority backlink; 21 supplied direct links are monitored separately"]];
dashboard.getRange("C19").values = [["40 prospects qualified; 24 tailored messages prepared; 5 address failures; 0 editorial acceptances; 2 additional routes researched"]];
dashboard.getRange("D19").values = [["Review the four prepared pitches and authorize exact recipients before any send; Dawn checkpoint is 9 September"]];

backlinks.getRange("A2:N2").values = [["264 supplied network pages tracked. Twenty-one currently link directly to a working Get Estimates destination, but all remain excluded from the accepted authority baseline.", null, null, null, null, null, null, null, null, null, null, null, null, null]];

function rowFromAudit(result) {
  const direct = result.direct?.[0];
  const tier = !direct && result.tier?.[0];
  const destination = direct?.resolved ?? tier?.resolved ?? null;
  const linkState = direct ? "Yes" : tier ? "Tier link" : "No";
  const anchor = direct?.anchor ?? tier?.anchor ?? null;
  const rel = direct ? (direct.rel || "No rel attribute") : tier ? (tier.rel || "No rel attribute") : null;
  return [
    46273,
    new URL(result.url).hostname,
    result.url,
    result.status,
    linkState,
    destination,
    destination ? 200 : null,
    anchor,
    rel,
    direct ? "Generated SEO article; construction-related topic" : tier ? "Tier-2 generated network page" : "No relevant outbound link",
    "Live HTTP response; no independent index evidence",
    "Not refreshed",
    direct ? "Monitor only" : "Reject",
    "No",
  ];
}

const newRows = comparison.newResults.map(rowFromAudit);
backlinks.tables.items[0].rows.add(null, newRows);
backlinks.getRange("A147:N270").format.wrapText = true;
backlinks.getRange("A147:N270").format.verticalAlignment = "center";
backlinks.getRange("A147:N270").format.rowHeightPx = 66;
backlinks.getRange("A147:A270").format.numberFormat = "yyyy-mm-dd";

pipeline.getRange("A2:J2").values = [["Free and relevant routes only. Four pitches remain prepared; two additional routes were researched, and no message or form was submitted on 8 September 2026.", null, null, null, null, null, null, null, null, null]];
pipeline.tables.items[0].rows.add(null, [
  ["Research", "Homefixer.pk", "https://homefixer.pk/write-for-us-home-improvement-submit-a-guest-post/", "Guest contribution", "Medium", "Construction estimate-readiness guide", "https://getestimates.pk/", "Hold - quality concerns", "No", "Site offers dofollow links but has inconsistent branding and backlink-led copy; do not send"],
  ["Research", "Pakistan Construction & Quarry", "https://pcq.com.pk/contact/", "Industry publication", "High", "Data-led Pakistani construction cost planning insight", "https://getestimates.pk/", "Conditional - paid risk", "No", "Relevant publication, but current route emphasizes advertising; confirm a free editorial route first"],
]);
pipeline.getRange("A18:J19").format.wrapText = true;
pipeline.getRange("A18:J19").format.verticalAlignment = "center";
pipeline.getRange("A18:J19").format.rowHeightPx = 76;

workbook.recalculate();

for (const [sheetId, range] of [
  ["Dashboard", "A1:E21"],
  ["Opportunity Pipeline", "A1:J19"],
  ["Backlink Register", "A140:N270"],
]) {
  const inspected = await workbook.inspect({ kind: "table", sheetId, range, include: "values,formulas", tableMaxRows: 140, tableMaxCols: 16, maxChars: 70000 });
  console.log(`CHECK ${sheetId}\n${inspected.ndjson}`);
}

const errors = await workbook.inspect({
  kind: "match",
  searchTerm: "#REF!|#DIV/0!|#VALUE!|#NAME\\?|#N/A|#NUM!|#NULL!|#SPILL!|#CALC!",
  options: { useRegex: true, maxResults: 300 },
  summary: "2026-09-08 formula error scan",
});
console.log(`FORMULA_ERRORS\n${errors.ndjson}`);

for (const [name, range, suffix] of [
  ["Dashboard", "A1:E21", "2026-09-08_Dashboard"],
  ["Opportunity Pipeline", "A1:J19", "2026-09-08_Opportunity_Pipeline"],
  ["Backlink Register", "A145:N160", "2026-09-08_Backlink_Register_start"],
  ["Backlink Register", "A255:N270", "2026-09-08_Backlink_Register_bottom"],
]) {
  const preview = await workbook.render({ sheetName: name, range, scale: 1, format: "png" });
  await fs.writeFile(`${outputDir}/${suffix}.png`, new Uint8Array(await preview.arrayBuffer()));
}

const output = await SpreadsheetFile.exportXlsx(workbook);
await output.save(workbookPath);
console.log(`SAVED ${workbookPath}`);
