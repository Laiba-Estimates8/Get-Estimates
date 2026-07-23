import * as admin from "firebase-admin";
import {logger} from "firebase-functions";
import {defineSecret, defineString} from "firebase-functions/params";
import {onSchedule} from "firebase-functions/v2/scheduler";

const sendgridApiKey = defineSecret("SENDGRID_API_KEY");
const hrFromEmail = defineString("HR_FROM_EMAIL", {
  default: "hr@getestimates.pk",
});

const OFFICE_ROLES = new Set([
  "superadmin",
  "cto",
  "operationsmanager",
  "admin",
  "mag",
  "magmanager",
  "salesmanager",
  "fse",
  "qc",
  "vettingofficer",
  "cx",
  "hr",
  "financeaccounts",
  "technologydevelopment",
]);

type Data = admin.firestore.DocumentData;
type AttendanceRow = {
  checkIn: Date;
  checkOut: Date | null;
  status: string;
  late: boolean;
  fine: number;
};

type StyledReport = {
  employee: Data;
  monthLabel: string;
  attendance: AttendanceRow[];
  salary: number;
  commission: number;
  lateFee: number;
  breakFine: number;
  leaveFine: number;
  absentDeduction: number;
};

function numberValue(value: unknown): number {
  return typeof value === "number" && Number.isFinite(value) ? value : 0;
}

function dateValue(value: unknown): Date | null {
  if (value instanceof admin.firestore.Timestamp) return value.toDate();
  if (value instanceof Date && !Number.isNaN(value.getTime())) return value;
  return null;
}

function roleKey(role: string): string {
  switch (role.trim().toLowerCase()) {
  case "mag":
  case "magmanager":
    return "mag";
  case "salesmanager":
    return "sales";
  case "fse":
  case "qc":
  case "cx":
  case "hr":
    return role.trim().toLowerCase();
  case "vettingofficer":
    return "vetting";
  case "financeaccounts":
    return "finance";
  case "technologydevelopment":
    return "technologydevelopment";
  case "admin":
  case "operationsmanager":
  case "superadmin":
  case "cto":
    return "admin";
  default:
    return "general";
  }
}

function payableDays(monthStart: Date, joined: Date | null): number {
  const monthEnd = new Date(monthStart.getFullYear(), monthStart.getMonth() + 1, 0);
  if (!joined || joined <= monthStart) return monthEnd.getDate();
  if (joined > monthEnd) return 0;
  return monthEnd.getDate() - joined.getDate() + 1;
}

function formatDate(date: Date | null): string {
  if (!date) return "-";
  return new Intl.DateTimeFormat("en-GB", {
    timeZone: "Asia/Karachi",
    day: "2-digit",
    month: "short",
    year: "numeric",
  }).format(date);
}

function formatTime(date: Date | null): string {
  if (!date) return "-";
  return new Intl.DateTimeFormat("en-PK", {
    timeZone: "Asia/Karachi",
    hour: "2-digit",
    minute: "2-digit",
    hour12: true,
  }).format(date);
}

function pdfEscape(value: string): string {
  return value
    .replaceAll("\\", "\\\\")
    .replaceAll("(", "\\(")
    .replaceAll(")", "\\)")
    .replace(/[^\x20-\x7E]/g, "?");
}

function htmlEscape(value: string): string {
  return value
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll("\"", "&quot;")
    .replaceAll("'", "&#39;");
}

