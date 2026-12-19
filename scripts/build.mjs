// Kopiuje pliki gry do katalogu www, który Capacitor pakuje do aplikacji.
import { cpSync, mkdirSync, rmSync, existsSync } from 'node:fs';

rmSync('www', { recursive: true, force: true });
mkdirSync('www', { recursive: true });

for (const f of ['index.html', 'src', 'assets']) {
  if (existsSync(f)) cpSync(f, `www/${f}`, { recursive: true });
}
console.log('Gotowe: www/');
