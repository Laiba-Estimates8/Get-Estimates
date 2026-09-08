import assert from "node:assert/strict";
import test from "node:test";
import * as admin from "firebase-admin";
import {PUBLISHED_MEDIA_ROOTS, retainPublishedMedia} from "../published_media_retention";

function fakeDatabase(count: number, held = false, fail = false) {
  let page = 0;
  const writes: {path: string; value: any}[] = [];
  const ref = (path: string): any => ({path,
    doc: (id: string) => ref(`${path}/${id}`),
    collection: (id: string) => ref(`${path}/${id}`),
    get: async () => ({exists: held}),
  });
  const query: any = {
    where: (_field: string, _op: string, uid: string) => {
      assert.equal(uid, "owner"); return query;
    },
    orderBy: () => query, limit: () => query, startAfter: () => query,
    get: async () => {
      const start = page++ * 100;
      const docs = Array.from({length: Math.max(0, Math.min(100, count - start))}, (_, i) => ({
        id: `p${start + i}`, ref: ref(`inspiration_gallery/p${start + i}`),
        data: () => ({uid: "owner", imageUrl: "original", thumbnailUrl: "thumbnail"}),
      }));
      return {empty: docs.length === 0, docs};
    },
  };
  const db = {
    collection: (path: string) => path === "inspiration_gallery" ? query : ref(path),
    batch: () => ({
      set: (target: any, value: any) => writes.push({path: target.path, value}),
      commit: async () => {if (fail) throw new Error("unavailable");},
    }),
  } as unknown as admin.firestore.Firestore;
  return {db, writes};
}

test("retention inventories every page without writing canonical products", async () => {
  const {db, writes} = fakeDatabase(205);
  assert.equal(await retainPublishedMedia(db, "owner"), true);
  assert.equal(writes.filter((w) => w.path.includes("/products/")).length, 205);
  assert.ok(writes.every((w) => w.path.startsWith("account_deletion_media_holds/owner")));
  assert.deepEqual(writes[0].value.preservedStoragePrefixes,
    PUBLISHED_MEDIA_ROOTS.map((root) => `${root}/owner/`));
  assert.equal(writes[0].value.policy, "published_media_90_day_retention");
  assert.ok(writes[0].value.expiresAt instanceof admin.firestore.Timestamp);
  assert.equal(writes[1].value.productPath, "inspiration_gallery/p0");
  assert.equal("snapshot" in writes[1].value, false);
});

test("retry honors a previous hold even after publications disappear", async () => {
  assert.equal(await retainPublishedMedia(fakeDatabase(0, true).db, "owner"), true);
  assert.equal(await retainPublishedMedia(fakeDatabase(0).db, "owner"), false);
});

test("failed inventory prevents account cleanup from proceeding", async () => {
  await assert.rejects(retainPublishedMedia(fakeDatabase(1, false, true).db, "owner"));
});
