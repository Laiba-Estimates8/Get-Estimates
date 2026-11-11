import * as admin from "firebase-admin";
import {FieldValue, Timestamp} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {createHash, randomInt} from "node:crypto";
import {isDeepStrictEqual} from "node:util";

type Data = Record<string, unknown>;
const roles = new Set(["admin", "cto", "superadmin", "super_admin", "super admin", "super-admin", "operationsmanager", "financeaccounts"]);
const inactive = ["disabled", "inactive", "suspended", "blocked", "deleted", "pending_deletion"];
const workCategories = new Set(["Main Gate", "Windows", "Safety Grills", "Railings", "Glass Work", "Shower Cabin", "Staircase"]);
const invoiceIssuer = "Get Estimates";
const invoiceBankDetails = "United Bank Limited\nAccount title: GET ESTIMATES SMC PVT LTD\nAccount number: 388646632\nBranch code: 1192";
// Leave room for invoice fields and transaction overhead in Firestore RPCs.
const quotationMaxBytes = 3 * 1024 * 1024;
const quotationChunkBytes = 512 * 1024;
export function canUseOfficeInvoices(profile: Data): boolean {
  return profile.isActive !== false && !inactive.includes(String(profile.accountStatus ?? "").toLowerCase()) &&
    [profile.role, ...(Array.isArray(profile.roles) ? profile.roles : [])].some(
      value => typeof value === "string" && roles.has(value.toLowerCase()));
}
function text(value: unknown, label: string, max: number, required = false): string {
  if (value === undefined && !required) return "";
  if (typeof value !== "string" || value.trim().length > max || (required && !value.trim())) {
    throw new HttpsError("invalid-argument", `Provide a valid ${label}.`);
  }
  return value.trim();
}
function integer(value: unknown, label: string, min: number, max: number): number {
  if (typeof value !== "number" || !Number.isSafeInteger(value) || value < min || value > max) {
    throw new HttpsError("invalid-argument", `Provide a valid ${label}.`);
  }
  return value;
}
function date(value: unknown, label: string): string {
  const result = text(value, label, 10, true);
  if (!/^\d{4}-\d{2}-\d{2}$/.test(result) || !Number.isFinite(Date.parse(result)) ||
      new Date(result).toISOString().slice(0, 10) !== result) {
    throw new HttpsError("invalid-argument", `Provide a valid ${label}.`);
  }
  return result;
}
function key(value: unknown): string {
  const result = text(value, "request ID", 100, true);
  if (!/^[a-zA-Z0-9_-]{16,100}$/.test(result)) throw new HttpsError("invalid-argument", "Invalid request ID.");
  return result;
}
export function invoiceNumber(sequence: number, prefix = randomInt(1000, 10000)): string {
  return `GE-INV-${prefix}${String(sequence).padStart(3, "0")}`;
}
/** PKR amounts are integer paisa; quantities are thousandths. Round half up per line. */
export function validateInvoice(raw: Data) {
  if (!Array.isArray(raw.items) || raw.items.length < 1 || raw.items.length > 100) {
    throw new HttpsError("invalid-argument", "Include between 1 and 100 invoice items.");
  }
  const items = raw.items.map((value: Data) => {
    if (!value || typeof value !== "object") throw new HttpsError("invalid-argument", "Invalid invoice item.");
    const quantityMilli = integer(value.quantityMilli, "quantity", 1, 100000000);
    const rateMinor = integer(value.rateMinor, "unit rate", 0, 10000000000);
    const product = BigInt(quantityMilli) * BigInt(rateMinor);
    const amountMinor = Number((product + 500n) / 1000n);
    integer(amountMinor, "line amount", 0, 100000000000);
    return {description: text(value.description, "item description", 500, true),
      unit: text(value.unit, "unit", 30, true), quantityMilli, rateMinor, amountMinor};
  });
  const subtotalMinor = items.reduce((sum, item) => sum + item.amountMinor, 0);
  integer(subtotalMinor, "subtotal", 1, 100000000000);
  const discountMinor = integer(raw.discountMinor ?? 0, "discount", 0, subtotalMinor);
  const taxBps = integer(raw.taxBps ?? 0, "tax percentage", 0, 10000);
  const taxMinor = Number((BigInt(subtotalMinor - discountMinor) * BigInt(taxBps) + 5000n) / 10000n);
  const totalMinor = subtotalMinor - discountMinor + taxMinor;
  integer(totalMinor, "invoice total", 1, 200000000000);
  const invoiceDate = date(raw.invoiceDate, "invoice date");
  const dueDate = date(raw.dueDate, "due date");
  if (dueDate < invoiceDate) throw new HttpsError("invalid-argument", "Due date cannot precede invoice date.");
  const categories = raw.categories;
  if (categories !== undefined && (!Array.isArray(categories) ||
      categories.length > workCategories.size ||
      categories.some(value => typeof value !== "string" || !workCategories.has(value)) ||
      new Set(categories).size !== categories.length)) {
    throw new HttpsError("invalid-argument", "Select valid work categories.");
  }
  return {customerName: text(raw.customerName, "customer name", 200, true),
    customerPhone: text(raw.customerPhone, "customer phone", 60),
    customerAddress: text(raw.customerAddress, "site address", 1000),
    project: text(raw.project, "project", 200),
    quotationReference: text(raw.quotationReference, "quotation reference", 150),
    issuerName: text(raw.issuerName ?? invoiceIssuer, "issuer name", 200, true),
    issuerContact: text(raw.issuerContact, "issuer contact", 500),
    notes: text(raw.notes, "notes", 2000), terms: text(raw.terms, "payment terms", 2000),
    invoiceDate, dueDate, currency: "PKR", items, subtotalMinor, discountMinor, taxBps, taxMinor, totalMinor,
    ...(Array.isArray(categories) && categories.length ? {categories} : {})};
}
function hash(value: unknown): string {
  return createHash("sha256").update(JSON.stringify(value)).digest("hex");
}

