const $ = (selector) => document.querySelector(selector);
const unlock = $("#unlock");
const workspace = $("#workspace");
const status = $("#unlock-status");
const keyInput = $("#key-input");
const canvas = $("#graph");
const ctx = canvas.getContext("2d");

let graph;
let meta;
let width = 1;
let height = 1;
let zoom = 1;
let panX = 0;
let panY = 0;
let dragging = false;
let dragX = 0;
let dragY = 0;
let selected = null;
let query = "";
let activeLabels = new Set();
let nodeById = new Map();

function decodeKey(value) {
  const normalized = value.replace(/-/g, "+").replace(/_/g, "/");
  const padded = normalized.padEnd(Math.ceil(normalized.length / 4) * 4, "=");
  return Uint8Array.from(atob(padded), (char) => char.charCodeAt(0));
}

async function gunzip(bytes) {
  const stream = new Blob([bytes]).stream().pipeThrough(new DecompressionStream("gzip"));
  return new Uint8Array(await new Response(stream).arrayBuffer());
}

async function decryptGraph(fragmentKey) {
  status.classList.remove("error");
  status.textContent = "Downloading and decrypting the protected snapshot…";
  const keyBytes = decodeKey(fragmentKey.trim());
  if (keyBytes.length !== 32) throw new Error("The access key is incomplete.");
  const [payloadResponse, metaResponse] = await Promise.all([
    fetch("/graph.enc", { cache: "no-store" }),
    fetch("/snapshot.json", { cache: "no-store" }),
  ]);
  if (!payloadResponse.ok) throw new Error("The encrypted graph snapshot is unavailable.");
  const payload = new Uint8Array(await payloadResponse.arrayBuffer());
  meta = metaResponse.ok ? await metaResponse.json() : {};
  const iv = payload.slice(0, 12);
  const tag = payload.slice(12, 28);
  const encrypted = payload.slice(28);
  const ciphertext = new Uint8Array(encrypted.length + tag.length);
  ciphertext.set(encrypted);
  ciphertext.set(tag, encrypted.length);
  const key = await crypto.subtle.importKey("raw", keyBytes, "AES-GCM", false, ["decrypt"]);
  let compressed;
  try {
    compressed = await crypto.subtle.decrypt({ name: "AES-GCM", iv, tagLength: 128 }, key, ciphertext);
  } catch {
    throw new Error("That access key could not decrypt this snapshot.");
  }
  const plain = await gunzip(compressed);
  return JSON.parse(new TextDecoder().decode(plain));
}

function normaliseGraph(data) {
  const xs = data.nodes.map((node) => node.x);
  const ys = data.nodes.map((node) => node.y);
  const minX = Math.min(...xs);
  const maxX = Math.max(...xs);
  const minY = Math.min(...ys);
  const maxY = Math.max(...ys);
  data.nodes.forEach((node) => {
    node.nx = (node.x - minX) / Math.max(1, maxX - minX) - 0.5;
    node.ny = (node.y - minY) / Math.max(1, maxY - minY) - 0.5;
  });
  nodeById = new Map(data.nodes.map((node) => [node.id, node]));
}

function fitGraph() {
  zoom = Math.min(width, height) * 0.82;
  panX = width / 2;
  panY = height / 2;
  draw();
}

function visible(node) {
  if (activeLabels.size && !activeLabels.has(node.label)) return false;
  if (!query) return true;
  const haystack = `${node.name} ${node.file_path ?? ""} ${node.qualified_name ?? ""}`.toLowerCase();
  return haystack.includes(query);
}

function screenPoint(node) {
  return { x: node.nx * zoom + panX, y: node.ny * zoom + panY };
}

function resize() {
  const rect = canvas.getBoundingClientRect();
  const ratio = Math.min(devicePixelRatio || 1, 2);
  width = rect.width;
  height = rect.height;
  canvas.width = Math.round(width * ratio);
  canvas.height = Math.round(height * ratio);
  ctx.setTransform(ratio, 0, 0, ratio, 0, 0);
  if (graph && !panX) fitGraph(); else draw();
}

function draw() {
  if (!graph) return;
  ctx.clearRect(0, 0, width, height);
  const filtered = new Set(graph.nodes.filter(visible).map((node) => node.id));
  ctx.lineWidth = 0.55;
  ctx.strokeStyle = "rgba(92, 217, 168, 0.16)";
  ctx.beginPath();
  let edgeCount = 0;
  for (const edge of graph.edges) {
    if (!filtered.has(edge.source) || !filtered.has(edge.target)) continue;
    const source = screenPoint(nodeById.get(edge.source));
    const target = screenPoint(nodeById.get(edge.target));
    ctx.moveTo(source.x, source.y);
    ctx.lineTo(target.x, target.y);
    edgeCount += 1;
  }
  ctx.stroke();

  let nodeCount = 0;
  for (const node of graph.nodes) {
    if (!filtered.has(node.id)) continue;
    const point = screenPoint(node);
    if (point.x < -20 || point.y < -20 || point.x > width + 20 || point.y > height + 20) continue;
    const isSelected = selected?.id === node.id;
    const radius = isSelected ? 5.5 : Math.max(1.3, Math.min(3.2, (node.size ?? 3) * 0.55));
    if (isSelected) {
      ctx.fillStyle = `${node.color ?? "#b7ff68"}33`;
      ctx.beginPath(); ctx.arc(point.x, point.y, 13, 0, Math.PI * 2); ctx.fill();
    }
    ctx.fillStyle = node.color ?? "#4ef2b2";
    ctx.beginPath(); ctx.arc(point.x, point.y, radius, 0, Math.PI * 2); ctx.fill();
    nodeCount += 1;
  }
  $("#node-count").textContent = nodeCount.toLocaleString();
  $("#edge-count").textContent = edgeCount.toLocaleString();
}

