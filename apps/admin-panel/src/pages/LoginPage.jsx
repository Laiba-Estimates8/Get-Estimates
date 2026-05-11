import { useState } from "react";
import { adminSignIn } from "../firebase/auth";
import { toFriendlyError } from "../utils/format";

function LoginPage() {
  const [identifier, setIdentifier] = useState("");
  const [password, setPassword] = useState("");
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");

  async function onSubmit(event) {
    event.preventDefault();
    setError("");
    setLoading(true);
    try {
      await adminSignIn(identifier.trim(), password);
    } catch (err) {
      setError(toFriendlyError(err, "Sign in failed. Please try again."));
    } finally {
      setLoading(false);
    }
  }

  return (
    <div className="login-shell">
      <div className="login-shell-bg" aria-hidden="true" />
      <aside className="login-aside">
        <div className="login-aside-inner">
          <h1 className="login-brand">Get Estimates · Admin</h1>
          <p className="login-tag">
            Manage bids, vetting, gallery content, pricing, and support across the homeowner and fabricator
            experience.
          </p>
          <ul className="login-feature-list">
            <li>Curate the inspiration gallery and category modules</li>
            <li>Review fabricator KYC and vetting requests</li>
            <li>Track social cadence and approve monthly reports</li>
          </ul>
        </div>
      </aside>
      <div className="login-form-area">
        <form className="card login-card" onSubmit={onSubmit}>
          <div className="login-card-head">
            <h2 className="login-card-title">Welcome back</h2>
            <p className="muted login-card-sub">Sign in with your admin email and password.</p>
          </div>

          <div className="mt-5 grid gap-3">
            <label className="grid gap-1" htmlFor="identifier">
              <span className="text-sm font-medium text-[var(--admin-text)]">Email</span>
              <input
                id="identifier"
                type="text"
                value={identifier}
                onChange={(event) => setIdentifier(event.target.value)}
                placeholder="you@company.com"
                autoComplete="username"
                required
              />
            </label>

            <label className="grid gap-1" htmlFor="password">
              <span className="text-sm font-medium text-[var(--admin-text)]">Password</span>
              <input
                id="password"
                type="password"
                value={password}
                onChange={(event) => setPassword(event.target.value)}
                autoComplete="current-password"
                required
              />
            </label>

            {error ? <p className="error m-0 text-sm">{error}</p> : null}

            <button className="btn btn-accent w-full" type="submit" disabled={loading}>
              {loading ? "Signing in…" : "Sign In"}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}


export default LoginPage;
