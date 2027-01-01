class_name BlastBolt
extends Projectile
## Sprengbolzen der Armbrust. Explodiert an Gegnern und Wänden.

var blast: AttackData


func _end(at: Vector2) -> void:
	var player := shooter as Player
	for target in player.living_targets():
		if blast.covers(at, Vector2.RIGHT, target.global_position, target.radius) \
				and not player.is_wall_between(at, target.global_position):
			player.deal(target, blast, at)
	Effect.explosion(get_parent(), at, blast.reach, true, true)
	player.special_sound.emit("enemy_blast")
	queue_free()


func _draw_glow(canvas: Node2D) -> void:
	super(canvas)
	PixelArt.draw_disc(canvas, direction * 7.0, 4, Glow.GOLD)
	PixelArt.draw_disc(canvas, direction * 7.0, 2, Glow.GOLD_BRIGHT)
