import fs from "node:fs/promises";
import { FileBlob, SpreadsheetFile } from "@oai/artifact-tool";

const root = "C:/Users/laiba/OneDrive/Desktop/Get-Estimates";
const inputPath = `${root}/outputs/01a05610-8cf0-7820-8524-067cf9b27e12/Get_Estimates_Off_Page_SEO_Master_Tracker.xlsx`;
const previewDir = `${root}/tmp/spreadsheets/current-previews`;

const workbook = await SpreadsheetFile.importXlsx(await FileBlob.load(inputPath));
console.log((await workbook.inspect({
  kind: "workbook,sheet,table",
  maxChars: 12000,
  tableMaxRows: 10,
  tableMaxCols: 14,
  tableMaxCellChars: 120,
})).ndjson);

await fs.mkdir(previewDir, { recursive: true });
for (const [sheetName, range, scale] of [
  ["Dashboard", "A1:E21", 0.9],
  ["Backlink Register", "A1:N14", 0.55],
  ["Opportunity Pipeline", "A1:J13", 0.6],
]) {
  const png = await workbook.render({ sheetName, range, scale, format: "png" });
  await fs.writeFile(
    `${previewDir}/${sheetName.replaceAll(" ", "_")}.png`,
    new Uint8Array(await png.arrayBuffer()),
  );
}
