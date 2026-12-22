class_name DungeonSync
extends Node
## Verbindet den Level mit der Koop-Sitzung: zeigt Mitspieler, verteilt als Host den
## Stand der Welt oder übernimmt ihn als Gast. Dazu die Regeln, die es nur im Koop gibt.

const LOBBY := "res://net/coop_lobby.tscn"
const PLAYER := preload("res://actors/player/player.tscn")
## Je Startplatz. Rot und Türkis haben schon eine Bedeutung.
const COLORS: Array[Color] = [
	Glow.GOLD, Color("7cc6fe"), Color("ef8ad8"), Color("8fe36b"), Color("ff9a4d"), Color("b79cff")]

const REVIVE_TIME := 3.0
const REVIVE_REACH := 30.0
const REVIVED_HEALTH := 2
## Nur wer mehr hat, bezahlt fürs Aufwecken.
const HELPER_KEEPS := 2
const REVIVE_PROTECTION := 1.5
## Geht der Helfer weg, verfällt der Fortschritt so viel schneller.
const REVIVE_DECAY := 2.0

## Abstand zwischen Figuren, die nebeneinander erscheinen.
const PERSONAL_SPACE := 24.0
const STAND_MARGIN := 12.0

var dungeon: Dungeon

var _session := Coop.session
var _avatars: Dictionary[int, Player] = {}
var _phase := WorldState.Phase.PLAYING
var _phase_left := 0.0
var _send_left := 0.0
var _applied: WorldState
var _by_portal := false
var _leaving := false
## Kampf, zu dem die eigene Figur schon geholt wurde.
var _joined_fight: DungeonRoom
var _revive_count := 0
var _revived_by := 0
## Wie oft jeder Mitspieler schon geweckt wurde.
var _seen_revives: Dictionary[int, int] = {}


func _init() -> void:
	# Vor den Figuren, damit sie im selben Schritt den neuen Stand sehen.
	process_physics_priority = -1
	_by_portal = Dungeon.run.arrives_by_portal


func _ready() -> void:
	dungeon.player.revive_reach = REVIVE_REACH
	if _session.just_joined:
		_session.just_joined = false
		dungeon.player.warp_color = Dungeon.SUMMON_COLOR
		dungeon.player.appear()


## Neue erscheinen neben einem zufälligen Mitspieler, sonst alle gemeinsam am Start.
func start_position() -> Vector2:
	var layout := Dungeon.run.layout
	if _session.just_joined:
		var others := _session.players.values().filter(
			func(state: PlayerState) -> bool: return state.epoch == _session.epoch)
		var living := others.filter(func(state: PlayerState) -> bool: return state.health > 0)
		if living:
			others = living
		if others:
			return _spot_near(others.pick_random().position)
	var slot := _session.slot_of(_session.my_id())
	if slot == 0:
		return layout.rooms[0].center
	return layout.rooms[0].center \
		+ Vector2.from_angle(slot * TAU / COLORS.size()) * PERSONAL_SPACE


func status() -> String:
	if not _session.net.is_online():
		return "Verbindung weg"
	if _session.role == Coop.Role.SEARCHING:
		return "Host weg"
	return "%d Spieler%s" % [_avatars.size() + 1, "  Host" if _session.is_host() else ""]


func complete() -> void:
	_set_phase(WorldState.Phase.COMPLETE)


func _physics_process(delta: float) -> void:
	if _leaving:
		return
	match _session.role:
		Coop.Role.HOST:
			_lead(delta)
		Coop.Role.GUEST:
			_follow()
		Coop.Role.SEARCHING:
			if _session.may_take_over():
				_take_over()
	if _leaving:
		return
	_update_avatars()
	_join_fight()
	_help_up(delta)
	_send_left -= delta
	if _send_left <= 0.0:
		_send_left = Coop.SEND_INTERVAL
		_send()


# --- Host ---

func _lead(delta: float) -> void:
	for hit in _session.incoming_hits:
		_strike(hit)
	_session.incoming_hits.clear()
	_phase_left -= delta
	var everyone_down := Player.all(get_tree()).all(
		func(player: Player) -> bool: return player.is_dead())
	match _phase:
		WorldState.Phase.PLAYING:
			if everyone_down:
				_set_phase(WorldState.Phase.DEFEATED)
		WorldState.Phase.DEFEATED:
			if not everyone_down:
				_set_phase(WorldState.Phase.PLAYING)
			elif _phase_left <= 0.0:
				_reload()
		WorldState.Phase.COMPLETE:
			if _phase_left <= 0.0:
				dungeon.next_level()
				_session.next_epoch()
				_leaving = true


