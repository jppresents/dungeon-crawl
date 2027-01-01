# Dungeon Crawl

Action-Dungeon-Crawler in Echtzeit, von oben gesehen, mit generierten Leveln.

**[Direkt im Browser spielen](https://jppresents.github.io/dungeon-crawl/)**, am
Rechner oder auf dem Handy (im Querformat). Auf iPhone und iPad geht es ohne Browserleiste,
wenn du die Seite über Teilen zum Home-Bildschirm hinzufügst. Dort beginnt ein eigener Spielstand.

## So wird gespielt

Du beginnst im Hub. Links liegen deine Waffen, das Portal führt in die Dungeons. Wähle ein
Tier, kämpfe dich durch die Räume bis zum Boss und nimm danach den Ausgang zurück in den Hub.

- In Kampfräumen schließen sich die Gitter, bis alle Gegner besiegt sind.
- Verschlossene Türen brauchen den Schlüssel in ihrer Farbe.
- Glühende Kerne heilen.
- Schaden, den du austeilst oder einsteckst, lädt die Spezialfähigkeit deiner Waffe in zwei
  Stufen auf. Ein Druck löst die höchste geladene Stufe aus und leert die ganze Leiste.
- Jeder Sieg schaltet eine neue Waffe frei, bis du alle hast, und gibt der benutzten XP.
  Mit jedem Level macht sie mehr Schaden.
- Der erste Sieg in einem Tier gibt 10 HP und öffnet das nächste Tier.
- Die Waffe wechselst du im Hub. Das goldene Portal im Startraum führt dorthin zurück, beendet
  aber den Dungeon.
- Der Fortschritt wird auf dem Gerät gespeichert. Einen laufenden Dungeon kannst du am Portal
  im Hub fortsetzen.
- Ab Tier 3 wartet auf halbem Weg ein Miniboss. Ist er besiegt, verbindet ein Portal
  seinen Raum mit dem Start.
- Nach dem Tod geht es am Start desselben Dungeons weiter. Schlüssel, offene
  Schlösser, die Karte und der Sieg über den Miniboss bleiben erhalten.

## Steuerung

| Aktion | Tastatur | Gamepad (Xbox) | Touch |
|---|---|---|---|
| Bewegen | WASD oder Pfeiltasten | linker Stick | linke Bildhälfte ziehen |
| Angriff | J oder Leertaste | X | "Angriff" oder freie Fläche rechts |
| Spezialfähigkeit | L | Y | "Spezial" über "Angriff" |
| Ausweichen | K oder Umschalt | A | "Rolle" |
| Rennen | Ausweichen gedrückt halten | A halten | "Rolle" halten |
| Große Karte | M | Ansicht-Taste (Back) | Karte oben rechts antippen |

Beim Rennen schadet schon das Berühren von Gegnern, und jeder Treffer macht kurz
benommen. Die Rolle lädt erst nach dem Rennen wieder auf.

Die große Karte hält das Spiel an, die nächste Eingabe schließt sie wieder. Sie
zeigt Bosse und liegende Schlüssel in Räumen, in denen du schon warst.

## Lokal starten

Mit [Godot 4.8](https://godotengine.org/):

```
godot --headless --path game --import   # einmalig nach dem Klonen
godot --path game
```

Mehr zu Aufbau, Tests und Planung steht in [AGENTS.md](AGENTS.md).
