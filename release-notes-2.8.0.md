## 2.8.0 — 2026-12-09

- Make Check price & buy the primary action: request a commodity server purchase quote directly within the hardware click and complete exactly one order within the entered unit ceiling and remaining budget. No intermediate preview is required.
- Keep Preview only separate. Equipment still needs loaded exact auction IDs and a hardware click; no restrictions are bypassed.
- Size all-mode batches from complete loaded supply, otherwise conservatively from budget/unit cap. Validate the fresh server total; never repeat automatically.
- Treat empty money denominations as zero, retaining validation for malformed/negative input.
- Add regression tests for the reported 3s50c cap / 20s budget / 3s49c price scenario, direct submission, missing depth, changed prices, cancellation, preview-only behavior and blank fields.
- Update English/Hungarian guides. No dependency changes. Offline tests passed; live purchases remain unverified due to desktop runtime initialization failure.

