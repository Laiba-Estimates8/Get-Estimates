import test from "node:test";
import assert from "node:assert/strict";

import { collectAllFirestorePages } from "./firestorePagination.js";

test("collectAllFirestorePages reads every page instead of stopping at the first limit", async () => {
  const source = Array.from({ length: 1_203 }, (_, index) => ({ id: `draft-${index}` }));
  const requestedCursors = [];

  const documents = await collectAllFirestorePages(({ cursor, pageSize }) => {
    requestedCursors.push(cursor?.id ?? null);
    const startIndex = cursor ? source.findIndex((item) => item.id === cursor.id) + 1 : 0;
    return Promise.resolve({ docs: source.slice(startIndex, startIndex + pageSize) });
  });

  assert.equal(documents.length, 1_203);
  assert.deepEqual(requestedCursors, [null, "draft-499", "draft-999"]);
  assert.equal(documents.at(-1).id, "draft-1202");
});

test("collectAllFirestorePages stops cleanly for an empty collection", async () => {
  let calls = 0;
  const documents = await collectAllFirestorePages(() => {
    calls += 1;
    return Promise.resolve({ docs: [] });
  });

  assert.deepEqual(documents, []);
  assert.equal(calls, 1);
});
