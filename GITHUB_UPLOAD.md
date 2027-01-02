# Dogranie plików binarnych na GitHub (gałąź feature/painted-fantasy-prototype)

Narzędzie pusha Muse obsługuje tylko pliki tekstowe (UTF-8), więc pliki
binarne PNG i WAV trzeba wgrać ręcznie przez stronę GitHuba. Pliki `.import`
już są na gałęzi — wgrywasz tylko same PNG i WAV, bez zmiany nazw.

Po wgraniu wszystkich plików CI na PR #10 powinno przejść na zielono
i dopiero wtedy można mergować PR do `main`.

## 1. Grafiki PNG (14 plików) -> assets/painted/

Link uploadu na właściwą gałąź i do właściwego folderu:
https://github.com/sopel93/pixel-obrona/upload/feature/painted-fantasy-prototype/assets/painted

Wgraj te pliki:

- castle.png
- enemy_bat.png
- enemy_boss.png
- enemy_knight.png
- enemy_orc.png
- enemy_slime.png
- map_laka.png
- map_las.png
- map_lodowa.png
- map_pustynia.png
- tower_archer.png
- tower_bolt.png
- tower_cannon.png
- tower_frost.png

Na dole strony wpisz opis commita, np. `Add painted PNG assets`, i kliknij
**Commit changes**.

## 2. Dźwięki WAV (19 plików) -> assets/audio/

Link uploadu:
https://github.com/sopel93/pixel-obrona/upload/feature/painted-fantasy-prototype/assets/audio

Wgraj te pliki:

- boss_die.wav
- defeat.wav
- enemy_die.wav
- error.wav
- explosion.wav
- hit.wav
- leak.wav
- music_loop.wav
- place.wav
- sell.wav
- shoot_archer.wav
- shoot_bolt.wav
- shoot_cannon.wav
- shoot_frost.wav
- spec_choose.wav
- ui_click.wav
- upgrade.wav
- victory.wav
- wave_start.wav

Opis commita, np. `Add audio WAV assets`, i **Commit changes**.

Jeśli link do `assets/audio` nie zadziała (folder jeszcze nie istnieje na
gałęzi), otwórz gałąź
https://github.com/sopel93/pixel-obrona/tree/feature/painted-fantasy-prototype/assets
i użyj **Add file -> Upload files**, przeciągając cały folder `audio`
z plikami WAV (GitHub zachowa strukturę folderu).

## 3. Workflow CI (5 nowych kroków testów)

Narzędzie pusha nie ma też uprawnienia do plików workflow, więc dopisz
ręcznie na końcu pliku `.github/workflows/godot-check.yml` na tej gałęzi:
https://github.com/sopel93/pixel-obrona/edit/feature/painted-fantasy-prototype/.github/workflows/godot-check.yml

Doklej na końcu (po kroku „Run mechanics regression tests"):

```yaml
      - name: Run menu and map selection regression tests
        run: timeout 60s godot --headless --path . --script res://tests/test_menu_maps.gd
      - name: Run progress save regression tests
        run: timeout 60s godot --headless --path . --script res://tests/test_progress.gd
      - name: Run tower specialization regression tests
        run: timeout 60s godot --headless --path . --script res://tests/test_specializations.gd
      - name: Run audio regression tests
        run: timeout 60s godot --headless --path . --script res://tests/test_audio.gd
      - name: Run perk and balance regression tests
        run: timeout 60s godot --headless --path . --script res://tests/test_perks.gd
```

Zapisz przez **Commit changes**. Bez tego kroku CI przejdzie, ale nie będzie
uruchamiać 5 nowych testów (menu/mapy, zapis postępu, specjalizacje, audio,
perki i balans).

## 4. Po wgraniu

1. Otwórz PR #10: https://github.com/sopel93/pixel-obrona/pull/10
2. Poczekaj, aż check `validate` przejdzie na zielono.
3. Daj znać Muse — Muse zweryfikuje komplet plików i zielone CI
   i zmerguje PR do `main`.
