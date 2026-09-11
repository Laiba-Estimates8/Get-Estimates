# Gauge & weight calculator

Admin route: `/gauge-calculator`. Internal estimation only; this feature does not change catalog prices or publish homeowner quotations.

## Deployment status

Released to admin Hosting on 2026-09-11 from commit 1831c5fd. Live calculator route returned HTTP 200; entry and calculator JavaScript hashes matched the build. All 117 admin tests passed. Authenticated production calculation execution remains untested in this release; earlier local UI checks are recorded below. Dated unpublished notes below describe earlier session stages.

## Current release behavior

The current calculator uses height × width × quantity in square feet. Weight is total area × configured kg/sq ft; the existing master weightPerFoot field is a compatibility alias. New saved results use the original area snapshot shape with measurementBasis area_sqft. Historical snapshots are unchanged.

- Mild Steel labour: PKR 300/sq ft; finishing: PKR 15,000 per order; accessories: PKR 22,000 per order.
- Wrought Iron labour: PKR 700/sq ft. Other charges remain entered values.
- Installation for all materials: PKR 500/sq ft.
- Material rate per kg remains master-configured. Material selection controls gauge choices; settings supports adding materials and deleting rows with dependency checks.

The dated sections below record the successive requirements; this section describes the final calculation behavior.

## Measurement contract

The owner corrected the gauge figures to **kilograms per running foot** on 2026-09-11. A single length per piece is entered, converted to feet (inch / 12, mm / 304.8, cm / 30.48), then multiplied by quantity. No width/height area or perimeter is inferred.

- Total length = length per piece in feet × quantity.
- Total weight = total length × configured weightPerFoot.
- Material cost = total weight × resolved ratePerKg.
- Final price = material cost + additional costs - discount.
- Price per foot = final price / total length.

The current mild-steel rate is PKR 300/kg. The four gauge figures remain 1.125, 1.5, 1.875 and 2.25 kg/ft for 16, 14, 12 and 10 gauge. These are owner-specified figures, not generic thickness-derived weights. A 10-foot 16-gauge piece weighs 11.25 kg and costs PKR 3,375 before extra charges.

An active exact product/gauge/material override wins over the material default. Fixed charges apply per order; percentages use material cost without compounding. Discounts apply to the subtotal and cannot exceed it. Seven charges include labour, finishing, paint/powder coating, accessories, installation, transportation and other. Currency display rounds to two decimals; internal arithmetic remains unrounded.

## Data contract and compatibility

- `gauge_calculator_config/master`: schemaVersion 1, calculationBasis `running_ft`, revision, categories, products, gauges, materials and rateOverrides. Stable IDs, statuses and timestamps remain. Gauges store thicknessMm and weightPerFoot; materials store currency PKR and ratePerKg.
- The earlier master field weightPerSqft is normalized to weightPerFoot on read solely for this owner-directed correction, preserving its numeric value. An existing explicit weightPerFoot wins. Saving settings persists the corrected names and basis, removes the old field and advances the revision transactionally.
- `gauge_calculations/{uuid}`: immutable schemaVersion 1 snapshot. New input/result maps explicitly include calculationBasis `running_ft`. Input stores length, lengthUnit, quantity and charge modes/values. Result stores master values, lengthPerPiece, totalLength, totalWeight, ratePerKg, materialCost, pricePerFoot and all monetary totals. Currency, configRevision, createdBy and server timestamp remain.
- Historical area snapshots retain their original totalArea, pricePerSqft, inputs and gauge values. History labels them as legacy square-foot entries; input reuse is disabled because no running length can be inferred from their dimensions.
- Master lists have a 200-row cap and are committed atomically. Larger catalogs require versioned per-document storage. Latest 30 snapshots use the built-in createdAt single-field index.

## Access and rollout

Existing root isAdminOrSupport authority remains unchanged. Public, homeowner, fabricator and MAG-only users cannot access calculator data. Master deletion and snapshot updates/deletion are denied. Root rules accept valid running-length snapshots and legacy area snapshots; estimates are not authoritative payment/order records.

