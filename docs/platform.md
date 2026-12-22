# Handy, Web und Veröffentlichung

## Entschieden

- Mobile first im Browser, zunächst als Versuch
- Öffentliches Repo, Veröffentlichung über GitHub Pages
- Auf dem Handy läuft das Spiel nur im Querformat und im Vollbild. Sonst pausiert es.

### Startsperre

`game/web/gate.js` zeigt den Hinweis, `start_gate.gd` pausiert das Spiel.
Kann der Browser kein Vollbild (viele iPhones), genügt das Querformat. Am
Desktop gibt es keine Sperre.

## Machbarkeit

Geprüft mit Godot 4.8 und einer Testszene (Joystick, Angriffsknopf) in Chromium
mit Handy-Emulation:

- Web-Export ohne Threads startet, braucht also keine besonderen Server-Header
  und läuft auf einfachem statischem Hosting
- Zwei Finger gleichzeitig (laufen und angreifen) funktionieren
- Der Download der leeren Engine ist komprimiert knapp 10 MB groß
  (unkomprimiert 32 MB)

Noch nicht geprüft: echte Handys, vor allem Safari auf dem iPhone, und die
Bildrate dort. Das ist das größte Risiko und kommt in Meilenstein 1 zuerst.

### Eigenheiten im Browser

- **Licht auf iPad und iPhone**: Kann das Gerät Float-Texturen nicht linear filtern
  (`OES_texture_float_linear`), liest Godot überall Schatten und das Licht des Golems
  fehlt. Ein Skript in `html/head_include` (`game/export_presets.cfg`) bringt Godot dann
  dazu, eine RGBA8-Textur zu nehmen.
- **Ruckler beim ersten Mal**: Shader werden erst beim ersten Zeichnen übersetzt.
  `game/core/warm_up.gd` zeichnet deshalb beim Levelstart alles einmal unsichtbar.
  Neue Shader und Zeichenbefehle dort ergänzen.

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

## Offen

- Welche Handys müssen mindestens flüssig laufen?
