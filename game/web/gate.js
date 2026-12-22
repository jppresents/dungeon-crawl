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
	let refused = false;
	let open = null;

	const gate = document.createElement('div');
	gate.id = 'start-gate';
	gate.style.cssText = 'position:fixed;inset:0;z-index:10;display:flex;flex-direction:column;'
		+ 'align-items:center;justify-content:center;gap:20px;padding:24px;box-sizing:border-box;'
		+ 'background:#1d1f30;color:#fff;font:20px/1.4 system-ui,sans-serif;text-align:center;'
		+ 'touch-action:none;user-select:none;-webkit-user-select:none';
	const text = document.createElement('div');
	const button = document.createElement('button');
	button.textContent = 'Vollbild starten';
	button.style.cssText = 'font:inherit;font-weight:600;padding:16px 32px;border:0;'
		+ 'border-radius:12px;background:#8ecae6;color:#1d1f30';
	const hint = document.createElement('div');
	hint.style.cssText = 'font-size:15px;opacity:.75;max-width:32em';
	hint.textContent = 'Ohne Browserleiste spielen: Seite über „Teilen“ zum Home-Bildschirm hinzufügen.';
	gate.append(text, button, hint);
	document.body.append(gate);

	const isFullscreen = () => Boolean(document.fullscreenElement || document.webkitFullscreenElement);

	function update() {
		const needsFullscreen = canFullscreen && !installed && !refused && !isFullscreen();
		const landscape = innerWidth > innerHeight;
		text.textContent = landscape ? 'Bereit?' : 'Bitte das Handy quer halten';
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
	update();
})();
