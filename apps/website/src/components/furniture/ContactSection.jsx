import { useCallback, useEffect, useRef, useState } from "react";
import { submitContactLead } from "../../lib/leadFormsApi";
import { trackMetaEvent } from "../../lib/metaTracking";

const FABRICATOR_APPOINTMENT_EVENT = "get-estimates:fabricator-appointment";
const FABRICATOR_APPOINTMENT_MESSAGE =
  "Hi, I am a fabricator and would like to get onboarded with Get Estimates+. Please share the available appointment timings.";
const VISIT_OFFICE_MESSAGE =
  "I would like to visit your office. Please share the available appointment timings.";

function normalizePakistanSubscriberNumber(value) {
  let digits = value.replace(/\D/g, "");
  if (digits.startsWith("0092")) digits = digits.slice(4);
  else if (digits.startsWith("92")) digits = digits.slice(2);
  if (digits.startsWith("0")) digits = digits.slice(1);
  return digits.slice(0, 10);
}

const CONTACT_METHODS = [
  {
    id: "email", 
    icon: "✉️",
    title: "Email us",
    value: "hello@getestimates.pk",
    description: "We'll respond within 24 hours",
    action: "mailto:hello@getestimates.pk"
  },
  {
    id: "chat",
    icon: "💬", 
    title: "Live chat",
    value: "Start conversation",
    description: "Available 9am to 6pm",
    action: "#chat"
  },
  {
    id: "visit",
    icon: "📍",
    title: "Visit office",
    value: "124, Block L, Johar Town, Lahore",
    description: "By appointment only",
    action: "#location"
  }
];

async function sendContactEmail({ contactEmail, formData }) {
  const response = await fetch(`https://formsubmit.co/ajax/${encodeURIComponent(contactEmail)}`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Accept: "application/json",
    },
    body: JSON.stringify({
      _subject: `New contact request from ${formData.name}`,
      _template: "table",
      _captcha: "false",
      fullName: formData.name,
      whatsapp: formData.whatsapp,
      message: formData.message || "No additional details provided.",
    }),
  });

  if (!response.ok) {
    throw new Error(`Email service returned ${response.status}.`);
  }

  const payload = await response.json();
  if (payload.success !== true && payload.success !== "true") {
    throw new Error(payload.message || "Email service could not send your message.");
  }

  return payload;
}

