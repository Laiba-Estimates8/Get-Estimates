# Product sharing in professional chats

Homeowners can share a catalog product into their existing
`fabricator_public_threads` or `architect_inquiries` conversations.
Messages retain the existing participant permissions, sender fields, timestamp,
and human-readable `text` fallback. `messageType` is `product` and `product`
contains `id`, `designId`, `title`, `description`, and `imageUrl` strings.
This is a public display snapshot, not an authoritative price, purchase, or
entitlement grant. Only the visible preview image is shared, never locked gallery
images or the source document. Receivers can open the snapshot in chat.

Message and parent summary writes are atomic. Designer unread flags retain the
existing inquiry contract. No new collections, indexes, Storage paths, or rule
changes are required. Older app versions display the text fallback.
