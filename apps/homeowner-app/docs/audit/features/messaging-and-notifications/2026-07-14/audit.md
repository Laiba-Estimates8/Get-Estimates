# Messaging And Notifications Audit

Date: 2026-07-14
Audit Number: 2026-07-14-02-07
Feature Group: Support chat, vendor chat, chat threads, and notifications
Scope: `apps/homeowner-app/lib/features/messaging`, `notifications`, and related bid-chat entry points

## Summary

This feature group handles live support, bid/vendor conversation surfaces, thread lists, and notification-driven routing. It is a trust-sensitive area because the app must show the right thread to the right participant and route to the right target without bypassing ownership rules.

## Key Files Reviewed

- `features/messaging/data/repositories/homeowner_support_chat_repository.dart`
- `features/messaging/data/repositories/homeowner_messaging_center.dart`
- `features/messaging/presentation/pages/homeowner_chat_threads_page.dart`
- `features/messaging/presentation/pages/homeowner_live_chat_page.dart`
- `features/messaging/data/support/bid_chat_image_encode.dart`
- `features/notifications/data/repositories/homeowner_notifications_repository.dart`
- `features/notifications/presentation/cubit/homeowner_notifications_cubit.dart`
- `features/notifications/presentation/pages/homeowner_notification_page.dart`
- `features/notifications/application/homeowner_notification_navigation.dart`

## Strengths

- Messaging and notifications are already feature-separated rather than mixed into shell code.
- Notification navigation has its own helper layer.
- Vendor chat and live support are distinct user journeys.

## Risks

- Chat threads can leak if participant scoping is not enforced consistently in both queries and rules.
- Notification targets can route into stale or denied records if access checks are not repeated at open time.
- Avatar/profile entry points in chat rows depend on the public fabricator profile contract being correct.
- Offline messaging is not clearly defined, so expectations for thread visibility and draft persistence should stay explicit.

## Recommendations

- Add participant-scoped query and rules verification for support and vendor threads.
- Validate notification targets before navigation and fail gracefully when the record is unavailable.
- Keep profile-avatar taps UID-based and public-profile based, not phone-lookup based.
- Consider local caching only for safe thread previews if offline thread list speed becomes important.

## Verification Checklist

- A homeowner only sees support threads and vendor chats they participate in.
- Notifications route only to records the current user can still read.
- Vendor profile image tap from chat opens the public fabricator profile.
- Missing or denied targets show a safe fallback instead of broken navigation.
