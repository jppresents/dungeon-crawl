// Startsperre für Handys: Das Spiel läuft nur im Querformat und, wo es geht, im Vollbild.
// Echtes DOM statt Godot-UI, weil Browser Vollbild nur direkt aus einem Tipp erlauben.
// Wird von start_gate.gd geladen. Meldet Änderungen über window.gateChanged(offen).
(() => {
	if (!matchMedia('(pointer: coarse)').matches) return;

	const root = document.documentElement;
	const request = root.requestFullscreen || root.webkitRequestFullscreen;
	// iPads geben sich als Mac aus, aber Macs haben keinen Touchscreen.
	const isApple = /iPhone|iPad|iPod/.test(navigator.userAgent)
		|| (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 0);
	// Auf iPhone und iPad beendet Wischen nach unten das Vollbild, also auch der Joystick.
	// Das lässt sich nicht abschalten. Randlos geht es dort nur vom Home-Bildschirm.
	const canFullscreen = !isApple && Boolean(request)
		&& Boolean(document.fullscreenEnabled || document.webkitFullscreenEnabled);
	const installed = navigator.standalone === true
		|| matchMedia('(display-mode: standalone), (display-mode: fullscreen)').matches;
	// In Spielpixeln: so viel Platz braucht die Anzeige, und so viel liegt zwischen den Teilen.
	const SPACE = { width: 216, height: 200 };
	const GAP = 16;
	let refused = false;
	let inBrowser = false; // Auf iPhone und iPad: "Im Browser spielen" wurde angetippt.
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
	const [buttonImage, buttonText] = isApple
		? ['gate_browser', 'Im Browser spielen'] : ['gate_button', 'Vollbild starten'];
	const normal = picture(buttonImage, buttonText);
	normal.className = 'normal';
	const pressed = picture(`${buttonImage}_pressed`, buttonText);
	pressed.className = 'pressed';
	button.append(normal, pressed);
	button.addEventListener('touchstart', () => {}, { passive: true }); // Sonst kennt Safari kein :active.
	const hint = picture('gate_hint',
		'Vollbild gibt es als App: Seite über Teilen zum Home-Bildschirm hinzufügen. '
		+ 'Dort beginnt ein eigener Spielstand.');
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
		const needsTap = needsFullscreen || (isApple && !installed && !inBrowser);
		const landscape = innerWidth > innerHeight;
		rotate.style.display = landscape ? 'none' : '';
		ready.style.display = landscape ? '' : 'none';
		button.style.display = needsTap ? '' : 'none';
		hint.style.display = canFullscreen || installed ? 'none' : '';
		const nowOpen = landscape && !needsTap;
		gate.style.display = nowOpen ? 'none' : 'flex';
		if (nowOpen === open) return;
		open = nowOpen;
		if (open) document.getElementById('canvas').focus();
		window.gateChanged(open);
	}

	button.addEventListener('click', async () => {
		if (isApple) {
			inBrowser = true;
			update();
			return;
		}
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
