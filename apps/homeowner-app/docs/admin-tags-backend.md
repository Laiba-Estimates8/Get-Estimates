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
- `safety_grills`
- `main_gate`
- `wardrobe_panels`
- `inspiration_gallery_tags`
- `admin_tag_management`

## Admin editable block

`admin_tag_management.customTags` is the intended write target for admin UI.

Scopes:

- `windowEstimate.upvc`
- `windowEstimate.aluminum`
- `safetyGrills.frontElevation`
- `safetyGrills.style`
- `mainGate.frontElevation`
- `mainGate.style`
- `wardrobePanels.subCategories`
- `wardrobePanels.styles`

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
