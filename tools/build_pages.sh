#!/usr/bin/env bash
# Baut die ganze Webseite: main unter /, jeden offenen Branch claude/<name>
# unter /vorschau/<name>/, dazu eine Übersicht unter /vorschau/.
# Aufruf im Repo auf main, mit allen Branches geladen:
#   tools/build_pages.sh <godot> <ausgabeordner> <version>
set -euo pipefail

godot=$1
out=$(realpath -m "$2")
version=$3
work=$(mktemp -d)

# Exportiert den Projektordner $1 nach $2 mit der Versionsnummer $3.
export_web() {
	mkdir -p "$2"
	"$godot" --headless --path "$1/game" --import &&
		"$godot" --headless --path "$1/game" --export-release Web "$2/index.html" &&
		test -s "$2/index.wasm" && test -s "$2/index.pck" &&
		python3 "$1/tools/version_web.py" "$2" "$3"
}

export_web . "$out" "$version"

links=""
while read -r ref; do
	name=${ref#refs/remotes/origin/claude/}
	# Namen landen in Pfaden und HTML, deshalb nur Unverdächtiges.
	[[ $name =~ ^[A-Za-z0-9._-]+$ && $name != .* ]] || continue
	git worktree add --quiet --detach "$work/$name" "$ref"
	# Ein kaputter Branch darf die Veröffentlichung von main nicht aufhalten.
	if export_web "$work/$name" "$out/vorschau/$name" "$version-$name"; then
		links+="<a href=\"$name/\">$name</a>"
	else
		echo "::warning::Vorschau für claude/$name ließ sich nicht bauen"
		rm -rf "${out:?}/vorschau/$name"
	fi
	git worktree remove --force "$work/$name"
done < <(git for-each-ref --no-merged HEAD --format='%(refname)' refs/remotes/origin/claude/)

mkdir -p "$out/vorschau"
cat > "$out/vorschau/index.html" <<HTML
<!doctype html>
<html lang="de">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width">
<title>Dungeon Crawl: Vorschau</title>
<style>
body { margin: 0; padding: 24px; background: #1d1f30; color: #fff; font: 18px/1.4 system-ui, sans-serif }
a { display: block; margin: 12px 0; padding: 16px; border-radius: 12px; background: #8ecae6; color: #1d1f30; overflow-wrap: anywhere }
</style>
<h1>Vorschau</h1>
<a href="../">Veröffentlichte Version (main)</a>
${links:-<p>Zurzeit gibt es keine offenen Branches.</p>}
</html>
HTML
