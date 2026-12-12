# Changelog

## 2.9.0 — 2026-12-12

- Add Ready to sell as the launcher landing page: actual per-lot acquisition costs, remaining stock, lost deposits, fee-adjusted break-even and current asking-price age.
- Allocate confirmed lost deposits to remaining stock, apportion them on partial sales and protect undo after sales. Show unallocated legacy expenses separately.
- Automatically record planned crafts only from matching successful cast and exact inventory deltas with complete acquisition records; queue uncertain crafts for review. Automatically read unambiguous sale invoices at the mailbox, retaining deduplication/review safeguards.
- Link professions, plan, stock and results; preserve manual reconciliation for unknown costs and lost deposits. No new dependencies.
- Add synthetic accounting, event and UI tests. Live WoW behavior remains unverified.


## 2.8.0 — 2026-12-09

- Make Check price & buy the primary action: request a commodity server purchase quote directly within the hardware click and complete exactly one order within the entered unit ceiling and remaining budget. No intermediate preview is required.
- Keep Preview only separate. Equipment still needs loaded exact auction IDs and a hardware click; no restrictions are bypassed.
- Size all-mode batches from complete loaded supply, otherwise conservatively from budget/unit cap. Validate the fresh server total; never repeat automatically.
- Treat empty money denominations as zero, retaining validation for malformed/negative input.
- Add regression tests for the reported 3s50c cap / 20s budget / 3s49c price scenario, direct submission, missing depth, changed prices, cancellation, preview-only behavior and blank fields.
- Update English/Hungarian guides. No dependency changes. Offline tests passed; live purchases remain unverified due to desktop runtime initialization failure.

## 2.7.0 — 2026-12-09

- Replace the commodity Check total / Confirm buy sequence with one Buy selected quantity click. This authorizes one batch only; its fresh server quote completes that purchase only if it meets the displayed total, unit ceiling, remaining budget and funds. No unattended repeat buying or retries.
- Keep previews for 30 seconds instead of eight; the server quote response still expires after eight seconds. Cancel, combat, closing, external actions and late/unsolicited responses cannot trigger a purchase.
- Continue incomplete item/commodity search pages, including ADDED events and throttle-ready handling, with a bounded search timeout.
- Reproduce the old 10-second preview rejection and missing pagination; test one-click completion, price increases, duplicate/late replies, interruption, budgets and uncertain outcomes.
- No new dependencies. Full offline Lua/UI checks passed. Live purchase testing was blocked because the desktop control runtime could not initialize (kernel assets path error); no test purchase was made.

## 2.6.1 — 2026-12-09

- Fix Limit buy and Vendor Deals type detection: use the real GetItemKeyInfo.isCommodity boolean instead of a nonexistent commodityStatus field.
- Deduplicate historical commodity item-level aliases in the picker (including Mageweave Cloth 4338 at levels 0 and 40). Preserve equipment variants, and leave saved price history untouched.
- Test the actual API-shaped classification, unknown-type rejection, duplicate commodity rows and equipment preservation. Both original failures reproduced offline; no live purchases.
- Update English/Hungarian guides. No dependency changes.

## 2.6.0 — 2026-12-09

- Add All matching offers and cumulative total spending cap, including persisted reservations for uncertain purchases. Keep per-click purchasing and server quote validation.
- Add name-based item picker, native AH name search, exact variant selection, and visible selected-item identity.
- Make window backgrounds opaque and raise Limit buy above underlying market windows.
- Extend synthetic buyer/UI tests; update English/Hungarian guides. No new dependencies; no live client or purchases used.

## 2.5.0 — 2026-12-09

- Add Limit buy: user-set unit ceiling and quantity, targeted manual refresh, exact-item buyout and server-quoted commodity confirmation.
- Reject changed/expired quotes, over-cap prices, insufficient funds/supply and conflicting AH actions; block duplicate or uncertain submissions.
- Add visible navigation and /gmtbuy, English/Hungarian instructions, synthetic buyer and UI tests. No new dependencies; no live purchase testing.

## 2.4.0 — 2026-12-04

- Fix grouped non-commodity unit prices and single-item purchase quantities across passive/queued searches, shopping, craft quotes and vendor verification.
- Quarantine ambiguous legacy purchases and dependent craft costs; preserve originals and provide audited Ledger correction. Archive potentially corrupt price history and require refresh.
- Add /gmspread: complete fresh depth, cumulative buy costs, cash reserve, total-profit/ROI/quantity limits and 10% price-down stress test. No trade automation.
- Add per-item realized results, invoice/manual profit separation and explicit review exclusions; keep unsold basis and returned deposits out of realized income.
- Add grouped-purchase event, migration, spread and realized-profit regression tests. Lua 5.1 and mocked UI/API checks; no live WoW verification.
- No dependency changes.

## 2.3.0 — 2026-12-01

- Open Professions from the AH/minimap launcher and main command.
- Replace Opportunities / Plan / Materials navigation with one Crafting plan: editable recipes beside combined materials.
- Add validated count editing, explicit removal, visible plan navigation/count and planned quantity in the batch recorder.
- Collapse advanced controls; preserve existing plans, queue coordination, routes, caps, results and invoice handling.
- No dependency changes.

