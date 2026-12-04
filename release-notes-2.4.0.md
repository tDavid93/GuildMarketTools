Guild Market Tools 2.4.0 fixes grouped auction quantities and adds a spread finder plus per-item realized profit tracking.

- `/gmspread`: full-depth scenarios with at least 5g profit / 20% ROI by default, budget and reserve limits, and a 10% price-drop test.
- Results separates invoice-backed and manual profit, remaining cost basis and review exclusions.
- Legacy suspect purchases are preserved as `[REVIEW]`; verify quantity and total in Ledger before including them again. Potentially corrupt price history requires refresh.
- No automatic purchases/cancellations. No new dependencies. Preserve your WTF folder.

Validation: Lua 5.1 syntax, all synthetic regression scripts and mocked UI checks. Live WoW interaction has not been verified.

Install the versioned ZIP asset, not the source archive. SHA256SUMS.txt accompanies it.
