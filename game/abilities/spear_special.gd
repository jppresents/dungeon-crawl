class_name SpearSpecial
extends Special
## Stufe 1, Sturmlauf: rennt mit dem Speer voran und schiebt Gegner mit. An der Wand gibt
## es Extraschaden. Stufe 2, Speerregen: Speere fallen auf eine Fläche voraus.

@export var charge: AttackData
## Für alle Mitgeschobenen, sobald es nicht weitergeht.
@export var wall_hit: AttackData
## So lange sind Mitgeschobene danach noch benommen.
@export var daze := 0.4
@export var throwing: AttackData
## Ein fallender Speer, die Reichweite ist sein Umkreis.
@export var spear: AttackData
@export var spears := 18
@export var rain_radius := 56.0
## So weit kann die Mitte der Fläche weg sein.
@export var rain_range := 150.0
## Ohne Gegner liegt sie so weit voraus.
@export var rain_distance := 90.0

var _carried: Array[Enemy] = []
var _thrown := false


func begin() -> void:
	if stage == 1:
		player.strike(player.scaled(charge), player.aim(rain_range))
	else:
		player.strike(throwing, player.aim(rain_range))


func tick(delta: float) -> void:
	if stage == 2:
		if _is_striking() and not _thrown:
			_thrown = true
			_let_it_rain()
	elif is_rushing() and _push(delta):
		_crash()


func is_rushing() -> bool:
	return stage == 1 and player.attack.is_running() \
		and player.attack.phase != AttackRunner.Phase.RECOVERY


func on_hit(target: Actor) -> void:
	if target.is_dead():
		return
	if target is Boss:
		# Zu schwer zum Schieben.
		player.attack.finish()
	elif target is Enemy and not target is TrainingDummy:
		_carried.append(target)
		(target as Enemy).stun(charge.active + daze)


## Gibt zurück, ob etwas im Weg steht.
func _push(delta: float) -> bool:
	var ahead := player.attack.direction
	var blocked := false
	for foe in _alive():
		var bump := foe.move_and_collide(ahead * player.attack.data.lunge * delta)
		if bump and not bump.get_collider() is Actor:
			if -bump.get_normal().dot(ahead) > 0.5:
				blocked = true
			else:
				foe.move_and_collide(bump.get_remainder().slide(bump.get_normal()))
	for i in player.get_slide_collision_count():
		var bump := player.get_slide_collision(i)
		if not bump.get_collider() is Actor and -bump.get_normal().dot(ahead) > 0.5:
			blocked = true
	return blocked


func _crash() -> void:
	var foes := _alive()
	var data := player.scaled(wall_hit)
	for foe in foes:
		player.deal(foe, data, player.global_position)
	if foes:
		player.special_sound.emit("crash")
	Effect.dust(player.get_parent(), player.position, player.attack.direction, 90.0, 24.0)
	player.attack.finish()


## Besiegte können schon aus dem Raum sein.
func _alive() -> Array[Enemy]:
	var result: Array[Enemy] = []
	for i in _carried.size():
		if is_instance_valid(_carried[i]) and not _carried[i].is_dead():
			result.append(_carried[i])
	return result


func _let_it_rain() -> void:
	var ahead := player.attack.direction
	var distance := rain_distance
	for target in player.reachable_targets():
		var offset := target.global_position - player.global_position
		if offset.length() <= rain_range and absf(ahead.angle_to(offset)) < 0.05:
			distance = offset.length()
			break
	var rain := SpearRain.new()
	rain.player = player
	rain.data = player.scaled(spear)
	rain.sprite = player.weapon
	rain.count = spears
	rain.radius = rain_radius
	rain.position = player.position + ahead * player.free_length(ahead, distance)
	player.add_sibling(rain)
