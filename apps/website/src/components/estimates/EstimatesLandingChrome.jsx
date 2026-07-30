import { useEffect } from "react";
import { FurnitureDemoBody } from "../furniture/FurnitureDemoBody";
import { HOME_FAQS } from "../../data/homeFaqs";
import { HOME_SEO } from "../../data/seoMetadata";
import { EstimatesHero } from "./EstimatesHero";
import { EstimatesNav } from "./EstimatesNav";
import {
  getFaqStructuredData,
  getHomeServiceStructuredData,
  getOrganizationStructuredData,
  getServiceCatalogStructuredData,
  getSiteNavigationStructuredData,
  getWebPageStructuredData,
  getWebsiteStructuredData,
  setSeo,
} from "../../lib/seo";

export function EstimatesLandingChrome() {
  useEffect(() => {
    setSeo({
      ...HOME_SEO,
      structuredData: [
        getWebsiteStructuredData(),
        getSiteNavigationStructuredData(),
        getOrganizationStructuredData(),
        getWebPageStructuredData({
          ...HOME_SEO,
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
