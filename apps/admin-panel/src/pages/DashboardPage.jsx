import { useEffect, useState } from "react";
import { useOutletContext } from "react-router-dom";
import { getLatestBids, getSupportThreads } from "../firebase/services";

const statCards = [
  { title: "Pageviews", value: "50.8K", delta: "28.4%", deltaType: "up" },
  { title: "Monthly users", value: "23.6K", delta: "12.6%", deltaType: "down" },
  { title: "New sign ups", value: "756", delta: "3.1%", deltaType: "up" },
  { title: "Subscriptions", value: "2.3K", delta: "11.3%", deltaType: "up" },
];

function firstNameFromEmail(email) {
  if (!email || typeof email !== "string") return "there";
  const local = email.split("@")[0] ?? "there";
  const word = local.replace(/[._-]/g, " ").trim().split(/\s+/)[0] ?? "there";
  return word.charAt(0).toUpperCase() + word.slice(1).toLowerCase();
}

function DashboardPage() {
  const { user } = useOutletContext() ?? {};
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [metrics, setMetrics] = useState({ bids: 0, threads: 0 });

  useEffect(() => {
    async function load() {
      try {
        setLoading(true);
        setError("");
        const [bids, threads] = await Promise.all([
          getLatestBids(20),
          getSupportThreads(20),
        ]);
        setMetrics({ bids: bids.length, threads: threads.length });
      } catch (err) {
        setError(err instanceof Error ? err.message : "Failed to load dashboard");
      } finally {
        setLoading(false);
      }
    }

    load();
  }, []);

  return (
    <div className="dashboard">
      <header className="hero">
        <div>
          <h2>Welcome back, {firstNameFromEmail(user?.email)}</h2>
          <p className="muted">
            Overview of estimates activity, bids, and customer support — alongside traffic-style
            benchmarks for growth.
          </p>
        </div>
        <div className="hero-actions">
          <button className="btn btn-ghost" type="button">
            Export data
          </button>
          <button className="btn btn-accent" type="button">
            Create report
          </button>
        </div>
      </header>

      <section className="kpi-grid">
        {statCards.map((card) => (
          <article className="dark-card kpi-card" key={card.title}>
            <p className="card-label">{card.title}</p>
            <div className="row-spread">
              <p className="kpi-value">{card.value}</p>
              <span className={card.deltaType === "up" ? "pill up" : "pill down"}>
                {card.delta}
              </span>
            </div>
          </article>
        ))}
      </section>

      <section className="insights-grid">
        <article className="dark-card trend-card">
          <div className="row-spread baseline">
            <div>
              <p className="card-label">Total revenue</p>
              <div className="row-inline">
                <h3 className="panel-value">$240.8K</h3>
                <span className="pill up">24.6%</span>
              </div>
            </div>
            <div className="legend">
              <span className="dot dot-a" />
              Revenue
              <span className="dot dot-b" />
              Expenses
            </div>
          </div>
          <svg className="chart chart-main" viewBox="0 0 760 320" preserveAspectRatio="none">
            <defs>
              <linearGradient id="fillPurple" x1="0" x2="0" y1="0" y2="1">
                <stop offset="0%" stopColor="#7f3df0" stopOpacity="0.25" />
                <stop offset="100%" stopColor="#7f3df0" stopOpacity="0" />
              </linearGradient>
              <linearGradient id="fillCyan" x1="0" x2="0" y1="0" y2="1">
                <stop offset="0%" stopColor="#00c2ff" stopOpacity="0.2" />
                <stop offset="100%" stopColor="#00c2ff" stopOpacity="0" />
              </linearGradient>
            </defs>
            <path d="M0 300 C120 280,180 190,260 170 C330 150,410 210,500 140 C560 95,640 70,760 60 L760 320 L0 320 Z" fill="url(#fillPurple)" />
            <path d="M0 260 C120 180,180 295,260 240 C340 190,410 280,500 170 C575 70,640 230,760 190 L760 320 L0 320 Z" fill="url(#fillCyan)" />
            <path d="M0 300 C120 280,180 190,260 170 C330 150,410 210,500 140 C560 95,640 70,760 60" stroke="#c03cff" strokeWidth="3" fill="none" />
            <path d="M0 260 C120 180,180 295,260 240 C340 190,410 280,500 170 C575 70,640 230,760 190" stroke="#00b8ff" strokeWidth="3" fill="none" />
          </svg>
        </article>

        <article className="side-stack">
          <section className="dark-card">
            <p className="card-label">Total profit</p>
            <div className="row-inline">
              <h3 className="panel-value">$144.6K</h3>
              <span className="pill up">28.5%</span>
            </div>
            <svg className="chart" viewBox="0 0 320 90" preserveAspectRatio="none">
              <rect x="10" y="24" width="8" height="46" fill="#b238ff" />
              <rect x="26" y="14" width="8" height="56" fill="#00bbff" />
              <rect x="42" y="22" width="8" height="48" fill="#b238ff" />
              <rect x="58" y="30" width="8" height="40" fill="#00bbff" />
              <rect x="74" y="12" width="8" height="58" fill="#b238ff" />
              <rect x="90" y="18" width="8" height="52" fill="#00bbff" />
              <rect x="106" y="10" width="8" height="60" fill="#b238ff" />
              <rect x="122" y="22" width="8" height="48" fill="#00bbff" />
              <rect x="138" y="8" width="8" height="62" fill="#b238ff" />
              <rect x="154" y="26" width="8" height="44" fill="#00bbff" />
              <rect x="170" y="16" width="8" height="54" fill="#b238ff" />
              <rect x="186" y="32" width="8" height="38" fill="#00bbff" />
              <rect x="202" y="20" width="8" height="50" fill="#b238ff" />
              <rect x="218" y="27" width="8" height="43" fill="#00bbff" />
              <rect x="234" y="15" width="8" height="55" fill="#b238ff" />
              <rect x="250" y="25" width="8" height="45" fill="#00bbff" />
              <rect x="266" y="19" width="8" height="51" fill="#b238ff" />
              <rect x="282" y="11" width="8" height="59" fill="#00bbff" />
            </svg>
            <p className="link">View report</p>
          </section>

          <section className="dark-card">
            <p className="card-label">Total sessions</p>
            <div className="row-inline">
              <h3 className="panel-value">400</h3>
              <span className="pill up">16.8%</span>
            </div>
            <svg className="chart" viewBox="0 0 320 90" preserveAspectRatio="none">
              <path d="M0 82 L20 76 L40 58 L60 70 L80 48 L100 64 L120 68 L140 72 L160 60 L180 34 L200 66 L220 67 L240 67 L260 54 L280 72 L300 80" stroke="#b238ff" strokeWidth="3" fill="none" />
            </svg>
            <p className="link">View report</p>
          </section>

          <section className="dark-card mini-metrics">
            <div>
              <p className="card-label">Recent bids</p>
              <p className="panel-value">{loading ? "-" : metrics.bids}</p>
            </div>
            <div>
              <p className="card-label">Open support threads</p>
              <p className="panel-value">{loading ? "-" : metrics.threads}</p>
            </div>
          </section>
        </article>
      </section>

      {error ? <p className="error">{error}</p> : null}
    </div>
  );
}

export default DashboardPage;
