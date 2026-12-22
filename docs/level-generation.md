# Levelgenerierung

## Entschieden

- Level werden generiert.

## Vorschlag: handgebaute Räume, generierte Anordnung

Der Generator baut keine einzelnen Kacheln, sondern verbindet handgebaute Räume.
Das passt zu Zelda und Hades, und Kampfräume bleiben gut spielbar.

1. **Ablauf planen**: ein Graph mit Start, Hauptweg, Abzweigungen und Boss
2. **Raumtypen zuweisen**: Kampf, Schatz, Rätsel, Händler, Ruhe, Boss
3. **Schlüssel und Schlösser setzen**: der Schlüssel ist immer vor dem Schloss erreichbar
4. **Räume auswählen**: passende Vorlagen nach Typ, Türen und Schwierigkeit
5. **Räume platzieren**: auf einem Raster, ohne Überschneidung
6. **Befüllen**: Gegner nach Budget, Beute, Dekoration
7. **Prüfen**: bei einem Fehler mit abgeleitetem Seed neu versuchen

### Raumvorlagen

Jede Vorlage ist eine Godot-Szene mit TileMapLayer, markierten Türen,
Gegner- und Beutepunkten sowie Angaben zu Typ und Schwierigkeit.

### Automatische Tests

Über viele Seeds hinweg gilt:

- Jeder Raum und der Ausgang sind erreichbar
- Kein Schlüssel liegt hinter dem eigenen Schloss
- Räume überschneiden sich nicht
- Derselbe Seed ergibt denselben Level

## Offen

- Raumwechsel wie bei Zelda (ein Bildschirm pro Raum) oder zusammenhängende
  Level mit frei folgender Kamera wie bei Diablo?
- Schließen sich die Türen, bis alle Gegner besiegt sind?
- Wie wichtig sind Rätsel gegenüber Kämpfen?
- Wie lange soll ein Level dauern?
- Bleibt ein Level nach dem Tod gleich oder wird er neu generiert?
