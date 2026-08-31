import { createCipheriv, randomBytes } from "node:crypto";
import { gzipSync } from "node:zlib";
import { mkdir, writeFile } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const project = process.env.CODE_GRAPH_PROJECT ??
  "C-Users-laiba-OneDrive-Desktop-Get-Estimates";
const maxNodes = Number(process.env.CODE_GRAPH_MAX_NODES ?? "5000");
const source = new URL("http://127.0.0.1:9749/api/layout");
source.searchParams.set("project", project);
source.searchParams.set("max_nodes", String(maxNodes));

const response = await fetch(source);
if (!response.ok) {
  throw new Error(`Graph export failed: HTTP ${response.status}`);
}

const graph = await response.json();
if (!Array.isArray(graph.nodes) || !Array.isArray(graph.edges)) {
  throw new Error("Graph export returned an unexpected payload");
}

const key = randomBytes(32);
const iv = randomBytes(12);
const compressed = gzipSync(Buffer.from(JSON.stringify(graph)), { level: 9 });
const cipher = createCipheriv("aes-256-gcm", key, iv);
const encrypted = Buffer.concat([cipher.update(compressed), cipher.final()]);
const tag = cipher.getAuthTag();
const payload = Buffer.concat([iv, tag, encrypted]);

const here = path.dirname(fileURLToPath(import.meta.url));
const output = path.join(here, "public");
await mkdir(output, { recursive: true });
await writeFile(path.join(output, "graph.enc"), payload);
await writeFile(
  path.join(output, "snapshot.json"),
  `${JSON.stringify({
    generatedAt: new Date().toISOString(),
    nodes: graph.nodes.length,
    edges: graph.edges.length,
    totalNodes: graph.total_nodes ?? graph.nodes.length,
    encryption: "AES-256-GCM",
  }, null, 2)}\n`,
);

const fragmentKey = key.toString("base64url");
console.log(`SNAPSHOT_NODES=${graph.nodes.length}`);
console.log(`SNAPSHOT_EDGES=${graph.edges.length}`);
console.log(`SNAPSHOT_BYTES=${payload.length}`);
console.log(`FRAGMENT_KEY=${fragmentKey}`);

