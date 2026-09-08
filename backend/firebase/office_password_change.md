# Office Suite employee password changes

Status (2026-09-08): Office Suite Hosting and root Firestore rules deployed.
Live read-only verification now confirms the function is ACTIVE and its Cloud Run
service has the standard allUsers roles/run.invoker binding. The earlier platform
IAM blocker has been resolved externally; this change did not modify IAM.
Firebase Auth and Super Admin/CTO/HR checks inside the callable protect changes.
The HR permission update is deployed to both the callable and Office Suite Hosting.
An unauthenticated live request correctly returns UNAUTHENTICATED (HTTP 401).
No live password was changed during testing; HR authorization is covered by automated tests.

Employees > employee menu > Change password is available to Super Admin, CTO, and HR.
The administrator supplies their own current password, the employee's new password,
and confirmation. No password-reset email is sent.

The `changeOfficeEmployeePassword` callable in `us-central1` verifies a recent
authentication (five minutes), the caller's active Super Admin, CTO, or HR profile and unrevoked
Auth account, and the target's active Office Suite profile and password provider.
Passwords require 8–128 characters, uppercase, lowercase, a number, and a non-whitespace special character. Passwords
are preserved exactly, including intentional spaces. Other staff roles cannot call
this operation. This relies on the existing root-authoritative users role policy.

The feature is online-only: credentials are never cached, queued, or included in
Cubit state, logs or audit documents. Current administrator credentials go only to
Firebase Auth reauthentication. Only the target UID and new password go to the callable.

## Audit contract

`office_security_audit/{autoId}` is server-only under root `firestore.rules`.
Clients, including administrators, cannot read, create, update or delete records.
Authorized Firebase console/IAM operators can inspect records manually.

- `action`: `office_password_change`
- `actorUid`, `actorEmail`, `actorRoles`: authenticated administrator identity
- `targetUid`, `targetEmail`: employee identity from Firebase Auth
- `createdAt`: server timestamp before attempting the password update
- `completedAt`: server timestamp on the terminal audit write
- `status`: `started`, `update_unconfirmed`, `completed`, or `password_changed_session_revocation_pending`
- `sessionsRevoked`: boolean after successful password update

Audit creation must succeed before Auth is changed. Auth errors record
`update_unconfirmed`, since a transport error can occur after a committed update.
If final audit writing fails, the initial record remains `started` and the client
receives `auditRecorded: false`; a started record alone does not prove a change.
If refresh-token revocation fails after the password changes, the response reports
success with `sessionsRevoked: false`. Existing ID tokens can remain valid until
expiry; this is not immediate disconnection. Lost responses require checking the
audit/Auth state before retrying. Password values and raw provider errors are never
written to the audit trail.

## Shared backend review and rollout

The release used a temporary package containing only the tested compiled handler
and Firebase initialization. This avoided an unrelated missing
`WHATCHIMP_WEBHOOK_SECRET` in the full index, without changing that integration.
The function retained the root codebase `getestimates-backend`. The first
isolated attempt hit a transient Runtime Config error; the retry created the
function and released rules, then IAM assignment failed with the permission above.
Hosting deployed successfully through the root `hosting:office-suite` target.

Root `firebase.json` already points to `backend/firebase/functions`; `.firebaserc`
maps Office Suite hosting to `os-getestimates-pk`. No new indexes, Storage paths,
Storage policies or bootstrap files are required. Root Firestore policy explicitly
denies client access to this collection. Existing employee data contracts are unchanged.

Deploy the callable and root rules before releasing the Office Suite web build.
Verify with a dedicated test staff account; do not test against an employee's real
password. The feature can be rolled back by removing the UI/function while retaining
audit evidence. Authentication changes already performed are not rolled back.