export function createMonthlyReportPdf(lines: string[]): Buffer {
  const pages: string[][] = [];
  for (let index = 0; index < lines.length; index += 43) {
    pages.push(lines.slice(index, index + 43));
  }
  if (pages.length === 0) pages.push(["No report data available."]);

  const objects: string[] = [];
  const addObject = (value: string): number => {
    objects.push(value);
    return objects.length;
  };
  const catalogId = addObject("");
  const pagesId = addObject("");
  const fontId = addObject("<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>");
  const pageIds: number[] = [];

  pages.forEach((pageLines, pageIndex) => {
    const content = [
      "BT",
      "/F1 10 Tf",
      "48 794 Td",
      ...pageLines.flatMap((line, lineIndex) => [
        lineIndex === 0 ? "" : "0 -17 Td",
        `(${pdfEscape(line)}) Tj`,
      ]).filter(Boolean),
      `0 -20 Td (Page ${pageIndex + 1} of ${pages.length}) Tj`,
      "ET",
    ].join("\n");
    const contentId = addObject(
      `<< /Length ${Buffer.byteLength(content, "utf8")} >>\nstream\n${content}\nendstream`,
    );
    const pageId = addObject(
      `<< /Type /Page /Parent ${pagesId} 0 R /MediaBox [0 0 595 842] ` +
      `/Resources << /Font << /F1 ${fontId} 0 R >> >> /Contents ${contentId} 0 R >>`,
    );
    pageIds.push(pageId);
  });

  objects[catalogId - 1] = `<< /Type /Catalog /Pages ${pagesId} 0 R >>`;
  objects[pagesId - 1] =
    `<< /Type /Pages /Kids [${pageIds.map((id) => `${id} 0 R`).join(" ")}] ` +
    `/Count ${pageIds.length} >>`;

  let pdf = "%PDF-1.4\n";
  const offsets = [0];
  objects.forEach((object, index) => {
    offsets.push(Buffer.byteLength(pdf, "utf8"));
    pdf += `${index + 1} 0 obj\n${object}\nendobj\n`;
  });
  const xrefOffset = Buffer.byteLength(pdf, "utf8");
  pdf += `xref\n0 ${objects.length + 1}\n0000000000 65535 f \n`;
  pdf += offsets.slice(1).map((offset) =>
    `${String(offset).padStart(10, "0")} 00000 n \n`,
  ).join("");
  pdf +=
    `trailer\n<< /Size ${objects.length + 1} /Root ${catalogId} 0 R >>\n` +
    `startxref\n${xrefOffset}\n%%EOF`;
  return Buffer.from(pdf, "utf8");
}

function pdfRgb(color: number[]): string {
  return color.map((value) => value.toFixed(3)).join(" ");
}

function pdfText(
  x: number,
  y: number,
  value: string,
  size = 10,
  color = [0.06, 0.18, 0.13],
  font = "F1",
): string {
  return `${pdfRgb(color)} rg BT /${font} ${size} Tf ${x} ${y} Td ` +
    `(${pdfEscape(value)}) Tj ET`;
}

function pdfRect(
  x: number,
  y: number,
  width: number,
  height: number,
  color: number[],
  stroke?: number[],
): string {
  let command = `${pdfRgb(color)} rg ${x} ${y} ${width} ${height} re f`;
  if (stroke) {
    command += `\n${pdfRgb(stroke)} RG ${x} ${y} ${width} ${height} re S`;
  }
  return command;
}

function pdfLogo(x: number, y: number): string[] {
  const green = [0.32, 0.59, 0.45];
  const dark = [0.08, 0.29, 0.20];
  const white = [1, 1, 1];
  const commands = [
    pdfRect(x, y, 190, 48, white),
    pdfRect(x + 10, y + 13, 25, 27, green),
    pdfRect(x + 28, y + 13, 17, 12, dark),
    pdfRect(x + 10, y + 4, 35, 7, green),
    pdfRect(x + 31, y + 29, 14, 11, green),
    pdfRect(x + 15, y + 31, 13, 4, white),
  ];
  for (let row = 0; row < 2; row += 1) {
    for (let column = 0; column < 3; column += 1) {
      commands.push(pdfRect(x + 15 + column * 5, y + 19 + row * 6, 3, 4, white));
    }
  }
  commands.push(
    pdfText(x + 54, y + 27, "GET ESTIMATES", 11, dark, "F2"),
    pdfText(x + 54, y + 13, "GET SMART, GET ESTIMATES", 5.5, [0.27, 0.36, 0.32], "F2"),
  );
  return commands;
}

