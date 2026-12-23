// Startsperre für Handys: Das Spiel läuft nur im Vollbild und im Querformat.
// Echtes DOM statt Godot-UI, weil Browser Vollbild nur direkt aus einem Tipp erlauben.
// Wird von start_gate.gd geladen. Meldet Änderungen über window.gateChanged(offen).
(() => {
	if (!matchMedia('(pointer: coarse)').matches) return;

	const root = document.documentElement;
	const request = root.requestFullscreen || root.webkitRequestFullscreen;
	const canFullscreen = Boolean(request)
		&& Boolean(document.fullscreenEnabled || document.webkitFullscreenEnabled);
	const installed = navigator.standalone === true
		|| matchMedia('(display-mode: standalone), (display-mode: fullscreen)').matches;
	// In Spielpixeln: so viel Platz braucht die Anzeige, und so viel liegt zwischen den Teilen.
	const SPACE = { width: 216, height: 200 };
	const GAP = 16;
	let refused = false;
	let open = null;

	const gate = document.createElement('div');
	gate.id = 'start-gate';
	const style = document.createElement('style');
	// Farbe wie default_clear_color in project.godot.
	style.textContent = `
		#start-gate { position: fixed; inset: 0; z-index: 10; display: flex; flex-direction: column;
			align-items: center; justify-content: center; background: #141621;
			touch-action: none; user-select: none; -webkit-user-select: none; }
		#start-gate img { display: block; image-rendering: pixelated; pointer-events: none; }
		#start-gate button { margin: 0; padding: 0; border: 0; background: none;
			-webkit-tap-highlight-color: transparent; }
		#start-gate button:active .normal, #start-gate button:not(:active) .pressed { display: none; }`;
	// Schrift und Knöpfe des Spiels als fertige Bilder aus tools/make_gate.py.
	const images = [];
	const picture = (name, alt) => {
		const image = new Image();
		image.src = `data:image/png;base64,${window.gateImages[name]}`;
		image.alt = alt;
		images.push(image);
		return image;
	};
	const rotate = picture('gate_rotate', 'Bitte das Handy quer halten');
	const ready = picture('gate_ready', 'Bereit?');
	const button = document.createElement('button');
	const normal = picture('gate_button', 'Vollbild starten');
	normal.className = 'normal';
	const pressed = picture('gate_button_pressed', 'Vollbild starten');
	pressed.className = 'pressed';
	button.append(normal, pressed);
	button.addEventListener('touchstart', () => {}, { passive: true }); // Sonst kennt Safari kein :active.
	const hint = picture('gate_hint',
		'Ohne Browserleiste spielen: Seite über Teilen zum Home-Bildschirm hinzufügen.');
	gate.append(style, rotate, ready, button, hint);
	document.body.append(gate);

	const isFullscreen = () => Boolean(document.fullscreenElement || document.webkitFullscreenElement);

	// Ganze Gerätepixel je Spielpixel, sonst werden die Pixel ungleich groß.
	function resize() {
		const fit = Math.min(innerWidth / SPACE.width, innerHeight / SPACE.height);
		const scale = Math.max(1, Math.floor(fit * devicePixelRatio)) / devicePixelRatio;
		for (const image of images) image.style.width = `${image.naturalWidth * scale}px`;
		gate.style.gap = `${GAP * scale}px`;
	}

	function update() {
		resize();
		const needsFullscreen = canFullscreen && !installed && !refused && !isFullscreen();
		const landscape = innerWidth > innerHeight;
		rotate.style.display = landscape ? 'none' : '';
		ready.style.display = landscape ? '' : 'none';
		button.style.display = needsFullscreen ? '' : 'none';
		hint.style.display = canFullscreen || installed ? 'none' : '';
		const nowOpen = landscape && !needsFullscreen;
		gate.style.display = nowOpen ? 'none' : 'flex';
		if (nowOpen === open) return;
		open = nowOpen;
		if (open) document.getElementById('canvas').focus();
		window.gateChanged(open);
	}

	button.addEventListener('click', async () => {
		try {
			await request.call(root, { navigationUI: 'hide' });
		} catch {
			refused = true; // Lieber ohne Vollbild spielen als gar nicht.
		}
		try {
			await screen.orientation.lock('landscape');
		} catch {
			// Nicht überall erlaubt. Dann bleibt der Hinweis zum Drehen stehen.
		}
		update();
	});
	addEventListener('resize', update);
	document.addEventListener('fullscreenchange', update);
	document.addEventListener('webkitfullscreenchange', update);
	for (const image of images) image.addEventListener('load', resize);
	update();
})();
