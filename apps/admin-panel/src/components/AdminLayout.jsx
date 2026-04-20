import { NavLink, Outlet, useNavigate } from "react-router-dom";

function displayNameFromEmail(email) {
  if (!email || typeof email !== "string") return "Admin";
  const local = email.split("@")[0] ?? "";
  const words = local.replace(/[._-]+/g, " ").trim().split(/\s+/);
  const titled = words
    .filter(Boolean)
    .map((w) => w.charAt(0).toUpperCase() + w.slice(1).toLowerCase())
    .join(" ");
  return titled || "Admin";
}

import { useId, useMemo, useState } from "react";
import { adminSignOut, isDemoAdminUser } from "../firebase/auth";
import { firebaseApp } from "../firebase/config";
import brandLogo from "../../../../assets/images/home_owner_logo.png";
import collapsedLogo from "../../../../assets/images/ls_page_3_logo.png";
import doorsGateIconSvg from "../../../../assets/images/home_owner_entrance_door_icon.svg?raw";
import mainGateIconPng from "../../../../assets/images/home_owner_main_gate_icon.png";
import windowsIconSvg from "../../../../assets/images/home_owner_windows_icon.svg?raw";
import safetyGrillsIconSvg from "../../../../assets/images/home_owner_safety_grills_icon.svg?raw";
import wardrobePanelsIconSvg from "../../../../assets/images/home_owner_wardrobes_panels_icon.svg?raw";
import spaceDesignerIconSvg from "../../../../assets/images/home_owner_space_designer_icon.svg?raw";
import homeownerVettingIconSvg from "../../../../assets/images/home_owner_floating_icon.svg?raw";
import homeownerChatIconSvg from "../../../../assets/images/ChatIcon.svg?raw";

const PROJECT_OWNER_UID = "s2agUHKHhqgYRK8RVCRP60Axqvk2";

function getFirebaseIdentitySummary(user) {
  const uid = user?.uid ?? "";
  const email = user?.email ?? "";
  const projectId = firebaseApp?.options?.projectId ?? "";
  const storageBucket = firebaseApp?.options?.storageBucket ?? "";
  return { uid, email, projectId, storageBucket };
}

function HomeIcon() {
  const gradientId = useId();
  return (
    <svg
      className="h-5 w-5 shrink-0"
      viewBox="0 0 24 24"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      aria-hidden="true"
    >
      <defs>
        <linearGradient id={gradientId} x1="0" y1="0" x2="0" y2="24">
          <stop offset="0%" stopColor="var(--admin-primary-gr-start)" />
          <stop offset="100%" stopColor="var(--admin-primary-gr-end)" />
        </linearGradient>
      </defs>
      <path
        d="M4.5 10.8L12 4.8L19.5 10.8V19C19.5 19.8284 18.8284 20.5 18 20.5H6C5.17157 20.5 4.5 19.8284 4.5 19V10.8Z"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.8"
        strokeLinejoin="round"
      />
      <path
        d="M9.4 20.5V14.8C9.4 14.2477 9.84772 13.8 10.4 13.8H13.6C14.1523 13.8 14.6 14.2477 14.6 14.8V20.5"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.8"
        strokeLinecap="round"
      />
    </svg>
  );
}

function BidMessagesIcon() {
  const gradientId = useId();
  return (
    <svg
      className="h-5 w-5 shrink-0"
      viewBox="0 0 24 24"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      aria-hidden="true"
    >
      <defs>
        <linearGradient id={gradientId} x1="0" y1="0" x2="0" y2="24">
          <stop offset="0%" stopColor="var(--admin-primary-gr-start)" />
          <stop offset="100%" stopColor="var(--admin-primary-gr-end)" />
        </linearGradient>
      </defs>
      <path
        d="M5 10.5C5 8.567 6.567 7 8.5 7H11.5C13.433 7 15 8.567 15 10.5V13.5C15 15.433 13.433 17 11.5 17H8.5C6.567 17 5 15.433 5 13.5V10.5Z"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.7"
      />
      <path
        d="M11 9.5H19C20.105 9.5 21 10.395 21 11.5V15.5C21 16.605 20.105 17.5 19 17.5H14"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.7"
        strokeLinecap="round"
      />
    </svg>
  );
}

