import fs from "node:fs/promises";
import { FileBlob, SpreadsheetFile } from "@oai/artifact-tool";

const dir = "C:/Users/laiba/OneDrive/Desktop/Get-Estimates/outputs/01a07a14-ea55-75b2-a5cf-2252215ac8b6";
const path = `${dir}/Get_Estimates_Off_Page_SEO_Master_Tracker.xlsx`;
const workbook = await SpreadsheetFile.importXlsx(await FileBlob.load(path));

for (const [sheetName, range, fileName] of [
  ["Dashboard", "A1:E21", "before_2026-09-09_Dashboard.png"],
  ["Opportunity Pipeline", "A1:J19", "before_2026-09-09_Opportunity_Pipeline.png"],
]) {
  const preview = await workbook.render({ sheetName, range, scale: 1, format: "png" });
  await fs.writeFile(`${dir}/${fileName}`, new Uint8Array(await preview.arrayBuffer()));
  const inspected = await workbook.inspect({ kind: "table", sheetId: sheetName, range, include: "values,formulas", tableMaxRows: 30, tableMaxCols: 12, maxChars: 25000 });
  console.log(`${sheetName}\n${inspected.ndjson}`);
}
