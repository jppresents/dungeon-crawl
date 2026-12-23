#!/usr/bin/env python3
"""Zeichnet das Startbild und den Rahmen der Ladebalken nach game/assets/ (braucht Pillow).

Aufruf im Repo: python3 tools/make_logo.py
- splash: Logo für Godots Ladebildschirm, so groß wie die Spielwelt (480x270). Der
  Golem ist dafür größer gezeichnet statt hochskaliert, damit alle Pixel gleich groß
  bleiben. Unter dem Rahmen ist Platz für den Balken der Webseite.
- loading_bar: leerer Balken, das Spiel dehnt die Mitte und füllt ihn.
"""
import math
import random

from PIL import Image, ImageDraw

from make_fonts import QUADER, parse, stone
from make_sprites import (BRASS, CLAY, GOLD, INK, MOSS, RUIN, STEEL, WOOD, canvas,
    draw_weapon, rgb, ring, save)

SIZE = (480, 270)
BACKGROUND = "#0f101a"  # auch boot_splash/bg_color in project.godot
RUNE = "#4fe0d0"
FRAME = (62, 10, 417, 221)
BORDER = 16
TITLE = "DUNGEON CRAWL"
TITLE_SCALE = 3
GROUND = 194  # Hier steht der Golem
CORE = (240, 160)