func _strike(hit: PlayerState.Hit) -> void:
	for room in dungeon.rooms:
		for enemy in room.enemies():
			if enemy.net_id == hit.enemy:
				var data := dungeon.player.attack_data.duplicate() as AttackData
				data.damage = hit.damage
				enemy.receive_hit(data, enemy.global_position - Vector2.from_angle(hit.angle))
				return


func _set_phase(phase: WorldState.Phase) -> void:
	if phase == _phase:
		return
	_phase = phase
	match phase:
		WorldState.Phase.COMPLETE:
			_phase_left = Dungeon.NEXT_LEVEL_PAUSE
			dungeon.show_complete()
		_:
			_phase_left = Dungeon.RESTART_PAUSE
			dungeon.show_defeat(phase == WorldState.Phase.DEFEATED)


func _reload() -> void:
	_leaving = true
	_session.next_epoch()
	get_tree().reload_current_scene()


func _make_world() -> WorldState:
	var world := WorldState.new()
	var run := Dungeon.run
	world.level_seed = run.layout.level_seed
	world.phase = _phase
	world.by_portal = _by_portal
	for room in dungeon.rooms:
		var plan := room.plan
		var bits := 0
		if room.is_cleared:
			bits |= WorldState.Room.CLEARED
		if room.is_fighting:
			bits |= WorldState.Room.FIGHTING
		if plan.key in run.keys:
			bits |= WorldState.Room.KEY_TAKEN
		if plan.id in run.taken_hearts:
			bits |= WorldState.Room.HEART_TAKEN
		if plan.id in run.visited:
			bits |= WorldState.Room.VISITED
		if plan.lock in run.opened_locks:
			bits |= WorldState.Room.UNLOCKED
		world.rooms.append(bits)
		world.waves.append(room.wave)
		for enemy in room.enemies():
			var state := enemy.to_state()
			state.room = plan.id
			state.kind = DungeonRoom.ENEMIES.keys().find(enemy.kind)
			world.enemies.append(state)
	return world


# --- Gast ---

func _follow() -> void:
	var world := _session.world
	# Wer als Host geschlafen hat, muss seinen veralteten Stand verwerfen.
	if _session.just_joined or world.epoch != _session.epoch or world.level_seed != Dungeon.run.layout.level_seed:
		_change_level(world)
		return
	if world != _applied:
		_applied = world
		dungeon.follow(world)
		_set_phase(world.phase)
		_update_puppets(world)
	_move_puppets()


func _change_level(world: WorldState) -> void:
	if not Dungeon.start_from(world):
		_open_lobby()
		return
	_leaving = true
	_session.enter_epoch(world.epoch)
	get_tree().reload_current_scene()


## Gegner erscheinen, verlieren Leben und zerfallen wie beim Host.
func _update_puppets(world: WorldState) -> void:
	var known: Dictionary[int, bool] = {}
	for room in dungeon.rooms:
		for enemy in room.enemies():
			known[enemy.net_id] = true
			var state := world.enemy(enemy.net_id)
			if state:
				enemy.max_health = state.max_health
			enemy.set_health(
				state.health - _session.pending_damage(state.id) if state else 0)
	for state in world.enemies:
		DungeonRoom.last_enemy_id = maxi(DungeonRoom.last_enemy_id, state.id)
		var health := state.health - _session.pending_damage(state.id)
		if state.id in known or health <= 0 or state.kind >= DungeonRoom.ENEMIES.size():
			continue
		var kind: StringName = DungeonRoom.ENEMIES.keys()[state.kind]
		var enemy := dungeon.rooms[state.room].add_enemy(kind, state.id, state.position)
		enemy.max_health = state.max_health
		enemy.health = health


func _move_puppets() -> void:
	var history := _session.world_history
	if not history.sample(Time.get_ticks_msec()):
		return
	var from: WorldState = history.from
	var to: WorldState = history.to
	for room in dungeon.rooms:
		for enemy in room.enemies():
			var before := from.enemy(enemy.net_id)
			var after := to.enemy(enemy.net_id)
			if before and after:
				enemy.show_state(before, after, history.fraction, _seconds(history))


## Der Host ist weg und dieser Spieler der Nächste: Aus den Puppen werden echte Gegner.
func _take_over() -> void:
	if _applied == null:
		_open_lobby()
		return
	_session.take_over()
	for room in dungeon.rooms:
		room.take_over(dungeon.is_occupied(room))


