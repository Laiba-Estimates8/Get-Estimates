# Missing Designer projects audit - 5 September 2026

## Result
My Projects is empty because the currently signed-in account has no architectWorkspace project records. Its uploaded project images still exist in Cloud Storage. No cloud data was modified during this audit.

## Storage mapping
- Authoritative project records: Firestore users/{uid}.architectWorkspace.projects (array).
- Public projection: architect_public_profiles/{uid}.projects; derived from the user workspace.
- Upload receipts: users/{uid}/designerProjectUploadReceipts/{operationId} for the newer durable uploader.
- Image files: Storage architect_projects/{uid}/... . These are not standalone Firestore project records.
- Offline cache: account-scoped architectWorkspace.v2 keys in app preferences, including architectProjects.

## Verified account evidence
UID: 4JQl6U9FrHOnxPiwptk5pCNxPRX2.
- users document exists, created 3 September 2026; architectWorkspace is absent.
- Public profile has zero projects and zero portfolio items.
- Zero upload receipts, with no additional page.
- No project cache keys on the connected device; its active workspace UID matches the audited account.
- Exact and common local/international phone-format matches returned only this user record.
- roles includes both fabricator and architect. The primary role is fabricator; this does not by itself explain the missing workspace.
- Ten image objects exist under architect_projects/4JQl6U9FrHOnxPiwptk5pCNxPRX2/, uploaded on 3 September between 10:36:58 and 10:44:55 UTC. All fit in the returned page. Ten images does not mean ten projects.

## Why the screen is empty
The page loads the current user's workspace array and filters active/closed statuses. There are no project records to filter. It does not reconstruct projects from Storage objects.

The older workspace implementation at bdb6340b wrote a local cache and caught cloud-save exceptions without surfacing them. The supplied earlier Flutter output records an uninstall/reinstall after a signing-certificate mismatch, which removes local app data. A failed earlier cloud save followed by local-cache removal is consistent with the evidence, but the exact historical write failure or deletion is not proven by the current snapshots.

## Recovery limits
Image files are available. Original titles, descriptions, statuses and grouping are not recoverable from the audited project records because those records are absent. A missing project name or prior account information can narrow further investigation. Do not create guessed projects or import images into arbitrary accounts.

## Audit limitations
The code graph was unavailable; relevant read/write, public-projection and filter source paths were inspected directly. This was a targeted account audit, not a scan of all customers or historical Firestore backups.
