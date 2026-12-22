#!/usr/bin/env bash
# Startet das Spiel am Desktop. Weitere Argumente gehen an Godot, z. B.
# ./start.sh -e für den Editor oder ./start.sh --fullscreen.
# ./start.sh map zeigt die große Karte mit allen Räumen, ./start.sh map 25 die
# von Level 25.
# ./start.sh teleport startet neben dem schon aktiven Portal zum Miniboss, auch
# hier geht eine Levelnummer.
# ./start.sh weapons startet den Testraum mit Gegnern und allen Waffen am Boden.
# ./start.sh enemies öffnet den Testraum mit der Gegnerliste, ./start.sh enemies
# Rammbock kämpft gleich gegen diesen. Fehlen die Gegner im ausgecheckten Branch,
# startet der Ordner, in dem claude/gegnerabwechslung ausgecheckt ist.
# Ein anderes Godot lässt sich mit GODOT=/pfad/zu/godot ./start.sh wählen.
set -euo pipefail
dir="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"

if [[ "${1:-}" == enemies && ! -e "$dir/game/tests/enemies_preview.gd" ]]; then
	other="$(git -C "$dir" worktree list --porcelain | awk '
		/^worktree / { path = substr($0, 10) }
		$0 == "branch refs/heads/claude/gegnerabwechslung" { print path }')"
	if [[ -z "$other" || ! -e "$other/game/tests/enemies_preview.gd" ]]; then
		echo "Die Gegner sind hier nicht dabei. Erst claude/gegnerabwechslung auschecken." >&2
		exit 1
	fi
	echo "Starte die Gegner aus $other"
	exec "$other/start.sh" "$@"
fi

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
		\( -name '*.png' -o -name '*.uid' \) -newer "$stamp" -print -quit)" ]]; then
	"$godot" --headless --path "$dir/game" --import
	touch "$stamp"
fi

if [[ "${1:-}" == map || "${1:-}" == teleport ]]; then
	mode="$1"
	seed="${2:-}"
	if [[ -n "$seed" && ! "$seed" =~ ^[0-9]+$ ]]; then
		echo "Aufruf: ./start.sh $mode [Levelnummer]" >&2
		exit 1
	fi
	set -- --script "res://tests/${mode}_preview.gd" ${seed:+-- "$seed"}
fi

if [[ "${1:-}" == weapons ]]; then
	shift
	set -- --script res://tests/weapons_preview.gd "$@"
fi

exec "$godot" --path "$dir/game" --resolution 1440x810 "$@"
