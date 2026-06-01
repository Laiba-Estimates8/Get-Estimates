# Data Handling & Security

## Data Classification

| Data Type | Classification | Storage | Retention |
|-----------|----------------|---------|-----------|
| Email / Phone | PII | Firebase Auth | Until deletion |
| Project Images | Sensitive | Cloud Storage | Until deletion |
| Estimates | Sensitive | Firestore | Until deletion |
| Analytics | Non-PII | Firebase Analytics | 60 days |
| Crash Reports | Non-PII | Crashlytics | 90 days |

## User Data Deletion

Users can request account deletion via:
1. App Settings → Account → Delete Account
2. Email to support@getestimates.pk with user ID

**Process:**
- Soft delete: User doc marked with `pending_deletion: true`
- Grace period: 7 days (user can cancel)
- Hard delete: Firebase Admin SDK deletes all user data:
  - Firebase Auth user
  - Firestore user doc + projects + estimates
  - Cloud Storage files (images, PDFs)

## Admin Data Governance

Admin-only fields in Firestore (not accessible to homeowners):
- `adminNotes` (projects)
- `costAnalysis` (products)
- `internalTags` (designs)

Admin uploads require:
- Verified email in isAdminOrSupport() function
- Encrypted admin API key (server-side)
- Audit log of all admin writes

## Security Headers

API calls use:
- HTTPS/TLS 1.2+ (enforced by Firebase)
- Content Security Policy (server-side)
- CORS: get-estimates-pk.firebasestorage.app domain only

## Encryption

- **In Transit**: HTTPS (TLS 1.2+)
- **At Rest**: Google Cloud default encryption (AES-256)
- **User Consent**: Explicit opt-in for location + analytics

## GDPR / Privacy Compliance

### Lawful Basis

- **Contract**: Service delivery (estimates, designs)
- **Consent**: Location, analytics, marketing comms
- **Legitimate Interest**: App security, fraud prevention

### Rights Implemented

- Right to Access: App exports all user data (via Settings)
- Right to Deletion: 7-day soft delete grace period
- Right to Portability: Data export available (JSON format)
- Right to Withdraw Consent: Disable location/analytics in Settings

### Data Processing Agreement

Third-party processors:
- Google Cloud (Firestore, Storage, Auth)
- Firebase Analytics
- Firebase Crashlytics

All processors certified under appropriate data protection frameworks.

## Testing & QA

Before production release:
- [ ] Verify data encryption in transit (HTTPS check)
- [ ] Test user data deletion (7-day flow)
- [ ] Test privacy settings (location, analytics toggle)
- [ ] Confirm GDPR doc links in app
- [ ] Audit admin access logs

## Contact

Data Protection Officer: support@getestimates.pk  
Privacy concerns: support@getestimates.pk
