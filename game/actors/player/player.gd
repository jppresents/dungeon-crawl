class_name Player
extends Actor
## Wird von außen gesteuert: move_input, attack_held, dodge_held, press_attack(), press_dodge(),
## press_special().

signal dodged
signal stunned
## Ganz im Portal verschwunden. Bleibt so bis [method appear].
signal vanished
signal weapon_changed
## Durch Schaden ist eine weitere Stufe der Spezialfähigkeit bereit.
signal stage_reached(stage: int)
signal special_started(stage: int)
## Etwas an der laufenden Spezialfähigkeit ist zu hören, siehe SoundPool.
signal special_sound(sound: String)
## Löst sich auf oder setzt sich wieder zusammen.
signal warp_started(appears: bool)

## So nah gilt beim Rennen als Berührung, zwischen den Rändern gemessen.
const TOUCH_MARGIN := 2.0

enum Action { NONE, ATTACK, DODGE, SPECIAL }
enum Warp { NONE, VANISHING, GONE, APPEARING }

## Die einzige Hauptwaffe. Sie bestimmt den Angriff.
@export var weapon: WeaponData:
	set(value):
		weapon = value
		power = 0
		_update_attack()
		weapon_changed.emit()
@export var dodge_speed := 310.0
@export var dodge_time := 0.2
## Zählt ab dem Ende der Rolle, nach einem Rennen ab dessen Ende.
@export var dodge_cooldown := 2.0
## Tempo, solange nach der Rolle die Taste gehalten bleibt. Nur zum Reisen gedacht:
## Ein Treffer dabei macht für [member sprint_stun_time] benommen.
@export var sprint_speed := 210.0
## So lange dauert es nach der Rolle vom normalen Tempo bis zum vollen.
@export var sprint_build_up := 1.5
@export var sprint_stun_time := 1.5
## Erst so lange nach der Rolle schadet Berühren und macht ein Treffer benommen.
@export var sprint_grace := 0.5
## So lange darf man beim Rennen stehen, etwa für einen Richtungswechsel mit der Tastatur.
@export var sprint_pause := 0.1
## Ab diesem Winkel zur Wand endet das Rennen. Flacher gleitet man daran entlang.
@export_range(0, 90) var sprint_wall_angle := 30.0
@export var hurt_invulnerability := 0.7
## So lange merkt sich das Spiel eine zu frühe Eingabe.
@export var buffer_time := 0.2
## Dauer des Verschwindens und ebenso des Erscheinens.
@export var warp_time := 0.7

var move_input := Vector2.ZERO
var attack_held := false
var dodge_held := false
## Farbe des Portals, durch das der Spieler geht. Nur für die Darstellung.
var warp_color := Color.WHITE
## Nach dem Sieg kann ihm nichts mehr passieren.
var is_safe := false
## Aufgeladen durch ausgeteilten und erlittenen Schaden, für [member WeaponData.special].
var power := 0
## Die laufende Spezialfähigkeit oder null.
var special: Special

## Leer im Test Modus: Dort sind alle Waffen auf Level 0.
var _progress: Progress
var _buffered := Action.NONE
var _buffer_left := 0.0
var _dodge_left := 0.0
var _cooldown_left := 0.0
var _hurt_left := 0.0
var _stun_left := 0.0
var _sprinting := false
var _sprint_time := 0.0
var _standing_time := 0.0
## Treffer durch bloßes Berühren eines Gegners beim Rennen.
var _bump := AttackData.new()
var _dodge_direction := Vector2.RIGHT
var _warp := Warp.NONE
var _warp_left := 0.0
var _warp_from := Vector2.ZERO
var _warp_center := Vector2.ZERO


## Mitten in Schlag, Rolle oder Teleport bleibt die Waffe in der Hand.
func can_swap_weapon() -> bool:
	return not (is_dead() or attack.is_running() or special or is_dodging() or is_warping())


## Übernimmt HP und Waffenlevel aus dem Spielstand. Nach einem Sieg noch einmal aufrufen:
## Neue HP kommen dazu, fehlende bleiben fehlend.
func apply_progress(progress: Progress) -> void:
	_progress = progress
	health += progress.max_health() - max_health
	max_health = progress.max_health()
	_update_attack()


