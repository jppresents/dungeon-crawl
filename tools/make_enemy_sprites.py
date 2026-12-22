#!/usr/bin/env python3
"""Zeichnet die Teile der Gegner nach game/assets/ (braucht Pillow).

Aufruf im Repo: python3 tools/make_enemy_sprites.py
Steinwächter, Bosse und Geschütz stehen in make_sprites.py. Hier bekommt jeder
Gegner eine eigene Silhouette. Licht, Schatten und Umriss setzt carve() überall gleich.
"""
from PIL import Image, ImageDraw

from make_sprites import INK, IRON, RUIN, block, guardian, moss, rgb, save

# Schatten, Grundton, Licht, Kante
BRONZE = ("#5a3a2a", "#8a5a38", "#b98350", "#e8bd7c")  # Rammbock
HORN = ("#7d705c", "#ab9d80", "#d3c7a5", "#f2ead0")
PATINA = ("#24443f", "#3a655a", "#5b8d7a", "#94c4a8")  # Schildträger
PLUM = ("#432b44", "#67435f", "#91627f", "#c596ab")  # Springer
EARTH = ("#3a2d27", "#594536", "#80684d", "#b2946f")  # Wühler
BLADE = ("#3f4b59", "#627385", "#8fa3b3", "#d3e0e6")  # Umkreiser
GRANITE = ("#35343c", "#504f59", "#74737e", "#a5a4b0")  # Stampfer
MARBLE = ("#5b606c", "#848a96", "#b1b6be", "#e2e5e7")  # Schläfer
GEODE = ("#33405a", "#4c6080", "#7390a8", "#a9c8d4")  # Spalter und Splitterlinge
MENHIR = ("#2d4350", "#446270", "#688b94", "#a0c6c4")  # Wächterstein
SHROUD = ("#2a2140", "#443563", "#66528a", "#a08ac0")  # Beschwörer
CHAR = ("#2b2226", "#453539", "#66504f", "#9c7c70")  # Kernsprenger


