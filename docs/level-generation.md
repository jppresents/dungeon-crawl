# Levelgenerierung

**Stand (22.12.2026):** Die erste Version ist vom Projektinhaber abgenommen und
liegt auf `main`. Was noch fehlt, steht in [todo.md](../todo.md).

## Entschieden

- Level werden generiert.
- **Zusammenhängend**: Man läuft durch Türen und kurze Gänge ohne Unterbrechung.
- **Raumarten wie in Zelda-Dungeons**: Nur in Kampfräumen schließen sich die
  Türen, bis alle Wellen besiegt sind. Durchgangs-, Item- und Rätselräume bleiben
  offen, auch wenn dort Gegner sind.
- **Erst planen, dann bauen**: Der Ablauf entsteht als Baum. Er legt fest, welche
  Tür welchen Schlüssel braucht und wo er liegt. Der Schlüssel ist immer vor
  seiner Tür erreichbar.
- Auf halber Strecke wartet ein Miniboss, am Ende der Boss. Wie diese Kämpfe
  ablaufen, klären wir später.
- Zunächst 6 bis 8 Räume. Die Länge bleibt einstellbar.
- Nach dem Tod bleibt der Level gleich, siehe [progression.md](progression.md).

## Überlegungen dahinter

- **Warum erst ein Baum?** Ob ein Schlüssel vor seiner Tür erreichbar ist, lässt
  sich am Baum sicher festlegen. Im fertigen Grundriss müsste man es suchen.
  Schlösser liegen nur auf dem Hauptweg, damit man jeden Schlüssel wirklich braucht.
- **Warum handgebaute Räume?** So bleiben Kämpfe gut spielbar. Der Zufall
  bestimmt Auswahl, Anordnung und Gegner, nicht einzelne Kacheln.
- **Warum eine Gegnersperre in den Türen?** Gegner bleiben in ihrem Raum. So muss ihre
  Wegfindung nur diesen einen kennen.
- **Warum gespiegelte Vorlagen?** Aus einer handgebauten werden bis zu vier Räume, und
  jeder bleibt so gut spielbar wie das Original.
- **Warum liegen Portale neben der Raummitte?** Durch die Mitte führen alle Wege.
  Dort lief der Testspieler ungewollt hinein.
- **Warum löst ein Portal nach der Ankunft nicht gleich wieder aus?** Sonst
  reist man zu leicht aus Versehen zurück. Erst wer es ganz verlassen hat, kann
  es wieder benutzen. Ausprobieren: `./start.sh teleport`.
- **Warum Plan und Szene trennen?** Der Plan lässt sich ohne Spiel über tausende
  Seeds prüfen und später als Seed plus Fortschritt speichern.

## Umgesetzt

Code in `game/levels/dungeon/`. Der Generator liefert reine Daten
(`DungeonLayout`), `dungeon.gd` baut daraus die Szene.

1. **Baum planen**: Hauptweg mit Start, Miniboss und Boss, dazu Abzweigungen
2. **Schlösser setzen**: auf dem Hauptweg, der Schlüssel in einer Abzweigung davor
3. **Platzieren**: jeder Raum auf ein freies Rasterfeld neben seinem Vorgänger.
   Geht das nicht auf, wird mit demselben Zufall neu geplant.
4. **Vorlagen wählen** nach Raumart, zufällig gespiegelt (außer dem Start)
5. **Befüllen**: Wellen, Wachen, Schlüssel, Kerne. Nach dem Miniboss ist es schwerer.

| Datei | Aufgabe |
|---|---|
| `dungeon_generator.gd` | plant Baum, Schlösser, Platz und Inhalt aus Einstellungen und Seed |
| `dungeon_layout.gd`, `room_plan.gd` | der fertige Plan als Daten, samt Lage von Türen und Gängen |
| `dungeon.gd` | baut die Szene, verbindet Räume, Schlösser, Portale, Tod und nächsten Level |
| `dungeon_room.gd` | ein Raum: Wände, Gitter, Wellen |
| `dungeon_run.gd` | was den Tod übersteht: Schlüssel, offene Schlösser, Karte, Miniboss |
| `room_template.gd` | eine Vorlage: Größe, Hindernisse, Gegnerpunkte |
| `wall_block.gd` | Aussehen einer Innenwand oder Brüstung |
| `door.gd`, `pickup.gd`, `portal.gd` | Gitter und Schloss, Schlüssel und Kern, Portal |
| `dungeon_ground.gd`, `dungeon_room_view.gd` | Aussehen: Mauerwerk und Gänge, einzelner Raum |
| `game/ui/dungeon_hud.gd` | eingesammelte Schlüssel in der Anzeige |
| `game/ui/dungeon_map.gd` | Karte, klein in der Ecke oder groß in der Mitte |

