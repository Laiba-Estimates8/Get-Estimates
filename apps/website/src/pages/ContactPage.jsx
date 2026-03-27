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
    <section className="card">
      <h2 className="sectionTitle" style={{ marginTop: 0 }}>
        Contact
      </h2>
      <p className="sub" style={{ marginTop: 0 }}>
        Send a message and we’ll route it into your Firestore support workflow.
      </p>

      <form className="form" onSubmit={onSubmit}>
        <div className="row">
          <input
            className="input"
            value={name}
            onChange={(e) => setName(e.target.value)}
            placeholder="Name (optional)"
            autoComplete="name"
          />
          <input
            className="input"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            placeholder="Email (optional)"
            autoComplete="email"
            inputMode="email"
          />
        </div>

        <textarea
          className="textarea"
          value={message}
          onChange={(e) => setMessage(e.target.value)}
          placeholder="Tell us what you need (min 10 characters)…"
          required
        />

        {error && <div className="error">{error}</div>}
        {success && <div className="success">{success}</div>}

        <div className="row" style={{ justifyContent: "space-between" }}>
          <span className="muted">
            Writes to: <strong>support_threads</strong>
          </span>
          <button className="btn btnPrimary" disabled={!canSubmit} type="submit">
            {submitting ? "Sending…" : "Send message"}
          </button>
        </div>
      </form>
    </section>
  );
}

