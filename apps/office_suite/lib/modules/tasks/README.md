# Tasks Module

## Purpose
Task assignment and tracking for field teams.

## Access by Role
- **MA&G**: Create site-visit tasks, assign to FSEs
- **Sales Manager**: View all tasks, reassign, monitor completion
- **FSE**: View assigned tasks, update status, upload photos

## Features
- Create tasks from leads
- Task assignment to FSEs
- Real-time status updates
- Photo attachments
- Geo-location tracking
- Task completion tracking

## Firestore Collections
- `tasks` - All tasks
  - Fields: id, leadId, assignedTo, type, status, location, photos, createdAt, completedAt, etc.