## 2.2.1 — 2026-12-01

- Fix malformed workspace separators, footer overlap, duplicate status messages and material-page guidance.
- Request uncached ingredient names through the existing name loader.
- Do not re-add fresh setup ingredients to explicit stale-only refreshes; normal recipe refreshes still include setup.
- Distinguish full-scan wait, server throttling and awaiting search results; respect cancellation during readiness checks.
- Live two-recipe plan and price refresh verified; first request timed out, retry succeeded, intermittent cause unconfirmed. No purchase or mail test.
- No dependency changes.

## 2.2.0 — 2026-12-01

- Add a four-stage trading workspace with shared recipe plans, budgets, ingredient routes and persistent limits.
- Add quantity/depth quotes, whole-stack accounting, recursive learned intermediate recipes and distinct cash/replacement/recorded basis.
- Coordinate own price searches with a deduplicated queue, external full-scan guard, visible state, cancellation and timeouts.
- Add configurable conservative AHledger stock scenarios with own-auction and bag-stock checks.
- Add user-requested sale-invoice reconciliation, duplicate/variant holds, manual lost-deposit entries and realized results.
- Integrate recorded craft batches and undo with the shared plan; preserve existing profession, deal and vendor pages.
- No dependency changes. Optional AHledger supplies market-pace estimates. Native purchases still require user confirmation; planning caps are not buy guards.
- Lua 5.1 and synthetic regression tests pass. No live-client verification claimed; estimate and invoice limitations documented in both guides.

## 2.1.9 — 2026-12-01

- Stop restarting Vendor Deals snapshot processing on every full-scan/item-data notification, especially while hidden.
- Full snapshots are read on explicit Vendor open/cache refresh; visible selected-category searches still update normally.
- Add a 500-event regression test covering no background work, completion of an explicit read and AH-close cancellation.
- No dependency changes. Tested with Lua 5.1 mocks; live Auctionator performance still requires verification.

## 2.1.8 — 2026-11-22

- Fix copied Wowhead links opening Retail search: target the Forever crafting-spell page directly.
- Fall back to a Forever item page or encoded Forever search only when IDs are unavailable.
- Update copy-dialog text and both language guides; add Caustic Smog Potion regression coverage.
- No dependency changes.

## 2.1.7 — 2026-11-22

- Add optional AHledger API integration with sortable estimated daily sales and provider prices in Professions.
- Display market identity, table age, snapshot/old-data markers and attribution; preserve local price/cost calculations and history.
- Fix chat item insertion on Forever with ChatFrameUtil, retaining legacy fallbacks.
- Add provider failure, missing/zero estimates, timestamp validation and modern chat regression tests.
- Document AHledger and optional Sync installation in both languages; third-party software is not bundled.

## 2.1.6 — 2026-11-22

- Reorganize Professions into a compact recipe table and wider Summary / Materials / Market / Setup details.
- Add crafted-item chat insertion by button and Shift-click; no automatic sending.
- Add copyable Wowhead name-search links compatible with custom-realm naming.
- Show observed supply units, asking value, weighted price distribution, coverage and age; do not infer sales velocity.
- Test recipe selection, all detail tabs, link insertion/copying, cache misses and partial/empty market data.
- No new dependencies.

## 2.1.5 — 2026-11-19

- Supply neutral per-unit defaults for 24 vendor ingredients, including Coarse and Fine Thread.
- Preserve valid observed merchant discounts over defaults; ignore invalid saved quotes.
- Fix missing Tailoring costs caused by unobserved thread prices; retain real missing output-price status.
- Add screenshot-based regression cases.

## 2.1.4 — 2026-11-19

- Distinguish missing output, material and setup prices, with item IDs and actionable reasons.
- Request missing item names asynchronously and use known tool names as fallback.
- Show known cost subtotals without presenting incomplete costs as profit.
- Add missing-price and item-cache regression tests.

## 2.1.3 — 2026-11-19

- Fix exclusion of trainer recipes without teaching items from the learning filter.
- Add bundled minimum-skill and teaching-item metadata for all professions in the source dataset.
- Label unverified trainer candidates explicitly; preserve known character-level and skill limits.
- Add Tailoring and Enchanting learning regression tests.

## 2.1.2 — 2026-11-19

- Add a complete Hungarian README with installation, dependencies and usage instructions.
- Link both languages and include the Hungarian guide in the installable ZIP.
- Correct previously corrupted Hungarian text in the English guide. No gameplay changes.

## 2.1.1 — 2026-11-19

- Document required versus optional dependencies and behavior without each integration.
- Add player update instructions and a persistent maintainer release policy.
- Synchronize the installed addon version with the public release. No gameplay logic changes.

## 2.1.0 — 2026-11-19

Initial public guild release: market/vendor analysis, all-profession requirement data, setup-cost profit estimates, persistent craft shopping, purchase journal, production costs and draggable minimap launcher.

Personal UI modules and SavedVariables are excluded. Includes Lua 5.1 checks and mocked behavior tests. Live compatibility still depends on client build and server hotfixes.
