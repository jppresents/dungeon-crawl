# Kampf und Gegner

## Entschieden

- Echtzeit, direkte Steuerung
- Mehrere Hauptwaffen mit eigenem Gefühl, man trägt immer genau eine.
- Die Waffe wählt man in der Hub-Welt, siehe [progression.md](progression.md). Im Dungeon
  wechselt man sie nicht.
- Die Kamera folgt dem Spieler, damit nie unter den Bedienelementen gekämpft wird
- Gegner unterscheiden sich vor allem im Verhalten, jeder verlangt eine andere Reaktion.
  Erst Abwechslung, der Schwierigkeitsgrad kommt später.
- Zwischenbosse haben immer 2 Fähigkeiten, Endbosse 3 bis 4, möglichst von den normalen
  Gegnern übernommen. Beim Endboss passt der Körper zu den ersten beiden, der Kopf zu den
  neuen. Endbosse sind größer.
- Der Spalter ist eine Fähigkeit für Endbosse: Er zerfällt in zwei Zwischenbosse, die alles
  andere können. Ein Boss, der beschwört, ruft drei auf einmal.
- Wächterstein, Schwarm und Schläfer werden keine Bosse.
- Wer die Rolle gedrückt hält, rennt danach. Das ist nur zum Reisen durch geräumte Räume
  gedacht und deshalb im Kampf riskant, aber nirgends gesperrt.
- Stärkere Gegner und Bosse erkennt man an zwei getrennten Stufen von 0 bis 3: Das
  Material zeigt mehr Leben (Basalt, Eisen, Obsidian), Aufsätze zeigen mehr Schaden
  und schnellere Angriffe (Dornen, Hörner, große glühende Hörner). Die Größe bleibt gleich.
- Spieler und Gegner haben HP-Balken statt einzelner Trefferpunkte. Der Spieler beginnt mit
  50, krumme Werte bei Gegnern sind in Ordnung.
- Kerne heilen einen Anteil des vollen Lebens: kleine 20 %, große 75 %.

## Umgesetzt im Testraum

Steht zum Ausprobieren, die Regeln darunter bleiben Vorschläge.

