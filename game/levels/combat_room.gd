class_name CombatRoom
extends Node2D
## Raum des Test Modus. Erst wählt man im Menü, wogegen es geht, dann läuft der Kampf und
## wiederholt sich nach Sieg oder Tod. Nach der letzten Welle wiederholt sich diese.
## Wie der Raum aussieht, steht in RuinView.

signal wave_started

enum Encounter { WAVES, MINIBOSS, BOSS, SINGLE }

const RANGED := preload("res://actors/ranged/ranged_enemy.tscn")
const WAVES: Dictionary[Encounter, Array] = {
	Encounter.WAVES: [
		[&"melee"],
		[&"melee", &"ranged"],
		[&"melee", &"melee", &"ranged"],
		[&"melee", &"ranged", &"ranged"],
		[&"charger", &"ranged"],
		[&"shield_bearer", &"mortar"],
		[&"swarm", &"jumper"],
		[&"warden", &"melee", &"orbiter"],
		[&"bomber", &"splitter", &"melee"],
		[&"summoner", &"burrower"],
		[&"stomper", &"beamer"],
		[&"sleeper", &"charger", &"mortar"],
	],
}
## Manche zeigen erst in Gesellschaft, was sie können.
const COMPANIONS: Dictionary[StringName, Array] = {
	&"warden": [&"melee", &"ranged"],
	&"bomber": [&"melee", &"melee"],
}
const SIZE := Vector2(576, 352)
const WAVE_PAUSE := 1.0
const RESTART_PAUSE := 1.6
const PILLARS: Array[Vector2] = [
	Vector2(160, 110), Vector2(416, 110), Vector2(160, 242), Vector2(416, 242)]
const PILLAR_RADIUS := 15.0
const SPAWNS: Array[Vector2] = [Vector2(520, 176), Vector2(56, 60), Vector2(288, 310)]

## Noch nichts ausgewählt: Der Raum bleibt leer und zeigt das Menü.
static var is_choosing := true
## Überlebt den Neustart des Raums, damit man denselben Kampf wiederholen kann.
static var encounter := Encounter.WAVES
## Gegen wen es bei Encounter.SINGLE geht.
static var single := &"charger"
## Welcher Boss bei Encounter.MINIBOSS und Encounter.BOSS kommt, siehe BossRoster.
static var boss := &"boss/colossus"
## Stufen aller Gegner außer in den Wellen, siehe Enemy.
static var health_tier := 0
static var damage_tier := 0

var wave := 0

var _alive := 0
var _nav := RoomNav.new(Rect2(Vector2.ZERO, SIZE))

@onready var player: Player = $Screen/World/Actors/Player
@onready var camera: FollowCamera = $Screen/World/Camera
@onready var _actors: Node2D = $Screen/World/Actors
@onready var _controls: TouchControls = $Interface/TouchControls
@onready var _hud: Hud = $Interface/Hud
@onready var _menu: EncounterMenu = $Interface/Encounters


func _enter_tree() -> void:
	# Vor dem _ready der Kinder, damit Kamera und HUD den Spieler schon kennen.
	$Screen/World/Camera.target = $Screen/World/Actors/Player
	$Interface/Hud.player = $Screen/World/Actors/Player


func _ready() -> void:
	_build_walls()
	_controls.attack_pressed.connect(player.press_attack)
	_controls.dodge_pressed.connect(player.press_dodge)
	add_child(HitFeedback.new(player, camera))
	add_child(CombatSounds.new(player))
	var warm_up := WarmUp.new()
	warm_up.position = player.position
	$Screen/World.add_child(warm_up)
	player.died.connect(_on_player_died)
	_menu.chosen.connect(_on_encounter_chosen)
	if is_choosing:
		_menu.open(false)
	else:
		_menu.close()
		start_next_wave()


func _physics_process(_delta: float) -> void:
	player.move_input = _controls.get_move()
	player.attack_held = _controls.is_attack_held()
	player.dodge_held = _controls.is_dodge_held()
	_controls.dodge_charge = player.dodge_charge()
	_controls.sprinting = player.is_sprinting()


func start_next_wave() -> void:
	if player.is_dead():
		return
	wave += 1
	_hud.wave = wave if encounter == Encounter.WAVES else 0
	if encounter != Encounter.WAVES:
		_hud.title = EnemyRoster.title(_group()[0])
	# Die entferntesten Punkte zuerst, damit niemand neben dem Spieler erscheint.
	var spawns := SPAWNS.duplicate()
	spawns.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_squared_to(player.position) > b.distance_squared_to(player.position))
	var group := _group()
	var is_test := encounter != Encounter.WAVES
	_alive = 0
	for i in group.size():
		for enemy in EnemyRoster.create(group[i], spawns[i],
				health_tier if is_test else 0, damage_tier if is_test else 0):
			enemy.arena = Rect2(Vector2.ZERO, SIZE)
			enemy.nav = _nav
			_register(enemy)
			_actors.add_child(enemy)
	wave_started.emit()


func _group() -> Array:
	if encounter in [Encounter.MINIBOSS, Encounter.BOSS]:
		return [boss]
	if encounter == Encounter.SINGLE:
		return [single] + COMPANIONS.get(single, [])
	var waves := WAVES[encounter]
	return waves[mini(wave, waves.size()) - 1]


## Zählt einen Gegner mit, auch wenn ihn ein anderer gerufen hat.
func _register(enemy: Enemy) -> void:
	_alive += 1
	enemy.died.connect(_on_enemy_died)
	enemy.spawned.connect(_register)


func _on_enemy_died() -> void:
	_alive -= 1
	if _alive > 0:
		return
	if encounter == Encounter.WAVES:
		_after(WAVE_PAUSE, start_next_wave)
	elif not player.is_dead():
		_hud.message = "Geschafft"
		_after(RESTART_PAUSE, _restart)


func _on_player_died() -> void:
	_hud.message = "Besiegt"
	_hud.defeated = true
	_after(RESTART_PAUSE, _restart)


func _on_encounter_chosen(wanted: Encounter) -> void:
	encounter = wanted
	is_choosing = false
	LoadingScreen.open(get_tree(), scene_file_path)


func _restart() -> void:
	get_tree().reload_current_scene()


func _after(seconds: float, action: Callable) -> void:
	get_tree().create_timer(seconds, false).timeout.connect(action)


func _build_walls() -> void:
	var walls := StaticBody2D.new()
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var plane := WorldBoundaryShape2D.new()
		plane.normal = -side
		var point_on_wall := SIZE / 2.0 + side * SIZE / 2.0
		plane.distance = plane.normal.dot(point_on_wall)
		_add_shape(walls, plane, Vector2.ZERO)
	for pillar in PILLARS:
		var circle := CircleShape2D.new()
		circle.radius = PILLAR_RADIUS
		_add_shape(walls, circle, pillar)
		_nav.add_circle(pillar, PILLAR_RADIUS)
	# In derselben Welt wie die Figuren, sonst stoßen sie nicht dagegen.
	$Screen/World.add_child(walls)


func _add_shape(body: StaticBody2D, shape: Shape2D, at: Vector2) -> void:
	var node := CollisionShape2D.new()
	node.shape = shape
	node.position = at
	body.add_child(node)
