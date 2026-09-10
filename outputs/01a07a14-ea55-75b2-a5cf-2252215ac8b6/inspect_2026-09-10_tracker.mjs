import { FileBlob, SpreadsheetFile } from "@oai/artifact-tool";

const path = "C:/Users/laiba/OneDrive/Desktop/Get-Estimates/outputs/01a07a14-ea55-75b2-a5cf-2252215ac8b6/Get_Estimates_Off_Page_SEO_Master_Tracker.xlsx";
const workbook = await SpreadsheetFile.importXlsx(await FileBlob.load(path));

for (const [sheetId, range] of [
  ["Dashboard", "A1:E24"],
  ["Opportunity Pipeline", "A1:J30"],
  ["Backlink Register", "A260:N280"],
  ["Entity & Citations", "A1:I30"],
]) {
  const inspected = await workbook.inspect({
    kind: "match",
    sheetId,
    range,
    searchTerm: "Nishan|Developing Pakistan|Modern Contractor Solutions|ConstructMagazine",
    options: { useRegex: true, maxResults: 100 },
    summary: `${sheetId} candidate duplicate check`,
  });
  console.log(`${sheetId}\n${inspected.ndjson}`);
}

const pipeline = await workbook.inspect({
  kind: "table",
  sheetId: "Opportunity Pipeline",
  range: "A1:J30",
  include: "values,formulas",
  tableMaxRows: 35,
  tableMaxCols: 12,
  maxChars: 30000,
});
console.log(`PIPELINE\n${pipeline.ndjson}`);

const entity = await workbook.inspect({
  kind: "table",
  sheetId: "Entity & Citations",
  range: "A1:I22",
  include: "values,formulas",
  tableMaxRows: 25,
  tableMaxCols: 12,
  maxChars: 24000,
});
console.log(`ENTITY\n${entity.ndjson}`);

const backlinkTail = await workbook.inspect({
  kind: "table",
  sheetId: "Backlink Register",
  range: "A258:N276",
  include: "values,formulas",
  tableMaxRows: 25,
  tableMaxCols: 16,
  maxChars: 26000,
});
console.log(`BACKLINK_TAIL\n${backlinkTail.ndjson}`);

