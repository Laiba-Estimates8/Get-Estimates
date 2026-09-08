import fs from "node:fs/promises";
import { FileBlob, SpreadsheetFile } from "@oai/artifact-tool";

const base = "C:/Users/laiba/OneDrive/Desktop/Get-Estimates/outputs/01a07a14-ea55-75b2-a5cf-2252215ac8b6";
const workbook = await SpreadsheetFile.importXlsx(await FileBlob.load(`${base}/Get_Estimates_Off_Page_SEO_Master_Tracker.xlsx`));
const audit = JSON.parse(await fs.readFile(`${base}/audit_2026-09-08_backlinks.json`, "utf8"));
const backlinks = workbook.worksheets.getItem("Backlink Register");
const existingUrls = new Set(backlinks.getRange("C6:C1000").values.flat().filter((x) => typeof x === "string" && /^https?:/i.test(x)).map((x) => x.replace(/\/$/, "")));
const newResults = audit.results.filter((result) => !existingUrls.has(result.url.replace(/\/$/, "")));
const overlapResults = audit.results.filter((result) => existingUrls.has(result.url.replace(/\/$/, "")));
const out = {
  existingUrls: existingUrls.size,
  suppliedToday: audit.results.length,
  overlap: overlapResults.length,
  newUrls: newResults.length,
  newDirect: newResults.filter((x) => x.direct.length > 0).length,
  newTierOnly: newResults.filter((x) => x.direct.length === 0 && x.tier.length > 0).length,
  newNeither: newResults.filter((x) => x.direct.length === 0 && x.tier.length === 0).length,
  nishanAlreadyTracked: [...existingUrls].some((x) => /nishan\.pk/i.test(x)),
  newResults,
};
await fs.writeFile(`${base}/compare_2026-09-08_inventory.json`, JSON.stringify(out, null, 2));
console.log(JSON.stringify({ ...out, newResults: undefined }, null, 2));

for (const [sheetId, range] of [["Dashboard", "A1:E21"], ["Entity & Citations", "A1:K20"], ["Opportunity Pipeline", "A1:J25"], ["Backlink Register", "A137:N146"]]) {
  const inspected = await workbook.inspect({ kind: "table", sheetId, range, include: "values,formulas", tableMaxRows: 30, tableMaxCols: 16, maxChars: 16000 });
  console.log(`CURRENT ${sheetId}\n${inspected.ndjson}`);
  const rendered = await workbook.render({ sheetName: sheetId, range, scale: 1, format: "png" });
  await fs.writeFile(`${base}/before_2026-09-08_${sheetId.replaceAll(" ", "_").replaceAll("&", "and")}.png`, new Uint8Array(await rendered.arrayBuffer()));
}
