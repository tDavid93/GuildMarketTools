# Guild Market Tools

[English documentation](README.md) · **Magyar útmutató**

Aukciós és szakmakezelő eszközök WoW Foreverhez. Az addon játékbeli felülete angol nyelvű; ez a dokumentum a magyar használati útmutató. Karakterspecifikus UI-t, billentyűkiosztást vagy táskabeállításokat nem tartalmaz.

## 2.2.1 játékbeli ellenőrzés

Kétreceptes terv és sikeres árfrissítés ellenőrizve a kliensben. Javítva a hibás címsor, a zsúfolt lábléc, a duplázott státusz és a felesleges setup-lekérdezés. Az első AH-kérés időtúllépést adott, az újrapróbálás sikeres volt; az időszakos hiba oka még nem igazolt. Vásárlást és postai elszámolást nem teszteltünk. Nincs függőségváltozás.

## Kereskedési munkafelület (2.2.0)

A minimap/AH gomb és a `/gmtools` most az **Opportunities → Plan → Materials → Results** felületet nyitja (`/gmplan` is használható). A korábbi Professions, Deals, Vendor és Ledger továbbra is elérhető. Nincs új kötelező függőség; a piaci forgás alapján adott javaslathoz az opcionális AHledger szükséges.

1. Olvasd be a megtanult recepteket a Professions oldalon. Az Opportunities alatt válassz receptet, add meg a Crafts mennyiséget, majd Add to plan. Állítsd be a költségkeretet és a megtartandó goldot.
2. Több recept alapanyagait közös listába vonja össze, a táskában levő készletet egyszer vonja le. Az Auto összehasonlítja a köztes termék megvételét a megtanult receptből való gyártással; a Route gombbal Buy/Craft kényszeríthető. Előbb a köztes termékeket gyártsd le, és minden elkészült adagot rögzíts a Production costs alatt. A rögzítés csökkenti a tervet; a visszavonás visszaállítja.
3. A Refresh missing prices csak a hiányzó, részleges vagy öt percnél régebbi mélységi adatokat kéri le, sorban, ismétlések nélkül. Észlelt külső full scan alatt vár; a megfigyelt eredményesemények elcsendesedése után folytat. Ez publikus API-ra épülő védelem, más addonokat nem vezérel. Látható státusz, kérésszám, megszakítás és időkorlát segít. Külső kézi keresés megszakítja a saját sort.
4. Az Open material AH mellett a munkafelület elérhető marad. A vételt a játék AH-felületén erősíted meg; a meglévő vásárláskövető rögzíti a visszaigazolt tranzakciót. A tervezési árplafon a becslést szűri, **nem korlátozza a natív vásárlást**: ellenőrizd az árat jóváhagyás előtt.
5. A Results a naplózott bevételt, realizált profitot, bent maradt készletköltséget és nullszaldós árat mutatja. Nyitott postaládánál a Read invoices beolvassa az egyértelmű befejezett eladásokat, levelet nem vesz fel. Az azonos/ismételt bizonylatokat és bizonytalan itemváltozatokat kézi Ledger-egyeztetésre hagyja. Az elveszett aukciós letét kézzel rögzítendő; a visszajáró letét nem eladási bevétel.

**A becslés korlátai:** Ár szerint növekvő kínálatból számol, oszthatatlan stacknél a teljes vételt és a többletet felszámítja. Ez konzervatív számítás, nem minden stackkombináció teljes optimalizálása. A hiányzó ár nem nulla. Külön kezeli az újravásárlási költséget, a szükséges készpénzt és a meglévő készlet ismert beszerzési árát. Az Auto a meglévő köztes terméket felhasználja és a hiányt megveszi; a részleges gyártás/vásárlás keverékét nem optimalizálja. A táskaszám nem tartalmaz bankot/postát: a postán váró vétel már naplózott lehet, de még nem használható táskakészlet.

**Mennyiségi javaslat:** Friss AHledger napi eladási becslés, friss saját aukciós készlet, táskaadat, megfelelő keret és profit szükséges. Alapértelmezés: a jelzett piac 5%-a két napra; a Market share / Stock days mezőkkel módosítható. Ez forgatókönyv, nem garantált személyes eladási ütem. Elégtelen keret/profit esetén nem ad javaslatot, nem próbál végig minden kisebb adagot. A hirdetési ár nem garantált bevétel. A setup költségét csak akkor kapcsold ki, ha már biztosított; cooldown és ismeretlen követelmény mellett nem ad biztos profitbecslést.

Ellenőrzés: Lua 5.1 szintaxis és szimulált működési/UI-tesztek. A tényleges játékbeli megjelenítés, postafiók-API és Auctionator melletti működés még játékbeli ellenőrzést igényel.

