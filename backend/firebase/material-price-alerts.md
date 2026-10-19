# Admin material price alerts

The root Firebase Functions own `admin_price_notifications/{eventHash-offset}`.
`notifyAdminMaterialPriceChange` watches updates to `app_config/material_pricing`;
`notifyAdminDesignPriceChange` watches material rates on `products/{productId}`.
Initial document creation does not emit an alert. Unchanged prices do not emit an
alert. Event-derived document IDs make retries idempotent, with 100 changes per
document for bulk edits.

Each document contains `type: material_price_changed`, `sourcePath`, `createdAt`
(the event timestamp), and `changes`. Each change contains a readable `material`,
the pricing `field`, and numeric or null `oldPrice` and `newPrice` values. Null
means an unset or removed price. Discounts display as percentages in the admin
panel; other amounts display in PKR. The feed is an in-app notification facility.

Root Firestore rules permit platform admins, the project owner and the existing
verified email super-admin to read alerts. All client writes are denied. Functions
use the Admin SDK. Homeowner, fabricator and support profiles cannot read this
collection. The admin shell subscribes to the newest 30 records ordered by
`createdAt` descending; this uses a single-field index and needs no composite
index. Storage paths and other apps' contracts are unaffected.

Deploy the two named functions, root Firestore rules and Admin Hosting together
after release review. Recheck permissions and a controlled price change after
deployment. No retrospective price history is fabricated.

Verification: `npm run build` in functions, then
`node --test lib/__tests__/material_price_changes.test.js`. The isolated permission
test is `backend/firebase/rules-tests/material-price-alerts.test.js` and requires
the Firestore emulator with root `firestore.rules` loaded.
