import assert from "node:assert/strict";
import test from "node:test";
import { loadGalleryProgressively } from "./progressiveGallery.js";

test("publishes the first 1000 designs before reading the next cursor, without duplicate reads", async () => {
  const source = Array.from({ length: 1301 }, (_, id) => ({ id }));
  const requests = [];
  const published = [];
  await loadGalleryProgressively(async ({ cursor, pageSize }) => {
    if (requests.length === 1) assert.equal(published.length, 1000);
    const start = cursor === null ? 0 : cursor + 1;
    requests.push({ start, pageSize });
    const items = source.slice(start, start + pageSize);
    return { items, cursor: items.at(-1)?.id, hasMore: start + pageSize < source.length };
  }, { onBatch: (items) => published.push(...items) });
  assert.deepEqual(requests, [
    { start: 0, pageSize: 1000 }, { start: 1000, pageSize: 120 },
    { start: 1120, pageSize: 120 }, { start: 1240, pageSize: 120 },
  ]);
  assert.deepEqual(published, source);
});

test("empty results terminate and publish an empty first page", async () => {
  const batches = [];
  await loadGalleryProgressively(async () => ({ items: [], cursor: null, hasMore: false }), {
    onBatch: (items, state) => batches.push({ items, ...state }),
  });
  assert.deepEqual(batches, [{ items: [], firstPage: true, hasMore: false }]);
});

test("an obsolete request cannot publish its in-flight response or request more pages", async () => {
  let cancelled = false;
  let calls = 0;
  const batches = [];
  await loadGalleryProgressively(async () => {
    calls += 1;
    cancelled = true;
    return { items: [{ id: "old" }], cursor: "old", hasMore: true };
  }, { isCancelled: () => cancelled, onBatch: (items) => batches.push(items) });
  assert.equal(calls, 1);
  assert.deepEqual(batches, []);
});

test("later failures preserve the already-published designs", async () => {
  const batches = [];
  await assert.rejects(loadGalleryProgressively(async ({ cursor }) => {
    if (cursor) throw new Error("network unavailable");
    return { items: [{ id: "first" }], cursor: "first", hasMore: true };
  }, { onBatch: (items) => batches.push(items) }), /network unavailable/);
  assert.deepEqual(batches, [[{ id: "first" }]]);
});

test("rejects a repeated cursor instead of reading forever", async () => {
  await assert.rejects(loadGalleryProgressively(async () => ({
    items: [{ id: "same" }], cursor: "same", hasMore: true,
  })), /did not advance/);
});
