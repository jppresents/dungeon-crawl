#!/usr/bin/env python3
"""Zeichnet alle Sprites der Ruine nach game/assets/ (braucht Pillow).

Aufruf im Repo: python3 tools/make_sprites.py
Figuren bestehen aus starren Teilen, die das Spiel nur verschiebt. Was leuchtet
(Augen, Kerne, Runen), zeichnet das Spiel selbst, damit es Zustände zeigen kann.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "game" / "assets"

INK = "#14131f"
# Alle Säulengrößen aus Testraum und Raumvorlagen
PILLAR_RADII = (12, 13, 15, 16, 18, 20)
# Alle Siegelgrößen aus DungeonRoomView.SEALS und Runes.seal_radius
SEAL_RADII = (26, 34, 42, 50, 64)
# Je Material: Schatten, Grundton, Licht, Kante
CLAY = ("#7d6a62", "#b39a82", "#d9c3a0", "#f3e4c0")  # Spieler: warmer Stein
RUIN = ("#343a55", "#4d5674", "#6b7794", "#93a2b8")  # Wächter: kalter Stein
RUST = ("#4f3530", "#7a4f3c", "#a8714c", "#d9a26b")  # Steinkoloss: rostiges Erz
IRON = ("#3a3350", "#574c72", "#7a6b94", "#a596b8")  # Geschütz: dunkles Metall
FLOOR = ("#4a4750", "#5a5660", "#66626b", "#75707a")
GAP = "#38353f"
STEEL = ("#8c9db3", "#eaf2f5")
BRASS = ("#a8702f", "#ffcf6b")
WOOD = ("#6b4636", "#6b4636")
HEAD = ("#4d5674", "#93a2b8")  # Hammerkopf: Stein der Wächter
GOLD = ("#a8702f", "#ffc24d", "#fff0b8")
MOSS = ("#33543f", "#4d7a4c", "#7ba35a")


def canvas(width, height):
    image = Image.new("RGBA", (width, height))
    return image, ImageDraw.Draw(image)


def block(width, height, colors, cut=2):
    """Ein Steinblock mit Umriss, abgeschrägten Ecken und Licht von oben."""
    image, draw = canvas(width, height)
    shadow, base, light, edge = colors
    mask = lambda inset: [
        (cut + inset, inset), (width - 1 - cut - inset, inset),
        (width - 1 - inset, cut + inset), (width - 1 - inset, height - 1 - cut - inset),
        (width - 1 - cut - inset, height - 1 - inset), (cut + inset, height - 1 - inset),
        (inset, height - 1 - cut - inset), (inset, cut + inset)]
    draw.polygon(mask(0), fill=INK, outline=INK)
    draw.polygon(mask(1), fill=base, outline=base)
    pixels = image.load()
    for y in range(1, height - 1):
        for x in range(1, width - 1):
            if pixels[x, y][:3] != rgb(base):
                continue
            if y == 1 or pixels[x, y - 1][:3] == rgb(INK):
                draw.point((x, y), edge if x < width * 0.6 else light)
            elif y >= height - 1 - max(2, height // 4) or x == width - 2:
                draw.point((x, y), shadow)
            elif y <= height // 3:
                draw.point((x, y), light)
    return image, draw


def rgb(color):
    return tuple(int(color[i:i + 2], 16) for i in (1, 3, 5))


def save(name, image):
    image.save(OUT / f"{name}.png", optimize=True)


def moss(draw, spots):
    for index, (x, y) in enumerate(spots):
        draw.point((x, y), MOSS[index % 3])


def player():
    image, draw = block(16, 13, CLAY, 2)
    draw.rectangle((3, 5, 12, 9), fill="#2b2530")  # Gesichtsöffnung für die Augen
    draw.line((3, 5, 12, 5), fill=INK)
    moss(draw, [(10, 1), (11, 1), (12, 2), (11, 2), (13, 3)])
    save("golem_head_front", image)
    image, draw = block(16, 13, CLAY, 2)
    draw.line((5, 4, 7, 6), fill=CLAY[0])
    draw.line((7, 6, 6, 8), fill=CLAY[0])
    moss(draw, [(3, 2), (4, 1), (5, 1), (4, 2), (3, 3), (4, 3)])
    save("golem_head_back", image)
    image, draw = block(12, 10, CLAY)
    draw.rectangle((4, 3, 7, 6), fill=INK)  # Fassung für den Kern
    save("golem_body_front", image)
    save("golem_body_back", block(12, 10, CLAY)[0])
    save("golem_fist", block(6, 6, CLAY, 1)[0])
    save("golem_foot", block(5, 4, CLAY, 1)[0])


def guardian(name, colors, scale=1.0):
    """Steinwächter. Größere werden größer gezeichnet statt hochskaliert, damit
    alle Pixel im Bild gleich groß bleiben."""
    size = lambda value: round(value * scale)
    at = lambda *values: tuple(size(value) for value in values)
    image, draw = block(size(20), size(14), colors, size(3))
    draw.line(at(14, 5, 12, 8), fill=colors[0])
    draw.line(at(12, 8, 14, 10), fill=colors[0])
    if scale > 1:
        # Nieten und eine Fassung für den glühenden Kern
        for x in (4, 15):
            draw.point(at(x, 10), colors[3])
        draw.rectangle(at(8, 5, 11, 8), fill=INK)
    else:
        moss(draw, [(3, 1), (4, 1), (5, 1), (2, 3), (4, 2), (3, 2), (5, 2), (2, 4)])
    save(f"{name}_body", image)
    image, draw = block(size(12), size(9), colors, size(2))
    draw.rectangle(at(2, 4) + (size(12) - 1 - size(2), size(6)), fill=INK)  # Sehschlitz
    save(f"{name}_head_front", image)
    save(f"{name}_head_back", block(size(12), size(9), colors, size(2))[0])
    save(f"{name}_fist", block(size(9), size(9), colors, size(2))[0])
    save(f"{name}_foot", block(size(7), size(5), colors, size(1))[0])


def turret():
    image, draw = canvas(17, 17)
    shadow, base, light, edge = IRON
    draw.ellipse((0, 0, 16, 16), fill=INK)
    draw.ellipse((1, 1, 15, 15), fill=shadow)
    draw.ellipse((1, 1, 14, 12), fill=base)
    draw.ellipse((3, 1, 12, 7), fill=light)
    draw.line((5, 2, 8, 2), fill=edge)
    for x in (2, 14):
        draw.point((x, 9), edge)
    save("turret_body", image)
    image, draw = canvas(9, 9)
    draw.ellipse((0, 0, 8, 8), fill=INK, outline=light)
    save("turret_lens", image)
    image, draw = canvas(4, 9)
    draw.rectangle((0, 0, 3, 8), fill=INK)
    draw.line((1, 0, 1, 6), fill=light)
    draw.line((2, 0, 2, 7), fill=base)
    save("turret_leg", image)


def floor():
    """Drei Bodenplatten 32x32. Die Fuge liegt immer rechts und unten, deshalb
    passt jede an jede. Nie spiegeln, sonst fehlt sie auf einer Seite."""
    rng = random.Random(7)
    layouts = (
        [(0, 0, 30, 30)],
        [(0, 0, 14, 30), (16, 0, 30, 14), (16, 16, 30, 30)],
        [(0, 0, 30, 14), (0, 16, 14, 30), (16, 16, 30, 30)])
    sheet, draw = canvas(32 * len(layouts), 32)
    shadow, base, light, _ = FLOOR
    draw.rectangle((0, 0, sheet.width, 31), fill=GAP)
    for index, slabs in enumerate(layouts):
        for x0, y0, x1, y1 in slabs:
            x0, x1 = x0 + 32 * index, x1 + 32 * index
            draw.rectangle((x0, y0, x1, y1), fill=base)
            draw.line((x0, y1, x1, y1), fill=shadow)
            draw.line((x1, y0, x1, y1), fill=shadow)
            draw.line((x0, y0, x1, y0), fill=light)
            draw.line((x0, y0, x0, y1), fill=light)
            for _ in range(3):
                draw.point((rng.randint(x0 + 2, x1 - 2), rng.randint(y0 + 2, y1 - 2)), shadow)
    save("floor", sheet)


def floor_decor():
    """Verzierungen 24x24 mit Transparenz, frei auf dem Boden verteilbar:
    zwei Risse, vier Moosflecken."""
    rng = random.Random(4)
    sheet, _ = canvas(24 * 6, 24)
    for index in range(6):
        cell, draw = canvas(24, 24)
        if index < 2:
            x = 8 + index * 6
            for y in range(3, 20):
                draw.point((x, y), GAP)
                draw.point((x + 1, y), FLOOR[3])
                x = min(20, max(2, x + rng.choice((-1, 0, 1, 1) if index == 0 else (-1, -1, 0, 1))))
        else:
            for _ in range(index):
                x, y = round(rng.gauss(9, 4)), round(rng.gauss(10, 4))
                w, h = rng.randint(4, 8), rng.randint(3, 5)
                x, y = min(23 - w, max(0, x)), min(23 - h, max(0, y))
                draw.ellipse((x, y, x + w, y + h), fill=MOSS[0])
                draw.ellipse((x + 1, y, x + w - 1, y + h - 2), fill=MOSS[1])
                draw.point((x + w // 2, y), MOSS[2])
        sheet.paste(cell, (24 * index, 0))
    save("floor_decor", sheet)


def turned(name, size, shape):
    """Waffe in 32 Richtungen, beginnend rechts, im Uhrzeigersinn. Vorgezeichnet
    statt im Spiel gedreht, damit das Pixelraster sauber bleibt. Der Griff liegt
    in der Mitte jeder Zelle."""
    steps = 32
    sheet, _ = canvas(size * steps, size)
    for step in range(steps):
        cell, draw = canvas(size, size)
        draw_weapon(cell, draw, shape, math.tau * step / steps)
        sheet.paste(cell, (size * step, 0))
    save(name, sheet)


def turned_grid(name, size, shape, rows=4):
    """Wie turned, aber auf mehrere Zeilen verteilt. Große Waffen wären in einer Zeile
    breiter als die 4096 Pixel, die viele Handys erlauben."""
    steps = 32
    columns = steps // rows
    sheet, _ = canvas(size * columns, size * rows)
    for step in range(steps):
        cell, draw = canvas(size, size)
        draw_weapon(cell, draw, shape, math.tau * step / steps)
        sheet.paste(cell, (size * (step % columns), size * (step // columns)))
    save(name, sheet)


def draw_weapon(cell, draw, shape, angle):
    """shape(along, across) nennt je Punkt die Farben (dunkel, hell) oder None,
    along zählt vom Griff zur Spitze."""
    size = cell.width
    cos, sin = math.cos(angle), math.sin(angle)
    filled = {}
    for y in range(size):
        for x in range(size):
            dx, dy = x - size / 2 + 0.5, y - size / 2 + 0.5
            along, across = dx * cos + dy * sin, dy * cos - dx * sin
            # Licht kommt von oben: die obere Kante der Klinge ist hell.
            lit = across * cos < 0 or (abs(cos) < 0.1 and across * sin > 0)
            colors = shape(along, across)
            if colors:
                filled[x, y] = colors[lit]
    for x, y in filled:
        for neighbor in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            draw.point(neighbor, INK)
    for point, color in filled.items():
        draw.point(point, color)


def on_floor(name, shape, scale=1.0, shorten=0.0, angles=(-45,)):
    """Die Waffe, wie sie am Boden liegt. Dort sind alle ungefähr gleich groß:
    Lange Schäfte werden um shorten gekürzt, der Rest um scale vergrößert."""
    def resized(along, across):
        along, across = along / scale, across / scale
        return shape(along if along > 6 else along - shorten, across)

    cell, draw = canvas(96, 96)
    for angle in angles:
        draw_weapon(cell, draw, resized, math.radians(angle))
    sprite = cell.crop(cell.getbbox())
    save(f"{name}_floor", sprite)
    save(f"{name}_outline", outline(sprite))


def outline(sprite):
    """Nur der Umriss in Weiß, für Waffen, die im Hub noch fehlen."""
    image, draw = canvas(sprite.width + 2, sprite.height + 2)
    solid = {(x + 1, y + 1) for y in range(sprite.height) for x in range(sprite.width)
             if sprite.getpixel((x, y))[3]}
    for x, y in solid:
        if not {(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)} <= solid:
            draw.point((x, y), "white")
    return image


def weapons():
    """Klingen enden so weit vor dem Griff, dass sie mit der Handbewegung aus
    player_view.gd genau an die Reichweite des Angriffs kommen."""
    def blade(tip, width):
        return lambda along, across: abs(across) <= min(width, (tip - along) * 0.7 + 0.4)

    def sword(along, across):
        if 4.5 <= along <= 24 and blade(24, 2.1)(along, across):
            return STEEL
        if 2.5 <= along < 4.5 and abs(across) <= 4.2:
            return BRASS
        if -4 <= along < 2.5 and abs(across) <= 1.1:
            return WOOD

    def giant_sword(along, across):
        """Riesenklinge der Spezialfähigkeit: dreimal so lang, am selben Griff."""
        if 4.5 <= along <= 72 and blade(72, 5.2)(along, across):
            return GOLD[1:] if abs(across) <= 1 else STEEL
        if 2.5 <= along < 4.5 and abs(across) <= 8:
            return BRASS
        if -4 <= along < 2.5 and abs(across) <= 1.1:
            return WOOD

    def dagger(along, across):
        if 2.5 <= along <= 13 and blade(13, 1.6)(along, across):
            return STEEL
        if 1 <= along < 2.5 and abs(across) <= 2.8:
            return BRASS
        if -3 <= along < 1 and abs(across) <= 1.1:
            return WOOD

    def spear(along, across):
        if 30 <= along <= 40 and abs(across) <= min(3.2, (40 - along) * 0.55 + 0.4):
            return STEEL
        if 28 <= along < 30 and abs(across) <= 2.2:
            return BRASS
        if -16 <= along < 28 and abs(across) <= 1.1:
            return WOOD

    def hammer(along, across):
        if 18 <= along <= 28 and abs(across) <= 8.5:
            return BRASS if 5 <= abs(across) <= 6.5 else HEAD
        if -7 <= along < 18 and abs(across) <= 1.3:
            return WOOD

    def scythe(along, across):
        # Sichel zwischen zwei Kreisen, die Spitze zeigt in Schlagrichtung.
        outer = math.hypot(along - 13, across - 5)
        inner = math.hypot(along - 8.5, across - 6)
        if across >= -1.5 and along >= 13 and outer <= 18 and inner > 17:
            return STEEL
        if 24 <= along <= 27 and abs(across) <= 2.2:
            return BRASS
        if -14 <= along < 25 and abs(across) <= 1.1:
            return WOOD

    def bow(along, across):
        bend = 3.5 - across * across / 18
        if abs(across) <= 2 and abs(along - bend) <= 1.6:
            return BRASS
        if abs(across) <= 13 and abs(along - bend) <= 1.3 + abs(across) * 0.05:
            return WOOD
        if abs(across) <= 12 and abs(along + 6) <= 0.5:
            return STEEL

    def crossbow(along, across):
        bend = 9 - across * across / 16
        if abs(across) <= 1.6 and 7 <= along <= 10.5:
            return BRASS
        if abs(across) <= 10 and abs(along - bend) <= 1.4:
            return HEAD
        if -9 <= along < 9 and abs(across) <= (2.1 if along < -4 else 1.4):
            return WOOD
        if abs(across) <= 9 and abs(along - 3) <= 0.5:
            return STEEL

    def arrow(along, across):
        if 5 <= along <= 10 and abs(across) <= (10 - along) * 0.5 + 0.4:
            return GOLD[1:]
        if -9 <= along <= -5 and abs(across) <= 1.7:
            return STEEL
        if -8 <= along < 5 and abs(across) <= 0.6:
            return WOOD

    turned("sword", 56, sword)
    turned_grid("sword_giant", 150, giant_sword)
    turned("daggers", 32, dagger)
    turned("spear", 84, spear)
    turned("hammer", 64, hammer)
    turned("scythe", 72, scythe)
    turned("bow", 36, bow)
    turned("crossbow", 32, crossbow)
    turned("arrow", 24, arrow)

    on_floor("sword", sword)
    on_floor("daggers", lambda along, across: dagger(along * 0.6 + 5, across * 0.9), angles=(-135, -45))
    on_floor("spear", lambda along, across: spear(along + 14, across), 0.9, 23)
    on_floor("hammer", hammer, 0.75)
    on_floor("scythe", scythe, 0.75, 6)
    on_floor("bow", bow)
    on_floor("crossbow", crossbow, 1.2)


def key():
    """Schlüssel in Grautönen, das Spiel färbt ihn passend zum Schloss."""
    shape = (
        "..######...........",
        ".########..........",
        "####..####.........",
        "###....###.........",
        "##......###########",
        "##......###########",
        "###....###...##..##",
        "####..####...##..##",
        ".########....##..##",
        "..######.........##")
    save("key", relief(shape))


def arrows():
    """Pfeile für Knöpfe: zurück ins Menü und wieder in den Kampf."""
    image, draw = canvas(13, 11)
    for shift, color in ((1, INK), (0, "#f3e4c0")):
        draw.polygon(((0, 4 + shift), (5, shift - 1), (5, 9 + shift)), fill=color)
        draw.rectangle((5, 3 + shift, 11, 5 + shift), fill=color)
    save("arrow_left", image)
    save("arrow_right", image.transpose(Image.Transpose.FLIP_LEFT_RIGHT))


def relief(shape):
    """Form aus Zeichen: # ist Metall in Grautönen, o ein dunkles Loch."""
    marks = {(x + 1, y + 1): mark for y, row in enumerate(shape)
             for x, mark in enumerate(row) if mark != "."}
    filled = {at for at, mark in marks.items() if mark == "#"}
    image, draw = canvas(len(shape[0]) + 2, len(shape) + 2)
    for x, y in marks:
        for neighbor in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1), (x, y)):
            draw.point(neighbor, INK)
    for x, y in filled:
        lit, dark = (x, y - 1) not in filled, (x, y + 1) not in filled
        draw.point((x, y), "#ffffff" if lit else "#a8a8a8" if dark else "#dedede")
    return image


