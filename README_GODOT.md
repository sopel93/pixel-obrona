# Pixel Obrona — przebudowa Godot 2D

Ten katalog projektu Godot jest rozwijany równolegle do dotychczasowej wersji HTML/Canvas.

## Kierunek zatwierdzony
- Android, orientacja pozioma (Landscape).
- Plansza zajmuje cały ekran; bez osobnego czarnego panelu sterowania.
- Trasa przeciwników prowadzi zasadniczo od lewej do prawej.
- HUD i ikony wież są nakładkami na mapę (CanvasLayer), z półprzezroczystym, lekkim wyglądem.
- Bazowy układ 1280×720, proporcje grafiki zachowane; dodatkowa przestrzeń na ekranach szerszych niż 16:9.
- Docelowy styl: realistyczne fantasy, hybrydowe zasoby 2D/2.5D.

## Stan
Pierwszy techniczny blockout: pełnoekranowa plansza pozioma, trasa lewo→prawo, nakładany HUD, wybór i rozmieszczanie wież. Grafika w tej fazie jest wyłącznie zastępcza. Nie jest to jeszcze pełna migracja mechaniki ani finalny build Android.

## Struktura
- `project.godot` — ustawienia projektu i orientacja.
- `scenes/main.tscn` — scena startowa.
- `scripts/main.gd` — prototyp planszy i interfejsu.

## Uruchomienie
Otwórz folder projektu w Godot 4.x i uruchom scenę `scenes/main.tscn`.

## Kolejne etapy
1. Weryfikacja importu i uruchomienia w Godot 4.x.
2. Przeniesienie właściwej logiki fal, przeciwników, wież, obrażeń i ekonomii.
3. Zastąpienie placeholderów licencjonowanymi zasobami graficznymi.
4. Animacje, efekty, dźwięk i optymalizacja Android.
5. Testy urządzeniowe i produkcyjne podpisanie APK.
