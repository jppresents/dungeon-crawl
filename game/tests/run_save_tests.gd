extends SceneTree
## Aufruf: godot --headless --path game --script res://tests/run_save_tests.gd
## Mit -- test_name läuft nur dieser Test.
## Prüft Fortschritt und Spielstand. Warnungen über kaputte Stände gehören dazu.

const DIR := "user://save_tests"
const PATH := DIR + "/save.json"
const SEED := 4711
## Mit Schloss und Miniboss.
const TIER := 3

var _failures := 0
var _checks := 0
var sword := WeaponRoster.WEAPONS[&"sword"]
var spear := WeaponRoster.WEAPONS[&"spear"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := OS.get_cmdline_user_args()
	for method in get_method_list():
		if method.name.begins_with("test_") and (only.is_empty() or method.name in only):
			print(method.name)
			_clean()
			SaveGame.use_file(PATH)
			call(method.name)
	_clean()
	DirAccess.remove_absolute(DIR)
	print("%d Prüfungen, %d fehlgeschlagen" % [_checks, _failures])
	quit(1 if _failures or not _checks else 0)


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("  FEHLER: ", what)


func _clean() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(file))


## Wie ein Neuladen der Seite.
func _reload() -> void:
	SaveGame.use_file(PATH)
	SaveGame._ensure_loaded()


func _write(text: String) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## Der gespeicherte Stand mit einer Änderung, als hätte ihn etwas beschädigt.
func _tamper(change: Callable) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	change.call(data)
	_write(JSON.stringify(data))


# --- Fortschritt ---

func test_xp_curve() -> void:
	check(Progress.level_at(0) == 0 and Progress.level_at(1) == 0, "Level 0 bis 1 XP")
	check(Progress.level_at(2) == 1, "2 XP für Level 1")
	check(Progress.level_at(3) == 1 and Progress.level_at(4) == 2, "2 weitere für Level 2")
	check(Progress.level_cost(19) == 19 and Progress.level_cost(20) == 19, "Kosten am Ende")
	check(Progress.level_at(209) == 19 and Progress.level_at(210) == 20, "Level 20 bei 210 XP")
	check(Progress.level_at(9999) == 20, "höchstens Level 20")


func test_every_tier_once() -> void:
	var progress := Progress.new()
	check(progress.max_health() == 50, "50 HP am Anfang")
	# Tabelle im Plan: Waffenlevel und HP beim ersten Betreten.
	var expected := {1: [0, 50], 5: [3, 90], 10: [8, 140], 15: [13, 190], 20: [18, 240]}
	for tier in range(1, 21):
		if tier in expected:
			check([progress.level_of(sword), progress.max_health()] == expected[tier],
				"Stärke in Tier %d" % tier)
		check(progress.highest_open_tier() == tier, "Tier %d ist das höchste offene" % tier)
		var reward := progress.win(tier, sword)
		check(reward.health == 10, "10 HP für Tier %d" % tier)
		check(reward.xp == tier, "XP für Tier %d" % tier)
		check(reward.new_tier == (tier + 1 if tier < 20 else 0), "neues Tier nach %d" % tier)
	check(progress.level_of(sword) == 20, "Level 20 nach allen Tiers")
	check(is_equal_approx(progress.damage_factor(sword), 3.0), "+200 % Schaden")
	check(progress.max_health() == 250, "250 HP nach allen Tiers")
	var extra := progress.win(20, sword)
	check(extra.xp == 0 and extra.level == 20, "keine XP über Level 20 hinaus")


func test_repeated_tier() -> void:
	var progress := Progress.new()
	progress.win(1, sword)
	var reward := progress.win(1, sword)
	check(reward.health == 0 and reward.new_tier == 0, "Wiederholen gibt keine HP und kein Tier")
	check(reward.xp == 1 and reward.xp_before == 1, "aber XP")
	check(reward.level_before == 0 and reward.level == 1, "und das Level steigt")
	check(progress.xp_of(spear) == 0, "andere Waffen bekommen nichts")
	check(progress.is_tier_open(2) and not progress.is_tier_open(3), "nur Tier 2 ist neu")