def white(alpha=1.0):
    """Leuchtendes ist weiß, das Spiel färbt es mit den Farben aus glow.gd."""
    return (255, 255, 255, round(alpha * 255))


def ring(image, radius, width, start=0.0, turn=math.tau):
    """Ring oder Bogen um die Mitte, im Uhrzeigersinn ab start."""
    middle_x, middle_y = (image.width - 1) / 2, (image.height - 1) / 2
    for y in range(image.height):
        for x in range(image.width):
            dx, dy = x - middle_x, y - middle_y
            if abs(math.hypot(dx, dy) - radius) < width / 2 \
                    and (math.atan2(dy, dx) - start) % math.tau <= turn:
                image.putpixel((x, y), white())


def door():
    """Steinplatte, Schloss und Gitter, für waagrechte (h) und senkrechte (v) Mauern."""
    lock = relief((
        "...#####...",
        ".#########.",
        "###########",
        "####ooo####",
        "###ooooo###",
        "###ooooo###",
        "####ooo####",
        "####ooo####",
        "####ooo####",
        "###ooooo###",
        "###########",
        ".#########."))
    save("lock", lock)
    shadow, base, light, edge = RUIN
    for name, width, height in (("h", 48, 24), ("v", 24, 48)):
        image, draw = canvas(width, height)
        draw.rectangle((0, 0, width - 1, height - 1), fill=INK)
        draw.rectangle((1, 1, width - 2, height - 2), fill=base)
        draw.line((1, 1, width - 2, 1), fill=edge)
        draw.line((1, 2, width - 2, 2), fill=light)
        draw.rectangle((1, height - 4, width - 2, height - 2), fill=shadow)
        draw.rectangle((4, 5, width - 5, height - 6), outline=shadow)
        for x in (2, width - 3):
            for y in (4, height - 6):
                draw.point((x, y), edge)
        save(f"door_{name}", image)
    image, draw = canvas(48, 24)
    for x in (3, 13, 23, 33, 43):
        draw.rectangle((x - 1, 0, x + 2, 23), fill=white(0.35))
    draw.line((0, 12, 47, 12), fill=white(0.6))
    for x in (3, 13, 23, 33, 43):
        draw.rectangle((x, 0, x + 1, 23), fill=white())
        draw.rectangle((x - 1, 11, x + 2, 13), fill=white())
    save("gate_h", image)
    save("gate_v", image.transpose(Image.Transpose.TRANSPOSE))