## Die Waffe selbst teilen sich alle, deshalb bekommt nur eine Kopie den höheren Schaden.
func _update_attack() -> void:
	attack_data = scaled(weapon.attack)


## [param data] mit dem Schaden des Waffenlevels.
func scaled(data: AttackData) -> AttackData:
	var factor := _progress.damage_factor(weapon) if _progress else 1.0
	if factor == 1.0:
		return data
	var result: AttackData = data.duplicate()
	result.damage = roundi(data.damage * factor)
	return result


func press_attack() -> void:
	_buffer(Action.ATTACK)


func press_dodge() -> void:
	_buffer(Action.DODGE)


func press_special() -> void:
	_buffer(Action.SPECIAL)


func is_dodging() -> bool:
	return _dodge_left > 0.0


func is_sprinting() -> bool:
	return _sprinting and move_input != Vector2.ZERO


## Rennt schon so lange, dass Berühren schadet und Treffer benommen machen.
func is_sprint_risky() -> bool:
	return is_sprinting() and _sprint_time >= sprint_grace


## Kann sich nicht bewegen, nicht angreifen und nicht ausweichen.
func is_stunned() -> bool:
	return _stun_left > 0.0


## Löst sich über [param center] auf und wird dabei dorthin gezogen.
func vanish(center: Vector2, color: Color) -> void:
	warp_color = color
	_end_special()
	attack.cancel()
	knockback = Vector2.ZERO
	_dodge_left = 0.0
	_stun_left = 0.0
	_sprinting = false
	_warp = Warp.VANISHING
	_warp_left = warp_time
	_warp_from = global_position
	_warp_center = center
	warp_started.emit(false)


## Setzt sich an der aktuellen Stelle wieder zusammen.
func appear() -> void:
	_warp = Warp.APPEARING
	_warp_left = warp_time
	warp_started.emit(true)


## Solange reagiert der Spieler auf nichts und ist unverwundbar.
func is_warping() -> bool:
	return _warp != Warp.NONE


## 0: ganz da, 1: verschwunden.
func warp_amount() -> float:
	match _warp:
		Warp.VANISHING: return 1.0 - _warp_left / warp_time
		Warp.GONE: return 1.0
		Warp.APPEARING: return _warp_left / warp_time
	return 0.0


## Wie weit die Rolle wieder bereit ist, von 0 bis 1.
func dodge_charge() -> float:
	return 1.0 - _cooldown_left / (dodge_time + dodge_cooldown)


func is_recovering_from_hurt() -> bool:
	return _hurt_left > 0.0


func is_invulnerable() -> bool:
	return is_dodging() or is_recovering_from_hurt() or is_warping() or is_safe or is_rushing()


# --- Spezialfähigkeit ---

## Höchste geladene Stufe, 0 heißt noch keine.
func special_stage() -> int:
	return weapon.special.stage_at(power)


## Wie weit die nächste Stufe geladen ist, von 0 bis 1. Bei voller Leiste 1.
func stage_progress() -> float:
	var steps := weapon.special.power_needed
	var stage := special_stage()
	if stage == steps.size():
		return 1.0
	var before := steps[stage - 1] if stage else 0
	return float(power - before) / (steps[stage] - before)


func gain_power(amount: int) -> void:
	var before := special_stage()
	power = mini(power + amount, weapon.special.max_power())
	if special_stage() > before:
		stage_reached.emit(special_stage())


## Huscht gerade unverwundbar durch Gegner hindurch.
func is_rushing() -> bool:
	return special != null and special.is_rushing()


func is_weapon_away() -> bool:
	return special != null and special.is_weapon_away()


func heal(amount: int) -> void:
	health = mini(health + amount, max_health)


func _run_special(delta: float) -> void:
	if special:
		special.tick(delta)
		if special.is_over():
			_end_special()


func _end_special() -> void:
	if special:
		var ended := special
		special = null
		ended.end()


