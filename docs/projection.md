# Vetítés

A Diatár többféle módon küldheti a diákat a vetítőre.

## TCP/IP (helyi hálózat)

A vetítő és a kontroller azonos helyi hálózaton kell, hogy legyen.

1. A **Beállítások** → **Helyi hálózat** szakaszban add meg a vetítő IP-címét és portját (alapértelmezetten 1024).
2. A **Vetítés BE** gombal indítsd el a vetítést.
3. A Diatár TCP-kliensként csatlakozik a megadott címhez.

## Internetes közvetítés (MQTT)

Ha a két eszköz nem ugyanazon a hálózaton van, MQTT segítségével közvetíthetsz.

1. A **Beállítások** → **Internet** szakaszban kapcsold be az internetes közvetítést.
2. Regisztrálj egy MQTT felhasználót (regisztráció gomb).
3. Add meg a MQTT felhasználónevet és jelszót.
4. A **QR-kód** gombbal láthatod a QR-kódot, amit a DiaVetito webes verziójában beolvasva gyorsan csatlakozhatsz.

### Automatikus újracsatlakozás

A Diatár és a DiaVetítő megszakadt internetes kapcsolat esetén 5 másodperc
múlva friss MQTT-kapcsolattal próbálkozik. A DiaVetítő újra feliratkozik a
kiválasztott felhasználó közvetítésére, a Diatár pedig újraküldi az aktuális
vetítési állapotot, diát és háttérképet. A sikertelen kapcsolódási kísérlet
legfeljebb 30 másodpercig tart, utána a próbálkozás ismétlődik.

A kapcsolatot akkor is felügyeli, ha éppen nem változik a vetített dia:
15 másodpercenként MQTT-életjelet küld, és ha egy percen át nem érkezik
életjelválasz, teljesen újraépíti a kapcsolatot. Ehhez nem kell kilépni az
alkalmazásból vagy feloldani az iPad irányított hozzáférését. Alvó vagy az
operációs rendszer által felfüggesztett alkalmazásban az időzítők nem futnak;
a helyreállítás az alkalmazás visszatérésekor folytatódik.

### Diagnosztikai napló küldése hiba esetén

A **Beállítások → Általános → Diagnosztikai naplózás** kapcsolóval a
Diatárban és a DiaVetítőben is bekapcsolhatod a kapcsolati események rögzítését.
A kapcsoló azonnal érvényes, a beállítások ablakának külön mentése nélkül is,
és újraindítás után is megmarad. Alapértelmezésben ki van kapcsolva.

1. Kapcsold be a naplózást azon az eszközön, amelyiken a hiba jelentkezik;
   ha lehet, a küldő és a fogadó oldalon is.
2. Hagyd bekapcsolva a hiba megismétlődéséig. Jegyezd fel, mikor történt,
   és mi látszott a képernyőn.
3. Válaszd ugyanitt a **Napló megosztása** gombot, és küldd el a létrejött
   `diatar-diagnostics.txt` fájlt a hibaleírással együtt. iPaden a rendszer
   megosztási ablaka nyílik meg. Linuxon a **Napló mentése** gombbal
   menthetsz fájlt; böngészőben megosztás vagy letöltés érhető el.
4. A vizsgálat után kikapcsolhatod a naplózást. A korábbi feljegyzések
   megmaradnak a megosztáshoz; a **Napló törlése** gombbal törölheted őket.
   A törlés önmagában nem kapcsolja ki a további naplózást.

A napló időpontokat, alkalmazás- és rendszerverziót, az alkalmazás
háttérbe kerülését és visszatérését, valamint az MQTT-kapcsolódások,
hibatípusok, életjelválaszok és újrapróbálkozások műszaki adatait tartalmazza.
Jelszót, felhasználónevet, hálózati címet, MQTT-topikot, vetített szöveget
vagy képet nem rögzít; a nyers hibaüzenetek helyett csak hibatípust tárol.
Semmit nem tölt fel automatikusan.

Az újabb bejegyzések kiszorítják a legrégebbieket; a megosztott napló
legfeljebb 1 MiB. Az életjelválaszok csak ritkítva kerülnek bele, így normál
működés mellett több nap eseményei is elférnek. A mentés néhány másodpercenként,
illetve háttérbe kerüléskor történik: váratlan leállásnál a legutolsó
bejegyzések elveszhetnek. Felfüggesztett alkalmazásban a naplózás sem fut.
Apple TV-n a megosztás nem érhető el, ezt az alkalmazás külön jelzi.

### A jelszó kezelése

A jelszó a beállításokban **nem olvasható vissza**. Amit elmentesz, azt a
program a gép biztonságos tárban (Android Keystore, iOS/macOS Keychain,
Windows DPAPI, Linux libsecret, böngészőn WebCrypto) őrzi, a beállítások
fájlában pedig csak titkosítva, AES-256-GCM-mel jelenik meg. A mező mindig
üresen nyílik, ezért:

- **üresen hagyva** a tárolt jelszó változatlan marad;
- **beírva** új jelszóra cseréli az elmentettet;
- a **Jelszó eltávolítása** gomb törli az elmentettet.