def core():
    """Heilende Kerne."""
    shadow, base, light = GOLD
    for name, size, inner in (("small", 9, 3), ("large", 12, 6)):
        side = 22 if name == "large" else 9
        image, draw = canvas(side, side)
        if name == "large":
            ring(image, 10, 1)
            image.putdata([rgb(base) + (180,) if pixel[3] else pixel for pixel in image.getdata()])
        start = (side - size) // 2
        end = start + size - 1
        draw.rectangle((start, start, end, end), fill=INK)
        draw.rectangle((start + 1, start + 1, end - 1, end - 1), fill=base)
        draw.line((start + 1, end - 1, end - 1, end - 1), fill=shadow)
        inset = (size - inner) // 2
        draw.rectangle((start + inset, start + inset, end - inset, end - inset), fill=light)
        save(f"core_{name}", image)


def discs():
    """Reihen gefüllter Scheiben, Zelle n hat den Radius n + 1. Schatten sind halb
    so hoch wie breit."""
    sheet, draw = canvas(16 * 8, 16)
    for radius in range(1, 9):
        x = 16 * (radius - 1) + 8
        draw.ellipse((x - radius, 8 - radius, x + radius - 1, 7 + radius), fill=white())
    save("discs", sheet)
    sheet, draw = canvas(36 * 18, 18)
    for radius in range(1, 19):
        x, half = 36 * (radius - 1) + 18, max(1, round(radius / 2))
        draw.ellipse((x - radius, 9 - half, x + radius - 1, 8 + half), fill=white())
    save("shadows", sheet)


