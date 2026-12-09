## 2.7.0 — 2026-12-09

- Replace the commodity Check total / Confirm buy sequence with one Buy selected quantity click. This authorizes one batch only; its fresh server quote completes that purchase only if it meets the displayed total, unit ceiling, remaining budget and funds. No unattended repeat buying or retries.
- Keep previews for 30 seconds instead of eight; the server quote response still expires after eight seconds. Cancel, combat, closing, external actions and late/unsolicited responses cannot trigger a purchase.
- Continue incomplete item/commodity search pages, including ADDED events and throttle-ready handling, with a bounded search timeout.
- Reproduce the old 10-second preview rejection and missing pagination; test one-click completion, price increases, duplicate/late replies, interruption, budgets and uncertain outcomes.
- No new dependencies. Full offline Lua/UI checks passed. Live purchase testing was blocked because the desktop control runtime could not initialize (kernel assets path error); no test purchase was made.

