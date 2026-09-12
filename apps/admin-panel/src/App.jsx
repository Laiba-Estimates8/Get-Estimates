import { lazy, Suspense, useEffect, useState } from "react";
import { doc, getDoc } from "firebase/firestore";
import { Navigate, Route, Routes } from "react-router-dom";
import { watchAuth } from "./firebase/auth";
import { db } from "./firebase/config";
import AdminLayout from "./components/AdminLayout";
import ProtectedRoute from "./components/ProtectedRoute";
import LoginPage from "./pages/LoginPage";

const DashboardPage = lazy(() => import("./pages/DashboardPage"));
const PushNotificationsPage = lazy(() => import("./pages/PushNotificationsPage"));
const InstantEstimationPage = lazy(() => import("./pages/InstantEstimationPage"));
const GaugeCalculatorPage = lazy(() => import("./pages/GaugeCalculatorPage"));
const InspirationGalleryManagePage = lazy(() => import("./pages/InspirationGalleryManagePage"));
const HomeownerCategoryModulePage = lazy(() => import("./pages/HomeownerCategoryModulePage"));
const PricingsPage = lazy(() => import("./pages/PricingsPage"));
const BidsPage = lazy(() => import("./pages/BidsPage"));
const MessagesPage = lazy(() => import("./pages/MessagesPage"));
const VettingRequestPage = lazy(() => import("./pages/VettingRequestPage"));
const ContactRequestPage = lazy(() => import("./pages/ContactRequestPage"));
const SocialMediaTrackingPage = lazy(() => import("./pages/SocialMediaTrackingPage"));
const QrCodeTrackingPage = lazy(() => import("./pages/QrCodeTrackingPage"));
const SupportPage = lazy(() => import("./pages/SupportPage"));
const FabricatorPage = lazy(() => import("./pages/FabricatorPage"));
const RegisteredUsersPage = lazy(() => import("./pages/RegisteredUsersPage"));
const UsersPage = lazy(() => import("./pages/UsersPage"));
const BlogPostsPage = lazy(() => import("./pages/BlogPostsPage"));
const CategoryImageMigrationPage = lazy(() => import("./pages/CategoryImageMigrationPage"));
const DraftModule = lazy(() => import("./components/DraftModule"));
const TrashPage = lazy(() => import("./pages/TrashPage"));
const HomeownerPurchaseOrdersPage = lazy(() => import("./pages/HomeownerPurchaseOrdersPage"));

const PROJECT_OWNER_UID = "s2agUHKHhqgYRK8RVCRP60Axqvk2";

function normalizeRoleKey(value) {
  return String(value ?? "")
    .trim()
    .toLowerCase()
    .replace(/[_\s-]/g, "");
}

function userHasAnyRole(userProfile, roleKeys) {
  const wanted = new Set(roleKeys);
  const primary = normalizeRoleKey(userProfile?.role);
  if (wanted.has(primary)) return true;
  const roles = Array.isArray(userProfile?.roles) ? userProfile.roles : [];
  return roles.some((role) => wanted.has(normalizeRoleKey(role)));
}

function FullAdminRoute({ user, userProfile, children }) {
  if (
    user?.uid === PROJECT_OWNER_UID ||
    userHasAnyRole(userProfile, [
      "admin",
      "superadmin",
      "support",
      "mag",
      "magmanager",
    ]) ||
    userProfile?.isAdmin === true
  ) {
    return children;
  }
  if (userHasAnyRole(userProfile, ["socialreporter"])) {
    return <Navigate to="/social-media-tracking" replace />;
  }
  return <Navigate to="/login" replace />;
}

function PaymentReviewRoute({ user, userProfile, children }) {
  if (
    user?.uid === PROJECT_OWNER_UID ||
    userProfile?.isAdmin === true ||
    userHasAnyRole(userProfile, [
      "superadmin",
      "super_admin",
      "cto",
      "operationsmanager",
      "admin",
      "financeaccounts",
    ])
  ) {
    return children;
  }
  return <Navigate to="/" replace />;
}

