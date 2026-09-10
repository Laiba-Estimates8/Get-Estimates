import {
  getSearchConsoleAccessToken,
  submitSearchConsoleSitemap,
} from "./google-search-console-client.mjs";
import {
  SEARCH_CONSOLE_SITE,
  SEARCH_CONSOLE_SITEMAP,
} from "./seo-search-console-targets.mjs";

if (process.argv.includes("--dry-run")) {
  console.log(JSON.stringify({ siteUrl: SEARCH_CONSOLE_SITE, sitemapUrl: SEARCH_CONSOLE_SITEMAP }, null, 2));
  process.exit(0);
}

const token = await getSearchConsoleAccessToken({ write: true });
await submitSearchConsoleSitemap({
  token,
  siteUrl: SEARCH_CONSOLE_SITE,
  sitemapUrl: SEARCH_CONSOLE_SITEMAP,
});
console.log(`Submitted ${SEARCH_CONSOLE_SITEMAP} for ${SEARCH_CONSOLE_SITE}.`);
