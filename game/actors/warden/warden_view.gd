extends EnemyView
## Wächterstein: schwebender Menhir. Türkise Bänder zeigen, wen er schützt.

const BODY := preload("res://assets/warden_body.png")
const SHARD := preload("res://assets/warden_shard.png")

const SHARDS := 4
const BAND_STEPS := 14


func _draw_parts() -> void:
	for i in SHARDS:
		if _shard(i).y < _body().y:
			draw_part(SHARD, _shard(i))
	draw_part(BODY, _body())
	for i in SHARDS:
		if _shard(i).y >= _body().y:
			draw_part(SHARD, _shard(i))


func _body() -> Vector2:
	return Vector2(0, roundf(-13 + sin(_age * 2.5) * 2.0))


func _shard(index: int) -> Vector2:
	var angle := _age * 2.0 + index * TAU / SHARDS
	return (_body() + Vector2(cos(angle) * 13.0, sin(angle) * 5.0)).round()


func _draw_under(canvas: Node2D) -> void:
	super(canvas)
	for ally in (actor as Warden).links:
		if is_instance_valid(ally):
			_draw_band(canvas, ally.global_position - actor.global_position)


func _draw_band(canvas: Node2D, to: Vector2) -> void:
	for strand: float in [-1.0, 1.0]:
		var points := PackedVector2Array()
		for i in BAND_STEPS + 1:
			var share := i / float(BAND_STEPS)
			points.append(to * share + to.normalized().orthogonal() * strand
				* sin(share * 12.0 - _age * 8.0) * 4.0 * sin(share * PI))
		canvas.draw_polyline(points, Color(Glow.RUNE, 0.75), 2.0 if strand > 0 else 1.0)


## Schützt statt anzugreifen, deshalb leuchtet das Auge türkis.
func draw_eyes(canvas: Node2D) -> void:
	var is_busy := not (actor as Warden).links.is_empty()
	PixelArt.draw_disc(canvas, _body() + Vector2(0, -1), 3.0 if is_busy else 2.0,
		Glow.RUNE if is_busy else Glow.RUNE.darkened(0.4))
