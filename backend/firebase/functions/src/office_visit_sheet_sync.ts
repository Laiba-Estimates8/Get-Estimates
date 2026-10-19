import * as admin from "firebase-admin";
import {randomUUID} from "node:crypto";
import {GoogleAuth} from "google-auth-library";
import {defineBoolean, defineString} from "firebase-functions/params";
import {onSchedule} from "firebase-functions/v2/scheduler";
import {HEADERS, VISIT_SHEET, VisitData, editable, fingerprint, fromRow,
  isVisit, mergeVisit, toRow} from "./office_visit_sheet_model";

const enabled = defineBoolean("OFFICE_VISIT_SHEET_SYNC_ENABLED", {default: false});
const spreadsheet = defineString("OFFICE_VISIT_SPREADSHEET_ID", {
  default: "1bOGI80BQgUXDRJ8GsTfZMKuBoweFZHqzsGx2fa41Y7Q",
});
const fields = new Set(["availabilityDate", "nextVisitDate"]);
function firestoreData(data: VisitData): VisitData {
  return Object.fromEntries(Object.entries(data).map(([key, value]) =>
    [key, fields.has(key) ? value ? admin.firestore.Timestamp.fromDate(new Date(String(value))) : null : value]));
}
function activeStaff(data: VisitData | undefined): boolean {
  const allowed = new Set(["superadmin", "cto", "admin", "operationsmanager", "hr",
    "mag", "magmanager", "salesmanager", "fse", "qc", "vettingofficer", "cx",
    "financeaccounts", "finance", "finace", "technologydevelopment"]);
  return !!data && data.isActive !== false &&
    !["disabled", "inactive", "suspended", "blocked", "deleted", "pending_deletion"]
      .includes(String(data.accountStatus ?? "").toLowerCase()) &&
    [data.role, ...(Array.isArray(data.roles) ? data.roles : [])]
      .some((role) => allowed.has(String(role).toLowerCase().replace(/[_\s-]/g, "")));
}

