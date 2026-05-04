# Customer Tickets Module

## Purpose
Customer support ticket management.

## Access by Role
- **CX**: Full access - create, respond, close tickets
- **Super Admin**: View all tickets

## Features
- Create support tickets
- Live chat integration
- Ticket status tracking (Open → In Progress → Resolved → Closed)
- Active bid monitoring
- Customer communication logs

## Firestore Collections
- `tickets` - All support tickets
  - Fields: id, customerId, subject, status, messages, assignedTo, createdAt, etc.
