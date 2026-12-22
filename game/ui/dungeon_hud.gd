class_name DungeonHud
extends Hud
## Ergänzt die eingesammelten Schlüssel. Die Karte zeichnet DungeonMap.

var dungeon: Dungeon


func _status() -> String:
	var text := "Level %d" % Dungeon.run.layout.level_seed
	var room := dungeon.current
	if room and room.is_fighting and room.plan.waves.size() > 1:
		text += "   Welle %d/%d" % [room.wave, room.plan.waves.size()]
	return text


func _draw() -> void:
	super()
	var x := 24.0 + player.max_health * 14
	for key in Dungeon.run.unused_keys():
		var tint := Door.key_color(key)
		draw_arc(Vector2(x, 16), 3.5, 0, TAU, 12, tint, 2.0)
		draw_line(Vector2(x + 3, 16), Vector2(x + 12, 16), tint, 2.0)
		draw_line(Vector2(x + 11, 16), Vector2(x + 11, 20), tint, 2.0)
		x += 20
