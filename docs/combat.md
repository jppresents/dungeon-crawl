# Kampf und Gegner

## Entschieden

- Echtzeit, direkte Steuerung
- Mehrere Hauptwaffen mit eigenem Gefühl, man trägt immer genau eine. Beim Aufheben
  fällt die alte auf den Boden, so kann man zurücktauschen.
- Vorerst liegen alle Waffen im Startraum.
- Die Kamera folgt dem Spieler, damit nie unter den Bedienelementen gekämpft wird

## Umgesetzt im Testraum

Steht zum Ausprobieren, die Regeln darunter bleiben Vorschläge.

- Grundangriff, Ausweichrolle, Nahkämpfer, Schütze, Trefferfeedback
- Rolle mit 2 Sekunden Cooldown (Wunsch des Projektinhabers, Dauer im Test)
- Vorerst ohne Sound, auf Wunsch des Projektinhabers
- Wellen: 1 Nahkämpfer, dann 1 + 1 Schütze, 2 + 1, ab Welle 4 immer 1 + 2.
  Nach dem Tod beginnt der Raum neu.
- **Schütze**: hält Abstand und braucht freie Sicht. Zielt mit dünner Linie mit,
  legt sich mit breiter Linie fest und schießt dann. Zur Seite laufen genügt.
- **Zielhilfe**: Beim Laufen zählt der nächste Gegner grob in Laufrichtung, im
  Stehen der nächste in jeder Richtung. Ohne Gegner geht der Schlag nach vorn.
- **Bosstest**: Knöpfe oben rechts wechseln zwischen Wellen, Miniboss und Boss.
  Es sind dieselben Bosse wie im Dungeon: vorerst größere Steinwächter mit mehr
  Leben und weiterem Schlag. Nach Sieg oder Tod beginnt derselbe Kampf neu.
- Angriff gedrückt halten schlägt weiter
- Die Rolle geht durch Gegner hindurch und bricht Ausholen und Erholung ab
- Treffer bringen Gegner ins Stocken, unterbrechen aber keinen begonnenen Schlag
- Gegner haben keine Wegfindung. Hindernisse sind deshalb vorerst rund.

Werte zum Abstimmen: `actors/player/weapons/` für die Waffen, `swing.tres` und `shot.tres` für die Gegner,
`player.gd` für die Rolle, die Szenen der Figuren für Leben und Tempo.

## Hauptwaffen

Umgesetzt, die Werte sind Startwerte zum Abstimmen.

| Waffe | Schaden | Dauer | Reichweite | Besonderheit |
|---|---|---|---|---|
| Schwert | 1 | 0,32 s | 36 | Startwaffe, Bogen 120° |
| Dolche | 1 | 0,2 s | 24 | schnell, kaum Rückstoß |
| Speer | 1 | 0,4 s | 60 | schmaler Stich, trifft hintereinander |
| Kriegshammer | 3 | 0,95 s | 40 | holt lange aus, riesiger Rückstoß |
| Sense | 2 | 0,75 s | 42 | Rundumschlag |
| Bogen | 1 | 0,55 s | bis zur Wand | zielt nur bei freier Sicht |
| Armbrust | 3 | 1,5 s | bis zur Wand | schießt sofort, lädt danach lange nach |

- Drüberlaufen tauscht. Dieselbe Stelle tauscht erst wieder, wenn man weggegangen ist.
  In Schlag, Rolle und Teleport wird nicht getauscht. In der Nähe steht der Name.
- `./start.sh weapons` öffnet den Testraum mit Gegnern und allen Waffen.
- Eine neue Waffe ist eine `.tres` mit `WeaponData`, ein Sprite in `weapons()` in
  `tools/make_sprites.py` und ein Eintrag samt Platz in `dungeon.gd`.
- Pfeile fliegen auch in Nachbarräume. Getroffene Gegner wachen dort auf.

Ideen für später: **Magierstab** (langsame Kugel mit Flächenschaden) und **Wurfklinge**
(fliegt hin und zurück, bis dahin ist man unbewaffnet).

## Vorschlag: Grundregeln

- Bewegung in alle Richtungen, sofortige Reaktion
- Grundangriff, Ausweichrolle mit kurzer Unverwundbarkeit, dazu Fähigkeiten
- Jeder Gegnerangriff kündigt sich sichtbar an. Wer getroffen wird, soll wissen warum.
- Wenige gefährliche Gegner statt großer Horden

### Angriffsphasen

Jeder Angriff von Spieler und Gegnern hat drei Phasen, deren Dauer in den Daten
steht und nicht in der Animation:

`Ausholen -> Treffer aktiv -> Erholung`

Eingaben kurz vor Ende der Erholung werden gepuffert.

### Schaden

Ein zentraler Weg für jeden Schaden: Trefferfläche -> Schadensdaten
(Menge, Art, Rückstoß, Effekte) -> Gesundheitskomponente des Ziels.
Spieler, Gegner und zerstörbare Objekte nutzen dieselben Komponenten.

### Trefferfeedback

Kurzes Einfrieren, Aufblitzen, Rückstoß, Kamerawackeln und Sound.
Gehört in Meilenstein 1, weil sich der Kampf ohne nicht beurteilen lässt.
Trefferpause und Kamerawackeln stehen für alle Level in `hit_feedback.gd`.
Kamerawackeln und Blitzen sind abschaltbar (`game_feel.gd`, noch ohne Menü).

### Erste Gegner

| Gegner | Verhalten | Lehrt |
|---|---|---|
| Nahkämpfer | läuft heran, holt aus, schlägt | Ausweichen |
| Schütze | hält Abstand, schießt | Bewegung |
| Stürmer | zielt, rennt geradeaus | Position |

## Offen

- Bleibt die Zielhilfe so, oder reine Blickrichtung?
- Tempo: eher bedächtig oder eher schnell?
- Ausweichrolle, Schild oder beides?
- Wo findet man Waffen später, wenn sie nicht mehr im Startraum liegen?
