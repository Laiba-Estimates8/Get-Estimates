# Fabricator Stories Status Implementation Spec

This repo uses a shared Flutter package at `packages/get_estimates_stories` for the stories/status experience.

## UI

- Instagram-style horizontal strip on the homeowner and fabricator home dashboards
- `Your story` entry with add button
- unseen gradient rings and seen muted rings
- full-screen viewer with timed progress, tap left/right navigation, hold-to-pause, swipe-down dismiss
- caption overlay, reactions, replies, reporting, owner insights, and owner deletion

## Publishing

- camera photo
- camera video
- gallery image
- gallery video
- 60-second max video duration target

## Data

- stories are shared between homeowner and fabricator accounts
- role is derived from the signed-in user profile
- all story media is stored under `stories/{ownerType}/{uid}/...`

## Backend

- Firestore rules enforce owner-only writes and role validation
- Storage rules enforce owner-only uploads and image/video MIME checks
- Cloud Functions create notifications for story replies and reactions
- hourly scheduled cleanup removes expired stories