def puffs():
    """Wölkchen für Staub, Rauch und Feuer in drei Größen. Je sechs Bilder: quillt auf,
    reißt von unten auf und zerfällt in Krümel. Farbe bekommen sie erst im Spiel."""
    rng = random.Random(7)
    for name, radius in (("puff_small", 4), ("puff_medium", 7), ("puff_large", 11)):
        size = 2 * radius + 4
        middle = size / 2
        lumps = [(math.tau * i / 5 + 0.4, rng.uniform(0.3, 0.5), rng.uniform(0.5, 0.62)) for i in range(5)]
        sheet, _ = canvas(size * 6, size)
        for frame, (grown, hole) in enumerate(
                ((0.6, 0), (0.85, 0), (1, 0), (1, 0.5), (1, 0.8), (1, 1.02))):
            for y in range(size):
                for x in range(size):
                    dx, dy = (x + 0.5 - middle) / radius / grown, (y + 0.5 - middle) / radius / grown
                    inside = [(dx - math.cos(a) * d, dy - math.sin(a) * d, r) for a, d, r in lumps]
                    if math.hypot(dx, dy) > 0.5 and not any(math.hypot(u, v) <= r for u, v, r in inside):
                        continue
                    if hole and math.hypot(dx - 0.15, dy - 0.3) < hole:
                        continue
                    height = -dx * 0.5 - dy
                    tone = 255 if height > 0.35 else 215 if height > -0.25 else 165
                    sheet.putpixel((frame * size + x, y), (tone, tone, tone, 255))
        save(name, sheet)


