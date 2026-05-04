# Reports Module

## Purpose
Vetting reports and system-wide reporting.

## Access by Role
- **Vetting Officer**: Generate vetting reports (PDF/physical)
- **QC**: View all reports
- **Super Admin**: View all reports

## Features
- Digital inspection form (measurements, AR data, structural notes)
- Generate PDF reports
- Print physical reports
- Report history and search

## Firestore Collections
- `reports` - All vetting reports
  - Fields: id, vettingRequestId, measurements, notes, pdfUrl, createdAt, etc.