function GavelIcon() {
  const gradientId = useId();
  return (
    <svg
      className="h-5 w-5 shrink-0"
      viewBox="0 0 24 24"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      aria-hidden="true"
    >
      <defs>
        <linearGradient id={gradientId} x1="0" y1="0" x2="0" y2="24">
          <stop offset="0%" stopColor="var(--admin-primary-gr-start)" />
          <stop offset="100%" stopColor="var(--admin-primary-gr-end)" />
        </linearGradient>
      </defs>
      <path
        d="M4 20H20M8.2 14.2L15.8 6.6M6.4 16L3.6 13.2L8.2 8.6L11 11.4L6.4 16ZM15.4 7L12.6 4.2L15.4 1.4L18.2 4.2L15.4 7ZM14.2 10.2L18.8 14.8M18.2 20V15.8"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.8"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  );
}

function InspirationGalleryIcon() {
  const gradientId = useId();
  return (
    <svg
      className="h-5 w-5 shrink-0"
      viewBox="0 0 24 24"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      aria-hidden="true"
    >
      <defs>
        <linearGradient id={gradientId} x1="0" y1="0" x2="0" y2="24">
          <stop offset="0%" stopColor="var(--admin-primary-gr-start)" />
          <stop offset="100%" stopColor="var(--admin-primary-gr-end)" />
        </linearGradient>
      </defs>
      <rect
        x="4"
        y="4"
        width="7"
        height="7"
        rx="1.5"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.6"
      />
      <rect
        x="13"
        y="4"
        width="7"
        height="7"
        rx="1.5"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.6"
      />
      <rect
        x="4"
        y="13"
        width="7"
        height="7"
        rx="1.5"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.6"
      />
      <rect
        x="13"
        y="13"
        width="7"
        height="7"
        rx="1.5"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.6"
      />
    </svg>
  );
}

function CurrencyIcon() {
  const gradientId = useId();
  return (
    <svg
      className="h-5 w-5 shrink-0"
      viewBox="0 0 24 24"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      aria-hidden="true"
    >
      <defs>
        <linearGradient id={gradientId} x1="0" y1="0" x2="0" y2="24">
          <stop offset="0%" stopColor="var(--admin-primary-gr-start)" />
          <stop offset="100%" stopColor="var(--admin-primary-gr-end)" />
        </linearGradient>
      </defs>
      <circle cx="12" cy="12" r="8.5" stroke={`url(#${gradientId})`} strokeWidth="1.8" />
      <path
        d="M12 7.6V16.4M14.8 9.8C14.8 8.7 13.6 7.8 12 7.8C10.4 7.8 9.2 8.7 9.2 9.8C9.2 10.9 10.3 11.4 12 11.8C13.7 12.2 14.8 12.7 14.8 13.8C14.8 14.9 13.6 15.8 12 15.8C10.4 15.8 9.2 14.9 9.2 13.8"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.8"
        strokeLinecap="round"
      />
    </svg>
  );
}

function PhoneIcon() {
  const gradientId = useId();
  return (
    <svg
      className="h-5 w-5 shrink-0"
      viewBox="0 0 24 24"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      aria-hidden="true"
    >
      <defs>
        <linearGradient id={gradientId} x1="0" y1="0" x2="0" y2="24">
          <stop offset="0%" stopColor="var(--admin-primary-gr-start)" />
          <stop offset="100%" stopColor="var(--admin-primary-gr-end)" />
        </linearGradient>
      </defs>
      <path
        d="M7.5 4.5H10.2L11.5 8.1L9.8 9.2C10.7 11 12.1 12.4 13.9 13.3L15 11.6L18.6 12.9V15.6C18.6 16.2 18.1 16.7 17.5 16.7C10.9 16.7 5.5 11.3 5.5 4.7C5.5 4.1 6 3.6 6.6 3.6H7.5V4.5Z"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.8"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  );
}

function SocialShareIcon() {
  const gradientId = useId();
  return (
    <svg
      className="h-5 w-5 shrink-0"
      viewBox="0 0 24 24"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      aria-hidden="true"
    >
      <defs>
        <linearGradient id={gradientId} x1="0" y1="0" x2="0" y2="24">
          <stop offset="0%" stopColor="var(--admin-primary-gr-start)" />
          <stop offset="100%" stopColor="var(--admin-primary-gr-end)" />
        </linearGradient>
      </defs>
      <path
        d="M8.5 10.5C9.88071 10.5 11 9.38071 11 8C11 6.61929 9.88071 5.5 8.5 5.5C7.11929 5.5 6 6.61929 6 8C6 9.38071 7.11929 10.5 8.5 10.5Z"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.7"
      />
      <path
        d="M15.5 13.5C16.8807 13.5 18 12.3807 18 11C18 9.61929 16.8807 8.5 15.5 8.5C14.1193 8.5 13 9.61929 13 11C13 12.3807 14.1193 13.5 15.5 13.5Z"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.7"
      />
      <path
        d="M8.5 18.5C9.88071 18.5 11 17.3807 11 16C11 14.6193 9.88071 13.5 8.5 13.5C7.11929 13.5 6 14.6193 6 16C6 17.3807 7.11929 18.5 8.5 18.5Z"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.7"
      />
      <path
        d="M10.6 9.2L13.4 10.8M10.6 14.8L13.4 13.2"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.6"
        strokeLinecap="round"
      />
    </svg>
  );
}

function UserIcon() {
  const gradientId = useId();
  return (
    <svg
      className="h-5 w-5 shrink-0"
      viewBox="0 0 24 24"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      aria-hidden="true"
    >
      <defs>
        <linearGradient id={gradientId} x1="0" y1="0" x2="0" y2="24">
          <stop offset="0%" stopColor="var(--admin-primary-gr-start)" />
          <stop offset="100%" stopColor="var(--admin-primary-gr-end)" />
        </linearGradient>
      </defs>
      <circle cx="12" cy="8" r="3.2" stroke={`url(#${gradientId})`} strokeWidth="1.8" />
      <path
        d="M5.5 18.5C6.4 15.9 8.9 14.2 12 14.2C15.1 14.2 17.6 15.9 18.5 18.5"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.8"
        strokeLinecap="round"
      />
    </svg>
  );
}

function BuilderIcon() {
  const gradientId = useId();
  return (
    <svg
      className="h-5 w-5 shrink-0"
      viewBox="0 0 24 24"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      aria-hidden="true"
    >
      <defs>
        <linearGradient id={gradientId} x1="0" y1="0" x2="0" y2="24">
          <stop offset="0%" stopColor="var(--admin-primary-gr-start)" />
          <stop offset="100%" stopColor="var(--admin-primary-gr-end)" />
        </linearGradient>
      </defs>
      <path
        d="M5 11.2C5 8.5 7.2 6.3 9.9 6.3H14.1C16.8 6.3 19 8.5 19 11.2V12.3H5V11.2Z"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.8"
        strokeLinejoin="round"
      />
      <path
        d="M8 6.3V5.5C8 4.7 8.7 4 9.5 4H14.5C15.3 4 16 4.7 16 5.5V6.3"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.8"
        strokeLinecap="round"
      />
      <circle cx="12" cy="14.8" r="2.4" stroke={`url(#${gradientId})`} strokeWidth="1.8" />
      <path
        d="M6.5 20C7.3 17.8 9.4 16.4 12 16.4C14.6 16.4 16.7 17.8 17.5 20"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.8"
        strokeLinecap="round"
      />
    </svg>
  );
}

function UsersGroupIcon() {
  const gradientId = useId();
  return (
    <svg
      className="h-5 w-5 shrink-0"
      viewBox="0 0 24 24"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      aria-hidden="true"
    >
      <defs>
        <linearGradient id={gradientId} x1="0" y1="0" x2="0" y2="24">
          <stop offset="0%" stopColor="var(--admin-primary-gr-start)" />
          <stop offset="100%" stopColor="var(--admin-primary-gr-end)" />
        </linearGradient>
      </defs>
      <circle cx="9" cy="9" r="2.6" stroke={`url(#${gradientId})`} strokeWidth="1.8" />
      <circle cx="16" cy="10" r="2.2" stroke={`url(#${gradientId})`} strokeWidth="1.8" />
      <path
        d="M4.8 18.6C5.4 16.5 7.2 15.2 9.2 15.2C11.2 15.2 13 16.5 13.6 18.6"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.8"
        strokeLinecap="round"
      />
      <path
        d="M13.8 18.4C14.3 16.9 15.5 16 16.9 16C18.2 16 19.4 16.9 19.9 18.4"
        stroke={`url(#${gradientId})`}
        strokeWidth="1.8"
        strokeLinecap="round"
      />
    </svg>
  );
}

function LogOffIcon() {
  return (
    <svg
      className="h-5 w-5 shrink-0 text-inherit"
      viewBox="0 0 24 24"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      aria-hidden="true"
    >
      <path
        d="M10 7.5V6.5C10 5.39543 10.8954 4.5 12 4.5H17C18.1046 4.5 19 5.39543 19 6.5V17.5C19 18.6046 18.1046 19.5 17 19.5H12C10.8954 19.5 10 18.6046 10 17.5V16.5"
        stroke="currentColor"
        strokeWidth="1.8"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
      <path
        d="M4.5 12H13.5M13.5 12L11.2 9.7M13.5 12L11.2 14.3"
        stroke="currentColor"
        strokeWidth="1.8"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  );
}

const mainNav = [
  { to: "/", label: "Dashboard", iconType: "home" },
  { to: "/homeowner/doors_gate", label: "Doors & Gate", iconImg: mainGateIconPng },
  { to: "/homeowner/windows", label: "Windows", iconSvg: windowsIconSvg },
  { to: "/homeowner/safety_grills", label: "Railings & Grills", iconSvg: safetyGrillsIconSvg },
  { to: "/homeowner/wardrobe_panels", label: "Wardrobe & Panels", iconSvg: wardrobePanelsIconSvg },
  { to: "/homeowner/space_designer", label: "Space Designer", iconSvg: spaceDesignerIconSvg },
  { to: "/homeowner/ceilings", label: "Ceilings", iconSvg: spaceDesignerIconSvg },
  { to: "/inspiration-gallery", label: "Inspiration Gallery", iconType: "inspirationGallery" },
  { to: "/pricing-of-material", label: "Pricing of Material", iconType: "currency" },
  { to: "/bid-eye", label: "Bid Eye", iconType: "gavel" },
  { to: "/messages", label: "Messages", iconType: "bidMessages" },
  { to: "/vetting-request", label: "Vetting Request", iconSvg: homeownerVettingIconSvg },
  { to: "/contact-request", label: "Contact Request", iconType: "phone" },
  { to: "/social-media-tracking", label: "Social Media Tracking", iconType: "socialShare" },
  { to: "/chat-support", label: "Chat Support", iconSvg: homeownerChatIconSvg },
  { to: "/fabricator", label: "Fabricator", iconType: "builder" },
  { to: "/registered-users", label: "Registered Users", iconType: "profile" },
  { to: "/users", label: "Users", iconType: "usersGroup" },
];

function normalizeInlineSvg(svgText) {
  if (typeof svgText !== "string") return "";
  let svg = svgText;
  // Remove embedded-image pattern rects (but keep clipPath rects).
  svg = svg.replace(/<rect\b[^>]*fill="url\(#pattern[^"]*"\s*\/>/gi, "");
  // Normalize typical fills/strokes to currentColor.
  svg = svg.replace(/stroke="white"/gi, 'stroke="currentColor"');
  svg = svg.replace(/stroke="#161616"/gi, 'stroke="currentColor"');
  svg = svg.replace(/stroke="black"/gi, 'stroke="currentColor"');
  svg = svg.replace(/fill="#161616"/gi, 'fill="currentColor"');
  svg = svg.replace(/fill="black"/gi, 'fill="currentColor"');
  svg = svg.replace(/fill="white"/gi, 'fill="currentColor"');
  // Ensure any hard-coded currentColor remains unchanged.
  return svg;
}

function AdminLayout({ user, userProfile }) {
  const navigate = useNavigate();
  const [isCollapsed, setIsCollapsed] = useState(() => {
    if (typeof window === "undefined") return false;
    return window.localStorage.getItem("adminSidebarCollapsed") === "1";
  });

  const firebaseSummary = useMemo(() => getFirebaseIdentitySummary(user), [user]);
  const visibleNav = useMemo(() => {
    if (userProfile?.role === "social_reporter") {
      return [{ to: "/social-media-tracking", label: "Daily reports", iconType: "socialShare" }];
    }
    const isProjectOwner = user?.uid === PROJECT_OWNER_UID;
    return mainNav.filter((item) => (item.to === "/users" ? isProjectOwner : true));
  }, [user?.uid, userProfile?.role]);

  function onToggleSidebar() {
    setIsCollapsed((current) => {
      const next = !current;
      if (typeof window !== "undefined") {
        window.localStorage.setItem("adminSidebarCollapsed", next ? "1" : "0");
      }
      return next;
    });
  }

  async function onSignOut() {
    try {
      await adminSignOut();
      navigate("/login", { replace: true });
    } catch (error) {
      // Keep message generic to avoid exposing auth internals in UI.
      window.alert(
        error instanceof Error ? error.message : "Failed to sign out. Please retry.",
      );
    }
  }

  return (
    <main
      className={`min-h-screen bg-[var(--admin-bg-deep)] grid ${
        isCollapsed ? "grid-cols-[minmax(0,72px)_minmax(0,1fr)]" : "grid-cols-[minmax(0,240px)_minmax(0,1fr)]"
      }`}
    >
      <div className="sticky top-0 z-30 h-screen min-w-0">
        <aside className="h-full max-w-full overflow-x-hidden overflow-y-hidden border-r border-[var(--admin-border)] bg-white/90 text-[var(--admin-text)]">
          <div
            className={`flex h-full min-h-0 min-w-0 flex-col gap-5 pb-3 pt-6 ${isCollapsed ? "px-2" : "px-4"}`}
          >
          <div className={`flex items-center gap-2 ${isCollapsed ? "justify-start pl-0.5" : "justify-start"}`}>
            <h1 className="m-0 flex min-h-[46px] items-center">
              <button
                className="cursor-pointer rounded-xl bg-transparent p-0 leading-none focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--admin-accent)]"
                type="button"
                onClick={() => navigate(userProfile?.role === "social_reporter" ? "/social-media-tracking" : "/")}
                aria-label={userProfile?.role === "social_reporter" ? "Go to daily reports" : "Go to dashboard"}
                title={userProfile?.role === "social_reporter" ? "Daily reports" : "Dashboard"}
              >
                <span
                  className={`${isCollapsed ? "hidden" : "block"} h-[46px] w-[170px]`}
                  aria-hidden="true"
                  style={{
                    background: "var(--admin-primary-gr)",
                    WebkitMaskRepeat: "no-repeat",
                    maskRepeat: "no-repeat",
                    WebkitMaskPosition: "left center",
                    maskPosition: "left center",
                    WebkitMaskSize: "contain",
                    maskSize: "contain",
                    WebkitMaskImage: `url(${brandLogo})`,
                    maskImage: `url(${brandLogo})`,
                  }}
                />
              </button>
            </h1>
            <img
              className={`${isCollapsed ? "block" : "hidden"} h-[30px] w-[30px] object-contain`}
              src={collapsedLogo}
              alt="Estimates"
              aria-hidden={!isCollapsed}
            />
          </div>

          <div className="flex min-h-0 flex-1 flex-col gap-3">
            <p className={`${isCollapsed ? "sr-only" : ""} m-0 flex items-center justify-between text-xs font-semibold text-[var(--admin-text-muted)]`}>
              <span>All pages</span>
              <span
                className="rounded-full border border-[var(--admin-border)] bg-white/70 px-2 py-0.5 text-[11px]"
                title="Internal tools"
              >
                Console
              </span>
            </p>
            <nav
              className={`flex min-h-0 min-w-0 flex-1 flex-col gap-1 overflow-x-hidden overflow-y-auto ${
                isCollapsed ? "sidebar-scroll-none pr-0" : "sidebar-scroll pr-1"
              }`}
            >
              {visibleNav.map((item) => (
                <NavLink
                  key={item.to}
                  to={item.to}
                  end={item.to === "/"}
                  className={({ isActive }) =>
                    [
                      "flex min-h-[44px] min-w-0 max-w-full items-center gap-2.5 rounded-xl border py-2.5 text-sm font-medium leading-none transition",
                      isCollapsed ? "w-full justify-start px-2" : "justify-start px-3",
                      isActive
                        ? "border-transparent bg-[rgba(30,111,159,0.14)] text-[var(--admin-text)]"
                        : "border-transparent text-[color-mix(in srgb, var(--admin-text) 70%, transparent)] hover:bg-[rgba(30,111,159,0.08)] hover:text-[var(--admin-text)]",
                    ].join(" ")
                  }
                  title={isCollapsed ? item.label : undefined}
                >
                  {item.iconType === "home" ? (
                    <span className="inline-flex h-5 w-5 shrink-0 items-center justify-center">
                      <HomeIcon />
                    </span>
                  ) : item.iconType === "gavel" ? (
                    <span className="inline-flex h-5 w-5 shrink-0 items-center justify-center">
                      <GavelIcon />
                    </span>
                  ) : item.iconType === "bidMessages" ? (
                    <span className="inline-flex h-5 w-5 shrink-0 items-center justify-center">
                      <BidMessagesIcon />
                    </span>
                  ) : item.iconType === "inspirationGallery" ? (
                    <span className="inline-flex h-5 w-5 shrink-0 items-center justify-center">
                      <InspirationGalleryIcon />
                    </span>
                  ) : item.iconType === "currency" ? (
                    <span className="inline-flex h-5 w-5 shrink-0 items-center justify-center">
                      <CurrencyIcon />
                    </span>
                  ) : item.iconType === "phone" ? (
                    <span className="inline-flex h-5 w-5 shrink-0 items-center justify-center">
                      <PhoneIcon />
                    </span>
                  ) : item.iconType === "socialShare" ? (
                    <span className="inline-flex h-5 w-5 shrink-0 items-center justify-center">
                      <SocialShareIcon />
                    </span>
                  ) : item.iconType === "profile" ? (
                    <span className="inline-flex h-5 w-5 shrink-0 items-center justify-center">
                      <UserIcon />
                    </span>
                  ) : item.iconType === "builder" ? (
                    <span className="inline-flex h-5 w-5 shrink-0 items-center justify-center">
                      <BuilderIcon />
                    </span>
                  ) : item.iconType === "usersGroup" ? (
                    <span className="inline-flex h-5 w-5 shrink-0 items-center justify-center">
                      <UsersGroupIcon />
                    </span>
                  ) : item.iconImg ? (
                    <span
                      className="inline-flex h-5 w-5 shrink-0 items-center justify-center"
                      aria-hidden="true"
                      style={{
                        background: "var(--admin-primary-gr)",
                        WebkitMaskRepeat: "no-repeat",
                        maskRepeat: "no-repeat",
                        WebkitMaskPosition: "center",
                        maskPosition: "center",
                        WebkitMaskSize: "contain",
                        maskSize: "contain",
                        WebkitMaskImage: `url(${item.iconImg})`,
                        maskImage: `url(${item.iconImg})`,
                      }}
                    />
                  ) : item.iconSvg ? (
                    <span
                      className="inline-flex h-5 w-5 shrink-0 items-center justify-center text-[var(--admin-primary-gr-start)] [&_svg]:block [&_svg]:h-5 [&_svg]:w-5 [&_svg]:max-h-full [&_svg]:max-w-full"
                      aria-hidden="true"
                      dangerouslySetInnerHTML={{ __html: normalizeInlineSvg(item.iconSvg) }}
                    />
                  ) : (
                    <span className="inline-flex h-5 w-5 shrink-0 items-center justify-center" aria-hidden="true" />
                  )}
                  <span
                    className={`min-w-0 flex-1 truncate ${isCollapsed ? "sr-only" : "block text-left"}`}
                  >
                    {item.label}
                  </span>
                </NavLink>
              ))}
            </nav>
          </div>

          <div className="mt-auto flex w-full min-w-0 max-w-full flex-col gap-3">
            <button
              className={`flex w-full min-w-0 max-w-full items-center gap-2 rounded-full border border-red-800/25 bg-red-600 py-2.5 text-sm font-semibold leading-none text-white shadow-sm transition hover:bg-red-700 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-red-500 active:scale-[0.99] ${isCollapsed ? "justify-center px-2" : "justify-start px-3"}`}
              type="button"
              onClick={onSignOut}
            >
              <span className="inline-flex h-5 w-5 shrink-0 items-center justify-center [&_svg]:block">
                <LogOffIcon />
              </span>
              <span className={`min-w-0 truncate ${isCollapsed ? "sr-only" : "block"}`}>Sign Out</span>
            </button>

            <div
              className={`${isCollapsed ? "hidden" : "block"} min-w-0 max-w-full rounded-xl border border-[var(--admin-border)] bg-white/80 px-3 py-2.5`}
            >
              <p className="m-0 truncate text-sm font-semibold leading-snug text-[var(--admin-text)]">
                {displayNameFromEmail(user?.email)}
              </p>
              <p className="muted small m-0 mt-0.5 break-all leading-snug">{user?.email ?? "Signed in"}</p>
            </div>
          </div>
          </div>
        </aside>

        <button
          className="absolute left-full top-1/2 z-40 flex h-[118px] w-7 -translate-x-1/2 -translate-y-1/2 items-center justify-center rounded-r-xl border-0 bg-white/95 text-lg leading-none text-[color-mix(in srgb, var(--admin-text) 82%, transparent)] shadow-[0_8px_24px_rgba(22,34,42,0.1)] ring-1 ring-[var(--admin-border)] hover:text-[var(--admin-text)] focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--admin-accent)]"
          type="button"
          onClick={onToggleSidebar}
          aria-label={isCollapsed ? "Expand sidebar" : "Collapse sidebar"}
          title={isCollapsed ? "Expand sidebar" : "Collapse sidebar"}
        >
          {isCollapsed ? "›" : "‹"}
        </button>
      </div>

      <section className="min-w-0 p-6 text-[var(--admin-text)]">
        {isDemoAdminUser(user) ? (
          <div
            className="mt-4 rounded-xl border border-[color-mix(in srgb, #b91c1c 35%, var(--admin-border))] bg-[color-mix(in srgb, #fecaca 22%, #ffffff)] px-4 py-3 text-sm leading-relaxed text-[#7f1d1d]"
            role="status"
          >
            <strong>Demo sign-in.</strong> You are not authenticated with Firebase, so database saves will fail with
            &quot;Missing or insufficient permissions&quot;. Sign out and sign in with a real Firebase admin email and
            password.
          </div>
        ) : null}
        <Outlet context={{ user, userProfile }} />
      </section>
    </main>
  );
}

export default AdminLayout;