- Grundangriff, Ausweichrolle, Nahkämpfer, Schütze, Trefferfeedback
- Rolle mit 2 Sekunden Cooldown (Wunsch des Projektinhabers, Dauer im Test)
- Rennen nach der Rolle, siehe [Rennen](#rennen)
- Sound für Angriffe, Treffer und Abprallen, siehe [sound.md](sound.md)
- Wellen: erst nur Nahkämpfer und Schützen, ab Welle 5 gemischt mit allen anderen.
  Nach Welle 12 wiederholt sich die letzte.
- **Menü**: "Test Modus" im Hauptmenü beginnt mit einem Menü. Solange es offen ist, steht
  das Spiel still. Beim Kampf bleibt oben rechts ein Pfeil nach links, der es wieder
  öffnet. Der Pfeil nach rechts führt dann zurück in den angehaltenen Kampf.
- **Einzelne Gegner**: Der Knopf "Gegner" zeigt eine Liste. Wächterstein
  und Kernsprenger kommen mit Begleitung.
  Nach dem Tod beginnt der Raum neu.
- **Stufen**: Über den Listen für Gegner, Miniboss und Boss stellt man Leben und Schaden
  von 0 bis 3 ein. Sie gelten ab dem nächsten Kampf, für die Wellen nicht.
- **Schütze**: hält Abstand und braucht freie Sicht. Zielt mit dünner Linie mit,
  legt sich mit breiter Linie fest und schießt dann. Zur Seite laufen genügt.
- **Zielhilfe**: Beim Laufen zählt der nächste Gegner grob in Laufrichtung, im
  Stehen der nächste in jeder Richtung. Ohne Gegner geht der Schlag nach vorn.
- **Bosstest**: "Miniboss" zeigt alle Zwischenbosse. Bei "Boss" wählt man erst den
  Körper, der Kopf startet dann den Kampf. "4 Skills" gibt dem Kopf beide Fähigkeiten
  seines Zwischenbosses mit. Nach Sieg oder Tod beginnt derselbe Kampf neu.
- Angriff gedrückt halten schlägt weiter
- Die Rolle geht durch Gegner hindurch und bricht Ausholen und Erholung ab
- Treffer bringen Gegner ins Stocken, unterbrechen aber keinen begonnenen Schlag
- Gegner finden um Hindernisse herum, siehe [Innenwände](#innenwände).

Werte zum Abstimmen: `actors/player/weapons/` für die Waffen, `swing.tres` und `shot.tres` für die Gegner,
`player.gd` für Rolle und Rennen, die Szenen der Figuren für Leben und Tempo.

## Innenwände

Umgesetzt als Vorschlag. Hohe Hindernisse sind Wände, Säulen und Lampen, niedrige
sind Brüstungen.

| Was | Hohe Hindernisse | Niedrige Hindernisse |
|---|---|---|
| Laufen, Rolle, Ansturm, Stoß, Graben | außen herum | außen herum |
| Springen | darüber, landet auf der nächsten freien Stelle | ebenso |
| Schläge, Schüsse, Strahl, Ringwelle, Explosion des Kernsprengers | werden aufgehalten | gehen darüber |
| Mörser | darüber | darüber |
| Beschworene | erscheinen beim Beschwörer, wenn eine Wand im Weg ist | auf der nächsten freien Stelle |

- **Wegfindung**: `game/core/room_nav.gd` kennt je Raum alle Hindernisse. Bei freier Bahn
  laufen Gegner geradeaus, sonst suchen sie fünfmal pro Sekunde einen Weg (A* auf einem
  8-Pixel-Raster je Körpergröße). Neue Gegner nutzen `approach()` in `enemy.gd`.
- Für Bosse gilt dasselbe. Ansturm und Klingenstoß beginnen sie nur bei freier Bahn
  (`needs_path`), Schläge und Wellen nur ohne Wand dazwischen (`needs_sight`).
- Der Rammbock rennt nur bei freier Bahn los. Weicht man aus, prallt er auch gegen
  Innenwände und Brüstungen und ist benommen.

## Rennen

Umgesetzt nach Vorgaben des Projektinhabers. Die Werte stehen in `player.gd`.

| Regel | Wert | Einstellung |
|---|---|---|
| Tempo steigt nach der Rolle gleichmäßig | von 125 auf 210 in 1,5 s | `sprint_speed`, `sprint_build_up` |
| Schonfrist nach der Rolle | 0,5 s | `sprint_grace` |
| Benommen nach einem Treffer | 1,5 s | `sprint_stun_time` |
| Stehen, ohne dass das Rennen endet | 0,1 s | `sprint_pause` |
| Winkel zur Wand, ab dem das Rennen endet | 30° | `sprint_wall_angle` |

- Es endet beim Loslassen, beim Angriff, nach einem Treffer, beim Stehenbleiben und
  an Hindernissen. Danach braucht es eine neue Rolle. Die kurze Pause erlaubt
  Richtungswechsel mit der Tastatur.
- Wer frontal oder schräg gegen Wand, Säule, Brüstung oder geschlossene Tür rennt, läuft
  mit normalem Tempo weiter und wird nicht benommen. Nur wer sie flach streift, rennt weiter.
- Nach der Schonfrist zählt schon das Berühren eines Gegners als Treffer, auch bei Bossen.
  Unter der Erde oder in der Luft sind sie nicht zu berühren. Davor kosten nur ihre
  Angriffe Leben, und niemand wird benommen.
- Benommen kann man weder laufen noch angreifen oder rollen. Sterne zeigen es an.
- Der Cooldown der Rolle steht beim Rennen still. Auf dem Knopf steht so lange "Sprint".
- Rolle und Rennen ziehen zwei verblassende Nachbilder der Figur hinter sich her
  (`GHOSTS` und `GHOST_DELAY` in `player_view.gd`). Dazu kommen Staubwölkchen
  (`step_dust` und `roll_dust` in `effect.gd`).

## Hauptwaffen

Umgesetzt.

| Waffe | Schaden | Dauer | Reichweite | Besonderheit |
|---|---|---|---|---|
| Schwert | 10 | 0,32 s | 36 | Startwaffe, Bogen 120° |
| Dolche | 10 | 0,2 s | 24 | schnell, kaum Rückstoß |
| Speer | 10 | 0,4 s | 60 | schmaler Stich, trifft hintereinander |
| Kriegshammer | 30 | 0,95 s | 40 | holt lange aus, riesiger Rückstoß |
| Sense | 20 | 0,75 s | 42 | Rundumschlag |
| Bogen | 10 | 0,55 s | bis zur Wand | zielt nur bei freier Sicht |
| Armbrust | 30 | 1,5 s | bis zur Wand | schießt sofort, lädt danach lange nach |

- Jede Waffe hat eine Spezialfähigkeit in zwei Stufen, siehe [abilities.md](abilities.md).
- Drüberlaufen tauscht. Dieselbe Stelle tauscht erst wieder, wenn man weggegangen ist.
  In Schlag, Rolle und Teleport wird nicht getauscht. In der Nähe steht der Name.
- `./start.sh weapons` öffnet den Testraum mit Gegnern und allen Waffen.
- Eine neue Waffe ist eine `.tres` mit `WeaponData`, ein Sprite in `weapons()` in
  `tools/make_sprites.py`, ein Eintrag in `weapon_roster.gd` und eine Spezialfähigkeit.
- Pfeile fliegen auch in Nachbarräume. Getroffene Gegner wachen dort auf.

## Vorschlag: Grundregeln

- Bewegung in alle Richtungen, sofortige Reaktion
- Grundangriff, Ausweichrolle mit kurzer Unverwundbarkeit, dazu Fähigkeiten
- Jeder Gegnerangriff kündigt sich sichtbar an. Wer getroffen wird, soll wissen warum.
- Wenige gefährliche Gegner statt großer Horden

### Angriffsphasen

Jeder Angriff von Spieler und Gegnern hat drei Phasen, deren Dauer in den Daten
steht und nicht in der Animation:

`Ausholen -> Treffer aktiv -> Erholung`

Eingaben kurz vor Ende der Erholung werden gepuffert.

### Schaden

Ein zentraler Weg für jeden Schaden: Trefferfläche -> Schadensdaten
(Menge, Art, Rückstoß, Effekte) -> Gesundheitskomponente des Ziels.
Spieler, Gegner und zerstörbare Objekte nutzen dieselben Komponenten.

### Trefferfeedback

Kurzes Einfrieren, Aufblitzen, Rückstoß, Kamerawackeln und Sound.
Gehört in Meilenstein 1, weil sich der Kampf ohne nicht beurteilen lässt.
Trefferpause und Kamerawackeln stehen für alle Level in `hit_feedback.gd`.
Kamerawackeln und Blitzen sind abschaltbar (`game_feel.gd`).

### Gegner

Alle sind umgesetzt. Werte stehen in der Szene und den `.tres` im jeweiligen Ordner
unter `game/actors/`.

| Gegner | Ordner | Verhalten | Gegenmittel |
|---|---|---|---|
| Steinwächter | `melee` | läuft heran, holt aus, schlägt | ausweichen |
| Geschütz | `ranged` | hält Abstand, schießt | zur Seite laufen |
| Rammbock | `charger` | rennt geradeaus, an der Wand benommen | in die Wand locken |
| Springer | `jumper` | springt über alles auf die markierte Stelle | Fläche verlassen, Landung bestrafen |
| Wühler | `burrower` | unter der Erde unangreifbar, bricht hervor | Erdhügel beobachten |
| Umkreiser | `orbiter` | kreist, stößt zu, weicht zurück | geduldig kontern |
| Mörser | `mortar` | wirft über Säulen, Einschlag markiert | in Bewegung bleiben |
| Strahler | `beamer` | steht fest, dreht einen Strahl nach, der nach der Unverwundbarkeit erneut trifft | mitlaufen, Säulen nutzen |
| Stampfer | `stomper` | zäh, schickt eine Ringwelle | durchrollen oder weit weg sein |
| Schildträger | `shield_bearer` | von vorn geschützt, dreht sich langsam | umlaufen oder Stoß abwarten |
| Schläfer | `sleeper` | als Statue unverwundbar, schleicht nur, wenn man wegsieht | Angriff herauslocken |
| Spalter | `splitter` | zerbricht in zwei schnelle Hälften | Zeitpunkt wählen |
| Schwarm | `mite` | vier Splitterlinge, die ein Treffer besiegt | mehrere auf einmal treffen |
| Wächterstein | `warden` | macht bis zu zwei Verbündete unverwundbar, flieht | zuerst besiegen |
| Beschwörer | `summoner` | ruft Splitterlinge, sie zerfallen mit ihm | unterbrechen, Druck machen |
| Kernsprenger | `bomber` | zündet neben dem Spieler, trifft auch Gegner | anschlagen und wegstoßen |

Leben auf Stufe 0. Es liegt knapp unter vollen Zehnern: Mit einer Waffe ohne Level braucht
jeder so viele Treffer wie früher mit einzelnen Punkten (`test_enemy_type_hits_to_kill`), und
schon die ersten Waffenlevel sparen einen Treffer.

| Gegner | Leben | Gegner | Leben |
|---|---|---|---|
| Splitterling | 8 | Beschwörer | 27 |
| Spalterhälfte | 9 | Mörser | 28 |
| Kernsprenger | 16 | Wühler | 29 |
| Geschütz | 17 | Schildträger | 30 |
| Umkreiser | 18 | Rammbock | 33 |
| Wächterstein | 19 | Schläfer | 36 |
| Spalter | 22 | Strahler | 38 |
| Steinwächter | 24 | Stampfer | 44 |
| Springer | 26 | | |

Regeln für neue Gegner:

- Eintrag in `enemy_roster.gd`, in `enemy_counts` (`dungeon_config.gd`) und unter
  `new_enemies` in einem Tier, dann erscheint er im Testraum und im Dungeon. Prüfung in `run_enemy_tests.gd`.
- Höchstens zwei Gegner pro Gruppe greifen aus der Ferne an (`FROM_AFAR`).
- Türkis heißt geschützt, Rot gefährlich. Abgeprallte Treffer sprühen Funken.

### Stufen

`health_tier` und `damage_tier` in `enemy.gd`. Im Dungeon bestimmt sie das
[Tier](level-generation.md#tiers). Die Werte sind Startwerte zum Abstimmen.

- Leben: je Stufe halb so viel mehr wie auf Stufe 0, aufgerundet.
- Tempo: je Schadensstufe sind Angriffe 10 % schneller, auf Stufe 3 also 30 %. Das gilt für
  Ausholen, Erholung und die Pausen dazwischen. Trefferphase, Geschosse und Benommenheit
  bleiben gleich, damit Reichweiten und Warnflächen stimmen.
- Schaden: 10 auf Stufe 0 und je Stufe 10 mehr. Der Kernsprenger beginnt bei 20, weil er nur einmal trifft.
  Seine Explosion macht an anderen Gegnern 30 und wächst nur gegen den Spieler.
- Gerufene Splitterlinge und Hälften erben beide Stufen.
- Der Wächterstein greift nicht an und trägt deshalb nie Aufsätze.

### Bosse

Umgesetzt in `game/actors/bosses/`.

| Zwischenboss | `id` | Körper | Kopf |
|---|---|---|---|
| Steinkoloss | `colossus` | Faust | Laser |
| Donnerwidder | `thunder` | Ringwelle | Ansturm |
| Springwächter | `leaper` | Schild und Stoß | Sprung |
| Klingenpriester | `priest` | drei Splitterlinge rufen | Klingenstoß |
| Bombarde | `bombard` | drei Mörserwürfe | Schuss als Fächer |
| Bohrkern | `drill` | Explosion | Eingraben |
| nur als Kopf | `geode` | | Spalten |

- Der Endboss hat den Körper des Zwischenbosses und einen fremden Kopf, das ergibt 30
  Paarungen. Nicht zusammen kommen Ansturm und Klingenstoß, Sprung und Eingraben, Laser und
  Schuss, weil sie dieselbe Reaktion verlangen (`TOO_SIMILAR` in `boss_roster.gd`).
- Ein Boss wählt die Fähigkeit, die am längsten nicht dran war und gerade passt. Der Kopf
  beginnt. Treffer bringen ihn nicht ins Stocken und unterbrechen nichts.
- Leben: 96 und 176. Mit Geodenkopf 116, danach zwei Hälften mit je 57.
- **Vorschlag**: Körper wie der Zwischenboss desselben Dungeons, dann kennt man zwei
  Fähigkeiten schon. 3 Fähigkeiten ab Tier 3, 4 ab Tier 8.
- Köpfe müssen sichtbar im Körper stecken, nie schweben (Wunsch des Projektinhabers). Wie
  tief, steht je Kopf in `SINK` in `boss_view.gd`. Nur die Kuppel sitzt auf Federn.
- Beim Eingraben verraten ihn mehrere kleine, wandernde Hügel statt eines großen (ebenso).
- Neue Fähigkeit: Unterklasse von `BossSkill` und eine `.tres` in `skills/`, Warnung und
  Teile in `boss_view.gd`. Neuer Boss: `.tres` in `data/`, Eintrag in `boss_roster.gd`,
  Teile in `tools/make_boss_sprites.py`. Prüfung in `run_boss_tests.gd`.
