import { useEffect, useState } from "react";
import { Navigate, Route, Routes } from "react-router-dom";
import "./App.css";
import { watchAuth } from "./firebase/auth";
import AdminLayout from "./components/AdminLayout";
import ProtectedRoute from "./components/ProtectedRoute";
import DashboardPage from "./pages/DashboardPage";
import GalleryPage from "./pages/GalleryPage";
import InspirationGalleryManagePage from "./pages/InspirationGalleryManagePage";
import HomeownerCategoryModulePage from "./pages/HomeownerCategoryModulePage";
import LoginPage from "./pages/LoginPage";
import PricingsPage from "./pages/PricingsPage";
import BidsPage from "./pages/BidsPage";
import VettingRequestPage from "./pages/VettingRequestPage";
import ContactRequestPage from "./pages/ContactRequestPage";
import SupportPage from "./pages/SupportPage";
import FabricatorPage from "./pages/FabricatorPage";
import RegisteredUsersPage from "./pages/RegisteredUsersPage";
import UsersPage from "./pages/UsersPage";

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
      <main className="screen-center">
        <p className="muted">Checking admin session...</p>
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
        <Route path="app-pictures" element={<GalleryPage />} />
        <Route path="inspiration-gallery" element={<InspirationGalleryManagePage />} />
        <Route path="pricing-of-material" element={<PricingsPage />} />
        <Route path="bid-eye" element={<BidsPage />} />
        <Route path="vetting-request" element={<VettingRequestPage />} />
        <Route path="contact-request" element={<ContactRequestPage />} />
        <Route path="chat-support" element={<SupportPage />} />
        <Route path="fabricator" element={<FabricatorPage />} />
        <Route
          path="users"
          element={user?.uid === PROJECT_OWNER_UID ? <UsersPage /> : <Navigate to="/" replace />}
        />
        <Route path="registered-users" element={<RegisteredUsersPage />} />
        <Route path="homeowner/:categoryId" element={<HomeownerCategoryModulePage />} />
      </Route>

      <Route path="*" element={<Navigate to={user ? "/" : "/login"} replace />} />
    </Routes>
  );
}

export default App;
