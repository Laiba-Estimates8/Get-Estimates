import { useCallback, useEffect, useMemo, useState } from "react";
import { useOutletContext } from "react-router-dom";
import { getAdminDashboardMetrics, getMagDashboardMetrics } from "../firebase/services";
import { toFriendlyError } from "../utils/format";

const KPI_CONFIG = [
  { key: "totalCustomers", title: "Customer accounts" },
  { key: "newSignups", title: "New sign ups" },
  { key: "liveBids", title: "Live bid projects" },
  { key: "openSupport", title: "Open support" },
];

const MAG_KPI_CONFIG = [
  { key: "totalProducts", title: "Catalog products" },
  { key: "galleryItems", title: "Gallery items" },
  { key: "draftItems", title: "Draft queue" },
  { key: "publishedBlogs", title: "Published blogs" },
];

function normalizeRoleKey(value) {
  return String(value ?? "").trim().toLowerCase().replace(/[_\s-]/g, "");
}

function isMagUser(userProfile) {
  const roles = [userProfile?.role, ...(Array.isArray(userProfile?.roles) ? userProfile.roles : [])];
  return roles.some((role) => ["mag", "magmanager", "ma&g", "maandg"].includes(normalizeRoleKey(role)));
}

function firstNameFromEmail(email) {
  if (!email || typeof email !== "string") return "there";
  const local = email.split("@")[0] ?? "there";
  const word = local.replace(/[._-]/g, " ").trim().split(/\s+/)[0] ?? "there";
  return word.charAt(0).toUpperCase() + word.slice(1).toLowerCase();
}

function formatCount(value) {
  const n = Number(value) || 0;
  return new Intl.NumberFormat("en-US", { maximumFractionDigits: 0 }).format(n);
}

function formatPkr(value) {
  const n = Number(value) || 0;
  if (n >= 10000000) return `PKR ${(n / 10000000).toFixed(1)}Cr`;
  if (n >= 100000) return `PKR ${(n / 100000).toFixed(1)}L`;
  if (n >= 1000) return `PKR ${(n / 1000).toFixed(1)}K`;
  return `PKR ${formatCount(n)}`;
}

function formatDelta(value) {
  const n = Number(value) || 0;
  const sign = n > 0 ? "+" : "";
  return `${sign}${n.toFixed(1)}%`;
}

function deltaType(value, inverse = false) {
  const n = Number(value) || 0;
  if (n === 0) return "flat";
  const good = inverse ? n < 0 : n > 0;
  return good ? "up" : "down";
}

function maxOfSeries(seriesList) {
  const values = seriesList.flat().map((x) => Number(x) || 0);
  return Math.max(1, ...values);
}

function linePoints(values, width, height, pad = 16) {
  const max = maxOfSeries([values]);
  const safeValues = values.length > 1 ? values : [values[0] ?? 0, values[0] ?? 0];
  return safeValues
    .map((value, index) => {
      const x = pad + (index * (width - pad * 2)) / Math.max(1, safeValues.length - 1);
      const y = height - pad - ((Number(value) || 0) / max) * (height - pad * 2);
      return `${x.toFixed(1)},${y.toFixed(1)}`;
    })
    .join(" ");
}

function areaPath(values, width, height, pad = 16) {
  const points = linePoints(values, width, height, pad).split(" ");
  if (!points.length) return "";
  const firstX = points[0].split(",")[0];
  const lastX = points[points.length - 1].split(",")[0];
  return `M ${points.join(" L ")} L ${lastX},${height - pad} L ${firstX},${height - pad} Z`;
}

function LineChart({ labels, primary, secondary, primaryLabel, secondaryLabel }) {
  const width = 720;
  const height = 280;
  const max = maxOfSeries([primary, secondary]);

  return (
    <div className="dashboard-chart-wrap">
      <div className="dashboard-chart-legend">
        <span><i className="dashboard-dot dashboard-dot-primary" />{primaryLabel}</span>
        <span><i className="dashboard-dot dashboard-dot-secondary" />{secondaryLabel}</span>
      </div>
      <svg className="dashboard-chart dashboard-chart-large" viewBox={`0 0 ${width} ${height}`} preserveAspectRatio="none" aria-hidden="true">
        <defs>
          <linearGradient id="dashboardPrimaryFill" x1="0" x2="0" y1="0" y2="1">
            <stop offset="0%" stopColor="#4f9672" stopOpacity="0.24" />
            <stop offset="100%" stopColor="#4f9672" stopOpacity="0" />
          </linearGradient>
          <linearGradient id="dashboardSecondaryFill" x1="0" x2="0" y1="0" y2="1">
            <stop offset="0%" stopColor="#0ea5e9" stopOpacity="0.18" />
            <stop offset="100%" stopColor="#0ea5e9" stopOpacity="0" />
          </linearGradient>
        </defs>
        {[0.25, 0.5, 0.75].map((line) => (
          <line
            key={line}
            x1="16"
            x2={width - 16}
            y1={16 + line * (height - 32)}
            y2={16 + line * (height - 32)}
            stroke="rgba(95,115,128,0.16)"
            strokeWidth="1"
          />
        ))}
        <path d={areaPath(primary, width, height)} fill="url(#dashboardPrimaryFill)" />
        <path d={areaPath(secondary, width, height)} fill="url(#dashboardSecondaryFill)" />
        <polyline points={linePoints(primary, width, height)} fill="none" stroke="#3f7f62" strokeWidth="4" strokeLinecap="round" strokeLinejoin="round" />
        <polyline points={linePoints(secondary, width, height)} fill="none" stroke="#0ea5e9" strokeWidth="4" strokeLinecap="round" strokeLinejoin="round" />
      </svg>
      <div className="dashboard-axis">
        {labels.map((label) => (
          <span key={label}>{label}</span>
        ))}
      </div>
      <p className="dashboard-chart-max">Peak value: {formatCount(max)}</p>
    </div>
  );
}

