class_name Dungeon
extends Node2D
## Spielbarer Level. Baut den Plan auf und verbindet Räume, Schlösser und Portale.
## Nach dem Tod lädt die Szene neu, der Fortschritt in [member run] bleibt.

const CONFIG := preload("res://levels/dungeon/dungeon_config.tres")
const RESTART_PAUSE := 1.6
const NEXT_LEVEL_PAUSE := 1.6
const MAX_SEED := 999999
## So weit muss der Spieler im Raum stehen, damit er als betreten gilt und sich
## die Gitter schließen, ohne ihn einzuklemmen.
const ENTER_MARGIN := 14.0
## Neben den Wegen von Tür zu Tür, damit niemand aus Versehen hineinläuft.
const PORTAL_OFFSET := Vector2(70, -60)
## Anteil der Teleport-Animation, in dem das Bild schwarz wird, bei der Ankunft umgekehrt.
const FADE_SHARE := 0.25
const EXIT_COLOR := Color("ffd166")
const HEART_OFFSET := Vector2(28, 0)

const WEAPONS: Array[WeaponData] = [
	preload("res://actors/player/weapons/sword.tres"),
	preload("res://actors/player/weapons/daggers.tres"),
	preload("res://actors/player/weapons/spear.tres"),
	preload("res://actors/player/weapons/hammer.tres"),
	preload("res://actors/player/weapons/scythe.tres"),
	preload("res://actors/player/weapons/bow.tres"),
	preload("res://actors/player/weapons/crossbow.tres"),
]
## Plätze im Startraum, passend zu WEAPONS. Neben den Laufwegen und dem Portal.
const WEAPON_SPOTS: Array[Vector2] = [
	Vector2(-85, -50), Vector2(-50, -85), Vector2(-85, 50),
	Vector2(-50, 85), Vector2(50, 85), Vector2(85, 50), Vector2(130, -45)]

## Leer heißt: neuer Dungeon.
static var run: DungeonRun

var rooms: Array[DungeonRoom] = []
var locks: Array[Door] = []
var current: DungeonRoom

var _is_won := false
var _ground := DungeonGround.new()

@onready var player: Player = $Screen/World/Actors/Player
@onready var camera: FollowCamera = $Screen/World/Camera
@onready var _screen: PixelScreen = $Screen
@onready var _controls: TouchControls = $Interface/TouchControls
@onready var _hud: DungeonHud = $Interface/Hud


static func start_new(level_seed: int, tier := DungeonTier.chosen) -> void:
	run = DungeonRun.new(DungeonGenerator.generate(CONFIG, level_seed, tier))


func _enter_tree() -> void:
	if run == null:
		_resume_or_start()
	if run.weapon == null:
		run.weapon = SaveGame.progress.weapon
	# Vor dem _ready der Kinder, damit Kamera und HUD den Spieler schon kennen.
	$Screen/World/Actors/Player.apply_progress(SaveGame.progress)
	$Screen/World/Actors/Player.position = run.layout.rooms[0].center
	$Screen/World/Camera.target = $Screen/World/Actors/Player
	$Interface/Hud.player = $Screen/World/Actors/Player
	$Interface/Hud.dungeon = self
	$Interface/Map.dungeon = self


func _ready() -> void:
	player.weapon = run.weapon
	player.weapon_changed.connect(func() -> void:
		run.weapon = player.weapon
		_save())
	_build()
	_lay_out_weapons()
	_controls.attack_pressed.connect(player.press_attack)
	_controls.dodge_pressed.connect(player.press_dodge)
	add_child(HitFeedback.new(player, camera))
	var sounds := CombatSounds.new(player)
	add_child(sounds)
	add_child(DungeonSounds.new(self, func(event: String) -> void: sounds.pool.play("dungeon_" + event)))
	var warm_up := WarmUp.new()
	warm_up.position = player.position
	$Screen/World.add_child(warm_up)
	player.died.connect(_on_player_died)
	if run.arrives_by_portal:
		run.arrives_by_portal = false
		player.warp_color = EXIT_COLOR
		player.appear()
	_update_room()


func _physics_process(_delta: float) -> void:
	player.move_input = _controls.get_move()
	player.attack_held = _controls.is_attack_held()
	player.dodge_held = _controls.is_dodge_held()
	_controls.dodge_charge = player.dodge_charge()
	_controls.sprinting = player.is_sprinting()
	_update_room()
	_try_locks()


## Blendet nur die Spielwelt ab, Anzeige und Bedienelemente bleiben sichtbar.
func _process(_delta: float) -> void:
	var light := minf(1.0, (1.0 - player.warp_amount()) / FADE_SHARE)
	_screen.modulate = Color(light, light, light)


