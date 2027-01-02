# Pixel Obrona — checklista publikacji Google Play

Stan na 2027-01-01, wersja 0.8.0 (versionCode 13), silnik Godot 4.8-stable.
Nic nie zostało opublikowane ani opłacone. Legenda: [x] gotowe, [ ] do zrobienia,
(W) = musi zrobić Wojtek osobiście (konto, płatność, dane, decyzje).

## 1. Build techniczny

- [x] Target API 36 (Android 16) — wymagane dla nowych aplikacji i aktualizacji
  w Google Play od 2026-08-31. Zweryfikowane `aapt dump badging` na APK 0.8.0.
- [x] Format AAB (Android App Bundle) — wymagany dla nowych aplikacji w Play;
  zbudowany przez Gradle build Godota, podpisany release keystorem (upload key).
- [x] Pakiet `com.sopel93.pixelobrona`, arm64-v8a, minSdk 24 (Godot 4.8;
  wcześniej 21 — telefony z Androidem starszym niż 7.0 nie zainstalują gry).
- [x] Ikona adaptacyjna (foreground/background 432×432, `icon_foreground.svg`
  i `icon_background.svg`) ustawiona w presetach eksportu.
- [ ] (W) Test APK 0.8.0 na telefonie (instaluje się jako aktualizacja 0.7.0,
  ten sam debug keystore; postęp powinien zostać). Sprawdzić: menu, jedna mapa,
  dźwięk, zapis postępu po restarcie aplikacji.
- [ ] Uwaga: wersja z Play (podpisana release) nie zainstaluje się na wersję
  debug na tym samym telefonie bez odinstalowania debug — postęp lokalny
  wtedy przepada (brak chmury). To normalne przy przejściu na Play.

## 2. Klucz podpisujący (release keystore) — KRYTYCZNE

- [x] Wygenerowany poza repo: `~/workspace/tools/keystores/pixel-obrona-release.keystore`
  (alias `pixel-obrona`, RSA 4096, ważny do 2054). Hasło w osobnym pliku
  `~/workspace/tools/keystores/pixel-obrona-release-password.txt` (chmod 600).
  Hasła nie ma w repo ani w tym pliku.
- [ ] (W) **Zrób kopię zapasową keystore i pliku z hasłem poza tym komputerem**
  (np. menedżer haseł + pendrive/dysk). Utrata klucza = brak możliwości
  publikowania aktualizacji tej aplikacji w Play. Przy włączonym Play App
  Signing ten klucz jest tylko „upload key" i Google może go zresetować na
  wniosek właściciela konta, ale nie polegaj na tym.
- [ ] (W) Przy pierwszym uploadzie włącz Play App Signing (domyślne) i zapisz
  odciski certyfikatów z Play Console.

## 3. Konto dewelopera

- [ ] (W) Konto Google Play Developer: jednorazowa opłata 25 USD, weryfikacja
  tożsamości, dane kontaktowe. Nic nie zostało założone ani opłacone.
- [ ] (W) Nowe konto osobiste (założone po 2023-11-13): przed publikacją
  publiczną wymagany test zamknięty — co najmniej 12 testerów zapisanych
  (opt-in) przez 14 kolejnych dni, potem wniosek o dostęp do produkcji.
  Zaplanuj min. 3 tygodnie i zbierz 12+ osób z kontami Google z wyprzedzeniem.
- [ ] (W) Profil płatności / podatki — tylko jeśli gra ma być płatna albo
  z mikropłatnościami (obecnie darmowa, bez reklam i zakupów).

## 4. Karta aplikacji (store listing) PL

- [ ] Nazwa (max 30 znaków): „Pixel Obrona".
- [ ] Krótki opis (max 80 znaków) — propozycja: „Malowane tower defense:
  broń zamku przed falami potworów na 4 mapach."
- [ ] Pełny opis (max 4000 znaków) — szkic w sekcji 7, do akceptacji (W).
- [x] Ikona listingu 512×512 PNG wygenerowana lokalnie w `build/play-assets/`
  (poza repo, bo `build/` jest w .gitignore).
- [x] Feature graphic 1024×500 (szkic) w `build/play-assets/` — (W) zaakceptuj
  albo poproś o inną.
