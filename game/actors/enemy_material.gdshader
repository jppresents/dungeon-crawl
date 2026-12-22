shader_type canvas_item;
// Zeigt, aus wie hartem Stein ein Gegner besteht. Die Helligkeit der Sprites wählt eine
// von vier Tonstufen des Materials, Umriss und Moos bleiben wie gezeichnet.

// Lebensstufe: 0 wie gezeichnet, 1 Basalt, 2 Eisen, 3 Obsidian
uniform int tier = 0;

const vec3 LUMA = vec3(0.299, 0.587, 0.114);
// Anteil der eigenen Farbe des Gegners.
const float KEEP = 0.35;
// Glut der Hörner, HOT in tools/make_spike_sprites.py
const vec3 EMBER = vec3(0.784, 0.157, 0.188);
const vec3 GLOW = vec3(1.0, 0.302, 0.302);
const vec3 TIP = vec3(1.0, 0.667, 0.588);
// Hebt die Glut über die Dunkelheit des Levels.
const vec3 SHINE = vec3(1.6, 1.1, 1.25);

vec3 pick(int tone, vec3 a, vec3 b, vec3 c, vec3 d) {
	return tone == 0 ? a : tone == 1 ? b : tone == 2 ? c : d;
}

bool is_near(vec3 a, vec3 b) {
	return distance(a, b) < 0.02;
}

void fragment() {
	vec3 own = COLOR.rgb;
	float l = dot(own, LUMA);
	bool ink = l < 0.12;
	bool moss = own.g > own.r * 1.3 && own.g > own.b * 1.3;
	if (is_near(own, EMBER) || is_near(own, GLOW) || is_near(own, TIP)) {
		COLOR.rgb = own * SHINE;
	} else if (tier > 0 && l <= 1.0 && !ink && !moss) { // Der Trefferblitz ist heller als Weiß.
		int tone = l < 0.285 ? 0 : l < 0.42 ? 1 : l < 0.6 ? 2 : 3;
		vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
		vec3 stone;
		float share = KEEP;
		if (tier == 1) {
			// Glatt und fast schwarz, nur die Oberkante fängt Licht.
			stone = pick(tone, vec3(0.09, 0.11, 0.14), vec3(0.15, 0.18, 0.22),
				vec3(0.23, 0.27, 0.32), vec3(0.50, 0.58, 0.66));
		} else if (tier == 2) {
			stone = pick(tone, vec3(0.22, 0.32, 0.42), vec3(0.42, 0.56, 0.68),
				vec3(0.66, 0.82, 0.93), vec3(1.0, 1.15, 1.25));
			// Blanker Streifen quer über die Fläche, darunter eine dunkle Naht
			float row = mod(px.y, 6.0);
			if (tone == 1 && row < 1.0) {
				stone = vec3(0.72, 0.88, 1.0);
			} else if (tone == 1 && row < 2.0) {
				stone *= 0.7;
			}
			share *= 0.6;
		} else {
			stone = pick(tone, vec3(0.06, 0.05, 0.18), vec3(0.12, 0.10, 0.32),
				vec3(0.22, 0.18, 0.52), vec3(0.55, 0.52, 1.0));
			// Glasige Bruchkanten: schräge Glanzstreifen
			float band = mod(px.x + px.y, 11.0);
			if (band < 1.0) {
				stone = vec3(0.58, 0.54, 1.05);
			} else if (band < 3.0) {
				stone = mix(stone, vec3(0.28, 0.24, 0.62), 0.7);
			}
			share *= 0.4;
		}
		// Nur der Farbton des Gegners kommt dazu, nicht seine Helligkeit.
		COLOR.rgb = stone * mix(vec3(1.0), own / max(l, 0.01), share);
	}
}
