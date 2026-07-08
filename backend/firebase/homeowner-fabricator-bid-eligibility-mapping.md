# Homeowner To Fabricator Bid Eligibility Mapping

Date: 2026-07-08
Scope: Shared cross-app bid visibility contract for homeowner marketplace posts and fabricator bid discovery

## Purpose

This document defines which homeowner project families should be visible to which fabricator types.

Bid visibility should be based on:

1. homeowner project family
2. optional sub-category or material context
3. fabricator approval status
4. city match
5. whether the project is still open
6. whether the fabricator has already submitted a response

This mapping is the product rule. App code and backend matching should follow this contract.

## Current Fabricator Types

| Code | Trade Type | Label |
| --- | --- | --- |
| `FWC-1` | `aluminum_upvc` | Aluminum, uPVC & Glass |
| `FWC-2` | `iron_steel` | Steel & Iron |
| `FWC-3` | `wood` | Wood |
| `FWC-4` | `ceilings` | Ceilings |

## Qualification Rules

A fabricator should qualify to see a homeowner bid only when all of these are true:

- the fabricator is signed in
- the fabricator account is approved or KYC-approved
- the fabricator city matches `bid_projects.homeownerCityNormalized`
- the project is still open:
  - `acceptedResponseId` is empty
  - `status` is not `closed` or `cancelled`
  - `expiresAt` is still in the future
- the fabricator has not already submitted a response to the same project
- the fabricator type is included in the project's allowed fabricator types

## Example From Current Production Data

### Fabricator

- uid: `SviZVpeMxUP8mTzHBotUp5YED2h2`
- city: `Lahore`
- normalized city: `LAHORE`
- fabricator type: `aluminum_upvc`
- work category: `FWC-1`
- KYC status: `Approved`

### Bid Project

- project id: `WRf7O3jBkcZ6Yv9ouQWj`
- city: `LAHORE`
- scope: `main_gate`
- fabricator type on project: `iron_steel`
- work category: `FWC-2`

### Result

This fabricator should **not** qualify for this bid.

Why:

- city matches
- approval matches
- but trade does not match
- `aluminum_upvc` must not see a `main_gate` bid unless the bid explicitly allows that trade

## Homeowner 9-Part Category Map

These are the 9 homeowner top-level project areas used in product language.

| Homeowner Area | Main Id | Bid Visibility Owner |
| --- | --- | --- |
| Doors & Gate | `doors_gate` | Fabricator-matched |
| Windows | `windows` | Fabricator-matched |
| Railings & Grills | `railings_grills` | Fabricator-matched |
| Wardrobe & Panels | `wardrobe_panels` | Fabricator-matched |
| Space Designer | `space_designer` | Conditional or not direct-bid |
| Ceilings | `ceilings` | Fabricator-matched |
| Architecture | `architecture` | Not direct fabricator bid by default |
| Furnishing | `home_third_furnishing` | Conditional or manual routing |
| Marble & Tiles | `home_third_marble_tiles` | Not covered by current 4 fabricator types |

## Recommended Mapping

### 1. Doors & Gate

Allowed fabricator types:

- `iron_steel`
- `wood`

Sub-category guidance:

- `main_gate`:
  - primary: `iron_steel`
  - optional secondary: `wood` when the homeowner chooses a wooden gate flow later
- `entrance_door`:
  - primary: `wood`
  - optional secondary: `iron_steel` for metal entrance-door variants
- `room_door`:
  - primary: `wood`

### 2. Windows

Allowed fabricator types:

- `aluminum_upvc`

Sub-category guidance:

- `sliding_window` -> `aluminum_upvc`
- `open_hinged_window` -> `aluminum_upvc`
- `fixed_window` -> `aluminum_upvc`

### 3. Railings & Grills

Allowed fabricator types:

- `iron_steel`

Sub-category guidance:

- `railings` -> `iron_steel`
- `safety_grills` -> `iron_steel`

### 4. Wardrobe & Panels

Allowed fabricator types:

- `wood`
- `aluminum_upvc`

Sub-category guidance:

- `kitchen_wardrobe`:
  - primary: `wood`
- `clothing_wardrobe`:
  - primary: `wood`
- `aluminum_panel`:
  - primary: `aluminum_upvc`

### 5. Space Designer

Allowed fabricator types:

- no direct marketplace bid by default

Reason:

- this is a design/planning flow, not a single fabrication trade
- if this must become biddable, it should first resolve into a concrete execution family such as ceilings, wardrobes, windows, or gates

### 6. Ceilings

Allowed fabricator types:

- `ceilings`

Sub-category guidance:

- kitchen ceiling -> `ceilings`
- living room ceiling -> `ceilings`
- bedroom ceiling -> `ceilings`
- all other ceiling room variants -> `ceilings`

### 7. Architecture

Allowed fabricator types:

- no direct marketplace bid by default

Reason:

- architecture is a planning/consultation service, not one of the current 4 fabrication trades

### 8. Furnishing

Allowed fabricator types:

- `wood` as the current best-fit default

Reason:

- furnishing is broader than the current fabricator taxonomy
- if this becomes a major bid surface, it should be split into furniture or interior contractor sub-types later

### 9. Marble & Tiles

Allowed fabricator types:

- none under the current 4-type taxonomy

Reason:

- marble and tiles are not owned cleanly by aluminum, steel, wood, or ceilings
- this should stay out of direct fabricator bidding until a new contractor type exists

## Recommended Visibility Contract

For `bid_projects`, prefer storing:

- `primaryFabricatorType`
- `allowedFabricatorTypes`
- `workCategoryCode`
- `workCategoryLabel`
- `scope`
- `subCategoryId`
- `homeownerCityNormalized`

Example:

```json
{
  "scope": "main_gate",
  "subCategoryId": "main_gate",
  "primaryFabricatorType": "iron_steel",
  "allowedFabricatorTypes": ["iron_steel"],
  "homeownerCityNormalized": "LAHORE"
}
```

Example for multi-trade visibility:

```json
{
  "scope": "entrance_door",
  "subCategoryId": "entrance_door",
  "primaryFabricatorType": "wood",
  "allowedFabricatorTypes": ["wood", "iron_steel"],
  "homeownerCityNormalized": "LAHORE"
}
```

## Product Rule To Use For Bid Discovery

A fabricator should see a homeowner bid when:

```text
city matches
AND account is approved
AND project is open
AND vendor has not already bid
AND fabricatorType is in allowedFabricatorTypes
```

## Known Gaps In Current Implementation

These gaps should be corrected in code before the full product rule is considered complete:

1. shared backend bid taxonomy currently treats some marketplace families as one-to-one and does not fully model many-to-many visibility
2. `wood` support is not fully represented in the current shared marketplace taxonomy path used by backend matching
3. `wardrobe_panels` currently needs explicit sub-category routing so wood wardrobes and aluminum panels do not collapse into one trade
4. architecture, furnishing, and marble/tiles need an explicit policy:
   - not biddable
   - manually routed
   - or assigned to new contractor types later

## Recommended Implementation Order

1. add `allowedFabricatorTypes` to homeowner marketplace post creation
2. compute `allowedFabricatorTypes` from main category plus sub-category
3. update fabricator bid discovery to match against `allowedFabricatorTypes`
4. keep city match as a second required filter
5. hide non-biddable homeowner categories from the fabricator bid marketplace
