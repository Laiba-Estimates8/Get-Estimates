import { useEffect } from "react";
import { FurnitureDemoBody } from "../furniture/FurnitureDemoBody";
import { EstimatesHero } from "./EstimatesHero";
import { EstimatesNav } from "./EstimatesNav";
import { getOrganizationStructuredData, getWebsiteStructuredData, setSeo } from "../../lib/seo";

export function EstimatesLandingChrome() {
  useEffect(() => {
    setSeo({
      title: "Get Estimates | Furniture, Interior Design Ideas & Home Estimates",
      description:
        "Explore furniture categories, live inspiration gallery ideas, design support, and clear home project estimates from Get Estimates.",
      path: "/",
      image: "/home-furnishing.jpg",
      structuredData: [getWebsiteStructuredData(), getOrganizationStructuredData()],
    });
  }, []);

  return (
    <div className="estimates-page">
      <EstimatesNav />
      <EstimatesHero />
      <FurnitureDemoBody />
    </div>
  );
}