A jelszómező alatt nem jelenik meg külön lakatos állapotsor.

Ha a gépen nincs elérhető biztonságos tár, a program ezt jelzi a beállításokban,
és ilyenkor a jelszó titkosítva, de a beállítások fájlában marad — ilyenkor
azt, aki hozzáfér a beállításokhoz, vissza tudja olvasni.

## Vetítés Miracast-kijelzőre

A Miracast kezelése a **Beállítások** → **Vetítés** szakaszban érhető el a támogatott rendszereken.

- **Androidon** a Diatár csak olyan aktív Miracast-kijelzőt ajánl fel vetítésre,
  amelyet a rendszer külön prezentációs kijelzőként ad át. A rendszer
  eszközlistájának tartalma telefononként eltérhet. Az alkalmazásban a vetítési
  kapcsoló kompatibilis kijelző csatlakozása után válik elérhetővé.
  Ha a telefon az alapértelmezett médiaútvonalon adja át a tévét külön
  prezentációs kijelzőként, a kapcsolóval válaszd ki a csatlakoztatott tévét.
  Leválasztás után újra válaszd ki a kijelzőt.
  Ha a tévén a telefon képe látszik, és a kapcsoló továbbra sem elérhető,
  csatlakoztatott állapotban a **Kijelzőadatok másolása** gombbal kimásolhatod,
  milyen vetítési útvonalat és kijelzőket lát a Diatár.
- **Windowson** a Miracasthoz külön, kiterjesztett asztal szükséges. Ha a Windows
  először tükrözést állít be, a Diatár megpróbál kiterjesztett módra váltani.
  A vetítőablak a tévé teljes felületén jelenik meg. A beállítások mentésekor
  a tévén marad, a kijelző leválasztásakor pedig eltűnik. Ezekhez
  elegendő a rendszer eszközválasztójában csatlakoztatni vagy leválasztani a
  kijelzőt. Ha a kiterjesztés nem sikerül, a Windows kijelzőbeállításainál
  válaszd a **Kiterjesztés** módot.

- **Linuxon** a **Miracast-kijelző keresése** a Wi-Fi Direct hálózaton
  elérhető, elsődleges Wi-Fi Display-vevőként jelentkező eszközöket listázza.
  A fogadó kiválasztása után a rendszer megosztási párbeszédében válaszd az
  **Ablakok** listát, majd a **Diatár vetítőablakot**. Így a vezérlőablak a
  számítógépen használható marad. A megosztás a **Miracast-megosztás leállítása**
  művelettel vagy a rendszer megosztási vezérlőjével állítható le.

  A kísérleti linuxos funkcióhoz NetworkManager által kezelt Wi-Fi Direct
  adapter, PipeWire, ablakmegosztást támogató képernyőmegosztási portál és a
  GNOME Network Displays 0.99.0 küldőprogramja szükséges
  (`/usr/libexec/gnome-network-displays-stream`). A lehetőség akkor jelenik
  meg, ha a küldőprogram, az ablakmegosztás és a P2P-adapter elérhető az
  alkalmazás számára. Olyan grafikus munkamenetben használd, amelyben a
  portál külön ablakot tud megosztani.
- **macOS-en, iOS-en, iPadOS-en és böngészőben** a Miracast-opció rejtve marad.
  Az Apple-eszközökön a DiaVetítő TCP/IP- és MQTT-vetítési módjai használhatók.

## Asztali vetítőablak

Asztali környezetben (macOS, Windows, Linux) külön ablakban is vetíthetsz.

### A vezérlő ablak elrejtése

A vetítés menü **Vezérlő ablak elrejtése** pontja elrejti a fő ablakot, hogy
a vetítés akadálytalanul látszódjon. Az elrejtés minden platformon ugyanaz:
az ablak kikerül a képernyőről (nem csak átlátszóvá válik), így a megjelenített
dia sem villan át rajta.

Az elrejtett ablak **nem tűnik el a rendszerből**: a tálcán (Windowson), a
panelen (Linuxon) és a Dockban (macOS-en) megmarad az ikonja, és az
Alt+TAB-bal is előhívható. Így a vezérlő ablak akkor is elérhető marad, ha
az elrejtés alatt a vetítésre kattintás nem lenne elérhető.

Az elrejtés után a **vetítőablak viszi át a billentyűzetet**, ezért a
[gyorsbillentyűk](hotkeys.md) továbbra is működnek — a vetítőablak felismeri
őket, és továbbítja a vezérlő ablaknak, ahol a tényleges művelet végbemegy.

A vezérlő ablakot háromféleképpen hozhatod vissza:

- kattints a vetítésre a vetítőablakban;
- kattints a tálcán (vagy a panelen, illetve a Dockban) az alkalmazás ikonjára;
- válaszd ki az alkalmazást az Alt+TAB-ban.

Ha a vetítőablakot te zártad be, az elrejtés után a Beállításokban ki- és
visszakapcsolhatod a **Vetítő ablak** kapcsolót, vagy indítsd újra a programot.
