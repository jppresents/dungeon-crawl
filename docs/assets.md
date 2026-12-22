# Grafik und Sound

## Entschieden

- Pixel-Art zum Start, späterer Wechsel möglich

## Vorschlag: Lebendige Ruine

Als Versuch im Testraum umgesetzt, noch nicht entschieden.

- **Thema**: Ein kleiner Golem mit glühendem Kern erkundet eine uralte
  Maschinenfestung, die sich selbst umbaut. Nach dem Tod wird er neu zusammengesetzt.
- **Stil**: einfache, klare Formen in dunkler Umgebung. Kräftige Farben leuchten
  und haben feste Bedeutung: Gold ist der Spieler, Rot ist Gefahr, Türkis die Ruine.
- **Figuren aus starren Teilen**: Das Spiel verschiebt Kopf, Rumpf, Fäuste und Füße
  selbst. Das erspart Einzelbild-Animationen, und Figuren können zerfallen.
- **Licht**: Der Kern des Golems beleuchtet den Raum, Säulen werfen Schatten.
  Gegner glühen vor dem Angriff auf und bleiben auch im Schatten sichtbar.
- **Echte Pixel**: Die Welt wird in 480x270 gezeichnet und dann vergrößert
  (`pixel_screen.gd`), die Bedienelemente liegen scharf darüber.

`python3 tools/make_sprites.py` erzeugt alle Sprites in `game/assets/`. Farben und
Lichter stehen in `game/core/glow.gd`.

## Vorschlag: Vorgaben

- Kacheln 16x16, Spieler und normale Gegner etwa 16x24, Bosse größer
- Vier Blickrichtungen, links und rechts gespiegelt
- Eine feste gemeinsame Farbpalette
- PNG mit Transparenz, Filter "Nearest"
- Namen: `<kategorie>_<name>_<animation>_<richtung>.png`,
  zum Beispiel `enemy_slime_walk_down.png`

### Woher die Assets kommen

1. **Platzhalter**: einfache Formen, per Skript erzeugt. Genügt für Meilenstein 1 bis 3.
2. **Freies Paket**: ein einheitliches CC0-Set, zum Beispiel von Kenney
3. **Eigene Grafik**: per Skript, Bild-KI oder von Hand

Charakteranimationen über mehrere Bilder sind der schwierigste Teil. Deshalb
Bild-KI erst mit einer einzelnen Figur testen, bevor wir darauf aufbauen.

### Austauschbarkeit

Jeder Actor hat eine eigene Darstellungsszene. Die Logik meldet nur Zustände wie
`walk`, `attack` oder `hurt`. Ein neuer Stil ersetzt nur diese Szenen.

### Herkunft

Jedes fremde oder KI-erzeugte Asset kommt mit Quelle und Lizenz in
`game/assets/CREDITS.md`.

## Offen

- Bleiben Thema und Stil der lebendigen Ruine?
- Läuft das Licht auf dem Handy flüssig?
- Eigene Grafik oder fertiges Paket als Ziel?
- Ist KI-erzeugte Grafik in Ordnung?
- Musik und Soundeffekte: Quelle und Stil?
