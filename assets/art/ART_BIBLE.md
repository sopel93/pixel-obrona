# Pixel Obrona — Art Bible 2D

## Kierunek
Ręcznie opracowane ilustracje fantasy 2D w formie oryginalnego atlasu SVG. Malarskie cieniowanie, zróżnicowane materiały, wyraźne refleksy i czytelne sylwetki. To nie jest pixel-art ani płaskie UI.

## Filary
1. **Czytelna sylwetka:** jednostki rozpoznawalne w rozmiarze około 48–100 px na telefonie.
2. **Materiały:** kamień, drewno, żelazo, kryształ i tkanina mają różne wartości, krawędzie i refleksy.
3. **Umiarkowane fantasy:** runy, światło i magia odróżniają jednostki, ale nie zasłaniają trasy ani HUD-u.

## Paleta
- Kamień: `#d0cbbb`, `#85877d`, `#414c49`
- Drewno: `#c58b50`, `#7b4b2d`, `#39291f`
- Złoto: `#fff3b7`, `#d8a64d`, `#80502d`
- Żelazo: `#e8eeee`, `#829098`, `#303b43`
- Lód: `#f2ffff`, `#91e4f1`, `#397aab`
- Zieleń: `#d4f39a`, `#78b453`, `#315d37`
- Fiolet: `#d2b6f1`, `#76558f`, `#302b4d`
- Czerwień: `#f1a17d`, `#a74339`, `#4c252c`

## Specyfikacja
- Atlas: 1024×432 px, komórki 128×144 px, przezroczyste tło.
- Kotwica: środek dolnej części komórki; rozmiar docelowy wieży około 85×96 px (zachowana proporcja źródła 128:144).
- Wrogowie są skalowani względem obecnego promienia jednostki, zawsze z zachowaniem proporcji źródła 128:144; pasek zdrowia pozostaje poza grafiką.
- Dekoracje środowiska, wieże, przeciwnicy i zamek korzystają ze wspólnej reguły skalowania według wysokości, bez rozciągania w poziomie.
- HUD pozostaje półprzezroczystą nakładką na pełnoekranowej mapie.
- Nie rozciągać sprite'ów nieproporcjonalnie; zachować proporcje.
- Animacje klatkowe, dekoracje terenu i oświetlenie map będą dodawane osobno.

## Czytelność
Kolor nie jest jedynym identyfikatorem. Wieże i jednostki mają różne kształty, uzbrojenie i rekwizyty. Pasek zdrowia ma wysoki kontrast, a efekty magii nie mogą zasłaniać drogi.

## Pochodzenie i prawa
Wszystkie sprite'y w atlasie są oryginalnymi ilustracjami wektorowymi opracowanymi na potrzeby Pixel Obrona. Nie wykorzystują zewnętrznych tekstur, postaci, znaków towarowych ani gotowych assetów. Rejestr znajduje się w `asset-register.csv`.