function buildStyledPdf(pageStreams: string[]): Buffer {
  const pageRefs = pageStreams.map((_, index) => `${5 + index * 2} 0 R`).join(" ");
  const objects = [
    "<< /Type /Catalog /Pages 2 0 R >>",
    `<< /Type /Pages /Kids [${pageRefs}] /Count ${pageStreams.length} >>`,
    "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
    "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>",
  ];
  pageStreams.forEach((content, index) => {
    const contentObject = 6 + index * 2;
    objects.push(
      `<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] ` +
      `/Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> /Contents ${contentObject} 0 R >>`,
      `<< /Length ${Buffer.byteLength(content, "utf8")} >>\nstream\n${content}\nendstream`,
    );
  });
  let pdf = "%PDF-1.4\n";
  const offsets = [0];
  objects.forEach((object, index) => {
    offsets.push(Buffer.byteLength(pdf, "utf8"));
    pdf += `${index + 1} 0 obj\n${object}\nendobj\n`;
  });
  const xrefOffset = Buffer.byteLength(pdf, "utf8");
  pdf += `xref\n0 ${objects.length + 1}\n0000000000 65535 f \n`;
  pdf += offsets.slice(1).map((offset) =>
    `${String(offset).padStart(10, "0")} 00000 n \n`,
  ).join("");
  pdf += `trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\n` +
    `startxref\n${xrefOffset}\n%%EOF`;
  return Buffer.from(pdf, "utf8");
}

