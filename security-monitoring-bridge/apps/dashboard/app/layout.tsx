import type { Metadata, Viewport } from 'next';
import './globals.css';

export const metadata: Metadata = {
  title: 'Error Monitoring Dashboard | Get Estimates',
  description: 'Real-time error monitoring, tracking, and analytics for mobile apps',
};

export const viewport: Viewport = {
  width: 'device-width',
  initialScale: 1,
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en" className="scroll-smooth">
      <head>
        <meta charSet="utf-8" />
        <meta name="theme-color" content="#ffffff" />
      </head>
      <body className="font-sans antialiased bg-gradient-to-br from-slate-50 via-white to-slate-50">
        {children}
      </body>
    </html>
  );
}
