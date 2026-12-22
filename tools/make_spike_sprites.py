#!/usr/bin/env python3
"""Zeichnet die Dornen und Hörner der Schadensstufen (braucht Pillow).

Aufruf im Repo, nach den anderen Sprites: python3 tools/make_spike_sprites.py
Jeder Aufsatz gehört zu einem Teil einer Figur und wandert im Spiel mit ihm mit. Alle
liegen in game/assets/spikes.png, wo genau und an welchem Teil, steht in der ebenfalls
erzeugten Tabelle game/actors/spikes.gd.

Stufe 1: kleine Dornen. Stufe 2: Hörner. Stufe 3: große Hörner mit glühenden Spitzen.
"""
from PIL import Image

from make_boss_sprites import SIZES
from make_sprites import INK, OUT, rgb

TABLE = OUT.parent / "actors" / "spikes.gd"
# Schatten, Grundton, Kante. Ab Lebensstufe 1 färbt der Shader sie wie den Gegner.
BONE = ("#626074", "#9696aa", "#d6d8e6")
# Dieselben Farben stehen in enemy_material.gdshader, dort leuchten sie.
HOT = ("#c82830", "#ff4d4d", "#ffaa96")
# Anteil des Horns, der glüht
GLOWING = (0.0, 0.0, 0.5)
# Rand um ein Teil, in den Aufsätze ragen dürfen
MARGIN = 40
SHEET_WIDTH = 256


def spike(base, tip, width):
    """Gerader Dorn. Punkte in Pixeln des Teils, zu dem er gehört."""
    return base, tuple((a + b) / 2 for a, b in zip(base, tip)), tip, width


def horn(base, bend, tip, width):
    return base, bend, tip, width


def pair(width, *shapes):
    """Jede Form links und gespiegelt rechts an einem Teil dieser Breite."""
    flip = lambda point: (width - 1 - point[0], point[1])
    return [side for base, bend, tip, thick in shapes
            for side in ((base, bend, tip, thick), (flip(base), flip(bend), flip(tip), thick))]


def flipped(width, stages):
    flip = lambda point: (width - 1 - point[0], point[1])
    return [tuple([(flip(a), flip(b), flip(c), d) for a, b, c, d in layer] for layer in stage)
            for stage in stages]


# Je Teil drei Stufen, jede mit den Formen hinter und vor dem Teil.
SHOULDERS = [
    (pair(20, spike((3, 3), (0, -4), 5)), []),
    (pair(20, horn((3, 3), (-3, 0), (-3, -8), 6)), []),
    (pair(20, horn((4, 3), (-4, 0), (-3, -10), 7)), [])]
KNUCKLES = [
    ([], pair(9, spike((2, 6), (1, 10), 3))),
    ([], pair(9, spike((2, 6), (0, 12), 4))),
    ([], pair(9, spike((2, 6), (-1, 13), 5)))]
SHIELD = [
    (pair(19, spike((2, 4), (-3, -2), 5)), []),
    (pair(19, spike((2, 4), (-5, -4), 6), spike((2, 13), (-5, 15), 5)), []),
    (pair(19, spike((2, 4), (-6, -5), 7), spike((2, 13), (-6, 16), 6)), [])]
SHIELD_SIDE = [
    ([spike((3.5, 3), (3.5, -4), 4)], []),
    ([spike((3.5, 3), (3.5, -7), 5), spike((3, 18), (3, 26), 4)], []),
    ([spike((3.5, 3), (3.5, -9), 6), spike((3, 18), (3, 28), 5)], [])]
RAM = [
    ([], pair(27, horn((3, 9), (-2, 12), (2, 17), 4))),
    (pair(27, spike((4, 4), (-3, -4), 6)), pair(27, horn((3, 9), (-4, 14), (3, 20), 5))),
    (pair(27, horn((4, 4), (-5, 2), (-5, -7), 7)), pair(27, horn((3, 9), (-6, 15), (3, 22), 6)))]
