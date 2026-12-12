# Guild Market Tools

## Ready to sell — 2.9.0

The minimap/AH launcher and `/gmtools` now open **Ready to sell** (`/gmstock`). The four workflow buttons are **Professions → Crafting plan → Ready to sell → Results / mail**. Professions also has a Stock button; the plan links back to Ready to sell.

- Each recorded lot shows remaining quantity, actual paid cost per unit, lost deposits assigned to its remaining stock, the minimum AH price per unit after the configured AH cut, and observed asking price. Price age is shown for the selected lot. Asking prices do not guarantee a sale; variant items without an exact quote are not compared to generic prices.
- Paid production costs are locked when a batch is recorded; later AH prices do not rewrite them. Minimum = `(paid unit cost + unsold deposit pool / remaining units) / (1 - AH cut)`, rounded up to copper. This is a per-unit cost-recovery floor, not a recommendation to keep relisting. No estimated reserve is silently added. Historical unallocated expenses remain visible separately and do not enter batch minimums.
- Select a lot, enter the **actual lost deposit total in gold**, then **Assign loss**. Do not enter a refundable active-auction deposit. Partial sales allocate the same fraction of the unsold deposit pool to the sale. Undo is blocked after affected stock sells. Results counts each expense once. Expired/cancelled deposits still require confirmation: disappearing listings alone cannot identify a loss reliably.
- Verified purchases retain existing automatic receipt tracking. Planned, learned crafts are now automatically recorded when an observed successful player cast and exact output/reagent bag changes agree and all acquisition costs are recorded. The completed quantity leaves the plan. Unplanned crafts are not inferred. Variable yields, missing receipts, inventory changes or incomplete observations require review; logging out/reloading mid-craft may prevent complete observation.
- **Review next craft** opens its recipe and observed craft count in Production costs. Correct/record it; confirming the full observed craft count clears its review automatically. For a reminder already reconciled elsewhere, use **Dismiss reviewed craft**. This dismisses the review reminder only, never inventory or accounting records. Existing/vendor materials without receipts still need their actual cost entered; never substitute a current AH quote for historical cost.
- Opening the mailbox automatically reads unambiguous sale invoices without collecting mail or money. Repeated signatures are not booked twice; ambiguous/identical or unmatched invoices need Results/Ledger reconciliation. Signature-based deduplication can also hold genuinely identical later sales for review.

No new dependencies. Auctionator and AHledger remain optional. Offline accounting/event/UI tests passed; live WoW visual/event verification is still required. Updating this release does not update other guild members automatically.

## Limit buy (2.8.0)

Open **Limit buy** in Professions or the market pages, or use `/gmtbuy`. Search by name and select an item (IDs/links also work). Set **Max/unit**, **Total cap**, and a quantity or **All matching offers**. Empty money denominations mean zero; the complete price and budget must remain positive.

- **Check price & buy** is the primary action and authorizes one purchase. For commodities it requests a fresh server purchase quote directly in that click, then completes the purchase only if the unit price and total are within your entered limits and remaining gold/budget. There is no separate preview click or final confirmation click. A request does not guarantee availability.
- **All matching offers** uses complete loaded supply to size a batch (maximum 10,000). If no affordable loaded supply is known, it probes a batch sized by remaining budget / maximum unit price, with at least one unit. The live server total is always checked. A newly cheaper market may support a larger batch than this fallback; no automatic follow-up purchase occurs. Insufficient supply or an over-limit server quote stops the order.
- **Preview only** performs a targeted paginated search without purchasing. It is optional for commodities. For equipment, exact loaded auction IDs are needed: if absent, the primary action loads them, and a second primary click submits one exact auction. The client hardware-click requirement is not bypassed.
- **Spent / reserved** is cumulative across Limit buy purchases and saved across reloads. Uncertain submissions retain their reserved cost. Check mail/gold before explicitly clearing a pending outcome; **Reset spent counter** starts a new budget only after pending purchases are resolved.
- A live quote response must arrive within eight seconds of the primary click. Closing, cancelling, combat, changing selection/limits, or another AH action invalidates the intent. Unsolicited, late and duplicate responses cannot start another purchase. Search/preview timeout is 30 seconds; there is no repeat-buy loop.

Example: max/unit **3s50c**, total cap **20s**, loaded price **3s49c**: one primary click requests five units and accepts the **17s45c** server total. Above-cap or over-budget totals are rejected.

No new dependencies. Lua 5.1 regression/API/UI tests cover this example and cancellation/price/budget controls. Live purchase testing remains unverified because desktop control could not initialize; no test gold was spent.

