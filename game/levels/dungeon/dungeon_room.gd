class_name DungeonRoom
extends Node2D
## Ein Raum im Level: Wände, Gitter und Gegner. Wird vom Dungeon betreten.
## Wie er aussieht, steht in DungeonRoomView.

signal cleared
signal wave_started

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
## Leben von Miniboss und Boss je weiterem Mitspieler, als Anteil des normalen.
const BOSS_HEALTH_PER_PLAYER := 0.7
const BOSSES: Array[StringName] = [&"miniboss", &"boss"]
## Mehr passen nicht in einen Raum.
const MAX_CROWD := 10

var plan: RoomPlan
var door_directions: Array[Vector2] = []
## Hier kommen Gegner hinein, damit sie sich mit dem Spieler richtig überdecken.
var actors: Node2D

var is_cleared := false
var is_fighting := false
var wave := 0

## Kennung des zuletzt erschienenen Gegners, im Koop bei allen gleich.
static var last_enemy_id := 0

var _gates: Array[Door] = []
var _enemies: Array[Enemy] = []
## Im Durchgangsraum sind die zusätzlichen Gegner für Mitspieler schon da.
var _is_crowded := false


func _ready() -> void:
	position = plan.center
	visible = false
	_build_walls()
	_build_doorways()
	add_child(DungeonRoomView.new())
	if plan.waves.is_empty():
		is_cleared = true
	elif not plan.locks_in() and not Coop.is_guest():
		_spawn(plan.waves[0], false)


## Räumt den Raum ohne Kampf, etwa weil der Miniboss schon besiegt ist.
func skip_fight() -> void:
	is_cleared = true


func reveal() -> void:
	visible = true
	for enemy in _enemies:
		if is_instance_valid(enemy):
			enemy.visible = true


## Mit [param may_fight] = false beginnt kein Kampf, weil schon woanders einer läuft.
func enter(may_fight := true) -> void:
	if not plan.locks_in() and not is_cleared and not _is_crowded:
		_is_crowded = true
		_add_enemies(_extra(plan.waves[0]), true)
	for enemy in _enemies:
		if is_instance_valid(enemy):
			enemy.set_physics_process(true)
	if plan.locks_in() and not is_cleared and not is_fighting and may_fight:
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
	# Im Koop kann noch jemand aufgeweckt werden.
	if Coop.session == null and Player.all(get_tree())[0].is_dead():
		return
	wave += 1
	var group := plan.waves[wave - 1]
	_spawn(group + _extra(group), true)
	wave_started.emit()


## Weitere Gegner für Mitspieler: je einer mehr, in derselben Mischung.
func _extra(group: Array) -> Array:
	var extra := []
	if group[0] in BOSSES:
		return extra
	for i in mini(Player.all(get_tree()).size() - 1, MAX_CROWD - group.size()):
		extra.append(group[i % group.size()])
	return extra


func _spawn(group: Array, awake: bool) -> void:
	_enemies.clear()
	_add_enemies(group, awake)


func _add_enemies(group: Array, awake: bool) -> void:
	# Die entferntesten Punkte zuerst, damit niemand neben dem Spieler erscheint.
	var spawns := Array(plan.template.spawns)
	var players := Player.all(get_tree())
	var distance := func(spawn: Vector2) -> float:
		return players.map(func(player: Player) -> float:
			return player.global_position.distance_squared_to(plan.center + spawn)).min()
	spawns.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return distance.call(a) > distance.call(b))
	for i in group.size():
		# Reichen die Punkte nicht, kommt der Rest etwas weiter innen dazu.
		var spawn: Vector2 = spawns[i % spawns.size()]
		spawn = spawn.move_toward(Vector2.ZERO, floorf(float(i) / spawns.size()) * 30.0)
		last_enemy_id = last_enemy_id % 65535 + 1
		var enemy := add_enemy(group[i], last_enemy_id, plan.center + spawn)
		if group[i] in BOSSES:
			enemy.max_health = roundi(enemy.max_health
				* (1.0 + BOSS_HEALTH_PER_PLAYER * (players.size() - 1)))
			enemy.health = enemy.max_health
		enemy.set_physics_process(awake)


func add_enemy(kind: StringName, id: int, at: Vector2) -> Enemy:
	var enemy: Enemy = ENEMIES[kind].instantiate()
	enemy.kind = kind
	enemy.net_id = id
	enemy.is_puppet = Coop.is_guest()
	enemy.position = at
	enemy.collision_mask |= ENEMY_BARRIER
	enemy.died.connect(_on_enemy_died)
	enemy.visible = visible
	actors.add_child(enemy)
	_enemies.append(enemy)
	return enemy


## Alle, die noch im Level sind, auch gerade besiegte.
func enemies() -> Array[Enemy]:
	var result: Array[Enemy] = []
	for enemy: Variant in _enemies:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			result.append(enemy)
	return result


## Der bisherige Gast ist jetzt Host und führt den Raum weiter.
func take_over(occupied: bool) -> void:
	_is_crowded = plan.id in Dungeon.run.visited
	for enemy in enemies():
		enemy.is_puppet = false
		if not enemy.is_dead():
			enemy.set_physics_process(occupied)
	# Vielleicht fiel der letzte Gegner, kurz bevor der alte Host ging.
	if not is_cleared and not _has_living() and (is_fighting or not plan.locks_in()):
		_on_group_beaten()


## Beim Gast: Stand des Raums vom Host.
func follow(new_wave: int, fighting: bool, now_cleared: bool) -> void:
	if fighting != is_fighting:
		is_fighting = fighting
		for gate in _gates:
			gate.set_closed(fighting)
	if new_wave != wave:
		wave = new_wave
		if fighting:
			wave_started.emit()
	if now_cleared and not is_cleared:
		is_cleared = true
		cleared.emit()


func _on_enemy_died() -> void:
	if not Coop.is_guest() and not _has_living():
		_on_group_beaten()


func _has_living() -> bool:
	return enemies().any(func(enemy: Enemy) -> bool: return not enemy.is_dead())


func _on_group_beaten() -> void:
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
