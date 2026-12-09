## 2.6.1 — 2026-12-09

- Fix Limit buy and Vendor Deals type detection: use the real GetItemKeyInfo.isCommodity boolean instead of a nonexistent commodityStatus field.
- Deduplicate historical commodity item-level aliases in the picker (including Mageweave Cloth 4338 at levels 0 and 40). Preserve equipment variants, and leave saved price history untouched.
- Test the actual API-shaped classification, unknown-type rejection, duplicate commodity rows and equipment preservation. Both original failures reproduced offline; no live purchases.
- Update English/Hungarian guides. No dependency changes.

