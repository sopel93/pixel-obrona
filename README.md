# Pixel Obrona

Pixelartowa gra tower defense po polsku. Stawiasz wieże (łucznik, armata, mróz, piorun) obok ścieżki i odpierasz fale potworów w czterech krainach.

Gra to zwykły HTML/JS (`index.html`), opakowany w aplikację na Androida przez [Capacitor](https://capacitorjs.com/).

## Uruchomienie lokalnie

Grę w przeglądarce otworzysz po prostu plikiem `index.html`.

Budowa aplikacji na Androida (wymaga Node 20+, Java 21 i Android Studio):

```bash
npm install
npm run android:add     # raz, tworzy katalog android/
npm run android:sync    # po każdej zmianie w grze
npm run android:open    # otwiera projekt w Android Studio
```

W Android Studio: Build → Build APK(s), albo uruchom na telefonie z włączonym debugowaniem USB.

## Plan

- [ ] Podział kodu na moduły (wieże, wrogowie, poziomy, UI)
- [ ] Menu główne, ustawienia, zapis gry
- [ ] Zapis w pamięci aplikacji (plugin Preferences) zamiast localStorage
- [ ] Ikona, ekran startowy, podpisana wersja do Google Play
- [ ] Nowa zawartość (wieże, poziomy, wrogowie)
