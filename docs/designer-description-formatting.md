# Designer description formatting contract

- Project records in users/{uid}.architectWorkspace.projects retain plain `description` and optionally include `descriptionHtml` for text formatting. Missing HTML means plain text. Existing public projection copies the project array; older clients keep using the plain description.
- Designer uploads to product_drafts use existing `description`, `descriptionText`, and `descriptionHtml` fields. Plain fields contain readable text; HTML carries bold, italic, underline, headings, paragraphs and lists.
- Save/edit must update plain and formatted content together. Project receipts, owner isolation and durable uploads are unchanged.
- Root Firestore rules already permit these owner-workspace map values and existing draft description fields. No rule/index/Storage changes required. No admin-panel changes.
- Preview renders supported text formatting only; it does not execute HTML or fetch embedded media.
