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

## Hub-Welt

Entschieden:

- Das Spiel startet in einer kleinen Hub-Welt. Links liegt ein Raum mit Übungspuppe und allen
  Waffen, die man hat. Fehlende sind ein grauer Umriss. An den Waffen stehen Level und Fortschritt.
- Wer ein Tier schafft, schaltet das nächste frei.

Vorschlag:

- **Waffen** nimmt man durch Drüberlaufen, die Wahl wird gleich gespeichert. Der Platz der
  getragenen zeigt einen goldenen Umriss. Name und XP erscheinen erst in der Nähe.
- **Die Übungspuppe** zeigt den Schaden jedes Treffers als Zahl und zerfällt nie. Wer beim Rennen
  gegen sie stößt, ist benommen wie im Kampf, verliert aber keine HP.
- **Das Portal** öffnet die Auswahl der Tiers. Gesperrte sind grau, das höchste freie ist
  vorgewählt. Einen laufenden Dungeon kann man fortsetzen, mit der Waffe, mit der man
  ihn begonnen hat. Ein neuer Dungeon ersetzt ihn.

Aufbau: `game/levels/hub/` mit `Hub` (Ablauf), `HubView` (Aussehen), `WeaponStand` und
`TrainingDummy`, die Auswahl ist `game/ui/tier_menu.tscn`. Neue Waffen bekommen ihren Platz
von selbst, sie brauchen nur `outline_sprite`.

- Ansehen: `./start.sh hub`, ohne eigenen Spielstand `./start.sh hub keine`, `einige` oder `alle`
- Prüfen: `godot --headless --path game --fixed-fps 60 --script res://tests/run_hub_tests.gd`

## Spielstand

Siege im Dungeon zählen und werden belohnt. Die Hub-Welt ist fertig, das Hauptmenü
führt aber noch nicht hinein. Bis dahin liegen die Waffen im Startraum, und die beim Sieg
getragene bekommt die XP.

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

- Nach dem Endboss zeigt `RewardShow` nacheinander: Pixel fliegen vom Spieler zum HP-Balken
  und lassen ihn wachsen, dann steigen die XP der Waffe, dann erscheint die neue Waffe.
  Erst danach öffnet sich das Portal. Gezählt und gespeichert ist der Sieg schon vorher.
- Ab dem Sieg ist der Spieler unverwundbar. Fällt er zugleich mit dem Boss, zählt es nicht.
- Gespeichert wird der Dungeon bei Schlüssel, Schloss, neuem Raum, Miniboss und Waffentausch.
  Bis es den Hub gibt, setzt ihn fort, wer im Menü dasselbe Tier wählt.
- Klänge der Belohnung: vorläufig die von Kern, Schlüssel und Waffentausch.

Aufbau:

- `Progress` enthält die Regeln. `win(tier, waffe)` ist der einzige Weg, stärker zu werden,
  und gibt zurück, was dazukam.
- `Player.apply_progress()` übernimmt HP und Waffenlevel. Der Schaden steckt in einer Kopie
  des Angriffs, die Waffe selbst bleibt unverändert.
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
- Ansehen: `./start.sh reward`, in Tier 5 mit `./start.sh reward 5`
- Prüfen: `godot --headless --path game --script res://tests/run_save_tests.gd`
