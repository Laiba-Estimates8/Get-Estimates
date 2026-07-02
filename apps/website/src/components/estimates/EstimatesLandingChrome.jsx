import { useEffect } from "react";
import { FurnitureDemoBody } from "../furniture/FurnitureDemoBody";
import { HOME_FAQS } from "../../data/homeFaqs";
import { EstimatesHero } from "./EstimatesHero";
import { EstimatesNav } from "./EstimatesNav";
import {
  getFaqStructuredData,
  getHomeServiceStructuredData,
  getOrganizationStructuredData,
  getServiceCatalogStructuredData,
  getWebPageStructuredData,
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
      keywords: [
        "home project estimates",
        "furniture inspiration",
        "interior design ideas",
        "doors and gates",
        "wardrobes and panels",
        "ceiling design",
        "marble and tiles",
      ],
      structuredData: [
        getWebsiteStructuredData(),
        getOrganizationStructuredData(),
        getWebPageStructuredData({
          title: "Get Estimates | Furniture, Interior Design Ideas & Home Estimates",
          description:
            "Explore furniture categories, live inspiration gallery ideas, design support, and clear home project estimates from Get Estimates.",
          path: "/",
          image: "/home-furnishing.jpg",
        }),
        getHomeServiceStructuredData(),
        getServiceCatalogStructuredData(),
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