def rock(width, height, colors, cut, seed):
    """Großer Steinblock: Umriss, breite Kanten, Körnung."""
    shadow, base, light, edge = colors
    rng = random.Random(seed)
    image, draw = canvas(width, height)

    def shape(inset):
        a, b, right, bottom = inset, cut + inset, width - 1 - inset, height - 1 - inset
        return [(b, a), (right - cut, a), (right, b), (right, bottom - cut),
            (right - cut, bottom), (b, bottom), (a, bottom - cut), (a, b)]

    draw.polygon(shape(0), fill=INK, outline=INK)
    draw.polygon(shape(2), fill=base, outline=base)
    pixels = image.load()
    inside = {(x, y) for x in range(width) for y in range(height) if pixels[x, y][:3] == rgb(base)}
    deep = max(3, height // 6)
    for x, y in inside:
        if (x, y - 1) not in inside or (x - 1, y) not in inside and y < height * 0.6:
            tone = edge
        elif (x, y + deep) not in inside or (x + 3, y) not in inside:
            tone = shadow
        elif (x, y - deep) not in inside or (x - 3, y) not in inside:
            tone = light
        else:
            tone = base
        draw.point((x, y), tone)
    for _ in range(width * height // 90):
        x, y = rng.randint(4, width - 6), rng.randint(4, height - 5)
        if pixels[x, y][:3] == rgb(base):
            draw.line((x, y, x + 1, y), fill=rng.choice((shadow, light)))
    return image, draw


def crack(draw, points):
    draw.line([(x + 1, y + 1) for x, y in points], fill=CLAY[3])
    draw.line(points, fill=CLAY[0])


def tuft(image, rng, x, y, count, spread):
    """Moos, das über eine Kante wächst, aber nur auf Stein."""
    draw = ImageDraw.Draw(image)
    bare = {(0, 0, 0, 0), rgb(BACKGROUND) + (255,)}
    for _ in range(count):
        at_x, at_y = round(rng.gauss(x, spread)), y + abs(round(rng.gauss(0, 2)))
        color = rng.choice(MOSS)
        for spot in ((at_x, at_y), (at_x + 1, at_y)):
            if image.getpixel(spot) not in bare:
                draw.point(spot, color)


def sword(along, across):
    """Wie das Schwert im Spiel, nur größer und mit Hohlkehle."""
    across = abs(across)
    if 17 <= along <= 92 and across <= min(6.6, (92 - along) * 0.6 + 0.4):
        return (STEEL[0], STEEL[0]) if across < 1 and along < 78 else STEEL
    if 11 <= along < 17 and across <= 15:
        return BRASS
    if -12 <= along < 11 and across <= 3.2:
        return ("#4a2f27", WOOD[0]) if int(along + 12) % 5 == 0 else WOOD
    if -18 <= along < -12 and across <= 5:
        return BRASS


def golem(image):
    """Der Golem aus make_sprites.player(), vierfach so groß neu gezeichnet."""
    rng = random.Random(12)
    middle = CORE[0]

    def put(part, x, y):
        image.alpha_composite(part, (round(x), round(y)))

    # Schatten am Boden
    shade, draw = canvas(*SIZE)
    draw.ellipse((middle - 48, GROUND - 6, middle + 48, GROUND + 6), fill=(0, 0, 8, 130))
    image.alpha_composite(shade)
    for side in (-1, 1):
        put(rock(24, 17, CLAY, 4, 3 + side)[0], middle + side * 15 - 12, GROUND - 15)

    body, draw = rock(50, 38, CLAY, 7, 5)
    draw.rectangle((16, 11, 33, 28), fill=INK)
    draw.rectangle((18, 13, 31, 26), fill=GOLD[0])
    draw.rectangle((19, 14, 30, 25), fill=GOLD[1])
    draw.rectangle((21, 16, 28, 23), fill=GOLD[2])
    draw.rectangle((23, 18, 26, 21), fill="#ffffff")
    crack(draw, [(39, 10), (42, 15), (40, 20), (43, 25)])
    put(body, middle - 25, CORE[1] - 19)

    head, draw = rock(68, 53, CLAY, 9, 8)
    draw.rectangle((12, 20, 55, 40), fill=INK)
    draw.rectangle((14, 23, 53, 38), fill="#2b2530")
    for x in (20, 39):  # Augen, der helle Fleck lässt sie nach vorn schauen
        draw.rectangle((x, 25, x + 8, 36), fill=GOLD[0])
        draw.rectangle((x, 25, x + 8, 34), fill=GOLD[1])
        draw.rectangle((x + 2, 26, x + 6, 30), fill=GOLD[2])
    crack(draw, [(13, 5), (17, 10), (14, 14), (18, 18)])
    crack(draw, [(50, 43), (47, 46), (49, 49)])
    tuft(head, rng, 47, 2, 60, 6)
    put(head, middle - 34, CORE[1] - 64)

    # Schwert in der rechten Hand (im Bild rechts), schräg nach oben gereckt
    blade, draw = canvas(200, 200)
    draw_weapon(blade, draw, sword, math.radians(-62))
    hand = (middle + 50, CORE[1] - 2)
    put(blade, hand[0] - 100, hand[1] - 100)
    put(rock(26, 25, CLAY, 5, 21)[0], hand[0] - 13, hand[1] - 12)
    put(rock(26, 25, CLAY, 5, 22)[0], middle - 60, CORE[1] - 6)


def bricks(image, area, colors, joint, seed, width=32, height=14):
    """Mauerwerk im Verband, [colors] sind Grundtöne und Lichtkante."""
    rng = random.Random(seed)
    left, top, right, bottom = area
    part, draw = canvas(right - left + 1, bottom - top + 1)
    draw.rectangle((0, 0, part.width, part.height), fill=joint)
    for row, y in enumerate(range(0, part.height, height)):
        for x in range(-(width // 2) * (row % 2), part.width, width):
            draw.rectangle((x, y, x + width - 2, y + height - 2), fill=rng.choice(colors[:-1]))
            draw.line((x, y, x + width - 2, y), fill=colors[-1])
    image.paste(part, (left, top))


def glow(image, area):
    """Der Kern beleuchtet die Wand, weich und ohne sichtbare Ringe."""
    pixels = image.load()
    warm = rgb("#ffb765")
    for y in range(area[1], area[3] + 1):
        for x in range(area[0], area[2] + 1):
            distance = math.hypot(x - CORE[0], (y - CORE[1] + 14) * 1.15) / 150
            share = (1 - min(1.0, distance) ** 2) ** 2
            old = pixels[x, y]
            pixels[x, y] = tuple(min(255, round(c * (0.55 + 1.5 * share * w / 255) + w * share * 0.10))
                for c, w in zip(old, warm)) + (255,)


def frame(image):
    """Steinrahmen aus Quadern mit Eckblöcken, in denen Runenlampen glühen."""
    left, top, right, bottom = FRAME
    for x in range(left + 26, right - 26, 38):
        width = min(38, right - 25 - x)
        for y in (top + 3, bottom - BORDER - 2):
            image.alpha_composite(rock(width, BORDER, RUIN, 1, x + y)[0], (x, y))
    for y in range(top + 26, bottom - 26, 32):
        height = min(32, bottom - 25 - y)
        for x in (left + 3, right - BORDER - 2):
            image.alpha_composite(rock(BORDER, height, RUIN, 1, x + y)[0], (x, y))
    for x in (left - 2, right - 27):
        for y in (top - 2, bottom - 27):
            corner, draw = rock(30, 30, RUIN, 4, x + y)
            draw.ellipse((6, 6, 23, 23), fill=INK)
            lamp, lamp_draw = canvas(18, 18)
            ring(lamp, 7.5, 1.6)
            lamp_draw.polygon(((8, 4), (9, 4), (13, 8), (13, 9), (9, 13), (8, 13), (4, 9), (4, 8)), fill="#ffffff")
            tint = Image.new("RGBA", lamp.size, RUNE)
            corner.paste(tint, (6, 6), lamp)
            draw.rectangle((14, 14, 15, 15), fill="#e2fffa")
            image.alpha_composite(corner, (x, y))
    rng = random.Random(9)
    for x, y, count, spread in ((120, top + 5, 70, 12), (left + 14, top + 1, 30, 6),
            (350, bottom - BORDER, 80, 13), (right - 12, bottom - 24, 26, 6),
            (190, bottom - BORDER, 40, 8)):
        tuft(image, rng, x, y, count, spread)


def title(image):
    glyphs = parse(QUADER, 2)
    paint = stone(TITLE_SCALE, GOLD[1:])
    scale = TITLE_SCALE
    width = sum(glyphs[char][0] + 1 for char in TITLE) * scale - scale
    x, y = (SIZE[0] - width) // 2, FRAME[1] + BORDER + 14
    for index, char in enumerate(TITLE):
        advance, dots = glyphs[char]
        big = {(a * scale + i, b * scale + j) for a, b in dots
            for i in range(scale) for j in range(scale)}
        # Der Index gibt gleichen Buchstaben verschiedene Risse.
        for (a, b), color in paint(big, f"{char}{index}").items():
            image.putpixel((x + a, y + b), color + (255,))
        x += (advance + 1) * scale


def splash():
    image = Image.new("RGBA", SIZE, BACKGROUND)
    left, top, right, bottom = FRAME
    inner = (left + BORDER, top + BORDER, right - BORDER, bottom - BORDER)
    bricks(image, inner, ("#3a4060", "#343a58", "#3f4668", "#4d5674"), "#1d1f30", 3)
    ground = (inner[0], GROUND - 12, inner[2], inner[3])
    bricks(image, ground, ("#5a5660", "#524e59", "#75707a"), "#38353f", 6, 46, 11)
    glow(image, inner)
    golem(image)
    title(image)
    frame(image)
    save("splash", image.convert("RGB"))


def loading_bar():
    """Rahmen 24x14, dessen Ecken 4 Pixel fest bleiben, die Mitte ist leer."""
    shadow, base, light, edge = RUIN
    image, draw = canvas(24, 14)
    draw.rectangle((1, 0, 22, 13), fill=INK)
    draw.rectangle((0, 1, 23, 12), fill=INK)
    draw.rectangle((1, 1, 22, 12), fill=base)
    draw.line((1, 1, 22, 1), fill=edge)
    draw.line((1, 12, 22, 12), fill=shadow)
    draw.rectangle((3, 3, 20, 10), fill=INK)
    save("loading_bar", image)


if __name__ == "__main__":
    splash()
    loading_bar()
