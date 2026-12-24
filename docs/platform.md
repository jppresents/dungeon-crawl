# Handy, Web und Veröffentlichung

## Entschieden

- Mobile first im Browser, zunächst als Versuch
- Öffentliches Repo, Veröffentlichung über GitHub Pages
- Auf dem Handy läuft das Spiel nur im Querformat und im Vollbild. Sonst pausiert es.

### Startsperre

`game/web/gate.js` zeigt den Hinweis, `start_gate.gd` pausiert das Spiel.
Kann der Browser kein Vollbild, genügt das Querformat. Am Desktop gibt es keine Sperre.

Sie ist HTML, weil Browser Vollbild nur direkt aus einem Tipp erlauben. Damit sie wie das
Hauptmenü aussieht, sind Schrift und Knopf fertige Bilder in `game/web/`.
`python3 tools/make_gate.py` zeichnet sie. Ändert sich ein Text, die Schrift oder der
Knopf des Spiels, neu aufrufen.

### iPhone und iPad ohne Browser-Vollbild

Vom Projektinhaber auf iPhone und iPad geprüft, im Browser und vom Home-Bildschirm.

Wischen nach unten beendet dort das Vollbild, also auch der Joystick. Eine Seite kann das
nicht abschalten ([MDN](https://developer.mozilla.org/en-US/docs/Web/API/Element/requestFullscreen#browser_compatibility)).
`gate.js` fordert auf diesen Geräten deshalb nie Vollbild an:

- **Im Browser**: Ein Tipp auf "Im Browser spielen" startet mit Browserleiste.
- **Vom Home-Bildschirm** (Teilen > Zum Home-Bildschirm): läuft ohne Browserleiste, ohne
  Startknopf. Das Symbol `app_icon.png` zeichnet `tools/make_logo.py`.
- Die App hat einen eigenen Speicher, [getrennt von Safari](https://webkit.org/tracking-prevention/).
  Ein Spielstand aus dem Browser ist dort nicht da, und jede hinzugefügte Vorschau
  beginnt ebenfalls neu.

## Machbarkeit

Geprüft mit Godot 4.8 und einer Testszene (Joystick, Angriffsknopf) in Chromium
mit Handy-Emulation:

- Web-Export ohne Threads startet, braucht also keine besonderen Server-Header
  und läuft auf einfachem statischem Hosting
- Zwei Finger gleichzeitig (laufen und angreifen) funktionieren
- Der Download der leeren Engine ist komprimiert knapp 10 MB groß
  (unkomprimiert 32 MB)

Auf iPad (Safari) und Android geprüft: Licht und erster Schlag in Ordnung.

### Eigenheiten im Browser

- **Licht auf iPad und iPhone**: Kann das Gerät Float-Texturen nicht linear filtern
  (`OES_texture_float_linear`), liest Godot überall Schatten und das Licht des Golems
  fehlt. Ein Skript in `html/head_include` (`game/export_presets.cfg`) bringt Godot dann
  dazu, eine RGBA8-Textur zu nehmen.
- **Ruckler beim ersten Mal**: Shader werden erst beim ersten Zeichnen übersetzt.
  `game/core/warm_up.gd` zeichnet deshalb beim Levelstart alles einmal unsichtbar.
  Neue Shader und Zeichenbefehle dort ergänzen.

### Laden

- **Beim Start** läuft Godots eigener Balken, während der Browser Engine und Spiel
  herunterlädt. Das Hauptmenü braucht danach keinen eigenen, es ist in rund 20 ms da.
  Bild und Farbe stehen unter `boot_splash` in `project.godot`, das Aussehen des Balkens
  in `html/head_include` (`game/export_presets.cfg`).
- **Vor Dungeon und Testraum** steht `game/ui/loading_screen.gd`. Er lädt alle Dateien der
  Level, baut den Level auf, wartet auf `warm_up.gd` und blendet dann von Schwarz auf.
  Nach dem Tod geht es ohne Balken weiter, weil dann schon alles geladen ist.

## Vorschlag: Steuerung

- Linker Daumen: Joystick, der dort erscheint, wo man aufsetzt
- Rechter Daumen: Angriff, Ausweichen, höchstens zwei Fähigkeiten
- **Zielhilfe**: Angriffe gehen auf den nächsten Gegner grob in Laufrichtung,
  sonst in Blickrichtung
- Tastatur und Gamepad laufen über dieselben Eingabeaktionen mit

Folgen für das Spiel: gut lesbare Figuren, deutliche Ankündigung von Angriffen,
kurze Dungeons und Speichern nach jedem Raum, weil der Browser die Seite
jederzeit beenden kann.

## Veröffentlichung

`.github/workflows/pages.yml` exportiert bei jedem Push auf `main` und
veröffentlicht unter <https://jppresents.github.io/dungeon-crawl/>.

Offene Branches `claude/<name>` sind als Vorschau spielbar unter
`https://jppresents.github.io/dungeon-crawl/vorschau/<name>/`, die Übersicht
liegt unter <https://jppresents.github.io/dungeon-crawl/vorschau/>. Jeder Push
auf so einen Branch aktualisiert sie nach bestandenen Tests. Ist der Branch
in `main` oder gelöscht, verschwindet sie beim nächsten Lauf.
Zuständig ist `tools/build_pages.sh`.

Die Versionsnummer ist die Nummer des CI-Laufs und steht im Spiel oben links.
`tools/version_web.py` sorgt dafür, dass normales Öffnen oder Neuladen immer
die neueste Version bringt, obwohl GitHub Pages Dateien zehn Minuten cachen lässt.

Einmalig nötig: Repo öffentlich stellen und unter Settings > Pages als Quelle
"GitHub Actions" wählen.
