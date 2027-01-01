# Szentírás (Bibliaversek)

A Diatár a [szentiras.eu](https://szentiras.eu) szolgáltatásból tölti be
a megadott bibliaverseket, és diákként illeszti őket az aktív diasorba.
A betöltéshez internetkapcsolat és API-kulcs szükséges.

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

1. Nyisd meg a [diasorszerkesztőt](custom-order.md), és kattints a
   **Szentírás** ikonra.
2. Add meg a **Hivatkozás** mezőt, például `1Kor13,10-13`.
3. Válassz fordítást, vagy hagyd az alapértelmezettet. A **Dia szóhatár**
   mezővel állíthatod, mennyi szöveg jusson egy diára.
4. Nyomd meg a **Betöltés** gombot. Sikeres betöltéskor az ablak bezárul,
   és a diák az aktív diasorba kerülnek.
