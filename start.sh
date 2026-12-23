#!/usr/bin/env bash
# Startet das Spiel am Desktop. Weitere Argumente gehen an Godot, z. B.
# ./start.sh -e für den Editor oder ./start.sh --fullscreen.
# ./start.sh map zeigt die große Karte mit allen Räumen, ./start.sh map 25 die
# von Level 25 und ./start.sh map 25 7 die in Tier 7.
# ./start.sh teleport startet neben dem schon aktiven Portal zum Miniboss, auch
# hier gehen Levelnummer und Tier (ab 3).
# ./start.sh hub startet in der Hub-Welt mit dem eigenen Spielstand, ./start.sh hub
# keine, einige oder alle mit so vielen Waffen und ohne zu speichern.
# ./start.sh weapons startet den Testraum mit Gegnern und allen Waffen am Boden.
# ./start.sh enemies öffnet den Test Modus mit seinem Menü, ./start.sh enemies
# Rammbock kämpft gleich gegen diesen.
# ./start.sh sounds vergleicht die Vorschläge für Sounds im Dungeon, auch hier geht eine
# Levelnummer. Beim ersten Mal werden sie berechnet, das braucht numpy und scipy, siehe tools/make_sounds.py.
# ./start.sh ouch vergleicht die Ausrufe bei Schaden, ohne Kampf.
# ./start.sh rooms startet in einem Raum mit Innenwänden, ./start.sh rooms
# combat_winding in dieser Vorlage.
# ./start.sh reward zeigt die Belohnung nach dem Endboss, ./start.sh reward 5 die in Tier 5.
# Ein anderes Godot lässt sich mit GODOT=/pfad/zu/godot ./start.sh wählen.
set -euo pipefail
dir="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"

godot="${GODOT:-}"
if [[ -z "$godot" ]]; then
	if [[ -x "$dir/../godot/godot" ]]; then
		godot="$dir/../godot/godot"
	elif ! godot="$(command -v godot)"; then
		echo "Godot 4.8 nicht gefunden. Pfad mit GODOT=/pfad/zu/godot angeben." >&2
		exit 1
	fi
fi

# Neue Grafiken und Skripte muss Godot erst einlesen, etwa nach Klonen oder Pull.
stamp="$dir/game/.godot/start_stamp"
if [[ ! -e "$stamp" || -n "$(find "$dir/game" -path "$dir/game/.godot" -prune -o \
		\( -name '*.png' -o -name '*.ogg' -o -name '*.uid' \) -newer "$stamp" -print -quit)" ]]; then
	"$godot" --headless --path "$dir/game" --import
	touch "$stamp"
fi

if [[ "${1:-}" == enemies ]]; then
	set -- --script "res://tests/enemies_preview.gd" ${2:+-- "$2"}
elif [[ "${1:-}" == map || "${1:-}" == teleport ]]; then
	mode="$1"
	numbers=("${@:2}")
	if [[ ! "${numbers[*]}" =~ ^([0-9]+( ([1-9]|1[0-9]|20))?)?$ ]]; then
		echo "Aufruf: ./start.sh $mode [Levelnummer] [Tier]" >&2
		exit 1
	fi
	set -- --script "res://tests/${mode}_preview.gd" ${numbers[@]:+-- "${numbers[@]}"}
fi

if [[ "${1:-}" == rooms ]]; then
	set -- --script "res://tests/rooms_preview.gd" ${2:+-- "${@:2}"}
fi

if [[ "${1:-}" == hub ]]; then
	if [[ -n "${2:-}" ]]; then
		set -- --script res://tests/hub_preview.gd -- "${@:2}"
	else
		set -- res://levels/hub/hub.tscn
	fi
fi

if [[ "${1:-}" == reward ]]; then
	set -- --script "res://tests/reward_preview.gd" ${2:+-- "${@:2}"}
fi

if [[ "${1:-}" == weapons ]]; then
	shift
	set -- --script res://tests/weapons_preview.gd "$@"
fi

if [[ "${1:-}" == sounds ]]; then
	shift
	if [[ ! -e "$dir/build/dungeon_sounds/index.json" ]]; then
		python3 "$dir/tools/make_sounds.py" dungeon
	fi
	set -- --script res://tests/sounds_preview.gd ${1:+-- "$1"}
fi

if [[ "${1:-}" == ouch ]]; then
	if [[ ! -e "$dir/build/calls/index.json" ]]; then
		python3 "$dir/tools/make_sounds.py" ouch
	fi
	set -- --script res://tests/calls_preview.gd
fi

exec "$godot" --path "$dir/game" --resolution 1440x810 "$@"
