# Kampf und Gegner

## Entschieden

- Echtzeit, direkte Steuerung
- Die Kamera folgt dem Spieler, damit nie unter den Bedienelementen gekämpft wird

## Umgesetzt im Testraum

Steht zum Ausprobieren, die Regeln darunter bleiben Vorschläge.

- Grundangriff, Ausweichrolle, Nahkämpfer, Trefferfeedback
- Vorerst ohne Sound, auf Wunsch des Projektinhabers
- Wellen mit einem, zwei und dann immer drei Gegnern. Nach dem Tod beginnt der
  Raum neu.
- **Zielhilfe**: Beim Laufen zählt der nächste Gegner grob in Laufrichtung, im
  Stehen der nächste in jeder Richtung. Ohne Gegner geht der Schlag nach vorn.
- Angriff gedrückt halten schlägt weiter
- Die Rolle geht durch Gegner hindurch und bricht Ausholen und Erholung ab
- Treffer bringen Gegner ins Stocken, unterbrechen aber keinen begonnenen Schlag
- Gegner haben keine Wegfindung. Hindernisse sind deshalb vorerst rund.

Werte zum Abstimmen: `slash.tres` und `swing.tres` für die Angriffe, die
Szenen `player.tscn` und `melee_enemy.tscn` für Leben, Tempo und Rolle.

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
- Ein Kampfstil oder mehrere Waffen mit eigenem Gefühl?
