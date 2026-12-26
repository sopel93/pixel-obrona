# Pixel Obrona — projekt pierwszego pakietu grafiki 2D

**Data:** 2026-12-20  
**Status:** zaakceptowany kierunek A — ręcznie malowane 2D

## Cel
Zastąpić proceduralne kółka i proste kształty pierwszym spójnym zestawem ilustracji, aby gra tower defense była czytelniejsza i miała własną tożsamość fantasy na ekranie Androida.

## Zakres
- 4 wieże: Łucznik, Armata, Mróz, Piorun.
- 8 przeciwników: slime, bat, orc, knight, blob, healer, boss, mini.
- 1 ilustracja zamku jako celu mapy.
- Integracja atlasu w istniejącym `scripts/main.gd`.
- Rejestr assetów, art bible i test importu SVG.
- Zachowanie istniejących danych rozgrywki, ekonomii, zasięgów, obrażeń, fal, ścieżek, HUD-u i interakcji wież.

## Rozważone podejścia
- **A — ręcznie malowane 2D:** wybrane; najmniej złożona integracja i łatwa kontrola proporcji na telefonie.
- **B — hybrydowe 2.5D:** odłożone; większa złożoność oświetlenia i produkcji, bez konieczności na tym etapie.
- **C — proste kształty proceduralne:** pozostawione jedynie jako techniczny fallback; nie spełniają docelowego wyglądu.

## Reguły
- Atlas SVG 1024×432 px, komórki 128×144 px, transparentne tło.
- Wykorzystanie texture-region draw w istniejącej scenie, bez zmian w systemie walki.
- Zachowanie obecnej orientacji Landscape, pełnoekranowej mapy i HUD-u jako nakładki.
- Testy Godot headless sprawdzają import i granice 13 regionów.
- Stara wersja HTML pozostaje nietknięta; PR #9 pozostaje otwarty i niescalony.

## Poza zakresem
Tła i dekoracje wszystkich map, klatkowe animacje, balans, nowa mechanika, eksport APK, zmiany applicationId lub klucza podpisywania.
