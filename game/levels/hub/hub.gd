class_name Hub
extends Node2D
## Hub-Welt: Hof mit dem Portal in die Dungeons, links davon der Waffenraum.
## Wie sie aussieht, steht in HubView. Alles Dauerhafte kommt aus [SaveGame].

const DUNGEON := "res://levels/dungeon/dungeon.tscn"
const COURT := Rect2(-152, -120, 304, 240)
const ARMORY := Rect2(-616, -120, 416, 240)
## Verbindet beide Räume. Sie liegen auf gleicher Höhe und sind gleich hoch.
const PASSAGE := Rect2(-200, -24, 48, 48)
const PILLARS: Array[Vector2] = [
	Vector2(-108, -78), Vector2(108, -78), Vector2(-108, 78), Vector2(108, 78)]
const PILLAR_RADIUS := 12.0
const START := Vector2(0, 42)
const PORTAL := Vector2(0, -34)
const DUMMY := Vector2(-408, 46)
## Platz der ersten Waffe, die anderen liegen rechts daneben.
const FIRST_STAND := Vector2(-570, -48)
const STAND_SPACING := Vector2(54, 0)

## Der Spieler kommt durch das Portal aus einem Dungeon. Gilt nur für diesen Start.
static var arrives_by_portal := false

var portal := Portal.new()
var dummy: TrainingDummy = preload("res://levels/hub/training_dummy.tscn").instantiate()
var stands: Array[WeaponStand] = []

@onready var player: Player = $Screen/World/Actors/Player
@onready var camera: FollowCamera = $Screen/World/Camera
@onready var menu: TierMenu = $Interface/TierMenu
@onready var _world: SubViewport = $Screen/World
@onready var _screen: PixelScreen = $Screen
@onready var _controls: TouchControls = $Interface/TouchControls


func _enter_tree() -> void:
	# Vor dem _ready der Kinder, damit Kamera und HUD den Spieler schon kennen.
	$Screen/World/Actors/Player.apply_progress(SaveGame.progress)
	$Screen/World/Actors/Player.position = PORTAL if arrives_by_portal else START
	$Screen/World/Camera.target = $Screen/World/Actors/Player
	$Interface/Hud.player = $Screen/World/Actors/Player
	$Interface/Hud.title = "Hub"


func _ready() -> void:
	player.weapon = SaveGame.progress.weapon
	player.weapon_changed.connect(_on_weapon_changed)
	# Hier stirbt niemand, auch nicht beim Rennen gegen die Puppe.
	player.hurt.connect(func() -> void: player.health = player.max_health)
	_build_walls()
	_place_stands()
	_place_dummy()
	_place_portal()
	_controls.attack_pressed.connect(player.press_attack)
	_controls.dodge_pressed.connect(player.press_dodge)
	add_child(HitFeedback.new(player, camera))
	_add_sounds()
	var warm_up := WarmUp.new()
	warm_up.position = player.position
	_world.add_child(warm_up)
	if arrives_by_portal:
		arrives_by_portal = false
		portal.disarm()
		player.warp_color = portal.color
		player.appear()
	menu.chosen.connect(_start_dungeon)
	menu.resumed.connect(_enter_dungeon)


func _physics_process(_delta: float) -> void:
	player.move_input = _controls.get_move()
	player.attack_held = _controls.is_attack_held()
	player.dodge_held = _controls.is_dodge_held()
	_controls.dodge_charge = player.dodge_charge()
	_controls.sprinting = player.is_sprinting()


## Blendet nur die Spielwelt ab, wie im Dungeon.
func _process(_delta: float) -> void:
	var light := minf(1.0, (1.0 - player.warp_amount()) / Dungeon.FADE_SHARE)
	_screen.modulate = Color(light, light, light)


## Alles, was nicht begehbar ist.
static func walls() -> Array[Rect2]:
	var thick := DungeonLayout.WALL
	var everything := ARMORY.merge(COURT)
	var above := PASSAGE.position.y - everything.position.y
	return [
		Rect2(everything.position - Vector2.ONE * thick, Vector2(everything.size.x + 2 * thick, thick)),
		Rect2(everything.position.x - thick, everything.end.y, everything.size.x + 2 * thick, thick),
		Rect2(everything.position - Vector2(thick, 0), Vector2(thick, everything.size.y)),
		Rect2(everything.end.x, everything.position.y, thick, everything.size.y),
		Rect2(PASSAGE.position.x, everything.position.y, PASSAGE.size.x, above),
		Rect2(PASSAGE.position.x, PASSAGE.end.y, PASSAGE.size.x, everything.end.y - PASSAGE.end.y),
	]


func _build_walls() -> void:
	var body := StaticBody2D.new()
	for wall in walls():
		DungeonRoom.add_box(body, wall)
	for pillar in PILLARS:
		var circle := CircleShape2D.new()
		circle.radius = PILLAR_RADIUS
		var node := CollisionShape2D.new()
		node.shape = circle
		node.position = pillar
		body.add_child(node)
	# In derselben Welt wie die Figuren, sonst stoßen sie nicht dagegen.
	_world.add_child(body)


func _place_stands() -> void:
	for weapon: WeaponData in WeaponRoster.WEAPONS.values():
		var stand := WeaponStand.new()
		stand.weapon = weapon
		stand.player = player
		stand.position = FIRST_STAND + STAND_SPACING * stands.size()
		stands.append(stand)
		$Screen/World/Ground.add_child(stand)


func _place_dummy() -> void:
	dummy.position = DUMMY
	dummy.struck.connect(func(damage: int) -> void:
		var number := DamageNumber.new(damage)
		number.position = DUMMY
		_world.add_child(number))
	$Screen/World/Actors.add_child(dummy)


func _place_portal() -> void:
	portal.player = player
	portal.position = PORTAL
	portal.color = Dungeon.EXIT_COLOR
	portal.entered.connect(_on_portal_entered)
	$Screen/World/Ground.add_child(portal)


func _add_sounds() -> void:
	var sounds := CombatSounds.new(player)
	add_child(sounds)
	player.weapon_changed.connect(sounds.pool.play.bind("dungeon_swap"))
	player.warp_started.connect(func(appears: bool) -> void:
		sounds.pool.play("dungeon_teleport_in" if appears else "dungeon_teleport_out"))


func _on_weapon_changed() -> void:
	SaveGame.progress.weapon = player.weapon
	SaveGame.store()


func _on_portal_entered() -> void:
	if player.is_warping():
		return
	# Wer das Menü schließt, soll erst weggehen, bevor es sich wieder öffnet.
	portal.disarm()
	menu.open()


func _start_dungeon(tier: int) -> void:
	Dungeon.start_new(randi_range(1, Dungeon.MAX_SEED), tier)
	Dungeon.run.weapon = player.weapon
	_leave()


## Setzt den gespeicherten Dungeon fort, mit der Waffe von damals.
func _enter_dungeon(run: DungeonRun) -> void:
	Dungeon.run = run
	_leave()


func _leave() -> void:
	Dungeon.run.arrives_by_portal = true
	player.vanished.connect(
		func() -> void: LoadingScreen.open(get_tree(), DUNGEON), CONNECT_ONE_SHOT)
	player.vanish(portal.global_position, portal.color)