**English** · [Magyar útmutató](README.hu.md)

Auction and profession tools for WoW Forever. English in-game UI; no character-specific UI, keybinds or bag configuration included.

## Trading and accounting (2.4.0)

- Open **Spread finder** from Crafting plan, or use `/gmspread`. Open the AH and click **Refresh tracked items** to refresh Watchlist items plus learned recipes and their materials through the existing guarded queue. You can also search any item in the native AH; its complete depth becomes eligible.
- Defaults: at least **5g total estimated profit**, **20% ROI**, **25g maximum position**, **50g cash reserve**, and **100 units**. Edit these limits and Apply. This is a per-position budget, not permission to buy every result.
- The finder pays for every unit through a price level, includes the configured AH cut and per-unit relist reserve, caps resale at historical asking prices when available, and requires non-negative profit after a 10% sale-price fall. Only complete depth no older than five minutes is eligible. No automatic buying, posting or cancellation. Next asking price is a scenario, not demonstrated demand; no turnover promise is made.
- **Results** now groups actual recorded sales and remaining cost basis by item/variant. Invoice-backed profit is separate from manual/legacy entries; lost deposits are subtracted once from the combined total. Returned deposits are not sale revenue. Item rows exclude unallocated expenses. Purchase-to-record time is a bookkeeping interval, not exact time-to-sale.
- At the mailbox use **Read invoices before collecting auction mail**. Unknown, repeated or ambiguous invoices stay for manual review. Record completed crafting batches so material costs transfer to the output, rather than disappear or count twice. Record lost deposits with **Log fee**.
- Fixed Forever grouped item results: `quantity` is listed supply, `buyoutAmount` is the single-item buyout. Search, craft quotes, purchase journal and vendor verification now agree. Commodities retain their confirmed purchase quantity and total.
- Existing suspicious non-commodity purchases are preserved and marked **[REVIEW]**; their stock, profit and dependent craft costs are excluded. In Ledger, select the row and enter the **verified purchased quantity and total paid**, then **Correct reviewed purchase**. Original values remain in its audit trail. Used inputs require undoing dependent crafts first; reconcile sold quantities before correction. Never guess from remaining bag counts. Historical item prices that may contain the old division error are archived and require fresh observations.
- No new addon dependencies. Tested with Lua 5.1 and synthetic WoW API/UI fixtures; this release has not been live-tested in WoW.

## Crafting workflow (2.3.0)

Market Tools opens **Professions**. The redundant Opportunities page is gone; your saved plan is preserved.

1. On **Professions**, import recipes with **Read open profession**. Select a learned recipe and click **Plan craft**. It adds one craft and opens the plan with that recipe selected.
2. **Crafting plan (N)** opens your saved plan at any time. Recipes are on the left; their combined materials are on the right. Select a recipe, change **Crafts**, then **Apply** (or Enter). **Remove recipe** removes only that entry. Output counts and material needs update together.
3. At the AH, click **Refresh plan prices**. Only missing, partial or older-than-five-minute depth is queued, sequentially. The status shows progress, requests, waits and errors. **Cancel refresh** stops our queue. An external full scan blocks our searches until its result events settle; this is a best-effort public-API guard.
4. Select a shared material and **Open material AH**. The plan stays open. Buy vendor materials from a supplier. Native AH purchases still require confirmation; verify the actual price. Confirmed purchases enter the existing ledger.
5. Craft in the game's profession window, then select the planned recipe and **Record crafts...**. The planned quantity is prefilled; enter only the amount actually completed before recording. Recorded batches reduce the plan; undo restores them.
6. **Results** shows recorded proceeds, profit and stock. At the mailbox, **Read invoices** imports unambiguous completed sales without collecting mail. Ambiguous invoices require Ledger reconciliation. Lost auction deposits are logged manually.

**Advanced options** holds budget, reserved gold, market-share/stock-day scenarios, setup costs, material price caps and buy/craft routes. **Suggest crafts** fills a suggested count for review; Apply commits it. Fresh AHledger estimates and recent own-auction stock are required. No new dependencies; AHledger remains optional. `[Craft]` rows are intermediate steps, recorded using **Record intermediate...**.

**Estimate boundaries:** Grouped item results are individually purchasable; commodity quotes consume exact unit demand. Missing prices never become zero. Replacement cost and cash needed are distinct. Auto retains owned intermediates and buys the shortfall rather than optimizing mixed crafting. Bags exclude bank/mail. Planning caps filter estimates, not native purchases. Asking prices and market-share scenarios do not guarantee sales. Unknown requirements can block profit estimates.