def turning(name, size, steps, radius, width, turn):
    """Bogen in allen Drehungen nebeneinander."""
    sheet, _ = canvas(size * steps, size)
    for step in range(steps):
        cell, _ = canvas(size, size)
        ring(cell, radius, width, math.tau * step / steps, turn)
        sheet.paste(cell, (size * step, 0))
    save(name, sheet)


def portal():
    image, draw = canvas(34, 34)
    draw.ellipse((1, 1, 32, 32), fill=white())
    save("portal_disc", image)
    image, _ = canvas(34, 34)
    ring(image, 16, 2)
    save("portal_ring", image)
    turning("portal_swirl", 24, 24, 10, 2, 4.0)
    turning("portal_core", 12, 24, 5, 1.2, 3.5)


def runes():
    """Siegel für die Raummitte und Lampe für die Nordmauer."""
    for radius in SEAL_RADII:
        middle = radius + 6
        image, _ = canvas(2 * middle + 1, 2 * middle + 1)
        ring(image, radius, 1)
        ring(image, radius - 6, 2)
        ring(image, 12, 1)
        for index in range(12):
            cos, sin = math.cos(math.tau * index / 12), math.sin(math.tau * index / 12)
            for y in range(image.height):
                for x in range(image.width):
                    dx, dy = x - middle, y - middle
                    along, across = dx * cos + dy * sin, abs(dy * cos - dx * sin)
                    if radius <= along <= radius + 5 and across < 1.5 \
                            or index % 3 == 0 and 12 <= along <= radius - 6 and across < 0.5:
                        image.putpixel((x, y), white())
        save(f"seal_{radius}", image)
    image, draw = canvas(15, 15)
    ring(image, 7, 1)
    draw.polygon(((7, 3), (11, 7), (7, 11), (3, 7)), fill=white())
    save("rune_lamp", image)


