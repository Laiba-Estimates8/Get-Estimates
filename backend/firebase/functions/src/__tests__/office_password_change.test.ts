import assert from "node:assert/strict";
import test from "node:test";
import {createOfficePasswordChange, PasswordChangeDependencies} from "../office_password_change";

function fixture(overrides: Partial<PasswordChangeDependencies> = {}) {
  const events: Array<Record<string, unknown>> = [];
  const deps: PasswordChangeDependencies = {
    getProfile: async (uid) => ({role: uid === "actor" ? "cto" : "hr", isActive: true}),
    getAccount: async () => ({disabled: false, email: "employee@example.com", providerData: [{providerId: "password"}]}),
    updatePassword: async (uid) => { events.push({updated: uid}); },
    revokeSessions: async (uid) => { events.push({revoked: uid}); },
    startAudit: async (data) => { events.push(data); return "audit-id"; },
    finishAudit: async (_id, data) => { events.push(data); },
    nowSeconds: () => 1000,
    ...overrides,
  };
  return {run: createOfficePasswordChange(deps), events};
}
const input = {targetUid: "target", newPassword: "TestOnlySecure123!"};
const actor = {uid: "actor", authTime: 990};
test("requires authentication and recent reauthentication", async () => {
  const f = fixture();
  await assert.rejects(f.run(input), {code: "unauthenticated"});
  await assert.rejects(f.run(input, {...actor, authTime: 1}), {code: "unauthenticated"});
  assert.equal(f.events.length, 0);
});
test("denies other roles, inactive callers, and customer targets before any mutation", async () => {
  for (const profile of [{role: "hr"}, {role: "operationsmanager"}, {role: "support"}, {role: "fse"}, {role: "cto", isActive: false}, {role: "admin", isActive: false}, {role: "admin", accountStatus: "suspended"}]) {
    const f = fixture({getProfile: async () => profile});
    await assert.rejects(f.run(input, actor), {code: "permission-denied"});
    assert.equal(f.events.length, 0);
  }
  const f = fixture({getProfile: async (uid) => ({role: uid === "actor" ? "cto" : "homeowner"})});
  await assert.rejects(f.run(input, actor), {code: "permission-denied"});
});
test("allows only approved managers including secondary roles", async () => {
  for (const profile of [{role: "Admin"}, {role: "CTO"}, {role: "super admin"}, {role: "fse", roles: ["Admin"]}]) {
    const f = fixture({getProfile: async (uid) => uid === "actor" ? profile : {role: "fse"}});
    const result = await f.run(input, actor);
    assert.equal(result.status, "changed");
    assert.ok((f.events[0].actorRoles as string[]).some((r) => ["admin", "cto", "superadmin"].includes(r)));
    assert.deepEqual(f.events[1], {updated: "target"});
  }
});
test("rejects revoked callers and targets without password login", async () => {
  await assert.rejects(fixture({getAccount: async () => ({disabled: false,
    tokensValidAfterTime: new Date(995000).toISOString(), providerData: []})}).run(input, actor), {code: "unauthenticated"});
  await assert.rejects(fixture({getAccount: async () => ({disabled: false,
    email: "a@example.com", providerData: [{providerId: "google.com"}]})}).run(input, actor), {code: "failed-precondition"});
});
test("validates passwords without altering whitespace and rejects path injection", async () => {
  assert.equal((await fixture().run({...input, newPassword: "Abcd123!"}, actor)).status, "changed");
  for (const newPassword of ["Abc12!", "lowercaseonly123!", "UPPERCASEONLY123!", "LongWithoutDigits!", "ValidPassword123", "ValidPassword123 "])
    await assert.rejects(fixture().run({...input, newPassword}, actor), {code: "invalid-argument"});
  await assert.rejects(fixture().run({...input, targetUid: "users/target"}, actor), {code: "invalid-argument"});
  const password = "  ValidPassword123!  ";
  await fixture({updatePassword: async (_uid, value) => { assert.equal(value, password); }}).run({...input, newPassword: password}, actor);
});
test("audits actor/target before changing Auth and revokes sessions without logging secrets", async () => {
  const f = fixture();
  assert.deepEqual(await f.run(input, actor), {status: "changed", sessionsRevoked: true, auditRecorded: true});
  assert.equal(f.events[0].actorUid, "actor");
  assert.equal(f.events[0].targetUid, "target");
  assert.deepEqual(f.events[1], {updated: "target"});
  assert.deepEqual(f.events[2], {revoked: "target"});
  assert.equal(JSON.stringify(f.events).includes(input.newPassword), false);
});
test("audit-start failure prevents changing a password", async () => {
  const f = fixture({startAudit: async () => { throw Error("offline"); }});
  await assert.rejects(f.run(input, actor));
  assert.equal(f.events.length, 0);
});
test("reports partial completion honestly when session revocation or audit finalization fails", async () => {
  const f = fixture({revokeSessions: async () => { throw Error("offline"); },
    finishAudit: async () => { throw Error("offline"); }});
  assert.deepEqual(await f.run(input, actor), {status: "changed", sessionsRevoked: false, auditRecorded: false});
});
test("Auth failure is recorded without leaking provider error contents", async () => {
  const f = fixture({updatePassword: async () => { throw Error(input.newPassword); }});
  await assert.rejects(f.run(input, actor), {code: "internal"});
  assert.equal(f.events.at(-1)?.status, "update_unconfirmed");
  assert.equal(JSON.stringify(f.events).includes(input.newPassword), false);
});