func test_weapon_unlocks() -> void:
	var progress := Progress.new()
	var order := WeaponRoster.WEAPONS.values()
	check(order.all(func(weapon: WeaponData) -> bool:
		return progress.has_weapon(weapon) == (weapon == order[0])), "nur die Startwaffe")
	for i in range(1, order.size()):
		check(progress.win(1, sword).new_weapon == order[i], "Waffe %d der Reihe nach" % i)
		check(progress.has_weapon(order[i]), "Waffe %d ist frei" % i)
	check(progress.win(1, sword).new_weapon == null, "danach keine mehr")


func test_roster_is_complete() -> void:
	check(WeaponRoster.WEAPONS.size() == Dungeon.WEAPONS.size() and Dungeon.WEAPONS.all(
		func(weapon: WeaponData) -> bool: return weapon in WeaponRoster.WEAPONS.values()),
		"dieselben Waffen wie im Dungeon")


func test_everything_unlocked() -> void:
	var progress := Progress.everything_unlocked()
	for tier in range(1, 21):
		check(progress.is_tier_open(tier), "Tier %d offen" % tier)
	for weapon: WeaponData in WeaponRoster.WEAPONS.values():
		check(progress.has_weapon(weapon) and progress.level_of(weapon) == 18, weapon.title)
	check(progress.win(20, spear).level == 20, "der letzte Sieg macht die Waffe voll")


# --- Datei ---

func test_progress_survives_reload() -> void:
	SaveGame.win(1, sword)
	SaveGame.win(2, sword)
	SaveGame.progress.weapon = spear
	SaveGame.store()
	_reload()
	var progress := SaveGame.progress
	check(progress.cleared_tiers == [1, 2], "Tiers")
	check(progress.xp_of(sword) == 3, "XP")
	check(progress.has_weapon(spear) and not progress.has_weapon(WeaponRoster.WEAPONS[&"bow"]),
		"freie Waffen")
	check(progress.weapon == spear, "gewählte Waffe")
	check(DirAccess.get_files_at(DIR).size() == 1, "nur eine Datei")


func test_broken_saves_are_set_aside() -> void:
	var broken: Array[String] = ["", "{", "[]", "null", "{}", '{"version": 1}',
		'{"version": "1", "progress": {}}', '{"version": 1, "progress": {"cleared_tiers": [1]}}']
	for text in broken:
		_clean()
		_write(text)
		_reload()
		check(SaveGame.progress.cleared_tiers.is_empty(), "neuer Stand statt %s" % text)
		SaveGame.win(1, sword)
		check(FileAccess.get_file_as_string(DIR + "/save-defekt-1.json") == text,
			"aufgehoben: %s" % text)
	_write("kaputt")
	_reload()
	check(FileAccess.get_file_as_string(DIR + "/save-defekt-2.json") == "kaputt",
		"überschreibt den ersten kaputten Stand nicht")


func test_broken_values() -> void:
	var changes: Array[Callable] = [
		func(progress: Dictionary) -> void: progress.cleared_tiers = [21],
		func(progress: Dictionary) -> void: progress.cleared_tiers = [1.5],
		func(progress: Dictionary) -> void: progress.cleared_tiers = ["1"],
		func(progress: Dictionary) -> void: progress.weapons = [3],
		func(progress: Dictionary) -> void: progress.weapon_xp = {"sword": -1},
		func(progress: Dictionary) -> void: progress.weapon_xp = {"sword": null},
		func(progress: Dictionary) -> void: progress.weapon = null,
	]
	for i in changes.size():
		_clean()
		_reload()
		SaveGame.win(1, sword)
		_tamper(func(data: Dictionary) -> void: changes[i].call(data.progress))
		_reload()
		check(FileAccess.file_exists(DIR + "/save-defekt-1.json"), "Fehler %d erkannt" % i)


