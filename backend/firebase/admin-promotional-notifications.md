# Admin promotional notifications

Admins can select homeowner accounts and send a title (1–80 characters) and message (1–300 characters). The admin page lists all user pages ordered by document ID, excludes staff/other app roles, and requires review before sending. Notifications are online-only; offline submission fails visibly and can be retried.

## Shared contract

Uses the existing root-owned `notifications/{id}` collection and `sendPushOnNotificationCreate` function. Records contain `targetUserId`, `title`, `message`, `body`, `type: info`, `action: announcement`, `isRead: false`, and `createdAt`. Optional audit fields are `createdBy` (admin UID) and `campaignId` (random UUID). IDs are `promotion_{campaignId}_{targetUserId}`. Transactions read up to 100 records and create only missing documents, preserving read state and avoiding duplicate create-trigger dispatch on retry. Do not retry by creating a new campaign after an uncertain result.

The existing root Firestore rules authorize admins/support to read and create these records and recipients to read their own inbox. No new index, collection, storage policy, or backfill is required. The existing user device token fields remain unchanged. Older apps ignore the audit fields and fall back to their home screen for the announcement action; updated homeowner apps open the notification inbox.

## Delivery and rollout

The admin has an explicit Select every homeowner action that resets signup/device/search filters and selects the entire loaded homeowner audience, including inbox-only accounts. Filters alone do not select recipients. Review still displays the exact recipient count before sending.

The create trigger writes optional `pushDelivery` on each notification: `status` (`accepted`, `partial`, `failed`, `no_device`), device counts `attempted`, `accepted`, `failed`, an `errors` map of FCM codes to counts, and `updatedAt`. The admin subscribes to individual notification documents using existing get permissions and separates inbox persistence from Firebase acceptance. Older records without this field have an unknown/pending result; no backfill or resend occurs. This is diagnostic data, not a trusted authorization or billing signal under the existing notification rules.

The sender combines and deduplicates `fcmTokens` and legacy `fcmToken`, chunks at 500 devices, and retries only explicitly failed transient responses up to three attempts. Accepted devices are not retried. Whole-request errors have uncertain outcomes and are reported without an automatic resend. Only invalid/unregistered device tokens are pruned, including a legacy field if it still matches; credentials/payload errors do not erase registrations.

The deployed create trigger must be healthy. Devices need valid FCM tokens and notification permission. OS behavior, denied permissions, force-stop, and connectivity can prevent display. FCM acceptance is not a device-delivery receipt and FCM delivery itself is not exactly-once. Background notification payloads are displayed by FCM; the app creates a local alert only for data-only background messages and foreground messages. No promotional messages were sent during this delivery-status implementation.

Release the admin build and homeowner app. Verify a selected test account in foreground, background, and terminated states, including tap navigation and denied permission. Production deployment and real-device receipt are separate from local code validation. Rollback can remove the admin route; existing inbox records remain readable.

Deployment note: The sender is now owned by `backend/firebase/functions/src/notification_push.ts` and re-exported by the shared entry. Firebase CLI loads unrelated secret declarations before filtering normal deployments, so a minimal deployment artifact was derived from the compiled notification modules and root codebase configuration. Only `sendPushOnNotificationCreate` is selected; other functions and shared rules are excluded. No secret value was changed.