export function createStyledMonthlyReportPdf(report: StyledReport): Buffer {
  const firstCapacity = 13;
  const continuationCapacity = 24;
  const sortedRows = [...report.attendance]
    .sort((a, b) => a.checkIn.getTime() - b.checkIn.getTime());
  const chunks = [sortedRows.slice(0, firstCapacity)];
  for (let index = firstCapacity; index < sortedRows.length; index += continuationCapacity) {
    chunks.push(sortedRows.slice(index, index + continuationCapacity));
  }
  const green = [0.055, 0.31, 0.22];
  const bright = [0.32, 0.59, 0.45];
  const ink = [0.06, 0.18, 0.13];
  const muted = [0.34, 0.43, 0.39];
  const pale = [0.92, 0.97, 0.94];
  const border = [0.78, 0.88, 0.82];
  const money = (value: number) => Math.round(value).toLocaleString("en-PK");
  const employeeName = String(report.employee.fullName || report.employee.name || "Employee");
  const employeeId = String(report.employee.employeeId || "-");
  const role = String(report.employee.role || "-");
  const email = String(report.employee.email || "-");
  const present = sortedRows.filter((row) =>
    ["present", "onduty"].includes(row.status.toLowerCase()),
  ).length;
  const absent = sortedRows.filter((row) => row.status.toLowerCase() === "absent").length;
  const leave = sortedRows.filter((row) => row.status.toLowerCase() === "leave").length;
  const late = sortedRows.filter((row) => row.late).length;
  const gross = report.salary + report.commission;
  const deductions =
    report.lateFee +
    report.breakFine +
    report.leaveFine +
    report.absentDeduction;
  const net = gross - deductions;

  return buildStyledPdf(chunks.map((rows, pageIndex) => {
    const commands = [
      pdfRect(0, 0, 595, 842, [0.985, 0.992, 0.988]),
      pdfRect(0, 758, 595, 84, green),
      pdfRect(0, 758, 9, 84, bright),
      ...pdfLogo(28, 776),
      pdfText(238, 806, "MONTHLY PAYSLIP", 14, [1, 1, 1], "F2"),
      pdfText(238, 786, "Salary & Attendance Statement", 8.5, [0.78, 0.94, 0.85]),
      pdfText(466, 806, report.monthLabel, 9, [1, 1, 1], "F2"),
      pdfText(466, 788, `Page ${pageIndex + 1} of ${chunks.length}`, 7.5, [0.78, 0.94, 0.85]),
    ];
    let tableHeaderY: number;
    let rowStartY: number;
    if (pageIndex === 0) {
      commands.push(
        pdfRect(30, 650, 535, 88, [1, 1, 1], border),
        pdfText(46, 715, "EMPLOYEE", 7, muted, "F2"),
        pdfText(46, 694, employeeName.slice(0, 38), 16, ink, "F2"),
        pdfText(46, 674, `${role}  |  ID: ${employeeId}`, 8.5, muted),
        pdfText(325, 715, "PROFILE EMAIL", 7, muted, "F2"),
        pdfText(325, 694, email.slice(0, 40), 9, ink),
        pdfText(325, 674, `Period: ${report.monthLabel}`, 8.5, muted),
        pdfRect(30, 570, 165, 58, pale, border),
        pdfRect(215, 570, 165, 58, [1, 0.96, 0.91], [0.94, 0.84, 0.65]),
        pdfRect(400, 570, 165, 58, [0.89, 0.96, 0.92], border),
        pdfText(46, 607, "GROSS EARNINGS", 7.5, muted, "F2"),
        pdfText(46, 584, `PKR ${money(gross)}`, 17, green, "F2"),
        pdfText(231, 607, "TOTAL DEDUCTIONS", 7.5, muted, "F2"),
        pdfText(231, 584, `PKR ${money(deductions)}`, 17, [0.72, 0.36, 0.04], "F2"),
        pdfText(416, 607, "NET SALARY", 7.5, muted, "F2"),
        pdfText(416, 584, `PKR ${money(net)}`, 17, [0.05, 0.55, 0.24], "F2"),
        pdfText(30, 545, "SALARY BREAKDOWN", 9, green, "F2"),
        pdfRect(30, 486, 535, 46, [1, 1, 1], border),
        pdfText(46, 512, `Base salary  PKR ${money(report.salary)}`, 8.5, ink),
        pdfText(190, 512, `Commission  PKR ${money(report.commission)}`, 8.5, ink),
        pdfText(350, 512, `Late fine  PKR ${money(report.lateFee)}`, 8.5, ink),
        pdfText(46, 494, `Break fine  PKR ${money(report.breakFine)}`, 8.5, ink),
        pdfText(190, 494, `Leave fine  PKR ${money(report.leaveFine)}`, 8.5, ink),
        pdfText(350, 494, `Absent deduction  PKR ${money(report.absentDeduction)}`, 8.5, ink),
        pdfText(30, 460, "ATTENDANCE SUMMARY", 9, green, "F2"),
        pdfRect(30, 416, 535, 32, pale, border),
        pdfText(48, 428, `Present ${present}`, 9, green, "F2"),
        pdfText(174, 428, `Absent ${absent}`, 9, [0.75, 0.16, 0.17], "F2"),
        pdfText(294, 428, `Leave ${leave}`, 9, [0.72, 0.42, 0.06], "F2"),
        pdfText(414, 428, `Late ${late}`, 9, [0.72, 0.36, 0.04], "F2"),
        pdfText(30, 390, "DAILY ATTENDANCE", 9, green, "F2"),
      );
      tableHeaderY = 354;
      rowStartY = 330;
    } else {
      commands.push(
        pdfRect(30, 704, 535, 34, pale, border),
        pdfText(44, 718, `${employeeName.slice(0, 45)} - attendance continued`, 10, green, "F2"),
        pdfText(30, 677, "DAILY ATTENDANCE", 9, green, "F2"),
      );
      tableHeaderY = 642;
      rowStartY = 618;
    }
    commands.push(
      pdfRect(30, tableHeaderY, 535, 24, green),
      pdfText(40, tableHeaderY + 8, "DATE", 8, [1, 1, 1], "F2"),
      pdfText(142, tableHeaderY + 8, "CHECK IN", 8, [1, 1, 1], "F2"),
      pdfText(240, tableHeaderY + 8, "CHECK OUT", 8, [1, 1, 1], "F2"),
      pdfText(350, tableHeaderY + 8, "STATUS", 8, [1, 1, 1], "F2"),
      pdfText(470, tableHeaderY + 8, "FINE", 8, [1, 1, 1], "F2"),
    );
    if (rows.length === 0) {
      commands.push(
        pdfRect(30, rowStartY - 2, 535, 28, [1, 1, 1], border),
        pdfText(44, rowStartY + 8, "No attendance records available for this month.", 9, muted),
      );
    } else {
      rows.forEach((row, index) => {
        const y = rowStartY - index * 22;
        commands.push(
          pdfRect(30, y, 535, 22, index % 2 === 0 ? [1, 1, 1] : [0.965, 0.982, 0.972], border),
          pdfText(40, y + 7, formatDate(row.checkIn), 7.5, ink),
          pdfText(142, y + 7, formatTime(row.checkIn), 7.5, ink),
          pdfText(240, y + 7, formatTime(row.checkOut), 7.5, ink),
          pdfText(350, y + 7, row.status.slice(0, 16), 7.5, ink, "F2"),
          pdfText(470, y + 7, `PKR ${money(row.fine)}`, 7.5, row.fine > 0 ? [0.72, 0.36, 0.04] : muted),
        );
      });
    }
    commands.push(
      pdfRect(30, 35, 535, 1, border),
      pdfText(
        30,
        18,
        "This PDF was generated by the Get Estimates payroll system",
        7,
        muted,
      ),
      pdfText(390, 18, "Private employee record", 7, muted),
    );
    return commands.join("\n");
  }));
}