function BarChart({ labels, values, formatValue = formatCount }) {
  const max = maxOfSeries([values]);
  return (
    <div className="dashboard-bars" role="img" aria-label="Monthly bar chart">
      {values.map((value, index) => {
        const height = Math.max(4, ((Number(value) || 0) / max) * 100);
        return (
          <div className="dashboard-bar-item" key={`${labels[index]}-${index}`}>
            <div className="dashboard-bar-track">
              <span className="dashboard-bar" style={{ height: `${height}%` }} />
            </div>
            <span className="dashboard-bar-value">{formatValue(value)}</span>
            <span className="dashboard-bar-label">{labels[index]}</span>
          </div>
        );
      })}
    </div>
  );
}

function StatusBars({ items }) {
  const total = items.reduce((sum, item) => sum + (Number(item.value) || 0), 0);
  return (
    <div className="dashboard-status-bars">
      {items.map((item) => {
        const pct = total > 0 ? ((Number(item.value) || 0) / total) * 100 : 0;
        return (
          <div className="dashboard-status-row" key={item.label}>
            <div className="row-spread">
              <span>{item.label}</span>
              <strong>{formatCount(item.value)}</strong>
            </div>
            <div className="dashboard-status-track">
              <span style={{ width: `${pct}%` }} />
            </div>
          </div>
        );
      })}
    </div>
  );
}

function exportDashboardCsv(metrics) {
  if (!metrics) return;
  const rows = [
    ["Metric", "Value"],
    ["Generated at", metrics.generatedAtIso],
    ["Customer accounts", metrics.cards.totalCustomers.value],
    ["New sign ups this month", metrics.cards.newSignups.value],
    ["Live bid projects", metrics.cards.liveBids.value],
    ["Open support threads", metrics.cards.openSupport.value],
    ["Estimated bid pipeline", metrics.totals.pipelineTotal],
    ["Accepted quote value", metrics.totals.acceptedTotal],
    ["Open vetting requests", metrics.totals.openVetting],
    ["QR users", metrics.totals.qrUsers],
  ];
  const csv = rows.map((row) => row.map((cell) => `"${String(cell ?? "").replace(/"/g, '""')}"`).join(",")).join("\n");
  const blob = new Blob([csv], { type: "text/csv;charset=utf-8" });
  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");
  link.href = url;
  link.download = `admin-dashboard-${new Date().toISOString().slice(0, 10)}.csv`;
  link.click();
  URL.revokeObjectURL(url);
}

function exportMagDashboardCsv(metrics) {
  if (!metrics) return;
  const rows = [
    ["Metric", "Value"],
    ["Generated at", metrics.generatedAtIso],
    ["Catalog products", metrics.cards.totalProducts.value],
    ["Gallery items", metrics.cards.galleryItems.value],
    ["Draft queue", metrics.cards.draftItems.value],
    ["Published blogs", metrics.cards.publishedBlogs.value],
    ["Main categories live", `${metrics.totals.categoriesLive}/${metrics.totals.categoryCount}`],
    ["Unassigned products", metrics.totals.unassigned],
    [],
    ["Main category", "Products"],
    ...metrics.categoryCoverage.map((item) => [item.label, item.value]),
  ];
  const csv = rows.map((row) => row.map((cell) => `"${String(cell ?? "").replace(/"/g, '""')}"`).join(",")).join("\n");
  const blob = new Blob([csv], { type: "text/csv;charset=utf-8" });
  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");
  link.href = url;
  link.download = `mag-dashboard-${new Date().toISOString().slice(0, 10)}.csv`;
  link.click();
  URL.revokeObjectURL(url);
}

