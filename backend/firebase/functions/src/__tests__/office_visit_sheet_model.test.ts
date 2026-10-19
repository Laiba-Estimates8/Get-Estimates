import assert from "node:assert/strict";
import test from "node:test";
import {HEADERS, editable, fingerprint, fromRow, isVisit, mergeVisit, toRow} from "../office_visit_sheet_model";

const visit = {taskType: "SiteVisit", leadId: "SV-123", assignedTo: "fse-123",
  clientName: "Demo Client", clientPhone: "03001234567", siteAddress: "Demo Site",
  needsAnotherVisit: true, nextVisitDate: "2026-10-20", availabilityDate: "2026-10-12",
  appInstalled: false, status: "Approved", createdAt: "2026-10-12T08:00:00Z"};

test("round trip preserves phone leading zero and follow-up dates", () => {
  const row = toRow("task-1", visit, "Demo Employee");
  assert.equal(row.length, HEADERS.length);
  assert.equal(row[5], "03001234567");
  assert.equal(row[12], "Yes");
  assert.deepEqual(fromRow(row), editable(visit));
});
test("spreadsheet cannot inject approvals, geo verification, creator or reviewer fields", () => {
  const row = toRow("task-1", visit);
  row[16] = "Rejected"; row[19] = "31.0"; row[20] = "74.0";
  const parsed = fromRow(row);
  for (const key of ["status", "geoVerified", "siteLatitude", "siteLongitude", "createdById", "reviewedById"]) {
    assert.equal(Object.hasOwn(parsed, key), false);
  }
});
test("disjoint Office and sheet edits merge without losing either", () => {
  const merged = mergeVisit(visit, {...visit, clientName: "Updated in Office"}, {...visit, notes: "Updated in sheet"});
  assert.equal(merged.clientName, "Updated in Office");
  assert.equal(merged.notes, "Updated in sheet");
});
test("overlapping edits fail closed and identical edits converge", () => {
  assert.throws(() => mergeVisit(visit, {...visit, notes: "A"}, {...visit, notes: "B"}), /Conflict in notes/);
  assert.equal(mergeVisit(visit, {...visit, notes: "A"}, {...visit, notes: "A"}).notes, "A");
});
test("sheet edits cannot reassign existing tasks or change their type", () => {
  assert.throws(() => mergeVisit(visit, visit, {...visit, assignedTo: "other"}), /assignment/);
  assert.throws(() => mergeVisit(visit, visit, {...visit, taskType: "FollowUp"}), /task type/);
});
test("invalid boolean, missing assignee, unsupported type and non-ISO dates are rejected", () => {
  for (const [index, value] of [[12, "maybe"], [3, ""], [1, "Vetting"], [10, "12/10/2026"]] as const) {
    const row = toRow("task-1", visit); row[index] = value;
    assert.throws(() => fromRow(row));
  }
});
test("follow-up flag without a scheduled date is preserved like Office Suite", () => {
  const row = toRow("task-1", {...visit, nextVisitDate: null});
  assert.equal(fromRow(row).needsAnotherVisit, true);
  assert.equal(fromRow(row).nextVisitDate, "");
});
test("both dedicated follow-up tasks and legacy visits are eligible; unrelated tasks are excluded", () => {
  assert.equal(isVisit({taskType: "FollowUp"}), true);
  assert.equal(isVisit({}), true);
  assert.equal(editable({}).taskType, "SiteVisit");
  assert.equal(isVisit({taskType: "Vetting"}), false);
});
test("review metadata and Firestore timestamp representation do not cause sync loops", () => {
  const timestamp = {toDate: () => new Date("2026-10-12T00:00:00.000Z")};
  assert.equal(fingerprint(visit), fingerprint({...visit, availabilityDate: timestamp, status: "Rejected"}));
});
