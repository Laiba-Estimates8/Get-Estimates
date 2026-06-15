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
                    <div
                      className="est-furn-staff-card__img"
                      style={{
                        backgroundImage: `linear-gradient(180deg, rgba(15,17,16,.06) 0%, rgba(15,17,16,.76) 100%), url(${s.image})`,
                      }}
                    >
                      <h3 className="est-furn-staff-card__title">{s.title}</h3>
                    </div>
                  </article>
                ))}
              </div>
            </div>
          </div>
        </div>
      </section>
    </div>
  );
}
