import fs from "node:fs/promises";
import { FileBlob, SpreadsheetFile } from "@oai/artifact-tool";

const dir = "C:/Users/laiba/OneDrive/Desktop/Get-Estimates/outputs/01a07a14-ea55-75b2-a5cf-2252215ac8b6";
const path = `${dir}/Get_Estimates_Off_Page_SEO_Master_Tracker.xlsx`;
const workbook = await SpreadsheetFile.importXlsx(await FileBlob.load(path));
const dashboard = workbook.worksheets.getItem("Dashboard");
const backlinks = workbook.worksheets.getItem("Backlink Register");
const entities = workbook.worksheets.getItem("Entity & Citations");
const pipeline = workbook.worksheets.getItem("Opportunity Pipeline");

dashboard.getRange("A2:E2").values = [["Live evidence baseline and operating tracker | 9 September 2026", null, null, null, null]];
dashboard.getRange("A14:E14").values = [[
  "Monitor supplied network inventory",
  "Monitor",
  "264 supplied pages retained; 21 direct network links remain monitor-only; no new independent authority placement found today",
  "Refresh Search Console and continue monitoring without expanding the generated network",
  "No action required",
]];
dashboard.getRange("C15").values = [["BeBee source, exact search result and Get Estimates destination reverified on 9 September; accepted authority total remains 1"]];
dashboard.getRange("D15").values = [["Recheck weekly and refresh Search Console external links"]];
dashboard.getRange("C19").values = [["40 prospects qualified; 25 tailored messages prepared; 5 address failures; 0 editorial acceptances; Dawn checkpoint returned no reply"]];
dashboard.getRange("D19").values = [["Authorize exact recipients before any send; IAP publication pitch is now prepared for info@iap.com.pk"]];

backlinks.getRange("A6").values = [[46274]];
backlinks.getRange("D6:G6").values = [[200, "Yes", "https://getestimates.pk/", 200]];
backlinks.getRange("M6:N6").values = [["Accept", "Yes"]];
backlinks.getRange("K6:L6").values = [["Live source, exact search result and destination checked 2026-09-09", "Not refreshed"]];
backlinks.getRange("A6").format.numberFormat = "yyyy-mm-dd";
entities.getRange("I8").values = [[46274]];
entities.getRange("I8").format.numberFormat = "yyyy-mm-dd";

pipeline.getRange("A2:J2").values = [["Free and relevant routes only. Five pitches are prepared; two additional research routes were assessed, and no message or form was submitted on 9 September 2026.", null, null, null, null, null, null, null, null, null]];
pipeline.getRange("A7:J7").values = [[
  "P1",
  "Institute of Architects Pakistan",
  "https://iap.com.pk/bae-iap-secretariat/",
  "Journal/editorial contribution",
  "High",
  "Evidence-based homeowner project briefing and scope-quality article",
  "https://getestimates.pk/",
  "Pitch prepared",
  "Yes",
  "Send only after approval to info@iap.com.pk, Media & Publication Officer",
]];
pipeline.getRange("A20:J21").values = [
  ["Research", "Journal of Research in Architecture and Planning", "https://jrap.neduet.edu.pk/guidelines.html", "Peer-reviewed research paper", "Medium", "Original study on homeowner briefing quality and early cost planning", "https://getestimates.pk/", "Conditional - research only", "No", "Use only with original research, named qualified authors and full academic method; publication process is 5-6 months"],
  ["Research", "Pakistan Society of Civil Engineers", "https://psce.org.pk/", "Professional magazine contribution", "Medium", "Construction planning or cost-scope professional article", "https://getestimates.pk/", "Hold - current route unconfirmed", "No", "Older magazine issues invited contributions, but confirm a current editorial route before preparing or sending"],
];
pipeline.getRange("A20:J21").format.wrapText = true;
pipeline.getRange("A20:J21").format.verticalAlignment = "center";
pipeline.getRange("A20:J21").format.rowHeightPx = 82;

workbook.recalculate();

for (const [sheetId, range] of [
  ["Dashboard", "A1:E21"],
  ["Opportunity Pipeline", "A1:J21"],
  ["Backlink Register", "A1:N8"],
  ["Entity & Citations", "A1:I14"],
]) {
  const inspected = await workbook.inspect({ kind: "table", sheetId, range, include: "values,formulas", tableMaxRows: 30, tableMaxCols: 16, maxChars: 30000 });
  console.log(`${sheetId}\n${inspected.ndjson}`);
}

const errors = await workbook.inspect({
  kind: "match",
  searchTerm: "#REF!|#DIV/0!|#VALUE!|#NAME\\?|#N/A|#NUM!|#NULL!|#SPILL!|#CALC!",
  options: { useRegex: true, maxResults: 300 },
  summary: "2026-09-09 formula error scan",
});
console.log(`FORMULA_ERRORS\n${errors.ndjson}`);

for (const [sheetName, range, fileName] of [
  ["Dashboard", "A1:E21", "final_2026-09-09_Dashboard.png"],
  ["Opportunity Pipeline", "A1:J21", "final_2026-09-09_Opportunity_Pipeline.png"],
  ["Backlink Register", "A1:N8", "final_2026-09-09_Backlink_Register_top.png"],
]) {
  const preview = await workbook.render({ sheetName, range, scale: 1, format: "png" });
  await fs.writeFile(`${dir}/${fileName}`, new Uint8Array(await preview.arrayBuffer()));
}

const output = await SpreadsheetFile.exportXlsx(workbook);
await output.save(path);
console.log(`SAVED ${path}`);
