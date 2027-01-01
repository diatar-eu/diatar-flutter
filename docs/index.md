# Diatár — Kezdő lépések

A Diatár templomi énekek, imák és olvasmányok vetítésére szolgál.

A projekt két fő alkalmazásból áll:

- **Diatár** — a vezérlő alkalmazás: itt választod ki az énekeket, állítod
  össze a diasort és irányítod a vetítést.
- **DiaVetítő** — a fogadó alkalmazás: a Diatárból küldött diákat jeleníti meg
  a vetítőhöz csatlakozó eszközön. Külön fogadó csak hálózati vetítéshez kell;
  a Diatár saját asztali vetítőablakához és a Miracasthoz nem.

A támogatott rendszerekhez tartozó telepítők, áruházi és böngészős
hivatkozások a [Letöltések](downloads.md) oldalon találhatók.

## Első indítás

1. Indítsd el a Diatárt a vezérlőeszközön.
2. A **Beállítások → Énektárak letöltése** alatt válassz
   [énektárakat](downloads.md#enektarak-dtx-letoltese), majd nyomd meg az
   **Alkalmaz** gombot. Internet nélkül előre letöltött ZIP-ből is
   [importálhatsz](downloads.md#offline-hasznalat).
3. A **Kötetek** nézetben válassz kötetet, éneket és versszakot. Ha előre
   összeállított sorrendben szeretnél vetíteni, készíts [diasort](custom-order.md).
4. Állítsd be a [vetítés módját](projection.md): ugyanazon a számítógépen
   használhatod a külön vetítőablakot; két eszköz között választhatsz a
   helyi TCP/IP és az internetes MQTT között. Böngészős vetítéshez MQTT-t
   használj.
5. A Diatárban nyomd meg a **Vetítés BE** gombot, és ellenőrizd, hogy a
   kiválasztott dia a vetítőn is megjelent.

## Fő képernyő módok

A [főképernyő](ui.md) felső eszköztárában található **Képernyőmód** menü:

| Mód | Leírás |
|---|---|
| **Kötetek** | Énekeskönyv, ének és versszak kiválasztása |
| **Diasor** | Egyéni diasor megtekintése|
| **Vetítés** | Nagy előnézet a vetítés vezérlőivel |

## Támogatott funkciók

- **DTX énektárak** — letöltés, böngészés, keresés
- **DTZ csomagok** — énekhez társított kottaképek és hangfájlok
- **Egyéni diasor** — több betöltött diasor, mentés és betöltés `.dia` fájlból
- **Vetítés** — TCP/IP, MQTT (internet), asztali vetítőablak és támogatott rendszeren Miracast
- **Zsolozsma** — napi zsolozsma betöltése
- **Napi lelki batyu** — napi olvasmányok importálása
- **Szentírás** — bibliai versek beillesztése
- **Keresés** — teljes szöveges keresés az énekeskönyvekben
- **Hang** — versszakokhoz tartozó hangfájlok lejátszása
- **Billentyűparancsok** — gyorsbillentyűk asztali környezetben
- **Biztonsági mentés** — a Diatár adatmappájának exportálása és visszaállítása ZIP-ből

## Linuxos grafikai hibaelhárítás

A Diatár az ismert régi Intel grafikus vezérlőkön automatikusan szoftveres
megjelenítésre vált. Ha egy korábban ismeretlen Impeller- vagy Mesa-hiba miatt
a grafikus indítás megszakad, vagy az OpenGL-kompozitor nem inicializálható, a
következő indítás már szoftveres módban történik, és ezt a beállítást megőrzi.

A mód kézzel is kiválasztható:

```bash
./diatar_app --software-rendering
./diatar_app --hardware-rendering
```

A `--software-rendering` megőrzi a biztonságos beállítást. A
`--hardware-rendering` törli azt, és ismét megpróbálja a hardveres
megjelenítést; ha a grafikus indítás újra összeomlik, a következő indításkor
ismét automatikusan bekapcsol a szoftveres mód.
