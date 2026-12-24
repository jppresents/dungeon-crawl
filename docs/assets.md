# Grafik

Sound steht in [sound.md](sound.md).

## Entschieden

- Pixel-Art zum Start, späterer Wechsel möglich
- Thema und Stil "Lebendige Ruine", wie unten beschrieben
- Der Spieler trägt seine Hauptwaffe sichtbar und schlägt damit zu
- Weiches Licht ohne sichtbare Ringe
- Alles Sichtbare kommt aus Sprites, Ausnahmen siehe unten

## Lebendige Ruine

Umgesetzt in Testraum und Dungeon.

- **Thema**: Ein kleiner Golem mit glühendem Kern erkundet eine uralte
  Maschinenfestung, die sich selbst umbaut. Nach dem Tod wird er neu zusammengesetzt.
- **Stil**: einfache, klare Formen in dunkler Umgebung. Kräftige Farben leuchten
  und haben feste Bedeutung: Gold ist der Spieler, Rot ist Gefahr, Türkis die Ruine.
- **Figuren aus starren Teilen**: Das Spiel verschiebt Kopf, Rumpf, Fäuste und Füße
  selbst. Das erspart Einzelbild-Animationen, und Figuren können zerfallen.
- **Teleport**: Der Golem löst sich von oben nach unten auf. Die Kante glüht in der Farbe
  des Portals, seine Pixel steigen in den eigenen Farben auf und verblassen. Im letzten
  Viertel wird das Bild schwarz. Beim Erscheinen läuft es rückwärts. Shader:
  `warp.gdshaderinc` neben dem Spieler.
- **Waffen**: beim Laufen geschultert, Schläge abwechselnd von links und rechts. Dolche,
  Bogen und Armbrust zeigen nach vorn. Alle sind in 32 Richtungen vorgezeichnet, statt
  im Spiel gedreht zu werden.
- **Ebenen der Waffen**: Er trägt sie in der rechten Hand. Nach rechts liegen sie deshalb
  vor dem Körper, geschulterte nach links dahinter. Nach oben liegen geschulterte auf
  dem Rücken, Bogen und Armbrust hinter dem Körper. Die Hand liegt immer über der Waffe.
- **Waffen am Boden** haben eigene Sprites (`on_floor()` in `make_sprites.py`) und sind
  alle ungefähr gleich groß. Die Dolche liegen gekreuzt. Dazu gehört je ein Umriss für den Hub.
- **Hub**: Waffen liegen auf flachen Steinplatten. Nur was man nehmen kann, schwebt und leuchtet.
  Die Übungspuppe ist aus mattem Sackleinen, damit sie weder Gegner noch Beute gleicht.
- **Boden**: Fugen liegen immer rechts und unten an der Platte, deshalb Platten nie
  spiegeln. Risse und Moos liegen als eigene Ebene darüber.
- **Mauerwerk**: `masonry.gd` zeichnet Boden, Mauern und Säulen, `runes.gd` Siegel und
  Lampen, beide für Testraum und Dungeon. Neue Säulengrößen in Raumvorlagen brauchen
  einen Eintrag in `PILLAR_RADII` in `tools/make_sprites.py`.
- **Hindernisse**: Innenwände und Brüstungen setzt `wall_block.gd` in jeder Größe aus Oberseite
  und Front zusammen, breite Wände tragen ein glühendes Zeichen. Stehende
  Lampen leuchten türkis. Sie sollen nicht aussehen wie etwas zum Einsammeln, deshalb
  keine Kristalle. Alles zeichnen `inner_wall()` und `lantern()` in `tools/make_sprites.py`.
- **Dungeon**: Raumarten haben einen eigenen Bodenton und ein eigenes Siegel. Licht fällt
  nur durch Türen in Nachbarräume. Gitter sind türkise Energiestäbe, Schlösser tragen
  die Farbe ihres Schlüssels, Heilung ist ein goldener Kern statt eines Herzens.
- **Licht**: Der Kern des Golems beleuchtet den Raum, Säulen werfen Schatten.
  Gegner glühen vor dem Angriff auf und bleiben auch im Schatten sichtbar.
- **Stufen der Gegner**: `enemy_material.gdshader` färbt die Sprites nach der Lebensstufe
  um, ein Teil der eigenen Farbe bleibt. Dornen und Hörner sitzen an einzelnen Teilen und
  machen jede Bewegung mit. Neue Teile bekommen ihre in `tools/make_spike_sprites.py`, das
  nach den anderen Skripten läuft und Bild und Tabelle (`game/actors/spikes.gd`) erzeugt.
- **Effekte** (`game/actors/effects/effect.gd`): Explosionen bei Mörser, Kernsprenger und der
  Boss-Fähigkeit "Explosion", Staub bei Nahkampfschlägen der Gegner, und ihre Kugeln
  zerplatzen. Die Pfeile des Spielers nicht. Beim Rennen staubt jeder Schritt dezent, beim
  Abstoßen zur Rolle stieben einmal mehrere Wölkchen nach hinten weg. Feuer leuchtet rot, Rauch und Staub sind grau
  und liegen im Licht der Szene. Bei Angriffen bleibt alles ungefähr in der Trefferfläche, damit nichts
  gefährlicher aussieht, als es ist. Die Wölkchen zeichnet `puffs()` in `tools/make_sprites.py`.
- **Echte Pixel**: Die Welt wird in 480x270 gezeichnet und dann vergrößert
  (`pixel_screen.gd`), die Bedienelemente liegen scharf darüber.

`python3 tools/make_sprites.py` erzeugt die Sprites in `game/assets/`, die Teile der
meisten Gegner kommen aus `tools/make_enemy_sprites.py`, die der Bosse in beiden Größen aus
`tools/make_boss_sprites.py`. Farben und
Lichter stehen in `game/core/glow.gd`. Das Logo mit dem Golem für den Ladebildschirm und
den Rahmen des Ladebalkens zeichnet `tools/make_logo.py`.

### Sprites statt Formen

Bögen und schräge Linien aus dem Code wirken nur in der groben Spielwelt pixelig,
in Anzeige und Karte sind sie glatt. Deshalb zeichnet `game/core/pixel_art.gd` Sprites auf
ganze Pixel. Leuchtendes ist im Bild weiß und bekommt seine Farbe aus `glow.gd`.
Neue Siegelgrößen brauchen einen Eintrag in `SEAL_RADII`.

Weiter im Code gezeichnet:

- **Angriffe**: Warnflächen, Schwertspur und Ziellinie. Sie folgen stufenlos Richtung und
  Reichweite aus den Angriffsdaten und zeigen so genau, wo es trifft.
- **Gerade Rechtecke**: Umrisse, Schatten unter Mauern, Leitungen, Augen, Funken,
  Lebensbalken, Rahmen und Gänge der Karte.

### Schrift

Zwei selbst gezeichnete Pixelschriften, `python3 tools/make_fonts.py` erzeugt sie:

- **Meißel**: kleine Texte in Anzeige, Touch-Knöpfen und Testraum.
- **Quader**: nur Großbuchstaben, für das Startmenü. Große Meldungen nutzen ihn als
  Golemstein mit glühenden Rissen, gold bei Erfolg, rot bei Niederlage.

Knöpfe bekommen ihre Schrift aus `game/ui/theme.tres`, selbst gezeichnete Texte aus
`game/ui/fonts.gd`. Jede Schrift hat genau eine Größe. Andere Größen und fehlende
Zeichen ergänzt man im Skript.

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