func test_unknown_weapons_are_dropped() -> void:
	SaveGame.win(1, sword)
	_tamper(func(data: Dictionary) -> void:
		data.progress.weapons.append("axt")
		data.progress.weapon_xp.axt = 5
		data.progress.weapon = "axt")
	_reload()
	check(SaveGame.progress.xp_of(sword) == 1, "der Rest bleibt")
	check(SaveGame.progress.weapon == WeaponRoster.first(), "dafür die Startwaffe")


func test_newer_save_is_set_aside() -> void:
	var text := '{"version": %d, "progress": "ganz anders"}' % (SaveGame.VERSION + 1)
	_write(text)
	_reload()
	SaveGame.win(1, sword)
	check(FileAccess.get_file_as_string(DIR + "/save-neuer-1.json") == text, "aufgehoben")


# --- Laufender Dungeon ---

func _some_run() -> DungeonRun:
	var run := DungeonRun.new(DungeonGenerator.generate(Progress.CONFIG, SEED, TIER))
	run.keys = [0]
	run.opened_locks = [0]
	run.visited = [0, 1, 2]
	run.weapon = spear
	run.miniboss_beaten = true
	return run


func test_run_survives_reload() -> void:
	check(SaveGame.load_run() == null, "am Anfang keiner")
	var before := _some_run()
	SaveGame.store_run(before)
	_reload()
	# Den Fortschritt zu speichern darf den Dungeon nicht verlieren.
	SaveGame.store()
	_reload()
	var run := SaveGame.load_run()
	check(run != null, "ist da")
	if run:
		check(run.layout.fingerprint() == before.layout.fingerprint(), "derselbe Dungeon")
		check(run.layout.tier == TIER and run.layout.level_seed == SEED, "Tier und Seed")
		check(run.keys == [0] and run.opened_locks == [0] and run.visited == [0, 1, 2],
			"Schlüssel, Schlösser und Räume")
		check(run.weapon == spear and run.miniboss_beaten, "Waffe und Miniboss")
	SaveGame.clear_run()
	_reload()
	check(SaveGame.load_run() == null, "gelöscht")


func test_win_ends_the_run() -> void:
	SaveGame.store_run(_some_run())
	SaveGame.win(TIER, spear)
	_reload()
	check(SaveGame.load_run() == null, "kein Dungeon mehr")
	check(SaveGame.progress.xp_of(spear) == TIER, "aber die XP")


func test_outdated_run_expires_alone() -> void:
	var changes: Array[Callable] = [
		func(run: Dictionary) -> void: run.layout = "alt",
		func(run: Dictionary) -> void: run.seed += 1,
		func(run: Dictionary) -> void: run.tier = 99,
		func(run: Dictionary) -> void: run.weapon = "axt",
		func(run: Dictionary) -> void: run.weapon = null,
		func(run: Dictionary) -> void: run.keys = null,
		func(run: Dictionary) -> void: run.erase("miniboss_beaten"),
	]
	for i in changes.size():
		_clean()
		_reload()
		SaveGame.win(1, sword)
		SaveGame.store_run(_some_run())
		_tamper(func(data: Dictionary) -> void: changes[i].call(data.run))
		_reload()
		check(SaveGame.load_run() == null, "Dungeon %d verfällt" % i)
		check(SaveGame.progress.cleared_tiers == [1], "Fortschritt %d bleibt" % i)


# --- Adresse ---

func test_file_per_preview() -> void:
	check(SaveGame.file_for_page("/dungeon-crawl/") == "user://save.json", "main")
	check(SaveGame.file_for_page("") == "user://save.json", "ohne Browser")
	check(SaveGame.file_for_page("/dungeon-crawl/vorschau/") == "user://save.json", "Übersicht")
	for page: String in ["/dungeon-crawl/vorschau/hub-2.1/", "/dungeon-crawl/vorschau/hub-2.1/index.html"]:
		check(SaveGame.file_for_page(page) == "user://save-hub-2.1.json", page)


func test_scripts_leave_the_real_save_alone() -> void:
	SaveGame.use_file("")
	SaveGame.win(1, sword)
	check(SaveGame._path.is_empty() and not SaveGame._is_writable, "schreibt nichts")
