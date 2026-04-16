import { useEffect, useState } from "react";
import { Navigate, Route, Routes } from "react-router-dom";
import { watchAuth } from "./firebase/auth";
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
import SupportPage from "./pages/SupportPage";
import FabricatorPage from "./pages/FabricatorPage";
import RegisteredUsersPage from "./pages/RegisteredUsersPage";
import UsersPage from "./pages/UsersPage";
import CategoryImageMigrationPage from "./pages/CategoryImageMigrationPage";

const PROJECT_OWNER_UID = "s2agUHKHhqgYRK8RVCRP60Axqvk2";

function App() {
  const [user, setUser] = useState(undefined);

  useEffect(() => {
    const unsubscribe = watchAuth((nextUser) => {
      setUser(nextUser ?? null);
    });
    return unsubscribe;
  }, []);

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
            <AdminLayout user={user} />
          </ProtectedRoute>
        }
      >
        <Route index element={<DashboardPage />} />
        <Route path="inspiration-gallery" element={<InspirationGalleryManagePage />} />
        <Route path="pricing-of-material" element={<PricingsPage />} />
        <Route path="bid-eye" element={<BidsPage />} />
        <Route path="messages" element={<MessagesPage />} />
        <Route path="vetting-request" element={<VettingRequestPage />} />
        <Route path="contact-request" element={<ContactRequestPage />} />
        <Route path="social-media-tracking" element={<SocialMediaTrackingPage />} />
        <Route path="chat-support" element={<SupportPage />} />
        <Route path="fabricator" element={<FabricatorPage />} />
        <Route
          path="users"
          element={user?.uid === PROJECT_OWNER_UID ? <UsersPage /> : <Navigate to="/" replace />}
        />
        <Route
          path="tools/category-image-migration"
          element={
            user?.uid === PROJECT_OWNER_UID ? (
              <CategoryImageMigrationPage />
            ) : (
              <Navigate to="/" replace />
            )
          }
        />
        <Route path="registered-users" element={<RegisteredUsersPage />} />
        <Route path="homeowner/:categoryId" element={<HomeownerCategoryModulePage />} />
      </Route>

      <Route path="*" element={<Navigate to={user ? "/" : "/login"} replace />} />
    </Routes>
  );
}

export default App;
