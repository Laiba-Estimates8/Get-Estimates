# Admin Tags Backend Contract

This project is prepared so a future React Admin Panel can manage tags without changing app code.

## Firestore document

- Path: `app_config/home_owner_categories`
- Read: public
- Write: admin/support (plus one-time create for initial seed)

## Data blocks

- `mainCategories`
- `subCategories`
- `window_estimate`
- `main_gate` (entryUnder reference only; no tag groups)
- `wardrobe_panels`
- `inspiration_gallery_tags`
- `admin_tag_management`

> Front-elevation and Style steps were removed to reduce click depth, so the
> backend no longer carries `safety_grills`/`main_gate`/`entranceDoor`/`roomDoor`
> tag groups. Those flows route straight to the inspiration gallery and rely on
> free-form per-document tags.

## Admin editable block

`admin_tag_management.customTags` is the intended write target for admin UI.

Scopes:

- `windowEstimate.upvc`
- `windowEstimate.aluminum`
- `wardrobePanels.subCategories`

## Suggested admin behavior

1. Read `app_config/home_owner_categories`.
2. Show default tags from `inspiration_gallery_tags`.
3. Show custom tags from `admin_tag_management.customTags`.
4. On add/remove tag, update only `admin_tag_management.customTags.<scope>`.

## Notes

- `HomeOwnerCategoryBackendService` includes helper methods:
  - `addCustomTag(scopePath, tag)`
  - `removeCustomTag(scopePath, tag)`
- Defaults are auto-seeded from app startup via `FirebaseInitializer`.
