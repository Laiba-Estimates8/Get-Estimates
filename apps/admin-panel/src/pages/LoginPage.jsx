import { useState } from "react";
import { adminSignIn } from "../firebase/auth";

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
      setError(err instanceof Error ? err.message : "Login failed");
    } finally {
      setLoading(false);
    }
  }

  return (
    <div className="login-shell">
      <aside className="login-brand">
        <h1>Get Estimates — Admin</h1>
        <p>
          Sign in to manage bids, vetting, gallery content, pricing, and support threads for the
          homeowner and fabricator apps.
        </p>
      </aside>
      <div className="login-panel">
        <form className="card form login-form-card" onSubmit={onSubmit}>
          <h2>Sign in</h2>
          <p className="muted">Use your Firebase admin email and password.</p>

          <label htmlFor="identifier">User or Email</label>
          <input
            id="identifier"
            type="text"
            value={identifier}
            onChange={(event) => setIdentifier(event.target.value)}
            placeholder="you@company.com"
            autoComplete="username"
            required
          />

          <label htmlFor="password">Password</label>
          <input
            id="password"
            type="password"
            value={password}
            onChange={(event) => setPassword(event.target.value)}
            autoComplete="current-password"
            required
          />

          {error ? <p className="error">{error}</p> : null}

          <button className="btn btn-accent" type="submit" disabled={loading}>
            {loading ? "Signing in..." : "Sign In"}
          </button>
        </form>
      </div>
    </div>
  );
}

export default LoginPage;
