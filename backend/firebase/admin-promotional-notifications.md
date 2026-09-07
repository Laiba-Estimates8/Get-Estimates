# Admin promotional notifications

Admins can select homeowner accounts and send a title (1–80 characters) and message (1–300 characters). The admin page lists all user pages ordered by document ID, excludes staff/other app roles, and requires review before sending. Notifications are online-only; offline submission fails visibly and can be retried.

## Shared contract

Uses the existing root-owned `notifications/{id}` collection and `sendPushOnNotificationCreate` function. Records contain `targetUserId`, `title`, `message`, `body`, `type: info`, `action: announcement`, `isRead: false`, and `createdAt`. Optional audit fields are `createdBy` (admin UID) and `campaignId` (random UUID). IDs are `promotion_{campaignId}_{targetUserId}`. Transactions read up to 100 records and create only missing documents, preserving read state and avoiding duplicate create-trigger dispatch on retry. Do not retry by creating a new campaign after an uncertain result.

The existing root Firestore rules authorize admins/support to read and create these records and recipients to read their own inbox. No new index, collection, storage policy, or backfill is required. The existing user device token fields remain unchanged. Older apps ignore the audit fields and fall back to their home screen for the announcement action; updated homeowner apps open the notification inbox.

## Delivery and rollout

The admin result reports inbox records queued, not device delivery. The deployed create trigger must be present and healthy. Devices need valid FCM tokens and notification permission. OS behavior, denied permissions, force-stop, and connectivity can prevent display. FCM delivery itself is not exactly-once. Background notification payloads are displayed by FCM; the app creates a local alert only for data-only background messages and foreground messages. No promotional messages were sent during implementation.

Release the admin build and homeowner app. Verify a selected test account in foreground, background, and terminated states, including tap navigation and denied permission. Production deployment and real-device receipt are separate from local code validation. Rollback can remove the admin route; existing inbox records remain readable.