## Setzt nach einem Neuladen den gespeicherten Dungeon fort, wenn er im gewählten Tier
## liegt. Im Browser öffnet ?seed=123 immer diesen Level von vorn.
static func _resume_or_start() -> void:
	if OS.has_feature("web"):
		var wanted := str(JavaScriptBridge.eval(
			"new URLSearchParams(location.search).get('seed') || ''", true))
		if wanted.is_valid_int():
			start_new(wanted.to_int())
			return
	var saved := SaveGame.load_run()
	if saved and saved.layout.tier == DungeonTier.chosen:
		run = saved
	else:
		start_new(randi_range(1, MAX_SEED))


## Hält den laufenden Dungeon fest, damit er ein Neuladen der Seite übersteht. Nach dem
## Sieg nicht mehr, sonst ließe er sich noch einmal gewinnen.
func _save() -> void:
	if not _is_won:
		SaveGame.store_run(run)


func _build() -> void:
	var walls := StaticBody2D.new()
	for plan in run.layout.rooms:
		var room := DungeonRoom.new()
		room.plan = plan
		room.player = player
		room.actors = $Screen/World/Actors
		for other in run.layout.neighbours(plan):
			room.door_directions.append(DungeonLayout.direction(plan, other))
		room.cleared.connect(_on_room_cleared.bind(room))
		$Screen/World/Rooms.add_child(room)
		rooms.append(room)
		if plan.parent != RoomPlan.NONE:
			for wall in _corridor_walls(plan):
				DungeonRoom.add_box(walls, wall)
		if plan.lock != RoomPlan.NONE and plan.lock not in run.opened_locks:
			_add_lock(plan)
		if plan.kind == RoomTemplate.Kind.ITEM:
			_place_reward(room)
	# In derselben Welt wie die Figuren, sonst stoßen sie nicht dagegen.
	$Screen/World.add_child(walls)
	_ground.layout = run.layout
	_ground.rooms = rooms
	$Screen/World/Ground.add_child(_ground)
	if run.miniboss_beaten:
		_miniboss_room().skip_fight()
		_link_miniboss()


## Alle Waffen außer der getragenen.
func _lay_out_weapons() -> void:
	for i in WEAPONS.size():
		if WEAPONS[i] == player.weapon:
			continue
		var pickup := WeaponPickup.new()
		pickup.weapon = WEAPONS[i]
		pickup.player = player
		pickup.position = WEAPON_SPOTS[i]
		rooms[0].add_child(pickup)


func _corridor_walls(plan: RoomPlan) -> Array[Rect2]:
	var area := run.layout.corridor(plan)
	var dir := DungeonLayout.direction(run.layout.rooms[plan.parent], plan)
	var side := dir.orthogonal().abs() * DungeonLayout.WALL
	var outer := area.grow_individual(side.x, side.y, side.x, side.y)
	var size := area.size * dir.abs() + side
	return [Rect2(outer.position, size), Rect2(outer.end - size, size)]


func _add_lock(plan: RoomPlan) -> void:
	var parent := rooms[plan.parent].plan
	var dir := DungeonLayout.direction(parent, plan)
	var door := Door.new()
	door.lock = plan.lock
	door.size = dir.orthogonal().abs() * DungeonLayout.DOOR_WIDTH + dir.abs() * DungeonLayout.WALL
	door.position = DungeonLayout.doorway(parent, plan) - parent.center
	rooms[parent.id].add_child(door)
	locks.append(door)


func _update_room() -> void:
	for room in rooms:
		if room != current \
				and room.plan.rect().grow(-ENTER_MARGIN).has_point(player.global_position):
			if current:
				current.leave()
			current = room
			if room.plan.id not in run.visited:
				run.visited.append(room.plan.id)
				_save()
			room.enter()
			_reveal()
			return


## Unbekannte Räume bleiben dunkel, auch wenn sie direkt nebenan liegen.
## Zu sehen ist, was besucht wurde und was von dort offen steht.
func _reveal() -> void:
	for room in rooms:
		var plan := room.plan
		var is_open := func(other: RoomPlan) -> bool:
			var lock := plan.lock if plan.parent == other.id else other.lock
			return other.id in run.visited \
				and (lock == RoomPlan.NONE or lock in run.opened_locks)
		if plan.id in run.visited or run.layout.neighbours(plan).any(is_open):
			room.reveal()
	_ground.queue_redraw()


func _try_locks() -> void:
	if current.is_fighting:
		return
	for door in locks:
		if door.is_closed() and door.lock in run.keys and door.is_near(player.global_position):
			run.opened_locks.append(door.lock)
			_save()
			door.set_closed(false)
			_reveal()


