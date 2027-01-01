# Diasor

A vetítés sorrendjét a **Szerkesztő** ablakban állíthatod össze. Ez nem
azonos a főképernyő **Diasor** nézetével, ahol a már összeállított sorrendet
követheted.

## Diasor létrehozása

1. A felső eszköztárban nyomd meg a **Szerkesztő** gombot (hangjegyes lista).
2. Válaszd ki, mit szeretnél hozzáadni:
   - **Ének** — konkrét versszakokkal
   - **Szöveges dia** — saját szöveg beírása
   - **Képes dia** — kép hozzáadása
   - **Elválasztó** — vizuális elválasztó a diák között
   - **Zsolozsma** — napi zsolozsma betöltése
   - **Napi lelki batyu** — napi olvasmányok betöltése
   - **Szentírás** — bibliai versek beillesztése

Több versszak együttes beszúrásakor az utolsó beszúrt versszak lesz kijelölve,
így a következő beszúrás az új versszakok után folytatódik. Ez az énekválasztóból
és a keresésből történő beszúrásra is érvényes.

Üres diasor kiválasztásakor az előnézet és a vetítés egyetlen, cím nélküli
üres diát mutat. A diasor listája ilyenkor üres marad, a keret fölött a
diasor neve továbbra is olvasható. A léptetés nem vált át másik énekre.

Androidon a **Betöltés** gomb a rendszer dokumentumválasztóját nyitja
meg. A betöltés az eredeti fájlnevet használja akkor is, ha a tárhelyszolgáltató
általános bináris fájlként jelzi a `.dia` dokumentumot.

## Diasor szerkesztése

- **Csoport áthelyezés** — több dia egyszeri áthelyezése egy csoportban
- **Átnevezés** — a diasor neve szerkeszthető
- **Törlés** — a diasor eltávolítása
- **Kapcsolás** — a diasor be-/kapcsolása (a kikapcsolt nem jelenik meg a nézetekben)
- **Dia kihagyása vetítéskor** — a dia a szerkesztőben megmarad, de a vetítés
  soron következő diáinak léptetése átugorja.

### Szinkronizálás pendrive-val

A szerkesztő alján a **Szinkron** gomb nyitja meg a mappák
szinkronizálását. A funkció Androidon, Windowson, Linuxon és macOS-en
érhető el; iPhone-on, iPaden és böngészőben nem.

A **Számítógép mappa kiválasztása** (Androidon **Android mappa kiválasztása**)
és a **Pendrive mappa kiválasztása** gomb alatt közvetlenül a kiválasztott
mappa neve látható. Amíg nincs megadva mappa, a **Nincs kiválasztva** felirat
jelenik meg.

1. Jelöld ki a helyi mappát és a pendrive mappáját. Ellenőrizd mindkét nevet:
   a művelet a kijelölt mappák fájljain dolgozik, nem csak a megnyitott diasoron.
2. A **Szinkronizálás iránya** alatt válaszd ki, melyik mappa a forrás és
   melyik a cél. Egy futás csak egy irányban másol.
3. A **Tükrözés – töröl is a céloldalon** alapból be van kapcsolva. Kapcsold
   ki, ha meg szeretnéd tartani a csak a célmappában lévő fájlokat.
   A **Próbaüzem – nem módosít fájlokat** és a **Próba indítása** gomb
   segítségével először módosítás nélkül ellenőrizheted az eredményt.
4. A tényleges másoláshoz kapcsold ki a próbaüzemet, majd nyomd meg a
   **Szinkronizálás** gombot. Az első futásnál, valamint ha a terv
   fájlokat törölne, a program külön jóváhagyást kér. Az eredmény az
   ablakban jelenik meg.

### Akkordok a szöveges diákban

Mobilon a szöveges dia szerkesztőjének eszköztára szükség esetén több sorba
törik. Az ablak tartalma fekvő helyzetben és megnyitott billentyűzet mellett
is görgethető, így a beviteli mezők és a gombok elérhetők maradnak.
A szöveg beviteli területét vékony keret és enyhén eltérő háttér jelzi
világos és sötét témában is, a szerkesztésre használható hely csökkentése nélkül.