DOME = [
    ([spike((9.5, 3), (9.5, -6), 6)], []),
    ([spike((9.5, 3), (9.5, -9), 7)] + pair(20, spike((4, 4), (-3, -5), 5)), []),
    ([spike((9.5, 3), (9.5, -10), 7)] + pair(20, horn((4, 4), (-4, 1), (-4, -8), 6)), [])]
LENS = [
    ([], pair(9, horn((0, 5), (-2, 8), (0, 11), 3))),
    ([], pair(9, horn((0, 4), (-4, 9), (0, 14), 4))),
    ([], pair(9, horn((0, 4), (-6, 10), (1, 16), 5)))]
BLADE = [
    (pair(7, spike((2, 6), (-2, 3), 3)), []),
    (pair(7, spike((2, 6), (-4, 1), 4)), []),
    (pair(7, spike((2, 6), (-5, 0), 5)), [])]
STONE = [
    ([spike((3, 2), (3, -3), 3)], []),
    ([spike((3, 2), (3, -5), 4), spike((3, 4), (3, 11), 4)], []),
    ([spike((3, 2), (3, -7), 5), spike((3, 4), (3, 13), 5)], [])]
CLAW_RIGHT = [
    ([], [spike((6, 4), (12, 3), 3)]),
    ([], [spike((5, 2), (13, -2), 4), spike((6, 5), (13, 6), 4)]),
    ([], [horn((5, 2), (13, 0), (14, -7), 5), horn((6, 5), (14, 6), (17, 1), 5)])]
MASK = [
    (pair(15, spike((2, 3), (-1, -4), 4)), []),
    (pair(15, horn((2, 4), (-4, 2), (-4, -6), 5)), []),
    (pair(15, horn((2, 4), (-6, 3), (-5, -9), 6)), [])]
ROBE = [
    (pair(21, spike((4, 6), (-1, 2), 4)), []),
    (pair(21, horn((4, 6), (-3, 5), (-4, -2), 5)), []),
    (pair(21, horn((4, 6), (-5, 6), (-6, -5), 6)), [])]
FOOT_SIDES = [
    (pair(14, spike((2, 13), (-4, 14), 4)), []),
    (pair(14, spike((2, 13), (-6, 14), 5)), []),
    (pair(14, spike((2, 13), (-6, 14), 5)), [])]
SLAB = [
    (pair(31, spike((5, 3), (2, -4), 5)), []),
    (pair(31, horn((5, 3), (-2, 0), (-1, -8), 7)), []),
    (pair(31, horn((6, 3), (-4, 0), (-2, -12), 8)), [])]
BALL = [  # Seemine
    (pair(19, spike((3, 5), (-2, 1), 4)), []),
    (pair(19, spike((3, 5), (-4, 0), 5), spike((2, 12), (-5, 14), 5)), []),
    (pair(19, spike((3, 5), (-6, -2), 6), spike((2, 12), (-7, 14), 5)) + [spike((9, 3), (9, -7), 6)], [])]
POT = [
    (pair(23, spike((3, 4), (-2, -1), 5)), []),
    (pair(23, horn((3, 5), (-4, 4), (-4, -5), 6)), []),
    (pair(23, horn((3, 6), (-6, 5), (-5, -8), 7)), [])]
SPLIT_LEFT = [
    ([spike((4, 4), (-1, -2), 5)], []),
    ([spike((4, 4), (-2, -4), 6), spike((2, 12), (-6, 11), 5)], []),
    ([horn((4, 4), (-4, 2), (-2, -9), 7), spike((2, 12), (-8, 10), 6)], [])]
WING_RIGHT = [
    ([spike((5, 3), (4, -4), 4)], []),
    ([spike((5, 3), (5, -7), 5), spike((13, 10), (19, 6), 4)], []),
    ([spike((5, 3), (6, -9), 6), spike((13, 10), (21, 4), 5)], [])]

