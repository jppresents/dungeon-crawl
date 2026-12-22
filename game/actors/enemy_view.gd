class_name EnemyView
extends ActorView
## Gemeinsames aller Maschinen: setzen sich beim Erscheinen zusammen, glühen vor
## dem Angriff auf und zerfallen in ihre Teile.

const IDLE_GLOW := 0.35
## Mehr Leben als das erscheinen als Balken statt einzeln.
const MAX_PIPS := 5

## Höhe der Lebensanzeige über dem Boden.
@export var pips_height := 27.0

var _age := 0.0
var _light: PointLight2D


func _ready() -> void:
	super()
	_light = Glow.light(Glow.SMALL, Glow.DANGER, 0.0)
	_light.position = Vector2(0, -6) * size
	_light.texture_scale = size
	add_child(_light)
	scatter = 1.0


## Wie stark die Maschine glüht, von 0 bis 1. Steigt beim Ausholen bis zum Schlag.
func heat() -> float:
	match actor.attack.phase:
		AttackRunner.Phase.WINDUP: return lerpf(IDLE_GLOW, 1.0, actor.attack.progress())
		AttackRunner.Phase.ACTIVE: return 1.0
		AttackRunner.Phase.RECOVERY: return IDLE_GLOW * actor.attack.progress()
	return IDLE_GLOW


func eye_color() -> Color:
	var hot := inverse_lerp(IDLE_GLOW, 1.0, heat())
	return Glow.DANGER.darkened(0.35).lerp(Glow.DANGER, 0.5 + hot) if hot < 0.5 \
		else Glow.DANGER.lerp(Glow.DANGER_BRIGHT, hot * 2.0 - 1.0)


func _animate(delta: float) -> void:
	var enemy := actor as Enemy
	_age += delta
	if enemy.is_dead():
		scatter = 1.0 - enemy.corpse_ratio()
		modulate.a = minf(1.0, enemy.corpse_ratio() * 2.0)
	else:
		scatter = pow(1.0 - minf(1.0, _age / enemy.spawn_delay), 2.0)
	_light.energy = heat() * 1.3 * (1.0 - scatter)


func _draw_under(canvas: Node2D) -> void:
	draw_shadow(canvas, 9)
	match actor.attack.phase:
		AttackRunner.Phase.WINDUP: draw_warning(canvas)
		AttackRunner.Phase.ACTIVE: draw_strike(canvas)


func _draw_over(canvas: Node2D) -> void:
	if actor.is_dead() or scatter > 0.15:
		return
	draw_eyes(canvas)
	var top := roundf((GROUND - pips_height) * size)
	if actor.max_health > MAX_PIPS:
		var bar := Rect2(-12 * size, top, 24 * size, 3)
		canvas.draw_rect(bar.grow(1), Color(0, 0, 0, 0.6))
		bar.size.x = ceilf(bar.size.x * actor.health / actor.max_health)
		canvas.draw_rect(bar, Glow.DANGER)
		return
	for i in actor.max_health:
		var pip := Glow.DANGER if i < actor.health else Color(0, 0, 0, 0.5)
		canvas.draw_rect(Rect2(roundf(i * 5 - actor.max_health * 2.5), top, 4, 2), pip)


## Die volle Fläche zeigt wo, die wachsende Füllung zeigt wann.
func draw_warning(canvas: Node2D) -> void:
	var attack := actor.attack
	var area := sector(attack.data.reach)
	canvas.draw_colored_polygon(area, Color(Glow.DANGER, 0.22))
	canvas.draw_colored_polygon(
		sector(attack.data.reach * maxf(attack.progress(), 0.05)), Color(Glow.DANGER, 0.45))
	area.append(Vector2.ZERO)
	canvas.draw_polyline(area, Color(Glow.DANGER, 0.8), 1.0)


func draw_strike(canvas: Node2D) -> void:
	canvas.draw_colored_polygon(sector(actor.attack.data.reach), Color(Glow.DANGER_BRIGHT, 0.9))


func draw_eyes(_canvas: Node2D) -> void:
	pass
