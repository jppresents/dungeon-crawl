shader_type canvas_item;
render_mode unshaded;
// Leuchtende Teile, unabhängig vom Licht.

#include "res://actors/player/warp.gdshaderinc"

void vertex() {
	local = VERTEX;
}

void fragment() {
	COLOR = dissolve(COLOR, 1.0);
}
