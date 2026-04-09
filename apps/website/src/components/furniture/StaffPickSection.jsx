import { estimatesAssets as a } from "../../figma/assets";
import { STAFF_PICK } from "../../data/furnitureDemo";

export function StaffPickSection() {
  return (
    <div className="est-furn-staff-outer">
      <section className="est-furn-staff" id="staff-pick" aria-labelledby="est-furn-staff-title">
        <div className="est-furn-staff__panel">
          <div className="est-furn-staff__rail">
            <h2 id="est-furn-staff-title" className="est-furn-staff__heading">
              Staff pick
            </h2>
            <div className="est-furn-staff__cards-wrap">
              <div className="est-furn-staff__cards">
                {STAFF_PICK.map((s) => (
                  <article key={s.title} className="est-furn-staff-card">
                    <div className="est-furn-staff-card__img">
                      <h3 className="est-furn-staff-card__title">{s.title}</h3>
                    </div>
                  </article>
                ))}
              </div>
            </div>
            <button type="button" className="est-furn-staff__chev" aria-label="Next">
              <img src={a.staffChevron} alt="" width={40} height={40} className="est-furn-staff__chev-icon" />
            </button>
          </div>
        </div>
      </section>
    </div>
  );
}
