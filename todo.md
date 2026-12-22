# Später

- **Verschiedenfarbige Schlüssel und Türen**: Ein Dungeon soll mehrere Schlösser
  haben, jedes mit eigener Farbe für Schlüssel und Tür.
  - Schon da: vier Farben (`KEY_COLORS` in `door.gd`: Gold, Grün, Rosa, Blau). Schlüssel,
    Türschloss, Anzeige und Karte färben sich danach, der Generator kann mehrere Schlösser.
  - Es fehlt: Mit 6 bis 8 Räumen entsteht immer nur ein Schloss, deshalb ist alles
    gold. Mehr gibt es mit kleinerem `rooms_per_lock` oder längeren Leveln
    (`dungeon_config.tres`). Jedes Schloss braucht eine Abzweigung für seinen Schlüssel.
  - Zu klären: Wie viele Schlösser passen zu welcher Länge? Soll auch bei nur einem
    Schloss die Farbe wechseln? Ab fünf Schlössern wiederholen sich die Farben.
- **Endbosse mit 4 Fähigkeiten im Dungeon**: Bisher haben sie dort immer 3.
  - Schon da: Der Testraum kann es ("4 Skills"), im Code `BossRoster.final(..., true)`.
  - Zu klären: Ab welchem Level? Dafür fehlt noch ein Schwierigkeitsgrad.
- **Gegner-Tiers in den Dungeon-Generator einbauen**: Lebens- und Schadensstufen gibt es
  bisher nur im Testmodus, im Dungeon sind `health_tier` und `damage_tier` immer 0.
- **Ladebalken** beim ersten Start des Spiels und beim Laden eines Levels
