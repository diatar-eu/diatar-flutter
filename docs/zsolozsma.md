# Zsolozsma

A Zsolozsma funkció a napi liturgia diáinak automatikus generálását segíti.

## Használat

1. Nyisd meg a **Diasor**szerkesztőt
2. Kattints a **Zsolozsma** ikonra a műveletgombok között
3. Válassz dátumot és napszakot
4. A rendszer betölti a szöveget diákká bontva

## Éves ZIP szinkronizálás

A Zsolozsma párbeszédablak jobb felső sarkában lévő frissítés gombbal letöltheted a kiválasztott év és a két szomszédos év hiányzó ZIP fájljait.

Ha a hálózati betöltés nem sikerül, a Diatár a már letöltött éves ZIP-ből is meg tudja jeleníteni a napszakokat. Ha nincs használható helyi másolat, a párbeszédablak hozzáférési hibát jelez. Ettől külön üzenet jelzi, ha a kiválasztott naphoz nincs napszaklista.

### Kézi ZIP-import

A zsolozsma.hu oldalról töltsd le a kívánt év magyar nyelvű **egyszerű verzió** ZIP-fájlját. A Zsolozsma ablakban kattints a **ZIP importálása** gombra, és válaszd ki a fájlt, kicsomagolás nélkül. A Diatár az importált évre vált, és annak napszaklistáját és imaszövegeit offline tölti be. Az importált csomagot az automatikus ZIP-frissítés nem törli; azonos év újbóli importálása lecseréli.

A diasorok előállítása a 2026-os és a 2027-es ZIP eltérő HTML-jelöléseit is kezeli.

A Diatár a ZIP napi listájában hivatkozott imaórát tölti be. Ha a fájl hiányzik, nem helyettesíti egy másik nap vagy változat anyagával.