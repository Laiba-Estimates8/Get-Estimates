import "./QrPortalPage.css";

const LOGIN_QR_SRC =
  "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAewAAAHsAQAAAAA4UaPNAAADmUlEQVR4nO2dQW7jMAxFKaJ75wa9/7HmBvYJOCAl0bLb1VeA1tV/KKaK64c0MsPStOIpJhMcOmOLUIdRXHWowyiuOtRhFFcd6jCKqw51GMVVhzqM4qpDHUZx1aEuJXlJeYkcRQ5/JOIP/auOh90CTh2M4qpDHeajfd/2+r2I2FFyY9l2OYqJ2JfdAs48jOKqQ/0NU1cye28mm5VP82j/F9Fd0378dEjywpmfQGdkoT6f5wc81cfAjleOc3BFZQqljqKwGVC/sll5ie2R8GuSj8wv36AyhVJHUdiU1fWPHJ0xHQV8VPIv37hZK/KjmLe/89qV+tJTd7R+TOZ5r2c+feDjWt7fdvs9vzyIomKF+rPzvI3b4oy1bvT0Hl+twn/zsyt1FIXNgLq0xF778FG6ez1fI9/M9tg+JPnC/rwwbB46deIhHVHdHvaBbG1j/tT2YVzZedxhFFcd6jgW1Aj3we1dUDs2Pf5ztwZjHkcnXKE+gyU9mZ8/6uHdGpXbua/UMWMeRydcoT4/86VfgS2fkcl7Vq9rb/KN0Ar+XJzAA4ejE65Qn8F6kh8rnJb2I5n7Tn1Q3w7Dnwadem6hDqO4urouZ61SL7zW8K7B398IGe2XE1tjzC8bNvoXYl6GhD9m+GzgfCnpHeb5RcNGn6zL912aXtLcupfZw7FmPfq1K/Ulp07OmL/VMBn2rUXTd2Zt8xeOuy6sf+TI2tKyiHxfgfAy/4pVB8drXFps8fAdz67UURQ2ZXVdMs+3wZD2z4JnqHAuO++Pfu1Kfcmpkxq8dXA7Y80rs9nMadt5TernD5xSn435bbgOm+3KoWl5uSzLXqXDqHt2nk8uod7blZcVaOzbNBjzj5+6ErTwjtUF7ROCfeArivvJa+FaYvktBw5CF9alpffsUg4nredKg2Hh2VjkGM9hFw0b/Uu1jeX57G398FDns55//nHXhXXJOG9cOzbZrrn0bZjnf/7AKfXZqduGJF97lUcxs1sln23MwnpeGHWPn7rSb1DmtzvIG1f289k6aIvnz3vd/JZfHkIxrUP98WsPvixCaHezKXkTy2336I9/re3L4w6juOpQf/fUHf02lbfrs/WOT2f9z5mHUVx1qL/1PmbS7k7ZMnxdVFaXmd11xZ/ZoQ6juLq6Lt/0bcYPSd3u/jF+itDYn182bPTJeuH/obbkcVfqKAqbAXUYxVWHOoziqkMdRnHVoQ6juOpQh1FclcX1/yEs8+QoioP1AAAAAElFTkSuQmCC";