## Letöltés és telepítés

**[A legújabb telepíthető kiadás letöltése](https://github.com/tDavid93/GuildMarketTools/releases/latest)**

1. A kiadás mellékletei közül a `GuildMarketTools-2.2.1.zip` fájlt töltsd le, ne a **Source code** ZIP-et.
2. Lépj ki a játékból, és csomagold ki az `_forever_/Interface/AddOns/` mappába.
3. Ellenőrizd, hogy ez az elérési út létezik: `Interface/AddOns/GuildMarketTools/GuildMarketTools.toc`.
4. Indítsd el a játékot, és engedélyezd a **Guild Market Tools** addont az AddOns listában.

Frissítéskor a játék bezárása után cseréld le az addon mappáját. A **WTF mappát tartsd meg**: abban vannak a saját beállításaid, ártörténeted és vásárlási naplód. A korábbi, azonos funkciójú market/vendor modulokat ne futtasd párhuzamosan ezzel az addonnal.

## Megnyitás

- **Minimap melletti érmeikon:** bal kattintásra Market Tools, jobb kattintásra Professions. Húzással áthelyezhető.
- **Az aukciós ház címsorában:** Market Tools gomb.
- **Parancsok:** `/gmtools` vagy `/guildmarket`; vendorajánlatokhoz `/gmvendor`; itemtooltip-beállításokhoz `/gmvalue`.

## Funkciók

- Piaci ajánlatok, vendorár alatti aukciók, ártörténet, figyelőlista és vásárlási napló.
- Az aktuális aukció árának és mennyiségének ellenőrzése a vendoros vétel előtt. A vásárláshoz felhasználói művelet kell.
- Piaci kínálat és áreloszlás: a betöltött ajánlatokat mutatja, nem a tényleges eladások számát.
- Receptszűrők és külön indítható, egymás után végzett AH-árfrissítések.
- Vendoros alapanyagok darabára, a kereskedőnél látott csomagméret figyelembevételével.
- Mind a 12 szakmát lefedő követelményadatbázis, 2493 receptazonosítóval.
- A szükséges eszközök és előkészítés költségének elosztása a tervezett craftok között.
- Kattintható alapanyagkeresés, nyitva maradó beszerzési panellel.
- Visszaigazolt AH-vásárlások naplózása és tényleges költségük hozzárendelése a kész gyártási tételekhez.

## Első használat és gyártás

1. Nyisd meg a szakmádat, majd kattints a **Read open profession** gombra. Ezt minden használt szakmánál végezd el.
2. Az AH-nál válassz receptet, és indítsd el a **Refresh prices** műveletet.
3. A **Buy materials** panelen add meg, hány craftot tervezel, majd nyomd meg az **Update plan** gombot.
4. A **Buy required setup** maradjon bekapcsolva, ha új eszközöket vagy tábori felszerelést veszel. Meglévő felszerelés használatakor kapcsold ki.
5. Az alapanyag linkjével keresd meg az ajánlatokat. Az AH saját vásárlófelületén vásárolj; a beszerzési panel nyitva marad.
6. Az elkészült craftok számát és a ténylegesen előállított mennyiséget a **Production costs** alatt rögzítsd.

Az aktív terv profitja a megadott craftszámmal osztja el az egyszeri előkészítési költséget. Terv nélküli recepteknél egy crafttal és új felszerelés beszerzésével számol.

A visszaigazolt AH-vásárlás mennyisége és ellenőrzött ára automatikusan naplózható. A kereskedőnél megfigyelt ár azonban **nem vásárlási bizonylat**. A korábban meglévő készlethez és a vendoros vásárlásokhoz kézi költségrögzítés is szükséges lehet. Az addon nem gyárt automatikusan.

## Függőségek

**Nincs kötelező másik addon.** Az opcionális kiegészítőkből WoW Foreverrel kompatibilis verziót használj.

| Addon | Szükséges? | Mire használjuk? | Mi történik nélküle? |
| --- | --- | --- | --- |
| Auctionator | Opcionális, ajánlott | Az itemtooltip AH-ára és az ár kora a nyilvános API-n keresztül | A vendorérték megmarad; a tooltip AH-összehasonlításához Auctionator-adat kell. A Market Tools saját AH-lekérdezései tovább működnek. |
| AHledger | Opcionális | Becsült napi eladás és közösségi árak a Professions nézetben | A saját scan és profitkalkuláció tovább működik; az AHledger-adatok helyén `--` látszik. |
| AtlasLootContinued | Opcionális, ajánlott | Minimális szakmaszint és a receptet tanító tárgy adatai | A beépített tanulási adatok használhatók, ahol rendelkezésre állnak. Az ismeretlen karakterszintet jelöli; a tréneres jelölteket a trénernél kell ellenőrizni. |
| EllesmereUI, TSM, Baganator és más táskaaddonok | Nem | Nem függőségek | Az addon nélkülük is működik. |
| LibDBIcon / LibDataBroker | Nem | Nem függőségek | A minimapgomb beépített. |

A receptkövetelmény-adatbázis a csomag része. Az opcionális addonokat külön kell telepíteni; nem csomagoljuk őket a ZIP-be. A TOC fájlban `OptionalDeps` jelöli őket, nem kötelező `Dependencies`. Python és `lupa` csak a fejlesztői tesztekhez kell, játékosként nincs rájuk szükséged.

## Frissítések

Minden elkészült addonmódosításhoz frissül a GitHub-repo, és új verziózott ZIP készül változásjegyzékkel és ellenőrzőösszeggel. A guildben a **[legújabb kiadást](https://github.com/tDavid93/GuildMarketTools/releases/latest)** használjátok; a verzió a játék AddOns listájában ellenőrizhető.

A GitHubra feltöltés **nem frissíti automatikusan** a telepített példányokat. Minden játékosnak le kell töltenie az új ZIP-et, és bezárt játék mellett lecserélnie az addon mappáját.

## Kompatibilitás és korlátok

Az addon WoW Foreverhez, **16001-es interfészverzióhoz** készült. Más WoW-kliensek nem támogatottak.

A profit becslés: megfigyelt hirdetési árakon, a beállított AH-jutalékon és újralistázási tartalékon alapul. Nem garantált eladási bevétel. A hiányzó, elavult vagy ismeretlen adatokat külön jelöli. A cooldown idejéhez nem rendel kitalált goldköltséget; a közeli állomás tényleges elérhetőségét a szakmaablakban kell ellenőrizni. A követelményadatbázis a játék hotfixeihez képest késhet.

Új telepítésnél a személyes adatok üresek. Nincs beépített guildszinkronizáció vagy külső, folyamatos realmár-adatfolyam. A kiadások nem tartalmaznak fiókadatokat vagy játékosmentéseket.

Az automatikus tesztek Lua 5.1-et és szimulált WoW API-t használnak; nem helyettesítik a játékbeli próbát. Hibajelentéshez add meg az addon és a kliens verzióját, a reprodukció lépéseit és a Lua-hibát. Személyes SavedVariables fájlokat ne mellékelj nyilvánosan.

## Fejlesztés

```sh
python -m pip install -r requirements-dev.txt
python scripts/check.py
python scripts/package.py
```

A futó addon forrása a `GuildMarketTools/` könyvtárban van. A tesztek mesterséges adatokkal dolgoznak. A csomagoló csak az engedélyezett fájlokat teszi a `dist/` mappában létrejövő ZIP-be, egyetlen `GuildMarketTools/` gyökérmappával.

## Licenc és adatforrások

A saját kód MIT-licencű: [LICENSE](LICENSE).

A követelményadatok alapja az [ExcEssIv3/profit](https://github.com/ExcEssIv3/profit) adatbázisa, `1.60.1.70888` build, `bbf0b653f8c14544e77d261fc2cb8b4606656b69` commit. MIT-licence a csomag `LICENSE-Profit.txt` fájljában is megtalálható.

Kilenc gathering-recept követelményadata a [maf2414/wow-forever-talents](https://github.com/maf2414/wow-forever-talents/blob/bab6cc7556feb95978c11ecb64aaa403a1bf19dd/docs/professions-data.json) forrásból származik, `1.60.1.69876` buildből; a felületen külön forrásjelölést kapnak. Ezek receptadatok, nem aukciós árak. Más addon futtatható kódját nem csomagoljuk a kiadásba.

### Tanulhatósági szűrő

A **Learnable / check trainer** az elmentett szakmaszinteddel elérhető, még nem ismert recepteket mutatja. Az ismert karakterkövetelményeket továbbra is ellenőrzi. Az ismeretlen karakterkövetelményű tréneres receptek **Check trainer** jelöléssel jelennek meg: ezek tanulhatóságát a trénernél ellenőrizd. A tanító tárgyas receptek ismeretlen karakterkövetelménnyel kimaradnak. A beépített adatbázis AtlasLoot nélkül is szolgáltat minimális szakmaszintet és tanító tárgyazonosítót, ahol van adat. Nyisd meg a szakmát és használd a **Read open profession** gombot a szakmaszint és a megtanult receptek frissítéséhez; be nem olvasott szakma vagy másik karakter szakmaszintjét nem tudja kitalálni.

### Hiányzó árak vizsgálata

A státusz külön jelzi a hiányzó eladási árat (No sale price), alapanyagárat (Missing mats) és eszközárat (Missing setup). A receptre kattintva látható az érintett tárgy neve, azonosítója, szerepe és a hiány oka. Az ismeretlen neveket automatikusan lekéri a kliensből. Hiányos teljes költségnél az ismert részösszeg megmarad, de ez nem profitbecslés. Hiányzó AH-ajánlatot nem helyettesít kitalált árral. Ez a frissítés nem vezet be rekurzív köztesalapanyag-gyártást vagy recept-rangválasztást.

### Vendoros alapanyagok alapárai

A cérnák, festékek és gyakori vendoros alapanyagok kedvezmény nélküli darabára beépített becslésként elérhető, így nem kell előbb kereskedőhöz menni a költségszámításhoz. A Coarse Thread alapára 10 réz, a Fine Threadé 100 réz. Az érvényes, elmentett kereskedői ár — kedvezménnyel és csomagmérettel együtt — felülírja az alapárat. Az ismeretlen vendoros tételek ára továbbra is hiányzó marad. Az adatok a már hivatkozott, MIT-licencű Profit-adatforrás Data/Items.lua állományából származnak; becslések, nem vásárlási bizonylatok. Hiányzó eladási AH-árnál nincs profitbecslés, de a teljesen ismert alapanyagköltség látható marad.

## Receptek megosztása és piaci kínálat

A Professions részletei Summary, Materials, Market és Setup fülekre tagolódnak. Válassz receptet, majd a **Link to chat** gombbal vagy a soron **Shift-kattintással** illeszd a késztermék linkjét a chatbe. Az addon nem küldi el az üzenetet. Ha a tárgy linkje még nincs betöltve, az adatlekérés után kattints újra.

A **Copy Wowhead link** kijelölt URL-t nyit meg: Ctrl+C-vel másolható. Közvetlenül a Wowhead Forever adatbázisában lévő gyártási receptre mutat. Receptazonosító nélkül a késztermék oldalát, azonosítók hiányában a Forever névkeresőt használja.

A **Market** részletfül a kínálat darabszámát, a betöltött ajánlatok összértékét, az ismert aukciószámot, valamint a mennyiséggel súlyozott mediánt és kvartiliseket mutatja. Részletes adatokhoz az AH-nál: **Market depth → Refresh AH depth**. Egyszerű böngészési adatból csak mennyiséget mutat, összértéket nem talál ki. Látható az adatok kora és részleges volta. A kínálat nem eladási volumen; igazolt eladási adatok nélkül a forgási sebesség ismeretlen.


## AHledger integráció (opcionális)

Telepítsd az [AHledger addont](https://www.curseforge.com/wow/addons/ahledger) (0.9.8 vagy újabb, ajánlott a legfrissebb Forever-verzió). Külön telepítendő, nincs a Guild Market Tools ZIP-ben. Az integráció a nyilvános AHledgerAPI 1-es verzióját használja. Új addon telepítése után indítsd újra a játékot.

A Professions **Est. sold/day** oszlopa rendezhető, és az egész piac becsült napi darabszámát mutatja. A nulla ismert nulla becslés, a `--` hiányzó adat; a `*` régi/ismeretlen korú adatot vagy csomagolt pillanatképet jelez. Az egy óránál régebbi adatot réginek jelöljük. A Summary fülön mediánár, a Market fülön minimum, medián, 7/30 napos medián, 30 napos ársáv, kínálat, piacazonosító és frissítési kor látható. Ez szolgáltatói becslés, nem garantált eladás.

A saját AH-árakból számolt költséget és profitot nem írjuk felül AHledger-adatokkal. Az adatokat nem másoljuk saját árhistorikába; a forrásmegjelölés látható a felületen.

Friss közösségi árakhoz az ingyenes [AHledger Sync](https://ahledger.com/download) használható: állítsd be a SavedVariables/AHledger.lua fájlt, majd kapcsolódj saját AHledger-fiókoddal. A letöltött árak `/reload` után kerülnek a játékba. Ellenőrizd a Market fülön a piacot; az AHledger `/ahl market` beállítása szabályozza. A `/ahl scanner on` kikapcsolja az AHledger saját kiegészítő felületeit.

A chatbe linkelés támogatja a Forever ChatFrameUtil API-ját is. Gomb vagy Shift-kattintás beilleszti a készterméket a chatbe, automatikus küldés nélkül.

## Teljes AH-scan teljesítmény (2.1.9)

A Vendor Deals nem dolgozza fel újra a teljes AH-listát minden itemadat-eseménynél, rejtett ablakkal sem. Várd meg az Auctionator scan végét, majd nyisd meg a Vendor fület vagy kattints a **Use cached data (no request)** gombra. A kiválasztott kategóriák keresése továbbra is frissíti a látható eredményeket. A függőségek nem változtak.
