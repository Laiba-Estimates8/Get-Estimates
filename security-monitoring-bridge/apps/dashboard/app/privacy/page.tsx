import type { Metadata } from 'next';
import Link from 'next/link';

export const metadata: Metadata = {
  title: 'Privacy Policy | Get Estimates Monitoring',
  description: 'Privacy Policy for Get Estimates mobile application error monitoring system',
};

const LAST_UPDATED = 'June 22, 2025';
const CONTACT_EMAIL = 'privacy@getestimates.pk';

export default function PrivacyPolicy() {
  return (
    <div className="min-h-screen bg-gray-50 py-12 px-4">
      <div className="max-w-3xl mx-auto">
        {/* Header */}
        <div className="mb-8">
          <Link href="/" className="text-sm text-blue-600 hover:underline mb-4 inline-block">
            ← Back to Dashboard
          </Link>
          <h1 className="text-3xl font-bold text-gray-900">Privacy Policy</h1>
          <p className="text-sm text-gray-500 mt-2">
            Get Estimates — Error Monitoring System &nbsp;|&nbsp; Last updated: {LAST_UPDATED}
          </p>
        </div>

        <div className="bg-white rounded-xl shadow-sm border border-gray-200 p-8 space-y-8 text-gray-700 leading-relaxed">

          {/* 1. Introduction */}
          <section>
            <h2 className="text-xl font-semibold text-gray-900 mb-3">1. Introduction</h2>
            <p>
              Get Estimates (&quot;we&quot;, &quot;us&quot;, &quot;our&quot;) operates the Get Estimates mobile applications
              (homeowner and fabricator apps) and associated monitoring infrastructure. This Privacy
              Policy explains how our error monitoring system collects, uses, stores, and protects
              technical diagnostic data transmitted from your device.
            </p>
          </section>

          {/* 2. What We Collect */}
          <section>
            <h2 className="text-xl font-semibold text-gray-900 mb-3">2. What Data We Collect</h2>
            <p className="mb-3">
              Our error monitoring SDK automatically collects the following <strong>technical
              diagnostic data</strong> when an error or crash occurs:
            </p>
            <ul className="list-disc list-inside space-y-1 ml-2">
              <li>Error message and type (e.g. &quot;NetworkException&quot;)</li>
              <li>Stack trace — the technical location of the error in code</li>
              <li>App version and operating system version</li>
              <li>Anonymous device identifier (randomly generated, not linked to your identity)</li>
              <li>Error severity level (low / medium / high / critical)</li>
              <li>Timestamp of the error</li>
            </ul>
            <p className="mt-3 text-sm bg-green-50 border border-green-200 rounded-lg p-3">
              <strong>What we do NOT collect:</strong> phone numbers, email addresses, payment
              information, location data, contacts, photos, or any personally identifiable
              information. Our system automatically strips any PII detected in error messages
              before storage.
            </p>
          </section>

          {/* 3. How We Use It */}
          <section>
            <h2 className="text-xl font-semibold text-gray-900 mb-3">3. How We Use This Data</h2>
            <p>We use diagnostic data exclusively to:</p>
            <ul className="list-disc list-inside space-y-1 ml-2 mt-2">
              <li>Identify and fix application errors and crashes</li>
              <li>Monitor app stability and performance</li>
              <li>Alert developers to critical issues in real time</li>
              <li>Improve app quality across updates</li>
            </ul>
            <p className="mt-3">
              We do not use this data for advertising, profiling, or any purpose unrelated to
              technical diagnostics and app improvement.
            </p>
          </section>

          {/* 4. Data Storage */}
          <section>
            <h2 className="text-xl font-semibold text-gray-900 mb-3">4. Data Storage &amp; Security</h2>
            <ul className="list-disc list-inside space-y-2 ml-2">
              <li>
                <strong>Storage:</strong> Error data is stored in Google Cloud Firestore
                (us-central1 region) protected by Google&apos;s enterprise security controls.
              </li>
              <li>
                <strong>Encryption:</strong> All data is encrypted at rest (AES-256) and in
                transit (TLS 1.2+).
              </li>
              <li>
                <strong>Access control:</strong> Only authorized Get Estimates developers can
                access error data. Access is protected by server-side dashboard session
                authentication and backend API validation.
              </li>
              <li>
                <strong>Retention:</strong> Error records are retained for 90 days and then
                automatically deleted.
              </li>
              <li>
                <strong>Backups:</strong> Automated daily backups with 30-day retention.
              </li>
            </ul>
          </section>

          {/* 5. Data Sharing */}
          <section>
            <h2 className="text-xl font-semibold text-gray-900 mb-3">5. Data Sharing</h2>
            <p>
              We do <strong>not</strong> sell, rent, or share diagnostic data with third parties.
              We use the following sub-processors:
            </p>
            <div className="mt-3 overflow-x-auto">
              <table className="w-full text-sm border border-gray-200 rounded-lg overflow-hidden">
                <thead className="bg-gray-50">
                  <tr>
                    <th className="text-left px-4 py-2 font-medium">Processor</th>
                    <th className="text-left px-4 py-2 font-medium">Purpose</th>
                    <th className="text-left px-4 py-2 font-medium">Location</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-gray-100">
                  <tr>
                    <td className="px-4 py-2">Google Cloud (Firestore, Cloud Run)</td>
                    <td className="px-4 py-2">Error storage &amp; backend hosting</td>
                    <td className="px-4 py-2">USA</td>
                  </tr>
                  <tr>
                    <td className="px-4 py-2">Vercel</td>
                    <td className="px-4 py-2">Dashboard hosting</td>
                    <td className="px-4 py-2">USA / Edge</td>
                  </tr>
                </tbody>
              </table>
            </div>
          </section>

          {/* 6. Your Rights */}
          <section>
            <h2 className="text-xl font-semibold text-gray-900 mb-3">6. Your Rights</h2>
            <p>Since we collect only anonymous technical data, it cannot be linked back to you as
            an individual. However, you may:</p>
            <ul className="list-disc list-inside space-y-1 ml-2 mt-2">
              <li>
                <strong>Opt out of error reporting</strong> — contact us and we will exclude your
                device&apos;s anonymous identifier from collection.
              </li>
              <li>
                <strong>Request data deletion</strong> — any records associated with your device ID
                can be deleted upon request.
              </li>
            </ul>
          </section>

          {/* 7. Security Measures */}
          <section>
            <h2 className="text-xl font-semibold text-gray-900 mb-3">7. Security Measures</h2>
            <ul className="list-disc list-inside space-y-1 ml-2">
              <li>HMAC-SHA256 request signing for all mobile SDK communications</li>
              <li>API key authentication with regular key rotation</li>
              <li>Automatic PII redaction before data reaches our servers</li>
              <li>Rate limiting to prevent abuse</li>
              <li>Distributed and bounded local rate limiting to reduce abuse</li>
              <li>Security event monitoring and alerting</li>
            </ul>
          </section>

          {/* 8. Contact */}
          <section>
            <h2 className="text-xl font-semibold text-gray-900 mb-3">8. Contact Us</h2>
            <p>
              For any privacy-related questions, requests, or concerns:
            </p>
            <p className="mt-2">
              <strong>Email:</strong>{' '}
              <a href={`mailto:${CONTACT_EMAIL}`} className="text-blue-600 hover:underline">
                {CONTACT_EMAIL}
              </a>
            </p>
            <p>
              <strong>Website:</strong>{' '}
              <a href="https://getestimates.pk" className="text-blue-600 hover:underline">
                getestimates.pk
              </a>
            </p>
          </section>

          {/* 9. Changes */}
          <section>
            <h2 className="text-xl font-semibold text-gray-900 mb-3">9. Changes to This Policy</h2>
            <p>
              We may update this policy as our monitoring practices evolve. Material changes will
              be communicated through app update release notes. The &quot;Last updated&quot; date at the
              top of this page always reflects the most recent revision.
            </p>
          </section>

        </div>

        <p className="text-center text-xs text-gray-400 mt-8">
          © {new Date().getFullYear()} Get Estimates. All rights reserved.
        </p>
      </div>
    </div>
  );
}
