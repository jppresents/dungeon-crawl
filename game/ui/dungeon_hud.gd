class_name DungeonHud
extends Hud
## Ergänzt die eingesammelten Schlüssel. Die Karte zeichnet DungeonMap.

var dungeon: Dungeon


func _status() -> String:
	var text := "Tier %d   Level %d" % [Dungeon.run.layout.tier, Dungeon.run.layout.level_seed]
	var room := dungeon.current
	if room and room.is_fighting and room.plan.waves.size() > 1:
		text += "   Welle %d/%d" % [room.wave, room.plan.waves.size()]
	return text


func _draw() -> void:
	super()
	var x := health_bar(player.max_health).end.x + 19
	for key in Dungeon.run.unused_keys():
		draw_set_transform(Vector2(x, 17))
		Pickup.draw_key(self, key)
		x += 25
	draw_set_transform(Vector2.ZERO)
