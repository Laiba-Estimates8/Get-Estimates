# Vetting Requests Module

## Purpose
Vetting request creation, assignment, and tracking.

## Access by Role
- **QC**: Create vetting requests, assign to Vetting Officers
- **Vetting Officer**: View assigned requests, complete inspections

## Features
- Create vetting requests from FSE reports or bids
- Assign to Vetting Officers
- Queue management for Vetting Officers
- Status tracking (Pending → In Progress → Completed)

## Firestore Collections
- `vetting_requests` - All vetting requests
  - Fields: id, taskId/leadId, assignedTo, status, createdAt, completedAt, etc.
