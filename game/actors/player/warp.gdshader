shader_type canvas_item;
// Teile im Licht der Szene. Das Licht des Golems hellt die Kante auf.

#include "res://actors/player/warp.gdshaderinc"

void vertex() {
	local = VERTEX;
}

void fragment() {
	COLOR = dissolve(COLOR, 0.75);
}