# Köpfe gelten für front und back. Von hinten liegt alles hinter dem Kopf.
PARTS = {
    "guardian_body": SHOULDERS,
    "guardian_fist": KNUCKLES,
    "turret_body": [
        (pair(17, spike((3, 4), (-1, -3), 5)), []),
        (pair(17, horn((3, 5), (-4, 2), (-3, -7), 6)), []),
        (pair(17, horn((3, 5), (-5, 2), (-3, -9), 7)), [])],
    "turret_lens": LENS,
    "charger_head": RAM,
    "jumper_head": DOME,
    "jumper_foot": [
        (pair(16, spike((2, 4), (-3, 4), 3)), []),
        (pair(16, spike((2, 3), (-5, 4), 4)), []),
        (pair(16, spike((2, 3), (-6, 3), 5)), [])],
    "burrower_body": [
        (pair(17, spike((3, 14), (-2, 9), 4)), []),
        (pair(17, horn((3, 14), (-4, 12), (-4, 4), 5)), []),
        (pair(17, horn((3, 14), (-6, 12), (-5, 1), 6)), [])],
    "burrower_claw_right": CLAW_RIGHT,
    "burrower_claw_left": flipped(9, CLAW_RIGHT),
    "orbiter_mask": MASK,
    "orbiter_blade": BLADE,
    "mortar_body": POT,
    "beamer_body": [
        (pair(17, spike((4, 6), (0, 0), 4)), []),
        (pair(17, horn((3, 9), (-4, 7), (-3, -2), 5)), []),
        (pair(17, horn((3, 9), (-6, 7), (-4, -5), 6)), [])],
    "stomper_body": SLAB,
    "stomper_leg": FOOT_SIDES,
    "stomper_head": [([], []), ([], []), (pair(12, horn((2, 2), (-1, -2), (1, -6), 4)), [])],
    "bearer_head": [
        ([], []),
        (pair(12, horn((2, 3), (-3, 1), (-3, -5), 4)), []),
        (pair(12, horn((2, 3), (-5, 1), (-4, -8), 5)), [])],
    "bearer_fist": KNUCKLES,
    "bearer_shield_front": SHIELD,
    "bearer_shield_back": SHIELD,
    "bearer_shield_side": SHIELD_SIDE,
    "sleeper_head": [
        (pair(13, spike((1, 2), (-1, -4), 3)), []),
        (pair(13, horn((1, 3), (-4, 1), (-3, -6), 4)), []),
        (pair(13, horn((1, 3), (-6, 1), (-4, -9), 5)), [])],
    "sleeper_wing_right": WING_RIGHT,
    "sleeper_wing_left": flipped(15, WING_RIGHT),
    "splitter_left": SPLIT_LEFT,
    "splitter_right": flipped(12, SPLIT_LEFT),
    "mite_body": [
        ([spike((2, 6), (-2, 2), 3)], []),
        ([spike((2, 6), (-4, 1), 4), spike((8, 6), (12, 2), 3)], []),
        ([spike((2, 6), (-5, -1), 5), spike((8, 6), (14, 0), 4)], [])],
    "summoner_hood": [
        (pair(15, spike((4, 3), (1, -3), 4)), []),
        (pair(15, horn((3, 4), (-3, 2), (-2, -6), 5)), []),
        (pair(15, horn((3, 4), (-5, 3), (-4, -9), 6)), [])],
    "summoner_stone": STONE,
    "bomber_body": BALL,
}

