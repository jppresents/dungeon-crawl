# Fortschritt, Tod und Beute

## Entschieden

- Tod setzt den Fortschritt nicht zwingend zurück.
- Vorerst wie bei Zelda: Nach dem Tod beginnt man am Eingang desselben Dungeons.
  Räume setzen sich zurück und müssen noch einmal geschafft werden.
- Ist der Miniboss besiegt, führt ein Portal vom Eingang zu ihm.
- Schlüssel, offene Schlösser und der besiegte Miniboss bleiben nach dem Tod erhalten.
- Die getragene Waffe bleibt auch im nächsten Dungeon, alle anderen liegen dann wieder
  im Startraum.
- Mehr kostet der Tod vorerst nicht.

## Spielstand

Der Fortschritt über einzelne Dungeons hinaus ist fertig, aber im Spiel noch nicht
angeschlossen: Belohnung im Dungeon und Hub-Welt kommen als Nächstes.

Entschieden:

- Der erste Sieg in jedem Tier gibt 10 HP mehr, Start sind 50. Er schaltet das nächste Tier frei.
- Jeder Sieg gibt der benutzten Waffe so viele XP wie die Nummer des Tiers, auch beim
  Wiederholen. Jedes Level bringt 10 % mehr Schaden, höchstens Level 20. Wer alle Tiers
  einmal mit derselben Waffe schafft, hat sie genau auf Level 20 (210 XP).
- Jeder Sieg gibt eine neue Waffe, bis man alle hat.
- Der Fortschritt übersteht ein Neuladen der Seite, der laufende Dungeon auch.

Vorschlag:

- Reihenfolge der neuen Waffen: wie in `game/core/weapon_roster.gd`. Zum Ändern dort nur
  die Zeilen umsortieren.

Aufbau:

- `Progress` enthält die Regeln. `win(tier, waffe)` ist der einzige Weg, stärker zu werden,
  und gibt zurück, was dazukam.
- `SaveGame` speichert als JSON unter `user://`. Im Spiel `SaveGame.win()` aufrufen: Das
  verbucht den Sieg, beendet den laufenden Dungeon und speichert in einem Schritt.
  Der Browser sichert den Stand nach höchstens etwa 0,3 Sekunden dauerhaft.
- Ein kaputter Stand oder einer aus einer neueren Version wird umbenannt
  (`save-defekt-1.json`, `save-neuer-1.json`), und das Spiel beginnt von vorn.
- Vom laufenden Dungeon werden nur Tier, Seed und Erreichtes gespeichert. Baut der
  Generator nach einem Update etwas anderes daraus, verfällt nur dieser Dungeon.
- Jede Vorschau hat ihren eigenen Spielstand, weil alle auf derselben Adresse liegen.
- `?unlock=1` in der Adresse öffnet alle Tiers und Waffen mit dem Stand kurz vor dem
  ersten Sieg in Tier 20. Dabei wird nichts geladen oder gespeichert.
- Tests und Vorschau-Skripte (`--script`) lassen den echten Spielstand in Ruhe.
- Prüfen: `godot --headless --path game --script res://tests/run_save_tests.gd`
