# Gyorsbillentyűk

Asztali környezetben (macOS, Windows, Linux) a következő gyorsbillentyűkkel tudod a vetítést irányítani:

| Billentyű parancs | Gyorsbillentyű
|---|---|
| Előző ének | PageUp |
| Következő ének | PageDown |
| Előző versszak | ArrowUp |
| Következő versszak | ArrowDown |
| Vetítés BE/KI | Escape |
| Kiemelés előző szó | ArrowLeft |
| Kiemelés következő szó | ArrowRight |
| Előző diasor | — |
| Következő diasor | — |

Egyéb billentyűparancsok a Beállítások → Gyorsbillentyűk szakaszban testreszabhatók.

## Hol működnek a gyorsbillentyűk?

A gyorsbillentyűk attól függetlenül működnek, hogy melyik ablakon van a
fókusz, a vezérlő (fő) ablakon vagy a [vetítőablakon](projection.md). Ez
azért lehetséges, mert a vetítőablak minden billentyűeseményt továbbít a
vezérlőnek, amely az aktuális gyorsbillentyű-beállítások alapján hajtja végre
a parancsokat. Ez akkor is működik, ha a vetítőablakot csak a program
indítása után kapcsolod be. A vezérlőablak elrejtésekor a fókusz
automatikusan a vetítőablakra kerül.

A vetítésre bármely egérgombbal kattintva a vezérlőablak előtérbe kerül és
ismét átveszi a billentyűzetet; minimalizált állapotból is visszaáll.