func _on_room_cleared(room: DungeonRoom) -> void:
	match room.plan.kind:
		RoomTemplate.Kind.COMBAT:
			_place_reward(room)
		RoomTemplate.Kind.MINIBOSS:
			run.miniboss_beaten = true
			_save()
			_place_heart(room, Pickup.LARGE_HEAL)
			_link_miniboss()
		RoomTemplate.Kind.BOSS:
			# Wer mit dem Boss zusammen fällt, muss noch einmal ran.
			if not player.is_dead():
				_win(room)


## Zählt und speichert sofort, die Anzeige kommt danach. Das Portal öffnet sich zuletzt,
## damit niemand sie verpasst.
func _win(room: DungeonRoom) -> void:
	_is_won = true
	player.is_safe = true
	var reward := SaveGame.win(run.layout.tier, player.weapon)
	player.apply_progress(SaveGame.progress)
	var show := RewardShow.new(reward, _hud, _player_on_screen)
	show.finished.connect(_open_exit.bind(room))
	# Unter Bedienelementen und Karte.
	_hud.add_sibling(show)


func _open_exit(room: DungeonRoom) -> void:
	var exit := _add_portal(room, Vector2.ZERO)
	exit.color = EXIT_COLOR
	exit.entered.connect(_on_exit_entered.bind(exit))


## Körpermitte des Spielers in den Koordinaten der Anzeige.
func _player_on_screen() -> Vector2:
	var world: SubViewport = $Screen/World
	return _screen.position + world.canvas_transform * player.global_position + Vector2(0, -6)


## Schlüsselräume geben den Schlüssel, Kampfräume dazu einen kleinen Kern,
## Schatzräume einen großen.
func _place_reward(room: DungeonRoom) -> void:
	var plan := room.plan
	if plan.key != RoomPlan.NONE and plan.key not in run.keys:
		var key := _add_pickup(room, Vector2.ZERO)
		key.key = plan.key
		key.collected.connect(func() -> void:
			run.keys.append(plan.key)
			_save())
	if plan.kind == RoomTemplate.Kind.COMBAT:
		_place_heart(room, Pickup.SMALL_HEAL)
	elif plan.key == RoomPlan.NONE:
		_place_heart(room, Pickup.LARGE_HEAL)


func _place_heart(room: DungeonRoom, heal: float) -> void:
	_add_pickup(room, HEART_OFFSET).heal = heal


func _add_pickup(room: DungeonRoom, at: Vector2) -> Pickup:
	var pickup := Pickup.new()
	pickup.player = player
	pickup.position = at
	room.add_child(pickup)
	return pickup


func _add_portal(room: DungeonRoom, at: Vector2) -> Portal:
	var portal := Portal.new()
	portal.player = player
	portal.position = at
	room.add_child(portal)
	return portal


func _miniboss_room() -> DungeonRoom:
	return rooms[run.layout.first_of(RoomTemplate.Kind.MINIBOSS).id]


## Nach dem Miniboss verbindet ein Portal ihn mit dem Start, in beide Richtungen.
func _link_miniboss() -> void:
	var here := _add_portal(rooms[0], PORTAL_OFFSET)
	var there := _add_portal(_miniboss_room(), PORTAL_OFFSET)
	here.entered.connect(_teleport.bind(here, there))
	there.entered.connect(_teleport.bind(there, here))


func _teleport(from: Portal, target: Portal) -> void:
	player.vanished.connect(_arrive.bind(target), CONNECT_ONE_SHOT)
	player.vanish(from.global_position, from.color)


func _arrive(target: Portal) -> void:
	target.disarm()
	player.global_position = target.global_position
	player.reset_physics_interpolation()
	camera.global_position = target.global_position
	camera.reset_physics_interpolation()
	# Sofort aufdecken, sonst bleibt ein unbekannter Raum ein Bild lang dunkel.
	_update_room()
	player.appear()


func _on_exit_entered(exit: Portal) -> void:
	_hud.message = "Dungeon geschafft"
	player.vanish(exit.global_position, exit.color)
	_after(NEXT_LEVEL_PAUSE, _next_level)


## Der Ausgang führt ins nächste Tier. Nach dem letzten geht es darin weiter.
func _next_level() -> void:
	var weapon := run.weapon
	DungeonTier.chosen = mini(run.layout.tier + 1, CONFIG.tiers.size())
	start_new(randi_range(1, MAX_SEED))
	run.weapon = weapon
	run.arrives_by_portal = true
	LoadingScreen.open(get_tree(), scene_file_path)


func _on_player_died() -> void:
	_hud.message = "Besiegt"
	_hud.defeated = true
	_after(RESTART_PAUSE, get_tree().reload_current_scene)


func _after(seconds: float, action: Callable) -> void:
	get_tree().create_timer(seconds, false).timeout.connect(action)
