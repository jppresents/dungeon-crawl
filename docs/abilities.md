# Fähigkeiten

Noch nichts entschieden.

## Vorschlag: Aufbau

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
| Sprint | durchstößt Gegner | überquert kurze Lücken |

Für den Generator heißt das: Ein Hindernis auf dem Hauptweg darf nur
erscheinen, wenn der Spieler die passende Fähigkeit hat oder vorher findet.

## Offen

- Woher kommen Fähigkeiten: Beute, Levelaufstieg, Auswahl nach Räumen?
- Dauerhaft oder nur für den aktuellen Dungeon?
- Freie Kombination oder feste Klassen?
- Abklingzeit, Energie oder Ladungen?