A szöveges dia szerkesztőjének akkord gombjával külön ablakban választható ki
az alaphang, a dúr vagy moll jelleg, a hangzat és az opcionális basszushang. Az
akkord a szövegben vékony keretben, egyetlen elemként jelenik meg: egyben
kijelölhető, kivágható, másolható, beilleszthető és törölhető. Dupla kattintással
ismét megnyitható az akkordszerkesztő ablak.

### Kotta a szöveges diákban

A kotta helyét a szövegben egy keskeny, színes vonás jelzi. A jelölés a
közvetlenül utána álló szótaghoz tartozik, ezért a teljes szótag másolásakor,
kivágásakor vagy törlésekor a kotta is vele mozog. A kotta a szerkesztő
eszköztárából vagy a **Ctrl+K** billentyűvel szúrható be; meglévő jelölésen
ugyanez a billentyű, illetve a dupla kattintás nyitja meg a külön
kottaszerkesztőt. Az ablak a kottát és a hozzá tartozó szöveget együtt,
vetítési előnézetben mutatja.

A felső előnézetben egérkattintással vagy ujjal koppintva a legközelebbi
szerkesztési pozícióra léphetünk. A kottasorra kattintva a kottakurzor,
a szövegsorra kattintva a szövegkurzor lesz aktív. A balra/jobbra
nyílbillentyűkkel az aktív kurzor mozgatható, a **Tab** pedig vált a két
kurzor között. Hosszú soroknál az előnézet vízszintesen görgethető.

A kottasorban lenyomott bal egérgombbal húzva, illetve aktív kottakurzor
mellett a **Shift+balra/jobbra** billentyűkkel több kottaelem jelölhető ki.
Érintőképernyőn a kottasor hosszú érintése kijelöli az érintett kottaelemet;
az ujj felengedése nélkül húzva bővíthető a kijelölés. Felengedés után a
kijelölés elején és végén megjelenő fülekkel mindkét határ módosítható.
A szélek közelében az előnézet kijelölés közben automatikusan görget.
A hosszú érintés nélküli ujjhúzás továbbra is csak vízszintesen görget.
A kijelölt részt kék háttér jelzi. A **Kulcs**, **Előjegyzés**,
**Ütemvonalak**, **Ütemjelek**, **Szünet** vagy **Hang** bármely beszúrógombja a kijelölt
kottaelemeket egyetlen új elemre cseréli; a hozzájuk tartozó szöveg megmarad.
Kattintással vagy a **Tab** billentyűvel megszüntethető a kijelölés.
Shift nélküli nyílbillentyűvel a kijelölés megfelelő végére léphetünk.

Közvetlenül az előnézet alatt külön szerkesztőgombsor található. A **Kivágás**
(**Ctrl+X**) és a **Másolás** (**Ctrl+C**) csak kijelölt kottaelemekkel aktív.
A **Beillesztés** (**Ctrl+V**) a másolt kottaelemeket az aktuális kottakurzorhoz
szúrja be, a kijelölést pedig felülírja. Ezek a műveletek csak a kottát
érintik: a dalszöveg kivágáskor és beillesztéskor is változatlan marad.

A gombsor keskeny kijelzőn vízszintesen görgethető. A vágólap- és
visszavonásgombok után a **balra/jobbra** nyílgombok az aktív kotta- vagy
szövegkurzort mozgatják, a **fel/le** nyílgombok pedig az előző hang vagy a
kijelölt hangok magasságát állítják, ugyanúgy, mint a megfelelő
nyílbillentyűk. Így ezek a műveletek billentyűzet nélkül is elérhetők.

A vágólapgombok mellett a **Mégse** (**Ctrl+Z**) és a **Mégis** (**Ctrl+Y**)
lépésenként visszavonja, illetve újra végrehajtja az ablakban végzett
kottamódosításokat, a kurzor és a kijelölés helyreállításával. A gombok csak
akkor aktívak, ha van megfelelő előzmény. Visszavonás után egy új módosítás
törli az újra végrehajtható lépéseket. A kurzormozgatás, kijelölés, másolás
és a következő hang előkészítő kapcsolói önmagukban nem alkotnak
visszavonható lépést; a kottát ténylegesen módosító műveletek igen.

