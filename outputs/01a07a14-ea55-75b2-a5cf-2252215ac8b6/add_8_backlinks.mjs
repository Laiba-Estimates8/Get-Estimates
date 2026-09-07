import fs from "node:fs/promises";
import { FileBlob, SpreadsheetFile } from "@oai/artifact-tool";

const outputDir = "C:/Users/laiba/OneDrive/Desktop/Get-Estimates/outputs/01a07a14-ea55-75b2-a5cf-2252215ac8b6";
const workbookPath = `${outputDir}/Get_Estimates_Off_Page_SEO_Master_Tracker.xlsx`;
const workbook = await SpreadsheetFile.importXlsx(await FileBlob.load(workbookPath));
const dashboard = workbook.worksheets.getItem("Dashboard");
const backlinks = workbook.worksheets.getItem("Backlink Register");

const rows = [
  [46272, "montykupb756232.pointblog.net", "https://montykupb756232.pointblog.net/pakistani-house-project-cost-projections-your-fast-overview-97125312", 200, "Yes", "https://getestimates.pk/", 200, "4. Railings & Grills", "Follow (no rel attribute)", "Generated SEO article; relevant construction topic", "Live HTTP response; no independent index evidence", "Not refreshed", "Monitor only", "No"],
  [46272, "construction-cost-pakist961457.blogdigy.com", "https://construction-cost-pakist961457.blogdigy.com/pakistani-home-building-price-estimates-your-simple-guide-70329247", 200, "Yes", "https://getestimates.pk/", 200, "Doors", "Follow (no rel attribute)", "Generated SEO article; relevant construction topic", "Live HTTP response; no independent index evidence", "Not refreshed", "Monitor only", "No"],
  [46272, "entrance-gate-design206322.blog5.net", "https://entrance-gate-design206322.blog5.net/97060258/pakistani-residence-construction-price-calculations-your-simple-handbook", 200, "Yes", "https://getestimates.pk/", 200, "3. Windows Cluster", "Follow (no rel attribute)", "Generated SEO article; relevant construction topic", "Live HTTP response; no independent index evidence", "Not refreshed", "Monitor only", "No"],
  [46272, "jaypxhy914437.mpeblog.com", "https://jaypxhy914437.mpeblog.com/78424789/pakistan-residence-project-price-estimates-your-simple-handbook", 200, "No", null, null, null, null, "No relevant outbound link", "Live HTTP response; no independent index evidence", "Not refreshed", "Reject", "No"],
  [46272, "i-would-build-the-seo-ar975391.blognody.com", "https://i-would-build-the-seo-ar975391.blognody.com/54107915/pakistan-home-construction-cost-estimates-your-simple-handbook", 200, "Yes", "https://getestimates.pk/", 200, "so these should be treated as core SEO keyword clusters rather than unrelated keywords.", "Follow (no rel attribute)", "Generated SEO article; relevant construction topic", "Live HTTP response; no independent index evidence", "Not refreshed", "Monitor only", "No"],
  [46272, "frontelevationpakistan120074.activoblog.com", "https://frontelevationpakistan120074.activoblog.com/284470/pk-home-building-price-estimates-your-simple-guide", 200, "Yes", "https://getestimates.pk/", 200, "railing design Pakistan", "Follow (no rel attribute)", "Generated SEO article; relevant construction topic", "Live HTTP response; no independent index evidence", "Not refreshed", "Monitor only", "No"],
  [46272, "5-marla-house-constructi187417.veronicablog.com", "https://5-marla-house-constructi187417.veronicablog.com/62336373/pk-residence-construction-price-calculations-your-fast-overview", 200, "Yes", "https://getestimates.pk/", 200, "Doors", "Follow (no rel attribute)", "Generated SEO article; relevant construction topic", "Live HTTP response; no independent index evidence", "Not refreshed", "Monitor only", "No"],
  [46272, "i-would-build-the-seo-ar615665.newsyblog.com", "https://i-would-build-the-seo-ar615665.newsyblog.com/1066728/pakistani-home-building-expense-projections-your-quick-handbook", 200, "Yes", "https://getestimates.pk/", 200, "grey structure cost Pakistan", "Follow (no rel attribute)", "Generated SEO article; relevant construction topic", "Live HTTP response; no independent index evidence", "Not refreshed", "Monitor only", "No"],
];

backlinks.tables.items[0].rows.add(null, rows);
backlinks.getRange("A2:N2").values = [["140 supplied network URLs audited. Seven newly supplied pages have working direct links, but network quality is excluded from the accepted authority baseline.", null, null, null, null, null, null, null, null, null, null, null, null, null]];
backlinks.getRange("A139:N146").format.wrapText = true;
backlinks.getRange("A139:N146").format.verticalAlignment = "center";
backlinks.getRange("A139:N146").format.rowHeightPx = 76;
backlinks.getRange("A139:A146").format.numberFormat = "yyyy-mm-dd";

dashboard.getRange("E9").values = [[140]];
dashboard.getRange("A10").values = [["Supplied network URLs excluded from authority count"]];
dashboard.getRange("B10").values = [[140]];
dashboard.getRange("D10").values = [["Supplied direct links working"]];
dashboard.getRange("E10").values = [[7]];
dashboard.getRange("A14:E14").values = [[
  "Review 140 supplied network URLs",
  "Monitor",
  "Latest 8 pages return 200; 7 link directly to the working homepage and 1 has no Get Estimates link",
  "Retain as low-quality network signals; do not build more or count them as accepted authority",
  "No action required",
]];

workbook.recalculate();

for (const [sheetId, range] of [["Dashboard", "A1:E21"], ["Backlink Register", "A133:N146"]]) {
  const result = await workbook.inspect({ kind: "table", sheetId, range, include: "values,formulas", tableMaxRows: 24, tableMaxCols: 16, maxChars: 18000 });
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
  ["Dashboard", "A1:E21", "updated_Dashboard"],
  ["Backlink Register", "A133:N146", "updated_Backlink_Register_bottom"],
]) {
  const preview = await workbook.render({ sheetName: name, range, scale: 1, format: "png" });
  await fs.writeFile(`${outputDir}/${suffix}.png`, new Uint8Array(await preview.arrayBuffer()));
}

const output = await SpreadsheetFile.exportXlsx(workbook);
await output.save(workbookPath);
console.log(`SAVED ${workbookPath}`);
