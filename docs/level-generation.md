# Levelgenerierung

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

## Umgesetzt

Code in `game/levels/dungeon/`. Der Generator liefert reine Daten
(`DungeonLayout`), `dungeon.gd` baut daraus die Szene.

1. **Baum planen**: Hauptweg mit Start, Miniboss und Boss, dazu Abzweigungen
2. **Schlösser setzen**: auf dem Hauptweg, der Schlüssel in einer Abzweigung davor
3. **Platzieren**: jeder Raum auf ein freies Rasterfeld neben seinem Vorgänger.
   Geht das nicht auf, wird mit demselben Zufall neu geplant.
4. **Vorlagen wählen** nach Raumart
5. **Befüllen**: Wellen, Wachen, Schlüssel, Herzen. Nach dem Miniboss ist es schwerer.

| Anpassen | Wo |
|---|---|
| Raumzahl, Abzweigungen, Schlösser, Wellen | `dungeon_config.tres` |
| Räume | `templates/*.tres`, eintragen in `dungeon_config.tres` |
| Miniboss und Boss (Platzhalter) | `game/actors/bosses/` |

- Räume sind handgebaute Vorlagen: Größe, Säulen, Gegnerpunkte. Türen sitzen
  mittig in den Wänden, die Wege dorthin bleiben frei.
- Gegner verlassen ihren Raum nicht. Eine Sperre in den Türen hält nur sie auf,
  deshalb brauchen sie weiter keine Wegfindung.
- Unbekannte Räume bleiben dunkel. Eine kleine Karte zeigt, was bekannt ist.
- Herzen heilen: klein nach Kampfräumen, groß im Schatzraum und nach dem Miniboss.
- Der Seed steht als "Level" oben links. `?seed=123` an der Adresse öffnet genau
  diesen Level.

### Automatische Tests

`game/tests/run_dungeon_tests.gd` prüft über 1000 Seeds und Längen bis 40 Räume:

- Jeder Raum und der Ausgang sind erreichbar, kein Schlüssel liegt hinter dem
  eigenen Schloss
- Räume und Gänge überschneiden sich nicht
- Derselbe Seed ergibt denselben Level

Dazu läuft ein Testspieler zehn Level mit echter Kollision vom Start bis zum Boss.

## Vorschlag: nächste Schritte

- Rätselräume (die Raumart fehlt noch im Generator)
- Räume mit echten Items statt nur Herzen
- Vorlagen als Szenen mit TileMapLayer, sobald es echte Grafik gibt
- Händler und Ruheräume

## Offen

- Welche Rätsel, und wie wichtig sind sie gegenüber Kämpfen?
- Welche Items findet man im Dungeon?
- Wie laufen Miniboss und Boss ab?
