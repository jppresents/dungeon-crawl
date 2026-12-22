# Später

- **Pixel-Schriftart**: Alle Texte nutzen noch die glatte Standardschrift von Godot.
  Betroffen: Anzeige oben links und große Meldungen (`hud.gd`), Touch-Knöpfe
  (`touch_controls.gd`), Startmenü (`main_menu.tscn`), Knöpfe im Testraum
  (`encounter_buttons.gd`). Am besten zentral in `game/ui/theme.tres`, die
  selbst gezeichneten Texte müssen sie dann von dort holen. Braucht Umlaute und eine
  freie Lizenz.
- **Verschiedenfarbige Schlüssel und Türen**: Ein Dungeon soll mehrere Schlösser
  haben, jedes mit eigener Farbe für Schlüssel und Tür.
  - Schon da: vier Farben (`KEY_COLORS` in `door.gd`: Gold, Grün, Rosa, Blau). Schlüssel,
    Türschloss, Anzeige und Karte färben sich danach, der Generator kann mehrere Schlösser.
  - Es fehlt: Mit 6 bis 8 Räumen entsteht immer nur ein Schloss, deshalb ist alles
    gold. Mehr gibt es mit kleinerem `rooms_per_lock` oder längeren Leveln
    (`dungeon_config.tres`). Jedes Schloss braucht eine Abzweigung für seinen Schlüssel.
  - Zu klären: Wie viele Schlösser passen zu welcher Länge? Soll auch bei nur einem
    Schloss die Farbe wechseln? Ab fünf Schlössern wiederholen sich die Farben.