export function parseInvoiceQuotation(value: unknown) {
  if (value === undefined) return undefined;
  const invalid = () => new HttpsError("invalid-argument", "Attach a valid quotation PDF up to 3 MB.");
  if (!value || typeof value !== "object" || Array.isArray(value)) throw invalid();
  const {name, base64} = value as Data;
  if (typeof name !== "string" || name.length > 200 || !/^[^/\\\x00-\x1f\x7f]+\.pdf$/i.test(name) ||
      typeof base64 !== "string" || base64.length > Math.ceil(quotationMaxBytes / 3) * 4) throw invalid();
  const bytes = Buffer.from(base64, "base64");
  if (bytes.length > quotationMaxBytes || bytes.toString("base64") !== base64 ||
      bytes.subarray(0, 5).toString("ascii") !== "%PDF-") throw invalid();
  return {bytes, metadata: {name, size: bytes.length, sha256: createHash("sha256").update(bytes).digest("hex")}};
}

/** Transactions include the role read: a concurrent role revocation cannot authorize a write. */
async function authorize(tx: admin.firestore.Transaction, db: admin.firestore.Firestore, uid: string) {
  const profile = await tx.get(db.collection("users").doc(uid));
  if (!profile.exists || !canUseOfficeInvoices(profile.data()!)) {
    throw new HttpsError("permission-denied", "An active Finance, Admin, Operations Manager, or CTO account is required.");
  }
  const data = profile.data()!;
  return [data.name, data.displayName, data.fullName, data.email]
    .find(value => typeof value === "string" && value.trim())?.toString().trim().slice(0, 200) || "Office staff";
}
export async function issueInvoice(db: admin.firestore.Firestore, uid: string, raw: Data) {
  const id = key(raw.requestId);
  const invoice = validateInvoice(raw);
  const quotation = parseInvoiceQuotation(raw.quotationAttachment);
  const attachment = quotation ? {quotationAttachment: quotation.metadata} : {};
  const plan = invoicePaymentPlan(raw, invoice);
  const paymentPlan = plan ? {paymentPlan: plan} : {};
  // Keep request hashes compatible for previously issued invoices.
  const fingerprint = hash({...invoice, ...attachment, ...paymentPlan});
  const ref = db.collection("office_invoices").doc(id);
  const counter = db.doc("office_invoice_counters/global");
  return db.runTransaction(async tx => {
    const actorName = await authorize(tx, db, uid);
    const existing = await tx.get(ref);
    if (existing.exists) {
      if (existing.get("createdBy") !== uid || existing.get("requestHash") !== fingerprint) {
        throw new HttpsError("already-exists", "This request ID belongs to another invoice.");
      }
      return {id, number: existing.get("number") as string};
    }
    const previous = await tx.get(counter);
    const lastSequence = previous.exists ? previous.get("lastSequence") : 0;
    integer(lastSequence, "invoice counter", 0, 999999999999);
    const sequence = lastSequence + 1;
    const number = invoiceNumber(sequence);
    const now = FieldValue.serverTimestamp();
    tx.set(counter, {lastSequence: sequence, updatedAt: now});
    tx.create(ref, {...invoice, ...attachment, ...paymentPlan, issuerName: invoiceIssuer, issuerContact: "", bankDetails: invoiceBankDetails,
      sequence, number, schemaVersion: 1, templateVersion: "homeowner-v1",
      requestHash: fingerprint, status: "issued", paidMinor: 0, createdBy: uid, createdByName: actorName, updatedBy: uid,
      createdAt: now, updatedAt: now, revision: 1});
    tx.create(ref.collection("events").doc("issued"), {type: "issued", actorUid: uid, actorName, createdAt: now,
      number, totalMinor: invoice.totalMinor});
    if (quotation) {
      const chunks = ref.collection("quotation_chunks");
      for (let offset = 0; offset < quotation.bytes.length; offset += quotationChunkBytes) {
        const chunkId = String(offset / quotationChunkBytes).padStart(2, "0");
        tx.create(chunks.doc(chunkId), {bytes: quotation.bytes.subarray(offset, offset + quotationChunkBytes)});
      }
    }
    return {id, number};
  });
}

