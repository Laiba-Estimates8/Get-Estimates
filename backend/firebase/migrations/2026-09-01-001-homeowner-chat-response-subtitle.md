# Homeowner Chat Response Subtitle

## Scope

Add the optional `responseSubtitle` field to structured assistant messages in
`support_threads/{threadId}/messages/{messageId}`.

## Compatibility

- Existing messages without the field remain valid.
- No collection, document path, rule, index, or Storage policy changes.
- Website and Worker response contracts remain unchanged.

## Consumer behavior

The Homeowner app writes the Worker-provided subtitle with the existing
structured response fields and reads it when rebuilding saved chat history.