function MagDashboardContent({ metrics, loading }) {
  const cards = metrics
    ? MAG_KPI_CONFIG.map((config) => ({ ...config, ...metrics.cards[config.key] }))
    : MAG_KPI_CONFIG;

  return (
    <>
      <section className="kpi-grid" aria-label="MA&G catalog metrics">
        {cards.map((card) => (
          <article className="dark-card kpi-card" key={card.key}>
            <p className="card-label">{card.title}</p>
            <p className="kpi-value">{metrics ? formatCount(card.value) : "-"}</p>
            <p className="dashboard-card-caption">{metrics ? card.caption : "Loading live data"}</p>
          </article>
        ))}
      </section>

      <section className="insights-grid" aria-label="MA&G publishing insights">
        <article className="dark-card trend-card">
          <div className="row-spread baseline">
            <div>
              <p className="card-label">Publishing activity</p>
              <div className="row-inline">
                <h3 className="panel-value">Catalog growth</h3>
                <span className="dashboard-subtle">last 6 months</span>
              </div>
            </div>
          </div>
          {metrics ? (
            <LineChart
              labels={metrics.series.labels}
              primary={metrics.series.productMonthCounts}
              secondary={metrics.series.galleryMonthCounts}
              primaryLabel="Product updates"
              secondaryLabel="Gallery updates"
            />
          ) : (
            <p className="admin-loading"><span className="admin-spinner" aria-hidden="true" /> Loading catalog activity...</p>
          )}
        </article>

        <article className="side-stack">
          <section className="dark-card">
            <p className="card-label">Content status</p>
            <h3 className="panel-value">Publishing overview</h3>
            {metrics ? <StatusBars items={metrics.contentStatus} /> : null}
          </section>
          <section className="dark-card mini-metrics">
            <div>
              <p className="card-label">Categories live</p>
              <p className="panel-value">{metrics ? `${metrics.totals.categoriesLive}/${metrics.totals.categoryCount}` : "-"}</p>
            </div>
            <div>
              <p className="card-label">Needs category</p>
              <p className="panel-value">{metrics ? formatCount(metrics.totals.unassigned) : "-"}</p>
            </div>
          </section>
        </article>
      </section>

      <section className="dashboard-lower-grid">
        <article className="dark-card">
          <div>
            <p className="card-label">Main-category coverage</p>
            <h3 className="panel-value">Products by Homeowner category</h3>
          </div>
          {metrics ? <StatusBars items={metrics.categoryCoverage} /> : null}
        </article>

        <article className="dark-card">
          <div>
            <p className="card-label">Recent catalog activity</p>
            <h3 className="panel-value">Latest product updates</h3>
          </div>
          {metrics?.recentProducts?.length ? (
            <div className="dashboard-table-wrap">
              <table className="dashboard-table">
                <thead><tr><th>Product</th><th>Category</th><th>Status</th></tr></thead>
                <tbody>
                  {metrics.recentProducts.map((product) => (
                    <tr key={product.id}>
                      <td>{product.title}</td>
                      <td>{product.category}</td>
                      <td>{product.status}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          ) : (
            <p className="muted">{loading ? "Loading recent products..." : "No catalog products found."}</p>
          )}
        </article>
      </section>
    </>
  );
}

function DashboardPage() {
  const { user, userProfile } = useOutletContext() ?? {};
  const magDashboard = isMagUser(userProfile);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [metrics, setMetrics] = useState(null);

  const loadDashboard = useCallback(async () => {
    try {
      setLoading(true);
      setError("");
      setMetrics(await (magDashboard ? getMagDashboardMetrics() : getAdminDashboardMetrics()));
    } catch (err) {
      setError(toFriendlyError(err, "Failed to load dashboard."));
    } finally {
      setLoading(false);
    }
  }, [magDashboard]);

  useEffect(() => {
    void loadDashboard();
  }, [loadDashboard]);

  const cards = useMemo(() => {
    if (!metrics) return [];
    return KPI_CONFIG.map((config) => ({ ...config, ...metrics.cards[config.key] }));
  }, [metrics]);

  return (
    <div className="dashboard">
      <header className="hero">
        <div>
          <h2>Welcome back, {firstNameFromEmail(user?.email)}</h2>
          <p className="muted">
            {magDashboard
              ? "Live view of catalog publishing, category coverage, drafts, and content activity."
              : "Live view of customer signups, bid projects, support, vetting, and QR activity."}
          </p>
        </div>
        <div className="hero-actions">
          <button className="btn btn-outline" type="button" onClick={() => (magDashboard ? exportMagDashboardCsv(metrics) : exportDashboardCsv(metrics))} disabled={!metrics}>
            Export data
          </button>
          <button className="btn btn-accent" type="button" onClick={() => void loadDashboard()} disabled={loading}>
            {loading ? "Refreshing..." : "Refresh"}
          </button>
        </div>
      </header>

      {error ? <p className="error">{error}</p> : null}

      {magDashboard ? <MagDashboardContent metrics={metrics} loading={loading} /> : (
        <>

      <section className="kpi-grid" aria-label="Dashboard key metrics">
        {(loading && !metrics ? KPI_CONFIG : cards).map((card) => (
          <article className="dark-card kpi-card" key={card.key}>
            <p className="card-label">{card.title}</p>
            <div className="row-spread">
              <p className="kpi-value">{metrics ? formatCount(card.value) : "-"}</p>
              <span className={`pill ${deltaType(card.delta, card.key === "openSupport")}`}>
                {metrics ? formatDelta(card.delta) : "-"}
              </span>
            </div>
            <p className="dashboard-card-caption">{metrics ? card.caption : "Loading live data"}</p>
          </article>
        ))}
      </section>

      <section className="insights-grid" aria-label="Dashboard charts">
        <article className="dark-card trend-card">
          <div className="row-spread baseline">
            <div>
              <p className="card-label">Monthly activity</p>
              <div className="row-inline">
                <h3 className="panel-value">{metrics ? `${formatCount(metrics.totals.bidProjects)} bids` : "Loading"}</h3>
                <span className="dashboard-subtle">last 6 months</span>
              </div>
            </div>
          </div>
          {metrics ? (
            <LineChart
              labels={metrics.series.labels}
              primary={metrics.series.bidMonthCounts}
              secondary={metrics.series.userMonthCounts}
              primaryLabel="Bid projects"
              secondaryLabel="New customers"
            />
          ) : (
            <p className="admin-loading"><span className="admin-spinner" aria-hidden="true" /> Loading activity chart...</p>
          )}
        </article>

        <article className="side-stack">
          <section className="dark-card">
            <p className="card-label">Estimated bid pipeline</p>
            <div className="row-inline">
              <h3 className="panel-value">{metrics ? formatPkr(metrics.totals.pipelineTotal) : "Loading"}</h3>
              {metrics ? (
                <span className={`pill ${deltaType(metrics.cards.liveBids.delta)}`}>
                  {formatDelta(metrics.cards.liveBids.delta)}
                </span>
              ) : null}
            </div>
            {metrics ? (
              <BarChart labels={metrics.series.labels} values={metrics.series.pipelineByMonth} formatValue={formatPkr} />
            ) : null}
          </section>

          <section className="dark-card">
            <p className="card-label">Support status</p>
            <div className="row-inline">
              <h3 className="panel-value">{metrics ? formatCount(metrics.totals.supportThreads) : "Loading"}</h3>
              <span className="dashboard-subtle">recent threads</span>
            </div>
            {metrics ? <StatusBars items={metrics.supportStatus} /> : null}
          </section>

          <section className="dark-card mini-metrics">
            <div>
              <p className="card-label">Open vetting</p>
              <p className="panel-value">{metrics ? formatCount(metrics.totals.openVetting) : "-"}</p>
            </div>
            <div>
              <p className="card-label">QR users</p>
              <p className="panel-value">{metrics ? formatCount(metrics.totals.qrUsers) : "-"}</p>
            </div>
          </section>
        </article>
      </section>

      <section className="dashboard-lower-grid">
        <article className="dark-card">
          <div className="row-spread">
            <div>
              <p className="card-label">Workload trend</p>
              <h3 className="panel-value">Support and vetting</h3>
            </div>
          </div>
          {metrics ? (
            <LineChart
              labels={metrics.series.labels}
              primary={metrics.series.supportByMonth}
              secondary={metrics.series.vettingByMonth}
              primaryLabel="Support"
              secondaryLabel="Vetting"
            />
          ) : null}
        </article>

        <article className="dark-card">
          <div className="row-spread">
            <div>
              <p className="card-label">Recent Bid Eye projects</p>
              <h3 className="panel-value">{metrics ? formatCount(metrics.recentBids.length) : "-"}</h3>
            </div>
          </div>
          {metrics && metrics.recentBids.length > 0 ? (
            <div className="dashboard-table-wrap">
              <table className="dashboard-table">
                <thead>
                  <tr>
                    <th>Project</th>
                    <th>Homeowner</th>
                    <th>Budget</th>
                    <th>Status</th>
                  </tr>
                </thead>
                <tbody>
                  {metrics.recentBids.map((bid) => (
                    <tr key={bid.id}>
                      <td>{bid.title}</td>
                      <td>{bid.homeowner}</td>
                      <td>{formatPkr(bid.amount)}</td>
                      <td>{bid.status}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          ) : (
            <p className="muted">No recent Bid Eye projects.</p>
          )}
        </article>
      </section>
        </>
      )}
    </div>
  );
}

export default DashboardPage;
