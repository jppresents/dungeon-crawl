# Todo

Zentrale Liste für alles, was noch zu tun oder zu klären ist. Oben steht, was als
Nächstes wichtig ist.

## Als Nächstes

- **Dungeon-Tiers am Handy abstimmen** (`game/levels/dungeon/tiers/`):
  - Zu klären: Ein Spieler mit 50 Leben hält auf Schadensstufe 3 kaum zwei Treffer aus.
    Reicht das Können, oder braucht es vorher Fortschritt (siehe unten)?
  - Zu klären: Bleiben alle Tiers frei wählbar, oder schaltet man sie nacheinander frei?
    Dafür fehlt noch das Speichern.
  - Zu klären: Soll auch bei nur einem Schloss die Farbe wechseln? Bisher ist das erste
    immer gold, danach kommen Grün, Rosa und Blau dazu.

## Später

### Dungeon

- Rätselräume (die Raumart fehlt noch im Generator)
- Räume mit echten Items statt nur Kerne
- Händler und Ruheräume
- **Gruben**: vorerst weggelassen (Wunsch des Projektinhabers). Zu klären: Was passiert,
  wenn der Spieler oder ein Gegner hineinfällt?
- Vorlagen als Szenen mit TileMapLayer, sobald es echte Grafik gibt

### Kampf

- Werte am Handy abstimmen: Waffen, Gegner, Bosse, Schwierigkeit, Wellen und Kerne.
  Bisher sind es Startwerte.
- Rennen endet, wenn man gegen eine Wand läuft
- Neue Waffen: **Magierstab** (langsame Kugel mit Flächenschaden) und **Wurfklinge**
  (fliegt hin und zurück, bis dahin ist man unbewaffnet)
- **Waffen-Tiers**: Jede Waffe gibt es in mehreren Stufen, die mehr Schaden machen und
  sichtbar anders aussehen.

### Darstellung

- **Waffen beim Laufen**: Die Position ist noch nicht ideal, besonders ob die Waffe vor oder
  hinter der Figur gezeichnet wird

### Effekte

- **Explosionen** für Einschläge wie vom Mörser: Explosion und Staub
- **Staubwolken** bei Nahkampfschlägen der Gegner, klein und passend zur Trefferfläche
- **Projektile zerplatzen**, wenn sie ein Ziel oder eine Wand treffen

### Fortschritt

- **Short Term Progression**: Was macht einen innerhalb eines Dungeons stärker?
- **Long Term Progression**: Was bleibt über einzelne Dungeons hinaus? Muss zum
  schnellen Dungeon für zwischendurch passen.

### Sound und Musik

- Sounds am Handy im Browser prüfen
- **Jingles**: "Geschafft" und "Besiegt" als kurze Musik
- **Musik** für Menü, Dungeon und Bosse
- Zu klären: Quelle und Stil der Musik?

### Technik

- Speichern: Ein Neuladen der Seite verliert den Fortschritt. Vorschlag: nach
  jedem Raum automatisch speichern, nur Daten und Seed, mit Versionsnummer.
- **Zurück zum Hauptmenü** aus dem laufenden Spiel. Wie, ist noch offen.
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
