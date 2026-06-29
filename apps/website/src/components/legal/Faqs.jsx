export function Faqs() {
  return (
    <div className="legal-page">
      <div className="legal-page__container">
        <div className="legal-page__header">
          <h1 className="legal-page__title">Frequently Asked Questions</h1>
          <p className="legal-page__subtitle">Helpful answers about estimates, orders, delivery, and support.</p>
        </div>

        <div className="legal-page__content">
          <section className="legal-section">
            <h2 className="legal-section__title">1. What is Get Estimates?</h2>
            <p>
              Get Estimates is a home and interior platform that helps you explore inspiration, compare product
              categories, request design guidance, and get clearer pricing for your furnishing and renovation needs.
            </p>
          </section>

          <section className="legal-section">
            <h2 className="legal-section__title">2. How do I request an estimate?</h2>
            <p>
              You can request an estimate by filling out the contact form on the website with your project type,
              budget, timeline, and message. Our team reviews the details and responds with the next steps.
            </p>
          </section>

          <section className="legal-section">
            <h2 className="legal-section__title">3. Which categories can I explore?</h2>
            <p>We currently showcase categories such as:</p>
            <ul className="legal-list">
              <li>Doors and gates</li>
              <li>Windows</li>
              <li>Railings and grills</li>
              <li>Wardrobes and panels</li>
              <li>Space design</li>
              <li>Ceilings</li>
              <li>Architecture</li>
              <li>Furnishing</li>
              <li>Marble and tiles</li>
            </ul>
          </section>

          <section className="legal-section">
            <h2 className="legal-section__title">4. Do you offer design help?</h2>
            <p>
              Yes. We support homeowners and project planners with inspiration, category discovery, layout direction,
              and estimate planning so decisions are easier and more informed.
            </p>
          </section>

          <section className="legal-section">
            <h2 className="legal-section__title">5. How long does it take to receive a response?</h2>
            <p>
              Most general website inquiries are answered within 24 hours. Larger or more detailed projects may take
              longer if they need internal review.
            </p>
          </section>

          <section className="legal-section">
            <h2 className="legal-section__title">6. Can I use the inspiration gallery before contacting support?</h2>
            <p>
              Yes. The inspiration gallery is available to help you browse styles, compare ideas, and narrow your
              preferences before you submit a request.
            </p>
          </section>

          <section className="legal-section">
            <h2 className="legal-section__title">7. Do I need an account to use the website?</h2>
            <p>
              No. You can browse the public parts of the website without an account. Some QR-based flows and user
              tracking features may require login or signup.
            </p>
          </section>

          <section className="legal-section">
            <h2 className="legal-section__title">8. How do the QR login and signup pages work?</h2>
            <p>
              The QR portal provides dedicated mobile entry points for login and signup. When a user scans a code and
              completes the flow, the action can be tracked through the admin-side record system.
            </p>
          </section>

          <section className="legal-section">
            <h2 className="legal-section__title">9. Do you provide delivery and installation support?</h2>
            <p>
              Delivery and installation support depends on the project and the selected products or service partners.
              The team will confirm availability during the estimate or order process.
            </p>
          </section>

          <section className="legal-section">
            <h2 className="legal-section__title">10. How can I contact Get Estimates?</h2>
            <div className="legal-contact">
              <p><strong>Get Estimates</strong></p>
              <p>Email: <a href="mailto:hello@getestimates.com">hello@getestimates.com</a></p>
              <p>Website support: use the contact form or live chat on the site</p>
              <p>Social: Facebook, Instagram, X, TikTok, YouTube, and LinkedIn</p>
            </div>
          </section>
        </div>
      </div>
    </div>
  );
}
