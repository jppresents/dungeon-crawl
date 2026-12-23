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
- Auf halber Strecke wartet ein Miniboss, am Ende der Boss.
- **Dungeon-Tiers**: Jedes Tier bringt etwas Neues dazu, bis alles vorkommt.
  - Tier 1: 5 Räume, linear, nur Kampfräume und die simplen Gegner, am Ende nur ein
    Zwischenboss.
  - Tier 2: 2 Räume mehr und einige neue Gegner. Tier 3: Zwischenboss, noch ein Raum mehr
    und fast alle Gegner. Bis dahin haben Gegner keine höheren Stufen.
  - Danach kommen nach und nach Lebens- und Schadensstufen dazu. Wie sie sich verteilen,
    wird je Dungeon ausgewürfelt. Später gibt es auch mehr Türen.
  - Es sind 20 Tiers. Beim Start eines Dungeons wählt man das Tier.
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

## Tiers

Umgesetzt. Was oben nicht entschieden ist, ist ein Vorschlag. Jedes Tier ist eine Datei in
`game/levels/dungeon/tiers/`, die Felder erklärt `dungeon_tier.gd`.

| Tier | Räume | Türen | Stufen vor / nach dem Miniboss | Neu |
|---|---|---|---|---|
| 1 | 5 | 0 | 0 | Steinwächter, Geschütz, am Ende ein Zwischenboss |
| 2 | 7 | 1 | 0 | erste Tür, Abzweigungen, Durchgangs- und Itemräume, Rammbock, Springer, Schwarm, Schildträger |
| 3 | 8 | 1 | 0 | Miniboss, Endboss mit 3 Fähigkeiten, Wühler, Umkreiser, Mörser, Stampfer, Spalter, Schläfer, Kernsprenger |
| 4 | 8 | 1 | 0 / 1 | Strahler |
| 5 | 10 | 2 | 1 / 1 | zweite Tür |
| 6 | 10 | 2 | 1 / 2 | Wächterstein |
| 7 | 10 | 2 | 2 / 2 | Beschwörer, damit sind alle 16 Gegner dabei |
| 8 | 10 | 2 | 2 / 2 | Endboss mit 4 Fähigkeiten |
| 9 | 10 | 2 | 2 / 3 | nur Stufen |
| 10 | 12 | 3 | 3 / 3 | dritte Tür |
| 11 | 12 | 3 | 3 / 4 | nur Stufen |
| 12 | 12 | 3 | 3 / 4 | überall 3 Wellen |
| 13 | 12 | 3 | 4 / 4 | nur Stufen |
| 14 | 12 | 3 | 4 / 5 | nur Stufen |
| 15 | 14 | 4 | 4 / 5 | vierte Tür |
| 16 | 14 | 4 | 5 / 5 | nur Stufen |
| 17 | 14 | 4 | 5 / 6 | nach dem Miniboss höchste Stufen |
| 18 | 14 | 4 | 6 / 6 | überall höchste Stufen |
| 19 | 14 | 4 | 6 / 6 | 4 Wellen nach dem Miniboss |
| 20 | 16 | 4 | 6 / 6 | Gruppen bis 4 Gegner nach dem Miniboss |

- Räume zählen mit Start und Boss.
- Stufen sind Leben und Schaden zusammen, je höchstens 3 und nie mehr als 2 auseinander
  (`max_upgrade_gap`). Alle Gegner und Bosse eines Abschnitts haben dieselben.
- Neue Gegner kommen in ihrem Tier sicher vor und in allen späteren wieder.
- Der Ausgang führt zurück in die Hub-Welt. Dort wählt man das nächste Tier, siehe
  [progression.md](progression.md).
- Mit 4 Fähigkeiten gibt es keinen Geodenkopf, er bringt nur eine mit.

## Umgesetzt

Code in `game/levels/dungeon/`. Der Generator liefert reine Daten
(`DungeonLayout`), `dungeon.gd` baut daraus die Szene.

1. **Baum planen**: Hauptweg mit Start, Miniboss und Boss, dazu Abzweigungen
2. **Schlösser setzen**: auf dem Hauptweg, der Schlüssel in einer Abzweigung davor
3. **Platzieren**: jeder Raum auf ein freies Rasterfeld neben seinem Vorgänger.
   Geht das nicht auf, wird mit demselben Zufall neu geplant.
4. **Vorlagen wählen** nach Raumart, zufällig gespiegelt (außer dem Start)
5. **Befüllen**: Stufen, Wellen, Wachen, Schlüssel, Kerne. Nach dem Miniboss ist es schwerer.

