extends Control
## Startbildschirm im Koop: verbindet sich und tritt dem laufenden Spiel bei.
## Läuft noch keines, beginnt hier ein neues.

const DUNGEON := "res://levels/dungeon/dungeon.tscn"
## So lange wartet man auf die Position eines Mitspielers, um neben ihm zu erscheinen.
const MEET_TIME := 1.0

var _waited := 0.0


func _ready() -> void:
	if Coop.session == null:
		Coop.session = Coop.new()
		get_tree().root.add_child.call_deferred(Coop.session)
		Coop.session.ready.connect(Coop.session.connect_to_server)


func _process(delta: float) -> void:
	queue_redraw()
	var session := Coop.session
	if not session.net.is_online():
		return
	if session.found_nobody():
		session.found()
		Dungeon.run = null
		_open()
	elif session.role == Coop.Role.GUEST:
		_waited += delta
		if _waited >= MEET_TIME or session.players.values().any(
				func(state: PlayerState) -> bool: return state.epoch == session.world.epoch):
			_join(session)


func _join(session: Coop) -> void:
	if not Dungeon.start_from(session.world):
		push_error("Der Host baut den Level anders. Ist eine Version veraltet?")
		session.search()
		return
	session.enter_epoch(session.world.epoch)
	session.just_joined = true
	_open()


func _open() -> void:
	set_process(false)
	get_tree().change_scene_to_file(DUNGEON)


func _draw() -> void:
	var center := size / 2.0
	Fonts.draw_centered(self, Fonts.SMALL, center, _status(), Fonts.STONE)


func _status() -> String:
	match Coop.session.net.state:
		VibeNet.State.WAITING: return "Keine Verbindung, neuer Versuch folgt"
		VibeNet.State.ONLINE: return "Suche Mitspieler"
	return "Verbinde"
