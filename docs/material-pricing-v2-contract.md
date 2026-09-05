# Material Pricing V2 Contract

## Authority

The shared pricing document is `app_config/material_pricing`. The Admin Panel owns writes; Homeowner and marketplace readers consume the same document.

## Implemented Estimate Categories

The following promoted Homeowner categories have complete input, pricing, saved-estimate, PDF, marketplace, and Fabricator-listing contracts:

- Main Gates: area multiplied by the selected product's pillar rate, using the product `automatic` rate when Automatic Gate is enabled.
- Entrance Doors: area multiplied by the selected product's material rate.
- Room Doors: area multiplied by the selected product's material rate.
- Windows: Aluminum section, finish, glass, mesh, and Georgian-bar V2 rows.
- Railings: area multiplied by the selected product's material rate.
- Safety Grills: area multiplied by the selected product's material rate.
- Wardrobe Panels: each panel is priced independently from `wardrobe_panels.aluminum`, its handle profile, glass, tint, and imported finish.
- Ceilings: area multiplied by the selected product's material rate.

Category-wide fallback rows remain internal compatibility values for older or incomplete records. They are not exposed in Prices of Material V2 because Main Gate, Railings, Safety Grills, and Ceiling prices belong to individual products.

Kitchen Cabinets, Clothing Wardrobes, Space Designer, and Architecture currently provide catalog/design journeys but do not publish a material-pricing estimate. They must not be presented as pricing-complete until their input and formula contracts are defined.

## Area-based Marketplace Payload

Area-based posts preserve `lengthText`, `heightText`, `areaSqFt`, `ratePerSqFt`, `pricingSource`, and the resulting `budgetPkr`. Main Gate posts also preserve `pillarOption` and `automaticGate`; Railings and Safety Grills preserve `pricingLineId`; Ceilings preserve `ceilingRoomId` when available.

Wardrobe Panel posts preserve `panelCount`, `panelDrafts`, total `areaSqFt`, and `budgetPkr`. Each `panelDrafts` row contains the handle profile, glass type, glass color, and panel color used for that panel's rate.

## Windows V2 Fields

- `aluminumSectionPricesV2`: Aluminum section rows stored by brand, glazing, gauge, and operation. The Admin Panel presents base section prices as one shared Aluminum price list and fans edits out to equivalent rows for every stored brand; the brand keys remain for compatibility with existing estimate readers.
- `aluminumColorAddonRowsV2`: Aluminum finish add-ons stored by brand and frame color. The Admin Panel presents base add-on prices as one shared Aluminum price list and fans edits out to equivalent rows for every stored brand; the brand keys remain for compatibility with existing estimate readers.
- `aluminumBrandDiscounts`: Brand-specific aluminum discounts remain separate because discount percentages may differ by brand.
- `glassRateRowsV2`: Glass rates keyed by glazing, tempered status, thickness/build-up, and color.
- `georgianBarRateRowsV2`: Georgian bar rows keyed by Aluminum brand and design ID. Each row stores a locked formula and editable `pricePerRft`.
- `meshSlidingPkrSqft`: Standard Sliding Window mesh add-on in PKR per square foot.
- `meshZigzagHingedPkrSqft`: Open Hinged Window Zigzag Fly Mesh add-on in PKR per square foot.

## Georgian Bar Designs

| Product tag | Design | Running-foot formula |
| --- | --- | --- |
| `georgian_bar_design:grid_2x2` | 2 × 2 | `Height + Width` |
| `georgian_bar_design:grid_3x3` | 3 × 3 | `2 × Height + 2 × Width` |
| `georgian_bar_design:grid_2x3` | 2 × 3 | `Height + 2 × Width` |
| `georgian_bar_design:grid_3x2` | 3 × 2 | `2 × Height + Width` |

Products with a Georgian design must also include `georgian_bar:yes` and use Double Glaze. The Homeowner estimate stores the selected design index for compatibility and resolves it to the stable design ID during pricing.

## Mesh Tags

- Sliding Window: `window_mesh:yes` or `window_mesh:no`
- Open Hinged Window: `window_fly_mesh:yes` or `window_fly_mesh:no`

Mesh is an explicit product/homeowner choice and must not be inferred from panel
count. Sliding products use the standard mesh rate; Open Hinged products use the
Zigzag Fly Mesh rate. Fixed Windows never expose or price a mesh option. Older
hinged products carrying `window_mesh:*` remain readable as a compatibility
fallback. Older pricing documents without `meshSlidingPkrSqft` use the Hinged
mesh rate until an admin saves distinct rates.

## Window Product Classification Tags

- `window_type:sliding_window`
- `window_type:open_hinged_window`
- `window_type:fixed_window`
- `window_glazing:single`
- `window_glazing:double`
- `window_glazing:both`
- `window_panels:2`, `window_panels:3`, or `window_panels:4` for Sliding and Open Hinged products only

Admin publishing requires one Window type and one glazing-availability value. Products supporting both glazing types default to Single Glaze in the Homeowner estimate unless `georgian_bar:yes` is present. Fixed products do not store panel-count tags.

## Homeowner Product Category Tags

Product-specific estimate rates in Inspiration Gallery use the following
canonical category tags:

- `home_category:main_gate`
- `home_category:entrance_door`
- `home_category:room_door`
- `home_category:windows`
- `home_category:railings`
- `home_category:safety_grills`
- `home_category:wardrobe_panels`
- `home_category:space_designer`
- `home_category:ceilings`

Kitchen Cabinets (`home_category:kitchen_cabinets`) and Clothing Wardrobe
(`home_category:clothing_wardrobe`) are catalog-only until pricing contracts are
defined. Wardrobe Panels remain eligible for product-specific PKR per square
foot pricing. Windows continue to use Material Pricing V2 rather than the
product price table; `home_category:windows` is used for catalog routing and
does not change that pricing source. Space Designer and Ceilings retain their
existing pricing eligibility while their canonical tags identify the main
Homeowner category.

Catalog records store these as direct category IDs. Grouped parent IDs and
labels such as Doors & Gate, Railings & Grills, and Wardrobe & Panels are
legacy read-only values and must not be emitted by current Admin publishing.
This catalog cleanup does not rename internal pricing line IDs or change any
pricing formula.

## Compatibility

When V2 arrays are absent from the Firestore document, clients use bundled default rows. Admins must save Prices of Material V2 to persist editable Georgian rates and other V2 values as the shared source of truth.

Rows with `active: false` are excluded from both Admin marketplace budgets and Homeowner estimates. Product-specific material rates must be greater than zero; clearing a field removes that rate and lets the existing compatibility fallback resolve instead.
