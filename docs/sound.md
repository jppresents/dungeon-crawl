# Sound

Wie die Soundeffekte entstehen, was sich einstellen lässt und wie man einen einzelnen
überarbeitet.

## Entschieden

- Wir bauen alle Soundeffekte selbst, auch keine freien Aufnahmen (CC0). Sie sollen modern
  klingen, nicht nach PC-Speaker.
- **Angriff**: Physik "Ausgewogen", die Armbrust "Schwer und dumpf"
- **Treffer**: Kino "Hart und eng", nur der erste Schlag ohne Nachklappern
- **Besiegt**: Nur dann prasseln Trümmer.
- **Kein Schaden** (Schild, Schutz des Wächtersteins, Statue): Physik "Klingender Stahl"
- **Gegner**: Energie "Glut", ausgewogen. **Bosse**: "Glut", groß und bedrohlich.
- **Eigener Schaden**: Der Golem ruft kurz, hell und freundlich, als einzige Stimme im
  Spiel. Es ist ein sanftes, hohes "Au",
  "Original" in `CALLS` und `VOICES`.
- **Schritte, Rennen und Rolle** sind dezent, weil sie ständig zu hören sind. Schritte
  sind nur ein flacher, trockener Luftstoß ohne Hall.
- **Tod**: Der Golem zerfällt wie die Gegner.
- **Dungeon**: vorerst "Stein", ausgewogen
- **Menü**: Knöpfe klicken beim Auslösen. Auf- und Zuklappen nutzt den Luftzug des Ansturms.
- "Geschafft" und "Besiegt" werden kurze Musik-Jingles.

## Einen Sound ändern lassen

Am schnellsten geht es mit drei Angaben:

1. **Welcher**: Name aus der Tabelle unten oder die Situation ("Hammer trifft Schild")
2. **Was stört**: zu dumpf, zu schrill, zu lang, zu leise, zu künstlich, zu wenig Wucht
3. **Wie weit**: ein bisschen oder deutlich, gern mit Vergleich ("mehr wie der Speer")

| Eindruck | Regler |
|---|---|
| zu dumpf | `bright` höher, `sub` niedriger |
| zu schrill, zu spitz | `bright` niedriger, `drive` niedriger |
| zu wenig Wucht | `sub` und `heft` höher, `stone` niedriger |
| klingt zu klein oder zu groß | `size` höher oder niedriger, bei Gegnern `deep` |
| klingelt zu lang | `ring` niedriger |
| zu viel Hall | `room` niedriger, `rt` kürzer |
| zu brav, zu sauber | `drive` höher |
| zu verzerrt, matschig | `drive` niedriger |
| zu laut oder zu leise | `level` des Klangs, in dB |
| Schwung kommt zu früh oder zu spät | `windup` und `active` in `WEAPONS` |
| nur eine Fassung gefällt nicht | Startwert in `SEEDS` ändern, würfelt neu |
| zu künstlich, piepsig | mehr Teiltöne oder breitere Bänder, also die Funktion selbst |

## Berechnen und anhören

```
python3 tools/make_sounds.py spiel                  # alle Sounds im Spiel, etwa 40 s
python3 tools/make_sounds.py spiel hit_hammer kill  # nur diese
python3 tools/make_sounds.py dungeon                # Dungeon zum Vergleichen, etwa 2 min
python3 tools/make_sounds.py dungeon key            # nur diesen Klang, in allen Vorschlägen
```

Es braucht `numpy`, `scipy` und für `spiel` auch `soundfile`, am besten in einer eigenen
Umgebung: `python3 -m venv build/venv`, dann `build/venv/bin/pip install numpy scipy
soundfile` und `build/venv/bin/python` statt `python3`. Fehlt dem System `ensurepip`, legt
`python3 -m venv --without-pip` die Umgebung an, `pip` kommt dann über `get-pip.py` hinein.

Anhören:

- Eine Datei: `pw-play game/assets/sounds/hit_hammer_1.ogg`
- Waffen und Treffer: `./start.sh weapons`
- Abprallen: `./start.sh enemies Schildträger`
- Aufprall und Benommenheit: `./start.sh enemies Rammbock`
- Ein bestimmter Gegner: `./start.sh enemies Stampfer`
- Ausrufe bei Schaden, ohne Kampf: `./start.sh ouch`, neu berechnen mit `make_sounds.py ouch`
- Dungeon in allen Fassungen: `./start.sh sounds`

