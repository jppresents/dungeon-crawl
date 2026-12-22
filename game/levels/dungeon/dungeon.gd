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
## Wer zu einem Kampf geholt wird.
const SUMMON_COLOR := Color("9b8cff")
const HEART_OFFSET := Vector2(28, 0)

## Leer heißt: neuer Dungeon.
static var run: DungeonRun

var rooms: Array[DungeonRoom] = []
var locks: Array[Door] = []
## Raum der eigenen Figur.
var current: DungeonRoom
## Nur im Koop.
var sync: DungeonSync

## Raum jedes Spielers. Ein Raum schläft erst, wenn ihn alle verlassen haben.
var _room_of: Dictionary[Player, DungeonRoom] = {}
var _pickups: Array[Pickup] = []
var _ground := DungeonGround.new()

@onready var player: Player = $Screen/World/Actors/Player
@onready var camera: FollowCamera = $Screen/World/Camera
@onready var _screen: PixelScreen = $Screen
@onready var _controls: TouchControls = $Interface/TouchControls
@onready var _hud: DungeonHud = $Interface/Hud


static func start_new(level_seed: int) -> void:
	run = DungeonRun.new(DungeonGenerator.generate(CONFIG, level_seed))


## Baut den Level des Hosts nach. Falsch, wenn der Seed hier einen anderen ergibt.
static func start_from(world: WorldState) -> bool:
	var copy := DungeonRun.new(DungeonGenerator.generate(CONFIG, world.level_seed))
	if copy.layout.rooms.size() != world.rooms.size():
		return false
	copy.arrives_by_portal = world.by_portal
	world.apply_to(copy)
	run = copy
	return true


func _enter_tree() -> void:
	if run == null:
		start_new(_first_seed())
	if not Coop.is_guest():
		run.taken_hearts.clear()
	if Coop.session:
		sync = DungeonSync.new()
		sync.dungeon = self
	# Vor dem _ready der Kinder, damit Kamera und HUD den Spieler schon kennen.
	$Screen/World/Actors/Player.position = sync.start_position() if sync \
		else run.layout.rooms[0].center
	$Screen/World/Camera.target = $Screen/World/Actors/Player
	$Interface/Hud.player = $Screen/World/Actors/Player
	$Interface/Hud.dungeon = self
	$Interface/Map.dungeon = self


func _ready() -> void:
	_build()
	_controls.attack_pressed.connect(player.press_attack)
	_controls.dodge_pressed.connect(player.press_dodge)
	add_child(HitFeedback.new(player, camera))
	var warm_up := WarmUp.new()
	warm_up.position = player.position
	$Screen/World.add_child(warm_up)
	if sync == null:
		player.died.connect(_on_player_died)
	if run.arrives_by_portal:
		run.arrives_by_portal = false
		player.warp_color = EXIT_COLOR
		player.appear()
	_update_room()
	if sync:
		add_child(sync)


func _physics_process(_delta: float) -> void:
	player.move_input = _controls.get_move()
	player.attack_held = _controls.is_attack_held()
	_controls.dodge_charge = player.dodge_charge()
	_update_room()
	_try_locks()


## Blendet nur die Spielwelt ab, Anzeige und Bedienelemente bleiben sichtbar.
func _process(_delta: float) -> void:
	var light := minf(1.0, (1.0 - player.warp_amount()) / FADE_SHARE)
	_screen.modulate = Color(light, light, light)


## Im Browser lässt sich mit ?seed=123 ein bestimmter Level öffnen.
static func _first_seed() -> int:
	if OS.has_feature("web"):
		var wanted := str(JavaScriptBridge.eval(
			"new URLSearchParams(location.search).get('seed') || ''", true))
		if wanted.is_valid_int():
			return wanted.to_int()
	return randi_range(1, MAX_SEED)


func _build() -> void:
	var walls := StaticBody2D.new()
	for plan in run.layout.rooms:
		var room := DungeonRoom.new()
		room.plan = plan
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
		run.taken_hearts.append(_miniboss_room().plan.id)
		_link_miniboss()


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
	for member in Player.all(get_tree()):
		var room := room_at(member.global_position)
		var old: DungeonRoom = _room_of.get(member)
		if room and room != old:
			_room_of[member] = room
			if member == player:
				current = room
			if old:
				_leave(old)
			_enter(room)


## Vor dem Entfernen eines Mitspielers.
func forget(member: Player) -> void:
	var room: DungeonRoom = _room_of.get(member)
	_room_of.erase(member)
	if room:
		_leave(room)


func _enter(room: DungeonRoom) -> void:
	if room.plan.id not in run.visited:
		run.visited.append(room.plan.id)
	if not Coop.is_guest():
		room.enter(fighting_room() == null)
	_reveal()


func _leave(room: DungeonRoom) -> void:
	if not Coop.is_guest() and not is_occupied(room):
		room.leave()


func is_occupied(room: DungeonRoom) -> bool:
	return room in _room_of.values()


## Raum, in dem [param point] mit etwas Abstand zu den Türen liegt, sonst null.
func room_at(point: Vector2) -> DungeonRoom:
	for room in rooms:
		if room.plan.rect().grow(-ENTER_MARGIN).has_point(point):
			return room
	return null


## Es gibt höchstens einen Kampf hinter Gittern.
func fighting_room() -> DungeonRoom:
	for room in rooms:
		if room.is_fighting:
			return room
	return null


