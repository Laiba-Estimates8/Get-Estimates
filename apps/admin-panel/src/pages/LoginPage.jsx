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
    <div className="min-h-screen bg-[var(--admin-bg-deep)] md:grid md:grid-cols-2">
      <aside className="hidden border-r border-[var(--admin-border)] bg-white/80 p-10 md:block">
        <h1 className="m-0 text-2xl font-semibold text-[var(--admin-text)]">Get Estimates — Admin</h1>
        <p className="mt-3 text-sm leading-relaxed text-[var(--admin-text-muted)]">
          Sign in to manage bids, vetting, gallery content, pricing, and support threads for the homeowner and
          fabricator apps.
        </p>
      </aside>
      <div className="flex items-center justify-center p-6">
        <form className="card w-full max-w-md" onSubmit={onSubmit}>
          <h2 className="m-0 text-xl font-semibold text-[var(--admin-text)]">Sign in</h2>
          <p className="muted mt-1">Use your Firebase admin email and password.</p>

          <div className="mt-5 grid gap-3">
            <label className="grid gap-1" htmlFor="identifier">
              <span className="text-sm font-medium text-[var(--admin-text)]">User or Email</span>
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
              {loading ? "Signing in..." : "Sign In"}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}

export default LoginPage;
