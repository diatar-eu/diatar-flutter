# Szentírás (Bibliaversek)

A Szentírás funkció a szentiras.eu API segítségével betölti és illeszti a bibliaverseket a diasorbe.

## Előfeltétel

A `szentiras.eu` API kulcs kell. Igényléshez jelentkezz be a szentiras.eu oldalon, majd **Belépés → Profil → API kulcsok** alatt kérj kulcsot. A kulcs két helyen is megadható:

- **Beállítások → API kulcsok** — itt a mező alatti **Rendben** gombbal menthető, a **Mégse** gombbal pedig módosítás nélkül eldobható a kulcs.
- **Diasor szerkesztője → Szentírás** — ha még nincs mentett API kulcs, a **Szentírás beillesztése** ablak közvetlenül a kulcs megadását kéri, és a **Mentés** gombbal tárolja azt.

### API kulcs tesztelése

Mindkét kulcsbeillesztési mező alatt van egy **Tesztelés** gomb. Ez a megadott (még nem feltétlenül elmentett) kulccsal lekéri a Szentírás.eu `https://szentiras.eu/api/forditasok` végpontját, és a mező alatt szöveges visszajelzést ad:

- **Sikeres teszt:** zöld színnel megjelenik, hogy **„Az API kulcs működik.”**
- **Sikertelen teszt:** piros színnel jelzi, hogy **„Az API kulcs nem működik …”** (érvénytelen, letiltott vagy hiányzó kulcs esetén). Ha a kulcs hitelessége nem állapítható meg (például sebességkorlát, időtúllépés vagy hálózati hiba), a **„Az API kulcs tesztelése nem sikerült: …”** üzenet nevezi meg az okot.

A tesztelés nem menti el a kulcsot, és nem zárja be a beállításokat vagy a Szentírás ablakot. A kulcsmező módosításakor az előző teszt üzenete eltűnik, így mindig a frissen beillesztett kulcsot lehet újra tesztelni.

## Használat

1. Nyisd meg a **Diasor**szerkesztőt
2. Kattints a **Szentírás** ikonra
3. Add meg a hivatkozást (pl. `1Kor13,10-13`)
4. Válassz fordítást
5. Kattints a **Betöltés** gombra
