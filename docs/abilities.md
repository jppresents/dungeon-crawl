# Fähigkeiten

## Entschieden

- Jede Waffe hat eine Spezialfähigkeit mit eigenem Knopf über dem Angriff.
- Ausgeteilter und erlittener Schaden lädt sie in mehreren Stufen auf. Mit den Dolchen
  braucht jede Stufe 6 Treffer. Alle anderen Waffen laden bei Dauerangriff auf einen Gegner
  gleich schnell, langsame bekommen also mehr Power je Treffer. Gegner werden bei Bedarf
  später angepasst.
- Ein Druck löst die höchste geladene Stufe aus und leert die ganze Leiste.
- Der Bonus durch Waffenlevel zählt beim Aufladen nicht mit, und Treffer der Fähigkeit selbst
  laden nichts auf.

| Waffe | Stufe 1 | Stufe 2 |
|---|---|---|
| Schwert | **Klingenwelle** geht durch Gegner hindurch | **Riesenklinge**: drei Hiebe, dreimal so lang |
| Dolche | **Schattenschritt** unverwundbar durch Gegner | **Schattentanz**: bis zu 6 Stiche von Gegner zu Gegner |
| Speer | **Sturmlauf** schiebt Gegner mit, an der Wand Extraschaden | **Speerregen** auf eine Fläche |
| Kriegshammer | **Wurf** 3 Hammerlängen weit und zurück, an der Wand sofort | **Spirale**, 6 Hammerlängen groß |
| Sense | **Ernte** zieht Gegner heran | **Seelenernte**: Rundumschlag, heilt je Getroffenem |
| Bogen | 4 Pfeile, die streuen | 16 Pfeile im Kreis |
| Armbrust | **Sprengbolzen** explodiert beim Aufprall | **Querschläger** durch Gegner, prallt von Wänden ab |

Der geworfene Hammer trifft jeden Gegner höchstens einmal.

## Umgesetzt als Vorschlag

Startwerte zum Abstimmen, alle in `game/abilities/*.tres`. Schaden gilt für Waffenlevel 0 und
wächst mit dem Level.

| Waffe | Power je Treffer | Treffer bis Stufe 1 / 2 | Schaden Stufe 1 | Schaden Stufe 2 |
|---|---|---|---|---|
| Schwert | 15 | 4 / 8 | 10 Hieb, 20 Welle | 3 x 20 |
| Dolche | 10 | 6 / 12 | 20 | 6 x 20 |
| Speer | 18 | 4 / 7 | 15, an der Wand 30 dazu | 15 je Speer, 18 Speere |
| Kriegshammer | 40 | 2 / 3 | 40 | 60 |
| Sense | 32 | 2 / 4 | 15 | 50, heilt 8 % je Gegner |
| Bogen | 24 | 3 / 5 | 10 je Pfeil | 10 je Pfeil |
| Armbrust | 62 | 1 / 2 | 15, Explosion 35 | 30 je Durchschuss |

- Jede Stufe braucht 60 Power (`special.gd`). Ein Treffer gibt 40 je Sekunde, die der Angriff
  samt Trefferpause dauert, ein verlorener HP gibt 1. Jeder getroffene Gegner zählt einzeln.
- Die Power zählt von null an. Nach einem Tod, einem Waffentausch und in einem neuen Dungeon
  beginnt sie leer.
- Ungeladen zählt der Knopf auf dem Handy als Angriff.
- Die Fähigkeit bricht Ausholen und Erholung des normalen Angriffs ab. Ein Treffer
  unterbricht sie nicht, die Rolle bricht sie wie einen Schlag ab.
- Schattenschritt, Schattentanz und Sturmlauf machen unverwundbar.
- Solange der Hammer fliegt, kann man laufen und rollen, aber nicht angreifen. Die Spirale
  folgt dem Spieler und wird von Wänden nach innen gedrückt.
- Der Schattentanz startet nur, wenn ein Gegner in Reichweite ist. Sonst bleibt die Power.
- Bosse lassen sich weder schieben noch heranziehen.

Aufbau: `special.gd` ist die Grundform, je Waffe gibt es eine Unterklasse und eine `.tres`.
Der Spieler nutzt für jeden Einsatz eine eigene Kopie. Prüfung in `run_special_tests.gd`.

## Vorschlag: Weitere Fähigkeiten

- Wenige aktive Plätze: Grundangriff, Ausweichen, zwei bis drei Fähigkeiten
- Passive Verstärkungen verändern Fähigkeiten spürbar, statt nur Werte zu erhöhen.
  Beispiel: "Die Ausweichrolle hinterlässt Feuer" statt "+5 % Schaden".
- Einige Fähigkeiten öffnen auch Wege, wie Bombe oder Enterhaken bei Zelda

### Datenmodell

Eine Fähigkeit ist eine Resource, zusammengesetzt aus Bausteinen:

- **Kosten**: Abklingzeit, Ladungen oder Energie
- **Form**: Nahkampfbogen, Projektil, Fläche, Sprung
- **Effekte**: Schaden, Rückstoß, Verlangsamen, Brennen, Heilen
- **Modifikatoren**: passive Verstärkungen, die sich einklinken

### Erste Ideen

| Fähigkeit | Kampf | Erkundung |
|---|---|---|
| Bombe | Flächenschaden | sprengt rissige Wände |
| Enterhaken | zieht Gegner heran | überquert Abgründe |
| Feuerstoß | lässt Gegner brennen | entzündet Fackeln |

Für den Generator heißt das: Ein Hindernis auf dem Hauptweg darf nur
erscheinen, wenn der Spieler die passende Fähigkeit hat oder vorher findet.
