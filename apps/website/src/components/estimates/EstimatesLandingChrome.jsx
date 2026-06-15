import { FurnitureDemoBody } from "../furniture/FurnitureDemoBody";
import { EstimatesHero } from "./EstimatesHero";
import { EstimatesNav } from "./EstimatesNav";

export function EstimatesLandingChrome() {
  return (
    <div className="estimates-page">
      <EstimatesNav />
      <EstimatesHero />
      <FurnitureDemoBody />
    </div>
  );
}
