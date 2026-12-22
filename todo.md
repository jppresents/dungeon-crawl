# Später

- **Pixel-Schriftart**: Alle Texte nutzen noch die glatte Standardschrift von Godot.
  Betroffen: Anzeige oben links und große Meldungen (`hud.gd`), Touch-Knöpfe
  (`touch_controls.gd`), Startmenü (`main_menu.tscn`), Knöpfe im Testraum
  (`encounter_buttons.gd`). Am besten zentral in `game/ui/theme.tres`, die
  selbst gezeichneten Texte müssen sie dann von dort holen. Braucht Umlaute und eine
  freie Lizenz.