## Beginnt einen Angriff mit eigenen Daten.
func strike(data: AttackData, direction: Vector2) -> void:
	facing = direction
	attack.start(data, direction)
	attack_started.emit()


## Richtung zum nächsten erreichbaren Gegner, sonst Lauf- oder Blickrichtung.
func aim(reach: float) -> Vector2:
	return AimAssist.pick_direction(global_position, move_input, facing, reachable_targets(), reach)


func reachable_targets() -> Array[Actor]:
	return living_targets().filter(func(target: Actor) -> bool:
		return target.visible and has_clear_line(target.global_position))


## Der Weg für alle Treffer außerhalb des normalen Angriffs.
func deal(target: Actor, data: AttackData, from: Vector2) -> bool:
	if not target.receive_hit(data, from):
		return false
	confirm_hit(target, data)
	return true


## Trifft alles, was auf dem Weg von [param from] nach [param to] höchstens
## [param width] entfernt ist. Wer in [param struck] steht, bleibt verschont.
func sweep(data: AttackData, from: Vector2, to: Vector2, width: float, struck: Array[Actor]) -> void:
	for target in living_targets():
		if target in struck:
			continue
		var nearest := Geometry2D.get_closest_point_to_segment(target.global_position, from, to)
		if nearest.distance_to(target.global_position) <= width + target.radius \
				and not is_wall_between(nearest, target.global_position) \
				and deal(target, data, target.global_position - from.direction_to(to)):
			struck.append(target)


func is_wall_between(from: Vector2, to: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(from, to, Projectile.WALL_MASK)
	return not get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


## Strecke von hier bis zur nächsten Wand, höchstens [param longest].
func free_length(direction: Vector2, longest: float) -> float:
	var ray := PhysicsRayQueryParameters2D.create(
		global_position, global_position + direction * longest, Projectile.WALL_MASK)
	var wall := get_world_2d().direct_space_state.intersect_ray(ray)
	return global_position.distance_to(wall.position) if wall else longest


## Ist bei [param spot] genug Platz zwischen Wänden und Brüstungen? Gegner zählen nicht.
func fits_at(spot: Vector2) -> bool:
	var circle := CircleShape2D.new()
	circle.radius = radius + 1.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, spot)
	query.collision_mask = Projectile.WALL_MASK | LOW_OBSTACLES
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


## Nur der normale Angriff lädt auf, und zwar unabhängig vom Waffenlevel.
func confirm_hit(target: Actor, data: AttackData) -> void:
	super(target, data)
	if data == attack_data:
		gain_power(Special.power_per_hit(weapon.attack))
	elif special and attack.is_running() and data == attack.data:
		special.on_hit(target)


func receive_hit(data: AttackData, from: Vector2) -> bool:
	var before := health
	if not super(data, from):
		return false
	gain_power(before - health)
	return true


## Was eine Spezialfähigkeit verschießt, verschießt sie selbst.
func _launch_projectile() -> void:
	if special == null:
		super()


func _physics_process(delta: float) -> void:
	if is_dead():
		_end_special()
		advance(Vector2.ZERO, delta)
		return
	var was_dodging := is_dodging()
	_dodge_left = maxf(0.0, _dodge_left - delta)
	_sprinting = dodge_held and (_sprinting or was_dodging and not is_dodging())
	_standing_time = 0.0 if move_input or not _sprinting else _standing_time + delta
	if _standing_time > sprint_pause:
		_sprinting = false
	_sprint_time = _sprint_time + delta if _sprinting else 0.0
	if not is_sprinting():
		_cooldown_left = maxf(0.0, _cooldown_left - delta)
	_stun_left = maxf(0.0, _stun_left - delta)
	_hurt_left = maxf(0.0, _hurt_left - delta)
	_run_buffer(delta)
	# Beim Ausweichen durch Gegner hindurch, aber nie durch Wände.
	var passes := is_dodging() or is_rushing()
	set_collision_mask_value(3, not passes)
	set_collision_layer_value(2, not passes)
	if is_warping():
		velocity = Vector2.ZERO
		_run_warp(delta)
		return
	advance(_wanted_velocity(), delta)
	_run_special(delta)
	if is_sprint_risky():
		_bump_into_enemies()
	if is_sprinting() and _runs_into_wall():
		_sprinting = false


