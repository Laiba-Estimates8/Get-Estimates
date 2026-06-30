import { useState } from "react";

export const HOME_FAQS = [
  {
    question: "How do I get an estimate?",
    answer:
      "Share your room type, measurements, preferred style, budget, and timeline through the contact form. The team reviews your details and follows up with the next step.",
  },
  {
    question: "Is the inspiration gallery live?",
    answer:
      "Yes. The gallery pulls current published media from the backend, including gallery and product images, then falls back to curated examples if the live feed is unavailable.",
  },
  {
    question: "Can I request help for a custom design?",
    answer:
      "Yes. You can ask for support with rooms, wardrobes, panels, ceilings, doors, windows, grills, and broader space planning.",
  },
  {
    question: "Do you provide delivery or installation?",
    answer:
      "Delivery, assembly, and installation depend on the selected product and project location. Availability is confirmed during the estimate or order process.",
  },
  {
    question: "How quickly will someone respond?",
    answer:
      "Most website inquiries are reviewed within 24 hours. Larger projects may take longer if the team needs to verify scope, media, or pricing.",
  },
  {
    question: "Do I need an account to browse?",
    answer:
      "No. You can browse the homepage, live inspiration gallery, blog, and FAQs without signing in.",
  },
];

export function FaqSection() {
  const [openIndex, setOpenIndex] = useState(null);

  return (
    <section className="est-faq" id="faqs" aria-labelledby="est-faq-title">
      <div className="est-faq__head">
        <span className="est-faq__kicker">FAQs</span>
        <h2 id="est-faq-title" className="est-faq__title">
          Questions before you start
        </h2>
        <p className="est-faq__sub">
          Clear answers about live inspiration, estimates, project support, and delivery.
        </p>
      </div>

      <div className="est-faq__grid">
        {HOME_FAQS.map((item, index) => {
          const isOpen = openIndex === index;

          return (
          <div key={item.question} className={`est-faq__item${isOpen ? " est-faq__item--open" : ""}`}>
            <button
              type="button"
              className="est-faq__question"
              aria-expanded={isOpen}
              aria-controls={`est-faq-answer-${index}`}
              onClick={() => setOpenIndex(isOpen ? null : index)}
            >
              <span>{item.question}</span>
              <span className="est-faq__icon" aria-hidden="true">+</span>
            </button>
            <div
              id={`est-faq-answer-${index}`}
              className="est-faq__answer-wrap"
              hidden={!isOpen}
            >
              <p className="est-faq__answer">{item.answer}</p>
            </div>
          </div>
          );
        })}
      </div>

      <a href="/faqs" className="est-faq__all">
        View all FAQs <span aria-hidden="true">-&gt;</span>
      </a>
    </section>
  );
}
