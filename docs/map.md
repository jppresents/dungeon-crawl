# Karte

Umgesetzt in `game/ui/dungeon_map.gd`. Klein oben rechts, mit M oder durch
Antippen groß. Die große Karte hält das Spiel an, die nächste Eingabe schließt sie.

`./start.sh map` startet mit vollständig bekannter, offener Karte,
`./start.sh map 25` mit der von Level 25, `./start.sh map 25 7` mit der in Tier 7.

## Entschieden

- **Symbole sind die Grafiken aus dem Spiel**, bis zu 1,5-fach vergrößert (abgerundet auf
  ganze Bildschirmpixel, damit sie sauber bleiben). Für die Karte
  werden keine eigenen Symbole gezeichnet.
- Symbole erscheinen nur auf der großen Karte und nur in Räumen, in denen der
  Spieler schon war.
- **Räume**: Hintergrund ist der gekachelte Boden des aktuellen Tilesets in
  Originalgröße, nicht vergrößert wie die Symbole, und abgedunkelt.
- **Rahmen**: Jeder Raum hat einen, der aktuelle weiß, alle anderen grau.

| Inhalt | Symbol | Sichtbar |
|---|---|---|
| Miniboss, Boss | sein Kopf mit leuchtenden Augen | immer, besiegt blass und ohne Glühen |
| Schlüssel | der Schlüssel in seiner Farbe | bis er eingesammelt ist |

## Neue Rauminhalte

Soll etwas Neues auf die Karte (Händler, Rätsel, Items):

1. Zeichnen in eine statische Funktion der Spielgrafik legen, um den Ursprung
   herum, und im Spiel wie auf der Karte dieselbe aufrufen. Vorbilder:
   `Pickup.draw_key` und `BossView.draw_portrait`.
   Texturen in der Karte per `preload` festhalten, sonst erscheinen weiße Flächen.
   Figuren und Gegenstände immer als Sprite aus `tools/make_sprites.py`. Bögen und
   schräge Linien wirken nur in der Spielwelt pixelig, auf der Karte sind sie glatt.
2. In `DungeonMap._draw_icon` aufrufen. Position und Vergrößerung sind dort gesetzt.
3. Platz im Raum: höchstens 40x24 Pixel in Originalgröße. Bisher hat jeder Raum
   höchstens ein Symbol, für mehrere fehlt noch eine Anordnung.
4. Tabelle oben und `test_map_marks_known_things` ergänzen.

Ein neues Tileset wirkt von selbst, solange `Masonry.draw_floor` den Boden zeichnet.

## Vorschlag

- Der Bodenton der Raumart gilt auch auf der Karte, unbesuchte Räume sind dunkler.
- Die kleine Karte bleibt bei einfachen Farbflächen, Kacheln wären dort nur Rauschen.
- Sehr hohe Level (ab 6 Zeilen, vor allem in hohen Tiers) verkleinern Räume und Symbole etwas.
