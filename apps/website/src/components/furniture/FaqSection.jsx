import { useState } from "react";
import { HOME_FAQS } from "../../data/homeFaqs";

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
