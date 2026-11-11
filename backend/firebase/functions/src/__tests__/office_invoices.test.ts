import assert from "node:assert/strict";
import test from "node:test";
import {canUseOfficeInvoices, invoiceNumber, validateInvoice} from "../office_invoices";

export const validInvoice = () => ({customerName: "Test Customer", customerPhone: "03000000000",
  customerAddress: "Test address", project: "Window installation", quotationReference: "QUOTE-TEST",
  issuerName: "Get Estimates", issuerContact: "Test contact", invoiceDate: "2026-11-07", dueDate: "2026-11-22",
  items: [{description: "Aluminium window, clear glass", quantityMilli: 1250, unit: "sq ft", rateMinor: 10050}],
  discountMinor: 100, taxBps: 1750, notes: "", terms: ""});

test("compact invoice numbers preserve the full sequence as it grows", () => {
  assert.match(invoiceNumber(1), /^GE-INV-[1-9]\d{3}001$/);
  assert.equal(invoiceNumber(2, 5824), "GE-INV-5824002");
  assert.equal(invoiceNumber(999, 7812), "GE-INV-7812999");
  assert.equal(invoiceNumber(1000, 7812), "GE-INV-78121000");
  assert.equal(invoiceNumber(1000000, 7812), "GE-INV-78121000000");
});
test("invoice money uses integer rounding, discount before tax, and server totals", () => {
  const value = validateInvoice({...validInvoice(), totalMinor: 1, number: "forged"});
  assert.equal(value.items[0].amountMinor, 12563);
  assert.equal(value.subtotalMinor, 12563);
  assert.equal(value.taxMinor, 2181);
  assert.equal(value.totalMinor, 14644);
  assert.equal((value as Record<string, unknown>).number, undefined);
});
test("work categories support multiple selections and no separate project title", () => {
  const value = validateInvoice({...validInvoice(), project: "", categories: ["Windows", "Shower Cabin", "Staircase"]});
  assert.equal(value.project, "");
  assert.deepEqual(value.categories, ["Windows", "Shower Cabin", "Staircase"]);
  assert.throws(() => validateInvoice({...validInvoice(), categories: ["Windows", "Windows"]}),
    {code: "invalid-argument"});
});
test("invalid amounts, dates, rows and excessive discounts are rejected", () => {
  for (const change of [{items: []}, {items: Array(101).fill(validInvoice().items[0])},
    {discountMinor: 999999}, {taxBps: 10001}, {taxBps: -1}, {taxBps: 17.5},
    {dueDate: "2026-11-06"}, {invoiceDate: "2026-02-30"}, {customerName: " "},
    {items: [{...validInvoice().items[0], rateMinor: NaN}]},
    {items: [{...validInvoice().items[0], quantityMilli: 0}]},
    {items: [{...validInvoice().items[0], rateMinor: 0}]},
    {items: [{...validInvoice().items[0], quantityMilli: 100000000, rateMinor: 10000000000}]}]) {
    assert.throws(() => validateInvoice({...validInvoice(), ...change}), {code: "invalid-argument"});
  }
});
test("roles are checked across primary and secondary membership with active status", () => {
  for (const role of ["FinanceAccounts", "Admin", "CTO", "super_admin", "OperationsManager"]) {
    assert.equal(canUseOfficeInvoices({role}), true);
    assert.equal(canUseOfficeInvoices({role, isActive: false}), false);
    assert.equal(canUseOfficeInvoices({role, accountStatus: "suspended"}), false);
  }
  assert.equal(canUseOfficeInvoices({role: "fse", roles: ["FinanceAccounts"]}), true);
  for (const role of ["homeowner", "fabricator", "fse", "support", "salesmanager", "hr", ""]) {
    assert.equal(canUseOfficeInvoices({role}), false);
  }
});
