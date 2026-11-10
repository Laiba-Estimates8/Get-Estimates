"use strict";
const fs = require("node:fs");
const path = require("node:path");
const assert = require("node:assert/strict");
const admin = require("../functions/node_modules/firebase-admin");
const {initializeTestEnvironment, assertFails, assertSucceeds} = require("@firebase/rules-unit-testing");
const {doc, collection, getDoc, getDocs, setDoc, updateDoc, deleteDoc} = require("firebase/firestore");
const {issueInvoice, editInvoice, recordInvoicePayment, setInvoiceMilestoneDueDate, recordInvoiceResponse, voidInvoice} = require("../functions/lib/office_invoices");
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
    for (const {number} of values) assert.match(number, /^GE-INV-[1-9]\d{3}00[1-4]$/);
    assert.deepEqual(values.map(value => Number(value.number.slice(-3))).sort((a,b) => a-b), [1,2,3,4]);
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
    assert.equal(before.status, "issued");
    assert.equal((await db.collection("finance_transactions").get()).size, 0);
    const response = {invoiceId: id, requestId: "response-request-0001", response: "accepted"};
    await Promise.all([recordInvoiceResponse(db, "finance", response), recordInvoiceResponse(db, "finance", response)]);
    assert.equal((await db.doc(`office_invoices/${id}`).get()).get("customerResponse"), "accepted");
    assert.equal((await db.doc(`office_invoices/${id}`).get()).get("status"), "issued");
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
    assert.equal((await db.collection(`office_invoices/${id}/events`).get()).size, 4);
    const ledger = (await db.collection("finance_transactions").get()).docs;
    assert.equal(ledger.length, 2);
    assert.equal(ledger.reduce((sum, row) => sum + row.get("amountMinor"), 0), before.totalMinor);
    assert(ledger.every(row => row.get("invoiceNumber") === before.number && row.get("type") === "incoming"));
    const finance = env.authenticatedContext("finance").firestore();
    const quotation = Buffer.alloc(3 * 1024 * 1024, 65);
    quotation.write("%PDF-1.7\n");
    const withQuote = {...input(), requestId: "invoice-with-quotation-0001",
      issuerName: "Changed by client", issuerContact: "Changed contact", bankDetails: "Changed account",
      quotationAttachment: {name: "Site quotation.pdf", base64: quotation.toString("base64")}};
    const issuedQuote = await issueInvoice(db, "finance", withQuote);
    assert.match(issuedQuote.number, /^GE-INV-[1-9]\d{3}005$/);
    assert.deepEqual(await issueInvoice(db, "finance", withQuote), issuedQuote);
    await assert.rejects(issueInvoice(db, "finance", {...withQuote, quotationAttachment: {
      ...withQuote.quotationAttachment, name: "Another quotation.pdf"}}), {code: "already-exists"});
    await assert.rejects(issueInvoice(db, "finance", {...withQuote, requestId: "invalid-quotation-0001",
      quotationAttachment: {name: "Fake.pdf", base64: Buffer.from("invalid").toString("base64")}}), {code: "invalid-argument"});
    await assert.rejects(issueInvoice(db, "finance", {...withQuote, requestId: "oversize-quotation-0001",
      quotationAttachment: {name: "Large.pdf", base64: Buffer.concat([quotation, Buffer.of(0)]).toString("base64")}}),
    {code: "invalid-argument"});
    assert.equal((await db.doc("office_invoice_counters/global").get()).get("lastSequence"), 5);
    const quoteInvoicePath = `office_invoices/${issuedQuote.id}`;
    const quoteRecord = (await assertSucceeds(getDoc(doc(finance, quoteInvoicePath)))).data();
    assert.equal(quoteRecord.issuerName, "Get Estimates");
    assert.equal(quoteRecord.issuerContact, "");
    assert.match(quoteRecord.bankDetails, /United Bank Limited.*388646632/s);
    assert.equal(quoteRecord.quotationReference, "");
    assert.equal(quoteRecord.quotationAttachment.name, "Site quotation.pdf");
    assert.equal(quoteRecord.quotationAttachment.size, quotation.length);
    const quoteChunksPath = `${quoteInvoicePath}/quotation_chunks`;
    const chunks = await assertSucceeds(getDocs(collection(finance, quoteChunksPath)));
    assert.equal(chunks.size, 6);
    assert.deepEqual(Buffer.concat(chunks.docs.map(chunk => Buffer.from(chunk.data().bytes.toUint8Array()))), quotation);
    const firstChunk = doc(finance, `${quoteChunksPath}/00`);
    await assertFails(updateDoc(firstChunk, {bytes: "changed"}));
    await assertFails(deleteDoc(firstChunk));
    await assertFails(getDocs(collection(env.authenticatedContext("homeowner").firestore(), quoteChunksPath)));
    await assertFails(getDocs(collection(env.unauthenticatedContext().firestore(), quoteChunksPath)));

    const receipt = doc(finance, `finance_transactions/${ledger[0].id}`);
    await assertSucceeds(getDoc(receipt));
    await assertFails(updateDoc(receipt, {amount: 1}));
    await assertFails(deleteDoc(receipt));

    const cancelledId = "invoice-request-0001";
    await voidInvoice(db, "admin", {invoiceId: cancelledId, reason: "Customer cancelled"});
    await voidInvoice(db, "admin", {invoiceId: cancelledId, reason: "Retry"});
    assert.equal((await db.doc(`office_invoices/${cancelledId}`).get()).get("status"), "void");
    assert.equal((await db.collection(`office_invoices/${cancelledId}/events`).get()).size, 2);
    await assert.rejects(recordInvoicePayment(db, "finance", {...payment, invoiceId: cancelledId}), {code: "failed-precondition"});
    const next = await issueInvoice(db, "multi", {...input(), requestId: "invoice-request-0005"});
    assert.match(next.number, /^GE-INV-[1-9]\d{3}006$/);
    const racingPayments = await Promise.allSettled(["a", "b"].map(suffix => recordInvoicePayment(db, "finance", {
      ...payment, invoiceId: next.id, requestId: `concurrent-payment-${suffix}`, amountMinor: 10000})));
    assert.equal(racingPayments.filter(result => result.status === "fulfilled").length, 1);
    assert.equal(racingPayments.filter(result => result.status === "rejected").length, 1);
    assert.equal((await db.doc(`office_invoices/${next.id}`).get()).get("paidMinor"), 10000);

    const milestoneDraft = {...input(), requestId: "invoice-milestone-0001",
      dueDate: "2026-11-10", milestoneDays: 3, milestonePercentages: [40, 20, 20, 20], discountMinor: 0, taxBps: 0,
      items: [{description: "Window installation", unit: "pcs", quantityMilli: 1000, rateMinor: 10000000}]};
    for (const percentages of [[50, 25], [100], [0, 100], [50.5, 49.5], Array(11).fill(9)]) {
      await assert.rejects(issueInvoice(db, "finance", {...milestoneDraft, milestonePercentages: percentages}), {code: "invalid-argument"});
    }
    const milestoneInvoice = await issueInvoice(db, "finance", milestoneDraft);
    assert.match(milestoneInvoice.number, /^GE-INV-[1-9]\d{3}007$/);
    assert.deepEqual(await issueInvoice(db, "finance", milestoneDraft), milestoneInvoice);
    const milestoneRef = db.doc(`office_invoices/${milestoneInvoice.id}`);
    const schedule = async () => (await milestoneRef.get()).get("paymentPlan.installments");
    assert.deepEqual((await schedule()).map(row => [row.amountMinor, row.dueDate]),
      [[4000000, "2026-11-10"], [2000000, null], [2000000, null], [2000000, null]]);
    const record = async (suffix, amountMinor, paymentDate) => recordInvoicePayment(db, "finance",
      {...payment, invoiceId: milestoneInvoice.id, requestId: `milestone-payment-${suffix}`,
        amountMinor, paymentDate});
    const setDueDate = (milestoneNumber, dueDate, actor = "finance") =>
      setInvoiceMilestoneDueDate(db, actor, {invoiceId: milestoneInvoice.id, milestoneNumber, dueDate});
    const partial = (await record("partial", 2000000, "2026-11-10")).payment.receipt;
    assert.equal(partial.nextDueDate, "2026-11-10");
    assert.equal(partial.nextAmountMinor, 2000000);
    assert.equal((await schedule())[1].dueDate, null);
    await assert.rejects(setDueDate(2, "2026-11-18"), {code: "failed-precondition"});
    const first = (await record("first", 2000000, "2026-11-11")).payment.receipt;
    assert.equal(first.nextDueDate, null);
    assert.equal(first.nextAmountMinor, 2000000);
    await assert.rejects(setDueDate(2, "2026-11-18", "homeowner"), {code: "permission-denied"});
    await assert.rejects(setDueDate(2, "2026-11-10"), {code: "invalid-argument"});
    await assert.rejects(setDueDate(3, "2026-11-18"), {code: "failed-precondition"});
    await Promise.all([setDueDate(2, "2026-11-18"), setDueDate(2, "2026-11-18")]);
    await assert.rejects(setDueDate(2, "2026-11-19"), {code: "failed-precondition"});
    assert.deepEqual((await record("first", 2000000, "2026-11-11")).payment.receipt, first);
    await assert.rejects(record("backdated", 100000, "2026-11-10"), {code: "invalid-argument"});
    const second = (await record("second", 4000000, "2026-11-14")).payment.receipt;
    assert.deepEqual(second.allocations, [
      {milestoneNumber: 2, percent: 20, amountMinor: 2000000},
      {milestoneNumber: 3, percent: 20, amountMinor: 2000000},
    ]);
    assert.equal(second.nextDueDate, null);
    await assert.rejects(setDueDate(3, "2026-11-20"), {code: "failed-precondition"});
    await setDueDate(4, "2026-11-20");
    const final = (await record("final", 2000000, "2026-11-17")).payment.receipt;
    assert.equal(final.nextDueDate, null);
    assert.equal(final.balanceMinor, 0);
    assert.equal((await milestoneRef.get()).get("number"), milestoneInvoice.number);
    assert(first.reference.startsWith(milestoneInvoice.number));
    assert.notEqual(first.reference, final.reference);
    assert.deepEqual((await schedule()).map(row => row.dueDate),
      ["2026-11-10", "2026-11-18", null, "2026-11-20"]);
    assert.equal((await milestoneRef.get()).get("status"), "paid");
    assert.deepEqual((await milestoneRef.collection("events").doc("milestone-payment-first").get()).get("receipt"), first);
    assert.equal((await milestoneRef.collection("events").get()).size, 7);
    const dateEvents = await milestoneRef.collection("events").where("type", "==", "milestone_due_date_set").get();
    assert.deepEqual(dateEvents.docs.map(doc => doc.get("note")).sort(),
      ["Milestone 2 due 2026-11-18", "Milestone 4 due 2026-11-20"]);

    const legacyDraft = {...input(), requestId: "invoice-legacy-plan-0001", installmentDays: 3};
    const legacy = await issueInvoice(db, "finance", legacyDraft);
    assert.deepEqual(await issueInvoice(db, "finance", legacyDraft), legacy);
    assert.deepEqual((await db.doc(`office_invoices/${legacy.id}`).get()).get("paymentPlan.installments")
      .map(row => row.percent), [60, 30, 10]);

    const counterRef = db.doc("office_invoice_counters/global");
    const counterBeforeEdit = (await counterRef.get()).get("lastSequence");
    const originalEdit = await issueInvoice(db, "finance", {...input(),
      requestId: "invoice-edit-original-0001", milestoneDays: 3, milestonePercentages: [60, 40]});
    await recordInvoiceResponse(db, "finance", {invoiceId: originalEdit.id,
      requestId: "edit-original-accepted-001", response: "accepted"});
    await assert.rejects(editInvoice(db, "finance", {...input(), invoiceId: originalEdit.id,
      expectedRevision: 2, requestId: "edit-no-change-request-001", reason: "No change",
      milestoneDays: 3, milestonePercentages: [60, 40]}), {code: "invalid-argument"});
    const edit = {...input(), invoiceId: originalEdit.id, expectedRevision: 2, requestId: "edit-original-revise-0001",
      reason: "Correct the agreed scope", customerName: "Corrected customer", number: "FORGED",
      milestoneDays: 4, milestonePercentages: [50, 50],
      items: [{description: "Corrected windows", unit: "SFT", quantityMilli: 1500, rateMinor: 20000}]};
    await assert.rejects(editInvoice(db, "homeowner", edit), {code: "permission-denied"});
    const edits = await Promise.allSettled([
      editInvoice(db, "finance", edit),
      editInvoice(db, "finance", {...edit, requestId: "edit-original-compete-001"}),
    ]);
    assert.equal(edits.filter(result => result.status === "fulfilled").length, 1);
    assert.equal(edits.find(result => result.status === "rejected").reason.code, "aborted");
    const savedRequest = edits[0].status === "fulfilled" ? edit : {...edit, requestId: "edit-original-compete-001"};
    const refEdit = db.doc(`office_invoices/${originalEdit.id}`);
    const updated = (await refEdit.get()).data();
    assert.equal(updated.number, originalEdit.number);
    assert.equal(updated.customerName, "Corrected customer");
    assert.equal(updated.revision, 3);
    assert.equal(updated.customerResponse, "");
    assert.equal(updated.items[0].unit, "SFT");
    assert.equal(updated.paymentPlan.daysAfterPayment, 4);
    assert.equal(updated.paymentPlan.installments.reduce((sum, row) => sum + row.amountMinor, 0), updated.totalMinor);
    await editInvoice(db, "finance", savedRequest);
    const editHistory = (await refEdit.collection("events").doc(savedRequest.requestId).get()).data();
    assert.equal(editHistory.type, "edited");
    assert.equal(editHistory.before.customerResponse, "accepted");
    assert.equal(editHistory.before.customerName, "Emulator customer");
    assert.equal(editHistory.after.totalMinor, updated.totalMinor);
    assert.equal((await refEdit.get()).get("revision"), 3);
    assert.equal((await counterRef.get()).get("lastSequence"), counterBeforeEdit + 1);
    await recordInvoicePayment(db, "finance", {...payment, invoiceId: originalEdit.id, requestId: "edit-original-paid-0001", amountMinor: 100});
    await assert.rejects(editInvoice(db, "finance", {...edit, expectedRevision: 4, requestId: "edit-after-payment-0001"}),
      {code: "failed-precondition"});
    await assert.rejects(editInvoice(db, "admin", {...edit, invoiceId: cancelledId, requestId: "edit-after-cancel-0001"}),
      {code: "failed-precondition"});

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
    console.log("PASS office invoices: concurrent sequence, idempotency, quotations, money, payments, cancellation, immutable records and access rules");
  } finally { await env.cleanup(); await app.delete(); }
}
main().catch(error => { console.error(error); process.exitCode = 1; });