def controls():
    """Touch-Knöpfe, die Ladeanzeige der Rolle und Knöpfe für Menüs."""
    for name, radius in (("attack", 27), ("dodge", 20), ("stick", 30), ("knob", 12)):
        image, draw = canvas(2 * radius, 2 * radius)
        draw.ellipse((0, 0, 2 * radius - 1, 2 * radius - 1), fill=white(0.85), outline=white())
        save(f"touch_{name}", image)
    steps = 32
    sheet, _ = canvas(40 * steps, 40)
    for step in range(1, steps):
        cell, _ = canvas(40, 40)
        ring(cell, 18, 4, -math.pi / 2, math.tau * step / steps)
        sheet.paste(cell, (40 * step, 0))
    save("touch_charge", sheet)
    shadow, base, light, edge = RUIN
    for name, fill, top, bottom in (("normal", shadow, base, "#262a40"),
                                    ("hover", base, light, shadow),
                                    ("pressed", "#262a40", INK, shadow)):
        image, draw = canvas(12, 12)
        draw.rectangle((1, 0, 10, 11), fill=INK)
        draw.rectangle((0, 1, 11, 10), fill=INK)
        draw.rectangle((1, 1, 10, 10), fill=fill)
        draw.line((1, 1, 10, 1), fill=top)
        draw.line((1, 10, 10, 10), fill=bottom)
        save(f"button_{name}", image)
    image, draw = canvas(12, 12)
    draw.rectangle((1, 1, 10, 10), outline=GOLD[1])
    save("button_focus", image)


def wall():
    """Mauerkrone, die sich endlos wiederholen lässt, und Mauerfront, je 32x24."""
    image, draw = canvas(32, 24)
    draw.rectangle((0, 0, 31, 23), fill="#232538")
    for x, y in ((0, 0), (16, 0), (8, 12), (24, 12), (-8, 12)):
        draw.rectangle((x, y, x + 14, y + 10), fill="#2d3047")
        draw.line((x, y, x + 14, y), fill="#383c56")
    save("wall_crown", image)
    rng = random.Random(3)
    image, draw = canvas(32, 24)
    draw.rectangle((0, 0, 31, 23), fill=INK)
    draw.line((0, 0, 31, 0), fill=RUIN[3])
    draw.line((0, 1, 31, 1), fill=RUIN[2])
    for row, y in enumerate((3, 10, 17)):
        for x in range(-8 * (row % 2), 32, 16):
            draw.rectangle((x, y, x + 14, y + 5), fill=rng.choice((RUIN[1], "#454d6a")))
            draw.line((x, y, x + 14, y), fill=RUIN[2])
            draw.line((x, y + 5, x + 14, y + 5), fill=RUIN[0])
    save("wall_front", image)


