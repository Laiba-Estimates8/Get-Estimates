import { useState, useEffect } from "react";
import { EstimatesLandingChrome } from "./estimates/EstimatesLandingChrome";
import { BlogPage } from "./blog/BlogPage";
import { HomeProjectPlanningChecklist } from "./resources/HomeProjectPlanningChecklist";
import { InspirationGalleryPage } from "./inspiration/InspirationGalleryPage";
import { InspirationProductDetailsPage } from "./inspiration/InspirationProductDetailsPage";
import { Faqs } from "./legal/Faqs";
import { PrivacyPolicy } from "./legal/PrivacyPolicy";
import { TermsConditions } from "./legal/TermsConditions";
import { AccountDeletion } from "./legal/AccountDeletion";
import { QrPortalPage } from "./QrPortalPage";
import { EstimateRequestPage } from "./estimate-request/EstimateRequestPage";
import { ChatWidget } from "./chat/ChatWidget";
import { FabricatorPublicProfilePage } from "./profile/FabricatorPublicProfilePage";
import { HOME_FAQS } from "../data/homeFaqs";
import { getStaticPageSeo } from "../data/seoMetadata";
import {
  getBreadcrumbStructuredData,
  getFaqStructuredData,
  getWebPageStructuredData,
  setSeo,
} from "../lib/seo";
import { trackPageView } from "../lib/metaTracking";
import { trackGooglePageView } from "../lib/googleAnalytics";
import { isInspirationDetailPath } from "../lib/inspirationRoutes";

const KNOWN_ROUTES = new Set([
  "/",
  "/privacy-policy",
  "/terms-conditions",
  "/account-deletion",
  "/faqs",
  "/blog",
  "/resources/home-project-planning-checklist",
  "/inspiration-gallery",
  "/inspiration-gallery/details",
  "/qr-portal",
  "/estimate-request",
]);

function normalizeRoutePath(path = "/") {
  return path === "/" ? "/" : path.replace(/\/+$/, "");
}

function isKnownAppRoute(path = "/") {
  const normalizedPath = normalizeRoutePath(path);
  return (
    KNOWN_ROUTES.has(normalizedPath) ||
    normalizedPath.startsWith("/inspiration-gallery/") ||
    normalizedPath.startsWith("/profile/fabricator/")
  );
}

function getFabricatorProfileSlug(path = "/") {
  const normalizedPath = normalizeRoutePath(path);
  const prefix = "/profile/fabricator/";
  if (!normalizedPath.startsWith(prefix)) return "";
  return decodeURIComponent(normalizedPath.slice(prefix.length)).trim().toLowerCase();
}

function PageLoader() {
  return (
    <div className="estimates-page route-loader" aria-live="polite" aria-busy="true">
      <div className="route-loader__inner">
        <img src="/get-estimates-logo.png?v=2" alt="Get Estimates" className="route-loader__logo" />
        <div className="route-loader__spinner" aria-hidden="true" />
      </div>
    </div>
  );
}

