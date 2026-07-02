const META_PIXEL_ID = import.meta.env?.VITE_META_PIXEL_ID?.toString().trim() ?? "";

const STANDARD_EVENTS = new Set(["PageView", "Contact"]);
const ALLOWED_EVENTS = new Set(["PageView", "Contact"]);
const BLOCKED_EVENTS = new Set(["Lead", "Signup", "Login", "Purchase"]);

let pixelInitialized = false;
let pixelScriptRequested = false;
let lastPageViewUrl = "";

export function initMetaPixel() {
  if (!META_PIXEL_ID || pixelInitialized || typeof window === "undefined") return false;

  if (!window.fbq) {
    const fbq = function fbqShim() {
      fbq.callMethod ? fbq.callMethod.apply(fbq, arguments) : fbq.queue.push(arguments);
    };
    fbq.push = fbq;
    fbq.loaded = true;
    fbq.version = "2.0";
    fbq.queue = [];
    window.fbq = fbq;
    window._fbq = window._fbq || fbq;
  }

  if (!pixelScriptRequested && typeof document !== "undefined") {
    pixelScriptRequested = true;
    const script = document.createElement("script");
    script.async = true;
    script.src = "https://connect.facebook.net/en_US/fbevents.js";
    const firstScript = document.getElementsByTagName("script")[0];
    firstScript?.parentNode?.insertBefore(script, firstScript);
  }

  window.fbq("init", META_PIXEL_ID);
  pixelInitialized = true;
  return true;
}

export function trackMetaEvent(eventName, customData = {}) {
  if (BLOCKED_EVENTS.has(eventName) || !ALLOWED_EVENTS.has(eventName) || typeof window === "undefined") {
    return "";
  }

  const initialized = initMetaPixel();

  if (initialized && typeof window.fbq === "function") {
    const trackMethod = STANDARD_EVENTS.has(eventName) ? "track" : "trackCustom";
    window.fbq(trackMethod, eventName, customData);
  }

  return eventName;
}

export function trackPageView() {
  if (typeof window === "undefined") return "";

  const url = window.location.href;
  if (url === lastPageViewUrl) return "";
  lastPageViewUrl = url;

  return trackMetaEvent("PageView");
}
