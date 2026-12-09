## Limit buy (2.5.0)

Open **Limit buy** in Professions or the market pages, or use `/gmtbuy`. Select a market row first to carry its exact variant into the buyer. Otherwise enter an item ID or paste an item link (base item), a **maximum unit price** in gold/silver/copper, and the desired quantity.

1. Open the AH and click **Refresh offers**. This performs one targeted search; it does not start a full scan or an unattended refresh loop.
2. For item auctions, **Buy one** submits one exact auction ID at the displayed buyout. Forever grouped supply is not the purchased quantity. After confirmation the remaining count decreases; Refresh prepares the next purchase.
3. For commodities, **Check total** requests a server quote for the entire requested quantity, then **Confirm buy** submits it. Insufficient supply, a higher total than the preview, or any price above your ceiling cancels the quote.
4. Quotes expire after eight seconds. Changing limits, closing the window/AH, combat, or another AH action clears an unsubmitted quote. An unconfirmed purchase remains locked for the session; check mail/gold before reloading. Never repeat an uncertain purchase blindly.

Every submission requires a button click. No timer/event purchases, no automatic retries, no bindings to gameplay keys. Existing purchase-ledger hooks still observe these transactions. This uses public AH APIs; live compatibility still requires an in-game check. No new dependencies. Tested using synthetic Lua 5.1 API/UI fixtures; no live purchase was made.

---

## Árplafonos vásárlás (2.5.0)

A **Limit buy** gomb a Professions és a piaci oldalakról érhető el; parancsa `/gmtbuy`. A piaci listán kijelölt tárgy pontos változatát átveszi. Egyébként item ID-t vagy bemásolt tárgylinket adj meg (alaptárgy), majd a **maximális darabárat** gold/silver/copper mezőkben és a kívánt mennyiséget.

1. Nyitott AH-nál **Refresh offers**: egyetlen célzott keresés. Nem teljes scan és nem magától ismétlődő keresés.
2. Egyedi aukciónál **Buy one**: egy darab, pontos aukcióazonosítóval és a kijelzett áron. A Forever listájának csoportos mennyisége nem a vásárolt mennyiség. Sikeres visszaigazolás után csökken a hátralévő darabszám; új kereséshez Refresh.
3. Commodity alapanyagnál **Check total**, majd **Confirm buy**: a szerver a teljes kért mennyiségre ad árat. Kevés kínálat, az előnézetnél magasabb végösszeg vagy az árplafon túllépése esetén nincs vásárlás.
4. Az ajánlat nyolc másodpercig érvényes. Mezőmódosítás, ablak/AH bezárása, harc vagy más AH-művelet törli a még el nem küldött ajánlatot. A bizonytalan kimenetelű vásárlás zárolva marad a munkamenetben; reload előtt ellenőrizd a pénzt és a postát, ne ismételd meg vakon.

Minden vásárlást kattintás indít. Nincs időzített/eseményből történő vásárlás vagy automatikus újrapróbálkozás. A meglévő vásárlási napló figyeli ezeket is. Nincs új függőség. Lua 5.1 API/UI-szimulációkkal tesztelve; élő játékbeli vásárlás nem történt.
