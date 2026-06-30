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
import { HOME_FAQS } from "./furniture/FaqSection";
import { getBreadcrumbStructuredData, getFaqStructuredData, setSeo } from "../lib/seo";

export function AppRouter() {
  const [currentPath, setCurrentPath] = useState(window.location.pathname);

  useEffect(() => {
    const handlePopState = () => {
      setCurrentPath(window.location.pathname);
    };

    window.addEventListener('popstate', handlePopState);
    return () => window.removeEventListener('popstate', handlePopState);
  }, []);

  useEffect(() => {
    const seoByPath = {
      "/privacy-policy": {
        title: "Privacy Policy | Get Estimates",
        description: "Learn how Get Estimates collects, uses, protects, and manages information submitted through the website.",
        structuredData: getBreadcrumbStructuredData([
          { name: "Home", path: "/" },
          { name: "Privacy Policy", path: "/privacy-policy" },
        ]),
      },
      "/terms-conditions": {
        title: "Terms and Conditions | Get Estimates",
        description: "Review the terms for using Get Estimates, requesting estimates, browsing inspiration, and contacting support.",
        structuredData: getBreadcrumbStructuredData([
          { name: "Home", path: "/" },
          { name: "Terms and Conditions", path: "/terms-conditions" },
        ]),
      },
      "/faqs": {
        title: "FAQs | Home Estimates, Delivery & Design Help | Get Estimates",
        description: "Find answers about estimates, furniture categories, live inspiration gallery, delivery, installation, and support.",
        structuredData: [
          getBreadcrumbStructuredData([
            { name: "Home", path: "/" },
            { name: "FAQs", path: "/faqs" },
          ]),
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
    window.history.pushState({}, "", path);
    setCurrentPath(window.location.pathname);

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
      return;
    }

    window.scrollTo(0, 0);
  };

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
      return <EstimatesLandingChrome />;
    }
  };

  return (
    <>
      {renderPage()}
      <ChatWidget />
    </>
  );
}
