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
                        onClick={(event) => {
                          setActiveIndex(isActive ? null : index);
                          if (!isActive) {
                            event.currentTarget.scrollIntoView({
                              behavior: "smooth",
                              block: "nearest",
                              inline: "center",
                            });
                          }
                        }}
                      >
                        <img
                          src={s.image}
                          alt={s.title}
                          width="961"
                          height="1200"
                          loading="lazy"
                          decoding="async"
                        />
                      </button>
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
