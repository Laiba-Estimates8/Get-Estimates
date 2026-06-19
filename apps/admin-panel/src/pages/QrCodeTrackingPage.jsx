import { useCallback, useEffect, useMemo, useState } from "react";
import { getQrTrackingUsers } from "../firebase/services";
import { formatDate, toFriendlyError } from "../utils/format";

function normalizeValue(value, fallback = "—") {
  const next = String(value ?? "").trim();
  return next || fallback;
}

function normalizeScanText(value, fallback = "—") {
  return normalizeValue(value, fallback);
}

function getUserLabel(user, fallback = "Unknown user") {
  return normalizeValue(user?.fullName || user?.email || user?.name || user?.uid || user?.id || fallback, fallback);
}

function getQrLabel(entry) {
  return formatScanLabel(entry);
}

function formatUtmMeta(entry) {
  const src = normalizeScanText(entry?.utmSource, "");
  const med = normalizeScanText(entry?.utmMedium, "");
  const camp = normalizeScanText(entry?.utmCampaign, "");
  return `${src ? `source=${src}` : ""}${med ? `${src ? " | " : ""}medium=${med}` : ""}${camp ? `${src || med ? " | " : ""}campaign=${camp}` : ""}` || "—";
}

function asDisplayUrl(value) {
  const safe = String(value ?? "").trim();
  if (!safe) return "—";
  return safe.length > 80 ? `${safe.slice(0, 77)}…` : safe;
}

function formatScanLabel(entry) {
  return normalizeValue(entry?.qrCodeLabel || entry?.qrCodeKey || entry?.scanTarget || entry?.action);
}

function normalizeCounts(value) {
  const num = Number(value ?? 0);
  return Number.isFinite(num) ? Math.max(0, Math.floor(num)) : 0;
}

function normalizeScanTime(record) {
  const raw = record?.createdAt || record?.updatedAt || record?.scanTime || record?.timestamp;
  if (!raw) return "—";
  return formatDate(raw);
}

function makeScanRows(users) {
  const scanRows = [];
  for (const user of users) {
    const scans = Array.isArray(user?.scans) ? user.scans : [];
    for (const scan of scans) {
      scanRows.push({
        ...scan,
        _qrUserUid: user?.uid || user?.id,
        _qrUserLabel: getUserLabel(user, "Unknown user"),
        _qrScanId: String(scan?.id || "").trim(),
      });
    }
  }
  scanRows.sort((a, b) => {
    const aMs =
      typeof a.updatedAt?.toMillis === "function"
        ? a.updatedAt.toMillis()
        : typeof a.createdAt?.toMillis === "function"
          ? a.createdAt.toMillis()
          : 0;
    const bMs =
      typeof b.updatedAt?.toMillis === "function"
        ? b.updatedAt.toMillis()
        : typeof b.createdAt?.toMillis === "function"
          ? b.createdAt.toMillis()
          : 0;
    return bMs - aMs;
  });
  return scanRows;
}

