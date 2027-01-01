# Vetítés

A megfelelő vetítési mód attól függ, milyen eszköz van a vetítőre kötve:

| Helyzet | Vetítési mód |
|---|---|
| A vezérlő számítógéphez csatlakozik a vetítő vagy a második monitor | [Asztali vetítőablak](#asztali-vetitoablak) |
| Külön, azonos helyi hálózaton lévő eszközön fut a DiaVetítő | [TCP/IP](#tcpip-helyi-halozat) |
| Másik hálózaton van a DiaVetítő, vagy valamelyik alkalmazás böngészőben fut | [Internetes közvetítés (MQTT)](#internetes-kozvetites-mqtt) |
| A tévé vagy a vetítő Miracast-kijelzőként használható | [Miracast](#vetites-miracast-kijelzore) |

## TCP/IP (helyi hálózat)

A vezérlő és a DiaVetítőt futtató eszköz legyen ugyanazon a helyi hálózaton.
A böngészős kiadások nem tudnak közvetlen TCP/IP-kapcsolatot használni.

1. A DiaVetítőben nyisd meg a **Beállítások → Helyi hálózat (TCP/IP)**
   részt, kapcsold be a helyi hálózati módot, és ellenőrizd a portot
   (alapértelmezés szerint `1024`). Térj vissza a beállítások főoldalára,
   mentsd a módosítást, és hagyd futni a DiaVetítőt.
2. A Diatár **Beállítások → Helyi háló, Kántorszem, Miracast** részében
   kapcsold be a **Helyi hálózat (TCP/IP)** kapcsolót. A **Célpontok
   (IP:port soronként)** mezőbe írd be a fogadó helyi IP-címét és ugyanazt a
   portot, például `192.168.1.50:1024`. Több fogadót külön sorban adj meg,
   majd nyomd meg a **Rendben** gombot.
3. A Diatárban válassz egy diát, majd nyomd meg a **Vetítés BE** gombot.

Ha nincs kép, ellenőrizd a fogadó IP-címét és portját, valamint azt, hogy
a DiaVetítő nem internetes módban van-e. A fogadó tűzfalának engednie kell
a bejövő kapcsolatot a beállított TCP-porton. Vendéghálózaton előfordulhat,
hogy a hálózat nem enged kapcsolatot a rá csatlakozó eszközök között.

### Kántorszem – kamerakép a vetítőről

A DiaVetítő **Beállítások → Kántorszem – Kamera stream** menüjében
engedélyezheted, hogy a Diatár a helyi hálózaton keresztül kameraképet
kérjen. A **Kamera forrás** listában válassz a beépített és a külső kamerák
közül. Ha csatlakoztattál egy új kamerát, kattints az **Eszközök frissítése**
gombra; ehhez nem kell leállítani a közvetítést.
Androidon az éppen használt kamera akkor is a listában marad, ha a rendszer
az eszközök frissítésekor nem sorolja fel.

A **Mentés** azonnal alkalmazza a módosításokat, és a kapcsoló állapotát,
valamint a kiválasztott kamerát újraindítás után is megjegyzi. A **Mégsem**
elveti a módosításokat. Ha a mentett kamera nem érhető el, válassz másikat.
Ha a Kántorszem be van kapcsolva a Diatárban, a program induláskor
automatikusan kéri a kameraképet a kiválasztott TCP-vetítőtől.

Az asztali Diatár kétoszlopos nézetében a kamera jobb alsó sarkában lévő
**Kántorszem elhelyezése** menüben választhatsz: **Lebegő**, **Balra lent**
vagy **Jobbra lent**. Dokkolva a Kántorszem a diasor vagy az énekkönyvek,
illetve az előnézet alatt kap helyet, és nem takarja ki a tartalmat.
A fölötte lévő vízszintes elválasztó húzásával állíthatod a magasságát.
A Diatár újraindítás után is megjegyzi az elhelyezést és a magasságot.
Ha nincs elég hely, vagy másik képernyőnézetre váltasz, a Kántorszem
átmenetileg lebegőként jelenik meg, a mentett dokkolás nem változik.

## Internetes közvetítés (MQTT)

MQTT-vel a fogadó másik hálózaton vagy böngészőben is működhet.
Mindkét eszközön internetkapcsolat szükséges.

1. A Diatár **Beállítások → Internet** szakaszában regisztrálj a
   **Felhasználói műveletek (API)** alatt, ha még nincs csatornád.
   Kapcsold be az **Internetes közvetítés** kapcsolót, töltsd ki a
   **Csatorna név** és a **Jelszó** mezőt, majd mentsd a beállítást.
2. A DiaVetítő **Beállítások → Internet** részében kapcsold be az
   internetes közvetítést, és a **Csatorna név** mezőben add meg vagy
   válaszd ki a Diatárban megadott csatornát. A jelszót nem kell a fogadón megadni.
   Térj vissza a beállítások főoldalára, és mentsd a módosítást.
3. A Diatárban nyomd meg a **Vetítés BE** gombot.

A Diatár **QR-kód** gombja a beállított csatornához tartozó webes DiaVetítő
hivatkozását mutatja. Olvasd be a fogadó eszköz kamerájával a webes
alkalmazás megnyitásához, vagy használd a telepített DiaVetítő
**QR beolvasás** gombját Androidon, iPhone-on vagy iPaden.

### A fogadó megjelenítése

A DiaVetítő **Beállítások → Vetítési kép** részében forgatható és
tükrözhető a kép. A **Vetítés szűrése** alatt külön kapcsolható például a
kiemelés, a kotta és az akkordok megjelenítése. Ha itt kikapcsolod a
**Szerver színei** kapcsolót, a DiaVetítő a **Helyi színek** alatt beállított
színeket használja. Kapcsolat nélkül megjelenhet a nyitólogó; mérete és
verziófelirata nem a vetített dia címméretét követi.

### Automatikus újracsatlakozás

A Diatár és a DiaVetítő megszakadt internetes kapcsolat esetén 5 másodperc
múlva friss MQTT-kapcsolattal próbálkozik. A DiaVetítő újra feliratkozik a
kiválasztott csatorna közvetítésére, a Diatár pedig újraküldi az aktuális
vetítési állapotot, diát és háttérképet. A sikertelen kapcsolódási kísérlet
legfeljebb 30 másodpercig tart, utána a próbálkozás ismétlődik.

A kapcsolatot akkor is felügyeli, ha éppen nem változik a vetített dia:
15 másodpercenként MQTT-életjelet küld, és ha egy percen át nem érkezik
életjelválasz, teljesen újraépíti a kapcsolatot. Ehhez nem kell kilépni az
alkalmazásból vagy feloldani az iPad irányított hozzáférését. Alvó vagy az
operációs rendszer által felfüggesztett alkalmazásban az időzítők nem futnak;
a helyreállítás az alkalmazás visszatérésekor folytatódik.

### Diagnosztikai napló mentése hiba esetén

A **Diagnosztikai naplózás** kapcsolóval bekapcsolhatod a kapcsolati események
rögzítését. A Diatárban a **Beállítások → Rendszer műveletek**, a DiaVetítőben
a **Beállítások → Általános** alatt találod.
A kapcsoló azonnal érvényes, a beállítások ablakának külön mentése nélkül is,
és újraindítás után is megmarad. Alapértelmezésben ki van kapcsolva.

1. Kapcsold be a naplózást azon az eszközön, amelyiken a hiba jelentkezik;
   ha lehet, a küldő és a fogadó oldalon is.
2. Hagyd bekapcsolva a hiba megismétlődéséig. Jegyezd fel, mikor történt,
   és mi látszott a képernyőn.
3. Válaszd ugyanitt a **Napló mentése** gombot. Windows, macOS, Android és
   hagyományos Linux alatt válaszd ki, hová kerüljön a `diatar-diagnostics.txt`
   fájl. Flatpak alatt a gomb fájlválasztó nélkül frissíti az automatikus
   példányt, majd egy **OK** gombbal bezárható ablak mutatja a pontos útvonalat.
   iPhone-on és iPaden a fájl a **Fájlok** alkalmazásban jelenik meg (lásd
   lent), weben a böngésző letölti. A fájlt utána csatolhatod a hibaleíráshoz.
4. A vizsgálat után kikapcsolhatod a naplózást. A korábbi feljegyzések
   megmaradnak; a **Napló törlése** a belső naplót és az automatikus példányt
   törli, a kézzel más helyre mentett példányokat nem. A törlés önmagában nem
   kapcsolja ki a további naplózást.

#### Hol van a napló, ha a program nem indul?

Az asztali alkalmazások, valamint az iPhone-os és iPades alkalmazások a
rögzített eseményeket automatikusan kiírják a `diatar-diagnostics.txt` fájlba.
Az utoljára kiírt példány akkor is elérhető, ha az alkalmazást nem tudod elindítani.
Ehhez a naplózásnak már a hiba előtt be kellett lennie kapcsolva.

| Rendszer | Diatár | DiaVetítő |
|---|---|---|
| Windows | `%LOCALAPPDATA%\Diatar\Logs\diatar-diagnostics.txt` | `%LOCALAPPDATA%\DiaVetito\Logs\diatar-diagnostics.txt` |
| Linux | `~/.local/share/Diatar/logs/diatar-diagnostics.txt` | `~/.local/share/DiaVetito/logs/diatar-diagnostics.txt` |
| Linux (Flatpak) | `~/.var/app/eu.diatar.diatar/data/Diatar/logs/diatar-diagnostics.txt` | `~/.var/app/eu.diatar.vetito/data/DiaVetito/logs/diatar-diagnostics.txt` |
| macOS | `~/Library/Containers/com.example.diatarApp/Data/Library/Logs/diatar-diagnostics.txt` | `~/Library/Containers/eu.diatar.vetito/Data/Library/Logs/diatar-diagnostics.txt` |
| iPhone, iPad | **Fájlok → Saját iPhone/iPad → Diatár → diagnostics → diatar-diagnostics.txt** | **Fájlok → Saját iPhone/iPad → Diavetítő → diagnostics → diatar-diagnostics.txt** |

Hagyományos Linuxon, ha az `XDG_DATA_HOME` teljes útvonalként meg van adva,
az helyettesíti a `~/.local/share` könyvtárat. Windowson a fenti útvonalat az
Intéző címsorába, macOS-en a Finder **Ugrás mappához** mezőjébe illesztheted.
Androidon (Android TV-n is, ha van rendszerfájlválasztó) a kézzel kiválasztott
mentési helyen, weben a böngésző letöltései között keresd a korábban elmentett
fájlt; ezeken a platformokon nincs automatikus, kívülről elérhető példány.
Apple TV-n a külön fájlba mentés nem érhető el.

A napló időpontokat, alkalmazás- és rendszerverziót, az alkalmazás
háttérbe kerülését és visszatérését, valamint az MQTT-kapcsolódások,
hibatípusok, életjelválaszok és újrapróbálkozások műszaki adatait tartalmazza.
Jelszót, csatorna nevet, hálózati címet, MQTT-topikot, vetített szöveget
vagy képet nem rögzít; a nyers hibaüzenetek helyett csak hibatípust tárol.
Semmit nem tölt fel automatikusan.

Az újabb bejegyzések kiszorítják a legrégebbieket; a mentett napló
legfeljebb 1 MiB. Az életjelválaszok csak ritkítva kerülnek bele, így normál
működés mellett több nap eseményei is elférnek. A mentés néhány másodpercenként,
illetve háttérbe kerüléskor történik: váratlan leállásnál a legutolsó
bejegyzések elveszhetnek. Ez nem összeomlási napló: a naplózás indulása
előtti hibákat nem rögzíti, és felfüggesztett alkalmazásban sem fut.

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

A **Beállítások → Helyi háló, Kántorszem, Miracast** szakaszban kapcsold be a
**Miracast engedélyezése** kapcsolót. Ekkor a főképernyő felső eszköztárában,
a nézetmód mellett megjelenik a **Miracast** ikon, amely közvetlenül
megnyitja a Miracast vezérlőit. Az ikon szürke kapcsolat nélkül, sárga
a kapcsolat felépítése közben, zöld aktív kapcsolatnál és piros hiba esetén. Az engedélyező kapcsoló mellett ugyanaz a gomb szolgál
csatlakoztatásra vagy leválasztásra, a kapcsolat állapotától függően.

A Diatár megjegyzi az utolsó aktív vevőt. Windowson és Androidon a vetítés
akkor folytatódhat automatikusan, amikor az operációs rendszer ismét átadja a
vevőt. Linuxon a Diatár induláskor megkeresi a legutóbbi vevőt, és elindítja
a csatlakozást, ha elérhető. A rendszer kérhet jóváhagyást a csatlakozáshoz
vagy a megosztáshoz. A Diatárban indított leválasztás és a Miracast
kikapcsolása törli a megjegyzett vevőt.

- **Androidon** a rendszernek külön prezentációs kijelzőként kell átadnia
  a tévét. Ha jóváhagyás szükséges az átadott kijelzőhöz, nyomd meg egyszer
  a **Miracast csatlakoztatása** gombot. A kijelzett felbontás a kapcsolat
  Android által jelentett üzemmódjához tartozik, és eltérhet a tévé panelének
  felbontásától.
- **Windowson** a Miracasthoz kiterjesztett asztal szükséges. Ha a Windows
  tükrözést állít be, a Diatár megpróbál kiterjesztett módra váltani. Ha ez
  nem sikerül, a Windows kijelzőbeállításainál válaszd a **Kiterjesztés** módot.
  A Miracast kikapcsolása bezárja a vezeték nélküli vetítőablakot.
- **Linuxon** a csatlakoztatáskor a Diatár az elérhető Wi-Fi Direct
  képvevőket listázza. A rendszer megosztási párbeszédében válaszd az
  **Ablakok** listát, majd a **Diatár vetítőablakot**.
  A kísérleti funkcióhoz NetworkManager által kezelt Wi-Fi Direct adapter,
  PipeWire, ablakmegosztást támogató képernyőmegosztási portál és a GNOME
  Network Displays 0.99.0 küldőprogramja szükséges
  (`/usr/libexec/gnome-network-displays-stream`). A lehetőség akkor jelenik
  meg, ha ezek a feltételek teljesülnek.
- **macOS-en, iOS-en, iPadOS-en és böngészőben** a Miracast-opció rejtve marad.
  Az Apple-eszközökön a DiaVetítő TCP/IP- és MQTT-vetítési módjai használhatók.

## Asztali vetítőablak

macOS-en, Windowson és Linuxon a Diatár közvetlenül is vetíthet egy
csatlakoztatott kijelzőre; ehhez nem kell külön DiaVetítő.

1. Második kijelző használatakor állítsd a rendszert kiterjesztett asztalra,
   hogy a vezérlőfelület és a vetített kép külön kijelzőn maradhasson.
2. A **Beállítások → Vetítési beállítások** részben kapcsold be a
   **Vetítőablak használata** kapcsolót. A **Vetítő kijelzője** mezőben
   válaszd ki a kívánt kijelzőt, vagy hagyd az **Automatikus (utolsó
   kijelző)** beállításon. Térj vissza a beállítások főoldalára, és mentsd
   a módosítást.
3. A főképernyőn ellenőrizd a képet a **Vetítés BE** gombbal.

### A vezérlő ablak elrejtése

A **Megjelenítések** menü **Vezérlő ablak elrejtése** pontja elrejti a fő ablakot, hogy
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
visszakapcsolhatod a **Vetítőablak használata** kapcsolót, vagy indítsd újra a programot.
