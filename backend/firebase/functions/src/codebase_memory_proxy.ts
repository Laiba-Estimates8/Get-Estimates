import {createHmac, timingSafeEqual} from "node:crypto";
import {spawn} from "node:child_process";
import {access, chmod, copyFile, mkdir, readdir, writeFile} from "node:fs/promises";
import path from "node:path";
import {logger} from "firebase-functions";
import {defineSecret} from "firebase-functions/params";
import {onRequest} from "firebase-functions/v2/https";

const codeGraphAccessToken = defineSecret("CODE_GRAPH_ACCESS_TOKEN");
const primaryProjectName = "C-Users-laiba-OneDrive-Desktop-Get-Estimates";
const runtimePort = 9749;
const sessionLifetimeSeconds = 7 * 24 * 60 * 60;

let runtimeReady: Promise<void> | null = null;

function safeEqual(left: string, right: string): boolean {
  const leftBuffer = Buffer.from(left);
  const rightBuffer = Buffer.from(right);
  return leftBuffer.length === rightBuffer.length && timingSafeEqual(leftBuffer, rightBuffer);
}

function sessionSignature(expiresAt: string, token: string): string {
  return createHmac("sha256", token).update(`codebase-memory:${expiresAt}`).digest("base64url");
}

function hasValidSession(cookieHeader: string | undefined, token: string): boolean {
  const session = cookieHeader
    ?.split(";")
    .map((part) => part.trim())
    .find((part) => part.startsWith("__session="))
    ?.slice("__session=".length);
  if (!session) return false;

  const [expiresAt, signature] = session.split(".");
  if (!expiresAt || !signature || Number(expiresAt) <= Date.now()) return false;
  return safeEqual(signature, sessionSignature(expiresAt, token));
}

function authScript(): string {
  return `(() => {
  const status = document.querySelector("#status");
  const form = document.querySelector("#unlock-form");
  const input = document.querySelector("#access-key");
  const unlock = async (key) => {
    status.textContent = "Unlocking native Codebase Memory…";
    status.classList.remove("error");
    const response = await fetch("/__auth", {
      method: "POST",
      headers: {"Content-Type": "application/json"},
      body: JSON.stringify({key}),
    });
    if (!response.ok) {
      status.textContent = "That protected-link key is not valid.";
      status.classList.add("error");
      return;
    }
    location.reload();
  };
  form.addEventListener("submit", (event) => {
    event.preventDefault();
    if (input.value.trim()) unlock(input.value.trim());
  });
  const key = new URLSearchParams(location.hash.slice(1)).get("key");
  if (key) {
    input.value = key;
    unlock(key);
  }
})();`;
}

function lockPage(): string {
  return `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="robots" content="noindex,nofollow,noarchive"><title>Protected Codebase Memory</title>
<style>html{color-scheme:dark}*{box-sizing:border-box}body{margin:0;min-height:100vh;display:grid;place-items:center;background:#07171d;color:#e4f5f2;font:14px Inter,system-ui,sans-serif}.card{width:min(540px,calc(100vw - 32px));padding:40px;border:1px solid #1c3c43;border-radius:22px;background:#0b2027;box-shadow:0 30px 90px #0008}.dot{width:9px;height:9px;border-radius:50%;background:#1da27e;box-shadow:0 0 18px #1da27e;display:inline-block;margin-right:9px}h1{margin:18px 0 10px;font-size:32px;letter-spacing:-.03em}p{color:#87a6a5;line-height:1.6}label{display:block;margin:24px 0 8px;color:#9ab8b7;font-size:11px;font-weight:700;letter-spacing:.08em}.row{display:flex;gap:9px}input{min-width:0;flex:1;padding:12px 13px;border:1px solid #24454b;border-radius:10px;background:#06161b;color:#e4f5f2;outline:none}button{padding:0 17px;border:0;border-radius:10px;background:#1da27e;color:#041713;font-weight:750;cursor:pointer}.status{min-height:20px;margin-top:15px;font-size:12px}.error{color:#ff8c83}@media(max-width:560px){.card{padding:28px}.row{flex-direction:column}button{padding:12px}}</style>
</head><body><main class="card"><div><span class="dot"></span><strong>Get Estimates Engineering</strong></div><h1>Codebase Memory</h1><p>The native graph server is protected. Open the complete private link or paste its access key.</p><form id="unlock-form"><label for="access-key">ACCESS KEY</label><div class="row"><input id="access-key" type="password" autocomplete="off" placeholder="Paste protected-link key"><button type="submit">Open graph</button></div></form><p id="status" class="status">Waiting for the protected link.</p></main><script src="/__auth.js"></script></body></html>`;
}