function App() {
  const [user, setUser] = useState(undefined);
  const [userProfile, setUserProfile] = useState(null);
  const [profileLoading, setProfileLoading] = useState(false);

  useEffect(() => {
    const unsubscribe = watchAuth((nextUser) => {
      setUser(nextUser ?? null);
    });
    return unsubscribe;
  }, []);

  useEffect(() => {
    let cancelled = false;
    if (!user?.uid) {
      Promise.resolve().then(() => {
        if (!cancelled) {
          setUserProfile(null);
          setProfileLoading(false);
        }
      });
      return () => {
        cancelled = true;
      };
    }
    Promise.resolve().then(() => {
      if (!cancelled) setProfileLoading(true);
    });
    getDoc(doc(db, "users", user.uid))
      .then((snap) => {
        if (!cancelled) {
          setUserProfile(snap.exists() ? snap.data() : null);
        }
      })
      .catch(() => {
        if (!cancelled) setUserProfile(null);
      })
      .finally(() => {
        if (!cancelled) setProfileLoading(false);
      });
    return () => {
      cancelled = true;
    };
  }, [user?.uid]);

  if (user === undefined) {
    return (
      <main className="flex min-h-screen items-center justify-center bg-[var(--admin-bg-deep)]">
        <div
          className="h-10 w-10 animate-spin rounded-full border-2 border-[var(--admin-border)] border-t-[var(--admin-accent)]"
          role="status"
          aria-busy="true"
          aria-label="Loading"
        />
        <span className="sr-only">Checking admin session</span>
      </main>
    );
  }

  if (user && profileLoading) {
    return (
      <main className="flex min-h-screen items-center justify-center bg-[var(--admin-bg-deep)]">
        <div
          className="h-10 w-10 animate-spin rounded-full border-2 border-[var(--admin-border)] border-t-[var(--admin-accent)]"
          role="status"
          aria-busy="true"
          aria-label="Loading"
        />
        <span className="sr-only">Loading profile</span>
      </main>
    );
  }

  return (
    <Suspense
      fallback={
        <main className="flex min-h-screen items-center justify-center bg-[var(--admin-bg-deep)]">
          <div
            className="h-10 w-10 animate-spin rounded-full border-2 border-[var(--admin-border)] border-t-[var(--admin-accent)]"
            role="status"
            aria-label="Loading page"
          />
        </main>
      }
    >
      <Routes>
      <Route
        path="/login"
        element={user ? <Navigate to="/" replace /> : <LoginPage />}
      />

      <Route
        path="/"
        element={
          <ProtectedRoute user={user}>
            <AdminLayout user={user} userProfile={userProfile} />
          </ProtectedRoute>
        }
      >
        <Route
          index
          element={
            userHasAnyRole(userProfile, ["socialreporter"]) ? (
              <Navigate to="/social-media-tracking" replace />
            ) : (
              <DashboardPage />
            )
          }
        />
        <Route
          path="inspiration-gallery"
          element={
            <FullAdminRoute user={user} userProfile={userProfile}>
              <InspirationGalleryManagePage />
            </FullAdminRoute>
          }
        />
        <Route
          path="drafts"
          element={
            <FullAdminRoute user={user} userProfile={userProfile}>
              <DraftModule />
            </FullAdminRoute>
          }
        />
        <Route
          path="trash"
          element={
            <FullAdminRoute user={user} userProfile={userProfile}>
              <TrashPage />
            </FullAdminRoute>
          }
        />
        <Route
          path="instant-estimation"
          element={
            <FullAdminRoute user={user} userProfile={userProfile}>
              <InstantEstimationPage />
            </FullAdminRoute>
          }
        />
        <Route
          path="pricing-v2"
          element={
            <FullAdminRoute user={user} userProfile={userProfile}>
              <PricingsPage />
            </FullAdminRoute>
          }
        />
        <Route
          path="gauge-calculator"
          element={user?.uid === PROJECT_OWNER_UID || userHasAnyRole(userProfile, ['admin', 'superadmin', 'support', 'cto'])
            ? <GaugeCalculatorPage /> : <Navigate to="/" replace />}
        />
        <Route
          path="homeowner-payments"
          element={
            <PaymentReviewRoute user={user} userProfile={userProfile}>
              <HomeownerPurchaseOrdersPage />
            </PaymentReviewRoute>
          }
        />
        <Route
          path="bid-eye"
          element={
            <FullAdminRoute user={user} userProfile={userProfile}>
              <BidsPage />
            </FullAdminRoute>
          }
        />
        <Route path="push-notifications" element={<Navigate to="/notifications" replace />} />
        <Route
          path="professional-notifications"
          element={
            <FullAdminRoute user={user} userProfile={userProfile}>
              <Navigate to="/notifications?audience=professional" replace />
            </FullAdminRoute>
          }
        />
        <Route
          path="notifications"
          element={
            <FullAdminRoute user={user} userProfile={userProfile}>
              <PushNotificationsPage />
            </FullAdminRoute>
          }
        />
        <Route
          path="messages"
          element={
            <FullAdminRoute user={user} userProfile={userProfile}>
              <MessagesPage />
            </FullAdminRoute>
          }
        />
        <Route
          path="vetting-request"
          element={
            <FullAdminRoute user={user} userProfile={userProfile}>
              <VettingRequestPage />
            </FullAdminRoute>
          }
        />
        <Route
          path="contact-request"
          element={
            <FullAdminRoute user={user} userProfile={userProfile}>
              <ContactRequestPage />
            </FullAdminRoute>
          }
        />
        <Route
          path="blog-posts"
          element={
            <FullAdminRoute user={user} userProfile={userProfile}>
              <BlogPostsPage />
            </FullAdminRoute>
          }
        />
        <Route
          path="social-media-tracking"
          element={
            <SocialMediaTrackingPage />
          }
        />
        <Route
          path="qr-code-tracking"
          element={
            <FullAdminRoute user={user} userProfile={userProfile}>
              <QrCodeTrackingPage />
            </FullAdminRoute>
          }
        />
        <Route
          path="chat-support"
          element={
            <FullAdminRoute user={user} userProfile={userProfile}>
              <SupportPage />
            </FullAdminRoute>
          }
        />
        <Route
          path="fabricator"
          element={
            <FullAdminRoute user={user} userProfile={userProfile}>
              <FabricatorPage />
            </FullAdminRoute>
          }
        />
        <Route
          path="users"
          element={
            user?.uid === PROJECT_OWNER_UID ? (
              <FullAdminRoute user={user} userProfile={userProfile}>
                <UsersPage />
              </FullAdminRoute>
            ) : (
              <Navigate to="/" replace />
            )
          }
        />
        <Route
          path="tools/category-image-migration"
          element={
            user?.uid === PROJECT_OWNER_UID ? (
              <FullAdminRoute user={user} userProfile={userProfile}>
                <CategoryImageMigrationPage />
              </FullAdminRoute>
            ) : (
              <Navigate to="/" replace />
            )
          }
        />
        <Route
          path="registered-users"
          element={
            <FullAdminRoute user={user} userProfile={userProfile}>
              <RegisteredUsersPage />
            </FullAdminRoute>
          }
        />
        <Route
          path="homeowner/:categoryId"
          element={
            <FullAdminRoute user={user} userProfile={userProfile}>
              <HomeownerCategoryModulePage />
            </FullAdminRoute>
          }
        />
      </Route>

      <Route path="*" element={<Navigate to={user ? "/" : "/login"} replace />} />
      </Routes>
    </Suspense>
  );
}

export default App;
