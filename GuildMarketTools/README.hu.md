# Guild Market Tools

## Javítások a 2.6.1-ben

A Limit buy és a Vendor Deals a kliens tényleges `GetItemKeyInfo.isCommodity` mezőjét olvassa: megszűnik a hibás „Item type not loaded” üzenet. A Limit buy összevonja ugyanazon commodity alapanyag régi itemszint-változatait (például a 0-s és 40-es Mageweave Cloth bejegyzést), a felszerelések valódi változatait viszont megtartja. A mentett árakat nem írja át. Nincs új függőség. A regressziós tesztek a valódi API adatszerkezetét modellezik; élő vásárlás nem történt.

## Árplafonos vásárlás (2.7.0)

A **Limit buy** a Professions és a piaci oldalakról érhető el; parancsa `/gmtbuy`. A piaci listán kijelölt tárgy pontos változatát átveszi. Keress **tárgynévvel**, majd kattints a találatra. A **Search AH** friss név szerinti keresést indít, az ablak nyitva marad. ID és link is használható. A találatok szintet és változatot mutatnak; hatnál több találat esetén pontosítsd a nevet.

1. **Max/unit**: maximális darabár. **Total cap**: teljes költési plafon. Mindkettő gold/silver/copper mezőkben adható meg. Válassz mennyiséget vagy **All matching offers** módot: a legolcsóbb, árplafon alatti kínálatból a megmaradt keretbe és a nálad lévő pénzbe férő mennyiséget ajánlja fel. Commodity alapanyagból legfeljebb 10 000 darab egy adag; egyedi aukciónál továbbra is vételenként kell kattintani.
2. Nyitott AH-nál **Refresh offers**: egyetlen célzott keresés, nem teljes scan és nem automatikusan ismétlődő keresés.
3. Egyedi aukciónál **Buy one**, majd visszaigazolás után új Refresh. Commodity alapanyagnál **Buy selected quantity**: egyetlen kattintás engedélyezi a kijelzett adag megvételét. Lekéri a friss szerverárat, és megfelelő ár esetén második kattintás nélkül befejezi ezt az egy vételt. Magasabb végösszeg, árplafon feletti ár, kevés pénz, megszakítás vagy más AH-művelet esetén nem vásárol. Előzetes Buy kattintás nélkül egy szerverválasz sem indíthat vételt.
4. A **Spent / reserved** minden Limit buy vásárlás közös számlálója, reload után is megmarad. Az elküldött vásárlások, a bizonytalanok is, fogyasztják a keretet. A **Reset spent counter** új keretet kezd, ha nincs függő vásárlás; pénzt nem térít vissza. Hiányzó visszaigazolásnál ellenőrizd a postát és pénzedet, csak utána használd az **I checked mail / gold** gombot: feloldja a zárolást, de az összeget megtartja a számlálóban.
5. A keresés és az előnézet időkorlátja 30 másodperc. Buy után a szervernek nyolc másodpercen belül kell friss árat adnia; késői válasz nem indíthat vásárlást. A hiányos találati listához az addon lekéri a további oldalakat az AH terhelési korlátját betartva. Mezőmódosítás, ablak/AH bezárása, harc vagy más AH-művelet törli a még el nem küldött ajánlatot. Bizonytalan vásárlást ne ismételj meg vakon.

Minden vételt Buy kattintás indít; a szerver válasza csak ezt az egy engedélyezett vételt fejezheti be. Nincs felügyelet nélküli ismételt vásárlás vagy újrapróbálkozás. A vásárlási napló figyeli ezeket is. Az ablakok háttere tömör, a Limit buy külön felső rétegre kerül, hogy az alatta lévő szöveg ne üssön át. Nincs új függőség. Lua 5.1 API/UI-szimulációkkal tesztelve; élő játékbeli vizuális ellenőrzés és vásárlás nem történt.

[English documentation](README.md) · **Magyar útmutató**

Aukciós és szakmakezelő eszközök WoW Foreverhez. Az addon játékbeli felülete angol nyelvű; ez a dokumentum a magyar használati útmutató. Karakterspecifikus UI-t, billentyűkiosztást vagy táskabeállításokat nem tartalmaz.

## Kereskedés és elszámolás (2.4.0)