export async function editInvoice(db: admin.firestore.Firestore, uid: string, raw: Data) {
  const id = key(raw.invoiceId);
  const requestId = key(raw.requestId);
  const expectedRevision = integer(raw.expectedRevision, "invoice revision", 1, Number.MAX_SAFE_INTEGER - 1);
  const reason = text(raw.reason, "edit reason", 1000, true);
  if (raw.quotationAttachment !== undefined) {
    throw new HttpsError("invalid-argument", "The original quotation attachment is retained.");
  }
  const invoice = validateInvoice(raw);
  const paymentPlan = invoicePaymentPlan(raw, invoice) ?? null;
  const fingerprint = hash({invoice, expectedRevision, reason, paymentPlan});
  const ref = db.collection("office_invoices").doc(id);
  const event = ref.collection("events").doc(requestId);
  await db.runTransaction(async tx => {
    const actorName = await authorize(tx, db, uid);
    const snap = await tx.get(ref);
    const previous = await tx.get(event);
    if (!snap.exists) throw new HttpsError("not-found", "Invoice not found.");
    if (previous.exists) {
      if (previous.get("type") !== "edited" || previous.get("actorUid") !== uid ||
          previous.get("requestHash") !== fingerprint) {
        throw new HttpsError("already-exists", "This request ID belongs to another action.");
      }
      return;
    }
    if (snap.get("status") !== "issued" || snap.get("paidMinor") !== 0) {
      throw new HttpsError("failed-precondition", "Only active invoices with no recorded payments can be edited.");
    }
    if ((snap.get("revision") ?? 1) !== expectedRevision) {
      throw new HttpsError("aborted", "This invoice changed while you were editing. Reopen it and try again.");
    }
    const changes = {...invoice,
      categories: invoice.categories ?? [],
      issuerName: snap.get("issuerName") ?? invoiceIssuer,
      issuerContact: snap.get("issuerContact") ?? "",
      paymentPlan};
    const fieldsBefore = Object.fromEntries(Object.keys(changes).map(field => [field,
      snap.get(field) ?? (field === "categories" ? [] : null)]));
    if (isDeepStrictEqual(fieldsBefore, changes)) {
      throw new HttpsError("invalid-argument", "Change at least one invoice field before saving.");
    }
    const updated = {...changes, customerResponse: ""};
    const before = Object.fromEntries(Object.keys(updated).map(field => [field, snap.get(field) ?? null]));
    const now = FieldValue.serverTimestamp();
    tx.update(ref, {...updated, paymentPlan: paymentPlan ?? FieldValue.delete(),
      updatedAt: now, updatedBy: uid, revision: expectedRevision + 1});
    tx.create(event, {type: "edited", reason, requestHash: fingerprint, actorUid: uid, actorName,
      createdAt: now, revision: expectedRevision + 1, before, after: updated});
  });
  return {ok: true};
}