- [x] Zrzuty telefonu 2160×1080 (proporcje 2:1, limit Play) w `build/play-assets/`:
  menu, Łąka (wybór perka), Pustynia i Lodowa twierdza (4 szt., Play wymaga
  min. 2, zalecane 4–8).
- [ ] Kategoria: Gry → Strategiczne (tower defense). Tagi wg uznania.
- [ ] (W) E-mail kontaktowy do listingu (publiczny).

## 5. Prywatność i deklaracje (App content)

- [x] Gra nie zbiera danych: brak sieci (nie ma HTTPRequest/WebSocket ani SDK
  analityki/reklam), brak kont, postęp zapisuje się tylko lokalnie
  (`user://progress.cfg`). Potwierdzone przeglądem kodu 2026-12-31.
- [ ] (W) Polityka prywatności: wymagana mimo braku zbierania danych —
  publiczny URL (nie PDF) podany w Play Console i dostępny w aplikacji.
  Szkic tekstu w sekcji 8; (W) opublikuj go pod własnym adresem
  (np. GitHub Pages) i dodaj link w grze (menu) przed wysyłką do recenzji.
- [ ] Formularz Data safety: „nie zbieramy ani nie udostępniamy danych".
- [ ] Deklaracja reklam: brak reklam. Zakupy w aplikacji: brak.
- [ ] Klasyfikacja wiekowa (kwestionariusz IARC): przemoc fantasy wobec
  potworów, bez krwi — spodziewana kategoria ok. PEGI 7 / Everyone 10+,
  ostatecznie decyduje kwestionariusz (W wypełnia zgodnie z prawdą).
- [ ] Grupa docelowa: nie kierowana do dzieci (13+), chyba że (W) zdecyduje
  inaczej — wtedy dochodzą wymogi Families Policy.

## 6. Ścieżka wydania

- [ ] Upload AAB 0.8.0 najpierw na test wewnętrzny/zamknięty, nie od razu
  na produkcję. Każdy kolejny upload = wyższy versionCode.
- [ ] Test zamknięty 12 testerów / 14 dni (jeśli dotyczy konta, pkt 3),
  zbieranie uwag, poprawki.
- [ ] Wniosek o produkcję, recenzja Google, publikacja etapowa (staged rollout).

## 7. Szkic pełnego opisu PL (do akceptacji)

Broń zamku przed falami potworów w malowanej grze tower defense!

Pixel Obrona to ręcznie malowane fantasy tower defense na telefon. Stawiaj
wieże wzdłuż krętych dróg, ulepszaj je i wybieraj specjalizacje, a co dwie
fale dobieraj perki wzmacniające obronę. Cztery mapy — słoneczna Łąka,
mroczny Las, Pustynia przy oazie i Lodowa twierdza — każda z własną trasą,
falami i bossem na końcu.

- 4 mapy kampanii (8–14 fal), odblokowywane po kolei, gwiazdki i rekordy
- 4 wieże: Łucznik, Armata, Mróz i Piorun, każda z 2 specjalizacjami na 3. poziomie
- Perki co 2 fale: wybierasz 1 z 3 wzmocnień
- Potwory o różnych cechach: szybkie nietoperze, pancerni rycerze,
  dzielące się bloby, leczący szamani i bossowie
- Prędkość gry x1/x2/x3, pauza, zapis postępu na urządzeniu
- Bez reklam, bez zakupów, bez konta — gra działa w pełni offline

Czy Twoja obrona wytrzyma do ostatniej fali?

## 8. Szkic polityki prywatności PL (do opublikowania przez Wojtka)

Polityka prywatności gry Pixel Obrona (stan na 2026-12-31)

Gra Pixel Obrona nie zbiera, nie przechowuje na serwerach ani nie udostępnia
żadnych danych osobowych. Nie zawiera reklam, analityki ani zakupów.
Postęp gry i ustawienia zapisują się wyłącznie lokalnie na urządzeniu
gracza i są usuwane wraz z odinstalowaniem aplikacji. Gra działa offline
i nie łączy się z internetem.
Kontakt: [e-mail Wojtka do uzupełnienia].