async function prepareRuntimeFiles(): Promise<{binary: string; home: string}> {
  const packageRoot = path.resolve(__dirname, "..");
  const assets = path.join(packageRoot, "assets", "codebase-memory");
  const home = path.join("/tmp", "codebase-memory-home");
  const cache = path.join(home, ".cache", "codebase-memory-mcp");
  const binary = path.join(assets, "codebase-memory-mcp");
  const databaseFiles = (await readdir(assets, {withFileTypes: true}))
    .filter((entry) => entry.isFile() && entry.name.endsWith(".db") && !entry.name.startsWith("_"))
    .map((entry) => entry.name);

  await access(binary);
  if (databaseFiles.length === 0) throw new Error("No Codebase Memory project databases were packaged");
  await mkdir(cache, {recursive: true});
  await chmod(binary, 0o755);
  await Promise.all(databaseFiles.map((fileName) =>
    copyFile(path.join(assets, fileName), path.join(cache, fileName)),
  ));

  await writeFile(path.join(cache, "config.json"), JSON.stringify({
    auto_index: false,
    auto_watch: false,
    ui_enabled: true,
    ui_port: runtimePort,
  }));
  return {binary, home};
}

async function waitForRuntime(): Promise<void> {
  const healthUrl = `http://127.0.0.1:${runtimePort}/api/project-health?name=${encodeURIComponent(primaryProjectName)}`;
  let lastError: unknown;
  for (let attempt = 0; attempt < 60; attempt += 1) {
    try {
      const response = await fetch(healthUrl);
      if (response.ok) return;
    } catch (error) {
      lastError = error;
    }
    await new Promise((resolve) => setTimeout(resolve, 500));
  }
  throw new Error(`Codebase Memory did not become ready: ${String(lastError ?? "timeout")}`);
}

async function ensureRuntime(): Promise<void> {
  if (runtimeReady) return runtimeReady;
  runtimeReady = (async () => {
    const {binary, home} = await prepareRuntimeFiles();
    const processHandle = spawn(binary, ["--cbm-daemon-internal", "--cbm-daemon-permanent"], {
      cwd: "/tmp",
      env: {...process.env, HOME: home},
      stdio: ["ignore", "pipe", "pipe"],
    });
    processHandle.stdout?.on("data", (data) => logger.info("codebase-memory", {message: String(data).trim()}));
    processHandle.stderr?.on("data", (data) => logger.warn("codebase-memory", {message: String(data).trim()}));
    processHandle.once("exit", (code, signal) => {
      logger.error("Codebase Memory runtime exited", {code, signal});
      runtimeReady = null;
    });
    await waitForRuntime();
  })().catch((error) => {
    runtimeReady = null;
    throw error;
  });
  return runtimeReady;
}

export const codebaseMemoryProxy = onRequest(
  {
    region: "us-central1",
    memory: "2GiB",
    timeoutSeconds: 60,
    concurrency: 10,
    maxInstances: 1,
    secrets: [codeGraphAccessToken],
  },
  async (request, response) => {
    response.set("X-Robots-Tag", "noindex, nofollow, noarchive");
    response.set("Referrer-Policy", "no-referrer");

    if (request.path === "/__auth.js") {
      response.set("Content-Type", "application/javascript; charset=utf-8");
      response.set("Cache-Control", "no-store");
      response.status(200).send(authScript());
      return;
    }

    const token = codeGraphAccessToken.value();
    if (request.path === "/__auth" && request.method === "POST") {
      const suppliedKey = typeof request.body?.key === "string" ? request.body.key : "";
      if (!safeEqual(suppliedKey, token)) {
        response.status(401).json({ok: false});
        return;
      }
      const expiresAt = String(Date.now() + sessionLifetimeSeconds * 1000);
      const session = `${expiresAt}.${sessionSignature(expiresAt, token)}`;
      response.set("Set-Cookie", `__session=${session}; Path=/; Max-Age=${sessionLifetimeSeconds}; HttpOnly; Secure; SameSite=Strict`);
      response.status(204).send();
      return;
    }

    if (!hasValidSession(request.headers.cookie, token)) {
      if (request.method === "GET" && request.accepts("html")) {
        response.set("Content-Type", "text/html; charset=utf-8");
        response.set("Cache-Control", "no-store");
        response.status(200).send(lockPage());
      } else {
        response.status(401).json({error: "authentication required"});
      }
      return;
    }

    try {
      await ensureRuntime();
      const upstreamUrl = `http://127.0.0.1:${runtimePort}${request.originalUrl}`;
      const headers = new Headers();
      for (const name of ["accept", "accept-language", "content-type", "range"]) {
        const value = request.header(name);
        if (value) headers.set(name, value);
      }
      const method = request.method.toUpperCase();
      const body: string | undefined = method === "GET" || method === "HEAD" ? undefined :
        request.is("application/json") ? JSON.stringify(request.body) : request.rawBody.toString("utf8");
      const upstream = await fetch(upstreamUrl, {method, headers, body, redirect: "manual"});
      response.status(upstream.status);
      for (const name of ["content-type", "cache-control", "content-length", "content-range", "accept-ranges", "content-security-policy", "location"]) {
        const value = upstream.headers.get(name);
        if (value) response.set(name, value);
      }
      const payload = Buffer.from(await upstream.arrayBuffer());
      response.send(payload);
    } catch (error) {
      logger.error("Codebase Memory proxy failed", error);
      response.status(503).json({error: "Codebase Memory is unavailable"});
    }
  },
);
