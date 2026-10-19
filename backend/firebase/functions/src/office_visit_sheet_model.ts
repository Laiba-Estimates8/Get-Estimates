import {createHash} from "node:crypto";

export type VisitData = Record<string, unknown>;
export const VISIT_SHEET = "Office Visits";
export const HEADERS = [
  "Task ID", "Task Type", "Lead / Project ID", "Assigned To (UID/Department)",
  "Client Name", "Phone", "WhatsApp", "Plot Size", "Site Address",
  "Construction Stage", "Visit Date (ISO)", "Meeting With", "Need Another Visit",
  "Follow-up Date (ISO)", "App Installed", "Notes", "Status (Office Suite)",
  "Employee Name", "Created At", "Latitude", "Longitude", "Sync Result",
] as const;
const fields = ["taskType", "leadId", "assignedTo", "clientName", "clientPhone",
  "clientWhatsapp", "plotSize", "siteAddress", "constructionStage", "availabilityDate",
  "meetingPerson", "needsAnotherVisit", "nextVisitDate", "appInstalled", "notes"];
const dates = new Set(["availabilityDate", "nextVisitDate"]);
const bools = new Set(["needsAnotherVisit", "appInstalled"]);
export function iso(value: unknown): string {
  if (value == null || value === "") return "";
  const date = typeof (value as {toDate?: unknown}).toDate === "function"
    ? (value as {toDate(): Date}).toDate() : new Date(String(value));
  if (!Number.isFinite(date.getTime())) throw new Error("Use an ISO date, e.g. 2026-10-12.");
  return date.toISOString();
}
export function editable(data: VisitData): VisitData {
  return Object.fromEntries(fields.map((key) => [key, dates.has(key) ? iso(data[key]) :
    bools.has(key) ? data[key] === true : String(data[key] ?? (key === "taskType" ? "SiteVisit" : ""))]));
}
export function fingerprint(data: VisitData): string {
  return createHash("sha256").update(JSON.stringify(editable(data))).digest("hex");
}
export function isVisit(data: VisitData): boolean {
  return ["SiteVisit", "FollowUp"].includes(String(data.taskType ?? "SiteVisit"));
}
export function toRow(id: string, data: VisitData, employeeName = ""): string[] {
  const values = editable(data);
  return [id, ...fields.map((key) => bools.has(key) ? values[key] ? "Yes" : "No" :
    String(values[key])), String(data.status ?? "Pending"), employeeName,
  iso(data.createdAt), String(data.siteLatitude ?? ""), String(data.siteLongitude ?? ""), "Synced"];
}
export function fromRow(row: unknown[]): VisitData {
  const result: VisitData = {};
  fields.forEach((key, index) => {
    const value = String(row[index + 1] ?? "").trim();
    if (bools.has(key)) {
      if (!["", "yes", "no", "true", "false"].includes(value.toLowerCase())) {
        throw new Error(`${key}: use Yes or No.`);
      }
      result[key] = ["yes", "true"].includes(value.toLowerCase());
    } else if (dates.has(key)) {
      if (value && !/^\d{4}-\d{2}-\d{2}(T.*)?$/.test(value)) {
        throw new Error(`${key}: use an ISO date.`);
      }
      result[key] = iso(value);
    } else {
      if (value.length > 10000) throw new Error(`${key} is too long.`);
      result[key] = value;
    }
  });
  if (!isVisit(result)) throw new Error("Task Type must be SiteVisit or FollowUp.");
  if (!result.siteAddress) throw new Error("Site Address is required.");
  if (!result.assignedTo) throw new Error("Assigned Employee UID is required.");
  return result;
}
/** Merge disjoint changes; overlapping edits must be resolved explicitly. */
export function mergeVisit(base: VisitData, office: VisitData, sheet: VisitData): VisitData {
  const a = editable(base); const b = editable(office); const c = editable(sheet);
  const result: VisitData = {};
  for (const key of fields) {
    if (b[key] !== a[key] && c[key] !== a[key] && b[key] !== c[key]) {
      throw new Error(`Conflict in ${key}; reconcile Office Suite and sheet values.`);
    }
    result[key] = c[key] !== a[key] ? c[key] : b[key];
  }
  // Sheet editors cannot move existing tasks to another employee or change type.
  if (result.assignedTo !== b.assignedTo || result.taskType !== b.taskType) {
    throw new Error("Change assignment or task type in Office Suite.");
  }
  return result;
}
