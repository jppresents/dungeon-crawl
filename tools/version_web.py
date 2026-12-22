#!/usr/bin/env python3
"""Macht den Web-Export unabhängig vom Browser-Cache.

Aufruf nach dem Godot-Export: tools/version_web.py build/web <version>

GitHub Pages erlaubt Browsern, Dateien zehn Minuten lang ungeprüft
weiterzuverwenden. Deshalb:
- Engine und Spieldaten bekommen Namen nach ihrem Inhalt. Die große Engine
  bleibt so im Cache, solange sie sich nicht ändert.
- index.html fragt version.json am Cache vorbei ab und lädt sich unter einer
  neuen Adresse neu, wenn sie veraltet ist.
"""
import hashlib
import json
import re
import sys
from pathlib import Path

CHECK = """<script>
window.GAME_VERSION = %s;
fetch('version.json?t=' + Date.now(), { cache: 'no-store' })
	.then((response) => response.json())
	.then(({ version }) => {
		const url = new URL(location.href);
		// Der zweite Vergleich verhindert eine Endlosschleife.
		if (version === window.GAME_VERSION || url.searchParams.get('v') === version) return;
		url.searchParams.set('v', version);
		location.replace(url);
	})
	.catch(() => {}); // Ohne Antwort lieber die alte Version spielen.
</script>
"""


def digest(*files: Path) -> str:
    result = hashlib.sha256()
    for file in files:
        result.update(file.read_bytes())
    return result.hexdigest()[:12]


def replace_once(text: str, old: str, new: str) -> str:
    if text.count(old) != 1:
        sys.exit(f"Erwartet genau einmal in index.html: {old}")
    return text.replace(old, new)


def main(folder: Path, version: str) -> None:
    scripts = sorted(folder.glob("index*.js"))
    wasm = folder / "index.wasm"
    pack = folder / "index.pck"
    engine_name = f"engine-{digest(*scripts, wasm)}"
    pack_name = f"game-{digest(pack)}.pck"

    page = folder / "index.html"
    html = page.read_text(encoding="utf-8")
    match = re.search(r"^const GODOT_CONFIG = (\{.*\});$", html, re.MULTILINE)
    if not match:
        sys.exit("GODOT_CONFIG nicht in index.html gefunden")
    config = json.loads(match[1])
    config["executable"] = engine_name
    config["mainPack"] = pack_name
    config["fileSizes"] = {
        pack_name: pack.stat().st_size, f"{engine_name}.wasm": wasm.stat().st_size}
    html = html.replace(match[1], json.dumps(config, separators=(",", ":")))
    html = replace_once(html, 'src="index.js"', f'src="{engine_name}.js"')
    html = replace_once(html, "<head>", "<head>\n" + CHECK % json.dumps(version))
    page.write_text(html, encoding="utf-8")

    for file in [*scripts, wasm]:
        file.rename(folder / file.name.replace("index", engine_name, 1))
    pack.rename(folder / pack_name)
    (folder / "version.json").write_text(json.dumps({"version": version}))


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(Path(sys.argv[1]), sys.argv[2])