export function AppRouter() {
  const [currentPath, setCurrentPath] = useState(normalizeRoutePath(window.location.pathname));
  const [isPageLoading, setIsPageLoading] = useState(false);
  const isKnownRoute = isKnownAppRoute(currentPath);

  useEffect(() => {
    const handlePopState = () => {
      setIsPageLoading(true);
      setCurrentPath(normalizeRoutePath(window.location.pathname));
      window.setTimeout(() => setIsPageLoading(false), 120);
    };

    window.addEventListener('popstate', handlePopState);
    return () => window.removeEventListener('popstate', handlePopState);
  }, []);

  useEffect(() => {
    trackPageView();
    trackGooglePageView();
  }, [currentPath]);

  useEffect(() => {
    const seoByPath = {
      "/estimate-request": {
        title: "Request an Estimate | Get Estimates",
        description: "Share your project measurements and requirements for Support to review.",
        robots: "noindex,follow",
      },
      "/privacy-policy": {
        ...getStaticPageSeo("/privacy-policy"),
        structuredData: [
          getBreadcrumbStructuredData([
            { name: "Home", path: "/" },
            { name: "Privacy Policy", path: "/privacy-policy" },
          ]),
          getWebPageStructuredData({
            ...getStaticPageSeo("/privacy-policy"),
          }),
        ],
      },
      "/terms-conditions": {
        ...getStaticPageSeo("/terms-conditions"),
        structuredData: [
          getBreadcrumbStructuredData([
            { name: "Home", path: "/" },
            { name: "Terms and Conditions", path: "/terms-conditions" },
          ]),
          getWebPageStructuredData({
            ...getStaticPageSeo("/terms-conditions"),
          }),
        ],
      },
      "/account-deletion": {
        ...getStaticPageSeo("/account-deletion"),
        structuredData: [
          getBreadcrumbStructuredData([
            { name: "Home", path: "/" },
            { name: "Account Deletion", path: "/account-deletion" },
          ]),
          getWebPageStructuredData({
            ...getStaticPageSeo("/account-deletion"),
          }),
        ],
      },
      "/faqs": {
        ...getStaticPageSeo("/faqs"),
        structuredData: [
          getBreadcrumbStructuredData([
            { name: "Home", path: "/" },
            { name: "FAQs", path: "/faqs" },
          ]),
          getWebPageStructuredData({
            ...getStaticPageSeo("/faqs"),
            type: "FAQPage",
          }),
          getFaqStructuredData(HOME_FAQS),
        ],
      },
      "/resources/home-project-planning-checklist": {
        ...getStaticPageSeo("/resources/home-project-planning-checklist"),
        structuredData: [
          getBreadcrumbStructuredData([
            { name: "Home", path: "/" },
            { name: "Home Project Planning Checklist", path: "/resources/home-project-planning-checklist/" },
          ]),
          getWebPageStructuredData({
            ...getStaticPageSeo("/resources/home-project-planning-checklist"),
            type: "Article",
          }),
        ],
      },
      "/qr-portal": {
        title: "QR Portal | Get Estimates Login and Signup",
        description: "Access Get Estimates login and signup QR codes for quick mobile scanning.",
        robots: "noindex,follow",
      },
    };

    const seo = seoByPath[currentPath];
    if (seo) {
      setSeo({
        ...seo,
        path: currentPath,
      });
    }
  }, [currentPath]);

  // Handle navigation
  const navigate = (path) => {
    setIsPageLoading(true);
    window.history.pushState({}, "", path);
    setCurrentPath(normalizeRoutePath(window.location.pathname));

    const hash = path.includes("#") ? path.split("#")[1] : "";
    if (hash) {
      requestAnimationFrame(() => {
        const target = document.getElementById(hash);
        if (target) {
          target.scrollIntoView({ behavior: "smooth", block: "start" });
          return;
        }
        window.scrollTo(0, 0);
      });
      window.setTimeout(() => setIsPageLoading(false), 120);
      return;
    }

    window.scrollTo(0, 0);
    window.setTimeout(() => setIsPageLoading(false), 120);
  };

  useEffect(() => {
    if (isKnownRoute) return undefined;

    const timer = window.setTimeout(() => {
      window.history.replaceState({}, "", "/");
      setCurrentPath("/");
      setIsPageLoading(false);
      window.scrollTo(0, 0);
    }, 180);

    return () => window.clearTimeout(timer);
  }, [currentPath, isKnownRoute]);

  // Update footer links to use navigation
  useEffect(() => {
    const handleLinkClick = (e) => {
      const link = e.target.closest?.("a");
      const href = link?.getAttribute("href");
      if (href && href.startsWith("/") && !link.target) {
        e.preventDefault();
        navigate(href);
      }
    };

    document.addEventListener('click', handleLinkClick);
    return () => document.removeEventListener('click', handleLinkClick);
  }, []);

  // Render appropriate component based on route
  const renderPage = () => {
    const fabricatorProfileSlug = getFabricatorProfileSlug(currentPath);

    if (isInspirationDetailPath(currentPath)) {
      return <InspirationProductDetailsPage />;
    }

    switch (currentPath) {
    case '/estimate-request':
      return <EstimateRequestPage />;
    case '/privacy-policy':
      return (
        <div>
          <nav className="legal-nav">
            <div className="legal-nav__container">
              <button 
                onClick={() => navigate('/')} 
                className="legal-nav__back"
                aria-label="Back to home"
              >
                ← Back to Home
              </button>
              <img 
                src="/get-estimates-logo.png?v=2"
                alt="Get Estimates" 
                className="legal-nav__logo"
                height={32}
              />
            </div>
          </nav>
          <PrivacyPolicy />
        </div>
      );
    
    case '/terms-conditions':
      return (
        <div>
          <nav className="legal-nav">
            <div className="legal-nav__container">
              <button 
                onClick={() => navigate('/')} 
                className="legal-nav__back"
                aria-label="Back to home"
              >
                ← Back to Home
              </button>
              <img 
                src="/get-estimates-logo.png?v=2"
                alt="Get Estimates" 
                className="legal-nav__logo"
                height={32}
              />
            </div>
          </nav>
          <TermsConditions />
        </div>
      );

    case '/account-deletion':
      return (
        <div>
          <nav className="legal-nav">
            <div className="legal-nav__container">
              <button
                onClick={() => navigate('/')}
                className="legal-nav__back"
                aria-label="Back to home"
              >
                Back to Home
              </button>
              <img
                src="/get-estimates-logo.png?v=2"
                alt="Get Estimates"
                className="legal-nav__logo"
                height={32}
              />
            </div>
          </nav>
          <AccountDeletion />
        </div>
      );

    case '/faqs':
      return (
        <div>
          <nav className="legal-nav">
            <div className="legal-nav__container">
              <button
                onClick={() => navigate('/')}
                className="legal-nav__back"
                aria-label="Back to home"
              >
                ← Back to Home
              </button>
              <img
                src="/get-estimates-logo.png?v=2"
                alt="Get Estimates"
                className="legal-nav__logo"
                height={32}
              />
            </div>
          </nav>
          <Faqs />
        </div>
      );

    case '/blog':
      return <BlogPage />;

    case '/resources/home-project-planning-checklist':
      return <HomeProjectPlanningChecklist />;

    case '/inspiration-gallery':
      return <InspirationGalleryPage />;

    case '/qr-portal':
      return <QrPortalPage />;
    
    default:
      if (fabricatorProfileSlug) {
        return <FabricatorPublicProfilePage slug={fabricatorProfileSlug} />;
      }
      return currentPath.startsWith("/inspiration-gallery/")
        ? <InspirationGalleryPage />
        : isKnownRoute
        ? <EstimatesLandingChrome />
        : <EstimatesLandingChrome />;
    }
  };

  return (
    <>
      {isPageLoading || !isKnownRoute ? <PageLoader /> : null}
      {renderPage()}
      {currentPath !== '/estimate-request' && <ChatWidget />}
    </>
  );
}
