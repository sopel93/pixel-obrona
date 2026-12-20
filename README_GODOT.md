# Pixel Obrona — przebudowa Godot 2D

Nowa wersja jest rozwijana równolegle. Dotychczasowa gra HTML/Canvas pozostaje bez zmian.

## Zatwierdzony kierunek
- Godot 4.x, Android Landscape.
- Bazowa rozdzielczość logiczna 1280×720.
- Pełnoekranowa mapa bez osobnego czarnego paska sterowania.
- Trasa wrogów prowadzi od lewej do prawej.
- HUD i przyciski wież są półprzezroczystymi nakładkami na mapie (CanvasLayer).
- Zachowanie proporcji elementów; responsywne rozmieszczenie interfejsu.
- Docelowy styl: realistyczne fantasy, hybrydowe zasoby 2D/2.5D.

## Aktualny stan prototypu
- Cztery warianty map z różnymi kolorami i przebiegiem trasy.
- Fale przeciwników: slime, bat, orc, knight i boss.
- Podstawowa ekonomia, życie, nagrody za pokonanie wrogów.
- Cztery typy wież z zasięgiem, wyborem celu i pociskami.
- Budowanie przez wybór ikony i dotknięcie wolnego pola.
- Pływający HUD, pauza i przełączanie map.
- Grafika nadal jest technicznym placeholderem; nie jest finalną oprawą artystyczną.

## Struktura
- `project.godot` — ustawienia projektu, orientacja Android.
- `scenes/main.tscn` — scena startowa.
- `scripts/main.gd` — prototyp planszy i podstawowej mechaniki.
- `.github/workflows/godot-check.yml` — walidacja projektu w Godot headless.

## Weryfikacja
Workflow GitHub Actions wykonuje import/parsowanie projektu i uruchamia scenę w trybie headless. Dopiero zielony wynik potwierdzi walidację przez silnik. Nadal wymagane są testy dotykowe na Androidzie, balans wszystkich fal i eksport APK.

## Następne etapy
1. Odbiór walidacji Godot i naprawa błędów.
2. Uzupełnienie mechanik: ulepszanie, sprzedaż, priorytet celowania, zdolności specjalne, menu i progresja czterech map.
3. Finalne zasoby graficzne map, wież, przeciwników i bossów.
4. Animacje, VFX, dźwięk i optymalizacja.
5. Testy urządzeniowe i produkcyjne podpisanie APK.
