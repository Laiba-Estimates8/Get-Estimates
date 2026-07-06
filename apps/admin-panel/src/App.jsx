import { useEffect, useState } from "react";
import { doc, getDoc } from "firebase/firestore";
import { Navigate, Route, Routes } from "react-router-dom";
import { watchAuth } from "./firebase/auth";
import { db } from "./firebase/config";
import AdminLayout from "./components/AdminLayout";
import ProtectedRoute from "./components/ProtectedRoute";
import DashboardPage from "./pages/DashboardPage";
import InspirationGalleryManagePage from "./pages/InspirationGalleryManagePage";
import HomeownerCategoryModulePage from "./pages/HomeownerCategoryModulePage";
import LoginPage from "./pages/LoginPage";
import PricingsPage from "./pages/PricingsPage";
import BidsPage from "./pages/BidsPage";
import MessagesPage from "./pages/MessagesPage";
import VettingRequestPage from "./pages/VettingRequestPage";
import ContactRequestPage from "./pages/ContactRequestPage";
import SocialMediaTrackingPage from "./pages/SocialMediaTrackingPage";
import QrCodeTrackingPage from "./pages/QrCodeTrackingPage";
import SupportPage from "./pages/SupportPage";
import FabricatorPage from "./pages/FabricatorPage";
import RegisteredUsersPage from "./pages/RegisteredUsersPage";
import UsersPage from "./pages/UsersPage";
import BlogPostsPage from "./pages/BlogPostsPage";
import CategoryImageMigrationPage from "./pages/CategoryImageMigrationPage";
import DraftModule from "./components/DraftModule";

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
          path="pricing-v2"
          element={
            <FullAdminRoute user={user} userProfile={userProfile}>
              <PricingsPage />
            </FullAdminRoute>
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
          path="homeowner/safety_grills"
          element={<Navigate to="/homeowner/railings_grills" replace />}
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
  );
}

export default App;
