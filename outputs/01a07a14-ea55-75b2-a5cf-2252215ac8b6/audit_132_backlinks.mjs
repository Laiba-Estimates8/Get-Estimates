import fs from "node:fs/promises";

const sourcePath = "C:/Users/laiba/.codex/attachments/96a4e6f0-8b93-45e0-9d64-518babecc9de/pasted-text.txt";
const outputPath = "C:/Users/laiba/OneDrive/Desktop/Get-Estimates/outputs/01a07a14-ea55-75b2-a5cf-2252215ac8b6/audit_132_backlinks.json";
const urls = (await fs.readFile(sourcePath, "utf8")).split(/\r?\n/).map(x => x.trim()).filter(Boolean);
const supplied = new Set(urls.map(x => x.replace(/\/$/, "")));

function extractLinks(html, baseUrl) {
  const links = [];
  const regex = /<a\b[^>]*?href\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))/gi;
  for (const match of html.matchAll(regex)) {
    const raw = (match[1] ?? match[2] ?? match[3] ?? "").trim();
    if (!raw || raw.startsWith("#") || /^javascript:/i.test(raw) || /^mailto:/i.test(raw) || /^tel:/i.test(raw)) continue;
    try {
      const resolved = new URL(raw, baseUrl).href;
      links.push({ raw, resolved });
    } catch {}
  }
  return links;
}

async function audit(url) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 25000);
  try {
    const response = await fetch(url, { redirect: "follow", signal: controller.signal, headers: { "user-agent": "Mozilla/5.0 backlink-verification/1.0" } });
    const html = await response.text();
    const links = extractLinks(html, response.url);
    const directValid = links.filter(link => {
      try { return /^(www\.)?getestimates\.pk$/i.test(new URL(link.resolved).hostname); } catch { return false; }
    });
    const malformed = links.filter(link => /getestimates\.pk/i.test(link.raw) && !directValid.includes(link));
    const suppliedTierLinks = links.filter(link => supplied.has(link.resolved.replace(/\/$/, "")));
    return {
      url,
      status: response.status,
      finalUrl: response.url,
      live: response.ok,
      directValid,
      malformed,
      suppliedTierLinks,
      title: (html.match(/<title[^>]*>([\s\S]*?)<\/title>/i)?.[1] ?? "").replace(/<[^>]+>/g, "").replace(/\s+/g, " ").trim(),
      error: null,
    };
  } catch (error) {
    return { url, status: null, finalUrl: null, live: false, directValid: [], malformed: [], suppliedTierLinks: [], title: "", error: error.name === "AbortError" ? "timeout" : error.message };
  } finally {
    clearTimeout(timer);
  }
}

const results = [];
const concurrency = 8;
let cursor = 0;
async function worker() {
  while (true) {
    const index = cursor++;
    if (index >= urls.length) return;
    results[index] = await audit(urls[index]);
  }
}
await Promise.all(Array.from({ length: concurrency }, () => worker()));

const summary = {
  suppliedUrls: urls.length,
  uniqueUrls: new Set(urls).size,
  uniqueHostnames: new Set(urls.map(url => new URL(url).hostname)).size,
  liveHttp2xx: results.filter(x => x.status >= 200 && x.status < 300).length,
  non2xx: results.filter(x => x.status != null && (x.status < 200 || x.status >= 300)).length,
  requestErrors: results.filter(x => x.status == null).length,
  pagesWithValidDirectGetEstimatesLink: results.filter(x => x.directValid.length > 0).length,
  pagesWithMalformedGetEstimatesReference: results.filter(x => x.malformed.length > 0).length,
  pagesLinkingOnlyToAnotherSuppliedUrl: results.filter(x => x.directValid.length === 0 && x.suppliedTierLinks.length > 0).length,
  pagesWithNeitherDirectNorSuppliedTierLink: results.filter(x => x.directValid.length === 0 && x.suppliedTierLinks.length === 0).length,
};

await fs.writeFile(outputPath, JSON.stringify({ auditedAt: new Date().toISOString(), summary, results }, null, 2));
console.log(JSON.stringify(summary, null, 2));
console.log(outputPath);
