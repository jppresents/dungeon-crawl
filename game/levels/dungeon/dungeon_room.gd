class_name DungeonRoom
extends Node2D
## Ein Raum im Level: Wände, Gitter und Gegner. Wird vom Dungeon betreten.
## Wie er aussieht, steht in DungeonRoomView.

signal cleared
signal wave_started

## Hält nur Gegner auf. So bleiben sie im Raum und ihre Wegfindung muss keine
## Türen kennen, während Spieler und Schüsse durchkommen.
const ENEMY_BARRIER := 1 << 3
const WAVE_PAUSE := 0.8

var plan: RoomPlan
var door_directions: Array[Vector2] = []
var player: Player
## Hier kommen Gegner hinein, damit sie sich mit dem Spieler richtig überdecken.
var actors: Node2D

var is_cleared := false
var is_fighting := false
var wave := 0
## Wegfindung, gemeinsam für alle Gegner im Raum.
var nav: RoomNav

var _gates: Array[Door] = []
var _enemies: Array[Enemy] = []
var _alive := 0


func _ready() -> void:
	position = plan.center
	visible = false
	nav = plan.template.build_nav(plan.center)
	_build_walls()
	_build_low_obstacles()
	_build_doorways()
	add_child(DungeonRoomView.new())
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
	wave_started.emit()


func _spawn(group: Array, awake: bool) -> void:
	# Die entferntesten Punkte zuerst, damit niemand neben dem Spieler erscheint.
	var spawns := Array(plan.template.spawns)
	var from := player.global_position - global_position
	spawns.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_squared_to(from) > b.distance_squared_to(from))
	_enemies.clear()
	_alive = 0
	for i in group.size():
		for enemy in EnemyRoster.create(group[i], plan.center + spawns[i],
				plan.health_tier, plan.damage_tier):
			enemy.collision_mask |= ENEMY_BARRIER
			enemy.arena = plan.rect()
			enemy.nav = nav
			_register(enemy)
			actors.add_child(enemy)
			enemy.set_physics_process(awake)


## Zählt einen Gegner mit, auch wenn ihn ein anderer gerufen hat.
func _register(enemy: Enemy) -> void:
	_alive += 1
	enemy.died.connect(_on_enemy_died)
	enemy.spawned.connect(_register)
	# Ein Pfeil aus dem Nachbarraum weckt wartende Gegner, auch wenn er abprallt.
	enemy.hurt.connect(enemy.set_physics_process.bind(true))
	enemy.blocked.connect(enemy.set_physics_process.bind(true))
	enemy.visible = visible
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
	var body := StaticBody2D.new()
	for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var along := dir.orthogonal().abs()
		var middle := dir * (half + Vector2.ONE * DungeonLayout.WALL / 2.0)
		var reach := along.dot(half) + DungeonLayout.WALL
		var gap := DungeonLayout.DOOR_WIDTH / 2.0 if dir in door_directions else 0.0
		var size := along * (reach - gap) + dir.abs() * DungeonLayout.WALL
		for side: float in [-1.0, 1.0]:
			var center := middle + along * side * (reach + gap) / 2.0
			add_box(body, Rect2(center - size / 2.0, size))
	for pillar in plan.template.pillars:
		_add_circle(body, pillar, plan.template.pillar_radius)
	for lantern in plan.template.lanterns:
		_add_circle(body, lantern, RoomTemplate.LANTERN_RADIUS)
	for wall in plan.template.walls:
		add_box(body, wall)
	add_child(body)


func _build_low_obstacles() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = Actor.LOW_OBSTACLES
	for box in plan.template.low_walls:
		add_box(body, box)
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


func _add_circle(body: StaticBody2D, at: Vector2, radius: float) -> void:
	var circle := CircleShape2D.new()
	circle.radius = radius
	var node := CollisionShape2D.new()
	node.shape = circle
	node.position = at
	body.add_child(node)


static func add_box(body: StaticBody2D, box: Rect2) -> void:
	var rectangle := RectangleShape2D.new()
	rectangle.size = box.size
	var node := CollisionShape2D.new()
	node.shape = rectangle
	node.position = box.get_center()
	body.add_child(node)
