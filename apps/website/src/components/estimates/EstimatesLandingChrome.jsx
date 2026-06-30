import { useEffect } from "react";
import { FurnitureDemoBody } from "../furniture/FurnitureDemoBody";
import { HOME_FAQS } from "../furniture/FaqSection";
import { EstimatesHero } from "./EstimatesHero";
import { EstimatesNav } from "./EstimatesNav";
import {
  getFaqStructuredData,
  getHomeServiceStructuredData,
  getOrganizationStructuredData,
  getWebsiteStructuredData,
  setSeo,
} from "../../lib/seo";

export function EstimatesLandingChrome() {
  useEffect(() => {
    setSeo({
      title: "Get Estimates | Furniture, Interior Design Ideas & Home Estimates",
      description:
        "Explore furniture categories, live inspiration gallery ideas, design support, and clear home project estimates from Get Estimates.",
      path: "/",
      image: "/home-furnishing.jpg",
      structuredData: [
        getWebsiteStructuredData(),
        getOrganizationStructuredData(),
        getHomeServiceStructuredData(),
        getFaqStructuredData(HOME_FAQS),
      ],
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