/** One serialized reconciler handles save propagation, imports, and initial backfill. */
export async function syncOfficeVisitSheet(id: string): Promise<{exported: number; imported: number; errors: number}> {
  const db = admin.firestore();
  const lease = db.collection("office_sheet_sync").doc("lease");
  const owner = randomUUID();
  const acquired = await db.runTransaction(async (tx) => {
    const state = (await tx.get(lease)).data();
    if (Number(state?.expiresAt ?? 0) > Date.now()) return false;
    tx.set(lease, {owner, expiresAt: Date.now() + 540000});
    return true;
  });
  if (!acquired) return {exported: 0, imported: 0, errors: 0};
  try {
    const auth = await new GoogleAuth({scopes: ["https://www.googleapis.com/auth/spreadsheets"]}).getClient();
    const base = `https://sheets.googleapis.com/v4/spreadsheets/${encodeURIComponent(id)}`;
    async function request<T>(suffix: string, data?: unknown): Promise<T> {
      const response = await auth.request<T>({url: base + suffix,
        method: data === undefined ? "GET" : "POST", ...(data === undefined ? {} : {data}), timeout: 30000});
      return response.data;
    }
    const metadata = await request<{sheets: Array<{properties: {title: string; sheetId: number; gridProperties: {rowCount: number}}}>}>("?fields=sheets(properties)");
    let tab = metadata.sheets.find((sheet) => sheet.properties.title === VISIT_SHEET);
    if (!tab) {
      const created = await request<{replies: Array<{addSheet: {properties: {title: string; sheetId: number; gridProperties: {rowCount: number}}}}> }>(":batchUpdate", {
        requests: [{addSheet: {properties: {title: VISIT_SHEET, gridProperties: {rowCount: 2000, columnCount: HEADERS.length, frozenRowCount: 1}}}}],
      });
      tab = {properties: created.replies[0].addSheet.properties};
      await request("/values:batchUpdate", {valueInputOption: "RAW",
        data: [{range: `'${VISIT_SHEET}'!A1:V1`, values: [HEADERS]}]});
    }
    const range = `'${VISIT_SHEET}'!A1:V${tab.properties.gridProperties.rowCount}`;
    const rows = (await request<{values?: unknown[][]}>(`/values/${encodeURIComponent(range)}?valueRenderOption=UNFORMATTED_VALUE`)).values ?? [];
    if (JSON.stringify(rows[0]) !== JSON.stringify(HEADERS)) throw new Error("Office Visits headers changed; sync stopped.");
    const tasks = await db.collection("tasks").get();
    const taskMap = new Map(tasks.docs.filter((doc) => isVisit(doc.data())).map((doc) => [doc.id, doc]));
    const seen = new Set<string>();
    const counts = {exported: 0, imported: 0, errors: 0};
    const duplicates = new Set(rows.slice(1).map((row) => String(row[0] ?? "")).filter((key, i, all) => key && all.indexOf(key) !== i));
    async function writeRow(number: number, values: unknown[]) {
      if (number > tab!.properties.gridProperties.rowCount) {
        await request(":batchUpdate", {requests: [{appendDimension: {sheetId: tab!.properties.sheetId, dimension: "ROWS", length: 1000}}]});
        tab!.properties.gridProperties.rowCount += 1000;
      }
      await request("/values:batchUpdate", {valueInputOption: "RAW",
        data: [{range: `'${VISIT_SHEET}'!A${number}:V${number}`, values: [values]}]});
    }
    for (let i = 1; i < rows.length; i++) {
      const row = rows[i];
      if (!row.some((v) => v !== "" && v != null)) continue;
      let key = String(row[0] ?? "").trim();
      if (key) seen.add(key);
      try {
        if (duplicates.has(key)) throw new Error("Duplicate Task ID; remove the duplicate ID before syncing.");
        if (key && !/^[A-Za-z0-9_-]{1,128}$/.test(key)) throw new Error("Invalid Task ID.");
        const sheetData = fromRow(row);
        if (!key) {
          key = `sheet_${randomUUID()}`;
          row[0] = key;
          // Persist identity first so retries never create duplicate tasks.
          await writeRow(i + 1, row);
          seen.add(key);
        }
        const ref = db.collection("tasks").doc(key);
        const stateRef = db.collection("office_sheet_sync").doc(`task_${key}`);
        const state = (await stateRef.get()).data();
        const snapshot = await ref.get();
        if (!snapshot.exists) {
          if (state || !key.startsWith("sheet_")) throw new Error("Task missing from Office Suite; deletion is not propagated.");
          const profile = (await db.collection("users").doc(String(sheetData.assignedTo)).get()).data();
          if (!activeStaff(profile)) throw new Error("Assigned Employee UID must identify active Office staff.");
          await ref.create({...firestoreData(sheetData), createdAt: admin.firestore.Timestamp.now(),
            createdByRole: "Sheet", createdById: sheetData.assignedTo,
            assignedToName: String(profile?.name ?? profile?.fullName ?? ""),
            status: "Pending", geoVerified: false, completionSubmitted: false,
            assignedToDepartment: "MAG", sheetSource: id});
          counts.imported++;
        } else {
          const office = snapshot.data()!;
          if (!isVisit(office)) throw new Error("Task ID belongs to another task type.");
          if (!state?.baseline) {
            // Existing records must be exported before sheet edits can be trusted.
            if (fingerprint(office) !== fingerprint(sheetData)) throw new Error("Unlinked existing task: copy its current Office values first.");
          } else {
            const merged = mergeVisit(state.baseline as VisitData, office, sheetData);
            if (fingerprint(merged) !== fingerprint(office)) {
              // A concurrent Office save aborts this write, leaving the sheet intact.
              await ref.update(firestoreData(merged), {lastUpdateTime: snapshot.updateTime!});
              counts.imported++;
            }
          }
        }
        const current = await ref.get();
        const currentData = current.data()!;
        const profile = await db.collection("users").doc(String(currentData.assignedTo)).get();
        // Abort export if someone edited or sorted this row since our read.
        const live = (await request<{values?: unknown[][]}>(`/values/${encodeURIComponent(`'${VISIT_SHEET}'!A${i + 1}:V${i + 1}`)}?valueRenderOption=UNFORMATTED_VALUE`)).values?.[0] ?? [];
        if (JSON.stringify(live.slice(0, 16)) !== JSON.stringify(row.slice(0, 16))) throw new Error("Row changed while syncing; retry next cycle.");
        const output = toRow(key, currentData, String(profile.get("name") ?? profile.get("fullName") ?? ""));
        if (JSON.stringify(live) !== JSON.stringify(output)) await writeRow(i + 1, output);
        await stateRef.set({baseline: editable(currentData), spreadsheetId: id, syncedAt: admin.firestore.FieldValue.serverTimestamp()});
        await db.collection("office_sheet_sync").doc(`error_${key}`).delete();
      } catch (error) {
        counts.errors++;
        // Do not write to a possibly moved row; record diagnostic against stable ID.
        if (key && /^[A-Za-z0-9_-]{1,128}$/.test(key)) await db.collection("office_sheet_sync").doc(`error_${key}`).set({
          message: error instanceof Error ? error.message : "Sync failed", row: i + 1,
          at: admin.firestore.FieldValue.serverTimestamp(),
        });
        // Only annotate a row whose identity and editable cells still match.
        const latest = (await request<{values?: unknown[][]}>(`/values/${encodeURIComponent(`'${VISIT_SHEET}'!A${i + 1}:V${i + 1}`)}?valueRenderOption=UNFORMATTED_VALUE`)).values?.[0] ?? [];
        if (JSON.stringify(latest.slice(0, 16)) === JSON.stringify(row.slice(0, 16))) {
          await request("/values:batchUpdate", {valueInputOption: "RAW", data: [{
            range: `'${VISIT_SHEET}'!V${i + 1}`, values: [[error instanceof Error ? error.message : "Sync failed"]],
          }]});
        }
      }
    }
    for (const [key, task] of taskMap) {
      if (seen.has(key)) continue;
      const stateRef = db.collection("office_sheet_sync").doc(`task_${key}`);
      if ((await stateRef.get()).exists) continue; // Sheet row removals never recreate tasks.
      const profile = task.get("assignedTo") ? await db.collection("users").doc(String(task.get("assignedTo"))).get() : undefined;
      const output = toRow(key, task.data(), String(profile?.get("name") ?? profile?.get("fullName") ?? ""));
      // Append server-side to avoid overwriting newly inserted spreadsheet rows.
      const appended = await auth.request({url: base + `/values/${encodeURIComponent(`'${VISIT_SHEET}'!A:V`)}:append?valueInputOption=RAW&insertDataOption=INSERT_ROWS`, method: "POST", data: {values: [output]}, timeout: 30000});
      if (!appended.data) throw new Error("Append was not confirmed.");
      await stateRef.set({baseline: editable(task.data()), spreadsheetId: id, syncedAt: admin.firestore.FieldValue.serverTimestamp()});
      counts.exported++;
    }
    await lease.set({lastResult: counts, lastSuccessAt: admin.firestore.FieldValue.serverTimestamp()}, {merge: true});
    return counts;
  } finally {
    await db.runTransaction(async (tx) => {
      const current = (await tx.get(lease)).data();
      if (current?.owner === owner) tx.update(lease, {expiresAt: 0});
    });
  }
}

export const reconcileOfficeVisitSheet = onSchedule({
  schedule: "every 1 minutes", timeZone: "Asia/Karachi", region: "us-central1",
  timeoutSeconds: 540, maxInstances: 1, memory: "256MiB",
}, async () => {
  if (enabled.value()) await syncOfficeVisitSheet(spreadsheet.value());
});
