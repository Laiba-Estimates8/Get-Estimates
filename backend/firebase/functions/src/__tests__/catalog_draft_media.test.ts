import test from "node:test";
import assert from "node:assert/strict";
import {canUploadCatalogDraft, decodeCatalogDraftImage} from "../catalog_draft_media";

test("draft uploads require a catalog reviewer role", () => {
  for (const user of [{role: "homeowner"}, {role: "architect"}, {}, {roles: ["fabricator"]}]) {
    assert.equal(canUploadCatalogDraft("ordinary", user), false);
  }
  assert.equal(canUploadCatalogDraft("reviewer", {roles: ["mag"]}), true);
  assert.equal(canUploadCatalogDraft("reviewer", {role: "Admin"}), true);
});

test("draft upload payload has bounded bytes and canonical identifiers", () => {
  assert.equal(decodeCatalogDraftImage("draft-123", "YWJj").toString(), "abc");
  for (const [id, bytes] of [["../draft", "YWJj"], ["draft", "!!!"], ["draft", ""], ["draft", "A"], ["draft", "a".repeat(14_000_001)]]) {
    assert.throws(() => decodeCatalogDraftImage(id, bytes));
  }
});
