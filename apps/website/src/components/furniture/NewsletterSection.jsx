import { useState } from "react";
import { estimatesAssets as a } from "../../figma/assets";
import { useScrollRevealProgress } from "../../hooks/useScrollRevealProgress";
import { submitNewsletterLead } from "../../lib/leadFormsApi";

/** Green panel scroll-linked: slides in from left (vw). Observer on outer. */
export function NewsletterSection() {
  const [outerRef, progress, slideUnit] = useScrollRevealProgress();
  const [email, setEmail] = useState("");
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [submitMessage, setSubmitMessage] = useState({ type: "", text: "" });
  const tx = -(1 - progress) * 120;
  const motionStyle = {
    transform: `translateX(${tx}${slideUnit}) translateY(${(1 - progress) * 18}px) scale(${0.94 + progress * 0.06}) rotate(${-(1 - progress) * 0.8}deg)`,
    opacity: 0.2 + progress * 0.8,
    filter: `blur(${(1 - progress) * 6}px)`,
  };

  const handleSubmit = async (event) => {
    event.preventDefault();
    const cleanEmail = email.trim();
    if (!cleanEmail) return;

    setIsSubmitting(true);
    setSubmitMessage({ type: "", text: "" });

    try {
      await submitNewsletterLead(cleanEmail);
      setEmail("");
      setSubmitMessage({
        type: "success",
        text: "You are subscribed. Watch your inbox for updates and offers.",
      });
    } catch (error) {
      setSubmitMessage({
        type: "error",
        text:
          error instanceof Error
            ? error.message
            : "We could not complete your subscription right now. Please try again.",
      });
    } finally {
      setIsSubmitting(false);
    }
  };

  return (
    <div ref={outerRef} className="est-furn-news-outer">
      <div className="est-furn-news-outer__shift" style={motionStyle}>
      <section className="est-furn-news" id="newsletter" aria-labelledby="est-furn-news-title">
        <div className="est-furn-news__panel">
          <div className="est-furn-news__bg" aria-hidden />
          <div className="est-furn-news__inner">
            <h2 id="est-furn-news-title" className="est-furn-news__title">
              Join our mailing list
            </h2>
            <p className="est-furn-news__sub">Subscribe today and Get 10% off your first purchase</p>
            <form className="est-furn-news__form" onSubmit={handleSubmit}>
              <label className="visually-hidden" htmlFor="est-news-email">
                Email address
              </label>
              <input
                id="est-news-email"
                type="email"
                className="est-furn-news__input"
                placeholder="Email address"
                autoComplete="email"
                value={email}
                onChange={(event) => setEmail(event.target.value)}
                required
                disabled={isSubmitting}
              />
              <button type="submit" className="est-furn-news__submit" disabled={isSubmitting}>
                {isSubmitting ? "Subscribing..." : "Subscribe"}
              </button>
            </form>
            {submitMessage.text ? (
              <p className={`est-furn-news__status est-furn-news__status--${submitMessage.type}`}>
                {submitMessage.text}
              </p>
            ) : null}
            <div className="est-furn-news__social">
              <a
                href="https://www.facebook.com/getestimates.pk/"
                aria-label="Facebook"
                target="_blank"
                rel="noopener noreferrer"
              >
                <img src={a.newsletterFacebook} alt="" width={14} height={24} />
              </a>
              <a href="https://x.com/getestimates" aria-label="X" target="_blank" rel="noopener noreferrer">
                <img src={a.newsletterTwitter} alt="" width={24} height={24} />
              </a>
              <a
                href="https://www.instagram.com/getestimates.pk/"
                aria-label="Instagram"
                target="_blank"
                rel="noopener noreferrer"
              >
                <img src={a.newsletterInstagram} alt="" width={26} height={24} />
              </a>
            </div>
          </div>
        </div>
      </section>
      </div>
    </div>
  );
}
