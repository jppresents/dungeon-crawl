# Dungeon Crawl

Action-Dungeon-Crawler in Echtzeit, von oben gesehen, mit generierten Leveln.
Vorbilder: Hades, Diablo und die alten Zeldas (Game Boy, SNES).

**Stand:** Meilenstein 2 steht in erster, abgenommener Version. Am Kampfgefühl
aus Meilenstein 1 wird parallel weiter gefeilt.

- **Kampfgefühl** wird im Testraum abgestimmt (`game/levels/combat_room.gd`).
- **Dungeon-Generierung** ist in der ersten Version abgenommen
  (`game/levels/dungeon/`): zusammenhängende Räume, Schlüssel und Schlösser,
  Miniboss, Boss, Portal, Karte. Zwanzig Tiers, 5 bis 16 Räume lang, werden immer schwerer. Überlegungen und Aufbau:
  [docs/level-generation.md](docs/level-generation.md).
- **Hub-Welt** (`game/levels/hub/`): Hier beginnt das Spiel, wählt man Waffe und Tier, und
  hierher führt jeder Dungeon zurück. Siege machen dauerhaft stärker, siehe
  [docs/progression.md](docs/progression.md).
- Das Startmenü führt in den Hub und in den Testraum.

Veröffentlicht wird `main` unter <https://jppresents.github.io/dungeon-crawl/>,
offene Branches als Vorschau unter
<https://jppresents.github.io/dungeon-crawl/vorschau/>.

## So lesen wir die Dokumente

- **Entschieden**: vom Projektinhaber festgelegt. Nur nach Rücksprache ändern.
- **Vorschlag**: Arbeitshypothese, noch nicht bestätigt.

Alles, was noch zu tun oder zu klären ist, steht nur in [todo.md](todo.md), nicht in
den Themendokumenten. Erledigtes und Geklärtes fliegt dort raus.

Wird etwas entschieden, wandert es im selben Commit nach "Entschieden".
Details stehen nur im Themendokument, hier steht nur der Überblick.

| Thema | Dokument |
|---|---|
| Levelgenerierung | [docs/level-generation.md](docs/level-generation.md) |
| Karte und ihre Symbole | [docs/map.md](docs/map.md) |
| Kampf, Rolle und Rennen, Waffen, Gegner und Bosse | [docs/combat.md](docs/combat.md) |
| Fähigkeiten | [docs/abilities.md](docs/abilities.md) |
| Fortschritt, Tod, Beute | [docs/progression.md](docs/progression.md) |
| Grafik | [docs/assets.md](docs/assets.md) |
| Sound: Erzeugung, Regler, Überarbeiten | [docs/sound.md](docs/sound.md) |
| Handy, Web, Veröffentlichung | [docs/platform.md](docs/platform.md) |

## Entschieden

- Arbeitstitel: "Dungeon Crawl"
- Echtzeit-Action
- Vorerst nur Einzelspieler
- Engine: Godot
- Mobile first im Browser, zunächst als Versuch
- Öffentliches Repo, Veröffentlichung über GitHub Pages
- Grafik: Pixel-Art zum Start. Ein späterer Stilwechsel muss möglich bleiben.
- Thema und Stil: "Lebendige Ruine", siehe [docs/assets.md](docs/assets.md)
- Level werden generiert: erst als Baum geplant, dann zusammenhängend gebaut
- Tod setzt den Fortschritt nicht zwingend zurück

## Vorschlag: Technik

- Godot 4.8, GDScript mit statischen Typen
- Compatibility-Renderer: genügt für 2D und läuft auch in der Cloud-Umgebung
- Interne Auflösung 480x270 im Querformat. Breitere Handys sehen seitlich mehr.
- **Logik und Darstellung trennen.** Schaden, Zustände und Trefferflächen hängen
  nie von Sprites oder Animationsbildern ab. So bleibt der Grafikstil austauschbar.
- **Inhalte als Daten.** Gegner, Fähigkeiten, Items und Räume sind Godot-Resources
  (`.tres`) oder Szenen, keine Sonderfälle im Code.
- **Zufall nur mit Seed.** Generierung und Beute nutzen eigene
  `RandomNumberGenerator`-Instanzen, damit sich jeder Level reproduzieren lässt.

Struktur:

```
game/
  core/       Zustände, Schaden, Speichern
  actors/     Spieler, Gegner
  abilities/  Spezialfähigkeiten der Waffen
  levels/     Testraum, in dungeon/ Generator und Räume, in hub/ die Hub-Welt
  sound/      Spielt Klänge zu Kampf, Figuren und Menü
  ui/
  web/        Browser-Anbindung
  assets/     Sprites, Tilesets, Sound
  tests/      Automatische Tests, nicht im Export
tools/        Skripte für Veröffentlichung und Sprites
```

## Vorschlag: Meilensteine

1. **Spielgefühl**: ein Testraum, Bewegung, Angriff, Ausweichen, ein Gegner.
   Nur Platzhaltergrafik, spielbar auf dem Handy über einen Link.
   Weiter geht es erst, wenn sich das gut anfühlt.
2. **Ein Dungeon**: generierter Level mit Start, Räumen, Türen und Ausgang
3. **Spielschleife**: Beute, Tod, Rückkehr, Speichern
4. **Vielfalt**: mehr Fähigkeiten, Gegner, Raumtypen und ein Boss
5. **Look**: echte Grafik, Effekte, Sound

## Testen

- Logik: `godot --headless --path game --fixed-fps 60 --script res://tests/run_tests.gd`
  (nach neuen Dateien vorher einmal `godot --headless --path game --import`).
  Den Generator und ganze Durchläufe prüft `run_dungeon_tests.gd` auf dieselbe Art.
  Das Verhalten der einzelnen Gegner prüft `run_enemy_tests.gd`, das der Bosse
  `run_boss_tests.gd`, die Spezialfähigkeiten `run_special_tests.gd`, die Hub-Welt `run_hub_tests.gd`. Mit `-- test_name` läuft dort nur ein Test, so geht es parallel.
  Alles läuft auch vor jeder Veröffentlichung.
- Optik: Screenshots über `xvfb-run` mit `--rendering-driver opengl3`
  (in der Cloud-Umgebung mit Godot 4.8 ausprobiert, rendert in Software)
- Web-Version: Export in Chromium mit Handy-Emulation und Touch-Eingaben
- Spielgefühl und Bildrate: nur durch den Projektinhaber am eigenen Handy
