import { EstimatesNav } from "../estimates/EstimatesNav";
import "./HomeProjectPlanningChecklist.css";

const checklistGroups = [
  ["01", "Define the project", ["Name the exact item or room being planned.", "Record whether the work is new, replacement or repair.", "List must-have functions before decorative details."]],
  ["02", "Capture measurements", ["Measure width, height and depth in the same unit.", "Photograph the tape position so dimensions can be reviewed.", "Mark openings, corners, columns, switches and obstructions."]],
  ["03", "Show the site", ["Take one wide photo and two close-up photos in good light.", "Record the floor level, access route and installation space.", "Note demolition, removal or disposal that may be required."]],
  ["04", "Set material assumptions", ["Choose the preferred material family and finish level.", "Separate confirmed choices from acceptable alternatives.", "Ask for brand, grade, thickness or specification."]],
  ["05", "Clarify the quotation", ["Confirm whether transport, installation and taxes are included.", "Request an itemised scope, payment stages and timeline.", "Ask what could change the final price after inspection."]],
  ["06", "Compare responsibly", ["Compare like-for-like scope instead of totals alone.", "Review warranty, maintenance and exclusions in writing.", "Treat online estimates as preliminary until a site review."]],
];

const comparisonRows = [
  ["Scope", "Same dimensions, functions and inclusions"],
  ["Material", "Brand, grade, thickness and finish"],
  ["Installation", "Labour, transport, access and removal"],
  ["Commercial terms", "Taxes, payment stages, timeline and warranty"],
];

export function HomeProjectPlanningChecklist() {
  return (
    <div className="planning-resource">
      <EstimatesNav currentPath="/resources/home-project-planning-checklist" />
      <main>
        <section className="planning-resource__hero">
          <div className="planning-resource__hero-inner">
            <p className="planning-resource__eyebrow">Free homeowner resource · Pakistan edition</p>
            <h1>Prepare a clearer home-project brief before requesting estimates</h1>
            <p className="planning-resource__lead">
              A practical, printable checklist for gates, doors, windows, wardrobes, ceilings and room projects.
              Give professionals consistent information and compare quotations more fairly.
            </p>
            <div className="planning-resource__actions">
              <a className="planning-resource__button" href="#checklist">Use the checklist</a>
              <button className="planning-resource__print" type="button" onClick={() => window.print()}>Print or save as PDF</button>
            </div>
            <p className="planning-resource__updated">Published 31 August 2026 · Reviewed by Get Estimates</p>
          </div>
        </section>

        <section className="planning-resource__intro" aria-labelledby="why-this-matters">
          <div>
            <p className="planning-resource__section-label">Why this matters</p>
            <h2 id="why-this-matters">A useful estimate starts with a useful brief</h2>
          </div>
          <p>Missing dimensions, unclear material choices and different installation assumptions make quotations difficult to compare. Complete the steps below once, then share the same brief with every shortlisted professional.</p>
        </section>

        <section className="planning-resource__checklist" id="checklist" aria-label="Home project planning checklist">
          {checklistGroups.map(([number, title, items]) => (
            <article className="planning-resource__card" key={number}>
              <span className="planning-resource__number" aria-hidden="true">{number}</span>
              <h2>{title}</h2>
              <ul>{items.map((item) => <li key={item}>{item}</li>)}</ul>
            </article>
          ))}
        </section>

        <section className="planning-resource__compare" aria-labelledby="comparison-title">
          <div className="planning-resource__compare-copy">
            <p className="planning-resource__section-label">Quote comparison</p>
            <h2 id="comparison-title">Check four fields before choosing</h2>
            <p>Ask each provider to state these items explicitly. A lower total is not automatically better if the scope is different.</p>
          </div>
          <div className="planning-resource__table-wrap">
            <table>
              <thead><tr><th>Field</th><th>What should match</th></tr></thead>
              <tbody>{comparisonRows.map(([field, detail]) => <tr key={field}><th scope="row">{field}</th><td>{detail}</td></tr>)}</tbody>
            </table>
          </div>
        </section>

        <section className="planning-resource__method" aria-labelledby="method-title">
          <div>
            <p className="planning-resource__section-label">Methodology and limits</p>
            <h2 id="method-title">How this resource was prepared</h2>
          </div>
          <div className="planning-resource__method-copy">
            <p>Get Estimates organised the recurring information needed to prepare preliminary home-project estimates and compare provider quotations: project definition, measurements, site evidence, material assumptions, installation scope and commercial terms.</p>
            <p>This checklist is educational. It is not an engineering specification, contract, market-price index or final quotation. Dimensions and site conditions should be checked by the responsible architect, engineer, contractor or fabricator before work begins.</p>
          </div>
        </section>

        <section className="planning-resource__cta" aria-labelledby="planning-cta-title">
          <p className="planning-resource__section-label">Ready to plan?</p>
          <h2 id="planning-cta-title">Turn your completed brief into a preliminary estimate</h2>
          <p>Explore project categories and design references, then request professional bids when your scope is ready.</p>
          <div className="planning-resource__actions planning-resource__actions--center">
            <a className="planning-resource__button" href="/inspiration-gallery/">Explore inspiration</a>
            <a className="planning-resource__text-link" href="/">Visit Get Estimates</a>
          </div>
        </section>
      </main>
      <footer className="planning-resource__footer"><a href="/">Get Estimates</a><span>Home-project planning made clearer.</span></footer>
    </div>
  );
}
