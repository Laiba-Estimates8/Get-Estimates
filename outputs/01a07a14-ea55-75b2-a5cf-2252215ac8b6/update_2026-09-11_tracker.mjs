import fs from "node:fs/promises";
import { FileBlob, SpreadsheetFile } from "@oai/artifact-tool";

const dir = "C:/Users/laiba/OneDrive/Desktop/Get-Estimates/outputs/01a07a14-ea55-75b2-a5cf-2252215ac8b6";
const path = `${dir}/Get_Estimates_Off_Page_SEO_Master_Tracker.xlsx`;
const workbook = await SpreadsheetFile.importXlsx(await FileBlob.load(path));
const dashboard = workbook.worksheets.getItem("Dashboard");
const backlinks = workbook.worksheets.getItem("Backlink Register");
const entities = workbook.worksheets.getItem("Entity & Citations");
const pipeline = workbook.worksheets.getItem("Opportunity Pipeline");

dashboard.getRange("A2:E2").values = [["Live evidence baseline and operating tracker | 11 September 2026", null, null, null, null]];
dashboard.getRange("C15").values = [["BeBee source, exact search result and Get Estimates destination reverified on 11 September; accepted authority total remains 1"]];
dashboard.getRange("D15").values = [["Recheck weekly; Search Console Links refresh is blocked for the currently signed-in account"]];
dashboard.getRange("C19").values = [["44 prospects qualified; 28 tailored messages prepared; 22 historical email attempts; 5 address failures; 0 editorial acceptances. ADA pitch has no reply or bounce through 11 September; no sent mail found after 10 September."]];
dashboard.getRange("D19").values = [["Monitor ADA response; validate a named human author and original evidence for Construction Executive and Construction Management; authorize exact recipients before any send"]];
dashboard.getRange("A19:E19").format.rowHeightPx = 98;

backlinks.getRange("A6").values = [[46276]];
backlinks.getRange("K6:N6").values = [["Live source, exact search result and destination checked 2026-09-11", "Access blocked for signed-in account", "Accept", "Yes"]];
backlinks.getRange("A6").format.numberFormat = "yyyy-mm-dd";
backlinks.getRange("A271").values = [[46276]];
backlinks.getRange("K271:N271").values = [["Live page and exact search result checked 2026-09-11; direct link present, but backlink-exchange positioning is low quality", "Access blocked for signed-in account", "Monitor", "No"]];
backlinks.getRange("A271").format.numberFormat = "yyyy-mm-dd";

entities.getRange("I8").values = [[46276]];
entities.getRange("I15").values = [[46276]];
entities.getRange("I8:I15").format.numberFormat = "yyyy-mm-dd";

pipeline.getRange("A2:J2").values = [["Free and relevant routes only. Gmail checks found no new bounce, publisher reply, or sent mail after 10 September. Cumulative totals are 28 tailored messages and 22 historical email attempts. No message or form was submitted on 11 September 2026.", null, null, null, null, null, null, null, null, null]];
pipeline.getRange("H6:J6").values = [[
  "Sent 2026-09-09 - no reply/bounce through 2026-09-11",
  "Yes",
  "Monitor editor@adapk.com; follow up only after a suitable response window and fresh approval",
]];
pipeline.getRange("A24:J25").values = [[
  "P2",
  "Construction Executive",
  "https://constructionexec.com/editorial-guidelines/",
  "Educational construction article",
  "Medium",
  "How clear digital scope definitions reduce estimate rework for specialty contractors",
  "https://getestimates.pk/",
  "Pitch prepared - needs named author",
  "Yes",
  "Add a named industry author, non-branded evidence and US nonresidential audience fit; seek approval before emailing editor@constructionexec.com",
], [
  "P2",
  "Construction Management",
  "https://constructionmanagement.co.uk/editorial-policy/",
  "Professional thought-leadership contribution",
  "Medium",
  "Pakistan case-study commentary on stronger early project scopes and cost certainty",
  "https://getestimates.pk/",
  "Pitch prepared - human expert required",
  "Yes",
  "Named construction professional must provide original insight, fact-check the work and disclose AI support; seek approval before contacting the editorial team",
]];
pipeline.getRange("A24:J25").format.wrapText = true;
pipeline.getRange("A24:J25").format.verticalAlignment = "center";
pipeline.getRange("A24:J25").format.rowHeightPx = 86;

workbook.recalculate();

for (const [sheetId, range] of [
  ["Dashboard", "A1:E21"],
  ["Opportunity Pipeline", "A1:J25"],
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
  summary: "2026-09-11 formula error scan",
});
console.log(`FORMULA_ERRORS\n${errors.ndjson}`);

for (const [sheetName, range, fileName] of [
  ["Dashboard", "A1:E21", "final_2026-09-11_Dashboard.png"],
  ["Opportunity Pipeline", "A1:J25", "final_2026-09-11_Opportunity_Pipeline.png"],
  ["Backlink Register", "A268:N273", "final_2026-09-11_Backlink_Register_tail.png"],
  ["Entity & Citations", "A1:I15", "final_2026-09-11_Entity_Citations.png"],
]) {
  const preview = await workbook.render({ sheetName, range, scale: 1, format: "png" });
  await fs.writeFile(`${dir}/${fileName}`, new Uint8Array(await preview.arrayBuffer()));
}

const output = await SpreadsheetFile.exportXlsx(workbook);
await output.save(path);
console.log(`SAVED ${path}`);