A kijelölés a hangokkal együtt kezeli a hozzájuk tartozó ritmus-, módosító-
és agogikai jeleket. A lezáró csoportjelek az előző, a nyitók a következő
hanghoz tartoznak. A kijelölésen átnyúló kötőívek, triolák, pentolák,
gerendák, száratlan és tömör részek a vágólapon a kijelölt rész elején
kezdődnek és a végén lezárulnak. A kivágás nem változtatja meg a megmaradó
hangok ritmusát és tulajdonságait.

A **Kulcs** sorban a többi grafikus gombbal azonos méretű gombok a kulcs képét
mutatják ötvonalas háttéren. A Do-kulcsok vektorosan rajzolt jelek, ezért
nagy felbontáson is élesek, és nem igényelnek telepített zenei betűtípust.
Választható G- és F-kulcs, szoprán-, mezzoszoprán-, alt-, tenor- és
baritonkulcs (C-kulcs az 1–5. vonalon), valamint Do-kulcs mind az öt vonalon
és a négy vonalközben. A kulcs neve egér fölévitelére, mobilon hosszú
koppintásra jelenik meg.

Az **Előjegyzés** sorban az **1♭–7♭** és **1#–7#** gombokkal
szúrható be előjegyzés. Egér fölévitelére vagy hosszú koppintásra a hozzá
tartozó dúr és párhuzamos moll hangnem jelenik meg, például
**F-dúr/d-moll**, **B-dúr/g-moll**, illetve **G-dúr/e-moll**.

Az **Ütemvonalak** sor nyolc grafikus gombja sorrendben: szimpla,
dupla, záró ütemvonal, rövid cezúra, hosszú cezúra, nyitó ismétlőjel,
kétirányú ismétlőjel és záró ismétlőjel. A jel neve egér fölévitelére
vagy hosszú koppintásra jelenik meg.

Az **Ütemjelek** sor az ütemvonalak alatt található. A grafikus gombok
sorrendben a **4/4, 2/4, 3/4, 3/8, 6/8, 2/2, 3/2, 5/4, 6/4**
ütemjelet szúrják be; a súgó a nevüket mutatja, például **négy-negyed**.
A gombokon az ütemjel két félkövér számjegye egymás alatt jelenik
meg, így nagy felbontáson is éles és mindkét színtémában jól olvasható.

A **Szünet** sor az ütemjelek alatt található. Öt grafikus gombja sorrendben
**Egész**, **Fél**, **Negyed**, **Nyolcad** és **Tizenhatod** szünetet szúr be.
A szünetjelek kisebb méretben, a változatlan méretű gombok közepén jelennek meg.
A gombok neve egér fölévitelére vagy hosszú koppintásra jelenik meg.

A gombsorok végén a **Kottavonalak** sor **1–5** gombjai az egész sor
vonalainak számát állítják, a kurzor és a kijelölés helyétől függetlenül.
A `-1`–`-4` kód mindig a sor legelejére kerül, a korábbi sor eleji kód
helyére. Az **5** az alapértelmezett: eltávolítja a külön kódot, így `-5`
nem kerül mentésre. A hangok, a dalszöveg és a kijelölés megmaradnak;
a módosítás visszavonható és újra végrehajtható.