Nur die geänderten Namen neu berechnen. Die OGG-Dateien sind bei jedem Lauf Byte für Byte
anders, auch wenn der Klang gleich bleibt, und stünden sonst alle im Commit.

## Welcher Klang wann spielt

Dateien liegen in `game/assets/sounds/` und heißen `<Name>_<Fassung>.ogg`. Jeden Klang gibt
es in drei Fassungen.

| Name | Wann | Funktion | Regler |
|---|---|---|---|
| `attack_<Waffe>` | Angriff beginnt | `attack_physik` | `BALANCED`, Armbrust `DULL` |
| `hit_<Waffe>` | Treffer mit Schaden | `hit_kino` | `HARD` |
| `block_<Waffe>` | Treffer ohne Schaden | `hit_physik` | `RINGING` |
| `kill` | ein Gegner zerfällt, zusätzlich zum Treffer | `kill` | `HARD`, `BREAK` |
| `hurt` | der Spieler verliert Leben | `call`, `voice` | `CALLS`, `VOICES`, gewählt in `HURT_CHOICE` |
| `crash` | Rammbock oder Boss prallt im Ansturm gegen die Wand | `crash` | `HARD`, `WALL` |
| `rush` | Ansturm von Rammbock und Bossen, verstummt beim Aufprall | `rush` | `BASE`, in `EVENTS` |
| `stun` | der Spieler wird beim Rennen benommen, zusätzlich zu `hurt` | `stun` | `BASE`, in `EVENTS` |
| `roll`, `step`, `run`, `death` | Rolle, Schritt, Schritt beim Rennen, Tod | `roll`, `footstep`, `death` | in `EVENTS` |
| `plink` | Pfeil oder Bolzen trifft die Wand | `plink` | in `EVENTS` |
| `power` | eine Stufe der Spezialfähigkeit ist geladen, bei Stufe 2 höher | `power` | in `EVENTS` |
| `special` | Spezialfähigkeit ausgelöst, zusätzlich zum Klang der Waffe | `special` | in `EVENTS` |
| `click` | Knopf ausgelöst | `click` | in `EVENTS` |
| `menu_open`, `menu_close` | Menü im Test Modus und Karte klappen auf oder zu | `fold` | in `EVENTS` |
| `enemy_<Aktion>` | siehe unten | `enemy_<Aktion>` | `FOE`, Lautstärke in `ENEMY` |
| `boss_<Aktion>` | dasselbe bei Bossen | `enemy_<Aktion>` | `BOSS`, Lautstärke in `ENEMY` |

`<Waffe>` ist `sword`, `daggers`, `spear`, `hammer`, `scythe`, `bow` oder `crossbow`. Im
Angriff der Armbrust steckt das Nachladen, in dem des Bogens das Spannen.

## Wie ein Klang entsteht

Alles steht in `tools/make_sounds.py`. Es gibt nur zwei Rohstoffe: Rauschen und gedämpfte
Schwingungen. Der Weg ist immer derselbe:

1. **Zufall festlegen** (`seeded`): Name und Fassung bestimmen den Zufall, ein erneuter Lauf
   klingt also gleich. Bei Waffen weichen `air`, `blade` und `stone` je Fassung bis zu 7 % ab.
2. **Schichten mischen**: Die Funktion aus der Tabelle legt Bausteine übereinander.
3. **Raum** (`room`): Hall einer Steinkammer, ebenfalls berechnet. Schwünge bekommen die Hälfte.
4. **Endstufe** (`master`): Sättigung für Bass und Rest getrennt, etwas mehr Höhen, dann
   dieselbe empfundene Lautstärke für alle Klänge plus `level`, zuletzt ein Begrenzer.

Weil die Endstufe die Lautstärke angleicht, ändert mehr `sub` den Charakter und nicht, wie
laut etwas ist. Lauter und leiser geht nur über `level`.

### Aktionen der Gegner

| Name | Wer |
|---|---|
| `charge` | Aufladen vor jedem Angriff, endet genau beim Schlag |
| `swing` | Steinwächter, Schildträger, Schläfer, Spalter |
| `bite` | Schwarm, Hälften des Spalters |
| `shot`, `lob`, `beam` | Geschütz, Mörser, Strahler |
| `blast` | Einschlag des Mörsers, Kernsprenger |
| `dash` | Umkreiser |
| `slam` | Springer, Stampfer, Wühler |
| `summon` | Beschwörer |
| `spawn` | jeder beim Erscheinen |
| `wake`, `jump`, `dig`, `ward` | Schläfer erwacht, Springer springt ab, Wühler gräbt sich ein, Wächterstein schützt |

