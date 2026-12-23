# Todo

Zentrale Liste für alles, was noch zu tun oder zu klären ist. Oben steht, was als
Nächstes wichtig ist.

## Als Nächstes

- **Verschiedenfarbige Schlüssel und Türen**: Ein Dungeon soll mehrere Schlösser
  haben, jedes mit eigener Farbe für Schlüssel und Tür.
  - Schon da: vier Farben (`KEY_COLORS` in `door.gd`: Gold, Grün, Rosa, Blau). Schlüssel,
    Türschloss, Anzeige und Karte färben sich danach, der Generator kann mehrere Schlösser.
  - Es fehlt: Mit 6 bis 8 Räumen entsteht immer nur ein Schloss, deshalb ist alles
    gold. Mehr gibt es mit kleinerem `rooms_per_lock` oder längeren Leveln
    (`dungeon_config.tres`). Jedes Schloss braucht eine Abzweigung für seinen Schlüssel.
  - Zu klären: Wie viele Schlösser passen zu welcher Länge? Soll auch bei nur einem
    Schloss die Farbe wechseln? Ab fünf Schlössern wiederholen sich die Farben.

## Später

### Dungeon

- Rätselräume (die Raumart fehlt noch im Generator)
- Räume mit echten Items statt nur Kerne
- Händler und Ruheräume
- **Endbosse mit 4 Fähigkeiten im Dungeon**: Bisher haben sie dort immer 3.
  - Schon da: Der Testraum kann es ("4 Skills"), im Code `BossRoster.final(..., true)`.
  - Zu klären: Ab welchem Level? Dafür fehlt noch ein Schwierigkeitsgrad.
- **Gegner-Tiers in den Dungeon-Generator einbauen**: Lebens- und Schadensstufen gibt es
  bisher nur im Testmodus, im Dungeon sind `health_tier` und `damage_tier` immer 0.
- **Gruben**: vorerst weggelassen (Wunsch des Projektinhabers). Zu klären: Was passiert,
  wenn der Spieler oder ein Gegner hineinfällt?
- Vorlagen als Szenen mit TileMapLayer, sobald es echte Grafik gibt

### Kampf

- Werte am Handy abstimmen: Waffen, Gegner, Bosse, Schwierigkeit, Wellen und Kerne.
  Bisher sind es Startwerte.
- Neue Waffen: **Magierstab** (langsame Kugel mit Flächenschaden) und **Wurfklinge**
  (fliegt hin und zurück, bis dahin ist man unbewaffnet)
- **Waffen-Tiers**: Jede Waffe gibt es in mehreren Stufen, die mehr Schaden machen und
  sichtbar anders aussehen.

### Fortschritt

- **Short Term Progression**: Was macht einen innerhalb eines Dungeons stärker?
- **Long Term Progression**: Was bleibt über einzelne Dungeons hinaus? Muss zum
  schnellen Dungeon für zwischendurch passen.

### Sound und Musik

- Soundeffekte: Treffer, Angriffe, Rolle, Türen, Schlüssel, Portal, Menü
- Musik für Menü, Dungeon und Bosse
- Zu klären: Quelle und Stil?

### Technik

- Speichern: Ein Neuladen der Seite verliert den Fortschritt. Vorschlag: nach
  jedem Raum automatisch speichern, nur Daten und Seed, mit Versionsnummer.
- Menü, um Kamerawackeln und Blitzen abzuschalten (Schalter in `game_feel.gd`)
- Auf dem iPhone testen
- Bildrate auf dem Handy über längere Zeit prüfen, vor allem mit Licht

## Zu klären

### Spiel

- Hat das Spiel ein Ende oder läuft es mit steigender Schwierigkeit weiter?

### Dungeon

- Welche Rätsel, und wie wichtig sind sie gegenüber Kämpfen?
- Welche Items findet man im Dungeon?

### Kampf

- Verhalten an Innenwänden, bisher ein Vorschlag (siehe [combat.md](docs/combat.md#innenwände)):
  Sollen Wühler unter Wänden hindurch graben?
- Bleibt die Zielhilfe so, oder reine Blickrichtung?
- Tempo: eher bedächtig oder eher schnell?
- Ausweichrolle, Schild oder beides?
- Wo findet man Waffen später, wenn sie nicht mehr im Startraum liegen?

### Fähigkeiten

- Woher kommen sie: Beute, Levelaufstieg, Auswahl nach Räumen?
- Dauerhaft oder nur für den aktuellen Dungeon?
- Freie Kombination oder feste Klassen?
- Abklingzeit, Energie oder Ladungen?

### Fortschritt und Beute

- Beute: viele Zufallsitems (Diablo) oder wenige besondere (Zelda)?
- Gibt es Erfahrungspunkte und Level?

### Grafik

- Eigene Grafik oder fertiges Paket als Ziel?
- Ist KI-erzeugte Grafik in Ordnung?

### Handy

- Welche Handys müssen mindestens flüssig laufen?
