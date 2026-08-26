# Architect Verification Credential Owner Upload

## Problem

Newly authenticated Architects received `firebase_storage/unauthorized` while uploading the credential required to obtain their Architect role. The Storage path required an existing Architect role, creating a circular dependency.

## Contract Change

- Permit create and update only when the authenticated uid matches `architects/credentials/{uid}/...`.
- Keep the existing 10 MB limit.
- Keep uploads restricted to PDFs and images.
- Keep reads and deletes limited to the owner or authorized review staff.

## Security Boundary

Owning a credential file does not grant an Architect role or approval. Firestore verification status and role assignment remain protected by their existing reviewer-controlled contracts.

## Verification

- Run the shared Firebase rules test suite.
- Deploy Storage rules only.
- Submit an Architect verification image from an authenticated target device.
