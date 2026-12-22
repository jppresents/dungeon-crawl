class_name CombatRoom
extends Node2D
## Testraum für das Kampfgefühl. Nach der letzten Welle wiederholt sich diese.

const MELEE := preload("res://actors/melee/melee_enemy.tscn")
const RANGED := preload("res://actors/ranged/ranged_enemy.tscn")
const WAVES: Array[Array] = [
	[MELEE],
	[MELEE, RANGED],
	[MELEE, MELEE, RANGED],
	[MELEE, RANGED, RANGED],
]
const SIZE := Vector2(576, 352)
const WALL := 24.0
const TILE := 32
const WAVE_PAUSE := 1.0
const RESTART_PAUSE := 1.6
## Säulen sind rund, damit Gegner ohne Wegfindung daran vorbeigleiten.
const PILLARS: Array[Vector2] = [
	Vector2(160, 110), Vector2(416, 110), Vector2(160, 242), Vector2(416, 242)]
const PILLAR_RADIUS := 15.0
const SPAWNS: Array[Vector2] = [Vector2(520, 176), Vector2(56, 60), Vector2(288, 310)]

var wave := 0

var _alive := 0

@onready var player: Player = $Actors/Player
@onready var camera: FollowCamera = $Camera
@onready var _actors: Node2D = $Actors
@onready var _controls: TouchControls = $Interface/TouchControls
@onready var _hud: Hud = $Interface/Hud


func _enter_tree() -> void:
	# Vor dem _ready der Kinder, damit Kamera und HUD den Spieler schon kennen.
	$Camera.target = $Actors/Player
	$Interface/Hud.player = $Actors/Player


func _ready() -> void:
	_build_walls()
	_controls.attack_pressed.connect(player.press_attack)
	_controls.dodge_pressed.connect(player.press_dodge)
	player.landed_hit.connect(_on_player_landed_hit)
	player.hurt.connect(_on_player_hurt)
	player.died.connect(_on_player_died)
	start_next_wave()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _physics_process(_delta: float) -> void:
	player.move_input = _controls.get_move()
	player.attack_held = _controls.is_attack_held()
	_controls.dodge_charge = player.dodge_charge()


func start_next_wave() -> void:
	if player.is_dead():
		return
	wave += 1
	_hud.wave = wave
	# Die entferntesten Punkte zuerst, damit niemand neben dem Spieler erscheint.
	var spawns := SPAWNS.duplicate()
	spawns.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_squared_to(player.position) > b.distance_squared_to(player.position))
	var scenes: Array = WAVES[mini(wave, WAVES.size()) - 1]
	_alive = scenes.size()
	for i in _alive:
		var enemy: Enemy = scenes[i].instantiate()
		enemy.position = spawns[i]
		enemy.died.connect(_on_enemy_died)
		_actors.add_child(enemy)


func _on_enemy_died() -> void:
	_alive -= 1
	if _alive == 0:
		_after(WAVE_PAUSE, start_next_wave)


func _on_player_landed_hit(target: Actor) -> void:
	camera.shake(5.0 if target.is_dead() else 3.0)
	_freeze(0.1 if target.is_dead() else 0.06)


func _on_player_hurt() -> void:
	camera.shake(7.0)
	_freeze(0.1)


func _on_player_died() -> void:
	_hud.message = "Besiegt"
	_after(RESTART_PAUSE, _restart)


func _restart() -> void:
	get_tree().reload_current_scene()


## Hält das Spiel für einen Moment fast an, damit Treffer Gewicht bekommen.
func _freeze(seconds: float) -> void:
	Engine.time_scale = 0.05
	get_tree().create_timer(seconds, false, false, true).timeout.connect(_unfreeze)


func _unfreeze() -> void:
	Engine.time_scale = 1.0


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
	add_child(walls)


func _add_shape(body: StaticBody2D, shape: Shape2D, at: Vector2) -> void:
	var node := CollisionShape2D.new()
	node.shape = shape
	node.position = at
	body.add_child(node)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE).grow(WALL), Color("4a4e69"))
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("2b2d42"))
	for x in range(0, int(SIZE.x), TILE):
		for y in range(0, int(SIZE.y), TILE):
			if (x + y) / TILE % 2 == 0:
				draw_rect(Rect2(x, y, TILE, TILE), Color("32354d"))
	for pillar in PILLARS:
		draw_circle(pillar, PILLAR_RADIUS, Color("6c7090"))
		draw_circle(pillar - Vector2(0, 4), PILLAR_RADIUS - 4, Color("8488a8"))