type Milestone = {percent: number; amountMinor: number; paidMinor: number; dueDate: string | null};
// Keep the stored key compatible with existing local records and older clients.
type MilestonePlan = {daysAfterPayment: number; installments: Milestone[]; lastPaymentDate?: string};

function invoicePaymentPlan(raw: Data, invoice: ReturnType<typeof validateInvoice>): MilestonePlan | undefined {
  const usesMilestones = raw.milestoneDays !== undefined || raw.milestonePercentages !== undefined;
  if (!usesMilestones && raw.installmentDays === undefined) return undefined;
  return createMilestonePlan(invoice.totalMinor, invoice.dueDate,
    usesMilestones ? raw.milestoneDays : raw.installmentDays,
    usesMilestones ? raw.milestonePercentages ?? null : undefined);
}

function createMilestonePlan(total: number, firstDueDate: string, days: unknown, input: unknown): MilestonePlan {
  const daysAfterPayment = integer(days, "days until next milestone", 1, 365);
  const legacy = input === undefined;
  const rawPercentages = legacy ? [60, 30, 10] : input;
  if (!Array.isArray(rawPercentages) || rawPercentages.length < 2 || rawPercentages.length > 10) {
    throw new HttpsError("invalid-argument", "Enter between 2 and 10 milestones.");
  }
  const percentages = rawPercentages.map(value => integer(value, "milestone percentage", 1, 99));
  if (percentages.reduce((sum, value) => sum + value, 0) !== 100) {
    throw new HttpsError("invalid-argument", "Milestone percentages must add up to 100%.");
  }
  let cumulativePercent = 0;
  let allocated = 0;
  const installments = percentages.map((percent, index) => {
    cumulativePercent += percent;
    // Preserve the original rounding and request hashes for legacy retries.
    const target = legacy && index < percentages.length - 1
      ? allocated + Math.floor((total * percent + 50) / 100)
      : Math.floor((total * cumulativePercent + 50) / 100);
    const amountMinor = target - allocated;
    if (amountMinor < 1) {
      throw new HttpsError("invalid-argument", "Each milestone must be worth at least PKR 0.01.");
    }
    allocated = target;
    return {percent, amountMinor, paidMinor: 0, dueDate: index === 0 ? firstDueDate : null};
  });
  return {daysAfterPayment, installments};
}

function applyMilestonePayment(plan: MilestonePlan, amountMinor: number, paymentDate: string) {
  if (plan.lastPaymentDate && paymentDate < plan.lastPaymentDate) {
    throw new HttpsError("invalid-argument", "Milestone payments must be recorded in payment date order.");
  }
  const installments = plan.installments.map(row => ({...row}));
  const allocations: {milestoneNumber: number; percent: number; amountMinor: number}[] = [];
  let remaining = amountMinor;
  for (let index = 0; index < installments.length && remaining > 0; index++) {
    const row = installments[index];
    const applied = Math.min(remaining, row.amountMinor - row.paidMinor);
    if (!applied) continue;
    row.paidMinor += applied;
    remaining -= applied;
    allocations.push({milestoneNumber: index + 1, percent: row.percent, amountMinor: applied});
  }
  if (remaining !== 0) throw new HttpsError("failed-precondition", "Payment exceeds the milestone balance.");
  const next = installments.find(row => row.paidMinor < row.amountMinor);
  return {plan: {...plan, installments, lastPaymentDate: paymentDate}, allocations, nextDueDate: next?.dueDate ?? null,
    nextAmountMinor: next ? next.amountMinor - next.paidMinor : null};
}

