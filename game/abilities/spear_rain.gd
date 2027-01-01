class_name SpearRain
extends Node2D
## Speerregen: Speere fallen nacheinander auf eine Fläche und treffen, wo sie einschlagen.

const FALL_TIME := 0.28
const HEIGHT := 170.0
## Abstand zwischen zwei Einschlägen.
const EVERY := 0.05
## So lange stecken sie noch im Boden.
const STAY := 0.35
## Abstand vom Griff zur Spitze, siehe weapons() in tools/make_sprites.py.
const TIP := 40.0

var player: Player
var data: AttackData
var sprite: WeaponData
var count := 18
var radius := 56.0

var _age := 0.0
var _landed := 0
var _spots: Array[Vector2] = []


func _ready() -> void:
	for i in count:
		# Goldener Winkel: deckt die Fläche gleichmäßig. Die Reihenfolge springt hin und her.
		var n := (i * 7) % count
		var spot := Vector2.from_angle(n * 2.4) * sqrt((n + 0.5) / count) * radius
		if not player.is_wall_between(global_position, global_position + spot):
			_spots.append(spot)
	light_mask = Glow.OBJECT_LAYER
	z_index = 1
	add_child(Glow.layer(_draw_ground, true))


func _physics_process(delta: float) -> void:
	_age += delta
	while _landed < _spots.size() and _age >= _landing_time(_landed):
		_land(_spots[_landed])
		_landed += 1
	if _age > _landing_time(_spots.size()) + STAY:
		queue_free()


func _process(_delta: float) -> void:
	queue_redraw()
	(get_child(0) as Node2D).queue_redraw()


func _landing_time(index: int) -> float:
	return FALL_TIME + index * EVERY


func _land(spot: Vector2) -> void:
	var at := global_position + spot
	for target in player.living_targets():
		if data.covers(at, Vector2.RIGHT, target.global_position, target.radius) \
				and not player.is_wall_between(at, target.global_position):
			player.deal(target, data, at)
	Effect.dust(get_parent(), position + spot, Vector2.RIGHT, 360.0, data.reach * 0.7)
	if _landed % 3 == 0:
		player.special_sound.emit("plink")


func _draw() -> void:
	for i in _spots.size():
		var left := _landing_time(i) - _age
		if left > FALL_TIME or left < -STAY:
			continue
		var height := maxf(0.0, left / FALL_TIME) * HEIGHT
		var fade := clampf((STAY + left) / 0.15, 0.0, 1.0) if left < 0.0 else 1.0
		PixelArt.draw(self, sprite.frame(PI / 2.0), _spots[i] - Vector2(0, TIP - 6.0 + height),
			Color(1, 1, 1, fade))


func _draw_ground(canvas: Node2D) -> void:
	var fade := clampf((_landing_time(_spots.size()) - _age) / 0.2, 0.0, 1.0)
	var area := ActorView.circle(radius + data.reach * 0.5)
	canvas.draw_colored_polygon(area, Color(Glow.GOLD, 0.12 * fade))
	area.append(area[0])
	canvas.draw_polyline(area, Color(Glow.GOLD, 0.6 * fade), 1.0)
