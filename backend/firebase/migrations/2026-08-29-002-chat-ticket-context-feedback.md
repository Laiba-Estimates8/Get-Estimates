# Chat Ticket, Context, And Feedback Metadata

## Scope

This additive migration extends existing `support_threads` documents and their
messages. It does not introduce a new collection or require a backfill.

## Added thread fields

- `chatId`
- `supportTicketId`
- `customerProfileJson`
- `customerContext`
- `customerContextJson`
- `supportResolvedByCustomer`
- `supportRating`
- `supportFeedbackComment`
- `supportFeedbackAt`

## Added message fields

- `responseKind`, `responseTitle`, `responseItems`, and `responseActions`
- `chatId`, `ticketId`, and `responseMode`
- Feedback messages may include `resolved`, `rating`, and `comment`

## Compatibility

Older clients continue reading `text`, sender, and timestamp fields. New clients
use the additive response metadata to rebuild cards and buttons in restored chat
history. Existing support-thread rules already cover these owner and server
writes, and no new composite query is introduced.

## Rollback

Stop writing and rendering the additive metadata. Existing support conversations
remain readable as text-only messages.