function buildFilters() {
  const counts = new Map();
  for (const node of graph.nodes) counts.set(node.label, (counts.get(node.label) ?? 0) + 1);
  const labels = [...counts.entries()].sort((a, b) => b[1] - a[1]).slice(0, 18);
  const colors = new Map(graph.nodes.map((node) => [node.label, node.color]));
  $("#labels").replaceChildren(...labels.map(([label, count]) => {
    const button = document.createElement("button");
    button.className = "label-filter";
    button.innerHTML = `<span><i style="color:${colors.get(label) ?? "#4ef2b2"};background:currentColor"></i>${label}</span><b>${count.toLocaleString()}</b>`;
    button.addEventListener("click", () => {
      if (activeLabels.has(label)) activeLabels.delete(label); else activeLabels.add(label);
      button.classList.toggle("active", activeLabels.has(label));
      draw();
    });
    return button;
  }));
}

function inspectNode(node) {
  selected = node;
  $("#empty-detail").hidden = true;
  $("#node-detail").hidden = false;
  $("#detail-label").textContent = node.label ?? "Node";
  $("#detail-name").textContent = node.name ?? "Unnamed node";
  $("#detail-file").textContent = node.file_path ?? "—";
  $("#detail-lines").textContent = node.start_line ? `Lines ${node.start_line}${node.end_line && node.end_line !== node.start_line ? `–${node.end_line}` : ""}` : "—";
  $("#detail-qualified").textContent = node.qualified_name ?? "—";
  $("#detail-calls").textContent = String(node.in_calls ?? 0);
  draw();
}

function nearestNode(x, y) {
  let nearest = null;
  let distance = 11;
  for (const node of graph.nodes) {
    if (!visible(node)) continue;
    const point = screenPoint(node);
    const candidate = Math.hypot(point.x - x, point.y - y);
    if (candidate < distance) { distance = candidate; nearest = node; }
  }
  return nearest;
}

async function start(fragmentKey) {
  try {
    graph = await decryptGraph(fragmentKey);
    normaliseGraph(graph);
    unlock.hidden = true;
    workspace.hidden = false;
    $("#loading").hidden = true;
    $("#snapshot-time").textContent = meta.generatedAt ? new Date(meta.generatedAt).toLocaleDateString(undefined, { month: "short", day: "numeric" }) : "CURRENT";
    buildFilters();
    resize();
    fitGraph();
  } catch (error) {
    status.textContent = error.message;
    status.classList.add("error");
  }
}

$("#unlock-form").addEventListener("submit", (event) => {
  event.preventDefault();
  const key = keyInput.value.trim();
  if (!key) return;
  history.replaceState(null, "", `${location.pathname}#key=${encodeURIComponent(key)}`);
  start(key);
});

$("#search").addEventListener("input", (event) => {
  query = event.target.value.trim().toLowerCase();
  draw();
});
$("#fit").addEventListener("click", fitGraph);
canvas.addEventListener("mousedown", (event) => { dragging = true; dragX = event.clientX; dragY = event.clientY; });
window.addEventListener("mouseup", () => { dragging = false; });
window.addEventListener("mousemove", (event) => {
  if (!dragging) return;
  panX += event.clientX - dragX;
  panY += event.clientY - dragY;
  dragX = event.clientX;
  dragY = event.clientY;
  draw();
});
canvas.addEventListener("wheel", (event) => {
  event.preventDefault();
  const rect = canvas.getBoundingClientRect();
  const x = event.clientX - rect.left;
  const y = event.clientY - rect.top;
  const factor = Math.exp(-event.deltaY * 0.0012);
  const nextZoom = Math.max(80, Math.min(9000, zoom * factor));
  panX = x - (x - panX) * (nextZoom / zoom);
  panY = y - (y - panY) * (nextZoom / zoom);
  zoom = nextZoom;
  draw();
}, { passive: false });
canvas.addEventListener("click", (event) => {
  if (Math.abs(event.clientX - dragX) > 4 || Math.abs(event.clientY - dragY) > 4) return;
  const rect = canvas.getBoundingClientRect();
  const node = nearestNode(event.clientX - rect.left, event.clientY - rect.top);
  if (node) inspectNode(node);
});
window.addEventListener("resize", resize);

const params = new URLSearchParams(location.hash.slice(1));
const fragmentKey = params.get("key");
if (fragmentKey) {
  keyInput.value = fragmentKey;
  start(fragmentKey);
}

