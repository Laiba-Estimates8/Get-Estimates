# Leads Module

## Purpose
Lead generation, management, and routing to sales teams.

## Access by Role
- **MA&G**: Create leads, generate Hot Maps, route leads to FSEs
- **Sales Manager**: View all leads, assign/reassign to FSEs
- **FSE**: View assigned leads only

## Features
- Create new leads from Hot Maps
- Lead status tracking (New → Assigned → Visited → Interested → Converted)
- Geo-location tagging
- Assign leads to FSEs
- Lead analytics and Hot Map visualization

## Firestore Collections
- `leads` - All leads
  - Fields: id, address, coordinates, status, assignedTo, createdAt, updatedAt, etc.
