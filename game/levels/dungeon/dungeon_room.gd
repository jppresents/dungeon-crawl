class_name DungeonRoom
extends Node2D
## Ein Raum im Level: Wände, Gitter und Gegner. Wird vom Dungeon betreten.

signal cleared

const ENEMIES: Dictionary[StringName, PackedScene] = {
	&"melee": preload("res://actors/melee/melee_enemy.tscn"),
	&"ranged": preload("res://actors/ranged/ranged_enemy.tscn"),
	&"miniboss": preload("res://actors/bosses/miniboss.tscn"),
	&"boss": preload("res://actors/bosses/boss.tscn"),
}
## Hält nur Gegner auf. So bleiben sie im Raum und brauchen keine Wegfindung
## durch Türen, während Spieler und Schüsse durchkommen.
const ENEMY_BARRIER := 1 << 3
const WAVE_PAUSE := 0.8
const TILE := 32
const FLOORS: Dictionary[RoomTemplate.Kind, Color] = {
	RoomTemplate.Kind.START: Color("2a3f3f"),
	RoomTemplate.Kind.TRAVEL: Color("2b2d42"),
	RoomTemplate.Kind.COMBAT: Color("3d2b3a"),
	RoomTemplate.Kind.ITEM: Color("3d3a28"),
	RoomTemplate.Kind.MINIBOSS: Color("472a30"),
	RoomTemplate.Kind.BOSS: Color("4d2323"),
}

var plan: RoomPlan
var door_directions: Array[Vector2] = []
var player: Player
## Hier kommen Gegner hinein, damit sie sich mit dem Spieler richtig überdecken.
var actors: Node2D

var is_cleared := false
var is_fighting := false
var wave := 0

var _gates: Array[Door] = []
var _enemies: Array[Enemy] = []
var _alive := 0
var _walls: Array[Rect2] = []


func _ready() -> void:
	position = plan.center
	visible = false
	_build_walls()
	_build_doorways()
	if plan.waves.is_empty():
		is_cleared = true
	elif not plan.locks_in():
		_spawn(plan.waves[0], false)


## Räumt den Raum ohne Kampf, etwa weil der Miniboss schon besiegt ist.
func skip_fight() -> void:
	is_cleared = true


func reveal() -> void:
	visible = true
	for enemy in _enemies:
		if is_instance_valid(enemy):
			enemy.visible = true


func enter() -> void:
	for enemy in _enemies:
		if is_instance_valid(enemy):
			enemy.set_physics_process(true)
	if plan.locks_in() and not is_cleared and not is_fighting:
		is_fighting = true
		for gate in _gates:
			gate.set_closed(true)
		_next_wave()


## Gegner verfolgen niemanden in andere Räume, sie warten.
func leave() -> void:
	for enemy in _enemies:
		if is_instance_valid(enemy) and not enemy.is_dead():
			enemy.set_physics_process(false)


func _next_wave() -> void:
	if player.is_dead():
		return
	wave += 1
	_spawn(plan.waves[wave - 1], true)


func _spawn(group: Array, awake: bool) -> void:
	# Die entferntesten Punkte zuerst, damit niemand neben dem Spieler erscheint.
	var spawns := Array(plan.template.spawns)
	var from := player.global_position - global_position
	spawns.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_squared_to(from) > b.distance_squared_to(from))
	_enemies.clear()
	_alive = group.size()
	for i in group.size():
		var enemy: Enemy = ENEMIES[group[i]].instantiate()
		enemy.position = plan.center + spawns[i]
		enemy.collision_mask |= ENEMY_BARRIER
		enemy.died.connect(_on_enemy_died)
		enemy.visible = visible
		actors.add_child(enemy)
		enemy.set_physics_process(awake)
		_enemies.append(enemy)


func _on_enemy_died() -> void:
	_alive -= 1
	if _alive > 0:
		return
	if plan.locks_in() and wave < plan.waves.size():
		get_tree().create_timer(WAVE_PAUSE, false).timeout.connect(_next_wave)
		return
	is_cleared = true
	is_fighting = false
	for gate in _gates:
		gate.set_closed(false)
	cleared.emit()


func _build_walls() -> void:
	var half := plan.template.size / 2.0
	for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var along := dir.orthogonal().abs()
		var middle := dir * (half + Vector2.ONE * DungeonLayout.WALL / 2.0)
		var reach := along.dot(half) + DungeonLayout.WALL
		var gap := DungeonLayout.DOOR_WIDTH / 2.0 if dir in door_directions else 0.0
		var size := along * (reach - gap) + dir.abs() * DungeonLayout.WALL
		for side: float in [-1.0, 1.0]:
			var center := middle + along * side * (reach + gap) / 2.0
			_walls.append(Rect2(center - size / 2.0, size))
	var body := StaticBody2D.new()
	for wall in _walls:
		add_box(body, wall)
	for pillar in plan.template.pillars:
		var circle := CircleShape2D.new()
		circle.radius = plan.template.pillar_radius
		var node := CollisionShape2D.new()
		node.shape = circle
		node.position = pillar
		body.add_child(node)
	add_child(body)


func _build_doorways() -> void:
	var barrier := StaticBody2D.new()
	barrier.collision_layer = ENEMY_BARRIER
	for dir in door_directions:
		var at := dir * (plan.template.size + Vector2.ONE * DungeonLayout.WALL) / 2.0
		var size := dir.orthogonal().abs() * DungeonLayout.DOOR_WIDTH \
			+ dir.abs() * DungeonLayout.WALL
		add_box(barrier, Rect2(at - size / 2.0, size))
		if plan.locks_in():
			var gate := Door.new()
			gate.size = size
			gate.position = at
			_gates.append(gate)
			add_child(gate)
	add_child(barrier)


static func add_box(body: StaticBody2D, box: Rect2) -> void:
	var rectangle := RectangleShape2D.new()
	rectangle.size = box.size
	var node := CollisionShape2D.new()
	node.shape = rectangle
	node.position = box.get_center()
	body.add_child(node)


func _draw() -> void:
	var size := plan.template.size
	var area := Rect2(-size / 2.0, size)
	var tint := FLOORS[plan.kind]
	draw_rect(area, tint)
	for x in range(0, int(size.x), TILE):
		for y in range(0, int(size.y), TILE):
			if (x + y) / TILE % 2 == 0:
				var tile := Rect2(area.position + Vector2(x, y), Vector2(TILE, TILE))
				draw_rect(tile.intersection(area), tint.lightened(0.05))
	for wall in _walls:
		draw_rect(wall, Color("4a4e69"))
	for pillar in plan.template.pillars:
		draw_circle(pillar, plan.template.pillar_radius, Color("6c7090"))
		draw_circle(pillar - Vector2(0, 4), plan.template.pillar_radius - 4, Color("8488a8"))