# Maße einer normalen Figur, sie wachsen mit der Bossgröße.
BOSS_PARTS = {
    "colossus_body": ((20, 14), SHOULDERS),
    "colossus_fist": ((9, 9), KNUCKLES),
    "colossus_head": ((14, 17), [
        (pair(14, spike((2, 9), (-2, 5), 4)), []),
        (pair(14, horn((2, 10), (-4, 8), (-3, 0), 5)), []),
        (pair(14, horn((2, 10), (-6, 8), (-4, -3), 6)), [])]),
    "thunder_body": ((28, 13), [
        (pair(28, spike((3, 4), (-1, -2), 5)), []),
        (pair(28, spike((3, 4), (-3, -4), 6)), []),
        (pair(28, horn((3, 4), (-5, 2), (-4, -7), 7)), [])]),
    "thunder_foot": ((12, 12), [
        (pair(12, spike((2, 9), (-3, 10), 3)), []),
        (pair(12, spike((2, 9), (-5, 10), 4)), []),
        (pair(12, spike((2, 9), (-5, 10), 4)), [])]),
    "thunder_head": ((27, 15), RAM),
    "leaper_body": ((20, 14), SHOULDERS),
    "leaper_fist": ((9, 9), KNUCKLES),
    "leaper_head": ((20, 13), DOME),
    "leaper_shield_front": ((19, 22), SHIELD),
    "leaper_shield_back": ((19, 22), SHIELD),
    "leaper_shield_side": ((8, 22), SHIELD_SIDE),
    "priest_body": ((21, 18), ROBE),
    "priest_stone": ((7, 7), STONE),
    "priest_blade": ((7, 13), BLADE),
    "priest_head": ((15, 17), MASK),
    "bombard_body": ((23, 20), POT),
    "bombard_head": ((15, 15), [
        (pair(15, spike((3, 4), (-1, -2), 4)), []),
        (pair(15, horn((2, 5), (-4, 3), (-3, -5), 5)), []),
        (pair(15, horn((2, 5), (-5, 3), (-4, -7), 6)), [])]),
    "bombard_lens": ((9, 9), LENS),
    "drill_body": ((19, 19), BALL[:2] + [
        (pair(19, spike((3, 5), (-6, -2), 6), spike((2, 12), (-7, 14), 5)), [])]),
    "drill_claw_right": ((9, 9), CLAW_RIGHT),
    "drill_claw_left": ((9, 9), flipped(9, CLAW_RIGHT)),
    "drill_head": ((15, 17), [
        (pair(15, spike((3, 11), (-2, 7), 4)), []),
        (pair(15, horn((3, 11), (-4, 10), (-4, 2), 5)), []),
        (pair(15, horn((3, 11), (-6, 10), (-5, -1), 6)), [])]),
    "geode_head": ((19, 15), [
        (pair(19, spike((3, 3), (0, -4), 4)), []),
        (pair(19, horn((3, 4), (-4, 2), (-3, -6), 5)), []),
        (pair(19, horn((3, 4), (-6, 2), (-4, -9), 6)), [])]),
}


def trace(shape):
    """Alle Pixel eines Horns mit ihrem Weg von der Wurzel (0) zur Spitze (1)."""
    base, bend, tip, width = shape
    pixels = {}
    steps = 80
    for i in range(steps + 1):
        t = i / steps
        x, y = ((1 - t) ** 2 * a + 2 * t * (1 - t) * b + t * t * c for a, b, c in zip(base, bend, tip))
        radius = max(0.5, width / 2 * (1 - t) ** 0.8)
        for py in range(int(y - radius) - 2, int(y + radius) + 3):
            for px in range(int(x - radius) - 2, int(x + radius) + 3):
                if (px - x) ** 2 + (py - y) ** 2 <= radius * radius + 0.05:
                    pixels[px, py] = max(t, pixels.get((px, py), 0.0))
    return pixels


