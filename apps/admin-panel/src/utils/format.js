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
