import { useState } from "react";
import { STAFF_PICK } from "../../data/furnitureDemo";

export function StaffPickSection() {
  const [activeIndex, setActiveIndex] = useState(null);

  return (
    <div className="est-furn-staff-outer">
      <section className="est-furn-staff" id="staff-pick" aria-labelledby="est-furn-staff-title">
        <div className="est-furn-staff__panel">
          <div className="est-furn-staff__rail">
            <h2 id="est-furn-staff-title" className="est-furn-staff__heading">
              Most Pick
            </h2>
            <div className="est-furn-staff__cards-wrap">
              <div className="est-furn-staff__cards">
                {STAFF_PICK.map((s, index) => {
                  const isActive = activeIndex === index;
                  const hasActiveCard = activeIndex !== null;

                  return (
                    <article
                      key={s.title}
                      className={`est-furn-staff-card${isActive ? " is-expanded" : ""}${
                        hasActiveCard && !isActive ? " is-collapsed" : ""
                      }`}
                    >
                      <button
                        type="button"
                        className="est-furn-staff-card__img"
                        aria-expanded={isActive}
                        aria-label={`${isActive ? "Collapse" : "Expand"} ${s.title}`}
                        onClick={() => setActiveIndex(isActive ? null : index)}
                        style={{
                          backgroundImage: `linear-gradient(180deg, rgba(15,17,16,.06) 0%, rgba(15,17,16,.76) 100%), url(${s.image})`,
                        }}
                      />
                    </article>
                  );
                })}
              </div>
            </div>
          </div>
        </div>
      </section>
    </div>
  );
}
