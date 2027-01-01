#!/usr/bin/env python3
"""Zeichnet das Tileset der Oberwelt und zwei Vorschaubilder (braucht Pillow).

Aufruf im Repo: python3 tools/make_overworld.py <Zielordner>
Entwurf, noch nicht im Spiel. Raster 16x16, hohe Dinge ragen nach oben darüber hinaus.
- overworld_grass: 8 Böden, frei mischbar
- overworld_path: Spalten = Eckenmaske (1 oben links, 2 oben rechts, 4 unten links,
  8 unten rechts), Zeilen = frei mischbare Varianten, Gras scheint am Rand durch
- overworld_fence: Spalten = Nachbarn (1 oben, 2 rechts, 4 unten, 8 links), dann kaputt, Tor
- overworld_tuft: drei Büschel, getroffen, Stoppeln, Halme
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from make_sprites import INK, OUT as ASSETS, canvas, rgb

T = 16
# Je Material: Schatten, Grundton, Licht, Kante
GRASS = ("#447a48", "#528b4c", "#639c52", "#7db35c")
TUFT = ("#2c5f45", "#3f8648", "#7cb84c", "#c6e06a")
LEAF = ("#234a41", "#2f6747", "#468a4b", "#74b154")
PINE = ("#1d3f42", "#28584c", "#387657", "#5d9c63")
STONE = ("#7d7877", "#979391", "#a7a29d", "#bdb7ad")
EARTH = ("#6b5a47", "#7f694e", "#937a58")
WOOD = ("#5a3a30", "#85583c", "#ad7c4d", "#d3a566")
TUFT_INK = "#1b3b36"
SHADE = (20, 32, 40, 80)
PETALS = ("#f4efe0", "#ffd25e", "#b9a4ea")
BUSH_HEIGHT = 20


def blank(w, h):
    return Image.new("RGBA", (w, h))


def outlined(image, color=INK):
    """Dunkler Umriss um alles Deckende, wie bei den Figuren."""
    w, h = image.size
    source, result = image.load(), image.copy()
    target = result.load()
    for y in range(h):
        for x in range(w):
            if source[x, y][3] == 0 and any(
                    0 <= x + a < w and 0 <= y + b < h and source[x + a, y + b][3] == 255
                    for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                target[x, y] = rgb(color) + (255,)
    return result


def shadowed(image, box):
    """Weicher Bodenschatten unter einem Sprite."""
    under, draw = canvas(*image.size)
    draw.ellipse(box, fill=SHADE)
    return Image.alpha_composite(under, image)


# --- Boden -----------------------------------------------------------------

def grass():
    """Ruhige Fläche mit wenigen Halmen. Nichts berührt den Rand, also passt alles zu allem."""
    sheet = blank(T * 8, T)
    for index in range(8):
        rng = random.Random(40 + index)
        tile = Image.new("RGBA", (T, T), GRASS[1])
        draw = ImageDraw.Draw(tile)
        for _ in range((0, 1, 2, 3, 4, 2, 2, 2)[index]):
            x, y = rng.randint(2, 11), rng.randint(3, 12)
            draw.point([(x, y - 1), (x + 1, y), (x + 3, y - 1)], GRASS[2])
            draw.point([(x + 2, y), (x + 1, y + 1)], GRASS[0])
        for _ in range(3):
            draw.point((rng.randint(1, 14), rng.randint(1, 14)), rng.choice((GRASS[0], GRASS[2])))
        if 5 <= index < 7:
            for _ in range(3):
                x, y = rng.randint(2, 12), rng.randint(2, 11)
                petal = PETALS[0 if index == 5 else 2]
                draw.point([(x, y - 1), (x - 1, y), (x + 1, y), (x, y + 1)], petal)
                draw.point((x, y), PETALS[1])
                draw.point((x, y + 2), GRASS[0])
        if index == 7:
            for x, y in ((3, 4), (10, 9)):
                draw.rectangle((x, y, x + 2, y + 1), fill=STONE[1])
                draw.line((x, y, x + 1, y), fill=STONE[3])
                draw.line((x, y + 2, x + 2, y + 2), fill=GRASS[0])
        sheet.paste(tile, (index * T, 0))
    return sheet


def cobbles(variant):
    """Pflaster als 16x16. Steine am Rand sind in jeder Variante gleich, deshalb
    lassen sich alle Varianten nahtlos mischen."""
    rng = random.Random(900 + variant)
    border = [(3.2, 0.4), (10.6, -0.6), (0.6, 6.2), (-0.7, 11.8)]
    inner = [[(6.0, 6.0), (12.0, 6.0), (6.2, 11.4), (11.6, 11.0)],
             [(7.5, 5.5), (12.0, 7.5), (8.0, 11.0)],
             [(5.8, 7.5), (11.2, 5.2), (11.0, 11.0)],
             [(5.6, 5.6), (11.4, 8.2), (6.0, 11.2)]][variant]
    inner = [(x + rng.uniform(-.5, .5), y + rng.uniform(-.5, .5)) for x, y in inner]
    seeds = [(x + a * T, y + b * T, i) for i, (x, y) in enumerate(border)
             for a in (-1, 0, 1) for b in (-1, 0, 1)]
    seeds += [(x, y, 10 + i) for i, (x, y) in enumerate(inner)]
    bare = {1: 12, 3: 11}.get(variant)  # hier fehlt ein Stein

    def owner(x, y):
        x, y = x % T, y % T
        return min(seeds, key=lambda s: (s[0] - x) ** 2 + ((s[1] - y) * 1.15) ** 2)

    def stone(x, y):
        me = owner(x, y)
        gap = any(owner(x + a, y + b)[2] != me[2] for a, b in ((1, 0), (0, 1)))
        return None if gap or me[2] == bare else me[2]

    image = blank(T, T)
    for y in range(T):
        for x in range(T):
            me = stone(x, y)
            if me is None:
                color = EARTH[1] if owner(x, y)[2] == bare else EARTH[0]
                if owner(x, y)[2] == bare and rng.random() < .2:
                    color = EARTH[2]
            elif stone(x, y - 1) != me:
                color = STONE[3] if me % 3 else STONE[2]
            elif stone(x, y + 1) != me:
                color = STONE[0]
            else:
                color = STONE[2] if (me * 7) % 3 == 0 else STONE[1]
            image.putpixel((x, y), rgb(color) + (255,))
    return image


def path():
    sheet = blank(T * 16, T * 4)
    rng = random.Random(5)
    # Periodisches Rauschen hält den Wegrand über Kachelgrenzen hinweg geschlossen
    noise = [[rng.uniform(-.09, .09) for _ in range(T)] for _ in range(T)]
    smooth = lambda x, y: sum(noise[(y + b) % T][(x + a) % T] for a in (0, 1) for b in (0, 1)) / 2
    for variant in range(4):
        stones = cobbles(variant)
        for mask in range(1, 16):
            corner = [(mask >> i) & 1 for i in range(4)]

            def depth(x, y):
                # Auf Kachelgrenzen sehen beide Nachbarn denselben Wert
                u, v = (x + .5) / T, (y + .5) / T
                top = corner[0] * (1 - u) + corner[1] * u
                low = corner[2] * (1 - u) + corner[3] * u
                return top * (1 - v) + low * v + (0 if mask == 15 else smooth(x, y))

            for y in range(T):
                for x in range(T):
                    d = depth(x, y)
                    if d > .56:
                        pixel = stones.getpixel((x, y))
                    elif d > .47:
                        pixel = rgb(EARTH[1] if (x * 3 + y * 5) % 7 else EARTH[2]) + (255,)
                    elif d > .40:
                        pixel = rgb(GRASS[0]) + (255,)
                    else:
                        continue
                    sheet.putpixel((mask * T + x, variant * T + y), pixel)
    return sheet


# --- Büschel ---------------------------------------------------------------

def blade(draw, x, bottom, height, lean, colors, wide=2):
    """Ein Halm, der sich nach oben verjüngt und mit der Spitze neigt."""
    for step in range(height):
        t = step / max(1, height - 1)
        at = round(x + lean * t * t)
        color = colors[1] if t < .35 else colors[2] if t < .78 else colors[3]
        draw.point((at, bottom - step), color)
        if wide > 1 and t < .65:
            draw.point((at + 1, bottom - step), colors[0] if t < .35 else colors[1])


def tuft():
    """Höher, heller und mit Umriss: So hebt sich Zerhaubares vom Boden ab."""
    cells = []
    fans = (((3, 9, -3), (11, 9, 3), (5, 12, -2), (9, 13, 2), (7, 15, 0), (4, 6, -3), (10, 6, 3)),
            ((3, 8, -2), (11, 10, 3), (5, 14, -2), (9, 11, 2), (7, 12, 1), (4, 6, -3), (10, 7, 4)),
            ((3, 10, -3), (11, 8, 2), (5, 11, -1), (9, 14, 2), (7, 13, -1), (4, 7, -3), (10, 6, 3)))
    for fan in fans:
        image, draw = canvas(T, 20)
        for x, height, lean in fan:
            blade(draw, x, 17, height, lean, TUFT)
        cells.append(shadowed(outlined(image, TUFT_INK), (1, 14, 14, 19)))
    image, draw = canvas(T, 20)  # getroffen: alles biegt sich weg
    for x, height, lean in ((3, 7, 3), (11, 6, 3), (5, 9, 5), (8, 10, 5), (7, 8, 6)):
        blade(draw, x, 17, height, lean, TUFT)
    cells.append(shadowed(outlined(image, TUFT_INK), (1, 14, 14, 19)))
    image, draw = canvas(T, 20)  # Stoppeln: flach, ohne Umriss
    for x, height in ((3, 2), (5, 3), (7, 2), (9, 3), (11, 2)):
        draw.line((x, 17, x, 18 - height), fill=TUFT[0])
        draw.point((x, 17 - height), TUFT[3])
    draw.line((4, 18, 11, 18), fill=GRASS[0])
    cells.append(image)
    image, draw = canvas(T, 20)  # Halme, die beim Zerhauen fliegen
    for x, y, a, b in ((2, 5, 2, -2), (9, 3, 3, 1), (5, 10, 3, -1), (12, 9, 1, 3), (3, 14, 2, 1)):
        draw.line((x, y, x + a, y + b), fill=TUFT[2])
        draw.point((x + a, y + b), TUFT[3])
    cells.append(image)
    return row(cells)


def row(cells):
    sheet = blank(sum(c.width for c in cells), max(c.height for c in cells))
    x = 0
    for cell in cells:
        sheet.paste(cell, (x, sheet.height - cell.height))
        x += cell.width
    return sheet


# --- Zäune -----------------------------------------------------------------

def post(draw, x=6, top=5, bottom=20):
    draw.rectangle((x, top, x + 3, bottom), fill=WOOD[1])
    draw.line((x + 3, top, x + 3, bottom), fill=WOOD[0])
    draw.rectangle((x, top, x + 3, top + 1), fill=WOOD[3])
    draw.line((x, top + 2, x, bottom), fill=WOOD[2])


def rail(draw, left, right):
    for y in (9, 14):
        draw.rectangle((left, y, right, y + 2), fill=WOOD[1])
        draw.line((left, y, right, y), fill=WOOD[3])
        draw.line((left, y + 2, right, y + 2), fill=WOOD[0])
    draw.point([(left + 2, 10), (right - 2, 15)], WOOD[0])


def fence():
    """16x24, der Fuß steht unten in der Kachel. Umrisse laufen an offenen Seiten durch."""
    cells = []
    for mask in range(16):
        wide = blank(T + 4, 24 + 4)  # Rand, damit der Umriss an Nähten offen bleibt
        image, draw = canvas(*wide.size)
        inner = Image.new("RGBA", image.size)
        pen = ImageDraw.Draw(inner)
        shift = 2

        def beam(top, bottom):
            # Längs laufender Zaun: die obere Latte von oben gesehen
            pen.rectangle((7 + shift, top + shift, 8 + shift, bottom + shift), fill=WOOD[2])
            pen.line((8 + shift, top + shift, 8 + shift, bottom + shift), fill=WOOD[0])

        if mask & 1:
            beam(-2, 10)
        if mask & 4:
            beam(10, 25)
        rails = blank(T + 4, 24 + 4)
        rail_pen = ImageDraw.Draw(rails)
        if mask & 10:
            rail(rail_pen, 0 if mask & 8 else 8 + shift, T + 3 if mask & 2 else 7 + shift)
            rails = rails.transform(rails.size, Image.AFFINE, (1, 0, 0, 0, 1, -shift))
        inner = Image.alpha_composite(inner, rails)
        inner = outlined(inner)
        posts = blank(*inner.size)
        # Mitten in einem Längszaun kürzer, damit die Latte dazwischen zu sehen ist
        post(ImageDraw.Draw(posts), 6 + shift, (11 if mask == 5 else 5) + shift, 20 + shift)
        inner = Image.alpha_composite(inner, outlined(posts))
        cell = inner.crop((shift, shift, shift + T, shift + 24))
        cells.append(fence_shadow(cell, mask))
    # Kaputt: Latten abgebrochen, eine liegt am Boden
    image, draw = canvas(T, 24)
    draw.rectangle((0, 9, 3, 11), fill=WOOD[1])
    draw.line((0, 9, 4, 9), fill=WOOD[3])
    draw.rectangle((0, 14, 2, 16), fill=WOOD[1])
    draw.line((0, 14, 2, 14), fill=WOOD[3])
    draw.rectangle((13, 14, 15, 16), fill=WOOD[1])
    draw.line((12, 14, 15, 14), fill=WOOD[3])
    draw.line((5, 21, 12, 19), fill=WOOD[2], width=2)
    cells.append(fence_shadow(outlined(image), 10))
    # Tor: Rahmen mit Strebe, eine Kachel breit
    image, draw = canvas(T, 24)
    for y in (8, 16):
        draw.rectangle((1, y, 14, y + 2), fill=WOOD[2])
        draw.line((1, y, 14, y), fill=WOOD[3])
        draw.line((1, y + 2, 14, y + 2), fill=WOOD[0])
    for x in (1, 5, 9, 13):
        draw.rectangle((x, 7, x + 1, 19), fill=WOOD[2])
        draw.line((x + 1, 7, x + 1, 19), fill=WOOD[1])
    cells.append(fence_shadow(outlined(image), 10))
    return row(cells)


def fence_shadow(cell, mask):
    under, draw = canvas(*cell.size)
    draw.ellipse((4, 18, 13, 23), fill=SHADE)
    if mask & 8:
        draw.rectangle((0, 20, 7, 21), fill=SHADE)
    if mask & 2:
        draw.rectangle((8, 20, 15, 21), fill=SHADE)
    return Image.alpha_composite(under, cell)


# --- Bäume -----------------------------------------------------------------

def foliage(size, lumps, colors, seed):
    """Laub aus Ballen: jeder ist oben links hell und unten rechts dunkel."""
    rng = random.Random(seed)
    image, _ = canvas(*size)
    pixels = image.load()
    for cx, cy, r in lumps:
        edge = [rng.uniform(-.7, .5) for _ in range(12)]
        for y in range(size[1]):
            for x in range(size[0]):
                dx, dy = x - cx, (y - cy) * 1.1
                far = math.hypot(dx, dy)
                wobble = edge[int((math.atan2(dy, dx) + math.pi) / math.tau * 11.99)]
                if far > r + wobble:
                    continue
                lit = (-dx * .55 - dy * .85) / r + rng.uniform(-.16, .16)
                tone = 3 if lit > .72 else 2 if lit > .22 else 1 if lit > -.42 else 0
                pixels[x, y] = rgb(colors[tone]) + (255,)
    return image


def trunk(image, x, top, bottom, half):
    draw = ImageDraw.Draw(image)
    draw.rectangle((x - half, top, x + half, bottom), fill=WOOD[1])
    draw.line((x - half, top, x - half, bottom), fill=WOOD[2])
    draw.line((x + half, top, x + half, bottom), fill=WOOD[0])
    draw.line((x, top + 2, x, bottom - 2), fill=WOOD[0])
    draw.line((x - half - 1, bottom, x + half + 1, bottom), fill=WOOD[0])


def trees():
    result = {}
    shapes = {
        "oak_a": [(10, 20, 8), (30, 20, 8), (20, 24, 9), (13, 12, 8), (27, 12, 8), (20, 9, 8), (20, 17, 8)],
        "oak_b": [(9, 22, 7), (30, 21, 8), (19, 25, 8), (12, 14, 8), (28, 13, 8), (21, 9, 8), (16, 18, 6)]}
    for index, (name, lumps) in enumerate(shapes.items()):
        size = (40, 48)
        stem = blank(*size)
        trunk(stem, 20, 28, 43, 3)
        ImageDraw.Draw(stem).rectangle((17, 30, 23, 34), fill=WOOD[0])
        crown = outlined(foliage(size, lumps, LEAF, 10 + index))
        result[name] = shadowed(Image.alpha_composite(outlined(stem), crown), (6, 37, 33, 47))
    # Nadelbaum: drei Stufen mit gezacktem Saum
    size = (32, 48)
    stem = blank(*size)
    trunk(stem, 16, 36, 43, 2)
    image = outlined(stem)
    rng = random.Random(3)
    for top, bottom, half in ((20, 38, 13), (11, 29, 11), (2, 19, 8)):
        layer = blank(*size)
        for y in range(top, bottom + 1):
            reach = half * ((y - top + 1) / (bottom - top + 1)) ** .85
            for x in range(size[0]):
                off = x - 16
                hem = bottom - (abs(x * 2 + top) % 6) // 2 - abs(off) * .25
                if abs(off) > reach or y > hem:
                    continue
                lit = (-off / half) * .7 + (bottom - y) / (bottom - top) * .5 + rng.uniform(-.15, .15)
                tone = 3 if lit > .75 else 2 if lit > .35 else 1 if lit > -.1 else 0
                if y > hem - 2:
                    tone = max(0, tone - 1)
                layer.putpixel((x, y), rgb(PINE[tone]) + (255,))
        image = Image.alpha_composite(image, outlined(layer))
    result["pine"] = shadowed(image, (4, 38, 27, 47))
    bush = outlined(foliage((24, BUSH_HEIGHT), [(6, 12, 5), (17, 12, 5), (12, 8, 6), (12, 13, 5)], LEAF, 21))
    result["bush"] = shadowed(bush, (1, 12, 22, 19))
    image, draw = canvas(20, 16)
    draw.rectangle((4, 6, 15, 12), fill=WOOD[1])
    draw.line((4, 6, 4, 12), fill=WOOD[2])
    draw.rectangle((13, 6, 15, 12), fill=WOOD[0])
    draw.line((3, 13, 16, 13), fill=WOOD[0])
    draw.ellipse((4, 2, 15, 8), fill=WOOD[3])
    draw.ellipse((6, 3, 13, 7), outline=WOOD[2])
    draw.point((10, 5), WOOD[1])
    result["stump"] = shadowed(outlined(image), (1, 9, 18, 15))
    return result


# --- Vorschau --------------------------------------------------------------

def golem(scene, x, y):
    """Der Spieler mitten im Hieb nach rechts, nur zum Größenvergleich."""
    part = lambda name: Image.open(ASSETS / f"{name}.png").convert("RGBA")

    def put(image, dx, dy):
        scene.alpha_composite(image, (x + dx - image.width // 2, y + dy - image.height // 2))

    under, draw = canvas(18, 8)
    draw.ellipse((0, 0, 17, 7), fill=SHADE)
    put(under, 0, 7)
    put(part("golem_foot"), -3, 5)
    put(part("golem_foot"), 3, 5)
    put(part("golem_fist"), -8, 0)
    put(part("golem_body_front"), 0, -1)
    put(part("golem_head_front"), 0, -11)
    pen = ImageDraw.Draw(scene)
    for eye in (-1, 3):
        pen.rectangle((x + eye, y - 12, x + eye + 1, y - 10), fill="#fff0b8")
    pen.rectangle((x - 2, y - 3, x + 1, y), fill="#ffc24d")
    pen.rectangle((x - 1, y - 2, x, y - 1), fill="#fff0b8")
    sword = part("sword").crop((56 * 1, 0, 56 * 2, 56))
    put(sword, 9, 0)
    put(part("golem_fist"), 9, 0)


SCENE = """
..............................
..............................
..............................
......ttt.....................
.....tttt.............fffgff..
......tt..............f....f..
......................f....f..
......................ftt..f..
......................fttt.f.t
..............ttt.....ffffff.t
...............tt.............
..ffffxff......ct.............
..f...........................
..f.tt........................
..f.ttt................ttt....
..............................
..............................
"""


def scene(ground, way, tufts, fences, wood):
    w, h = 30, 17
    image = blank(480, 272)
    rng = random.Random(12)
    for y in range(h):
        for x in range(w):
            tile = rng.choices(range(8), (30, 18, 14, 8, 5, 3, 2, 1))[0]
            image.paste(ground.crop((tile * T, 0, tile * T + T, T)), (x * T, y * T))
    # Der Weg als Ecken: ein Hauptweg von unten nach rechts, einer zum Tor, einer nach oben
    nodes = set()

    def walk(points, r):
        for (ax, ay), (bx, by) in zip(points, points[1:]):
            for i in range(41):
                px, py = ax + (bx - ax) * i / 40, ay + (by - ay) * i / 40
                for cy in range(-1, h + 2):
                    for cx in range(-1, w + 2):
                        if math.hypot(cx - px, cy - py) <= r:
                            nodes.add((cx, cy))

    walk([(10, 18), (10, 14), (12, 8.5), (18, 7.5), (19, 12), (25, 12), (31, 12)], 1.05)
    walk([(12, 8.5), (12, -1)], 1.05)
    walk([(18, 7.5), (19, 3), (25.5, 3), (25.5, 6)], .75)
    for y in range(h):
        for x in range(w):
            mask = sum(1 << i for i, (a, b) in enumerate(((0, 0), (1, 0), (0, 1), (1, 1)))
                       if (x + a, y + b) in nodes)
            if mask:
                v = rng.randrange(4)
                image.alpha_composite(way.crop((mask * T, v * T, mask * T + T, v * T + T)), (x * T, y * T))
    cells = SCENE.strip("\n").split("\n")
    at = lambda x, y: 0 <= y < h and 0 <= x < w and cells[y][x] in "fxg"
    items = []
    for y in range(h):
        for x in range(w):
            kind = cells[y][x]
            if kind in "fxg":
                mask = sum(1 << i for i, (a, b) in enumerate(((0, -1), (1, 0), (0, 1), (-1, 0))) if at(x + a, y + b))
                mask = {"x": 16, "g": 17}.get(kind, mask)
                items.append((y * T + 14, fences.crop((mask * T, 0, mask * T + T, 24)), x * T, y * T - 8))
            elif kind in "tc":
                cell = rng.randrange(3) if kind == "t" else 3
                items.append((y * T + 15, tufts.crop((cell * T, 0, cell * T + T, 20)), x * T, y * T - 4))
    for x, y in ((13, 10), (14, 10), (14, 11), (14, 12)):  # schon zerhauen
        items.append((0, tufts.crop((4 * T, 0, 5 * T, 20)), x * T, y * T - 4))

    def tree(name, x, foot):
        sprite = wood[name]
        items.append((foot, sprite, x - sprite.width // 2, foot - sprite.height + 4))

    # Waldrand: zwei versetzte Reihen, am Weg offen
    for line, foot in enumerate((14, 34)):
        for i in range(-1, 18):
            x = i * 29 + line * 14 + rng.randint(-2, 2)
            if 164 < x < 222:
                continue
            tree(rng.choice(("oak_a", "oak_b", "pine")), x, foot + rng.randint(-2, 2))
    for foot in range(62, 176, 24):
        tree(rng.choice(("oak_a", "oak_b", "pine")), 6 + rng.randint(-3, 5), foot)
    for x in range(228, 500, 29):
        tree(rng.choice(("oak_a", "oak_b", "pine")), x + rng.randint(-3, 3), 264 + rng.randint(-3, 3))
    tree("oak_a", 262, 84)
    tree("pine", 240, 240)
    for name, x, foot in (("bush", 226, 56), ("bush", 152, 54), ("bush", 290, 62),
                          ("bush", 40, 150), ("stump", 110, 158), ("stump", 318, 86)):
        tree(name, x, foot)
    hero = (217, 183)
    items.append((hero[1] + 6, None, *hero))
    for _, sprite, x, y in sorted(items, key=lambda item: item[0]):
        if sprite is None:
            golem(image, x, y)
        else:
            stamp(image, sprite, x, y)
    for dx, dy in ((0, 0), (12, -8)):
        stamp(image, tufts.crop((5 * T, 0, 6 * T, 20)), 234 + dx, 164 + dy)
    return image.crop((0, 0, 480, 270))


def stamp(image, sprite, x, y):
    layer = blank(*image.size)
    layer.paste(sprite, (x, y))
    image.alpha_composite(layer)


def overview(ground, way, tufts, fences, wood):
    """Die Einzelteile, vierfach vergrößert und beschriftet."""
    zoom = 4
    board = blank(376, 268)
    ImageDraw.Draw(board).rectangle((0, 0, 376, 268), fill="#1b1d2b")
    labels = []

    def patch(x, y, w, h, text):
        for b in range(0, h, T):
            for a in range(0, w, T):
                board.paste(ground.crop((0, 0, min(T, w - a), min(T, h - b))), (x + a, y + b))
        labels.append((x, y, text))

    def cells(sheet, indices, x, y, width, height, step):
        for i, index in enumerate(indices):
            stamp(board, sheet.crop((index * width, 0, index * width + width, height)), x + i * step, y)

    labels.append((8, 14, "Gras (8 Varianten)"))
    cells(ground, range(8), 8, 14, T, T, 18)
    patch(160, 14, 208, 18, "Steinweg (4 Pflaster, Ränder und Ecken)")
    spots = (4, 12, 8, 5, 10, 1, 3, 2, 7, 11, 13, 14)
    for i, mask in enumerate(spots):
        stamp(board, way.crop((mask * T, 0, mask * T + T, T)), 161 + i * 17, 15)
    labels.append((8, 46, "Pflaster"))
    for v in range(4):
        board.paste(way.crop((15 * T, v * T, 16 * T, v * T + T)), (8 + v * 18, 46))
    patch(90, 46, 120, 26, "Grasbüschel (zerhaubar)")
    cells(tufts, (0, 1, 2), 94, 49, T, 20, 20)
    cells(tufts, (3, 5, 4), 152, 49, T, 20, 19)
    patch(218, 46, 150, 26, "Busch und Stumpf")
    for i, name in enumerate(("bush", "stump")):
        sprite = wood[name]
        stamp(board, sprite, 226 + i * 35, 70 - sprite.height)
    patch(8, 86, 360, 30, "Zaun (16 Anschlüsse, kaputt, Tor)")
    cells(fences, range(18), 13, 89, T, 24, 20)
    patch(8, 130, 176, 130, "Bäume")
    for i, name in enumerate(("oak_a", "oak_b", "pine")):
        stamp(board, wood[name], 16 + i * 56, 138)
    labels.append((192, 130, "Zusammengesetzt"))
    for i in range(5):
        stamp(board, wood[("oak_a", "pine", "oak_b")[i % 3]], 10 + i * 33, 196 + (i % 2) * 8)
    patch(192, 130, 176, 130, "")
    nodes = {(x, y) for x in range(4, 8) for y in range(-1, 10)} | {(x, y) for x in range(4, 13) for y in (5, 6)}
    for y in range(8):
        for x in range(11):
            mask = sum(1 << i for i, (a, b) in enumerate(((0, 0), (1, 0), (0, 1), (1, 1))) if (x + a, y + b) in nodes)
            if mask:
                v = (x * 3 + y * 5) % 4
                board.alpha_composite(way.crop((mask * T, v * T, mask * T + T, v * T + T)), (192 + x * T, 130 + y * T))
    ring = [(x, y) for y in range(3) for x in range(3)]
    for x, y in ring:
        if (x, y) == (1, 1):
            continue
        mask = sum(1 << i for i, (a, b) in enumerate(((0, -1), (1, 0), (0, 1), (-1, 0)))
                   if (x + a, y + b) in ring and (x + a, y + b) != (1, 1))
        stamp(board, fences.crop((mask * T, 0, mask * T + T, 24)), 200 + x * T, 142 + y * T)
    for i, (x, y) in enumerate(((0, 0), (1, 0), (2, 0), (0, 1), (1, 1))):
        stamp(board, tufts.crop((i % 3 * T, 0, i % 3 * T + T, 20)), 312 + x * T, 148 + y * T)
    image = board.resize((board.width * zoom, board.height * zoom), Image.NEAREST).convert("RGB")
    draw = ImageDraw.Draw(image)
    font = ImageFont.truetype("DejaVuSans-Bold.ttf", 24)
    for x, y, text in labels:
        draw.text((x * zoom, y * zoom - 32), text, fill="#5ce0c8", font=font)
    return image


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    parts = grass(), path(), tuft(), fence(), trees()
    for name, sheet in zip(("grass", "path", "tuft", "fence"), parts):
        sheet.save(out / f"overworld_{name}.png")
    for name, sprite in parts[4].items():
        sprite.save(out / f"overworld_{name}.png")
    view = scene(*parts).convert("RGB")
    view.resize((1920, 1080), Image.NEAREST).save(out / "szene.png", optimize=True)
    overview(*parts).save(out / "tileset.png", optimize=True)


if __name__ == "__main__":
    main()