A **Hang** sor a szünetek alatt található. Nyolc grafikus gombja sorrendben:
**Longa**, **Brevis**, **Semi-brevis**, **Egész**, **Fél**, **Negyed**,
**Nyolcad**, **Tizenhatod**. A szünetgombokhoz hasonlóan kisebb grafikával
és névsúgóval jelennek meg. A kiválasztott ritmusértékkel tényleges hangot
szúrnak be, a megelőző hang magasságával; ha a sorban még nincs előtte hang,
a kezdő hangmagasság `2g`. A szárirány az előző hang irányát követi:
felfelé kisbetűs, lefelé nagybetűs hangkód kerül beszúrásra.
A Hang sor utáni **Hang tulajdonság** csoport száriránygombja mutatja és
átkapcsolja a következő beszúrás irányát. A rajzolt hangjegyfej jobb oldalán
felfelé, illetve bal oldalán lefelé nyílhegyes szár jelzi az aktuális irányt.
Kijelöléskor a kijelölt hangok szárirányát változtatja meg, a többi jelet
és a kijelölést megtartva. Vegyes irányú kijelölést először lefelé fordít;
ha minden kijelölt hang lefelé áll, kattintásra felfelé fordulnak.
Kurzorváltáskor az irány ismét az új pozíció előtti utolsó hanghoz igazodik;
előzmény nélkül felfelé álló szár az alapértelmezés.
A mellette található **Gerendázás** kapcsoló négy összekötött szárat ábrázol.
Az előző hang gerendázását mutatja, és kattintásra a következő beszúrt hang
állapotát váltja át; kurzormozgatáskor ismét az előző hanghoz igazodik.
Kijelöléskor akkor bekapcsolt, ha minden kijelölt hang gerendázott;
kattintásra csak a kijelölt hangok gerendázását változtatja.
A gerenda legfeljebb négy egymást követő nyolcad- vagy tizenhatodhangot köt
össze; hosszabb hang, szünet vagy szár nélküli hang megszakítja a csoportot.
Négy hang után új csoport kezdődik, az egyedül maradó hang zászlót kap.
A nyolcadok egy, a tizenhatodok két gerendát kapnak; a nyolcadok mellett
egyedül álló tizenhatod második gerendája a szomszédos nyolcadok felé
nyúló rövid gerendatöredék.
A gerendák és gerendatöredékek tömören kitöltött, vastag paralelogrammák,
függőleges végekkel; ferde helyzetben is összefüggő felületet alkotnak.
A szerkesztő a
gerendakezdő `[?` kódot az első hang elé, a záró `]?` kódot az utolsó hang
után helyezi, és eltávolítja a felesleges, ismétlődő gerendakódokat.
Ritmuskód csak ritmusváltáskor kerül a hang elé.
A **Szár nélküli hangok** kapcsolót három szár nélküli hangjegy jelzi.
Bekapcsolva neuma stílusban, szár nélkül kerül be a következő hang (`[0`);
kikapcsolva ismét száras hangot szúr be (`[1`). A kapcsoló a kurzor előtti
utolsó hang állapotát követi; kattintással felülbírálható, kurzormozgatáskor
újra igazodik. Kijelöléskor akkor bekapcsolt, ha minden kijelölt hang szár
nélküli. Kattintásra csak a kijelölt hangokat változtatja meg, a kijelölés
előtti és utáni hangok állapota változatlan marad.
A szerkesztő szerkesztés közben és alkalmazáskor eltávolítja a fölösleges
`[0` / `[1` kódokat: az ismétléseket, a köztes hang nélküli váltásokat és a
hang után álló záró váltásokat. Csak a hangok megjelenéséhez szükséges
állapotváltások maradnak meg.
A **Tömörített** kapcsoló ikonja három szorosan egymás mellett álló negyedhang.
Bekapcsolva a következő hangtól tömörített kottázást használ (`Rt`),
kikapcsolva visszatér a normál térközhöz (`rt`). Az előző hang állapotát
követi, kattintással felülbírálható; kurzormozgatáskor újra igazodik.
Kijelöléskor akkor bekapcsolt, ha minden kijelölt hang tömörített.
Kattintásra csak a kijelölésen belüli hangokat módosítja; a kívül maradó
hangok térköze és a szárnélküliség állapota változatlan marad.
A fölösleges `Rt` / `rt` kódokat szerkesztés közben és alkalmazáskor
ugyanúgy eltávolítja, mint a szárnélküliség kódjait.
A **Hang tulajdonság** sor **Alsó kötőív** és **Felső kötőív** kapcsolói
az előző hang ívét követik. Kattintással a következő hangbeszúrás íve
felülbírálható; kurzormozgatáskor újra az előző hanghoz igazodnak.
Az egymás után beszúrt hangok ugyanazt az ívet folytatják. A két kapcsoló
egymást kizárja: egy hanghoz alsó vagy felső ív tartozhat.
Kijelöléskor akkor bekapcsolt egy kapcsoló, ha minden kijelölt hanghoz
ilyen irányú ív tartozik. Kattintásra a kijelölt hangokat összeköti,
illetve az aktív kapcsoló kikapcsolásával eltávolítja róluk az ívet.
A kívül maradó hangok ívhez tartozása változatlan; szükség esetén a korábbi
ív a kijelölés határain külön szakaszokra bomlik. A kezdő kód az első hang
elé, a záró az utolsó hang után kerül: alsó ívnél `(a` és `)a`,
felső ívnél `(f` és `)f`. A fölösleges ívkódok eltűnnek, de a külön
kezdett, egymás melletti ívek nem olvadnak össze.
A **Triola** és **Pentola** kapcsoló a kötőívekhez hasonlóan működik:
az előző hang csoportját követi, kattintással a következő beszúráshoz
felülbírálható, kurzormozgatáskor újra igazodik. A két kapcsoló egymást
kizárja, de a kötőívtől és gerendázástól független. Az egymás után beszúrt
hangok ugyanazt a csoportot folytatják; a csoport hossza nincs automatikusan
három vagy öt hangra korlátozva.
Kijelöléskor csak a kijelölt hangokat sorolja a választott csoportba,
illetve az aktív gombbal megszünteti a csoporthoz tartozásukat.
A kívül maradó hangok csoportja megmarad, szükség esetén külön szakaszokban.
A triola kódpárja `[3` és `]3`, a pentoláé `[5` és `]5`.
A fölösleges kódokat normalizálja, a külön kezdett szomszédos csoportokat
viszont nem olvasztja össze. Az ikonon vízszintes vonal, két végén lefelé
álló rövid szár és középen 3-as, illetve 5-ös szám látható.
A későbbi hangok ritmusa nem változik: szükség esetén a program az új hang
után visszaállítja az eredeti ritmusértéket. Ez kijelölt kottaelemek cseréjekor
is érvényes.