- **Spread finder** a gyártási tervből, vagy `/gmspread`. Nyitott AH-nál **Refresh tracked items**: a Watchlist és a megtanult receptek késztermékeit/alapanyagait a meglévő, védett soron keresztül frissíti. A játék saját AH-keresőjében megnyitott más tárgy teljes kínálata is bekerülhet.
- Alapérték: legalább **5g becsült összprofit**, **20% ROI**, legfeljebb **25g pozíciónként**, **50g készpénztartalék**, **100 darab**. Átírható, Apply menti. A keret soronként érvényes; nem szabad minden találatot egyszerre megvenni ugyanabból a keretből.
- Minden olcsóbb árszint teljes mennyiségét kifizeti a számítás. AH-jutalékot és a Settingsben megadott darabonkénti újralistázási tartalékot levonja; ha van, a múltbeli hirdetési ár korlátozza az eladási célt. Tízszázalékos áresés után sem lehet negatív a becslés. Csak teljes, legfeljebb ötperces kínálatból keres. Nem vásárol, nem hirdet és nem töröl automatikusan. A következő hirdetési ár nem bizonyított kereslet vagy eladási sebesség.
- A **Results** tárgy/változat szerint mutatja az eladott mennyiséget, ténylegesen rögzített profitot és megmaradt bekerülési értéket. Külön látszik a levélből igazolt és a kézi/régi profit. Az elveszett letét egyszer kerül levonásra az összesítésből; a visszakapott letét nem eladási bevétel. A tárgysorok profitjából a tárgyhoz nem rendelt költség még nincs levonva. A vételtől a rögzítésig mért idő nem pontos eladási idő.
- Postaládánál **Read invoices**, az aukciós levelek felvétele előtt. A nem azonosítható, ismétlődő és kétértelmű levelek kézi egyeztetést kérnek. A kész gyártást is rögzítsd, hogy az alapanyag bekerülési értéke átkerüljön a késztermékbe. Elveszett letét: **Log fee**.
- Javítva a csoportos tárgytalálatok kezelése: a `quantity` kínálatot, a `buyoutAmount` egy tárgy vételárát jelenti. A keresés, craftárajánlat, vételi napló és vendor-ellenőrzés ezt követi. A commodity vétel továbbra is az igazolt mennyiséggel és teljes árral kerül be.
- A régi, gyanús vételek megmaradnak, **[REVIEW]** jelöléssel. Készletük, profitjuk és függő craftköltségük kimarad az elszámolásból. Ledger: sor kijelölése, **ellenőrzött megvett darabszám és teljes kifizetett összeg**, majd **Correct reviewed purchase**. Az eredeti értékek megmaradnak a javítási naplóban. Felhasznált alapanyagnál előbb a függő craftokat kell visszavonni; túl sok naplózott eladásnál előbb az eladást egyeztetni. A táskában maradt mennyiségből ne tippelj. A korábbi osztási hibával érinthető ártörténet archiválva marad, új megfigyelés kell.
- Nincs új addonfüggőség. Lua 5.1-es és szintetikus WoW API/UI tesztekkel ellenőrizve; élő játékbeli teszt még nem történt.

## Gyártási folyamat (2.3.0)

A Market Tools a **Professions** oldalon nyílik meg. A külön Opportunities oldal megszűnt; a mentett gyártási terv megmarad.

1. A **Professions** oldalon a **Read open profession** beolvassa a recepteket. Válassz egy megtanult receptet, majd **Plan craft**: hozzáad egy gyártást, és megnyitja a tervet a kijelölt recepttel.
2. A **Crafting plan (N)** bármikor megnyitja a mentett tervet. Balra a receptek, jobbra az összesített alapanyagok látszanak. Válassz receptet, írd át a **Crafts** számot, majd **Apply** vagy Enter. A **Remove recipe** csak azt a receptet veszi ki. A késztermékek és alapanyagok mennyisége együtt frissül.
3. Nyitott AH-nál **Refresh plan prices**. Csak a hiányzó, részleges vagy öt percnél régebbi kínálati adatot kéri le, sorban. Alul látszik az állapot, a kérésszám, várakozás és hiba. A **Cancel refresh** a saját frissítésünket állítja le. Észlelt külső full scan alatt várunk; ez nyilvános API-ra épülő védelem, nem más addonok vezérlése.
4. Válassz alapanyagot, majd **Open material AH**. A terv nyitva marad. A vendoranyagokat kereskedőtől vedd. A tényleges vételt az AH-ban erősíted meg, az aktuális ár ellenőrzésével; az igazolt vételek bekerülnek a naplóba.
5. Gyárts a játék szakmaablakában, majd a terv receptjén **Record crafts...**. A tervezett mennyiséget előre kitölti; rögzítés előtt írd át a ténylegesen elkészült mennyiségre. A rögzített gyártás csökkenti a tervet, visszavonása helyreállítja.
6. A **Results** mutatja a naplózott bevételt, profitot és készletet. Postaládánál **Read invoices** beolvassa az egyértelmű befejezett eladásokat, levelet nem vesz fel. A bizonytalan tételek a Ledgerben egyeztethetők. Az elveszett aukciós letét kézzel rögzítendő.

Az **Advanced options** rejti a keretet, megtartandó goldot, piaci részesedés/készletnap becslést, setup költségeket, alapanyagár-korlátot és vétel/gyártás útvonalakat. A **Suggest crafts** kitölti a javasolt mennyiséget; az Apply menti. Ehhez friss AHledger- és sajátaukció-adat kell. Nincs új függőség; az AHledger továbbra is opcionális. A `[Craft]` sorok köztes gyártások, a **Record intermediate...** gombbal naplózhatók.

**Becslési korlátok:** A csoportos tárgytalálatok darabonként vehetők; commoditynél a kért darabszámot árazza. A hiányzó ár nem nulla. Az újravásárlási költség és készpénzigény külön érték. Az Auto megtartja a meglévő köztes termékeket és a hiányt megveszi. A táskaszám nem tartalmaz bankot/postát. A tervezési árkorlát nem korlátozza az AH-ban végzett vásárlást. A hirdetési ár és piaci forgatókönyv nem garantált eladás. Ismeretlen követelmények megakadályozhatják a profitbecslést.

## Letöltés és telepítés

**[A legújabb telepíthető kiadás letöltése](https://github.com/tDavid93/GuildMarketTools/releases/latest)**

1. A kiadás mellékletei közül a `GuildMarketTools-2.4.0.zip` fájlt töltsd le, ne a **Source code** ZIP-et.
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
