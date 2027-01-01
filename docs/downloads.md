# Letöltések és importálás

## Windows-telepítő

[A legfrissebb Windows-telepítő letöltése](https://web.diatar.eu/downloads/Diatar/Diatar-Setup.exe)

A `Diatar-Setup-<verzió>-windows-x64.exe` egyetlen telepítőben tartalmazza a
**Diatár** és a **DiaVetítő** programot. Windows 10 (1809-es vagy újabb), illetve
Windows 11 64 bites rendszerre telepíthető.

A fenti hivatkozás állandó: a sikeresen elkészült és közzétett
Windows-telepítőt ezen a címen találod. A letöltött fájl neve `Diatar-Setup.exe`.

1. Indítsd el a telepítőt, és engedélyezd a rendszergazdai jogosultságot.
2. Válaszd ki, hogy mindkét programot, csak a Diatárt vagy csak a DiaVetítőt kéred.
3. Igény szerint kérj asztali parancsikonokat, illetve programonként engedélyezd
   az automatikus indítást Windows-bejelentkezéskor, majd indítsd el a telepítést.

Az automatikus indítás alapból ki van kapcsolva, és engedélyezve minden
Windows-felhasználóra vonatkozik. Kikapcsolásához futtasd újra a telepítőt,
és vedd ki az adott program automatikus indításának jelölését.

A szükséges Microsoft Visual C++ futtatókörnyezetet a telepítő tartalmazza és
szükség esetén telepíti; ehhez internetkapcsolat nem kell. Külön Flutter, Dart
vagy .NET telepítése nem szükséges. Ha a telepítő újraindítást kér, a programok
első indítása előtt indítsd újra a számítógépet.

A programok a Start menüből indíthatók. Újabb verzió ugyanazzal a telepítővel
rátelepíthető a régire; a saját adatok megmaradnak. Korábban telepített komponens
kijelölésének elhagyása nem távolítja el azt: eltávolításhoz a Windows
**Telepített alkalmazások** listájában keresd a **Diatár és DiaVetítő** bejegyzést.
Az eltávolítás a közös csomag mindkét telepített programját törli, a saját
adatokat és a más programok által is használt VC++ futtatókörnyezetet nem.

A telepítő egyelőre nincs digitálisan aláírva, ezért a Windows SmartScreen
figyelmeztethet. Csak megbízható Diatár-forrásból származó telepítőt indíts el.
Windows N kiadáson a kamera- és hangfunkciókhoz a Windows Médiafunkció-csomagja
is szükséges lehet. Az énektárak nincsenek a telepítőben. Ha a célgépen nincs
internet, a telepítő mellé előre töltsd le a
[teljes énektárcsomagot](#offline-hasznalat).

## Linux – közvetlenül futtatható csomagok

Az Intel/AMD 64 bites Linux-csomagok Ubuntu 22.04-es környezetben készülnek,
legfeljebb glibc 2.35-ös követelménnyel. Így a Linux Mint 22.x
(például 22.3 Xfce) rendszer glibc-verziója is megfelelő hozzájuk.

- [Diatár Linux x64](https://web.diatar.eu/downloads/Diatar/Diatar-linux.tar.gz)
- [DiaVetítő Linux x64](https://web.diatar.eu/downloads/DiaVetito/DiaVetito-linux.tar.gz)

A csomag teljes tartalmát bontsd ki, és a `bundle` könyvtárban indítsd a
programot; a mellette lévő `lib` és `data` könyvtárra is szükség van.
GTK 3 és a program funkcióihoz szükséges rendszerkönyvtárak továbbra is kellenek.
Ha egy régebbi letöltés `GLIBC_2.42 not found` hibát ír, töltsd le az új,
kompatibilis buildet, vagy használd az alábbi Flatpak-csomagot.
A rendszer glibc-jét ne cseréld kézzel újabbra.

## Linux – Flatpak-telepítők

Mindkét program külön telepíthető:

| Program | Intel/AMD 64 bit | ARM 64 bit (például Raspberry Pi) |
|---|---|---|
| Diatár | [Letöltés](https://web.diatar.eu/downloads/Diatar/Diatar-x86_64.flatpak) | [Letöltés](https://web.diatar.eu/downloads/Diatar/Diatar-aarch64.flatpak) |
| DiaVetítő | [Letöltés](https://web.diatar.eu/downloads/DiaVetito/DiaVetito-x86_64.flatpak) | [Letöltés](https://web.diatar.eu/downloads/DiaVetito/DiaVetito-aarch64.flatpak) |

Először a Linux-disztribúciód csomagkezelőjével telepítsd a Flatpakot.
Ezután a letöltött fájl könyvtárában futtasd:

```bash
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user ./Diatar-x86_64.flatpak
flatpak install --user ./DiaVetito-x86_64.flatpak
```

ARM gépen a fájlnevekben az `x86_64` helyett `aarch64` szerepeljen.
Raspberry Pi esetén 64 bites, grafikus Linux szükséges; a 32 bites rendszer
nem támogatott. Az első telepítés internetkapcsolatot igényel, mert a közös
GNOME futtatókörnyezetet a Flathubról tölti le. Flutter vagy Dart nem kell.

A csomagok GNOME 51 futtatókörnyezetet használnak. Ez a Flatpak saját
környezetében fut: nem szükséges GNOME asztali környezet, és a rendszer
glibc-jét sem kell frissíteni. A régebbi Linuxokon a Flatpak, a kernel és a
grafikus illesztőprogram kompatibilitása továbbra is számít.
A közvetlenül futtatható Linux-csomagok követelményeit ez nem változtatja meg.

Ha a grafikus bejelentkezéskor automatikusan indítanád valamelyik programot,
töltsd le a [Flatpak telepítőszkriptet](https://web.diatar.eu/downloads/install-diatar-flatpak.sh)
is. A szkriptet normál felhasználóként futtasd, a csomag eredeti fájlnevével:

```bash
sh install-diatar-flatpak.sh --autostart ./Diatar-x86_64.flatpak
sh install-diatar-flatpak.sh --autostart ./DiaVetito-x86_64.flatpak
```

Csak azt a parancsot futtasd, amelyik programot indítani szeretnéd. A szkript
felhasználónként állítja be az autostartot. Meglévő telepítésnél add meg a
`--reinstall` opciót is; az automatikus indítás kikapcsolásához használd a
`--no-autostart --reinstall` opciókat, vagy töröld a megfelelő
`eu.diatar.diatar.desktop` vagy `eu.diatar.vetito.desktop` bejegyzést a
`~/.config/autostart` könyvtárból (egyéni beállításnál: `$XDG_CONFIG_HOME/autostart`).
A szokásos Flatpak-eltávolítás nem törli ezt a bejegyzést.

A programok az alkalmazásmenüből, illetve a `flatpak run eu.diatar.diatar`
és `flatpak run eu.diatar.vetito` parancsokkal indíthatók.
Frissítéshez töltsd le az újabb `.flatpak` fájlt, majd a telepítésnél add meg a
`--reinstall` kapcsolót, például:
`flatpak install --user --reinstall ./Diatar-x86_64.flatpak`.
A saját adatok megmaradnak.
Egyelőre nincs saját frissítési tároló vagy hivatalos Flathub-megjelenés:
a `flatpak update` önmagában nem tölti le a program új verzióját.

A csomagok nincsenek digitálisan aláírva; csak a fenti HTTPS-hivatkozásokról
vagy a projekt GitHub-kiadásaiból töltsd le őket. A programok hozzáférnek a
saját könyvtáradhoz, a hálózathoz, a hanghoz, a kijelzőkhöz és az eszközökhöz
(például a kamerához); nem szigorúan elkülönített alkalmazások.

## További letölthető programcsomagok

| Platform | Diatár | DiaVetítő |
|---|---|---|
| Android – APK | [Diatar.apk](https://web.diatar.eu/downloads/Diatar/Diatar.apk) | [DiaVetito.apk](https://web.diatar.eu/downloads/DiaVetito/DiaVetito.apk) |
| Windows 64 bit – ZIP | [Diatar-windows.zip](https://web.diatar.eu/downloads/Diatar/Diatar-windows.zip) | [DiaVetito-windows.zip](https://web.diatar.eu/downloads/DiaVetito/DiaVetito-windows.zip) |
| Linux ARM64 – tar.gz | [Diatar-linux-arm64.tar.gz](https://web.diatar.eu/downloads/Diatar/Diatar-linux-arm64.tar.gz) | [DiaVetito-linux-arm64.tar.gz](https://web.diatar.eu/downloads/DiaVetito/DiaVetito-linux-arm64.tar.gz) |

Az **APK** közvetlenül telepíthető Androidra. A **Windows ZIP** a közös
telepítő alternatívája: bontsd ki a teljes csomagot, és a kibontott mappából
indítsd a programot. A **Linux ARM64** csomag 64 bites ARM-rendszerhez való
(például 64 bites Raspberry Pi OS-hez). Bontsd ki a teljes csomagot, és a
`bundle` könyvtárból indítsd a programot.

### Webes és áruházi kiadások

| Platform | Diatár | DiaVetítő |
|---|---|---|
| Web | [Megnyitás böngészőben](https://web.diatar.eu/diatar) | [Megnyitás böngészőben](https://web.diatar.eu/diavetito) |
| iOS | [App Store](https://apps.apple.com/hu/app/diat%C3%A1r/id6776971927?l=hu) | [App Store](https://apps.apple.com/hu/app/diavet%C3%ADt%C5%91/id6781180005?l=hu) |
| Android | [Google Play](https://play.google.com/store/apps/details?id=diatar.eu) | [Google Play](https://play.google.com/store/apps/details?id=com.polyjoe.DiaVetito) |
| macOS | [Mac App Store](https://apps.apple.com/cz/app/diat%C3%A1r/id6776971927?platform=mac) | [Mac App Store](https://apps.apple.com/cz/app/diavet%C3%ADt%C5%91/id6781180005?platform=mac) |
| tvOS (Apple TV) | Nem érhető el | [App Store](https://apps.apple.com/us/app/diavet%C3%ADt%C5%91/id6781180005?platform=tv) |

### Tesztverziók

| Platform | Diatár | DiaVetítő |
|---|---|---|
| Android | [Csatlakozás a Google Play-teszthez](https://play.google.com/apps/testing/diatar.eu) | [Csatlakozás a Google Play-teszthez](https://play.google.com/apps/testing/com.polyjoe.DiaVetito) |
| iOS | [Csatlakozás a TestFlight-teszthez](https://testflight.apple.com/join/FhXPgsdR) | [Csatlakozás a TestFlight-teszthez](https://testflight.apple.com/join/b5f978BX) |

## Énektárak (DTX) letöltése

1. Nyisd meg a **Beállítások → Énektárak letöltése** ablakot, és válaszd a
   **Kötetek** fület.
2. Pipáld ki a **Frissítés** oszlopot azoknál a köteteknél, amelyeket le
   szeretnél tölteni vagy újra szeretnél telepíteni.
3. Az **Alkalmaz** gombbal indítsd el a műveletet. Az állapot az ablak
   alján követhető.

### Offline használat

Az [összes énektár egyetlen ZIP-csomagban](https://diatar.eu/downloads/enektarak/osszes-dtx.php)
is letölthető. Ha a Diatárt internet nélküli eszközön telepíted vagy használod,
töltsd le előre a ZIP-et egy internetre csatlakozó eszközön, másold át a
célkészülékre, majd a Diatárban nyisd meg a **Letöltés** ablak **Kötetek**
fülét. Az **Importálás (DTX vagy ZIP)** gombbal válaszd ki a ZIP-et;
nem kell előre kibontani. Az importáláshoz nem kell megvárnod az online
listák betöltését.

## Kották (DTZ) letöltése

1. Válts a **Letöltés** ablak **Kották** lapjára
2. A telepítendő csomagoknál jelöld be a **Frissítés** oszlopot. A program
   együtt tölti le a DTZ leírófájlt és a hozzá tartozó ZIP-eket.
3. Nyomd meg az **Alkalmaz** gombot.

### Frissítés és mellőzés

Új telepítéskor a **Kötetek** fül minden hivatalos köteténél a **Frissítés**
van kijelölve; a **Kották** és **Zenék** fülön a még nem telepített csomagok
**Mellőzött** állapotúak. A telepített, naprakész tételeknél mindkét oszlop
üres marad, újraindítás után is. A telepített, frissítésre váró tételeknél
a **Frissítés** automatikusan kijelölt.

Letöltési hiba esetén a további letöltések leállnak, és a hibát a
**Rendben** gombbal nyugtázhatod. A korábbi telepítések és az addig
sikeresen letöltött tételek megmaradnak. Ha elfogyott a tárhely, hely
felszabadítása után újrapróbálhatod a letöltést. A még nem telepített,
letöltésre kijelölt köteteket külön gombbal mellőzheted; a sikertelenül
letöltött új kotta- és zenecsomagok eleve mellőzöttek maradnak.

A **Frissítés** naprakész hivatalos tételeknél is pipálható. Az **Alkalmaz**
ilyenkor újra letölti és felülírja a kijelölt kötetet, illetve a kijelölt kotta-
vagy zenecsomag DTZ-jét és összes ZIP-jét. Ez sérült vagy hiányzó fájlok
javítására is használható. A két oszlop kizárja egymást.

A **Mellőzött** kijelölése és az **Alkalmaz** eltávolítja a tétel helyi
bejegyzéseit és a csak általa használt fájlokat. Más megmaradó csomagok
által is hivatkozott médiafájlokat nem töröl. Az összes fül kijelölése
érvényesül akkor is, ha valamelyik fület nem nyitottad meg; az **Alkalmaz**
csak mindhárom lista betöltése után választható.

Ha minden használatban lévő tétel naprakész, a letöltési ablak nem nyílik
meg automatikusan. Ha nincs helyi DTX-kötet, de minden elérhető kötetet
**Mellőzött** állapotúra állítottál, az üres könyvtár miatt sem nyílik
meg az ablak. A **Beállítások → Énektárak letöltése** gombbal ilyenkor is
megnyithatod.

## Zenék letöltése

1. Válts a **Letöltés** ablak **Zenék** lapjára
2. A kötetek alapértelmezetten mellőzöttek; a frissítés jelölésével válaszd ki a letöltendő zenéket
3. Nyomd meg az **Alkalmaz** gombot.
4. A zenék a hozzájuk tartozó DTZ- és ZIP-csomagból kerülnek kibontásra; a mellőzött csomagok helyi fájljai törlődnek

A kotta és a zene ugyanahhoz az énekhez egyszerre is letölthető és használható.
Az alsó folyamatjelző külön mutatja a letöltést, a kicsomagolást és a helyi fájlok
ellenőrzését (utóbbi kettőt csak az aktuális fájl sorszámával és az összes fájl
számával), a bejegyzések
beírását, a ZIP-ek törlését, a mentést és az újratöltést. Kottáknál a
keresési index újraépítése is külön lépésként látható. A letöltés 100%-a még
nem jelenti a teljes telepítés végét.
Letöltéskor a számláló a ténylegesen letöltendő DTZ- és ZIP-fájlokat számolja:
egy DTZ és három ZIP esetén `1/4`–`4/4` látható. Kézi frissítésnél a kijelölt
csomag összes fájlja beleszámít, a több kötethez tartozó közös ZIP csak egyszer
szerepel.

A sikeresen kibontott ZIP-eket a program törli, de a méretüket, dátumukat
és kibontott fájljaik listáját megőrzi. Az automatikus ellenőrzés így a ZIP
hiányától még nem tekinti elavultnak a csomagot. A régebbi, méretadat nélküli
nyilvántartás egyszeri újraletöltéssel egészül ki.

A program a ZIP-ből kibontott fájlok tényleges helyét tárolja; a DTZ régi
`B` (hang) és `b` (kotta) báziskönyvtár-bejegyzéseit nem alkalmazza.
A korábban letöltött csomagokhoz is a meglévő helyi fájlokat keresi meg,
ezért a javításhoz nem szükséges újra letölteni őket.

## Felhasználói import

- A **Kötetek** fülön az **Importálás (DTX vagy ZIP)** gombbal választhatsz
  önálló `.dtx` fájlt vagy ZIP-csomagot. A ZIP-ből az almappákban lévő `.dtx`
  fájlok is bekerülnek az énektárba; a többi fájlt a program kihagyja. Ha
  több almappában is ugyanaz a fájlnév szerepel, a program jelzi az ütközést.
- A **Kották** fülön a **Kotta importálás** gombbal nyisd meg a
  párbeszédablakot. Válaszd ki a `.dtz` fájlt, add hozzá a képeket vagy
  hangokat tartalmazó ZIP-eket, nyomd meg az **Ellenőrzés** gombot, majd
  az eredmények áttekintése után az **Importálás** gombot. A program
  ellenőrzi a médiafájlok párosítását és a dia-azonosítókat.
  A DTZ-importáláskor a ZIP-ben található útvonalak számítanak. Ha egy hivatkozás
  több különböző fájlra illene, a program hibát jelez ahelyett, hogy találomra választana.

## Biztonsági mentés

A **Beállítások → Énektárak és fájlok → Biztonsági mentés** részen az
**Exportálás** ZIP-be menti a belső `diatar` adatmappát, az **Importálás**
pedig egy korábban így mentett ZIP-ből állítja vissza a fájlokat. Ez nem
teljes alkalmazásmentés: a külön tárolt beállítások, jelszavak és az ezen a
mappán kívülre mentett `.dia` fájlok nem részei a ZIP-nek.

Ha a célhelyen már vannak azonos nevű fájlok, a **Felülírás** vagy a
**Mellőzés** választása az összes ütköző fájlra vonatkozik. Androidon a
kiválasztott ZIP ideiglenes másolata és a kibontott fájlok számára is
kell szabad hely. Weben az export a böngésző letöltései közé kerül.

### iPhone és iPad

Mivel iOS-en nincs rendszer-mentőpárbeszéd, az export a program saját
mappájába kerül. A mentett ZIP a **Fájlok** alkalmazásban a **Saját iPhone →
Diatár → export** útvonalon található, ahonnan továbbítható felhőbe, e-mailbe
vagy számítógépre. Az **Importálás** gombbal a rendszer
fájlválasztójában keresheted meg a visszaállítandó ZIP-fájlt.