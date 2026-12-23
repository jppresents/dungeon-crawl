class_name DungeonGenerator
extends RefCounted
## Plant erst den Ablauf als Baum und setzt ihn dann in Räume um:
## Hauptweg und Abzweigungen, Schlösser und Schlüssel, Platz, Vorlagen, Gegner.

const Kind := RoomTemplate.Kind
## Start, ein Raum, Miniboss, ein Raum, Boss.
const MIN_MAIN_PATH := 5
const MAX_ATTEMPTS := 200
const DIRECTIONS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

## Noch nicht gezogene Gegner.
var _bag: Array[StringName] = []
var _config: DungeonConfig
var _rng := RandomNumberGenerator.new()
var _rooms: Array[RoomPlan] = []


static func generate(config: DungeonConfig, level_seed: int) -> DungeonLayout:
	return DungeonGenerator.new()._generate(config, level_seed)


func _generate(config: DungeonConfig, level_seed: int) -> DungeonLayout:
	_config = config
	_rng.seed = level_seed
	# Passt ein Plan nicht aufs Raster, macht derselbe Zufall mit dem nächsten weiter.
	for attempt in MAX_ATTEMPTS:
		_plan_tree()
		if _place_on_grid():
			_pick_templates()
			_set_positions()
			_fill()
			var layout := DungeonLayout.new()
			layout.level_seed = level_seed
			layout.rooms = _rooms
			return layout
	push_error("Kein Level für Seed %d" % level_seed)
	return null


func _plan_tree() -> void:
	_rooms = []
	var count := _rng.randi_range(_config.min_rooms, _config.max_rooms)
	var most_branches := count - MIN_MAIN_PATH
	var locks := clampi(count / _config.rooms_per_lock, 1, most_branches)
	var branches := clampi(floori(count * _config.branch_share), locks, most_branches)
	var length := count - branches
	_plan_main_path(length)
	_plan_locks(length, locks)
	for i in branches - locks:
		# Schätze dürfen überall abzweigen, auch hinter einem Schlüsselraum.
		var host := _rooms[_rng.randi_range(0, _rooms.size() - 1)]
		if host.kind == Kind.BOSS:
			host = _rooms[0]
		_add_room(Kind.ITEM, host)


func _plan_main_path(length: int) -> void:
	var middle := length / 2
	var fillers: Array[Kind] = []
	for i in length - 3:
		fillers.append(Kind.COMBAT if i % 2 == 0 else Kind.TRAVEL)
	_shuffle(fillers)
	for i in length:
		var kind := Kind.START
		if i == length - 1:
			kind = Kind.BOSS
		elif i == middle:
			kind = Kind.MINIBOSS
		elif i > 0:
			kind = fillers.pop_back()
		var room := _add_room(kind, _rooms[i - 1] if i > 0 else null)
		room.is_late = i > middle


## Schlösser liegen auf dem Hauptweg. Der Schlüssel liegt in einer Abzweigung
## zwischen dem vorigen Schloss und dem eigenen, also immer davor.
func _plan_locks(length: int, locks: int) -> void:
	var spots := range(2, length)
	_shuffle(spots)
	spots = spots.slice(0, locks)
	spots.sort()
	var earliest_host := 0
	for i in spots.size():
		_rooms[spots[i]].lock = i
		var host := _rooms[_rng.randi_range(earliest_host, spots[i] - 1)]
		var kind := Kind.COMBAT if _rng.randf() < 0.5 else Kind.ITEM
		_add_room(kind, host).key = i
		earliest_host = spots[i]


func _add_room(kind: Kind, parent: RoomPlan) -> RoomPlan:
	var room := RoomPlan.new()
	room.id = _rooms.size()
	room.kind = kind
	if parent:
		room.parent = parent.id
		room.is_late = parent.is_late
	_rooms.append(room)
	return room


