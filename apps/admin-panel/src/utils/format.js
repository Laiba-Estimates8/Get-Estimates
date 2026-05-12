/** Matches Office Suite `TicketModel.ticketCodeFromDocId` for support thread doc IDs. */
export function formatSupportTicketRef(docId) {
  const id = String(docId ?? "");
  const pref = "homeowner_support_";
  if (id.startsWith(pref)) {
    const u = id.slice(pref.length);
    if (u.length <= 12) return `SUP-${u.toUpperCase()}`;
    return `SUP-${u.slice(0, 8).toUpperCase()}…`;
  }
  if (id.length <= 14) return `SUP-${id.toUpperCase()}`;
  return `SUP-${id.slice(0, 10).toUpperCase()}…`;
}

export function formatDate(value) {
  if (!value) {
    return "N/A";
  }

  let dateValue = value;
  if (typeof value === "object" && typeof value.toDate === "function") {
    dateValue = value.toDate();
  }

  const date = new Date(dateValue);
  if (Number.isNaN(date.getTime())) {
    return "N/A";
  }

  return new Intl.DateTimeFormat("en-PK", {
    dateStyle: "medium",
    timeStyle: "short",
  }).format(date);
}

export function prettyMonthFromKey(monthKey) {
  const m = String(monthKey ?? "").match(/^(\d{4})-(\d{2})$/);
  if (!m) return String(monthKey ?? "");
  const d = new Date(Number(m[1]), Number(m[2]) - 1, 1);
  return d.toLocaleDateString("en-US", { month: "long", year: "numeric" });
}

export function prettyDateFromKey(dateKey, opts) {
  const m = String(dateKey ?? "").match(/^(\d{4})-(\d{2})-(\d{2})$/);
  if (!m) return String(dateKey ?? "");
  const d = new Date(Number(m[1]), Number(m[2]) - 1, Number(m[3]));
  return d.toLocaleDateString(
    "en-US",
    opts ?? { weekday: "short", month: "short", day: "numeric", year: "numeric" },
  );
}

export function toFriendlyError(error, fallback) {
  const fb = String(fallback ?? "Something went wrong. Please try again.");
  if (!error) return fb;
  const raw = error instanceof Error ? error.message : String(error);
  if (!raw) return fb;
  const lower = raw.toLowerCase();

  if (lower.includes("missing or insufficient permissions")) {
    return "You don’t have permission to do that.";
  }
  if (lower.includes("network") || lower.includes("offline") || lower.includes("failed to fetch")) {
    return "Network problem. Please check your connection.";
  }
  if (
    lower.includes("auth/invalid") ||
    lower.includes("invalid-credential") ||
    lower.includes("wrong-password") ||
    lower.includes("user-not-found")
  ) {
    return "Email or password is incorrect.";
  }
  if (lower.includes("too-many-requests")) {
    return "Too many attempts. Please wait a moment.";
  }
  if (lower.includes("quota")) {
    return "Service is busy. Please try again in a moment.";
  }
  if (lower.includes("aborted") || lower.includes("cancelled") || lower.includes("canceled")) {
    return "Operation was cancelled.";
  }
  if (lower.includes("deadline") || lower.includes("timeout")) {
    return "The request timed out. Please try again.";
  }
  if (lower.includes("unauthenticated") || lower.includes("not signed in")) {
    return "Please sign in again.";
  }

  if (/^firebaseerror|^firestoreerror|\bcode:\s|\berror:\s/i.test(raw.trim())) return fb;
  if (raw.length > 160) return fb;
  if (/[<>{}\[\]]/.test(raw) && raw.length > 70) return fb;

  return raw;
}
