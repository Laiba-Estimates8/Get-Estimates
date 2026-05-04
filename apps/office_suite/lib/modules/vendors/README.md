# Vendor Database Module

## Purpose
Vendor profile management and KYC document processing.

## Access by Role
- **QC**: Full access - create, update, process KYC, manage vendor profiles
- **Super Admin**: View all vendors

## Features
- Vendor profile creation
- KYC document upload and verification
- Vendor status tracking (Pending → Verified → Rejected)
- Vendor search and filtering

## Firestore Collections
- `vendors` - All vendor profiles
  - Fields: id, name, contact, kycDocuments, status, verifiedAt, etc.