## Jeder Raum bekommt ein freies Feld neben seinem Elternraum.
func _place_on_grid() -> bool:
	var taken := {Vector2i.ZERO: true}
	for room in _rooms.slice(1):
		var free: Array[Vector2i] = []
		for direction in DIRECTIONS:
			var cell := _rooms[room.parent].cell + direction
			if not taken.has(cell):
				free.append(cell)
		if free.is_empty():
			return false
		room.cell = free[_rng.randi_range(0, free.size() - 1)]
		taken[room.cell] = true
	return true


func _pick_templates() -> void:
	for room in _rooms:
		var fitting := _config.templates.filter(func(template: RoomTemplate) -> bool:
			return room.kind in template.kinds)
		var template: RoomTemplate = fitting[_rng.randi_range(0, fitting.size() - 1)]
		# Im Startraum liegen Waffen und Portal an festen Plätzen.
		if room.kind != Kind.START:
			room.flip = Vector2(_rng.randi_range(0, 1), _rng.randi_range(0, 1)) * 2.0 - Vector2.ONE
		room.template_name = template.resource_path.get_file().get_basename()
		room.template = template.mirrored(room.flip)


## Spalten und Zeilen sind so groß wie ihr größter Raum. Das hält die Gänge kurz.
func _set_positions() -> void:
	var columns := _axis_centers(0)
	var rows := _axis_centers(1)
	for room in _rooms:
		room.center = Vector2(columns[room.cell.x], rows[room.cell.y])


func _axis_centers(axis: int) -> Dictionary[int, float]:
	var extents: Dictionary[int, float] = {}
	for room in _rooms:
		var index := room.cell[axis]
		extents[index] = maxf(extents.get(index, 0.0), room.template.size[axis])
	var indices := extents.keys()
	indices.sort()
	var centers: Dictionary[int, float] = {}
	var edge := 0.0
	for index: int in indices:
		centers[index] = edge + extents[index] / 2.0
		edge += extents[index] + DungeonLayout.GAP
	return centers


func _fill() -> void:
	for room in _rooms:
		match room.kind:
			Kind.COMBAT:
				var late := 1 if room.is_late else 0
				var waves := _config.waves_after_miniboss if late else _config.waves_before_miniboss
				for i in waves:
					room.waves.append(_group(mini(1 + i + late, _config.max_wave_size)))
			Kind.TRAVEL:
				room.waves.append(_group(_rng.randi_range(1, 2)))
			Kind.ITEM:
				# Ein Schlüssel wird bewacht, ein Schatz ist geschenkt.
				if room.key != RoomPlan.NONE:
					room.waves.append(_group(2))
	_choose_bosses()


## Der Endboss hat den Körper des Zwischenbosses. Zwei Fähigkeiten kennt man also
## schon, der fremde Kopf zeigt, was dazukommt.
func _choose_bosses() -> void:
	var bodies := BossRoster.bodies()
	var body := bodies[_rng.randi_range(0, bodies.size() - 1)]
	var heads := BossRoster.heads_for(body)
	var head := heads[_rng.randi_range(0, heads.size() - 1)]
	for room in _rooms:
		if room.kind == Kind.MINIBOSS:
			room.waves.append([BossRoster.mini(body)])
		elif room.kind == Kind.BOSS:
			room.waves.append([BossRoster.final(body, head)])


func _group(size: int) -> Array[StringName]:
	var group: Array[StringName] = []
	for i in size:
		group.append(_draw_enemy(group, size))
	return group


## Zieht den nächsten passenden Gegner aus dem Beutel. Steinwächter passen immer.
func _draw_enemy(group: Array[StringName], size: int) -> StringName:
	while true:
		for i in _bag.size():
			if EnemyRoster.fits(_bag[i], group, size):
				return _bag.pop_at(i)
		var refill: Array[StringName] = []
		for enemy in _config.enemy_counts:
			for i in _config.enemy_counts[enemy]:
				refill.append(enemy)
		_shuffle(refill)
		_bag.append_array(refill)
	return &""


## Array.shuffle() nutzt den globalen Zufall und wäre nicht reproduzierbar.
func _shuffle(items: Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var swap: Variant = items[i]
		items[i] = items[j]
		items[j] = swap
