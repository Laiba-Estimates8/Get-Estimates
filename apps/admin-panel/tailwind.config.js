/** @type {import('tailwindcss').Config} */
export default {
  content: ["./index.html", "./src/**/*.{js,jsx,ts,tsx}"],
  theme: {
    extend: {
      colors: {
        admin: {
          bgDeep: "var(--admin-bg-deep)",
          bgElevated: "var(--admin-bg-elevated)",
          accent: "var(--admin-accent)",
          accentStrong: "var(--admin-accent-strong)",
          accentSoft: "var(--admin-accent-soft)",
          border: "var(--admin-border)",
          text: "var(--admin-text)",
          textMuted: "var(--admin-text-muted)",
          success: "var(--admin-success)",
          primaryGrStart: "var(--admin-primary-gr-start)",
          primaryGrEnd: "var(--admin-primary-gr-end)",
        },
      },
      borderRadius: {
        adminMd: "var(--admin-radius-md, 12px)",
        adminLg: "var(--admin-radius-lg, 16px)",
      },
      boxShadow: {
        adminCard: "var(--admin-shadow-card)",
      },
    },
  },
  plugins: [],
};