export function buildMonthlyReportLines(params: {
  employee: Data;
  monthLabel: string;
  attendance: AttendanceRow[];
  salary: number;
  commission: number;
  lateFee: number;
  breakFine: number;
  leaveFine: number;
  absentDeduction: number;
}): string[] {
  const {
    employee,
    monthLabel,
    attendance,
    salary,
    commission,
    lateFee,
    breakFine,
    leaveFine,
    absentDeduction,
  } = params;
  const statusCount = (status: string) =>
    attendance.filter((row) => row.status.toLowerCase() === status).length;
  const present = attendance.filter((row) =>
    ["present", "onduty"].includes(row.status.toLowerCase()),
  ).length;
  const late = attendance.filter((row) => row.late).length;
  const netPay =
    salary + commission - lateFee - breakFine - leaveFine - absentDeduction;
  const money = (value: number) => Math.round(value).toLocaleString("en-PK");

  return [
    "GET ESTIMATES - HR",
    `Monthly Salary & Attendance Report - ${monthLabel}`,
    "",
    `Employee: ${String(employee.fullName || employee.name || "Employee")}`,
    `Employee ID: ${String(employee.employeeId || "-")}`,
    `Role: ${String(employee.role || "-")}`,
    `Email: ${String(employee.email || "-")}`,
    "",
    "SALARY SUMMARY",
    `Monthly salary: PKR ${money(salary)}`,
    `Commission: PKR ${money(commission)}`,
    `Late-arrival fine: PKR ${money(lateFee)}`,
    `Break fine: PKR ${money(breakFine)}`,
    `Leave fine: PKR ${money(leaveFine)}`,
    `Absent deduction: PKR ${money(absentDeduction)}`,
    `Net salary: PKR ${money(netPay)}`,
    "",
    "ATTENDANCE SUMMARY",
    `Present: ${present}   Absent: ${statusCount("absent")}   Leave: ${statusCount("leave")}   Late: ${late}`,
    "",
    "ATTENDANCE DETAILS",
    "Date         Check in    Check out   Status       Fine",
    ...attendance
      .sort((a, b) => a.checkIn.getTime() - b.checkIn.getTime())
      .map((row) =>
        `${formatDate(row.checkIn).padEnd(13)}${formatTime(row.checkIn).padEnd(12)}` +
        `${formatTime(row.checkOut).padEnd(12)}${row.status.padEnd(13)}` +
        `PKR ${money(row.fine)}`,
      ),
    "",
    "This report was generated automatically by Get Estimates Office Suite HR.",
  ];
}