func _runs_into_wall() -> bool:
	var limit := sin(deg_to_rad(sprint_wall_angle))
	for i in get_slide_collision_count():
		var bump := get_slide_collision(i)
		if not bump.get_collider() is Actor and -bump.get_normal().dot(move_input.normalized()) >= limit:
			return true
	return false


func _bump_into_enemies() -> void:
	for foe in living_targets():
		var gap := global_position.distance_to(foe.global_position) - radius - foe.radius
		if gap <= TOUCH_MARGIN and receive_hit(_bump, foe.global_position):
			return


func _run_warp(delta: float) -> void:
	_warp_left = maxf(0.0, _warp_left - delta)
	if _warp == Warp.VANISHING:
		global_position = _warp_from.lerp(_warp_center, smoothstep(0.0, 0.5, warp_amount()))
	if _warp_left > 0.0:
		return
	match _warp:
		Warp.VANISHING:
			_warp = Warp.GONE
			vanished.emit()
		Warp.APPEARING:
			_warp = Warp.NONE


func _buffer(action: Action) -> void:
	_buffered = action
	_buffer_left = buffer_time


func _run_buffer(delta: float) -> void:
	if attack_held and _buffered == Action.NONE:
		press_attack()
	if _try_action(_buffered):
		_buffered = Action.NONE
	_buffer_left -= delta
	if _buffer_left <= 0.0:
		_buffered = Action.NONE


func _try_action(action: Action) -> bool:
	if is_dodging() or is_warping() or is_stunned():
		return false
	match action:
		Action.ATTACK:
			if attack.is_running() or special:
				return false
			_sprinting = false
			start_attack(AimAssist.pick_direction(
				global_position, move_input, facing, _aim_targets(), weapon.aim_range))
			return true
		Action.DODGE:
			# Ausweichen bricht Ausholen und Erholung ab, nur nicht den Treffer selbst.
			if _cooldown_left > 0.0 or attack.phase == AttackRunner.Phase.ACTIVE or is_rushing():
				return false
			if not is_weapon_away():
				_end_special()
			attack.cancel()
			_sprinting = false
			_dodge_direction = move_input.normalized() if move_input else facing
			facing = _dodge_direction
			_dodge_left = dodge_time
			_cooldown_left = dodge_time + dodge_cooldown
			knockback = Vector2.ZERO
			dodged.emit()
			return true
		Action.SPECIAL:
			var stage := special_stage()
			if stage == 0 or special or attack.phase == AttackRunner.Phase.ACTIVE:
				return false
			var next := weapon.special.copy_for(self, stage)
			if not next.can_start():
				return false
			# Auch das lange Nachladen der Armbrust hält nicht auf.
			attack.cancel()
			_sprinting = false
			power = 0
			special = next
			special_started.emit(stage)
			special.begin()
			return true
	return false


## Mit Fernwaffen zählt nur, was der Schuss auch erreicht.
func _aim_targets() -> Array[Actor]:
	return reachable_targets() if attack_data.is_ranged() else living_targets()


func _wanted_velocity() -> Vector2:
	if is_dodging():
		return _dodge_direction * dodge_speed
	if is_stunned():
		return Vector2.ZERO
	match attack.phase:
		AttackRunner.Phase.NONE:
			if move_input:
				facing = move_input.normalized()
			# Außerhalb des Rennens ist die Zeit 0 und damit das Tempo normal.
			return move_input * lerpf(speed, sprint_speed, minf(1.0, _sprint_time / sprint_build_up))
		AttackRunner.Phase.RECOVERY:
			return move_input * speed * 0.4
	return attack.direction * attack.data.lunge


func _on_hurt() -> void:
	_hurt_left = hurt_invulnerability
	if is_sprint_risky():
		_stun_left = sprint_stun_time
		stunned.emit()
	_sprinting = false
	# Spezialfähigkeiten hat man sich verdient, sie laufen weiter.
	if special == null:
		attack.cancel()
