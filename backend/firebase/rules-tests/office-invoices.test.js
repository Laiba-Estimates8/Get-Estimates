"use strict";
const fs = require("node:fs");
const path = require("node:path");
const assert = require("node:assert/strict");
const admin = require("../functions/node_modules/firebase-admin");
const {initializeTestEnvironment, assertFails, assertSucceeds} = require("@firebase/rules-unit-testing");
const {doc, collection, getDoc, getDocs, setDoc, updateDoc, deleteDoc} = require("firebase/firestore");
const {issueInvoice, recordInvoicePayment, voidInvoice} = require("../functions/lib/office_invoices");
const projectId = "demo-get-estimates-invoices";
const input = () => ({customerName: "Emulator customer", project: "Windows", issuerName: "Get Estimates",
  invoiceDate: "2026-11-07", dueDate: "2026-11-22", items: [
    {description: "Aluminium windows", unit: "sq ft", quantityMilli: 1250, rateMinor: 10050}], discountMinor: 100, taxBps: 1750});

async function main() {
  if (!process.env.FIRESTORE_EMULATOR_HOST) throw new Error("This test requires the Firestore emulator.");
  const env = await initializeTestEnvironment({projectId, firestore: {
    rules: fs.readFileSync(path.resolve(__dirname, "../../../firestore.rules"), "utf8")}});
  const app = admin.initializeApp({projectId}, "office-invoice-test");
  const db = app.firestore();
  try {
    await env.clearFirestore();
    await db.doc("users/finance").set({role: "FinanceAccounts", isActive: true, name: "Finance Operator"});
    await db.doc("users/admin").set({role: "admin", isActive: true});
    await db.doc("users/homeowner").set({role: "homeowner"});
    await db.doc("users/disabled").set({role: "FinanceAccounts", isActive: false});
    await db.doc("users/multi").set({role: "fse", roles: ["FinanceAccounts"]});
    await db.doc("users/fse").set({role: "fse"});

    // Concurrent users share a single sequence, without consuming numbers on retries.
    const values = await Promise.all(Array.from({length: 4}, (_, index) => issueInvoice(db,
      index % 2 ? "admin" : "finance", {...input(), requestId: `invoice-request-${String(index).padStart(4, "0")}`})));
    assert.deepEqual(values.map(value => Number(value.number.split("-").at(-1))).sort((a,b) => a-b), [1,2,3,4]);
    const id = "invoice-request-0000";
    const repeated = await Promise.all(Array.from({length: 3}, () => issueInvoice(db, "finance", {...input(), requestId: id})));
    repeated.forEach(value => assert.equal(value.number, values[0].number));
    assert.equal((await db.doc("office_invoice_counters/global").get()).get("lastSequence"), 4);
    await assert.rejects(issueInvoice(db, "finance", {...input(), requestId: id, project: "Changed"}), {code: "already-exists"});
    await assert.rejects(issueInvoice(db, "homeowner", {...input(), requestId: "unauthorized-test-001"}), {code: "permission-denied"});
    await assert.rejects(issueInvoice(db, "disabled", {...input(), requestId: "disabled-test-000001"}), {code: "permission-denied"});
    await assert.rejects(issueInvoice(db, "finance", {...input(), requestId: "invalid-input-000001", items: []}), {code: "invalid-argument"});
    assert.equal((await db.doc("office_invoice_counters/global").get()).get("lastSequence"), 4);

    const before = (await db.doc(`office_invoices/${id}`).get()).data();
    assert.equal(before.createdByName, "Finance Operator");
    const payment = {invoiceId: id, requestId: "payment-request-0001", amountMinor: 1000,
      paymentDate: "2026-11-08", method: "bank_transfer", reference: "TXN-1"};
    await Promise.all([recordInvoicePayment(db, "finance", payment), recordInvoicePayment(db, "finance", payment)]);
    assert.equal((await db.doc(`office_invoices/${id}`).get()).get("paidMinor"), 1000);
    await assert.rejects(recordInvoicePayment(db, "finance", {...payment, amountMinor: 2000}), {code: "already-exists"});
    await assert.rejects(recordInvoicePayment(db, "finance", {...payment, requestId: "payment-overpay-0001", amountMinor: 999999}), {code: "failed-precondition"});
    await assert.rejects(voidInvoice(db, "finance", {invoiceId: id, reason: "Has payment"}), {code: "failed-precondition"});
    await recordInvoicePayment(db, "finance", {...payment, requestId: "payment-final-000001", amountMinor: before.totalMinor - 1000});
    const after = (await db.doc(`office_invoices/${id}`).get()).data();
    assert.equal(after.status, "paid");
    assert.equal(after.number, before.number);
    assert.deepEqual(after.items, before.items);
    assert.equal(after.totalMinor, before.totalMinor);
    assert.equal((await db.doc(`office_invoices/${id}/events/payment-request-0001`).get()).get("actorName"), "Finance Operator");
    assert.equal((await db.collection(`office_invoices/${id}/events`).get()).size, 3);

    const cancelledId = "invoice-request-0001";
    await voidInvoice(db, "admin", {invoiceId: cancelledId, reason: "Customer cancelled"});
    await voidInvoice(db, "admin", {invoiceId: cancelledId, reason: "Retry"});
    assert.equal((await db.doc(`office_invoices/${cancelledId}`).get()).get("status"), "void");
    assert.equal((await db.collection(`office_invoices/${cancelledId}/events`).get()).size, 2);
    await assert.rejects(recordInvoicePayment(db, "finance", {...payment, invoiceId: cancelledId}), {code: "failed-precondition"});
    const next = await issueInvoice(db, "multi", {...input(), requestId: "invoice-request-0005"});
    assert.equal(next.number, "GE-INV-000005");
    const racingPayments = await Promise.allSettled(["a", "b"].map(suffix => recordInvoicePayment(db, "finance", {
      ...payment, invoiceId: next.id, requestId: `concurrent-payment-${suffix}`, amountMinor: 10000})));
    assert.equal(racingPayments.filter(result => result.status === "fulfilled").length, 1);
    assert.equal(racingPayments.filter(result => result.status === "rejected").length, 1);
    assert.equal((await db.doc(`office_invoices/${next.id}`).get()).get("paidMinor"), 10000);

    // Clients may read records but cannot bypass callables, rename, delete or reset sequences.
    for (const user of ["finance", "admin", "multi"]) {
      const client = env.authenticatedContext(user).firestore();
      await assertSucceeds(getDocs(collection(client, "office_invoices")));
      await assertSucceeds(getDocs(collection(client, `office_invoices/${id}/events`)));
      await assertFails(setDoc(doc(client, "office_invoices/forged"), {...before, createdAt: new Date(), updatedAt: new Date()}));
      await assertFails(updateDoc(doc(client, `office_invoices/${id}`), {number: "changed"}));
      await assertFails(updateDoc(doc(client, `office_invoices/${id}`), {paidMinor: 0}));
      await assertFails(deleteDoc(doc(client, `office_invoices/${id}`)));
      await assertFails(setDoc(doc(client, `office_invoices/${id}/events/forged`), {type: "payment"}));
      await assertFails(getDoc(doc(client, "office_invoice_counters/global")));
      await assertFails(setDoc(doc(client, "office_invoice_counters/global"), {lastSequence: 0}));
    }
    for (const user of ["homeowner", "disabled", "fse"]) {
      const client = env.authenticatedContext(user).firestore();
      await assertFails(getDocs(collection(client, "office_invoices")));
      await assertFails(getDocs(collection(client, `office_invoices/${id}/events`)));
    }
    await assertFails(getDocs(collection(env.unauthenticatedContext().firestore(), "office_invoices")));
    console.log("PASS office invoices: concurrent sequence, idempotency, money, payments, cancellation, immutable records and access rules");
  } finally { await env.cleanup(); await app.delete(); }
}
main().catch(error => { console.error(error); process.exitCode = 1; });