## Download and install

**[Download the latest installable ZIP](https://github.com/tDavid93/GuildMarketTools/releases/latest)**

1. Download `GuildMarketTools-2.4.0.zip` from release assets, not the Source code ZIP.
2. Exit WoW and extract into `_forever_/Interface/AddOns/`.
3. Check that `Interface/AddOns/GuildMarketTools/GuildMarketTools.toc` exists.
4. Start WoW and enable **Guild Market Tools**.


Updates replace the addon folder while WoW is closed. Keep your WTF folder: it contains your own market history and ledger. Disable legacy copies of the same market/vendor modules.

## Open

- Minimap coin: **left click** Market Tools, **right click** Professions; drag to move.
- AH title bar: **Market Tools** button.
- Commands: `/gmtools` or `/guildmarket`, `/gmvendor`, `/gmvalue`.

## Features

- Market deals, vendor bargains, price history, watchlist and purchase journal.
- Current listing verification before vendor-buy actions; purchases require user action.
- Market depth: loaded supply and price distribution, not actual sales volume.
- Professions: recipe filters and explicit sequential AH price refreshes.
- Vendor ingredients priced per unit; merchant quotes account for bundle size.
- Requirements across all 12 professions: 2493 spell-keyed records.
- Setup costs allocated across the planned craft count in estimated profit.
- Craft shopping with clickable material searches and a persistent panel.
- Confirmed AH purchase tracking and actual-cost allocation to completed batches.

## First use

Open each profession and choose **Read open profession**. At the AH select a recipe and **Refresh prices**. Set your planned craft count in **Buy materials**. Keep **Buy required setup** enabled when acquiring new tools/camp equipment; disable it when using existing setup. Other recipes default to one craft with new setup.

Confirmed AH purchases with verified prices are journaled automatically. Merchant price observations are estimates, not purchase receipts. Earlier stock and vendor purchases may require manual cost entry. Record completed crafts and actual output quantity in **Production costs**. The addon does not craft automatically.

## Dependencies

**No other addon is required.**
Use the WoW Forever-compatible version of each optional integration.

| Addon | Required? | Used for | Without it |
| --- | --- | --- | --- |
| Auctionator | Optional, recommended | Item-tooltip AH price and price age through its public API | Tooltip vendor value remains available; AH comparison needs Auctionator data. Market/recipe queries still use the native AH. |
| AHledger | Optional | Estimated daily sales and community prices in Professions | Local scans and profit calculations work; provider fields show `--`. |
| AtlasLootContinued | Optional, recommended | Minimum profession skill and teaching-recipe metadata | Bundled learning metadata is used where available. Unknown character levels remain labelled; trainer candidates can be checked at the trainer. |
| EllesmereUI, TSM, Baganator or other bag addons | No | Not dependencies | Market Tools works without them. |
| LibDBIcon / LibDataBroker | No | Not dependencies | The minimap button is built in. |

Optional integrations are declared in the TOC as `OptionalDeps`, not mandatory
`Dependencies`. Install them separately; they are not bundled in the ZIP.
Python and `lupa` are needed only for developers running tests, not for players.

## Updates

Every maintained addon change is published to this repository and as a new
versioned ZIP with release notes and a checksum. Use the [latest release](https://github.com/tDavid93/GuildMarketTools/releases/latest)
to keep guild installations on the same version. Check the version in the game's
AddOns list. GitHub publication does **not** automatically update installed copies;
each player must replace their addon folder with the new release while WoW is closed.

## Compatibility and limitations

Targets WoW Forever interface **16001**. Other game clients are not supported. No required dependencies. Auctionator optionally supplies tooltip prices; AtlasLoot optionally supplies profession-skill and teaching-recipe metadata. EllesmereUI, TSM and bag addons are not required.

Profit is an estimate based on observed asking prices, configured AH fee and relist reserve. Missing, stale or unknown inputs are labelled. Cooldown opportunity cost is not assigned a fictional gold value; nearby station availability must be checked in the profession window. Versioned requirement data can lag hotfixes.

New installs start with empty personal data. No guild synchronization or remote realm price feed is included. Releases contain no account credentials or player SavedVariables.

Automated checks use Lua 5.1 with mocked WoW APIs. They do not replace in-game compatibility testing. For issues, include addon/client version, reproduction steps and the Lua error; omit private SavedVariables.

## Development

```sh
python -m pip install -r requirements-dev.txt
python scripts/check.py
python scripts/package.py
```

Runtime code is in `GuildMarketTools/`; tests use synthetic fixtures. The allowlisted release archive is written to `dist/` with one `GuildMarketTools/` root.

## License and data

Original code: MIT, see [LICENSE](LICENSE).

Requirement data derives from [ExcEssIv3/profit](https://github.com/ExcEssIv3/profit), build `1.60.1.70888`, commit `bbf0b653f8c14544e77d261fc2cb8b4606656b69`. Its MIT notice is included in `GuildMarketTools/LICENSE-Profit.txt`.

Nine gathering requirement facts come from [maf2414/wow-forever-talents](https://github.com/maf2414/wow-forever-talents/blob/bab6cc7556feb95978c11ecb64aaa403a1bf19dd/docs/professions-data.json), build `1.60.1.69876`, with separate source labels in-game. These are recipe requirements, not auction prices. No third-party addon code is bundled.

### Learning filter

**Learnable / check trainer** includes unlearned recipes at your recorded profession skill. Known character-level limits still apply. Trainer-taught recipes without a verified character-level requirement are included as **Check trainer**, not guaranteed learnable. Item-taught recipes with unknown character requirements remain excluded. The bundled database supplies minimum skill and teaching-item IDs without AtlasLoot where available. Open the profession and use **Read open profession** to refresh skill and learned status; the addon cannot infer an unimported profession or another character's skill.

### Missing price diagnostics

The price-status column distinguishes No sale price, Missing mats and Missing setup. Select a recipe to see the item name/ID, its role and why the quote is unavailable. Unknown names request client item data automatically. A known cost subtotal remains visible when total cost is incomplete; it is not a profit estimate. Missing AH quotes are not replaced with fabricated prices. Recursive intermediate crafting and recipe-rank selection are not implemented by this update.

### Vendor material defaults

Threads, dyes and common vendor supplies have bundled neutral per-unit estimates, so crafting costs do not require a prior merchant visit. Coarse Thread defaults to 10 copper and Fine Thread to 100 copper. A valid saved merchant quote (including reputation discounts and bundle normalization) overrides the default. Unknown vendor items remain explicitly unpriced. Defaults derive from the same MIT-licensed Profit snapshot, Data/Items.lua; they are estimates, not actual purchase records. Missing output AH quotes still prevent a profit estimate, but complete material costs remain visible.

## Recipe sharing and market supply

Professions now separates Summary, Materials, Market and Setup details. Select a recipe, then use **Link to chat**, or **Shift-click** its row, to insert the crafted item link into chat. Nothing is sent automatically. Uncached item links request client data; click again after it loads.

**Copy Wowhead link** opens a selected URL: press Ctrl+C. It links directly to the crafting spell in Wowhead’s Forever database, with a crafted-item link or Forever name search as fallback when an ID is unavailable.

The **Market** detail tab shows available units, loaded asking value, auction count where known, weighted median and quartiles. Use **Market depth → Refresh AH depth** at the auction house for detailed results. Browse-only observations show quantity without inventing a market value. Age and partial coverage are explicit. Supply is not sales volume: sale velocity remains unknown without completed-sale evidence.


## Optional AHledger integration

Install [AHledger](https://www.curseforge.com/wow/addons/ahledger) separately (0.9.8+, latest Forever release recommended). It is not bundled in our ZIP. Integration uses public AHledgerAPI version 1. Restart the game after installing a new addon.

Professions has a sortable **Est. sold/day** column for estimated units sold across the whole market. Zero is a known zero estimate; `--` means unknown; `*` marks old/unknown age or a bundled snapshot. Data older than one hour is marked old. Summary shows the provider median; Market shows minimum, median, 7/30-day medians, 30-day range, listed units, market identity and table age. These are provider estimates, not guaranteed sales.

Local AH crafting costs and profit are unchanged. Provider data is not copied into local price history. Prices from AHledger (ahledger.com) is credited where shown.

For current community data use the free [AHledger Sync](https://ahledger.com/download): select SavedVariables/AHledger.lua and connect your own AHledger account. Downloaded prices appear after `/reload`. Check the market shown in the Market details; AHledger controls it via `/ahl market`. Use `/ahl scanner on` to suppress AHledger’s additional UI.

Chat linking now supports Forever’s ChatFrameUtil API as well as legacy clients. The button or Shift-click inserts the crafted item into chat without sending it.

## Full-scan performance (2.1.9)

Vendor Deals no longer reprocesses a full AH snapshot for every item-data event, including while its window is hidden. Finish your Auctionator scan first, then open Vendor or click **Use cached data (no request)**. Selected-category searches still update their visible results. No dependency changes.