| Datei | Aufgabe |
|---|---|
| `dungeon_generator.gd` | plant Baum, Schlösser, Platz und Inhalt aus Einstellungen, Tier und Seed |
| `dungeon_tier.gd`, `tiers/` | was ein Tier ausmacht |
| `dungeon_layout.gd`, `room_plan.gd` | der fertige Plan als Daten, samt Lage von Türen und Gängen |
| `dungeon.gd` | baut die Szene, verbindet Räume, Schlösser, Portale, Tod und Rückweg in den Hub |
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
| Start | offen | Portal zurück in den Hub, später eines zum Miniboss |
| Durchgang | offen | 1 bis 2 wartende Gegner |
| Kampf | zu bis zum Sieg | 2 bis 4 Wellen je nach Tier, dann kleiner Kern |
| Item | offen | bewachter Schlüssel oder großer Kern |
| Miniboss | zu bis zum Sieg | großer Kern, Portal zum Start |
| Boss | zu bis zum Sieg | Belohnung, dann Ausgang in den Hub |

Ein Schlüssel kann auch in einem Kampfraum liegen und erscheint dann nach dem Sieg.
Belohnungen liegen mitten auf dem Siegel, Schlüssel und Kern zusammen links und rechts davon.

| Anpassen | Wo |
|---|---|
| Raumzahl, Abzweigungen, Schlösser, Wellen, Gruppengröße, neue Gegner, Stufen | `tiers/*.tres` |
| Häufigkeit der Gegner | `dungeon_config.gd` |
| Räume | `templates/*.tres`, eintragen in `dungeon_config.tres` |
| Miniboss und Boss, siehe [combat.md](combat.md) | `game/actors/bosses/` |

- Räume sind handgebaute Vorlagen: Größe, Hindernisse, Gegnerpunkte. Türen sitzen
  mittig in den Wänden. Der Platz davor und die Raummitte bleiben frei, der Weg
  dazwischen darf um Wände führen.
- Gegner verlassen ihren Raum nicht. Eine Sperre in den Türen hält nur sie auf. Im Raum
  finden sie um Hindernisse herum, siehe [combat.md](combat.md#innenwände).
- Unbekannte Räume bleiben dunkel. Eine kleine Karte zeigt, was bekannt ist.
  Groß zeigt sie auch Bosse und Schlüssel, siehe [map.md](map.md).
- Kerne heilen: klein (20 %) nach Kampfräumen, groß (75 %) im Schatzraum und nach dem Miniboss.
- Der Seed steht als "Level" oben links. `?seed=123` an der Adresse führt aus dem
  Hauptmenü am Hub vorbei in diesen Level, `?seed=123&tier=7` in Tier 7. Ein gesperrtes Tier
  wird zum höchsten freien, `&unlock=1` öffnet zum Testen alle.

### Hindernisse

| Hindernis | Feld in der Vorlage | Hält auf |
|---|---|---|
| Säule | `pillars`, `pillar_radius` | Figuren, Schüsse, Licht |
| Innenwand | `walls` | Figuren, Schüsse, Schläge, Licht |
| Brüstung | `low_walls` | nur Figuren |
| Lampe | `lanterns` | Figuren und Schüsse, leuchtet selbst |

- Wände und Brüstungen sind Rechtecke im 8-Pixel-Raster, mindestens 16 breit
  und hoch. Für L und U stoßen Wände oben und unten aneinander und wachsen dort zusammen.
- `./start.sh rooms` startet in einem zufälligen Raum mit Hindernissen, `./start.sh rooms
  combat_winding` in dieser Vorlage. `./start.sh rooms all /tmp/bilder` speichert von jeder
  Vorlage ein Bild in einen vorhandenen Ordner.

### Automatische Tests

`game/tests/run_dungeon_tests.gd` prüft 1000 Seeds je Tier und Längen bis 40 Räume:

- Jeder Raum und der Ausgang sind erreichbar, kein Schlüssel liegt hinter dem
  eigenen Schloss
- Räume und Gänge überschneiden sich nicht
- Derselbe Seed ergibt denselben Level
- In jeder Vorlage kommt auch der dickste Boss zu jeder Tür, und es gibt keine Verstecke
  vor ihm
- Steinwächter und Boss finden in jedem Raum mit Wänden oder Brüstungen zum Spieler

Dazu läuft ein Testspieler jedes Tier einmal mit echter Kollision vom Start bis zum Boss.
