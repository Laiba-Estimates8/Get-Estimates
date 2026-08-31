export const GOOGLE_ANALYTICS_MEASUREMENT_ID = "G-D97NGVLHKJ";

let lastTrackedLocation = "";

export function trackGooglePageView() {
  if (typeof window === "undefined" || typeof window.gtag !== "function") return false;

  const pageLocation = window.location.href;
  if (pageLocation === lastTrackedLocation) return false;
  lastTrackedLocation = pageLocation;

  window.gtag("event", "page_view", {
    page_title: document.title,
    page_location: pageLocation,
    page_path: `${window.location.pathname}${window.location.search}`,
    send_to: GOOGLE_ANALYTICS_MEASUREMENT_ID,
  });
  return true;
}
