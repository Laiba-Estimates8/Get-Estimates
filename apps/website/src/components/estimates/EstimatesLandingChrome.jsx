import { FurnitureDemoBody } from "../furniture/FurnitureDemoBody";
import { EstimatesHero } from "./EstimatesHero";
import { EstimatesNav } from "./EstimatesNav";
import { EstimatesTopBar } from "./EstimatesTopBar";

export function EstimatesLandingChrome() {
  return (
    <div className="estimates-page">
      <EstimatesTopBar />
      <EstimatesNav />
      <EstimatesHero />
      <FurnitureDemoBody />
    </div>
  );
}