def draw(image, shape, glowing):
    pixels = trace(shape)
    put = lambda x, y, color: image.putpixel((x + MARGIN, y + MARGIN), rgb(color) + (255,))
    for x, y in pixels:
        for beside in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if beside not in pixels:
                put(*beside, INK)
    for (x, y), t in pixels.items():
        lit = (x - 1, y) not in pixels or (x, y - 1) not in pixels
        dark = (x + 1, y) not in pixels or (x, y + 1) not in pixels
        if t > 1 - glowing:
            put(x, y, HOT[2] if t > 1 - glowing * 0.45 else HOT[1] if lit else HOT[0])
        else:
            put(x, y, BONE[2] if lit and not dark else BONE[0] if dark and not lit else BONE[1])


def scaled(stages, small, large, factor):
    grow = lambda point: tuple(value * (b - 1) / (a - 1) for value, a, b in zip(point, small, large))
    return [tuple([(grow(a), grow(b), grow(c), width * factor) for a, b, c, width in layer] for layer in stage)
            for stage in stages]


def sprites():
    """Name jedes Sprites mit Aufsätzen, seine Größe und die Stufen."""
    size_of = lambda name: Image.open(OUT / f"{name}.png").size

    def views(name):
        if (OUT / f"{name}.png").exists():
            return [name]
        return [f"{name}_front", f"{name}_back"]
    for part, stages in PARTS.items():
        for name in views(part):
            yield name, size_of(name), stages
    for prefix, factor in SIZES.items():
        for part, (small, stages) in BOSS_PARTS.items():
            for name in views(f"{prefix}_{part}"):
                yield name, size_of(name), scaled(stages, small, size_of(name), factor)


def main():
    pictures = []  # Bild, Eintrag in der Tabelle
    table = {}
    for name, (width, height), stages in sprites():
        table[name] = []
        for stage, (behind, before) in enumerate(stages):
            if name.endswith("_back") and "shield" not in name:
                behind, before = behind + before, []
            layers = []
            for shapes in (behind, before):
                image = Image.new("RGBA", (width + 2 * MARGIN, height + 2 * MARGIN))
                for shape in shapes:
                    draw(image, shape, GLOWING[stage])
                box = image.getbbox()
                entry = {"at": (0, 0), "region": (0, 0, 0, 0)}
                if box:
                    entry["at"] = (box[0] - MARGIN, box[1] - MARGIN)
                    pictures.append((image.crop(box), entry))
                layers.append(entry)
            table[name].append(layers)

    # Hohe zuerst, in Reihen. Gleiche Bilder teilen sich einen Platz.
    places = {}
    x = y = row = 0
    sheet = Image.new("RGBA", (SHEET_WIDTH, 4096))
    for image, entry in sorted(pictures, key=lambda one: -one[0].height):
        key = image.size, image.tobytes()
        if key not in places:
            if x + image.width > SHEET_WIDTH:
                x, y, row = 0, y + row + 1, 0
            places[key] = (x, y, *image.size)
            sheet.paste(image, (x, y))
            x += image.width + 1
            row = max(row, image.height)
        entry["region"] = places[key]
    sheet.crop((0, 0, SHEET_WIDTH, y + row)).save(OUT / "spikes.png", optimize=True)

    lines = ["class_name Spikes",
             "## Erzeugt von tools/make_spike_sprites.py, nicht von Hand ändern.",
             "## Welche Dornen und Hörner je Schadensstufe an welchem Sprite sitzen.",
             "",
             'const SHEET := preload("res://assets/spikes.png")',
             "## Name des Sprites: je Stufe erst die Ebene dahinter, dann die davor. Eine Ebene ist",
             "## der Ausschnitt aus SHEET und sein Ort, von der linken oberen Ecke des Sprites aus.",
             "const PARTS: Dictionary[StringName, Array] = {"]
    for name, stages in sorted(table.items()):
        lines.append(f'\t&"{name}": [')
        for layers in stages:
            cells = ", ".join("[Rect2(%d, %d, %d, %d), Vector2(%d, %d)]" % (*one["region"], *one["at"])
                              for one in layers)
            lines.append(f"\t\t[{cells}],")
        lines.append("\t],")
    lines.append("}")
    TABLE.write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
