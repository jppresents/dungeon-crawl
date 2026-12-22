// Löst eine Figur Pixel für Pixel auf, oben zuerst. Die Kante glüht.

uniform float gone : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glow : source_color = vec4(1.0);

// Höhe der Figur samt Schwert, in Pixeln um ihren Ursprung.
const float TOP = -26.0;
const float BOTTOM = 10.0;
const float NOISE = 0.15;
const float EDGE = 0.2;

varying vec2 local;

vec4 dissolve(vec4 color, float brightness) {
	vec2 cell = floor(local);
	float noise = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	float height = clamp((cell.y - TOP) / (BOTTOM - TOP), 0.0, 1.0);
	float order = mix(height, noise, NOISE);
	float front = gone * (1.0 + EDGE);
	if (gone > 0.0 && order <= front - EDGE) {
		color.a = 0.0;
	} else if (order < front) {
		color.rgb = glow.rgb * brightness;
	}
	return color;
}
