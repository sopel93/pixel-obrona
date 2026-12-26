# Pixel Obrona — przebudowa Godot 2D

Nowa wersja jest rozwijana równolegle. Dotychczasowa gra HTML/Canvas pozostaje bez zmian.

## Zatwierdzony kierunek
- Godot 4.x, Android Landscape.
- Bazowa rozdzielczość logiczna 1280×720.
- Pełnoekranowa mapa bez osobnego czarnego paska sterowania.
- Trasa wrogów prowadzi od lewej do prawej.
- HUD i przyciski wież są półprzezroczystymi nakładkami na mapie (CanvasLayer).
- Zachowanie proporcji elementów; responsywne rozmieszczenie interfejsu.
- Docelowy styl: realistyczne fantasy 2D, ręcznie malowane ilustracje; bez hybrydy 2.5D.

## Aktualny stan prototypu
- Cztery warianty map z różnymi kolorami i przebiegiem trasy.
- Fale przeciwników: slime, bat, orc, knight, blob, mini blob, healer i boss.
- Blob po pokonaniu rozpada się na dwie szybsze, słabsze mini jednostki.
- Healer regeneruje zdrowie żywych sojuszników w zasięgu 132 jednostek; leczenie nie przekracza maksymalnego HP.
- Podstawowa ekonomia, życie, nagrody za pokonanie wrogów.
- Cztery typy wież z zasięgiem, wyborem celu i pociskami.
- Budowanie przez wybór ikony i dotknięcie wolnego pola.
- Dotknięcie postawionej wieży otwiera półprzezroczysty panel kontekstowy z poziomem, obrażeniami, zasięgiem oraz akcjami ulepszania i sprzedaży.
- Ulepszanie do poziomu 3; sprzedaż zwraca 70% łącznej zainwestowanej kwoty.
- Na poziomie 3 każda wieża wybiera specjalizację A albo B (m.in. krytyk, jad, ogłuszenie, podpalenie, zamrożenie, piętno, szok i zaraza), a panel pozwala też przełączać tryb celowania: pierwszy / ostatni / silny / słaby.
- Perki co drugą ukończoną falę (wybór 1 z 3 wzmocnień), zdolność „Lód” zamrażająca wszystkich wrogów na 2,5 s (cooldown 45 s), przyspieszenie gry x1/x2/x3 oraz wczesne wezwanie następnej fali za bonus złota.
- Proceduralne efekty dźwiękowe z przyciskiem wyciszenia.
- Zapis postępu w `user://`: ukończenie mapy odblokowuje następną (startowo dostępna jest tylko pierwsza), zapisywany jest też rekord fali. Ucieczka bossa nie zalicza mapy jako ukończonej.
- Panel dopasowuje położenie do krawędzi ekranu i pozostaje na mapie jako nakładka.
- Pływający HUD, pauza i przełączanie odblokowanych map.
- Podłączono oryginalne atlasy fantasy i dekoracji środowiska; jest to pierwszy etap oprawy, jeszcze nie finalna grafika produkcyjna.

## Struktura
- `project.godot` — ustawienia projektu, orientacja Android.
- `scenes/main.tscn` — scena startowa.
- `scripts/main.gd` — prototyp planszy i podstawowej mechaniki.
- `tests/test_enemy_behaviors.gd` — testy regresyjne podziału blobów i leczenia.
- `tests/test_tower_panel.gd` — test panelu wieży, ulepszania, sprzedaży i położenia przy krawędziach.
- `tests/test_art_assets.gd` — test importu atlasów, granic regionów i zachowania proporcji sprite'ów.
- `tests/test_mechanics.gd` — testy zapisu/odblokowania map, trybów celowania, specjalizacji i efektów, perków, cooldownu lodu, wczesnego wezwania fali oraz ucieczki bossa.
- `.github/workflows/godot-check.yml` — walidacja projektu i testy regresyjne w Godot headless.

## Weryfikacja
Workflow GitHub Actions jest skonfigurowany do importu i parsowania projektu, uruchomienia sceny headless oraz testów zachowań przeciwników, panelu wieży i atlasów. Wynik należy oceniać dla konkretnego commita; wcześniejszy sukces starszego commita nie potwierdza bieżącego kodu. Import atlasów i testy wymagają świeżego, zakończonego uruchomienia CI. Testy dotykowe na Androidzie, balans wszystkich fal i eksport APK pozostają do wykonania.

## Następne etapy
1. Potwierdzenie walidacji bieżącego commita w Godot CI.
2. Dopracowanie proporcji, czytelności i rozmieszczenia grafiki na ekranie telefonu.
3. Animacje klatkowe przeciwników i wież oraz efekty trafień i magii.
4. Dalsze testy rozgrywki, balansu fal i czterech map.
5. Eksport Android, testy dotykowe na urządzeniu i przygotowanie podpisanego APK.


## Ręcznie opracowana oprawa fantasy 2D — pierwszy zestaw

- Oryginalny atlas SVG 1024×432 px z 13 niezależnymi polami 128×144 px.
- Wieże: Łucznik, Armata, Mróz i Piorun.
- Przeciwnicy: slime, bat, orc, knight, blob, healer, boss i mini.
- Cel mapy: ilustracja zamku.
- Grafiki są przezroczyste, mają wspólną paletę i są rysowane z atlasu bez zmiany mechaniki, obrażeń, zasięgów ani kolizji.
- Rejestr assetów: `assets/art/asset-register.csv`; zasady stylu: `assets/art/ART_BIBLE.md`.
- Test importu i regionów: `tests/test_art_assets.gd`.

Tym etapem zastępowane są techniczne koła i proste figury postaciami oraz wieżami. Tła map, dekoracje środowiska, animacje klatkowe i eksport Androida pozostają kolejnymi etapami.


## Środowiska map — pierwszy pakiet dekoracji

- Dodano osobny atlas SVG 1024×576 px z 16 dekoracjami w komórkach 128×144 px.
- Łąka: dąb, krzew, kwiaty, skała.
- Pustynia: kaktus, suchy krzew, piaskowiec, sucha trawa.
- Lodowa twierdza: ośnieżona sosna, kryształ, głaz lodowy, śnieżna kępa.
- Ciemny Las: ciemna sosna, martwe drzewo, grzyby, ciernisty krzew.
- Rozmieszczenie jest deterministyczne i pomija pas przy trasie oraz strefy HUD-u.
- Test atlasów sprawdza import i 29 regionów obu atlasów.