Welche Fähigkeit eines Bosses wie klingt, steht in `SKILL_ACTIONS` in
`game/sound/enemy_sounds.gd`.

### Bausteine

| Baustein | Klingt nach | Wie |
|---|---|---|
| `stone` | Stein | 46 dichte Schwingungen, die fast sofort verklingen |
| `steel` | Klinge | Obertöne eines freien Stabs, dazu schwache Zwischentöne, leicht verstimmt |
| `wood` | Holz | wenige tiefe Schwingungen, kurz |
| `crack` | Knall | wenige Millisekunden Rauschen, der allererste Moment |
| `thud` | Tiefbass | Ton, der schnell nach unten fällt, mit dumpfem Stoß |
| `crumble` | Trümmer | viele kleine Steine in zufälliger Größe und Zeit |
| `air_physical` | Schwung | Luftwirbel entlang der Klinge, außen schnell und hell |
| `string` | Sehne | Schnarren, Holz, Knarzen, Klicken beim Nachladen |
| `energy` | Glühen | Rauschen durch sehr schmale, wandernde Bänder |
| `arcs` | Funken | winzige zufällige Entladungen |
| `daze` | dröhnender Schädel | Metall, das immer langsamer von Ohr zu Ohr kreist |
| `bell` | Glocke | weiche, leicht verstimmte Teiltöne |
| `paint` | beliebiges Rauschen | Spektrum frei über die Zeit gezeichnet |

Kein Baustein nutzt nackte Dauertöne. Sie klängen sofort nach PC-Speaker.

## Regler

### Charakter (`BASE`, `BALANCED`, `DULL`, `RINGING`, `HARD`)

Gelten für alle Waffen zugleich. `BASE` ist die Grundlage der anderen: Wer dort etwas ändert,
ändert vieles auf einmal.

| Regler | Bedeutung | Sinnvoll |
|---|---|---|
| `size` | größer und tiefer | 0,7 bis 2 |
| `bright` | Höhen und Schärfe des Knalls | 0,5 bis 1,6 |
| `ring` | wie lang und laut die Klinge nachklingt | 0,2 bis 3 |
| `sub` | Tiefbass, wirkt stark bei schweren Waffen | 0 bis 1,5 |
| `room` | Hallanteil | 0 bis 0,4 |
| `rt` | Länge des Halls in Sekunden | 0,3 bis 1,5 |
| `drive` | Sättigung: dichter und aggressiver | 1 bis 3,5 |

### Je Waffe (`WEAPONS`)

| Regler | Bedeutung |
|---|---|
| `windup`, `active` | wie in der `.tres` der Waffe, der Schwung gipfelt danach |
| `air` | Tonlage des Schwungs in Hz |
| `heft` | Gewicht von 0 bis 1: Bass, Länge, Wucht |
| `blade` | Grundton der Klinge in Hz, 0 bei Schusswaffen |
| `ring` | Nachklang der Klinge in Sekunden |
| `stone` | tiefste Schwingung des getroffenen Steins in Hz, tiefer klingt massiver |
| `contact` | Dauer der Berührung in Sekunden, länger klingt weicher |
| `level` | Lautstärke in dB gegenüber dem Schwert |

`air`, `blade` und `stone` wirken auf Angriff, Treffer und Abprallen, soweit sie dort
vorkommen. `BREAK` und `WALL` sind solche Sätze für Zerfall und Aufprall.

### Übrige Ereignisse (`EVENTS`)

Je Zeile Funktion, Charakter und Lautstärke. Feinheiten wie die Zahl der Trümmer stehen
direkt in der Funktion.

### Zufall (`SEEDS`)

Ein geänderter Regler würfelt nicht neu, man hört also nur ihn. Eine andere Zahl in `SEEDS`
würfelt neu, aber für alle Klänge dieses Charakters. Soll nur ein Name neu gewürfelt werden,
bekommt er in `make_game` einen eigenen Zusatz, etwa `take + 10`.

### Gegner und Bosse (`FOE`, `BOSS`)

