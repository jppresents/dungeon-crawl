# Grafik und Sound

## Entschieden

- Pixel-Art zum Start, späterer Wechsel möglich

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

- Referenz: eher Game Boy (wenige Farben) oder SNES (farbig, detailliert)?
- Eigene Grafik oder fertiges Paket als Ziel?
- Ist KI-erzeugte Grafik in Ordnung?
- Musik und Soundeffekte: Quelle und Stil?
