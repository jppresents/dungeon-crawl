# Mehrspieler (Koop)

Versuch auf dem Branch `claude/multiplayer`, vorerst nicht für `main` gedacht.
Der Branch startet ohne Menü direkt in den Koop.

## Entschieden

- **Zusammen gegen den Dungeon.** Alle, die sich verbinden, spielen im selben Level.
  Eigene Treffer schaden Mitspielern nicht.
- **Der Erste ist Host** und berechnet Gegner, Türen und Beute. Geht er, übernimmt der
  Nächste in der Reihenfolge des Beitretens.
- **Jeder berechnet seine eigene Figur selbst**, auch ob sie getroffen wird. Die Steuerung
  reagiert dadurch sofort. Schummeln wäre möglich und ist in Ordnung.
- **Einsteigen geht jederzeit.** Man erscheint neben einem zufälligen Mitspieler.
- **Kämpfe**: Beginnt ein Kampf mit Gittern, werden alle anderen in den Raum
  teleportiert. Wer am Boden liegt, steht dort mit 2 Leben wieder auf, das kostet niemanden etwas.
- **Wiederbeleben**: 3 Sekunden neben dem Besiegten bleiben, der Fortschritt ist sichtbar.
  Er steht mit 2 Leben auf. Den Helfer kostet es 1 Leben, wenn er mehr als 2 hat.
  Liegen alle, beginnt der Level neu, der Fortschritt bleibt wie im Einzelspiel.
- **Beute gilt für alle**: Schlüssel gehören der Gruppe, Kerne heilen jeden.
- **Mehr Mitspieler, mehr Gegner.** Nur Miniboss und Boss bekommen stattdessen mehr Leben.
- **Nichts hält das Spiel an**: Die Karte läuft weiter, die Trefferpause betrifft nur
  die eigene Figur und den getroffenen Gegner.

## Reihenfolge

1. [x] Verbinden, Mitspieler sehen, Level und Kampf gemeinsam
2. [x] Übergabe, wenn der Host geht (eigener Commit)

## Technik

Server ist der gemeinsame `vibe-server` auf jppresents.net. Er verteilt nur Pakete an alle
mit gleichem App-Namen und Raum. `game/addons/vibe_net/` ist eine Kopie seines Clients,
Änderungen gehören ins Original.

| Datei | Aufgabe |
|---|---|
| `net/coop.gd` | Verbindung, Rollen, Reihenfolge. `Coop.session` ist im Einzelspiel leer |
| `net/coop_lobby.gd` | Startbildschirm: sucht den Host oder wird selbst einer |
| `net/dungeon_sync.gd` | Verbindet den Level mit der Sitzung |
| `net/player_state.gd` | Paket jedes Spielers: eigene Figur und Treffer |
| `net/world_state.gd` | Paket des Hosts: Räume, Gegner, Beute, Reihenfolge |

- Beide Pakete gehen 20-mal pro Sekunde raus und enthalten immer den **ganzen** Zustand,
  weil Pakete verloren gehen dürfen. Der Level selbst wird aus dem Seed gebaut.
- **Treffer** auf Gegner sind Ereignisse. Sie stehen so lange im Spielerpaket, bis der
  Host sie im Weltpaket bestätigt.
- Bei Gästen laufen Gegner als Puppen mit 100 ms Verzögerung. Ein gemeldeter Angriff läuft
  dort selbst zu Ende und kann nur die eigene Figur treffen.
- **Übergabe**: Meldet sich der Host 3,5 Sekunden nicht, macht der Nächste der Reihe aus
  seinen Puppen echte Gegner und führt denselben Level weiter. So lange stehen die Gegner
  still. Kommt der alte Host zurück (Handy war in einer anderen App), wird er Gast und
  erscheint neben einem Mitspieler. Es gilt der Host mit der höheren `term`.
- Ändert sich ein Paketformat, `Coop.APP` hochzählen. Sonst verstehen sich zwei Versionen falsch.

Ohne echte Mitspieler testen, in einem eigenen Raum: `./start.sh -- --room=test`, im
Browser `?room=test`. `--server=127.0.0.1:8070` nimmt am Desktop einen anderen Server.

## Offen

- Bildrate auf dem Handy mit mehreren Spielern und Gegnern
- Fühlen sich 0,7-faches Zusatzleben je Mitspieler beim Boss und ein Gegner mehr richtig an?