async function sendEmail(params: {
  to: string;
  employeeName: string;
  monthLabel: string;
  pdf: Buffer;
  fileName: string;
}): Promise<void> {
  const response = await fetch("https://api.sendgrid.com/v3/mail/send", {
    method: "POST",
    headers: {
      Authorization: `Bearer ${sendgridApiKey.value()}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      personalizations: [{to: [{email: params.to, name: params.employeeName}]}],
      from: {email: hrFromEmail.value(), name: "Get Estimates HR"},
      reply_to: {email: hrFromEmail.value(), name: "Get Estimates HR"},
      subject: `${params.monthLabel} salary and attendance report`,
      content: [{
        type: "text/html",
        value:
          `<p>Dear ${htmlEscape(params.employeeName)},</p>` +
          `<p>Your salary and attendance report for <strong>${params.monthLabel}</strong> is attached.</p>` +
          "<p>For corrections, please reply to HR.</p><p>Get Estimates HR</p>",
      }],
      attachments: [{
        content: params.pdf.toString("base64"),
        type: "application/pdf",
        filename: params.fileName,
        disposition: "attachment",
      }],
    }),
  });
  if (!response.ok) {
    throw new Error(`SendGrid request failed (${response.status}): ${(await response.text()).slice(0, 300)}`);
  }
}

export const sendMonthlyEmployeeSalaryReports = onSchedule(
  {
    schedule: "0 9 1 * *",
    timeZone: "Asia/Karachi",
    region: "us-central1",
    timeoutSeconds: 540,
    memory: "1GiB",
    secrets: [sendgridApiKey],
  },
  async () => {
    const db = admin.firestore();
    const now = new Date();
    const monthStart = new Date(now.getFullYear(), now.getMonth() - 1, 1);
    const monthEndExclusive = new Date(now.getFullYear(), now.getMonth(), 1);
    const monthKey =
      `${monthStart.getFullYear()}-${String(monthStart.getMonth() + 1).padStart(2, "0")}`;
    const monthLabel = new Intl.DateTimeFormat("en", {
      month: "long",
      year: "numeric",
      timeZone: "Asia/Karachi",
    }).format(monthStart);

    const [usersSnap, attendanceSnap, salarySnap, timingSnap] = await Promise.all([
      db.collection("users").get(),
      db.collection("attendance")
        .where("checkIn", ">=", admin.firestore.Timestamp.fromDate(monthStart))
        .where("checkIn", "<", admin.firestore.Timestamp.fromDate(monthEndExclusive))
        .get(),
      db.collection("salary_logs").where("month", "==", monthKey).get(),
      db.collection("office_timing").get(),
    ]);
    const salaryByUser = new Map(salarySnap.docs.map((doc) => [String(doc.data().userId || ""), doc.data()]));
    const timingByRole = new Map(timingSnap.docs.map((doc) => [doc.id, doc.data()]));
    const attendanceByUser = new Map<string, Data[]>();
    attendanceSnap.docs.forEach((doc) => {
      const data = doc.data();
      const userId = String(data.userId || "");
      if (!userId) return;
      attendanceByUser.set(userId, [...(attendanceByUser.get(userId) || []), data]);
    });

    let sent = 0;
    let skipped = 0;
    let failed = 0;
    for (const userDoc of usersSnap.docs) {
      const employee = userDoc.data();
      const role = String(employee.role || "").trim().toLowerCase();
      if (!OFFICE_ROLES.has(role) || employee.isActive === false) continue;
      const email = String(employee.email || "").trim().toLowerCase();
      if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) {
        skipped += 1;
        logger.warn("Monthly employee report skipped: profile email missing", {
          userId: userDoc.id,
          monthKey,
        });
        continue;
      }
      const deliveryRef = db.collection("monthly_employee_report_deliveries")
        .doc(`${monthKey}_${userDoc.id}`);
      if ((await deliveryRef.get()).data()?.status === "sent") {
        skipped += 1;
        continue;
      }

      try {
        const timing = timingByRole.get(roleKey(role)) || timingByRole.get("general") || {};
        const startHour = numberValue(timing.startHour) || 9;
        const startMinute = numberValue(timing.startMinute);
        const grace = numberValue(timing.lateGraceMinutes || timing.graceMinutes) || 15;
        const lateFeePerDay = numberValue(timing.lateFeePerDay) || 100;
        const joined = dateValue(employee.joinedAt) || dateValue(employee.createdAt);
        const attendanceItems = attendanceByUser.get(userDoc.id) || [];
        const rows: AttendanceRow[] = attendanceItems
          .map((item) => {
            const checkIn = dateValue(item.checkIn);
            if (!checkIn || (joined && checkIn < joined)) return null;
            const threshold = new Date(
              checkIn.getFullYear(),
              checkIn.getMonth(),
              checkIn.getDate(),
              startHour,
              startMinute + grace,
            );
            return {
              checkIn,
              checkOut: dateValue(item.checkOut),
              status: String(item.status || "Unknown"),
              late: checkIn > threshold,
              fine: numberValue(item.lateArrivalFineAmount) + numberValue(item.breakFineAmount),
            };
          })
          .filter((row): row is AttendanceRow => row !== null);
        const salaryLog = salaryByUser.get(userDoc.id) || {};
        const days = payableDays(monthStart, joined);
        const baseSalary = numberValue(employee.baseSalary);
        const salary = numberValue(salaryLog.salary) ||
          (days > 0 ? baseSalary * days / new Date(monthStart.getFullYear(), monthStart.getMonth() + 1, 0).getDate() : 0);
        const absentCount = rows.filter((row) => row.status.toLowerCase() === "absent").length;
        const commission = numberValue(salaryLog.commission);
        const lateCount = rows.filter((row) => row.late).length;
        const recordedLateFine = attendanceItems.reduce(
          (total, item) => total + numberValue(item.lateArrivalFineAmount),
          0,
        );
        const recordedBreakFine = attendanceItems.reduce(
          (total, item) => total + numberValue(item.breakFineAmount),
          0,
        );
        const breakFine = Object.hasOwn(salaryLog, "breakFine")
          ? numberValue(salaryLog.breakFine)
          : recordedBreakFine;
        const lateFee = Object.hasOwn(salaryLog, "lateFee")
          ? numberValue(salaryLog.lateFee)
          : recordedLateFine > 0
            ? recordedLateFine
            : lateCount * lateFeePerDay;
        const leaveFine = numberValue(salaryLog.leaveFine);
        const absentDeduction = Object.hasOwn(salaryLog, "absentDeduction")
          ? numberValue(salaryLog.absentDeduction)
          : (days > 0 ? salary / days * absentCount : 0);
        const employeeName = String(employee.fullName || employee.name || "Employee");
        const reportData = {
          employee,
          monthLabel,
          attendance: rows,
          salary,
          commission,
          lateFee,
          breakFine,
          leaveFine,
          absentDeduction,
        };
        const pdf = createStyledMonthlyReportPdf(reportData);
        await sendEmail({
          to: email,
          employeeName,
          monthLabel,
          pdf,
          fileName:
            `salary-attendance-${monthKey}-` +
            `${String(employee.employeeId || userDoc.id).replace(/[^a-zA-Z0-9_-]/g, "_")}.pdf`,
        });
        await deliveryRef.set({
          userId: userDoc.id,
          employeeEmail: email,
          month: monthKey,
          status: "sent",
          sentAt: admin.firestore.FieldValue.serverTimestamp(),
          sender: hrFromEmail.value(),
        }, {merge: true});
        sent += 1;
      } catch (error) {
        failed += 1;
        logger.error("Monthly employee report delivery failed", {
          userId: userDoc.id,
          monthKey,
          error,
        });
        await deliveryRef.set({
          userId: userDoc.id,
          employeeEmail: email,
          month: monthKey,
          status: "failed",
          lastError: String(error).slice(0, 500),
          lastAttemptAt: admin.firestore.FieldValue.serverTimestamp(),
        }, {merge: true});
      }
    }
    logger.info("Monthly employee salary report run completed", {
      monthKey,
      sent,
      skipped,
      failed,
    });
  },
);
