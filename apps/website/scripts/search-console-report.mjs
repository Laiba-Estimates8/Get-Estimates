import { appendFile, mkdir, writeFile } from "node:fs/promises";
import path from "node:path";
import {
  getSearchConsoleAccessToken,
  inspectSearchConsoleUrl,
  querySearchAnalytics,
} from "./google-search-console-client.mjs";
import {
  SEARCH_CONSOLE_SITE,
  SEO_SEARCH_TARGETS,
  SEO_SPRINT_START,
} from "./seo-search-console-targets.mjs";

function argumentValue(name, fallback = "") {
  const index = process.argv.indexOf(name);
  return index >= 0 ? process.argv[index + 1] ?? fallback : fallback;
}

function isoDate(date) {
  return date.toISOString().slice(0, 10);
}

function addDays(date, days) {
  const result = new Date(date);
  result.setUTCDate(result.getUTCDate() + days);
  return result;
}

function aggregateRows(rows = []) {
  const totals = rows.reduce(
    (result, row) => {
      result.clicks += row.clicks || 0;
      result.impressions += row.impressions || 0;
      result.weightedPosition += (row.position || 0) * (row.impressions || 0);
      return result;
    },
    { clicks: 0, impressions: 0, weightedPosition: 0 },
  );
  return {
    clicks: totals.clicks,
    impressions: totals.impressions,
    ctr: totals.impressions ? totals.clicks / totals.impressions : null,
    averagePosition: totals.impressions ? totals.weightedPosition / totals.impressions : null,
  };
}

function formatNumber(value, digits = 1) {
  return value == null ? "No data" : Number(value).toFixed(digits);
}

function inspectionSummary(payload) {
  const status = payload.inspectionResult?.indexStatusResult ?? {};
  return {
    verdict: status.verdict || "UNKNOWN",
    coverageState: status.coverageState || "Unknown",
    indexingState: status.indexingState || "Unknown",
    pageFetchState: status.pageFetchState || "Unknown",
    robotsTxtState: status.robotsTxtState || "Unknown",
    lastCrawlTime: status.lastCrawlTime || null,
    googleCanonical: status.googleCanonical || null,
    userCanonical: status.userCanonical || null,
    referringUrls: status.referringUrls || [],
    sitemap: status.sitemap || [],
  };
}

function markdownReport(report) {
  const lines = [
    `# Search Console keyword report — ${report.generatedAt.slice(0, 10)}`,
    "",
    `Property: \`${report.siteUrl}\``,
    `Data window: ${report.startDate} to ${report.endDate} (Pakistan web search)`,
    `Sprint day: ${report.sprintDay}`,
    "",
    "| Priority | Keyword | Impressions | Clicks | CTR | Average position | Index verdict | Coverage |",
    "| ---: | --- | ---: | ---: | ---: | ---: | --- | --- |",
  ];
  report.targets.forEach((target) => {
    lines.push(
      `| ${target.priority} | ${target.keyword} | ${target.performance.impressions} | ` +
      `${target.performance.clicks} | ${target.performance.ctr == null ? "No data" : `${(target.performance.ctr * 100).toFixed(1)}%`} | ` +
      `${formatNumber(target.performance.averagePosition)} | ${target.inspection.verdict} | ${target.inspection.coverageState} |`,
    );
  });
  lines.push(
    "",
    "Average position is Search Console's impression-weighted metric, not a guaranteed live rank for every user or device.",
    "Zero impressions means Search Console returned no row for that exact query and page in the selected window.",
    "",
  );
  return lines.join("\n");
}

const dryRun = process.argv.includes("--dry-run");
const requestedDays = Number(argumentValue("--days", "28"));
if (!Number.isInteger(requestedDays) || requestedDays < 1 || requestedDays > 90) {
  throw new Error("--days must be an integer between 1 and 90.");
}

if (dryRun) {
  console.log(JSON.stringify({ siteUrl: SEARCH_CONSOLE_SITE, days: requestedDays, targets: SEO_SEARCH_TARGETS }, null, 2));
  process.exit(0);
}

const today = new Date();
const endDate = addDays(today, -2);
const startDate = addDays(endDate, -(requestedDays - 1));
const token = await getSearchConsoleAccessToken({ write: false });
const targetReports = [];

for (const target of SEO_SEARCH_TARGETS) {
  const performancePayload = await querySearchAnalytics({
    token,
    siteUrl: SEARCH_CONSOLE_SITE,
    body: {
      startDate: isoDate(startDate),
      endDate: isoDate(endDate),
      dimensions: ["date", "device"],
      type: "web",
      dataState: "final",
      aggregationType: "auto",
      rowLimit: 25000,
      dimensionFilterGroups: [{
        groupType: "and",
        filters: [
          { dimension: "country", operator: "equals", expression: "pak" },
          { dimension: "query", operator: "equals", expression: target.keyword },
          { dimension: "page", operator: "equals", expression: target.page },
        ],
      }],
    },
  });
  const inspectionPayload = await inspectSearchConsoleUrl({
    token,
    siteUrl: SEARCH_CONSOLE_SITE,
    inspectionUrl: target.page,
  });
  targetReports.push({
    ...target,
    performance: aggregateRows(performancePayload.rows),
    inspection: inspectionSummary(inspectionPayload),
  });
}

const report = {
  generatedAt: new Date().toISOString(),
  siteUrl: SEARCH_CONSOLE_SITE,
  startDate: isoDate(startDate),
  endDate: isoDate(endDate),
  sprintStart: SEO_SPRINT_START,
  sprintDay: Math.max(1, Math.floor((today - new Date(`${SEO_SPRINT_START}T00:00:00Z`)) / 86400000) + 1),
  targets: targetReports,
};
const markdown = markdownReport(report);
const outputDir = path.resolve(argumentValue(
  "--output-dir",
  path.join("output", "seo", "search-console", report.generatedAt.slice(0, 10)),
));
await mkdir(outputDir, { recursive: true });
await Promise.all([
  writeFile(path.join(outputDir, "search-console-keyword-report.json"), `${JSON.stringify(report, null, 2)}\n`),
  writeFile(path.join(outputDir, "search-console-keyword-report.md"), markdown),
]);

const summaryFile = argumentValue("--summary-file", process.env.GITHUB_STEP_SUMMARY || "");
if (summaryFile) await appendFile(summaryFile, `${markdown}\n`);
console.log(markdown);
console.log(`Reports written to ${outputDir}`);
