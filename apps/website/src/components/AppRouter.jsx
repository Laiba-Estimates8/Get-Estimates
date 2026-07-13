import { useState, useEffect } from "react";
import { EstimatesLandingChrome } from "./estimates/EstimatesLandingChrome";
import { BlogPage } from "./blog/BlogPage";
import { InspirationGalleryPage } from "./inspiration/InspirationGalleryPage";
import { InspirationProductDetailsPage } from "./inspiration/InspirationProductDetailsPage";
import { Faqs } from "./legal/Faqs";
import { PrivacyPolicy } from "./legal/PrivacyPolicy";
import { TermsConditions } from "./legal/TermsConditions";
import { QrPortalPage } from "./QrPortalPage";
import { ChatWidget } from "./chat/ChatWidget";
import { HOME_FAQS } from "../data/homeFaqs";
import {
  getBreadcrumbStructuredData,
  getFaqStructuredData,
  getWebPageStructuredData,
  setSeo,
} from "../lib/seo";
import { trackPageView } from "../lib/metaTracking";

const KNOWN_ROUTES = new Set([
  "/",
  "/privacy-policy",
  "/terms-conditions",
  "/faqs",
  "/blog",
  "/inspiration-gallery",
  "/inspiration-gallery/details",
  "/qr-portal",
]);

function normalizeRoutePath(path = "/") {
  return path === "/" ? "/" : path.replace(/\/+$/, "");
}

function isKnownAppRoute(path = "/") {
  const normalizedPath = normalizeRoutePath(path);
  return (
    KNOWN_ROUTES.has(normalizedPath) ||
    normalizedPath.startsWith("/inspiration-gallery/")
  );
}

function PageLoader() {
  return (
    <div className="estimates-page route-loader" aria-live="polite" aria-busy="true">
      <div className="route-loader__inner">
        <img src="/logo-dark-transparent.png?v=2" alt="Get Estimates" className="route-loader__logo" />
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
  }, [currentPath]);

  useEffect(() => {
    const seoByPath = {
      "/privacy-policy": {
        title: "Privacy Policy | Get Estimates",
        description: "Learn how Get Estimates collects, uses, protects, and manages information submitted through the website.",
        keywords: ["Get Estimates privacy policy", "website privacy", "home estimate data privacy"],
        structuredData: [
          getBreadcrumbStructuredData([
            { name: "Home", path: "/" },
            { name: "Privacy Policy", path: "/privacy-policy" },
          ]),
          getWebPageStructuredData({
            title: "Privacy Policy | Get Estimates",
            description:
              "Learn how Get Estimates collects, uses, protects, and manages information submitted through the website.",
            path: "/privacy-policy",
            image: "/home-furnishing.jpg",
          }),
        ],
      },
      "/terms-conditions": {
        title: "Terms and Conditions | Get Estimates",
        description: "Review the terms for using Get Estimates, requesting estimates, browsing inspiration, and contacting support.",
        keywords: ["Get Estimates terms", "home estimate website terms", "furniture estimate terms"],
        structuredData: [
          getBreadcrumbStructuredData([
            { name: "Home", path: "/" },
            { name: "Terms and Conditions", path: "/terms-conditions" },
          ]),
          getWebPageStructuredData({
            title: "Terms and Conditions | Get Estimates",
            description:
              "Review the terms for using Get Estimates, requesting estimates, browsing inspiration, and contacting support.",
            path: "/terms-conditions",
            image: "/home-furnishing.jpg",
          }),
        ],
      },
      "/faqs": {
        title: "FAQs | Home Estimates, Delivery & Design Help | Get Estimates",
        description: "Find answers about estimates, furniture categories, live inspiration gallery, delivery, installation, and support.",
        keywords: [
          "Get Estimates FAQs",
          "home estimate questions",
          "furniture delivery help",
          "design support FAQs",
        ],
        structuredData: [
          getBreadcrumbStructuredData([
            { name: "Home", path: "/" },
            { name: "FAQs", path: "/faqs" },
          ]),
          getWebPageStructuredData({
            title: "FAQs | Home Estimates, Delivery & Design Help | Get Estimates",
            description:
              "Find answers about estimates, furniture categories, live inspiration gallery, delivery, installation, and support.",
            path: "/faqs",
            image: "/home-furnishing.jpg",
            type: "FAQPage",
          }),
          getFaqStructuredData(HOME_FAQS),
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
        image: "/home-furnishing.jpg",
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
    switch (currentPath) {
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
                src="/Asset 1.png?v=2" 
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
                src="/Asset 1.png?v=2" 
                alt="Get Estimates" 
                className="legal-nav__logo"
                height={32}
              />
            </div>
          </nav>
          <TermsConditions />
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
                src="/Asset 1.png?v=2"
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

    case '/inspiration-gallery':
      return <InspirationGalleryPage />;

    case '/inspiration-gallery/details':
      return <InspirationProductDetailsPage />;

    case '/qr-portal':
      return <QrPortalPage />;
    
    default:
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
      <ChatWidget />
    </>
  );
}