export function ContactSection() {
  const contactEmail = "hello@getestimates.pk";
  const messageFieldRef = useRef(null);
  const [formData, setFormData] = useState({
    name: "",
    whatsapp: "",
    message: ""
  });

  const [hasAgreed, setHasAgreed] = useState(false);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [submitMessage, setSubmitMessage] = useState({ type: "", text: "" });

  const prefillMessageField = useCallback((message) => {
    setFormData(prev => ({
      ...prev,
      message,
    }));
    window.requestAnimationFrame(() => {
      messageFieldRef.current?.scrollIntoView({ behavior: "smooth", block: "center" });
      messageFieldRef.current?.focus();
    });
  }, []);

  useEffect(() => {
    const handleFabricatorAppointment = () => {
      trackMetaEvent("Contact", {
        contact_method: "schedule_appointment",
        contact_label: "Schedule appointment",
      });
      prefillMessageField(FABRICATOR_APPOINTMENT_MESSAGE);
    };

    window.addEventListener(FABRICATOR_APPOINTMENT_EVENT, handleFabricatorAppointment);
    return () => {
      window.removeEventListener(FABRICATOR_APPOINTMENT_EVENT, handleFabricatorAppointment);
    };
  }, [prefillMessageField]);

  const handleInputChange = (e) => {
    const { name, value } = e.target;
    setFormData(prev => ({
      ...prev,
      [name]: name === "whatsapp" ? normalizePakistanSubscriberNumber(value) : value
    }));
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    setIsSubmitting(true);
    setSubmitMessage({ type: "", text: "" });

    try {
      const submissionData = {
        ...formData,
        whatsapp: `+92${formData.whatsapp}`,
      };

      await sendContactEmail({
        contactEmail,
        formData: submissionData,
      });

      try {
        await submitContactLead(submissionData);
      } catch {
        // Keep email delivery as the primary success path.
      }

      setFormData({
        name: "",
        whatsapp: "",
        message: "",
      });
      setHasAgreed(false);
      setSubmitMessage({
        type: "success",
        text: "Your message was sent successfully to hello@getestimates.pk.",
      });
    } catch (error) {
      setSubmitMessage({
        type: "error",
        text:
          error instanceof Error
            ? error.message
            : "We could not send your message right now. Please try again.",
      });
    } finally {
      setIsSubmitting(false);
    }
  };

  const handleVisitOfficeClick = () => {
    trackMetaEvent("Contact", {
      contact_method: "visit",
      contact_label: "Visit office",
    });
    prefillMessageField(VISIT_OFFICE_MESSAGE);
  };

  return (
    <section className="contact-section" id="contact">
      <div className="contact-section__container">
        {/* Header */}
        <div className="contact-section__header">
          <span className="contact-section__kicker">Get in touch</span>
          <h2 className="contact-section__title">
            Ready to plan your home project?
          </h2>
          <p className="contact-section__subtitle">
            Share your project category, measurements, preferred design, and location.
            We will help you prepare the next step toward a clearer estimate.
          </p>
        </div>

        <div className="contact-section__content">
          {/* Contact Methods */}
          <div className="contact-section__methods">
            <h3 className="contact-section__methods-title">Ways to reach us</h3>
            <div className="contact-section__methods-grid">
              {CONTACT_METHODS.map((method) => (
                <a 
                  key={method.id}
                  href={method.action}
                  className="contact-method"
                  onClick={(event) => {
                    if (method.id === "chat") {
                      trackMetaEvent("Contact", {
                        contact_method: method.id,
                        contact_label: method.title,
                      });
                      event.preventDefault();
                      window.dispatchEvent(new Event("gechat:open"));
                      return;
                    }

                    if (method.id === "visit") {
                      event.preventDefault();
                      handleVisitOfficeClick();
                      return;
                    }

                    if (method.id === "phone" || method.id === "email") {
                      trackMetaEvent("Contact", {
                        contact_method: method.id,
                        contact_label: method.title,
                      });
                    }
                  }}
                >
                  <div className="contact-method__icon">
                    {method.icon}
                  </div>
                  <div className="contact-method__content">
                    <h4 className="contact-method__title">{method.title}</h4>
                    <p className="contact-method__value">{method.value}</p>
                    <p className="contact-method__description">{method.description}</p>
                  </div>
                  <div className="contact-method__arrow">
                    <svg width="20" height="20" viewBox="0 0 20 20" fill="none">
                      <path 
                        d="M7.5 15L12.5 10L7.5 5" 
                        stroke="currentColor" 
                        strokeWidth="2" 
                        strokeLinecap="round" 
                        strokeLinejoin="round"
                      />
                    </svg>
                  </div>
                </a>
              ))}
            </div>
          </div>

          {/* Contact Form */}
          <div className="contact-section__form">
            <form className="contact-form" onSubmit={handleSubmit}>
              <div className="contact-form__header">
                <h3 className="contact-form__title">Send us a message</h3>
                <p className="contact-form__subtitle">
                  Fill out the form below and we'll get back to you within 24 hours.
                </p>
              </div>

              <div className="contact-form__grid">
                {/* Name */}
                <div className="form-field">
                  <label className="form-field__label" htmlFor="name">
                    Full name *
                  </label>
                  <input
                    type="text"
                    id="name"
                    name="name"
                    value={formData.name}
                    onChange={handleInputChange}
                    className="form-field__input"
                    placeholder="Enter your full name"
                    required
                  />
                </div>

                {/* WhatsApp */}
                <div className="form-field">
                  <label className="form-field__label" htmlFor="whatsapp">
                    WhatsApp number *
                  </label>
                  <div className="form-field__phone">
                    <span className="form-field__phone-prefix" aria-hidden="true">+92</span>
                    <input
                      type="text"
                      id="whatsapp"
                      name="whatsapp"
                      value={formData.whatsapp}
                      onChange={handleInputChange}
                      className="form-field__phone-input"
                      placeholder="3001234567"
                      inputMode="numeric"
                      pattern="[0-9]{10}"
                      maxLength={10}
                      autoComplete="tel-national"
                      aria-label="WhatsApp number after plus ninety-two"
                      required
                    />
                  </div>
                </div>

                {/* Message */}
                <div className="form-field form-field--full">
                  <label className="form-field__label" htmlFor="message">
                    Tell us about your project
                  </label>
                  <textarea
                    id="message"
                    name="message"
                    ref={messageFieldRef}
                    value={formData.message}
                    onChange={handleInputChange}
                    className="form-field__textarea"
                    placeholder="Describe your vision, style preferences, specific requirements, or any questions you have..."
                    rows="4"
                  />
                </div>
              </div>

              {/* Submit Button */}
              <div className="contact-form__footer">
                <label className="contact-form__consent" htmlFor="privacyConsent">
                  <input
                    type="checkbox"
                    id="privacyConsent"
                    className="contact-form__consent-input"
                    checked={hasAgreed}
                    onChange={(e) => setHasAgreed(e.target.checked)}
                    required
                    disabled={isSubmitting}
                  />
                  <span className="contact-form__consent-box" aria-hidden="true" />
                  <span className="contact-form__consent-text">
                    I agree to the{" "}
                    <a href="/privacy-policy" className="contact-form__consent-link">
                      Privacy Policy
                    </a>{" "}
                    before submitting this form.
                  </span>
                </label>
                <button
                  type="submit"
                  className={`contact-form__submit ${isSubmitting ? 'contact-form__submit--loading' : ''}`}
                  disabled={isSubmitting || !hasAgreed}
                >
                  {isSubmitting ? (
                    <>
                      <div className="contact-form__spinner" />
                      Sending message...
                    </>
                  ) : (
                    <>
                      Send message
                      <svg width="20" height="20" viewBox="0 0 20 20" fill="none">
                        <path 
                          d="M18 2L9 11M18 2L12 18L9 11M18 2L2 8L9 11" 
                          stroke="currentColor" 
                          strokeWidth="2" 
                          strokeLinecap="round" 
                          strokeLinejoin="round"
                        />
                      </svg>
                    </>
                  )}
                </button>
                <p className="contact-form__privacy">
                  We only use your details to respond to your request.
                </p>
                {submitMessage.text ? (
                  <p className={`contact-form__status contact-form__status--${submitMessage.type}`}>
                    {submitMessage.text}
                  </p>
                ) : null}
              </div>
            </form>
          </div>
        </div>
      </div>
    </section>
  );
}
