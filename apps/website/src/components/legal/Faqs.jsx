import { HOME_FAQS } from "../../data/homeFaqs";

export function Faqs() {
  return (
    <div className="legal-page">
      <div className="legal-page__container">
        <div className="legal-page__header">
          <h1 className="legal-page__title">Frequently Asked Questions</h1>
          <p className="legal-page__subtitle">Helpful answers about estimates, pricing, inspiration-only categories, and vendor hiring.</p>
        </div>

        <div className="legal-page__content">
          {HOME_FAQS.map((item, index) => (
            <section key={item.question} className="legal-section">
              <h2 className="legal-section__title">{index + 1}. {item.question}</h2>
              <p style={{ whiteSpace: "pre-line" }}>{item.answer}</p>
            </section>
          ))}
        </div>
      </div>
    </div>
  );
}