A **Szünet** és **Hang** sor végén, kis térköz után külön **Pontozott**
kapcsoló található. A Pontozott és a szárirány kapcsoló bekapcsolva is
megtartja a grafika színét és a gomb peremét; az állapotot a háttérszín jelzi.
Önmagában a Pontozott kapcsoló nem szúr be jelet: bekapcsolva a következő
szünetet vagy hangot pontozva szúrja be. A Longa, Brevis és Semi-brevis
hangokra nincs hatása. Kijelöléskor a kapcsolók a kijelölt szünetek,
illetve hangok pontozását mutatják és kattintásra módosítják; vegyes
kijelölésnél kikapcsolt állapot látszik, és az első kattintás pontozottá
teszi az érintett elemeket. A kijelölésen kívüli hangok ritmusa és
pontozása változatlan marad.

A **Módosítójelek** sorban öt grafikus kapcsoló található: **Bé** (`mb`),
**Feloldó** (`m0`), **Kereszt** (`mk`), **Bebé** (`mB`) és **Kettős kereszt**
(`mK`). Egyszerre legfeljebb egy lehet bekapcsolva; ismételt kattintással
kikapcsolható. Kijelölés nélkül a következő beszúrt hang elé kerül a
módosítójel, majd a kapcsoló automatikusan kikapcsol. Szünet vagy más jel
beszúrása nem használja fel a választást.
Kijelöléskor a választott módosítójelet az összes kijelölt hang megkapja,
korábbi módosítójelük helyett. Ha már mindegyiken ez a módosítójel van,
a gomb eltávolítja azt. A kijelölésen kívüli hangok és a szünetek változatlanok.

A **Módosítójelek** alatt az **Agogika** sor kilenc grafikus kapcsolója
található: **Tenuto** (`a-`), **Staccato** (`a.`), **Marcato** (`a>`),
**Martellato** (`a^`), **Korona** (`aK`), **Trilla** (`at`), **Alsó trilla**
(`aT`), **Mordent** (`am`) és **Alsó mordent** (`aM`).
A módosítójelekhez hasonlóan egy sorból egyszerre legfeljebb egy jel
választható. A következő hang beszúrásakor a jel kódja a hang elé kerül,
majd a kapcsoló kikapcsol; más jel vagy szünet beszúrása nem használja fel.
Kijelöléskor minden kijelölt hang megkapja a választott jelet a korábbi
agogikai jele helyett, vagy elveszíti azt, ha már mindegyiken ez volt.
A két gombsor független: módosítójel és agogikai jel együtt is alkalmazható,
egyik cseréje vagy eltávolítása nem változtatja meg a másikat.