## Übernimmt beim Gast den Stand des Hosts.
func follow(world: WorldState) -> void:
	var visited := run.visited.size()
	var opened := run.opened_locks.size()
	var old_keys := run.keys.duplicate()
	var old_hearts := run.taken_hearts.duplicate()
	world.apply_to(run)
	for room in rooms:
		var id := room.plan.id
		room.follow(world.waves[id], world.has(id, WorldState.Room.FIGHTING),
			world.has(id, WorldState.Room.CLEARED))
	for pickup: Variant in _pickups.duplicate():
		if not is_instance_valid(pickup):
			_pickups.erase(pickup)
		elif pickup.key in run.keys and pickup.key not in old_keys \
				or pickup.heal > 0 and pickup.room_id in run.taken_hearts \
				and pickup.room_id not in old_hearts:
			_pickups.erase(pickup)
			pickup.collected.emit()
			pickup.queue_free()
	for door in locks:
		if door.is_closed() and door.lock in run.opened_locks:
			door.set_closed(false)
	if run.visited.size() != visited or run.opened_locks.size() != opened:
		_reveal()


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
	if Coop.is_guest() or fighting_room():
		return
	for door in locks:
		if door.is_closed() and door.lock in run.keys and Player.all(get_tree()).any(
				func(member: Player) -> bool: return door.is_near(member.global_position)):
			run.opened_locks.append(door.lock)
			door.set_closed(false)
			_reveal()


func _on_room_cleared(room: DungeonRoom) -> void:
	match room.plan.kind:
		RoomTemplate.Kind.COMBAT:
			_place_reward(room)
		RoomTemplate.Kind.MINIBOSS:
			run.miniboss_beaten = true
			_place_heart(room, player.max_health)
			_link_miniboss()
		RoomTemplate.Kind.BOSS:
			var exit := _add_portal(room, Vector2.ZERO)
			exit.color = EXIT_COLOR
			exit.for_everyone = true
			exit.entered.connect(_on_exit_entered)


## Schlüsselräume geben den Schlüssel, Kampfräume dazu einen kleinen Kern,
## Schatzräume einen großen.
func _place_reward(room: DungeonRoom) -> void:
	var plan := room.plan
	if plan.key != RoomPlan.NONE and plan.key not in run.keys:
		var key := _add_pickup(room, Vector2.ZERO)
		key.key = plan.key
		key.collected.connect(func() -> void:
			if plan.key not in run.keys:
				run.keys.append(plan.key))
	if plan.kind == RoomTemplate.Kind.COMBAT:
		_place_heart(room, 1)
	elif plan.key == RoomPlan.NONE:
		_place_heart(room, player.max_health)


func _place_heart(room: DungeonRoom, heal: int) -> void:
	if room.plan.id in run.taken_hearts:
		return
	var heart := _add_pickup(room, HEART_OFFSET)
	heart.heal = heal
	heart.collected.connect(func() -> void:
		if room.plan.id not in run.taken_hearts:
			run.taken_hearts.append(room.plan.id)
		if not player.is_dead():
			player.health = mini(player.max_health, player.health + heal))


func _add_pickup(room: DungeonRoom, at: Vector2) -> Pickup:
	var pickup := Pickup.new()
	pickup.room_id = room.plan.id
	pickup.position = at
	room.add_child(pickup)
	_pickups.append(pickup)
	return pickup


func _add_portal(room: DungeonRoom, at: Vector2) -> Portal:
	var portal := Portal.new()
	portal.players = [player]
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
	player.vanished.connect(_arrive.bind(target.global_position, target), CONNECT_ONE_SHOT)
	player.vanish(from.global_position, from.color)


## Holt die eigene Figur an eine andere Stelle. Wer am Boden liegt, steht dort wieder auf.
func summon(at: Vector2) -> void:
	player.vanished.connect(_arrive.bind(at), CONNECT_ONE_SHOT)
	player.vanish(player.global_position, SUMMON_COLOR)


func _arrive(at: Vector2, target: Portal = null) -> void:
	if target:
		target.disarm()
	_place_player(at)
	if player.is_dead():
		player.revive(DungeonSync.REVIVED_HEALTH, DungeonSync.REVIVE_PROTECTION)
	player.appear()


func _place_player(at: Vector2) -> void:
	player.global_position = at
	player.reset_physics_interpolation()
	camera.global_position = at
	camera.reset_physics_interpolation()
	# Sofort aufdecken, sonst bleibt ein unbekannter Raum ein Bild lang dunkel.
	_update_room()


func _on_exit_entered() -> void:
	if sync:
		sync.complete()
		return
	show_complete()
	_after(NEXT_LEVEL_PAUSE, next_level)


## Meldung und Verschwinden am Ende des Levels, im Koop bei jedem.
func show_complete() -> void:
	_hud.message = "Dungeon geschafft"
	if player.is_dead():
		return
	var exit := rooms[run.layout.first_of(RoomTemplate.Kind.BOSS).id].plan.center
	var is_there := player.global_position.distance_to(exit) < Portal.LEAVE_DISTANCE
	player.vanish(exit if is_there else player.global_position, EXIT_COLOR)


func show_defeat(defeated: bool) -> void:
	_hud.message = "Besiegt" if defeated else ""
	_hud.defeated = defeated


func next_level() -> void:
	start_new(randi_range(1, MAX_SEED))
	run.arrives_by_portal = true
	get_tree().reload_current_scene()


func _on_player_died() -> void:
	show_defeat(true)
	_after(RESTART_PAUSE, get_tree().reload_current_scene)


func _after(seconds: float, action: Callable) -> void:
	get_tree().create_timer(seconds, false).timeout.connect(action)