func _open_lobby() -> void:
	_leaving = true
	_session.search()
	get_tree().change_scene_to_file(LOBBY)


# --- Alle ---

## Zeit zwischen den beiden Ständen, zwischen denen gezeigt wird. 0, wenn nichts Neues da ist.
static func _seconds(history: VibeSnapshots) -> float:
	return 0.0 if history.fraction >= 1.0 or history.from == history.to else Coop.SEND_INTERVAL


func _update_avatars() -> void:
	dungeon.player.set_glow(_color_of(_session.my_id()))
	for id: int in _avatars.keys():
		var state: PlayerState = _session.players.get(id)
		if state == null or state.epoch != _session.epoch:
			dungeon.forget(_avatars[id])
			_avatars[id].free()
			_avatars.erase(id)
	for id in _session.players:
		var state := _session.players[id]
		if state.epoch != _session.epoch:
			continue
		if id not in _avatars:
			_add_avatar(id, state)
		var history := _session.player_history[id]
		if history.sample(Time.get_ticks_msec()):
			_avatars[id].show_state(history.from, history.to, history.fraction, _seconds(history))
		_avatars[id].set_glow(_color_of(id))
		_pay_for_help(id, state)


func _add_avatar(id: int, state: PlayerState) -> void:
	var avatar: Player = PLAYER.instantiate()
	avatar.is_remote = true
	avatar.revive_reach = REVIVE_REACH
	avatar.position = state.position
	dungeon.player.add_sibling(avatar)
	avatar.health = state.health
	_avatars[id] = avatar
	_seen_revives[id] = state.revive_count


func _color_of(id: int) -> Color:
	return COLORS[_session.slot_of(id) % COLORS.size()]


## Beginnt ein Kampf hinter Gittern, gehört jeder dazu.
func _join_fight() -> void:
	var room := dungeon.fighting_room()
	if room == null:
		_joined_fight = null
		return
	var player := dungeon.player
	var at := player.global_position
	if player.is_warping():
		return
	# Beim Schließen zählt, wer schon ganz drin ist. Danach darf man an die Wand.
	if dungeon.room_at(at) == room or _joined_fight == room and room.plan.rect().has_point(at):
		_joined_fight = room
		return
	var target := room.plan.center
	for other: Player in _avatars.values():
		if dungeon.room_at(other.global_position) == room:
			target = other.global_position
			break
	_joined_fight = room
	dungeon.summon(_spot_near(target))


## Wer am Boden liegt, rechnet selbst, wie weit das Aufwecken ist.
func _help_up(delta: float) -> void:
	var player := dungeon.player
	if not player.is_dead() or player.is_warping() or _phase == WorldState.Phase.COMPLETE:
		player.revive_progress = 0.0
		return
	var helper := 0
	var nearest := REVIVE_REACH
	for id in _avatars:
		var avatar := _avatars[id]
		var distance := avatar.global_position.distance_to(player.global_position)
		if not avatar.is_dead() and not avatar.is_warping() and distance <= nearest:
			helper = id
			nearest = distance
	if helper == 0:
		player.revive_progress = maxf(0.0, player.revive_progress - delta * REVIVE_DECAY / REVIVE_TIME)
		return
	player.revive_progress += delta / REVIVE_TIME
	if player.revive_progress >= 1.0:
		player.revive(REVIVED_HEALTH, REVIVE_PROTECTION)
		_revive_count = (_revive_count + 1) % 256
		_revived_by = helper


## Der Geweckte nennt seinen Helfer, der bezahlt dann selbst.
func _pay_for_help(id: int, state: PlayerState) -> void:
	if state.revive_count == _seen_revives[id]:
		return
	_seen_revives[id] = state.revive_count
	var player := dungeon.player
	if state.revived_by == _session.my_id() and player.health > HELPER_KEEPS:
		player.health -= 1


func _send() -> void:
	var state := dungeon.player.to_state()
	state.revive_count = _revive_count
	state.revived_by = _revived_by
	_session.send_player(state)
	if _session.is_host():
		_session.send_world(_make_world())


## Freie Stelle neben [param point]. In Gängen ist der Platz knapp, dort genau darauf.
func _spot_near(point: Vector2) -> Vector2:
	for plan in Dungeon.run.layout.rooms:
		if not plan.rect().has_point(point):
			continue
		var turn := randf() * TAU
		for i in 8:
			var spot := point + Vector2.from_angle(turn + i * TAU / 8.0) * PERSONAL_SPACE
			if plan.has_space_at(spot, STAND_MARGIN):
				return spot
	return point
