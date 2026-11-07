import * as admin from "firebase-admin";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {createHash} from "node:crypto";

type Data = Record<string, unknown>;
const roles = new Set(["admin", "cto", "superadmin", "super_admin", "super admin", "super-admin", "operationsmanager", "financeaccounts"]);
const inactive = ["disabled", "inactive", "suspended", "blocked", "deleted", "pending_deletion"];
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
export function invoiceNumber(sequence: number): string {
  return `GE-INV-${String(sequence).padStart(6, "0")}`;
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
  return {customerName: text(raw.customerName, "customer name", 200, true),
    customerPhone: text(raw.customerPhone, "customer phone", 60),
    customerAddress: text(raw.customerAddress, "billing address", 1000),
    project: text(raw.project, "project", 200, true),
    quotationReference: text(raw.quotationReference, "quotation reference", 150),
    issuerName: text(raw.issuerName, "issuer name", 200, true),
    issuerContact: text(raw.issuerContact, "issuer contact", 500),
    notes: text(raw.notes, "notes", 2000), terms: text(raw.terms, "payment terms", 2000),
    invoiceDate, dueDate, currency: "PKR", items, subtotalMinor, discountMinor, taxBps, taxMinor, totalMinor};
}
function hash(value: unknown): string {
  return createHash("sha256").update(JSON.stringify(value)).digest("hex");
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
  const fingerprint = hash(invoice);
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
    const now = admin.firestore.FieldValue.serverTimestamp();
    tx.set(counter, {lastSequence: sequence, updatedAt: now});
    tx.create(ref, {...invoice, sequence, number, schemaVersion: 1, templateVersion: "homeowner-v1",
      requestHash: fingerprint, status: "issued", paidMinor: 0, createdBy: uid, createdByName: actorName, updatedBy: uid,
      createdAt: now, updatedAt: now, revision: 1});
    tx.create(ref.collection("events").doc("issued"), {type: "issued", actorUid: uid, actorName, createdAt: now,
      number, totalMinor: invoice.totalMinor});
    return {id, number};
  });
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
  await db.runTransaction(async tx => {
    const actorName = await authorize(tx, db, uid);
    const snap = await tx.get(ref);
    const previous = await tx.get(event);
    if (!snap.exists) throw new HttpsError("not-found", "Invoice not found.");
    if (previous.exists) {
      if (previous.get("requestHash") !== fingerprint || previous.get("actorUid") !== uid) {
        throw new HttpsError("already-exists", "This request ID belongs to another payment.");
      }
      return;
    }
    if (snap.get("status") === "void") throw new HttpsError("failed-precondition", "A void invoice cannot receive payments.");
    if (paymentDate < snap.get("invoiceDate")) throw new HttpsError("invalid-argument", "Payment cannot precede invoice date.");
    const paidMinor = snap.get("paidMinor") + amountMinor;
    if (paidMinor > snap.get("totalMinor")) throw new HttpsError("failed-precondition", "Payment exceeds the outstanding balance.");
    const now = admin.firestore.FieldValue.serverTimestamp();
    tx.update(ref, {paidMinor, status: paidMinor === snap.get("totalMinor") ? "paid" : "partial",
      updatedAt: now, updatedBy: uid, revision: admin.firestore.FieldValue.increment(1)});
    tx.create(event, {...payload, type: "payment", requestHash: fingerprint, actorUid: uid, actorName, createdAt: now});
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
    const now = admin.firestore.FieldValue.serverTimestamp();
    tx.update(ref, {status: "void", voidReason: reason, updatedAt: now, updatedBy: uid,
      revision: admin.firestore.FieldValue.increment(1)});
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
export const recordOfficeInvoicePayment = onCall(options, request =>
  recordInvoicePayment(admin.firestore(), authenticated(request.auth?.uid), request.data ?? {}));
export const voidOfficeInvoice = onCall(options, request =>
  voidInvoice(admin.firestore(), authenticated(request.auth?.uid), request.data ?? {}));
