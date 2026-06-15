export function FinalCtaSection() {
  return (
    <section className="est-final" id="get-started">
      <div className="est-final__inner">
        <div className="est-final__icon" aria-hidden="true">🏡</div>

        <h2 className="est-final__title">
          Start designing your dream home today
        </h2>

        <p className="est-final__sub">
            Join thousands of homeowners who've created beautiful spaces with Get Estimates. 
            Browse our collections, get instant pricing, and bring your vision to life.
          </p>

        <div className="est-final__cta-row">
          <a href="#popular" className="est-final__btn est-final__btn--solid">
            Browse Furniture
          </a>
          <a href="#contact" className="est-final__btn est-final__btn--ghost">
            Schedule Consultation
          </a>
        </div>
      </div>
    </section>
  );
}