function QrCodeTrackingPage() {
  const [qrUsers, setQrUsers] = useState([]);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");

  const loadData = useCallback(async () => {
    setLoading(true);
    setError("");
    try {
      const rows = await getQrTrackingUsers(200);
      setQrUsers(Array.isArray(rows) ? rows : []);
    } catch (e) {
      setQrUsers([]);
      setError(toFriendlyError(e, "Failed to load QR users and scan history."));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void loadData();
  }, [loadData]);

  const scanRows = useMemo(() => makeScanRows(qrUsers), [qrUsers]);

  const summary = useMemo(() => {
    let totalUsers = 0;
    let scannedUsers = 0;
    let totalScans = 0;
    let instagramScans = 0;
    let facebookScans = 0;

    for (const user of qrUsers) {
      const userTotal = normalizeCounts(user?.totalScans);
      const userInstagram = normalizeCounts(user?.instagramScans);
      const userFacebook = normalizeCounts(user?.facebookScans);
      totalUsers += 1;
      if (userTotal > 0) scannedUsers += 1;
      totalScans += userTotal;
      instagramScans += userInstagram;
      facebookScans += userFacebook;
    }

    return { totalUsers, scannedUsers, totalScans, instagramScans, facebookScans };
  }, [qrUsers]);

  return (
    <section className="section">
      <div className="mb-2 flex flex-col gap-2 md:flex-row md:items-center md:justify-between">
        <div>
          <h2 className="m-0">QR Code Tracking</h2>
          <p className="muted mb-0">
            View all QR scans in one separate screen. Data is read only from{" "}
            <strong>qr_users/{`{uid}`}</strong> and{" "}
            <strong>qr_users/{`{uid}`}/scans</strong>.
          </p>
        </div>
        <button className="btn btn-outline" type="button" onClick={loadData} disabled={loading}>
          {loading ? "Refreshing…" : "Refresh"}
        </button>
      </div>

      <div className="mt-3 grid gap-3 md:grid-cols-4">
        <div className="rounded-xl border border-[var(--admin-border)] bg-white p-3">
          <p className="muted mb-1 text-xs uppercase tracking-wide">Total scans</p>
          <p className="m-0 text-2xl font-semibold text-[var(--admin-text)]">{summary.totalScans}</p>
        </div>
        <div className="rounded-xl border border-[var(--admin-border)] bg-white p-3">
          <p className="muted mb-1 text-xs uppercase tracking-wide">Instagram</p>
          <p className="m-0 text-2xl font-semibold text-[var(--admin-text)]">{summary.instagramScans}</p>
        </div>
        <div className="rounded-xl border border-[var(--admin-border)] bg-white p-3">
          <p className="muted mb-1 text-xs uppercase tracking-wide">Facebook</p>
          <p className="m-0 text-2xl font-semibold text-[var(--admin-text)]">{summary.facebookScans}</p>
        </div>
        <div className="rounded-xl border border-[var(--admin-border)] bg-white p-3">
          <p className="muted mb-1 text-xs uppercase tracking-wide">Scanned users</p>
          <p className="m-0 text-2xl font-semibold text-[var(--admin-text)]">{summary.scannedUsers}</p>
        </div>
      </div>

      {error ? <p className="error mt-2">{error}</p> : null}
      {loading ? (
        <p className="admin-loading mt-2">
          <span className="admin-spinner" aria-hidden="true" />
          Loading qr users…
        </p>
      ) : null}
      {!loading && qrUsers.length === 0 ? <p className="muted mt-2">No QR users found yet.</p> : null}

      {qrUsers.length > 0 ? (
        <div className="mt-3 overflow-x-auto">
          <h3 className="text-sm uppercase tracking-wide text-[var(--admin-muted)]">Per-user scan counts</h3>
          <table className="mt-2 w-full min-w-[420px] table-auto border-collapse text-sm">
            <thead>
              <tr className="text-left">
                <th className="border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-2">User</th>
                <th className="border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-2">Total scans</th>
                <th className="border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-2">Instagram</th>
                <th className="border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-2">Facebook</th>
              </tr>
            </thead>
            <tbody>
              {qrUsers.map((row) => {
                return (
                  <tr key={row.uid || row.id}>
                    <td className="border border-[var(--admin-border)] p-2">{getUserLabel(row)}</td>
                    <td className="border border-[var(--admin-border)] p-2">{normalizeCounts(row.totalScans)}</td>
                    <td className="border border-[var(--admin-border)] p-2">{normalizeCounts(row.instagramScans)}</td>
                    <td className="border border-[var(--admin-border)] p-2">{normalizeCounts(row.facebookScans)}</td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      ) : null}

      {scanRows.length > 0 ? (
        <div className="table-wrap mt-3 overflow-x-auto">
          <h3 className="mt-3 text-sm uppercase tracking-wide text-[var(--admin-muted)]">Scan log (from qr_users/userId/scans)</h3>
          <table className="w-full min-w-[720px] table-auto border-collapse text-sm">
            <thead>
              <tr className="text-left">
                <th className="border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-2">Time</th>
                <th className="border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-2">User</th>
                <th className="border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-2">QR</th>
                <th className="border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-2">Platform</th>
                <th className="border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-2">Label</th>
                <th className="border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-2">Profile</th>
                <th className="border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-2">Campaign</th>
                <th className="border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-2">UTM</th>
                <th className="border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-2">Source</th>
                <th className="border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-2">Target</th>
              </tr>
            </thead>
            <tbody>
              {scanRows.map((entry) => {
                const scanTime = formatDate(entry?.scanTime ?? entry?.updatedAt ?? entry?.createdAt);
                const profileUrl = String(entry?.profileUrl ?? "").trim();
                const campaignUrl = String(entry?.campaignUrl ?? "").trim();
                return (
                    <tr key={entry.id || entry._qrScanId || `${entry._qrUserUid}-${entry.createdAt || entry.updatedAt}`}>
                    <td className="border border-[var(--admin-border)] p-2">{normalizeScanTime(entry)}</td>
                    <td className="border border-[var(--admin-border)] p-2">{entry._qrUserLabel || getUserLabel(entry)}</td>
                    <td className="border border-[var(--admin-border)] p-2">{getQrLabel(entry)}</td>
                    <td className="border border-[var(--admin-border)] p-2 font-medium">{normalizeScanText(entry?.platform)}</td>
                    <td className="border border-[var(--admin-border)] p-2">{normalizeScanText(entry?.label)}</td>
                    <td className="border border-[var(--admin-border)] p-2">
                      {profileUrl ? (
                        <a
                          className="break-all text-[var(--admin-accent-strong)] underline"
                          href={profileUrl}
                          target="_blank"
                          rel="noreferrer"
                          title={profileUrl}
                        >
                          {asDisplayUrl(profileUrl)}
                        </a>
                      ) : (
                        <span>—</span>
                      )}
                    </td>
                    <td className="border border-[var(--admin-border)] p-2">
                      {campaignUrl ? (
                        <a
                          className="break-all text-[var(--admin-accent-strong)] underline"
                          href={campaignUrl}
                          target="_blank"
                          rel="noreferrer"
                          title={campaignUrl}
                        >
                          {asDisplayUrl(campaignUrl)}
                        </a>
                      ) : (
                        <span>—</span>
                      )}
                    </td>
                    <td className="border border-[var(--admin-border)] p-2 whitespace-nowrap">{formatUtmMeta(entry)}</td>
                    <td className="border border-[var(--admin-border)] p-2">{normalizeScanText(entry?.scanSource ?? entry?.source)}</td>
                    <td className="border border-[var(--admin-border)] p-2">{normalizeScanText(entry?.scanTarget)}</td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      ) : null}
    </section>
  );
}

export default QrCodeTrackingPage;
