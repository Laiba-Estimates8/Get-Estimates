// Keep store destinations in the HTML so manual and automatic links always agree.
(() => {
  const userAgent = navigator.userAgent || "";
  // Windows Phone user agents can contain both Android and iPhone tokens.
  if (/Windows Phone|IEMobile/i.test(userAgent)) return;

  const isAndroid = /Android/i.test(userAgent);
  const isIos = /iPhone|iPad|iPod/i.test(userAgent)
    || (/Macintosh/i.test(userAgent) && navigator.maxTouchPoints > 1);
  const storeId = isAndroid ? "android-store" : isIos ? "ios-store" : null;
  if (!storeId) return;

  const store = document.getElementById(storeId);
  document.getElementById("download-status").textContent =
    `Opening ${isAndroid ? "Google Play" : "the App Store"}… If nothing happens, use the button below.`;
  // Replace avoids redirect loops when returning with the browser Back button.
  window.location.replace(store.href);
})();