def inner_wall():
    """Wände im Raum: Oberseite 32x32, vier Fronten 32x16 (glatt, rissig, bemoost,
    ausgebrochen) und die flache Front der Brüstung 32x6, alle nebeneinander wiederholbar."""
    shadow, base, light, edge = RUIN
    rng = random.Random(11)
    image, draw = canvas(32, 32)
    draw.rectangle((0, 0, 31, 31), fill="#3a4260")
    for x, y in ((0, 0), (16, 0), (8, 8), (24, 8), (-8, 8), (0, 16), (16, 16), (8, 24), (24, 24), (-8, 24)):
        draw.rectangle((x, y, x + 14, y + 6), fill=rng.choice((base, "#525c7b", "#495270")))
        draw.line((x, y, x + 14, y), fill="#5d6886")
        draw.point((x + rng.randint(3, 11), y + rng.randint(2, 5)), "#3a4260")
    save("inner_top", image)

    sheet, _ = canvas(32 * 4, 16)
    for index in range(4):
        cell, draw = canvas(32, 16)
        draw.rectangle((0, 0, 31, 15), fill=INK)
        draw.line((0, 0, 31, 0), fill=edge)
        draw.line((0, 1, 31, 1), fill=light)
        for row, y in enumerate((3, 9)):
            for x in range(-8 * (row % 2), 32, 16):
                draw.rectangle((x, y, x + 14, y + 4), fill=rng.choice(("#434b68", "#3d4561")))
                draw.line((x, y, x + 14, y), fill="#566080")
                draw.line((x, y + 4, x + 14, y + 4), fill=shadow)
        draw.line((0, 14, 31, 14), fill="#262a40")
        if index == 1:
            draw.line((19, 0, 17, 5), fill=INK)
            draw.line((17, 5, 20, 9), fill=INK)
            draw.line((20, 9, 18, 13), fill=INK)
        elif index == 2:
            for _ in range(46):
                x, y = round(rng.gauss(12, 5)), round(abs(rng.gauss(0, 4)))
                if 0 <= x < 32 and y < 13:
                    draw.point((x, y), MOSS[min(2, max(0, 2 - y // 3))])
        elif index == 3:
            draw.polygon([(9, 0), (21, 0), (18, 4), (14, 3), (12, 6)], fill=INK)
            draw.rectangle((13, 11, 16, 13), fill=base)
            draw.line((13, 11, 16, 11), fill=light)
        sheet.paste(cell, (32 * index, 0))
    save("inner_front", sheet)

    image, draw = canvas(32, 6)
    draw.rectangle((0, 0, 31, 5), fill=shadow)
    draw.line((0, 0, 31, 0), fill=edge)
    draw.line((0, 1, 31, 1), fill=base)
    draw.line((0, 5, 31, 5), fill=INK)
    for x in (15, 31):
        draw.line((x, 1, x, 5), fill=INK)
    save("low_front", image)

    image, draw = canvas(32, 32)
    draw.rectangle((0, 0, 31, 31), fill=INK)
    for x in (0, 16):
        for y in (0, 16):
            draw.rectangle((x, y, x + 14, y + 14), fill=light)
            draw.line((x, y, x + 14, y), fill=edge)
            draw.line((x, y, x, y + 14), fill=edge)
            draw.rectangle((x + 4, y + 4, x + 10, y + 10), fill=base)
            draw.line((x + 4, y + 4, x + 10, y + 4), fill=shadow)
    save("low_top", image)

    # Drei Zeichen für die Fronten, weiß wie alles Leuchtende
    sheet, draw = canvas(9 * 3, 9)
    for index, strokes in enumerate((
            ((4, 0, 4, 8), (4, 2, 7, 5), (4, 2, 1, 5)),
            ((4, 0, 8, 4), (8, 4, 4, 8), (4, 8, 0, 4), (0, 4, 4, 0), (4, 4, 4, 4)),
            ((0, 2, 4, 6), (4, 6, 8, 2), (4, 0, 4, 2), (2, 8, 6, 8)))):
        for x0, y0, x1, y1 in strokes:
            draw.line((x0 + 9 * index, y0, x1 + 9 * index, y1), fill="white")
    save("wall_rune", sheet)


def lantern():
    """Stehende Lampe: Steinsockel, Pfosten und Gehäuse mit Dach. Das Licht im Gehäuse
    liegt extra, ist in Graustufen und bekommt seine Farbe im Spiel. Beide Bilder sind
    gleich groß."""
    size = (20, 38)
    shadow, base, light, edge = RUIN
    image, draw = canvas(*size)
    # Sockel aus zwei Stufen
    for x0, y0, x1, y1 in ((1, 30, 18, 37), (4, 26, 15, 31)):
        draw.rectangle((x0, y0, x1, y1), fill=INK)
        draw.rectangle((x0 + 1, y0 + 1, x1 - 1, y1 - 1), fill=base)
        draw.line((x0 + 1, y0 + 1, x1 - 1, y0 + 1), fill=edge)
        draw.line((x0 + 1, y1 - 1, x1 - 1, y1 - 1), fill=shadow)
        draw.line((x1 - 1, y0 + 2, x1 - 1, y1 - 1), fill=shadow)
    # Pfosten
    draw.rectangle((7, 17, 12, 27), fill=INK)
    draw.rectangle((8, 17, 11, 26), fill=base)
    draw.line((8, 17, 8, 26), fill=light)
    draw.line((11, 17, 11, 26), fill=shadow)
    # Gehäuse, offen für das Licht, darüber das Dach
    draw.rectangle((3, 5, 16, 18), fill=INK)
    draw.line((4, 17, 15, 17), fill=light)
    draw.line((4, 6, 4, 16), fill=light)
    draw.line((15, 6, 15, 16), fill=shadow)
    draw.polygon([(1, 6), (6, 1), (13, 1), (18, 6)], fill=base, outline=INK)
    draw.line((6, 2, 13, 2), fill=edge)
    draw.line((3, 5, 16, 5), fill=shadow)
    draw.rectangle((8, 0, 11, 1), fill=INK)
    save("lantern_base", image)
    image, draw = canvas(*size)
    draw.rectangle((6, 8, 13, 15), fill="#b4b4b4")
    draw.rectangle((7, 9, 12, 15), fill="#e0e0e0")
    draw.rectangle((8, 11, 11, 14), fill="white")
    # Stäbe vor dem Licht
    for x in (6, 13):
        draw.line((x, 8, x, 15), fill="#707070")
    save("lantern_glow", image)


def weapon_plinth():
    """Flache Steinplatte, auf der im Hub eine Waffe liegt."""
    image, draw = canvas(40, 30)
    image.paste(block(40, 30, RUIN, 4)[0], (0, 0))
    inner = block(32, 20, RUIN, 3)[0]
    image.paste(inner, (4, 3), inner)
    save("weapon_plinth", image)


def dummy():
    """Übungspuppe aus Säcken und Holz. Matte Farben, denn sie ist weder Gegner noch Beute."""
    burlap = ("#463d33", "#5f5344", "#716352", "#837462")
    paint = "#7a3f3a"
    save("dummy_foot", block(16, 6, RUIN)[0])
    image, draw = canvas(4, 12)
    draw.rectangle((0, 0, 3, 11), INK)
    draw.rectangle((1, 0, 2, 11), WOOD[0])
    save("dummy_post", image)
    image, draw = canvas(26, 5)
    draw.rectangle((0, 0, 25, 4), INK)
    draw.rectangle((1, 1, 24, 3), WOOD[0])
    draw.line((1, 1, 24, 1), "#8a6048")
    for x in (3, 21):
        draw.rectangle((x, 1, x + 1, 3), burlap[2])
    save("dummy_arms", image)
    # Zielscheibe auf der Brust
    image, draw = block(15, 15, burlap, 3)
    draw.ellipse((3, 3, 11, 11), outline=paint)
    draw.rectangle((6, 6, 8, 8), paint)
    save("dummy_body", image)
    image, draw = block(12, 11, burlap, 3)
    draw.line((2, 9, 9, 9), WOOD[0])
    # Aufgenähte Augen, sie leuchten nicht
    for x in (3, 7):
        draw.line((x, 4, x + 1, 5), INK)
        draw.line((x, 5, x + 1, 4), INK)
    save("dummy_head", image)


def pillar(radius):
    """Säulenstumpf. Die Standfläche ist der untere Kreis mit dem Radius der
    Trefferfläche, die Oberseite liegt um radius + 2 Pixel höher."""
    rise, width = radius + 2, 2 * radius + 4
    height = width + rise - 1
    image, draw = canvas(width, height)
    shadow, base, light, edge = RUIN
    right, half = width - 2, radius + 1
    draw.ellipse((1, rise, right, height - 2), fill=INK)
    draw.rectangle((1, half, right, half + rise), fill=INK)
    draw.ellipse((2, rise + 1, right - 1, height - 3), fill=shadow)
    draw.rectangle((2, half, right - 1, half + rise - 1), fill=shadow)
    # Licht von links oben als senkrechte Streifen
    pixels = image.load()
    for x in range(2, right):
        tone = light if 5 <= x <= 7 else base if x < width * 0.6 else shadow
        for y in range(half, height - 2):
            if pixels[x, y][:3] == rgb(shadow):
                pixels[x, y] = rgb(tone) + (255,)
    for share in (0.32, 0.58, 0.78):
        x = round(width * share)
        bottom = height - 5 - abs(x - half) // 3
        draw.line((x, half + rise - 3, x, bottom), fill=INK)
        draw.line((x - 1, half + rise - 3, x - 1, bottom), fill=shadow)
    draw.ellipse((1, 0, right, 2 * radius + 1), fill=INK)
    draw.ellipse((2, 1, right - 1, 2 * radius), fill=light)
    draw.ellipse((4, 4, right - 1, 2 * radius), fill=base)
    inner = round(radius * 0.55)
    draw.ellipse((half - inner, half - inner, half + inner, half + inner), fill=shadow)
    draw.ellipse((half - inner + 1, half - inner + 2, half + inner, half + inner), fill=base)
    draw.arc((2, 1, right - 1, 2 * radius), 180, 290, fill=edge)
    rng = random.Random(5)
    for _ in range(160):
        x = round(rng.gauss(width * 0.76, radius * 0.17))
        y = round(rng.gauss(width * 0.68, radius * 0.27))
        if 0 <= x < width and 0 <= y < height and pixels[x, y][3] and pixels[x, y][:3] != rgb(INK):
            draw.point((x, y), rng.choice(MOSS))
    save(f"pillar_{radius}", image)


def light(name, size):
    """Weicher Lichtkegel, der ohne sichtbare Kante ausläuft."""
    image = Image.new("RGB", (size, size))
    pixels = image.load()
    middle = (size - 1) / 2
    for y in range(size):
        for x in range(size):
            distance = min(1.0, math.hypot(x - middle, y - middle) / (size / 2))
            strength = (1 - distance ** 2) ** 2 * (1 - 0.45 * distance)
            pixels[x, y] = (round(strength * 255),) * 3
    save(name, image)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    player()
    guardian("guardian", RUIN)
    turret()
    weapons()
    key()
    arrows()
    door()
    core()
    discs()
    puffs()
    portal()
    runes()
    controls()
    floor()
    floor_decor()
    wall()
    inner_wall()
    lantern()
    weapon_plinth()
    dummy()
    for radius in PILLAR_RADII:
        pillar(radius)
    light("light_large", 340)
    light("light_small", 112)
