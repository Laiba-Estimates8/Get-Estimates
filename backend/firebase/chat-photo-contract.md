# Chat Photos

Both homeowner and professional clients use the existing participant-protected
`architect_inquiries/{id}/messages` and `fabricator_public_threads/{id}/messages` collections.

Photo messages contain `text: Photo`, `messageType: image`, and `imageBase64`
alongside the existing sender identity and timestamp fields. Designer inquiry
summary updates and unread flags are committed atomically with the message.
The new picker resizes to at most 1280 pixels and rejects payloads over 600,000
binary bytes, keeping the base64 message below Firestore's document size limit.
Cancellation sends nothing. Photo sends preserve an unsent text draft.

The root Firestore rules already authorize these fields through the existing
participant checks. No new Storage paths, indexes, or rule deployment are needed.
Existing text-only messages remain readable; invalid photo data has an explicit
unavailable state in the designer photo viewer.