A **fel/le nyilakkal** a hangmagasság egy kottalépéssel emelhető vagy
csökkenthető, a szárirány megtartásával. Kijelölés nélkül csak a kurzor
közvetlen megelőző hangja változik; a nem látható vezérlőkódokat (például
gerendavég, ritmus vagy kötőív vége) a program átugorja. Ha a megelőző
látható elem nem hang, például szünet vagy ütemvonal, a billentyű hatástalan.
Kijelöléskor az összes kijelölt hang változik, a többi jel és a kijelölés
megmarad. Ez szövegkurzor mellett is működik. A hangkódok alsó határa
`1g`/`1G`, felső határa `3d`/`3D`; a határon álló hang nem mozdul tovább.

## Export/Import

- **Mentés** — `.dia` fájl mentése a lemezre
- **Betöltés** — korábban mentett `.dia` fájl megnyitása
- A `.dia` a korábbi Diatár-változatok által is használt, INI-szerű
  diasorfájl. Az énekkönyvből beszúrt énektételek hivatkoznak a kötetre,
  ezért másik eszközön az érintett énektárakra is szükség van.

Asztali rendszereken a **Betöltés** és a **Mentés** fájlválasztója a
**Beállítások → Énektárak és fájlok → DIA mentési mappa** alatt megadott könyvtárból
indul. Ha nincs beállítva könyvtár, vagy az már nem létezik, a rendszer
alapértelmezett helyét használja.

### Böngésző

A **Betöltés** a kiválasztott `.dia` fájl tartalmát olvassa be; a diasor az
aktuális helyére vagy új diasorként is betölthető. A **Mentés** a fájlnév
megadása után letöltést indít. A mentés helyét a böngésző letöltési
beállításai határozzák meg, ezért a program nem kér külön mappát.
Képes diák hordozható mentéséhez válaszd a képek beágyazását; a böngésző
nem fér hozzá a gépen tárolt, csupán fájlútvonallal hivatkozott képekhez.

### iPhone és iPad

iOS-en a **Mentés** a program saját `export` mappájába ír, amely a **Fájlok**
alkalmazásban a **Saját iPhone → Diatár → export** útvonalon található. Ha
ugyanazzal a fájlnévvel már létezik diasor, a program felülírás előtt
rákérdez. A **Betöltés** a rendszer fájlválasztójával nyit meg `.dia` fájlt;
más kiterjesztésű fájl kiválasztásakor a program hibát jelez.

### Automatikus mentés asztali gépen

Asztali rendszereken a **Beállítások → Énektárak és fájlok → Automatikus
mentés** kapcsolóval kérhető, hogy a program a Diasor szerkesztő bezárásakor,
illetve a programból nyitott szerkesztő mellett történő kilépéskor lemezre
írja a módosított diasorokat. A korábban mentett vagy betöltött fájlokat a
program felülírja; az új diasorokhoz mentési helyet és fájlnevet kér. A
mentési ablak megszakításakor az adott diasor mentetlen marad.

## Betöltött diasorok száma

A **Beállítások → Általános → Diasorok száma** szabályzóval 1 és 20 között
állítható be, hány diasor lehet egyszerre betöltve. Új diasor létrehozásakor
vagy mellé töltésekor a legrégebben szerkesztett vagy vetített diasor
automatikusan kikerül a betöltött diasorok közül, ha a korlát már betelt.
Ez nem törli a lemezre mentett `.dia` fájlt. Gyorsbillentyűhöz
rendelt diasor nem törlődik automatikusan; ha csak ilyen diasorok maradtak, a
program figyelmeztetés mellett ideiglenesen túllépi a korlátot. Egyes korlátnál
a betöltés kérdés nélkül felülírja az aktuális diasort, kivéve, ha ahhoz
gyorsbillentyű tartozik.