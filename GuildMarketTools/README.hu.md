# Guild Market Tools

## Eladásra vár — 2.9.0

A minimap/AH gomb és a `/gmtools` most a **Ready to sell (Eladásra vár)** oldalt nyitja (`/gmstock`). A négy lépés: **Professions → Crafting plan → Ready to sell → Results / mail**. A receptlistán Stock, a tervben Ready to sell gomb is van.

- Tételenként látszik a megmaradt mennyiség, a tényleges egységköltség, a maradékhoz rendelt elveszett letét, a jutalékkal növelt minimum eladási egységár és a megfigyelt AH-ár. A kijelölt tételnél az ár kora is látszik. Az ajánlati ár nem biztos eladás; eltérő tárgyvariánsokhoz nem használunk általános ár-összehasonlítást.
- A gyártás rögzítésekor a bekerülési költség rögzül; az új AH-ár nem írja át. Minimum = `(bekerülés/db + maradék elveszett letét / megmaradt darab) / (1 - AH-jutalék)`, rézre felfelé kerekítve. Ez önköltségi küszöb, nem javaslat a végtelen újralistázásra. A régi, tételhez nem rendelt költségeket külön jelezzük; nem számoljuk bele automatikusan.
- Jelöld ki a tételt, írd be a **ténylegesen elveszett teljes letétet goldban**, majd **Assign loss**. Aktív aukció visszatéríthető letétét ne írd be. Részleges eladáskor a letét arányos része elszámolódik. Eladás után az érintett letét egyszerű visszavonása tiltott. A Results minden költséget egyszer von le. Lejárt/visszavont aukció letétét továbbra is meg kell erősíteni: egy eltűnt listing nem bizonyít veszteséget.
- A visszaigazolt vásárlások meglévő automatikus naplózása megmarad. A tervben levő, megtanult receptek gyártása automatikusan rögzül, ha a sikeres cast, a késztermék és az alapanyagok pontos táskabeli változása egyezik, és minden beszerzési költség ismert. A teljesített mennyiség kikerül a tervből. Terven kívüli gyártást nem találgatunk. Változó hozam, hiányzó bizonylat vagy bizonytalan készletváltozás egyeztetést kér; gyártás közbeni reload/kilépés megszakíthatja a megfigyelést.
- A **Review next craft** előre kitölti a receptet és a megfigyelt gyártásszámot. Javítsd/rögzítsd: a teljes megfigyelt gyártásszám megerősítése automatikusan törli az egyeztetést. Máshol már rendezett emlékeztetőnél **Dismiss reviewed craft**: ez csak az emlékeztetőt törli, készletet és könyvelést nem. Régi/vendoros alapanyagoknál a tényleges beszerzési költséget továbbra is meg kell adni, ha nincs bizonylat.
- A postaláda megnyitásakor az egyértelmű eladási bizonylatok automatikusan beolvasódnak, levelet/pénzt nem veszünk fel. Ismétlődő azonosítójú levelet nem könyvelünk kétszer; azonos vagy bizonytalan eladások a Results/Ledger alatt egyeztetendők. A lenyomat alapú azonosítás egy valódi, későbbi, teljesen azonos eladást is egyeztetésre tarthat vissza.

Nincs új függőség; Auctionator és AHledger továbbra is opcionális. Az offline könyvelési, esemény- és UI-tesztek sikeresek; a játékbeli vizuális/eseményellenőrzés még szükséges. A guildtársaknak külön telepíteniük kell az új kiadást.

## Árplafonos vásárlás (2.8.0)

A **Limit buy** a Professions és piaci oldalakról érhető el; parancsa `/gmtbuy`. Keress névvel és válassz tárgyat (ID/link is használható). Add meg a **Max/unit** darabárplafont, a **Total cap** összkeretet és a mennyiséget vagy az **All matching offers** módot. Az üres pénzmezők nullának számítanak; az összesített árnak és keretnek pozitívnak kell lennie.

- A fő gomb a **Check price & buy**: egyetlen vételt engedélyez. Commodity alapanyagnál már ebből a kattintásból friss szerveres vételi árat kér, és ha az belefér a darabárba, a megmaradt keretbe és pénzbe, befejezi a vételt. Nincs külön előnézeti vagy megerősítő kattintás. A kérés önmagában nem garantálja az elérhetőséget.
- **All matching offers**: a teljes betöltött kínálat alapján méretezi az adagot (maximum 10 000 darab). Ha nem ismert megvehető kínálat, a megmaradt keret / maximális darabár alapján kér árat egy adagra, legalább egy darabra. A szerver végösszegét mindig ellenőrzi. Az időközben olcsóbbá vált piacból ennél több is beleférhetne, de nem indít automatikus következő vételt. Kevés kínálat vagy túl magas szerverár esetén leáll.
- **Preview only**: célzott, lapozott árlekérés vásárlás nélkül; alapanyagnál opcionális. Felszereléshez pontos, betöltött aukcióazonosító kell: ha még nincs, a fő gomb betölti, és újabb kattintással vehető meg egy konkrét aukció. A kliens kattintási korlátját nem kerüli meg.
- A **Spent / reserved** minden Limit buy vétel közös, reload után is megmaradó számlálója. Bizonytalan vétel összege foglalva marad. Ellenőrizd a postát és pénzedet, mielőtt feloldod a függő állapotot. **Reset spent counter** csak a függő vásárlás rendezése után kezd új keretet.
- A szerver válaszának a fő gomb megnyomásától számított nyolc másodpercen belül kell érkeznie. Bezárás, megszakítás, harc, mezőváltoztatás vagy más AH-művelet törli a vételi szándékot. Kéretlen, késői vagy ismételt válasz nem indíthat új vételt. A keresés/előnézet időkorlátja 30 másodperc; nincs ismétlődő vásárlási ciklus.

Példa: **3s50c** darabárplafon, **20s** keret és **3s49c** betöltött ár mellett egy főgomb-kattintás öt darabra kér árat; a **17s45c** szerveres végösszeget elfogadja. Árplafon- vagy kerettúllépésnél nem vesz semmit.

Nincs új függőség. Lua 5.1 API/UI-tesztek ellenőrzik ezt a példát, az árakat, keretet és megszakításokat. Az élő vásárlás továbbra sem ellenőrzött, mert a képernyővezérlő nem indult el; próbavásárlásra nem költöttünk goldot.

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

A Market Tools a **Ready to sell** oldalon nyílik meg. A külön Opportunities oldal megszűnt; a mentett gyártási terv megmarad.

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
