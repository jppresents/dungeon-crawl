# Kampf und Gegner

## Entschieden

- Echtzeit, direkte Steuerung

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
Kamerawackeln und Blitzen sind abschaltbar.

### Erste Gegner

| Gegner | Verhalten | Lehrt |
|---|---|---|
| Nahkämpfer | läuft heran, holt aus, schlägt | Ausweichen |
| Schütze | hält Abstand, schießt | Bewegung |
| Stürmer | zielt, rennt geradeaus | Position |

## Offen

- Zielhilfe wie in [platform.md](platform.md) vorgeschlagen, oder reine Blickrichtung?
- Tempo: eher bedächtig oder eher schnell?
- Ausweichrolle, Schild oder beides?
- Ein Kampfstil oder mehrere Waffen mit eigenem Gefühl?
