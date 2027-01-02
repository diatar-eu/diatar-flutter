# Beállítások

A beállítások a főképernyő **Beállítások** gombjával nyithatók meg. A
**Keresés a beállításokban** mező a beállításcsoportokat szűri. Egyes
menüpontok csak az azokat támogató rendszereken jelennek meg.

A beállítások ellenőrzésekor vagy alkalmazásakor észlelt hiba a beállítások
fölött, külön hibaablakban jelenik meg. Az üzenet a **Rendben** gombbal
zárható be; a beállítások és a beírt értékek megmaradnak, így a hiba
javítható és a mentés újra megpróbálható. Ütköző gyorsbillentyűknél az
ablak felsorolja az összes érintett billentyűkombinációt és a hozzájuk
rendelt műveletek, énekek vagy diasorok nevét.

## Rendszer műveletek

Az **Énektárak újratöltése** újra beolvassa a már meglévő énektárfájlokat.
Ez akkor hasznos, ha a fájlokat a Diatáron kívül módosítottad vagy cserélted.
A keresőindex is újraépül, és az aktív diasorból kikerülnek azok az
énektételek, amelyekre az újratöltött énektárakban már nincs érvényes hivatkozás.
A gomb nem tölt le fájlokat, és nem frissíti a programot.

A **Diagnosztikai naplózás** kapcsoló is itt található.
A mentés lépéseit és a fájl pontos helyét lásd a
[Diagnosztikai napló mentése](projection.md#diagnosztikai-naplo-mentese-hiba-eseten)
szakaszban.

## Impresszum

Az **Adatforrások** alatt közvetlenül megnyitható a [Szentírás](https://szentiras.eu),
a [napi zsolozsma](https://breviar.sk/cgi-bin/l.cgi?qt=pdnes&j=hu) és a
[napi lelki batyu](https://szentjozsefhackathon.github.io/napi-lelki-batyu) oldala.

## Automatikus indítás

- **macOS 13 vagy újabb:** mindkét alkalmazásban a **Beállítások → Általános →
  Automatikus indítás bejelentkezéskor** kapcsolóval kérhető. A kapcsoló
  azonnal módosítja a macOS bejelentkezési elemét. Ha jóváhagyás szükséges,
  engedélyezd az alkalmazást a macOS Rendszerbeállítások bejelentkezési elemei között.
- **Android és Android TV:** a DiaVetítő **Beállítások → Általános →
  Automatikus indítás az eszköz bekapcsolásakor** kapcsolója azonnal érvénybe
  lép. Az alkalmazás csak akkor jelenik meg újraindítás után, ha az eszköz
  engedi a háttérből történő ablaknyitást. Ellenőrizd az adott vetítőeszközön
  újraindítással. Kényszerített leállítás után nyisd meg kézzel újra az alkalmazást.
- **Windows és Linux (Flatpak):** az automatikus indítás a
  [telepítéskor állítható be](downloads.md). iOS-en, tvOS-en és weben nincs
  alkalmazáson belüli automatikus indítás.

## Általános

Itt választhatsz alkalmazástémát és nyelvet, valamint beállíthatod a
[betölthető diasorok számát](custom-order.md#betoltott-diasorok-szama).
Ebben a csoportban kapcsolható a zenelejátszás, a zene végi továbbítás,
a kotta megjelenítése és színének megfordítása, valamint a háttérkép és
a szókiemelés vezérlése. Az ezekhez tartozó főképernyőgombokat külön a
[Vezérlőgombok](#vezerlogombok) alatt választhatod ki.

## Énektárak és fájlok

A **Háttérkép útvonal** mezőben választhatsz saját képet. Asztali gépen itt
állítható be a **DIA mentési mappa** és az
[automatikus diasormentés](custom-order.md#automatikus-mentes-asztali-gepen);
a **Diatár állományok megnyitása** a fájlkezelőt nyitja meg. Ugyanitt
készíthetsz és állíthatsz vissza [biztonsági mentést](downloads.md#biztonsagi-mentes).

## Letöltések és a beállítások tárolása

A **Beállítások → Énektárak letöltése** gombbal megnyitható ablakban
énektárak, kották és zenék
tölthetők le, illetve kézzel újraletölthetők. Induláskor a program felajánlja
a letöltést, ha nincs betölthető énektár, vagy egy már telepített, hivatalos,
nem kizárt csomaghoz frissítés érhető el. Az összes énektár letiltása nem
számít üres könyvtárnak.

Üres énektárkönyvtár esetén az ablak internetkapcsolat nélkül is megjelenik,
és a hálózati állapot változása nem törli a letöltési felajánlást. Ha a
letöltési lista nem érhető el, az ablak hibát jelez. Az automatikusan
megnyitott ablak bezárása után a program ugyanabban a futásban nem ajánlja
fel újra; kézzel továbbra is megnyitható.

A frissítésvizsgálat nem fájl-épségellenőrzés: a mentett letöltési adatok
alapján keresi a szerveren elérhető újabb kiadásokat. Az énektárak és a
DTZ leírófájlok meglétét ellenőrzi, de a fájlok tartalmát és a kibontott
kép- és hangfájlok épségét nem vizsgálja. Sérülés vagy hiányzó kép, hang
esetén a letöltőablakban kézi frissítéssel lehet újraletölteni az érintett
csomagot.

Linuxon a letöltések a rendszer Dokumentumok könyvtárának `diatar`
almappájába kerülnek: az énektárak a `DTXs`, a kották a `DTZs`, a zenék a
`DTZs/Music` mappába. A Dokumentumok könyvtár neve és helye a rendszer
beállításaitól függ.

A beállítások és a letöltési nyilvántartás ettől külön tárolódnak, normál
esetben a `~/.local/share/eu.diatar.diatar/shared_preferences.json` fájlban.
Ha az `XDG_DATA_HOME` környezeti változó be van állítva, a fájl annak
`eu.diatar.diatar` almappájában található. Régebbi telepítésnél a
`diatar_app` nevű almappa is használatban maradhat. A Dokumentumok
könyvtárában lévő `diatar` mappa törlése tehát nem törli a beállításokat.

## Vezérlőgombok

A **Beállítások → Vezérlőgombok** almenüben egyenként választható ki,
hogy mely műveletek kapjanak külön gombot a főképernyő vezérlősorában:
**Énekrend dia**, **Zene lejátszása**, **Továbbítás a zene végén**,
**Kotta mutatása**, **Akkordok mutatása**, **Háttérkép mutatása**,
**Vezérlő ablak elrejtése**, **Vetítés helyett fénykép** és
**Vetítés zárolása**, valamint a támogatott platformokon a **Külső mikrofon**.
A választást a beállítások mentésével lehet megőrizni.
Alapértelmezésben a fényképnézet és a vetítés zárolása kap külön gombot.
A **Megjelenítések** menü végén, elválasztóvonal alatt található
**Beállítás...** pont közvetlenül ezt az alrészt nyitja meg. Innen megnyitva
a **Rendben** menti a választást és visszatér a főképernyőre; a **Mégse**
változtatás nélkül zárja be.

A funkciók a **Megjelenítések** menüben (az internet és a helyi hálózat
ikonja alatti harmadik ikon) is elérhetők maradnak, a gombok kiválasztásától
függetlenül. A kapcsolók aktív állapotát a menüben pipa, a gombokon szín jelzi.
Az énekrenddia csak nem üres énekrendnél, a zene végi továbbítás bekapcsolt
zenelejátszásnál, a háttérképkapcsoló beállított háttérképnél, az ablak
elrejtése helyi asztali vetítő használatakor, a fényképnézet pedig betöltött
versszakfénykép esetén jelenik meg. Az átmenetileg nem használható gombok
kijelölése megmarad, és a feltételek teljesülésekor ismét megjelennek.

### Külső mikrofon

Windows, Linux, Android és iOS rendszeren a **Külső mikrofon** a **Külső
parancsok** beállításában a vetítés be- és kikapcsolásához megadott
parancsokat használja. A gomb mindkét parancs megadása után válik aktívvá.
Ekkor a mikrofon vetítés nélkül is bekapcsolható, vetítés közben pedig
kikapcsolható.
A gomb a vetítést nem kapcsolja át, és a következő vetítésváltáskor a hozzá
tartozó automatikus parancs ismét lefut.

Az ikon az utolsó sikeresen elindított parancsból következtet a mikrofon
állapotára. Induláskor az állapot ismeretlen, ilyenkor az első kattintás
a bekapcsoló parancsot indítja. A sikeres indítás nem ellenőrzi a külső
eszköz tényleges állapotát.

## Gyorsbillentyűk

A **Beállítások → Gyorsbillentyűk (asztali)** részben a **Zene ki/be**,
az **Énekrend dia** és a **Vezérlő ablak elrejtése** művelethez is
hozzárendelhető billentyűkombináció. Ezekhez alapértelmezésben nincs
gyorsbillentyű megadva.

A **Zene ki/be** a zenelejátszást kapcsolja, az **Énekrend dia** pedig az
aktuális énekrendet vetíti ki; üres énekrendnél nem történik semmi.
A **Vezérlő ablak elrejtése** helyi asztali vetítő használatakor elrejti
a vezérlőablakot, ugyanannak a gyorsbillentyűnek az ismételt megnyomása
pedig visszahozza. A gyorsbillentyűk a vetítőablakban is működnek,
amikor a vezérlőablak rejtve van.

## Internet

Az [internetes közvetítés](projection.md#internetes-kozvetites-mqtt)
beállításai három részre oszlanak:

1. Felül kapcsolhatod be a közvetítést, és itt találod a **Csatorna név**
   és a **Jelszó** mezőt, valamint a tárolt jelszó eltávolítását.
2. Középen a webes DiaVetítő megnyitási linkje és **QR-kód** gombja segíti
   a fogadó beállítását.
3. A **Felhasználói műveletek (API)** alatt találod a regisztrációt,
   az e-mail-cím és a jelszó módosítását, valamint a **Csatorna törlése** gombot.

## API kulcsok

- **Szentírás API kulcs** — a szentiras.eu API-hoz tartozó kulcs. A mező alatti
  **Tesztelés** gomb a beírt (még el nem mentett) kulccsal lekéri a
  `/api/forditasok` végpontot, és a mező alatt azonnal kiírja, hogy az API kulcs
  működik-e, vagy miért nem sikerült a teszt. A teszt nem ment és nem zárja be
  a beállítást; a kulcsot a megszokott módon kell elmenteni. Ugyanez a tesztgomb
  a Szentírás beillesztésekor megjelenő kulcsbekérő ablakban is elérhető.

## Helyi háló, Kántorszem, Miracast

- **Helyi hálózat (TCP/IP)** — a helyi hálózati vetítés kapcsolója
- **Célpontok (IP:port soronként)** — a DiaVetítőt futtató eszközök címei
- **Kántorszem** — a távoli kamera megjelenítése és forrásának kiválasztása
- **Miracast** — engedélyezés, csatlakozás és leválasztás a támogatott rendszereken. [Miracast-vetítés](projection.md#vetites-miracast-kijelzore)
- **Wake on LAN** — a szakasz végén állítható be a célgépek ébresztése.
  Ha a kapcsoló be van kapcsolva, a fő eszköztárban megjelenik az ébresztőgomb.
  A célgépnek támogatnia és engedélyeznie kell a hálózati ébresztést.

## Vetítési beállítások

Itt állítható a vetített dia megjelenése és asztali gépen a
[vetítőablak és a kijelző](projection.md#asztali-vetitoablak).

### Színek

- **Háttér** — a vetített dia háttérszíne
- **Szöveg** — a szöveg színe
- **Üres dia** — az üres dia színe
- **Kiemelés** — a kiemelt szavak színe

### Szöveg és elrendezés

- **Betűméret** — alap betűméret px-ben
- **Cím méret** — cím betűmérete px-ben
- **Bal behúzás** — a betűméret és a címméret mellett állítható be
- **Margók** — a **Bal**, **Jobb**, **Felső** és **Alsó** mező értéke pixelben
- **Sorköz**, **Kotta méret**, **Akkord méret** — egymás mellett állíthatók be
- **Háttér átlátszóság**, **Háttérkép átlátszóság**, **Háttérkép mód** — a következő sorban állíthatók be
- **Automatikus méretezés** — a szöveg automatikus igazítása
- **Vízszintes/függőleges középre igazítás**
- **Akkordok** — megjelenítés, jelölésmód és opcionális jelek
- **Félkövér szöveg**

### A szövegbe ágyazott kotta

A kottakulcs és az előjegyzés a következő kottasorokra is érvényes;
sortörés után automatikusan megismétlődik, az új kulcsra váltás pedig
a megadott helyen történik. A csökkentett számú kottavonal szintén
érvényben marad, amíg új vonalszám nincs megadva.

A hangok helyét a kotta és a hozzájuk tartozó szöveg közös helyigénye
határozza meg, a régi androidos Diatárhoz igazodva. Tömör módban az egy
szövegrészhez tartozó hangcsoporton belül a hangfejek összeérhetnek,
a következő szövegrész hangcsoportja előtt viszont legalább egy hangfejnyi
hely marad. A hosszabb szöveg helyigénye ezen felül is érvényesül.
A kulcsok és ütemjelek után a dalszöveg is beljebb
kezdődik. A **Kotta méret** nagyobb betűméretnél is
arányosan változtatja a kottát, a szöveg betűmagasságából kiindulva.

Az ütemvonalak mindig a kódolásban megadott helyükön jelennek meg:
a `||` kettősvonal nem kerül át automatikusan a sor vagy az utolsó
szótag végére. A vékony–vastag záróvonal külön jelölés (`|.`).
A vastag ütemvonalak, hangszárak, kottavonalak és a triola-/kvintolajelölések
vonalai tömörek, nagyításkor sem esnek szét párhuzamos vékony csíkokra.
A kottavonalak a teljes sor tartalmáig, a hosszabb dalszöveg végéig
is elérnek. A kottarajzolás alapja az eredeti androidos algoritmus,
a következő tudatos eltérésekkel: a gerendás és a különálló hangok
alapszárhossza egyaránt három vonalköz; a dallamív követéséhez a szárak
hosszabbodhatnak. Az egymagasságú hangok triola- és kvintolajelölése
vízszintes, és vonala a szárvégektől háromnegyed vonalközre halad,
nem fél vonalközre.

Kottás versnél minden szövegsor kap kottasávot. A tördelt
sorok külön-külön kerülnek középre. A közönséges kötőjel nem töri meg
a kottához kötött szót; feltételes elválasztáshoz a `\-` jelölés használható.
A `\.` sortörési javaslat akkor kap elsőbbséget, ha ettől nem nő a
szükséges sorok száma.
Kikapcsolt automatikus méretezésnél a hosszú szótagok betűmérete sem
csökken külön: ha nem férnek el, az **Automatikus méretezés**
bekapcsolásával vagy kisebb betűmérettel lehet helyet biztosítani.

## Beszédfelismerő és külső vezérlés

- **Beszédfelismerő** — a telepített alkalmazásban itt engedélyezhető az
  élő felirat, valamint itt választható beszédmodell és mikrofon. Ezután a
  főképernyő **Élő felirat bekapcsolása** gombjával indíthatod el. A
  mikrofonhoz engedély szükséges; ha a modell még nincs a készüléken, a
  Diatár felajánlja a letöltését. Böngészőben ez a menü nem érhető el.
- **PICPLC vezérlő** — ahol elérhető, itt választható ki a soros port,
  valamint rendelhetők hozzá műveletek a külső vezérlő gombjaihoz.
- **Külső parancsok** — a Diatár indulásához, kilépéséhez, illetve a vetítés
  ki- vagy bekapcsolásához rendelhetsz műveletet. Windows és Linux alatt
  parancsot, Androidon URI-t vagy intentet, iPhone-on és iPaden URL-t vagy
  alkalmazáshivatkozást adhatsz meg. Üres mezőnél nem indul művelet.