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

export function AppRouter() {
  const [currentPath, setCurrentPath] = useState(window.location.pathname);

  useEffect(() => {
    const handlePopState = () => {
      setCurrentPath(window.location.pathname);
    };

    window.addEventListener('popstate', handlePopState);
    return () => window.removeEventListener('popstate', handlePopState);
  }, []);

  // Handle navigation
  const navigate = (path) => {
    window.history.pushState({}, '', path);
    setCurrentPath(window.location.pathname);
    window.scrollTo(0, 0);
  };

  // Update footer links to use navigation
  useEffect(() => {
    const handleLinkClick = (e) => {
      const link = e.target.closest?.("a");
      const href = link?.getAttribute("href");
      if (href && href.startsWith("/")) {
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
