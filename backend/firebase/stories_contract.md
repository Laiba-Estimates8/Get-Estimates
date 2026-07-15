# Stories Contract

`stories/{storyId}`

- `ownerId`: Firebase Auth uid
- `ownerType`: `homeowner` or `fabricator`
- `ownerName`: display label shown in the strip/viewer
- `ownerAvatarUrl`: profile photo URL
- `mediaType`: `image` or `video`
- `mediaUrl`: public download URL
- `mediaPath`: Storage path under `stories/{ownerType}/{uid}/...`
- `caption`: optional short text
- `createdAt`: server timestamp
- `expiresAt`: `createdAt + 24h`
- `durationMs`: `0..60000`
- `viewCount`: aggregate count
- `reactionCount`: aggregate count

Subcollections:

- `stories/{storyId}/views/{viewerId}`
- `stories/{storyId}/reactions/{senderId}`

Top-level companion collections:

- `users/{uid}/storyViews/{storyId}`
- `storyReplies/{replyId}`
- `storyReports/{reportId}`

Notifications created by Functions:

- `action: story_reply`
- `action: story_reaction`

Cleanup:

- owner deletion removes the Firestore story document
- `cleanupDeletedStoryMedia` removes its Storage object
- `cleanupExpiredStories` removes stories older than 24 hours every hour
