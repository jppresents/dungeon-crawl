#!/usr/bin/env python3
"""Zeichnet alle Sprites der Ruine nach game/assets/ (braucht Pillow).

Aufruf im Repo: python3 tools/make_sprites.py
Figuren bestehen aus starren Teilen, die das Spiel nur verschiebt. Was leuchtet
(Augen, Kerne, Runen), zeichnet das Spiel selbst, damit es Zustände zeigen kann.
"""
import random
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "game" / "assets"

INK = "#14131f"
# Je Material: Schatten, Grundton, Licht, Kante
CLAY = ("#7d6a62", "#b39a82", "#d9c3a0", "#f3e4c0")  # Spieler: warmer Stein
RUIN = ("#343a55", "#4d5674", "#6b7794", "#93a2b8")  # Wächter: kalter Stein
IRON = ("#3a3350", "#574c72", "#7a6b94", "#a596b8")  # Geschütz: dunkles Metall
FLOOR = ("#4a4750", "#5a5660", "#66626b", "#75707a")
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


def guardian():
    image, draw = block(20, 14, RUIN, 3)
    draw.line((14, 5, 12, 8), fill=RUIN[0])
    draw.line((12, 8, 14, 10), fill=RUIN[0])
    moss(draw, [(3, 1), (4, 1), (5, 1), (2, 3), (4, 2), (3, 2), (5, 2), (2, 4)])
    save("guardian_body", image)
    image, draw = block(12, 9, RUIN)
    draw.rectangle((2, 4, 9, 6), fill=INK)  # Sehschlitz
    save("guardian_head_front", image)
    save("guardian_head_back", block(12, 9, RUIN)[0])
    save("guardian_fist", block(9, 9, RUIN)[0])
    save("guardian_foot", block(7, 5, RUIN, 1)[0])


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
    """Acht Bodenplatten 32x32 nebeneinander, die hinteren mit Rissen und Moos."""
    rng = random.Random(7)
    sheet, _ = canvas(32 * 8, 32)
    shadow, base, light, edge = FLOOR
    for index in range(8):
        tile, draw = canvas(32, 32)
        draw.rectangle((0, 0, 31, 31), fill="#38353f")
        slabs = [(0, 0, 30, 30)] if index % 3 == 0 else (
            [(0, 0, 14, 30), (16, 0, 30, 14), (16, 16, 30, 30)] if index % 3 == 1 else
            [(0, 0, 30, 14), (0, 16, 14, 30), (16, 16, 30, 30)])
        for x0, y0, x1, y1 in slabs:
            draw.rectangle((x0, y0, x1, y1), fill=rng.choice([base, base, "#56525c"]))
            draw.line((x0, y0, x1, y0), fill=light)
            draw.line((x0, y0, x0, y1), fill=light)
            draw.line((x0, y1, x1, y1), fill=shadow)
            draw.line((x1, y0, x1, y1), fill=shadow)
            for corner in ((x0, y0), (x1, y0), (x0, y1), (x1, y1)):
                draw.point(corner, "#38353f")
            for _ in range(3):
                draw.point((rng.randint(x0 + 2, x1 - 2), rng.randint(y0 + 2, y1 - 2)), shadow)
        if index in (3, 5):
            x, y = 10, 4
            while y < 26:
                draw.point((x, y), "#38353f")
                draw.point((x + 1, y), edge)
                x, y = x + rng.choice((-1, 0, 1, 1)), y + 1
        if index >= 6:
            for _ in range(4):
                x, y = rng.randint(4, 22), rng.randint(5, 24)
                w, h = rng.randint(4, 8), rng.randint(3, 5)
                draw.ellipse((x, y, x + w, y + h), fill=MOSS[0])
                draw.ellipse((x + 1, y, x + w - 1, y + h - 2), fill=MOSS[1])
                draw.point((x + w // 2, y), MOSS[2])
        sheet.paste(tile, (32 * index, 0))
    save("floor", sheet)


def wall():
    """Zwei Teile untereinander: Mauerkrone 32x24, Mauerfront 32x24."""
    rng = random.Random(3)
    image, draw = canvas(32, 48)
    draw.rectangle((0, 0, 31, 23), fill="#232538")
    for x, y in ((0, 0), (16, 0), (8, 12), (24, 12), (-8, 12)):
        draw.rectangle((x, y, x + 14, y + 10), fill="#2d3047")
        draw.line((x, y, x + 14, y), fill="#383c56")
    draw.rectangle((0, 24, 31, 47), fill=INK)
    draw.line((0, 24, 31, 24), fill=RUIN[3])
    draw.line((0, 25, 31, 25), fill=RUIN[2])
    for row, y in enumerate((27, 34, 41)):
        for x in range(-8 * (row % 2), 32, 16):
            draw.rectangle((x, y, x + 14, y + 5), fill=rng.choice((RUIN[1], "#454d6a")))
            draw.line((x, y, x + 14, y), fill=RUIN[2])
            draw.line((x, y + 5, x + 14, y + 5), fill=RUIN[0])
    save("wall", image)


def pillar():
    """Säulenstumpf. Die Standfläche ist der untere Kreis mit Radius 15."""
    image, draw = canvas(34, 50)
    shadow, base, light, edge = RUIN
    draw.ellipse((1, 17, 32, 48), fill=INK)
    draw.rectangle((1, 16, 32, 33), fill=INK)
    draw.ellipse((2, 18, 31, 47), fill=shadow)
    draw.rectangle((2, 16, 31, 32), fill=shadow)
    # Licht von links oben als senkrechte Streifen
    pixels = image.load()
    for x in range(2, 32):
        tone = light if x in (5, 6, 7) else base if x < 20 else shadow
        for y in range(16, 46):
            if pixels[x, y][:3] == rgb(shadow):
                pixels[x, y] = rgb(tone) + (255,)
    for x in (10, 11, 19, 20, 26):
        draw.line((x, 30, x, 44 - abs(x - 16) // 3), fill=INK if x in (11, 20) else shadow)
    draw.ellipse((1, 0, 32, 31), fill=INK)
    draw.ellipse((2, 1, 31, 30), fill=light)
    draw.ellipse((4, 4, 31, 30), fill=base)
    draw.ellipse((8, 7, 25, 24), fill=shadow)
    draw.ellipse((9, 9, 25, 24), fill=base)
    draw.arc((2, 1, 31, 30), 180, 290, fill=edge)
    rng = random.Random(5)
    for _ in range(160):
        x, y = round(rng.gauss(26, 2.5)), round(rng.gauss(23, 4))
        if 0 <= x < 34 and pixels[x, y][3] and pixels[x, y][:3] != rgb(INK):
            draw.point((x, y), rng.choice(MOSS))
    save("pillar", image)


def light(name, size, steps):
    """Lichtkegel in Stufen mit gerasterten Übergängen, passend zur Pixel-Art."""
    bayer = (0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5)
    image = Image.new("RGB", (size, size))
    pixels = image.load()
    middle = (size - 1) / 2
    for y in range(size):
        for x in range(size):
            distance = ((x - middle) ** 2 + (y - middle) ** 2) ** 0.5 / (size / 2)
            strength = max(0.0, 1.0 - distance) ** 1.3 * steps
            threshold = (bayer[y % 4 * 4 + x % 4] + 0.5) / 16
            # Nur nahe der Stufe rastern, dazwischen bleibt die Fläche ruhig.
            value = int(strength + 0.5 + (threshold - 0.5) * 0.45) / steps
            pixels[x, y] = (round(min(1.0, value) * 255),) * 3
    save(name, image)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    player()
    guardian()
    turret()
    floor()
    wall()
    pillar()
    light("light_large", 320, 9)
    light("light_small", 112, 5)
