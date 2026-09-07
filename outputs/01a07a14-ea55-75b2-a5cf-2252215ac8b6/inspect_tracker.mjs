import fs from "node:fs/promises";
import { FileBlob, SpreadsheetFile } from "@oai/artifact-tool";

const inputPath = "C:/Users/laiba/OneDrive/Desktop/Get-Estimates/outputs/01a0754c-e2d0-7391-8b4f-b92763036ed2/Get_Estimates_Off_Page_SEO_Master_Tracker.xlsx";
const outDir = "C:/Users/laiba/OneDrive/Desktop/Get-Estimates/outputs/01a07a14-ea55-75b2-a5cf-2252215ac8b6";
const workbook = await SpreadsheetFile.importXlsx(await FileBlob.load(inputPath));

const summary = await workbook.inspect({
  kind: "workbook,sheet,table",
  maxChars: 18000,
  tableMaxRows: 8,
  tableMaxCols: 18,
  tableMaxCellChars: 160,
});
console.log(summary.ndjson);

for (const name of ["Dashboard", "Backlink Register", "Opportunity Pipeline"]) {
  try {
    const preview = await workbook.render({ sheetName: name, autoCrop: "all", scale: 1, format: "png" });
    await fs.writeFile(`${outDir}/${name.replaceAll(" ", "_")}.png`, new Uint8Array(await preview.arrayBuffer()));
  } catch (error) {
    console.log(`RENDER_SKIP ${name}: ${error.message}`);
  }
}
