import fs from "node:fs/promises";

const sourcePath = "C:/Users/laiba/.codex/attachments/cc2ba257-581e-49c7-a13e-ef0169c67311/pasted-text.txt";
const outputPath = "C:/Users/laiba/OneDrive/Desktop/Get-Estimates/outputs/01a07a14-ea55-75b2-a5cf-2252215ac8b6/audit_2026-09-08_backlinks.json";
const urls = [...new Set((await fs.readFile(sourcePath, "utf8")).split(/\r?\n/).map((x) => x.trim()).filter(Boolean))];
const supplied = new Set(urls.map((x) => x.replace(/\/$/, "")));

function cleanText(value) {
  return value.replace(/<[^>]+>/g, " ").replace(/&amp;/gi, "&").replace(/&#x20;/gi, " ").replace(/\s+/g, " ").trim();
}

function extractLinks(html, baseUrl) {
  const links = [];
  const regex = /<a\b([^>]*)>([\s\S]*?)<\/a>/gi;
  for (const match of html.matchAll(regex)) {
    const attrs = match[1] ?? "";
    const hrefMatch = attrs.match(/href\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))/i);
    const raw = (hrefMatch?.[1] ?? hrefMatch?.[2] ?? hrefMatch?.[3] ?? "").trim();
    if (!raw || raw.startsWith("#") || /^(javascript|mailto|tel):/i.test(raw)) continue;
    const relMatch = attrs.match(/rel\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))/i);
    try {
      links.push({
        raw,
        resolved: new URL(raw, baseUrl).href,
        anchor: cleanText(match[2] ?? ""),
        rel: (relMatch?.[1] ?? relMatch?.[2] ?? relMatch?.[3] ?? "").trim(),
      });
    } catch {}
  }
  return links;
}

async function fetchPage(url) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 30000);
  try {
    const response = await fetch(url, {
      redirect: "follow",
      signal: controller.signal,
      headers: { "user-agent": "Mozilla/5.0 backlink-verification/1.0" },
    });
    const html = await response.text();
    const links = extractLinks(html, response.url);
    const direct = links.filter((link) => {
      try { return /^(www\.)?getestimates\.pk$/i.test(new URL(link.resolved).hostname); } catch { return false; }
    });
    const malformed = links.filter((link) => /getestimates\.pk/i.test(link.raw) && !direct.includes(link));
    const tier = links.filter((link) => supplied.has(link.resolved.replace(/\/$/, "")));
    const robots = [...html.matchAll(/<meta\b[^>]*name\s*=\s*["']robots["'][^>]*>/gi)].map((m) => m[0]).join(" ");
    return {
      url,
      status: response.status,
      finalUrl: response.url,
      live: response.ok,
      title: cleanText(html.match(/<title[^>]*>([\s\S]*?)<\/title>/i)?.[1] ?? ""),
      noindex: /noindex/i.test(robots),
      direct,
      malformed,
      tier,
      error: null,
    };
  } catch (error) {
    return { url, status: null, finalUrl: null, live: false, title: "", noindex: null, direct: [], malformed: [], tier: [], error: error.name === "AbortError" ? "timeout" : error.message };
  } finally {
    clearTimeout(timer);
  }
}

const results = Array(urls.length);
let cursor = 0;
async function worker() {
  while (true) {
    const index = cursor++;
    if (index >= urls.length) return;
    results[index] = await fetchPage(urls[index]);
  }
}
await Promise.all(Array.from({ length: 12 }, worker));

const destinations = [...new Set(results.flatMap((result) => result.direct.map((link) => link.resolved)))];
const destinationChecks = {};
for (const destination of destinations) {
  const checked = await fetchPage(destination);
  destinationChecks[destination] = { status: checked.status, finalUrl: checked.finalUrl, live: checked.live, error: checked.error };
}

const summary = {
  suppliedUrls: urls.length,
  uniqueUrls: urls.length,
  uniqueHostnames: new Set(urls.map((url) => new URL(url).hostname)).size,
  liveHttp2xx: results.filter((x) => x.status >= 200 && x.status < 300).length,
  non2xx: results.filter((x) => x.status != null && (x.status < 200 || x.status >= 300)).length,
  requestErrors: results.filter((x) => x.status == null).length,
  pagesWithDirectGetEstimatesLink: results.filter((x) => x.direct.length > 0).length,
  directLinksWithNoRelAttribute: results.filter((x) => x.direct.some((link) => !link.rel)).length,
  pagesWithMalformedGetEstimatesReference: results.filter((x) => x.malformed.length > 0).length,
  pagesLinkingOnlyToAnotherSuppliedUrl: results.filter((x) => x.direct.length === 0 && x.tier.length > 0).length,
  pagesWithNeitherDirectNorSuppliedTierLink: results.filter((x) => x.direct.length === 0 && x.tier.length === 0).length,
  pagesWithNoindex: results.filter((x) => x.noindex === true).length,
};

await fs.writeFile(outputPath, JSON.stringify({ auditedAt: new Date().toISOString(), summary, destinationChecks, results }, null, 2));
console.log(JSON.stringify(summary, null, 2));
console.log(JSON.stringify(destinationChecks, null, 2));
console.log(outputPath);