const SIGNUP_QR_SRC =
  "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAewAAAHsAQAAAAA4UaPNAAADpUlEQVR4nO2dXW7jMAyEKaLv9g32/sfqDewTcEFSkpW0+5BxFoit+WC0jq2Bf8Ko1IhOi8kJdj2jFqEcRnGpQzmM4lKHchjFpQ7lMIpLHcphFJc6lMMoLnUoh1FcOrtcLDheL+ZLbPefW2xpLcdmznbpa1fKp751S8TwY5ybWVnFvssR+UOzDzp5EEWFCeWXv3WllLLWddv8peylhvdiste9YzP5mJOHUEzWoPw+t66svmQn76H+x0rxrt57+/9/9FfQl1pTPqByCr2bfC/2XXwl85m9ZJI/dO8ffPIvoK80pvw2t+6rr/2cnDKR4lnNanux35vpuaMr5SgKK2V2ufzu2/xrGZo59G0mDRu9QT9vT5ujY7fdh7G+dy/Z1dutrl0pn/nWlfRk1rBr+pbFfOgauX2OZJPeXj7j5FEUVgaUXzu3cbZYT3Mm/fmw5ZN82RtYwtwGR09ohfLzuU1ZtpI/nwatsZJdv+8KhgxHzxxbKMfRE1qZWy61x7ah5CCGq89zsq3/740d9vOTho3eQF4iS/fp127CN1u+ruTHYY98Pga2bzw6isLKgHKZ3atcWu89UIexPZ/PpcN+ftKw0RvIrQ1Os96gLnJsyT8B5Y8Hf/d25DNOHkVhZUD5tf15yYHqMN/qxQbL5hZ97OpR/jAzJXzfYRSXOpS/J7exzGHaeLY3yL19OdKbjXceRnGpQzmO1eg9auYPi2ZYOWx5+vMVRt3lcxsZrHiP/qw6yC35cYj1qElY33R0pRxFYaXMLpfBhKm2zEM5WSY8fTaqTcUacxu59PuuE8ule5JHeGdW0x8GTK9yCH7OSV3/fdeJ5V/1d/ozadR092bZumkTpZWrDRnO9a9dKZ+99kAeB6p96DomNn17Qt9m0rDRm4xhgzo+XazWlbWNNrr0h5N56WtXyqeuq5SatIzFk2ON5TEnNc5byaWvXSmf3bexp5pJeSjCabX0h41vzG2mDRu92/Ow8lBC/DwP2x1LY8xPGzZ6B/nSOvmxoji+38O/66bPw7bPQuGzgfIZbxyITiyXns88F9X0VGcoxekS4TMjcun3XSkfyee+s4evnfx3PCrSPhf5tWYBbx2M4lKH8rd5lc6+plc5Fg0f6/RtKoy6a3uV8iPC6xfadKMyfHt+v82AyimU8g/ybZZWJN+mZfuuNC2ZzwcM2oveusL/oYaisDKgHEZxqUM5jOJSh3IYxaUO5TCKSx3KYRSXOpTDKC51KIc5eev+ApK7sdbMLH+FAAAAAElFTkSuQmCC";

const portalCards = [
  {
    key: "login",
    badge: "Login",
    title: "Scan To Log In",
    description:
      "Open the GetEstimates login journey instantly on mobile. Scan this QR to continue with your authenticated access flow.",
    qrSrc: LOGIN_QR_SRC,
    link: "https://get-estimates-website.web.app/login",
  },
  {
    key: "signup",
    badge: "Signup",
    title: "Scan To Sign Up",
    description:
      "New users can jump straight into account creation. Scan this QR to start the signup flow from any device.",
    qrSrc: SIGNUP_QR_SRC,
    link: "https://get-estimates-website.web.app/signup",
  },
];

export function QrPortalPage() {
  return (
    <main className="qr-portal-page">
      <section className="qr-portal-hero">
        <div className="qr-portal-hero__inner">
          <p className="qr-portal-hero__eyebrow">GetEstimates QR Portal</p>
          <h1 className="qr-portal-hero__title">Login and signup access, built for mobile scanning.</h1>
          <p className="qr-portal-hero__text">
            GetEstimates QR Portal allows authenticated users to access two dedicated QR codes for Login and Signup.
            Every person who scans a QR code and completes the authentication process is automatically recorded in the
            admin dashboard, where the user&apos;s name, action, and activity history can be reviewed for efficient user
            management and tracking.
          </p>
        </div>
      </section>

      <section className="qr-portal-grid" aria-label="QR access options">
        {portalCards.map((card) => (
          <article key={card.key} className="qr-portal-card">
            <div className="qr-portal-card__copy">
              <span className="qr-portal-card__badge">{card.badge}</span>
              <h2 className="qr-portal-card__title">{card.title}</h2>
              <p className="qr-portal-card__text">{card.description}</p>
              <a className="qr-portal-card__link" href={card.link} target="_blank" rel="noreferrer">
                Open direct link
              </a>
            </div>

            <div className="qr-portal-card__qr-wrap">
              <img className="qr-portal-card__qr" src={card.qrSrc} alt={`${card.badge} QR code`} />
            </div>
          </article>
        ))}
      </section>
    </main>
  );
}
