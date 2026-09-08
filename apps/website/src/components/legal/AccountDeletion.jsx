export function AccountDeletion() {
  return (
    <div className="legal-page">
      <div className="legal-page__container">
        <div className="legal-page__header">
          <h1 className="legal-page__title">Delete Your Get Estimates Account</h1>
          <p className="legal-page__subtitle">For Homeowner, Designer and Fabricator accounts</p>
        </div>

        <div className="legal-page__content">
          <section className="legal-section">
            <h2 className="legal-section__title">Delete your account in the app</h2>
            <ol className="legal-list">
              <li>Sign in to the Get Estimates app.</li>
              <li>Open Profile, then Settings.</li>
              <li>Select Delete Account and confirm the request.</li>
            </ol>
            <p>
              Your account enters a seven-day recovery period. Signing in again during that period
              cancels the request. After seven days, deletion is processed automatically.
            </p>
          </section>

          <section className="legal-section">
            <h2 className="legal-section__title">Request deletion without app access</h2>
            <p>
              Email <a href="mailto:hello@getestimates.pk?subject=Account%20deletion%20request">hello@getestimates.pk</a> from
              the email address connected to your account. Include your name, account role and phone
              number. We may ask you to verify ownership before scheduling deletion.
            </p>
          </section>

          <section className="legal-section">
            <h2 className="legal-section__title">What is deleted</h2>
            <p>
              We delete your sign-in account, profile and verification data, private project data,
              messages, support records, story activity, device tokens and private uploaded files.
            </p>
          </section>

          <section className="legal-section">
            <h2 className="legal-section__title">Limited retention</h2>
            <p>
              Transaction and security records may be retained where required for fraud prevention,
              accounting, dispute handling or legal compliance. Public designs already published to
              the inspiration catalog and their media may be retained for up to 90 days to protect
              active customer references and complete moderation review, then are automatically deleted.
            </p>
          </section>
        </div>
      </div>
    </div>
  );
}
