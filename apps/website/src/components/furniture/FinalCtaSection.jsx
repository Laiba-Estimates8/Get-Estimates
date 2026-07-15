const FABRICATOR_APPOINTMENT_EVENT = "get-estimates:fabricator-appointment";

export function FinalCtaSection() {
  const handleScheduleAppointmentClick = (event) => {
    event.preventDefault();
    window.dispatchEvent(new Event(FABRICATOR_APPOINTMENT_EVENT));
  };

  return (
    <section className="est-final" id="get-started">
      <div className="est-final__inner">
        <div className="est-final__icon" aria-hidden="true">
          <img src="/section-icons/get-estimates-plus.png" alt="" />
        </div>

        <h2 className="est-final__title">
          Get Estimates+ will not leave fabricators behind
        </h2>

        <p className="est-final__sub">
          Register your fabrication business, receive project opportunities, and stay connected
          with homeowners who are ready to move from design inspiration to real work.
        </p>

        <div className="est-final__cta-row">
          <a href="#hero" className="est-final__btn est-final__btn--solid">
            Download app
          </a>
          <a
            href="#contact"
            className="est-final__btn est-final__btn--ghost"
            onClick={handleScheduleAppointmentClick}
          >
            Schedule appointment
          </a>
        </div>
      </div>
    </section>
  );
}