| Raumart | Türen | Inhalt |
|---|---|---|
| Start | offen | leer, später Portal zum Miniboss |
| Durchgang | offen | 1 bis 2 wartende Gegner |
| Kampf | zu bis zum Sieg | 2 Wellen, nach dem Miniboss 3, dann kleiner Kern |
| Item | offen | bewachter Schlüssel oder großer Kern |
| Miniboss | zu bis zum Sieg | großer Kern, Portal zum Start |
| Boss | zu bis zum Sieg | Ausgang in einen neuen Dungeon |

Ein Schlüssel kann auch in einem Kampfraum liegen und erscheint dann nach dem Sieg.

| Anpassen | Wo |
|---|---|
| Raumzahl, Abzweigungen, Schlösser, Wellen | `dungeon_config.tres` |
| Räume | `templates/*.tres`, eintragen in `dungeon_config.tres` |
| Miniboss und Boss, siehe [combat.md](combat.md) | `game/actors/bosses/` |

- Räume sind handgebaute Vorlagen: Größe, Hindernisse, Gegnerpunkte. Türen sitzen
  mittig in den Wänden. Der Platz davor und die Raummitte bleiben frei, der Weg
  dazwischen darf um Wände führen.
- Gegner verlassen ihren Raum nicht. Eine Sperre in den Türen hält nur sie auf. Im Raum
  finden sie um Hindernisse herum, siehe [combat.md](combat.md#innenwände).
- Unbekannte Räume bleiben dunkel. Eine kleine Karte zeigt, was bekannt ist.
  Groß zeigt sie auch Bosse und Schlüssel, siehe [map.md](map.md).
- Kerne heilen: klein nach Kampfräumen, groß im Schatzraum und nach dem Miniboss.
- Der Seed steht als "Level" oben links. `?seed=123` an der Adresse öffnet genau
  diesen Level.

### Hindernisse

| Hindernis | Feld in der Vorlage | Hält auf |
|---|---|---|
| Säule | `pillars`, `pillar_radius` | Figuren, Schüsse, Licht |
| Innenwand | `walls` | Figuren, Schüsse, Schläge, Licht |
| Brüstung | `low_walls` | nur Figuren |
| Schacht | `shafts` | nur Figuren |
| Kristall | `crystals` | Figuren und Schüsse, leuchtet selbst |

- Wände, Brüstungen und Schächte sind Rechtecke im 8-Pixel-Raster, mindestens 16 breit
  und hoch. Für L und U stoßen Wände oben und unten aneinander und wachsen dort zusammen.
- `./start.sh rooms` startet in einem zufälligen Raum mit Hindernissen, `./start.sh rooms
  combat_winding` in dieser Vorlage. `./start.sh rooms all /tmp/bilder` speichert von jeder
  Vorlage ein Bild in einen vorhandenen Ordner.

### Automatische Tests

`game/tests/run_dungeon_tests.gd` prüft über 1000 Seeds und Längen bis 40 Räume:

- Jeder Raum und der Ausgang sind erreichbar, kein Schlüssel liegt hinter dem
  eigenen Schloss
- Räume und Gänge überschneiden sich nicht
- Derselbe Seed ergibt denselben Level
- In jeder Vorlage kommt auch der dickste Boss zu jeder Tür, und es gibt keine Verstecke
  vor ihm
- Steinwächter und Boss finden in jedem Raum mit Wänden oder Schächten zum Spieler

Dazu läuft ein Testspieler zehn Level mit echter Kollision vom Start bis zum Boss.
