const PRICING_PLANS = [
  {
    id: "browse",
    name: "Browse Free",
    price: "$0",
    period: "forever",
    description: "Perfect for exploring and getting inspired",
    features: [
      "Browse all furniture collections",
      "Save favorites to wishlists", 
      "Basic room recommendations",
      "Style quiz and matching",
      "Community access"
    ],
    cta: "Start browsing",
    popular: false,
    dark: false
  },
  {
    id: "estimate", 
    name: "Get Estimates",
    price: "$29",
    period: "per room",
    description: "Professional estimates with detailed breakdowns",
    features: [
      "Unlimited furniture estimates",
      "Room-by-room cost breakdown",
      "Share estimates with family",
      "Design consultation (30 min)",
      "Priority customer support",
      "3D room visualization"
    ],
    cta: "Get estimate",
    popular: true,
    dark: true
  },
  {
    id: "full-service",
    name: "Full Service",
    price: "$299",
    period: "per project",
    description: "End-to-end design and delivery service",
    features: [
      "Everything in Get Estimates",
      "Professional design service", 
      "White-glove delivery & setup",
      "30-day satisfaction guarantee",
      "Unlimited revisions",
      "Personal design consultant"
    ],
    cta: "Start project",
    popular: false,
    dark: false
  }
];

export function PricingSection() {
  return (
    <section className="est-pricing" id="pricing">
      <div className="est-pricing__inner">
        <div className="est-pricing__head">
          <span className="est-pricing__kicker">Simple pricing</span>
          <h2 className="est-pricing__title">Choose what works for you</h2>
          <p className="est-pricing__sub">
            Start free, upgrade when you're ready to transform your space.
          </p>
        </div>
        
        <div className="est-pricing__grid">
          {PRICING_PLANS.map((plan) => (
            <div 
              key={plan.id} 
              className={`est-plan ${plan.popular ? "est-plan--featured" : ""}`}
            >
              {plan.popular && (
                <div className="est-plan__badge">Most popular</div>
              )}
              
              <div>
                <h3 className="est-plan__name">{plan.name}</h3>
                <div className="est-plan__price">
                  <span className="est-plan__amount">{plan.price}</span>
                  <span className="est-plan__cycle">{plan.period}</span>
                </div>
                <p className="est-plan__desc">{plan.description}</p>
              </div>
              
              <ul className="est-plan__feats">
                {plan.features.map((feature, i) => (
                  <li key={i} className="est-plan__feat">
                    <span className="est-plan__feat-check">✓</span>
                    {feature}
                  </li>
                ))}
              </ul>
              
              <a 
                href="#popular" 
                className={`est-plan__cta ${plan.popular ? "est-plan__cta--solid" : "est-plan__cta--outline"}`}
              >
                {plan.cta}
              </a>
            </div>
          ))}
        </div>
      </div>
    </section>
  );
}