export async function recordInvoicePayment(db: admin.firestore.Firestore, uid: string, raw: Data) {
  const id = key(raw.invoiceId), requestId = key(raw.requestId);
  const amountMinor = integer(raw.amountMinor, "payment amount", 1, 200000000000);
  const paymentDate = date(raw.paymentDate, "payment date");
  const method = text(raw.method, "payment method", 30, true);
  if (!["bank_transfer", "cash", "cheque", "other"].includes(method)) throw new HttpsError("invalid-argument", "Invalid payment method.");
  const reference = text(raw.reference, "payment reference", 200);
  const note = text(raw.note, "payment note", 1000);
  const payload = {amountMinor, paymentDate, method, reference, note};
  const fingerprint = hash(payload);
  const ref = db.collection("office_invoices").doc(id);
  const event = ref.collection("events").doc(requestId);
  const ledgerKey = hash([id, requestId]);
  const ledger = db.collection("finance_transactions").doc(`invoice_payment_${ledgerKey}`);
  return db.runTransaction(async tx => {
    const actorName = await authorize(tx, db, uid);
    const snap = await tx.get(ref);
    const previous = await tx.get(event);
    if (!snap.exists) throw new HttpsError("not-found", "Invoice not found.");
    if (previous.exists) {
      if (previous.get("requestHash") !== fingerprint || previous.get("actorUid") !== uid) {
        throw new HttpsError("already-exists", "This request ID belongs to another payment.");
      }
      return {ok: true, payment: previous.get("receipt") ? {...payload, actorName: previous.get("actorName"),
        receipt: previous.get("receipt")} : null};
    }
    if (snap.get("status") === "void") throw new HttpsError("failed-precondition", "A void invoice cannot receive payments.");
    if (paymentDate < snap.get("invoiceDate")) throw new HttpsError("invalid-argument", "Payment cannot precede invoice date.");
    const paidMinor = snap.get("paidMinor") + amountMinor;
    if (paidMinor > snap.get("totalMinor")) throw new HttpsError("failed-precondition", "Payment exceeds the outstanding balance.");
    const now = FieldValue.serverTimestamp();
    const number = snap.get("number") as string;
    const storedPlan = snap.get("paymentPlan") as MilestonePlan | undefined;
    const milestonePayment = storedPlan ? applyMilestonePayment(storedPlan, amountMinor, paymentDate) : null;
    const receipt = {
      reference: `${number}-P${ledgerKey.slice(0, 10).toUpperCase()}`,
      paidToDateMinor: paidMinor,
      balanceMinor: snap.get("totalMinor") - paidMinor,
      allocations: milestonePayment?.allocations ?? [],
      nextDueDate: milestonePayment ? milestonePayment.nextDueDate : (paidMinor < snap.get("totalMinor") ? snap.get("dueDate") : null),
      nextAmountMinor: milestonePayment?.nextAmountMinor ?? null,
    };
    const paidAt = Timestamp.fromDate(new Date(`${paymentDate}T00:00:00+05:00`));
    tx.update(ref, {paidMinor, status: paidMinor === snap.get("totalMinor") ? "paid" : "partial",
      ...(milestonePayment ? {paymentPlan: milestonePayment.plan} : {}),
      updatedAt: now, updatedBy: uid, revision: FieldValue.increment(1)});
    tx.create(event, {...payload, type: "payment", requestHash: fingerprint, actorUid: uid, actorName,
      createdAt: now, financeTransactionId: ledger.id, receipt});
    tx.create(ledger, {
      transactionId: receipt.reference,
      type: "incoming", category: "Invoice Payment", concernName: snap.get("customerName"),
      amount: amountMinor / 100, amountMinor, paymentStatus: "Paid",
      remarks: [number, method.replace("_", " "), reference, note].filter(Boolean).join(" | "),
      invoiceId: id, invoiceNumber: number, invoicePaymentEventId: requestId,
      createdAt: paidAt, paidAt, recordedAt: now, createdBy: uid, createdByName: actorName,
    });
    return {ok: true, payment: {...payload, actorName, receipt}};
  });
}

export async function setInvoiceMilestoneDueDate(db: admin.firestore.Firestore, uid: string, raw: Data) {
  const id = key(raw.invoiceId);
  const number = integer(raw.milestoneNumber, "milestone number", 2, 10);
  const dueDate = date(raw.dueDate, "milestone due date");
  const ref = db.collection("office_invoices").doc(id);
  const event = ref.collection("events").doc();
  await db.runTransaction(async tx => {
    const actorName = await authorize(tx, db, uid);
    const snap = await tx.get(ref);
    if (!snap.exists) throw new HttpsError("not-found", "Invoice not found.");
    const plan = snap.get("paymentPlan") as MilestonePlan | undefined;
    const row = plan?.installments[number - 1];
    if (!plan || !row || snap.get("status") === "void") {
      throw new HttpsError("failed-precondition", "This milestone cannot be scheduled.");
    }
    if (row.dueDate === dueDate) return;
    const activeIndex = plan.installments.findIndex(item => item.paidMinor < item.amountMinor);
    if (activeIndex !== number - 1 || row.dueDate !== null) {
      throw new HttpsError("failed-precondition", "Only the current unscheduled milestone can receive a due date.");
    }
    if (dueDate < (plan.lastPaymentDate ?? snap.get("invoiceDate"))) {
      throw new HttpsError("invalid-argument", "The due date cannot precede the last recorded payment.");
    }
    const installments = [...plan.installments];
    installments[activeIndex] = {...row, dueDate};
    const now = FieldValue.serverTimestamp();
    tx.update(ref, {paymentPlan: {...plan, installments}, updatedAt: now, updatedBy: uid,
      revision: FieldValue.increment(1)});
    tx.create(event, {type: "milestone_due_date_set", actorUid: uid, actorName, createdAt: now,
      note: `Milestone ${number} due ${dueDate}`});
  });
  return {ok: true};
}