| Regler | Bedeutung |
|---|---|
| `tone` | Grundton des Leuchtens in Hz |
| `chord` | Vielfache davon, krumme Zahlen klingen unheimlicher |
| `width` | Breite der Bänder in Oktaven: schmal klingt nach Glas, breit nach Hauch |
| `fall` | Tonhöhe beim Ausklingen in Oktaven, negativ fällt |
| `arcs` | Knistern |
| `body`, `glow` | Anteil von Stein und Leuchten |
| `deep` | größer und tiefer |

## Im Spiel

Alles liegt in `game/sound/`:

| Skript | Aufgabe |
|---|---|
| `sound_pool.gd` | spielt Dateien ab, wählt die Fassung, blendet aus |
| `combat_sounds.gd` | Waffen, Treffer, Abprallen, Zerfall. Testraum und Dungeon hängen es ein. |
| `player_sounds.gd` | Schritte, Rolle, Benommenheit, Tod, Pfeil an der Wand |
| `enemy_sounds.gd` | alles, was Gegner und Bosse tun |
| `dungeon_sounds.gd` | Gitter, Schlösser, Fundstücke, Wellen, Portale |
| `ui_sounds.gd` | Knöpfe, Menü und Karte, läuft immer |

| Einstellung | Bedeutung |
|---|---|
| `DUCK` | so viel leiser wird alles andere, wenn der Golem Schaden nimmt. Sein Ruf hat Vorrang (`play_urgent`) und eine eigene Stimme. |
| `VOICES` | so viele Klänge gleichzeitig, danach wird einer abgeschnitten |
| `FADE` | so schnell verstummen abgebrochene Klänge |
| `spread` in `play` | zufällige Tonhöhe, meist 3 bis 5 % nach oben und unten |
| `HIT_GAP`, `GAP` | Gleiches innerhalb dieser Zeit klingt nur einmal |
| `BLOCK_GAP` | Pause, nach der ein Abprallen als neuer Schlag gilt |
| `STEP_DISTANCE` | Abstand der Schritte, folgt der Laufbewegung |
| `LEAD` | so früh vor dem Schlag beginnen anschwellende Klänge |
| `BOSS_PITCH` | Bosse spielen zusätzlich tiefer |

Rolle und Schaden brechen den Angriff ab, dann verstummt auch sein Klang. Der Ansturm
verstummt beim Aufprall.

## Dungeon

Im Spiel ist vorerst "Stein", "Ausgewogen" (`DUNGEON_CHOICE`). `./start.sh sounds` vergleicht
16 Fassungen der elf Ereignisse in einem echten Dungeon: Q und E wählt das Ereignis, F1 bis F4
die Art, 1 bis 4 die Stärke, R spielt es nochmal, T übernimmt die Auswahl für alle. Beim
Beenden steht die Auswahl im Terminal.

| Name | Wann |
|---|---|
| `dungeon_swap` | Waffe getauscht |
| `dungeon_gate_close`, `dungeon_gate_open` | Gitter schließen und öffnen sich |
| `dungeon_unlock` | Schloss geöffnet |
| `dungeon_key`, `dungeon_heal` | Schlüssel oder Kern eingesammelt |
| `dungeon_wave` | jede weitere Welle, zur ersten schließen sich die Gitter |
| `dungeon_cleared` | Raum mit Gittern geschafft |
| `dungeon_portal` | Portal erscheint |
| `dungeon_teleport_out`, `dungeon_teleport_in` | Golem löst sich auf und setzt sich zusammen |

Die Arten stehen in `STYLES`, die Stärken in `STRENGTHS`, Funktion und Lautstärke in
`DUNGEON`. `mech` ist der Anteil von Stein und Metall, `chime` der von Glocken und `note` deren
Grundton in Hz. Die Dateien zum Vergleichen liegen in `build/dungeon_sounds/`, nicht im Repo.

## Etwas Neues ergänzen

- **Neue Waffe**: Zeile in `WEAPONS` unter dem Dateinamen ihrer `.tres`, dann
  `spiel attack_<Name> hit_<Name> block_<Name>`. Ein Test prüft, dass keine Datei fehlt.
- **Neues Ereignis**: Funktion schreiben, Zeile in `EVENTS`, berechnen, in
  `game/sound/` mit einem Signal verbinden und im Test ergänzen.
- Danach einmal `godot --headless --path game --import`, `start.sh` macht das selbst.

Was noch keinen Sound hat, steht in [todo.md](../todo.md).
