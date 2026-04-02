import { useMemo, useState } from "react";
import { submitSupportRequest } from "../firebase/services";

function safeIdFromEmail(email) {
  const cleaned = String(email || "")
    .trim()
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .slice(0, 40);
  return cleaned ? `website:${cleaned}` : `website:anonymous`;
}

export function ContactPage() {
  const [name, setName] = useState("");
  const [email, setEmail] = useState("");
  const [message, setMessage] = useState("");

  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState("");
  const [success, setSuccess] = useState("");

  const canSubmit = useMemo(() => {
    return message.trim().length >= 10 && !submitting;
  }, [message, submitting]);

  async function onSubmit(e) {
    e.preventDefault();
    setError("");
    setSuccess("");

    try {
      setSubmitting(true);
      await submitSupportRequest({
        userId: safeIdFromEmail(email),
        title: name ? `Website: ${name}` : "Website contact request",
        message: `${message}\n\n---\nname: ${name || "-"}\nemail: ${email || "-"}`,
        participants: [],
      });
      setSuccess("Thanks — your message was sent. We’ll get back to you soon.");
      setMessage("");
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to send message");
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <section className="max-w-[800px] mx-auto bg-white border border-[var(--border)] rounded-2xl p-6 sm:p-8 shadow-[0_2px_12px_rgba(0,0,0,0.04)]">
      <h2 className="text-2xl font-bold text-[var(--neutral-4)] m-0">Contact</h2>
      <p className="text-[var(--neutral-3)] mt-2 mb-6">
        Send a message and we’ll route it into your Firestore support workflow.
      </p>

      <form onSubmit={onSubmit} className="space-y-4">
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
          <input
            className="w-full h-11 px-4 rounded-xl border border-[var(--border)] outline-none focus:ring-2 focus:ring-[var(--brand)]/30 focus:border-[var(--brand)]"
            value={name}
            onChange={(e) => setName(e.target.value)}
            placeholder="Name (optional)"
            autoComplete="name"
          />
          <input
            className="w-full h-11 px-4 rounded-xl border border-[var(--border)] outline-none focus:ring-2 focus:ring-[var(--brand)]/30 focus:border-[var(--brand)]"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            placeholder="Email (optional)"
            autoComplete="email"
            inputMode="email"
          />
        </div>

        <textarea
          className="w-full min-h-[140px] px-4 py-3 rounded-xl border border-[var(--border)] outline-none resize-y focus:ring-2 focus:ring-[var(--brand)]/30 focus:border-[var(--brand)]"
          value={message}
          onChange={(e) => setMessage(e.target.value)}
          placeholder="Tell us what you need (min 10 characters)…"
          required
        />

        {error && (
          <div className="rounded-xl border border-red-200 bg-red-50 text-red-700 px-4 py-3 text-sm">
            {error}
          </div>
        )}
        {success && (
          <div className="rounded-xl border border-emerald-200 bg-emerald-50 text-emerald-800 px-4 py-3 text-sm">
            {success}
          </div>
        )}

        <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
          <span className="text-sm text-[var(--neutral-2)]">
            Writes to: <strong>support_threads</strong>
          </span>
          <button
            className="inline-flex items-center justify-center bg-[var(--brand)] text-white font-bold rounded-full h-11 px-6 disabled:opacity-50 disabled:cursor-not-allowed hover:bg-[var(--brand-hover)] transition-colors"
            disabled={!canSubmit}
            type="submit"
          >
            {submitting ? "Sending…" : "Send message"}
          </button>
        </div>
      </form>
    </section>
  );
}