export async function recordInvoiceResponse(db: admin.firestore.Firestore, uid: string, raw: Data) {
  const id = key(raw.invoiceId), requestId = key(raw.requestId);
  const response = raw.response;
  if (response !== "accepted" && response !== "rejected") {
    throw new HttpsError("invalid-argument", "Choose Accepted or Rejected.");
  }
  const ref = db.collection("office_invoices").doc(id);
  const event = ref.collection("events").doc(requestId);
  await db.runTransaction(async tx => {
    const actorName = await authorize(tx, db, uid);
    const snap = await tx.get(ref);
    const previous = await tx.get(event);
    if (!snap.exists) throw new HttpsError("not-found", "Invoice not found.");
    if (previous.exists) {
      if (previous.get("type") !== response || previous.get("actorUid") !== uid) {
        throw new HttpsError("already-exists", "This request ID belongs to another action.");
      }
      return;
    }
    if (snap.get("status") === "void") {
      throw new HttpsError("failed-precondition", "A cancelled invoice cannot receive a customer response.");
    }
    const now = FieldValue.serverTimestamp();
    tx.update(ref, {customerResponse: response, updatedAt: now, updatedBy: uid,
      revision: FieldValue.increment(1)});
    tx.create(event, {type: response, actorUid: uid, actorName, createdAt: now});
  });
  return {ok: true};
}

export async function voidInvoice(db: admin.firestore.Firestore, uid: string, raw: Data) {
  const id = key(raw.invoiceId);
  const reason = text(raw.reason, "cancellation reason", 1000, true);
  const ref = db.collection("office_invoices").doc(id);
  await db.runTransaction(async tx => {
    const actorName = await authorize(tx, db, uid);
    const snap = await tx.get(ref);
    if (!snap.exists) throw new HttpsError("not-found", "Invoice not found.");
    if (snap.get("status") === "void") return;
    if (snap.get("paidMinor") !== 0) throw new HttpsError("failed-precondition", "Invoices with payments cannot be cancelled.");
    const now = FieldValue.serverTimestamp();
    tx.update(ref, {status: "void", voidReason: reason, updatedAt: now, updatedBy: uid,
      revision: FieldValue.increment(1)});
    tx.create(ref.collection("events").doc("void"), {type: "void", reason, actorUid: uid, actorName, createdAt: now});
  });
  return {ok: true};
}

const options = {region: "us-central1", timeoutSeconds: 60, maxInstances: 10};
function authenticated(uid?: string): string {
  if (!uid) throw new HttpsError("unauthenticated", "Sign in to manage invoices.");
  return uid;
}
export const issueOfficeInvoice = onCall(options, request =>
  issueInvoice(admin.firestore(), authenticated(request.auth?.uid), request.data ?? {}));
export const editOfficeInvoice = onCall(options, request =>
  editInvoice(admin.firestore(), authenticated(request.auth?.uid), request.data ?? {}));
export const recordOfficeInvoicePayment = onCall(options, request =>
  recordInvoicePayment(admin.firestore(), authenticated(request.auth?.uid), request.data ?? {}));
export const setOfficeInvoiceMilestoneDueDate = onCall(options, request =>
  setInvoiceMilestoneDueDate(admin.firestore(), authenticated(request.auth?.uid), request.data ?? {}));
export const recordOfficeInvoiceResponse = onCall(options, request =>
  recordInvoiceResponse(admin.firestore(), authenticated(request.auth?.uid), request.data ?? {}));
export const voidOfficeInvoice = onCall(options, request =>
  voidInvoice(admin.firestore(), authenticated(request.auth?.uid), request.data ?? {}));