def carve(width, height, colors, draw_shape, holes=()):
    """Meißelt eine beliebige Form: draw_shape zeichnet sie mit fill=255."""
    form = Image.new("L", (width, height))
    draw_shape(ImageDraw.Draw(form))
    solid = lambda x, y: 0 <= x < width and 0 <= y < height and form.getpixel((x, y)) > 0
    shadow, base, light, edge = map(rgb, colors)
    image = Image.new("RGBA", (width, height))
    for x in range(width):
        depth = 0
        for y in range(height):
            if not solid(x, y):
                depth = 0
                continue
            rim = not all((solid(x - 1, y), solid(x + 1, y), solid(x, y - 1), solid(x, y + 1)))
            if rim:
                color = rgb(INK)
                depth = 0
            else:
                below = next((i for i in range(1, height) if not solid(x, y + i)), height)
                right = next((i for i in range(1, width) if not solid(x + i, y)), width)
                if depth == 0:
                    color = edge if x < width * 0.6 else light
                elif below <= 1 + max(1, height // 7) or right <= 2:
                    color = shadow
                elif depth <= height // 5:
                    color = light
                else:
                    color = base
                depth += 1
            image.putpixel((x, y), color + (255,))
    draw = ImageDraw.Draw(image)
    for hole in holes:
        draw.rectangle(hole, fill=INK)
    return image, draw


def polygon(*points):
    return lambda draw: draw.polygon(points, fill=255)


def ellipse(*box):
    return lambda draw: draw.ellipse(box, fill=255)


def mirror(image):
    return image.transpose(Image.Transpose.FLIP_LEFT_RIGHT)


def crack(draw, colors, *points):
    draw.line(points, fill=colors[0])


def charger():
    """Rammbock: breiter Leib auf vier Beinen, Widderkopf mit gedrehten Hörnern."""
    image, draw = carve(25, 15, BRONZE, polygon((4, 0), (20, 0), (24, 5), (23, 13), (20, 14),
                                                (4, 14), (1, 13), (0, 5)))
    for x in (6, 12, 18):  # Panzerplatten mit Nieten
        draw.line((x, 1, x, 12), fill=BRONZE[0])
        draw.point((x + 2, 3), BRONZE[3])
    save("charger_body", image)
    save("charger_leg", block(5, 6, BRONZE, 1)[0])

    skull = polygon((5, 0), (13, 0), (15, 5), (12, 13), (6, 13), (3, 5))
    for side, holes in (("front", ((5, 5, 13, 7),)), ("back", ())):
        head, _ = carve(19, 14, BRONZE, skull, holes)
        horn, draw = carve(10, 12, HORN, polygon((9, 0), (4, 0), (0, 4), (0, 8), (3, 11), (7, 11), (8, 8), (9, 5)))
        draw.line((4, 6, 5, 6), fill=INK)
        draw.line((5, 7, 5, 8), fill=INK)
        image = Image.new("RGBA", (27, 15))
        image.alpha_composite(head, (4, 1))
        image.alpha_composite(horn, (0, 0))
        image.alpha_composite(mirror(horn), (17, 0))
        save(f"charger_head_{side}", image)


def jumper():
    """Springer: Kuppel auf einer Spirale. Das Spiel staucht die Windungen."""
    image, draw = carve(20, 13, PLUM, lambda draw: (
        draw.ellipse((0, 0, 19, 18), fill=255), draw.rectangle((0, 12, 19, 18), fill=0)))
    crack(draw, PLUM, 13, 2, 11, 5, 13, 7)
    save("jumper_head_back", image)
    draw.rectangle((4, 6, 15, 9), fill=INK)
    save("jumper_head_front", image)
    save("jumper_coil", carve(12, 4, IRON, ellipse(0, 0, 11, 3))[0])
    save("jumper_foot", carve(16, 6, PLUM, polygon((3, 0), (12, 0), (15, 4), (15, 5), (0, 5), (0, 4)))[0])


def burrower():
    """Wühler: Bohrkegel mit Gewinde, zwei Schaufeln und der Erdhügel, den man sieht."""
    image, draw = carve(17, 22, EARTH, polygon((8, 0), (10, 4), (16, 15), (15, 21), (1, 21), (0, 15), (6, 4)))
    for y in (6, 10):  # Gewinde
        half = (y - 2) // 2
        draw.line((8 - half, y + 1, 8 + half, y - 1), fill=EARTH[0])
        draw.line((8 - half, y + 2, 8 + half, y), fill=EARTH[3])
    save("burrower_body_back", image)
    draw.rectangle((3, 14, 13, 17), fill=INK)
    save("burrower_body_front", image)
    image, draw = carve(9, 9, IRON, polygon((0, 2), (3, 0), (8, 3), (8, 6), (5, 8), (3, 5), (0, 6)))
    save("burrower_claw_right", image)
    save("burrower_claw_left", mirror(image))
    image, draw = carve(22, 9, EARTH, polygon((0, 8), (4, 4), (8, 1), (13, 0), (17, 3), (21, 8)))
    crack(draw, EARTH, 9, 3, 11, 5, 8, 7)
    crack(draw, EARTH, 14, 3, 13, 6)
    save("burrower_mound", image)
    save("burrower_clod", carve(7, 5, EARTH, polygon((0, 4), (2, 0), (4, 0), (6, 4)))[0])


def orbiter():
    """Umkreiser: schwebende Maske, um die zwei Klingen kreisen."""
    shape = polygon((2, 0), (6, 2), (8, 2), (12, 0), (14, 6), (11, 12), (7, 17), (3, 12), (0, 6))
    save("orbiter_mask_back", carve(15, 18, BLADE, shape)[0])
    save("orbiter_mask_front", carve(15, 18, BLADE, shape, ((3, 6, 11, 8),))[0])
    save("orbiter_blade", carve(7, 13, BLADE, polygon((3, 0), (6, 5), (3, 12), (0, 5)))[0])


def mortar():
    """Mörser: dickbauchiger Topf, die Mündung zeigt nach oben."""
    image, draw = carve(23, 20, IRON, lambda draw: (
        draw.ellipse((0, 3, 22, 19), fill=255), draw.rectangle((4, 1, 18, 8), fill=255),
        draw.rectangle((2, 0, 20, 4), fill=255)))
    draw.ellipse((5, 0, 17, 4), fill=INK)
    for x in (3, 11, 19):
        draw.point((x, 11), IRON[3])
    draw.line((2, 13, 20, 13), fill=IRON[0])
    save("mortar_body", image)
    save("mortar_foot", block(7, 6, IRON, 1)[0])


def beamer():
    """Strahler: Obelisk mit einem einzigen Auge."""
    image, draw = carve(17, 31, RUIN, polygon((8, 0), (13, 5), (16, 30), (0, 30), (3, 5)))
    for y in (20, 23, 26):  # eingemeißelte Zeichen
        draw.line((6, y, 10, y), fill=RUIN[0])
        draw.point((8 if y == 23 else 6, y + 1), RUIN[0])
    draw.ellipse((3, 8, 13, 16), fill=INK)
    draw.arc((3, 8, 13, 16), 180, 350, fill=RUIN[3])
    moss(draw, [(3, 27), (4, 28), (3, 28), (5, 28), (3, 26)])
    save("beamer_body", image)
    save("beamer_base", block(25, 8, RUIN, 2)[0])


def stomper():
    """Stampfer: fast nur Beine. Der winzige Kopf sitzt auf einer Steinplatte."""
    image, draw = block(31, 15, GRANITE, 4)
    crack(draw, GRANITE, 21, 1, 19, 5, 22, 8, 20, 12)
    moss(draw, [(5, 1), (6, 1), (7, 2), (8, 1), (5, 2), (6, 3), (4, 3)])
    save("stomper_body", image)
    save("stomper_leg", carve(14, 17, GRANITE, polygon(
        (3, 0), (10, 0), (11, 9), (13, 12), (13, 16), (0, 16), (0, 12), (2, 9)))[0])
    save("stomper_head_back", block(12, 9, GRANITE, 2)[0])
    image, draw = block(12, 9, GRANITE, 2)
    draw.rectangle((2, 4, 9, 6), fill=INK)
    save("stomper_head_front", image)


def shield_bearer():
    """Schildträger: ein Steinwächter mit Patina hinter einer Torplatte."""
    guardian("bearer", PATINA)
    shape = polygon((3, 0), (15, 0), (18, 3), (18, 15), (9, 21), (0, 15), (0, 3))
    image, draw = carve(19, 22, BRONZE, shape)
    draw.polygon(((9, 4), (14, 9), (9, 15), (4, 9)), outline=INK)
    save("bearer_shield_front", image)
    image, draw = carve(19, 22, BRONZE, shape)
    draw.rectangle((4, 8, 14, 10), fill=BRONZE[0])  # Griff auf der Rückseite
    save("bearer_shield_back", image)
    save("bearer_shield_side", carve(8, 22, BRONZE, polygon(
        (2, 0), (5, 0), (7, 4), (7, 16), (4, 21), (2, 21), (0, 16), (0, 4)))[0])


def sleeper():
    """Schläfer: kauernder Wasserspeier. Die Flügel falten sich beim Angriff auf."""
    image, draw = carve(17, 17, MARBLE, polygon(
        (4, 0), (12, 0), (15, 5), (16, 16), (10, 16), (8, 13), (6, 16), (0, 16), (1, 5)))
    crack(draw, MARBLE, 6, 3, 8, 6, 6, 9)
    save("sleeper_body", image)
    horned = polygon((0, 0), (3, 3), (9, 3), (12, 0), (12, 7), (9, 11), (3, 11), (0, 7))
    save("sleeper_head_back", carve(13, 12, MARBLE, horned)[0])
    save("sleeper_head_front", carve(13, 12, MARBLE, horned, ((3, 6, 9, 7),))[0])
    image, draw = carve(15, 21, MARBLE, polygon(
        (0, 5), (4, 0), (9, 1), (14, 9), (14, 20), (11, 15), (8, 18), (6, 12), (3, 14), (0, 10)))
    crack(draw, MARBLE, 5, 3, 8, 12)
    crack(draw, MARBLE, 7, 3, 11, 12)
    save("sleeper_wing_right", image)
    save("sleeper_wing_left", mirror(image))


def splitter():
    """Spalter: Geode aus zwei Hälften. Dazwischen glüht der Riss."""
    left = polygon((4, 1), (11, 0), (9, 5), (11, 9), (8, 14), (10, 21), (4, 21), (0, 15), (0, 7))
    image, draw = carve(12, 22, GEODE, left)
    draw.rectangle((3, 8, 7, 10), fill=INK)
    save("splitter_left", image)
    save("splitter_right", mirror(image))
    save("splitter_foot", block(7, 5, GEODE, 1)[0])


def mite():
    """Splitterling: eine Scherbe auf zwei Stummeln."""
    save("mite_body", carve(10, 11, GEODE, polygon(
        (6, 0), (8, 4), (9, 9), (7, 10), (2, 10), (0, 7), (2, 4)))[0])


def warden():
    """Wächterstein: schwebender Menhir, unten abgebrochen."""
    image, draw = carve(15, 26, MENHIR, polygon(
        (4, 0), (10, 1), (13, 6), (14, 17), (10, 22), (8, 25), (5, 21), (1, 18), (0, 7)))
    crack(draw, MENHIR, 11, 5, 9, 8, 11, 11)
    draw.ellipse((3, 8, 11, 16), fill=INK)
    moss(draw, [(4, 1), (5, 1), (3, 3), (4, 2), (3, 4), (5, 2)])
    save("warden_body", image)
    save("warden_shard", carve(5, 7, MENHIR, polygon((2, 0), (4, 3), (2, 6), (0, 3)))[0])


def summoner():
    """Beschwörer: Kapuze über einem Mantel aus Steinplatten."""
    image, draw = carve(21, 18, SHROUD, polygon(
        (7, 0), (13, 0), (17, 7), (20, 16), (17, 17), (14, 15), (10, 17), (6, 15), (3, 17), (0, 16), (3, 7)))
    draw.line((10, 3, 10, 14), fill=SHROUD[0])
    crack(draw, SHROUD, 6, 5, 4, 13)
    crack(draw, SHROUD, 14, 5, 16, 13)
    save("summoner_robe", image)
    hood = polygon((7, 0), (12, 4), (14, 10), (12, 13), (2, 13), (0, 10), (2, 4))
    save("summoner_hood_back", carve(15, 14, SHROUD, hood)[0])
    image, draw = carve(15, 14, SHROUD, hood)
    draw.polygon(((7, 4), (11, 8), (10, 11), (4, 11), (3, 8)), fill=INK)
    save("summoner_hood_front", image)
    save("summoner_stone", carve(7, 7, SHROUD, polygon((3, 0), (6, 3), (3, 6), (0, 3)))[0])


def bomber():
    """Kernsprenger: geplatzte Kugel auf Stummelbeinen. Der Kern leuchtet durch."""
    image, draw = carve(19, 19, CHAR, ellipse(0, 0, 18, 18))
    save("bomber_body_back", image.copy())
    draw.ellipse((5, 5, 13, 13), fill=INK)
    for line in ((5, 6, 2, 4), (13, 6, 15, 3), (6, 13, 4, 16), (13, 12, 16, 13)):
        draw.line(line, fill=INK)
    save("bomber_body_front", image)
    save("bomber_foot", block(6, 5, CHAR, 1)[0])


if __name__ == "__main__":
    for draw_enemy in (charger, jumper, burrower, orbiter, mortar, beamer, stomper, shield_bearer,
                       sleeper, splitter, mite, warden, summoner, bomber):
        draw_enemy()
