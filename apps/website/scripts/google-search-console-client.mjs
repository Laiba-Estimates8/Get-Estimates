import { createSign } from "node:crypto";

const READ_SCOPE = "https://www.googleapis.com/auth/webmasters.readonly";
const WRITE_SCOPE = "https://www.googleapis.com/auth/webmasters";
const TOKEN_ENDPOINT = "https://oauth2.googleapis.com/token";

function base64Url(value) {
  const input = typeof value === "string" ? value : JSON.stringify(value);
  return Buffer.from(input).toString("base64url");
}

async function parseResponse(response) {
  const text = await response.text();
  if (!response.ok) {
    let detail = text;
    try {
      const payload = JSON.parse(text);
      detail = payload.error?.message || payload.error_description || payload.error || text;
    } catch {
      // Keep the plain response text when Google did not return JSON.
    }
    throw new Error(`Google API request failed (${response.status}): ${String(detail).slice(0, 500)}`);
  }
  return text ? JSON.parse(text) : null;
}

async function exchangeRefreshToken() {
  const { GSC_CLIENT_ID, GSC_CLIENT_SECRET, GSC_REFRESH_TOKEN } = process.env;
  if (!GSC_CLIENT_ID || !GSC_CLIENT_SECRET || !GSC_REFRESH_TOKEN) return null;

  const response = await fetch(TOKEN_ENDPOINT, {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      client_id: GSC_CLIENT_ID,
      client_secret: GSC_CLIENT_SECRET,
      refresh_token: GSC_REFRESH_TOKEN,
      grant_type: "refresh_token",
    }),
  });
  const payload = await parseResponse(response);
  return payload.access_token;
}

async function exchangeServiceAccount(scope) {
  const raw = process.env.GSC_SERVICE_ACCOUNT_JSON;
  if (!raw) return null;

  let credentials;
  try {
    credentials = JSON.parse(raw);
  } catch {
    throw new Error("GSC_SERVICE_ACCOUNT_JSON is not valid JSON.");
  }
  if (!credentials.client_email || !credentials.private_key) {
    throw new Error("GSC_SERVICE_ACCOUNT_JSON must contain client_email and private_key.");
  }

  const issuedAt = Math.floor(Date.now() / 1000);
  const unsigned = `${base64Url({ alg: "RS256", typ: "JWT" })}.${base64Url({
    iss: credentials.client_email,
    scope,
    aud: credentials.token_uri || TOKEN_ENDPOINT,
    iat: issuedAt,
    exp: issuedAt + 3600,
  })}`;
  const signer = createSign("RSA-SHA256");
  signer.update(unsigned);
  signer.end();
  const assertion = `${unsigned}.${signer.sign(credentials.private_key).toString("base64url")}`;

  const response = await fetch(credentials.token_uri || TOKEN_ENDPOINT, {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  const payload = await parseResponse(response);
  return payload.access_token;
}

export async function getSearchConsoleAccessToken({ write = false } = {}) {
  if (process.env.GSC_ACCESS_TOKEN) return process.env.GSC_ACCESS_TOKEN;

  const refreshToken = await exchangeRefreshToken();
  if (refreshToken) return refreshToken;

  const serviceAccountToken = await exchangeServiceAccount(write ? WRITE_SCOPE : READ_SCOPE);
  if (serviceAccountToken) return serviceAccountToken;

  throw new Error(
    "Search Console authentication is not configured. Set GSC_SERVICE_ACCOUNT_JSON, " +
    "GSC_ACCESS_TOKEN, or GSC_CLIENT_ID + GSC_CLIENT_SECRET + GSC_REFRESH_TOKEN.",
  );
}

async function googleRequest(url, { token, method = "GET", body } = {}) {
  const response = await fetch(url, {
    method,
    headers: {
      authorization: `Bearer ${token}`,
      ...(body ? { "content-type": "application/json" } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  return parseResponse(response);
}

export function querySearchAnalytics({ token, siteUrl, body }) {
  return googleRequest(
    `https://www.googleapis.com/webmasters/v3/sites/${encodeURIComponent(siteUrl)}/searchAnalytics/query`,
    { token, method: "POST", body },
  );
}

export function inspectSearchConsoleUrl({ token, siteUrl, inspectionUrl }) {
  return googleRequest("https://searchconsole.googleapis.com/v1/urlInspection/index:inspect", {
    token,
    method: "POST",
    body: { inspectionUrl, siteUrl, languageCode: "en-US" },
  });
}

export function submitSearchConsoleSitemap({ token, siteUrl, sitemapUrl }) {
  return googleRequest(
    `https://www.googleapis.com/webmasters/v3/sites/${encodeURIComponent(siteUrl)}/sitemaps/${encodeURIComponent(sitemapUrl)}`,
    { token, method: "PUT" },
  );
}