Root Firestore rules deployed with explicit user approval earlier on 2026-09-11. The running-foot snapshot validation update was tested in an isolated emulator and deployed the same day. Authenticated localhost verification confirmed 10 ft, 11.25 kg, PKR 300/kg and PKR 3,375. Settings normalization is applied when reading the previously initialized database master. No production calculation-history record was created during this correction.

Admin Hosting remains unpublished for this feature. Root firebase.json, .firebaserc, firestore.indexes.json and storage.rules retain their existing roles; no index, Storage or function change is required.

## Future features

Multi-component products, tax, profit, customer delivery, bulk estimates and PDF quotations remain future features.
## Wrought Iron (2026-09-11)

The saved master includes Wrought Iron at PKR 400/kg, linked by category.materialId. Its two gauges use categoryId: 2 Sutar = 6 mm and 4 Sutar = 12 mm. Their weightPerFoot values are null because the owner does not yet know kg/ft. Null is accepted in master data but blocks all price calculation/saving for that gauge. Material selection now controls gauge availability as described below; category links remain compatible with older masters. Existing category and material records are reused by the preset. These master settings were saved and verified in the authenticated localhost UI; root permissions and indexes are unchanged.

## Material gauge assignments (2026-09-11)

Gauges may now persist materialId. The calculator lists only active gauges belonging to the selected material, independently of product category. Explicit materialId takes priority; older rows resolve through their category.materialId, then the existing Mild Steel material for unassigned general gauges. This compatibility lookup does not write to the database. Settings exposes Gauge material and persists explicit assignments on the next save. Newly added gauges require a material selection. Newly added materials start with no gauges; they never inherit another material's weights.

The current Mild Steel sizes are 16, 14, 12 and 10 Gauge. Wrought Iron has 2 Sutar (6 mm) and 4 Sutar (12 mm); unknown weights remain null. Changing material selects its first active gauge and calculation validation rejects mismatched gauge/material combinations. Material deletion also checks explicit and legacy gauge links. Add material uses the existing revision-checked master transaction with duplicate-name and positive PKR/kg validation.

Root rules already permit these bounded master-row fields under existing staff authority. No rule/index/Storage deployment or automatic data backfill is required. Historical snapshots are unchanged.

## Product dimensions (2026-09-11)

Running-foot snapshot inputs may additionally store height and width in feet. Blank/absent values remain compatible; supplied values must be positive. These describe finished size and appear in summary/history, but do not affect running-length weight or pricing. No automatic perimeter is inferred. Existing snapshot rules allow the additional input fields.

## 2026-09-11 - Approved Frame Perimeter

Supersedes the earlier manual-length UI and descriptive-only dimensions: the owner approved 2 × (height + width). New input/result snapshots mark lengthMode as frame_perimeter, retain calculationBasis running_ft, require positive height/width in feet and derive totalLength from perimeter × quantity. New UI saves omit manual length/lengthUnit. Existing history remains immutable; reused inputs recalculate from dimensions using current rates. Root rules already accept these fields; no deployment required.

## 2026-09-11 - Area Pricing Supersedes Perimeter

Owner explicitly approved area-based weight: height × width × quantity × kg/sq ft. Current master weightPerFoot remains a compatibility storage alias for the same owner-provided numbers; current UI interprets them as kg/sq ft. New snapshots expose gauge.weightPerSqft, totalArea, areaPerPiece, pricePerSqft and measurementBasis area_sqft. They omit result.calculationBasis and use the existing staff-only area snapshot rule branch. Old saved records are not rewritten. Current save calculations always use the area adapter. Local UI verified 6 × 20 × 1.5 = 180 kg and PKR 54,000 at PKR 300/kg. No deployment or master backfill performed.

## 2026-09-11 - Labour Per Square Foot

Current calculation inputs use charges.labour.mode per_sqft; labour total is value × height × width × quantity. Existing snapshot maps support the additive mode without changing root access rules. Discounts use the subtotal including labour. Historical totals remain unchanged.
