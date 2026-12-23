class_name Boss
extends Enemy
## Zwischenboss oder Endboss. Was er kann, steht in seinen Fähigkeiten, er wählt nur
## aus: immer die, die am längsten nicht dran war und gerade passt.

const SCENE := "res://actors/bosses/boss.tscn"
const MINI_HEALTH := 10
const FINAL_HEALTH := 18
const MINI_RADIUS := 11.0
const FINAL_RADIUS := 13.0
## Endbosse sind größer, also reicht auch jeder Angriff weiter.
const FINAL_REACH := 1.2
const TURN_LIMIT := 0.5

var body: BossData
var head: BossData
var is_final := false
var skills: Array[BossSkill] = []
## Die unveränderten Vorlagen der Fähigkeiten, die zwei Hälften erben würden.
var inherited: Array[BossSkill] = []
## Womit er gerade angreift.
var current: BossSkill

## Vorn steht, was am längsten nicht dran war.
var _queue: Array[BossSkill] = []
var _walking_mask := 0
var _forming_left := 0.0
var _turn_speed := INF


## Ein Zwischenboss kämpft mit [param wanted_body] und dessen eigenem Kopf.
static func build(wanted_body: BossData, wanted_head: BossData, wanted_skills: Array[BossSkill],
		final: bool) -> Boss:
	var boss: Boss = (load(SCENE) as PackedScene).instantiate()
	boss.name = "Boss" if final else "Miniboss"
	boss.body = wanted_body
	boss.head = wanted_head
	boss.is_final = final
	boss.speed = wanted_body.speed
	boss.max_health = FINAL_HEALTH if final else MINI_HEALTH
	boss.radius = FINAL_RADIUS if final else MINI_RADIUS
	for skill in wanted_skills:
		boss.skills.append(skill.copy(FINAL_REACH if final else 1.0))
		if skill is SplitSkill:
			boss.max_health = (skill as SplitSkill).whole_health
		else:
			boss.inherited.append(skill)
	return boss


func _ready() -> void:
	super()
	var circle := CircleShape2D.new()
	circle.radius = radius
	($Shape as CollisionShape2D).shape = circle
	_walking_mask = collision_mask
	for one in skills:
		one.data = sharpened(one.data)
		one.cooldown /= pace()
	_queue = skills.duplicate()
	# Der Kopf zeigt, was neu ist. Damit beginnt er auch.
	_queue.reverse()
	var shield := skill(&"shield") as ShieldSkill
	if shield:
		_turn_speed = shield.turn_speed


func skill(id: StringName) -> BossSkill:
	for one in skills:
		if one.id == id:
			return one
	return null


## Greift er gerade mit dieser Fähigkeit an?
func is_using(id: StringName) -> bool:
	return attack.is_running() and current != null and current.id == id


func is_hidden() -> bool:
	if is_dead():
		return false
	return _forming_left > 0.0 or attack.is_running() and current != null and current.hides(self)


func is_charging() -> bool:
	return is_using(&"charge") and attack.phase == AttackRunner.Phase.ACTIVE


func is_facing(target: Actor) -> bool:
	return absf(facing.angle_to(target.global_position - global_position)) <= TURN_LIMIT


## Setzt sich erst zusammen und ist so lange nicht zu treffen.
func form(time: float) -> void:
	spawn_delay = time
	_forming_left = time


## Wartet mit dem ersten Angriff und beginnt mit einem anderen.
func delay(time: float, skipped: int) -> void:
	_cooldown_left = spawn_delay + time
	for i in skipped:
		_queue.append(_queue.pop_front())


## Prallt irgendwo gegen und ist benommen.
func crash(time: float) -> void:
	stun(time)
	_cooldown_left = attack_cooldown


func _physics_process(delta: float) -> void:
	_forming_left = maxf(0.0, _forming_left - delta)
	for one in skills:
		one.wait = maxf(0.0, one.wait - delta)
	var is_gone := not is_dead() and attack.is_running() and current.hides(self)
	collision_mask = current.hidden_mask(_walking_mask) if is_gone else _walking_mask
	collision_layer = 0 if is_gone else 4
	if is_gone:
		knockback = Vector2.ZERO
	super(delta)
	if attack.is_running():
		current.after_move(self)
	if current and not attack.is_running():
		current.wait = current.cooldown
		current = null


func _decide(target: Actor) -> Vector2:
	if _cooldown_left <= 0.0:
		for one in _queue:
			if one.is_usable(self, target):
				_use(one, target)
				return Vector2.ZERO
	return _walk(target)


func _use(wanted: BossSkill, target: Actor) -> void:
	_queue.erase(wanted)
	_queue.append(wanted)
	current = wanted
	attack_data = wanted.data
	start_attack(facing)
	wanted.begin(self, target)


func _walk(target: Actor) -> Vector2:
	if not is_facing(target):
		return Vector2.ZERO
	if body.orbits:
		return circle_around(target, body.keep_distance) * speed
	var distance := global_position.distance_to(target.global_position)
	if distance > maxf(body.keep_distance + 15.0, radius + target.radius + 6.0):
		return steer(facing) * speed
	if distance < body.keep_distance - 15.0:
		return steer(-facing) * speed
	return Vector2.ZERO


func _look_at(target: Actor) -> void:
	var wanted := global_position.direction_to(target.global_position).angle()
	facing = Vector2.from_angle(rotate_toward(facing.angle(), wanted,
		minf(_turn_speed * get_physics_process_delta_time(), PI)))


func _while_attacking(target: Actor) -> void:
	current.while_attacking(self, target)


func _attack_velocity() -> Vector2:
	return current.velocity(self)


func _launch_projectile() -> void:
	current.launch(self)


func _blocks(from: Vector2) -> bool:
	return skills.any(func(one: BossSkill) -> bool: return one.blocks(self, from))


func _on_hurt() -> void:
	super()
	if is_dead():
		for one in skills:
			one.on_death(self)
