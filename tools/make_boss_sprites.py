#!/usr/bin/env python3
"""Zeichnet die Teile der Bosse nach game/assets/ (braucht Pillow).

Aufruf im Repo: python3 tools/make_boss_sprites.py
Jeder Zwischenboss hat Körper und Kopf, der Endboss setzt einen fremden Kopf auf.
Deshalb gibt es jedes Teil in beiden Größen. Es wird größer gezeichnet statt
hochskaliert, damit alle Pixel im Bild gleich groß bleiben.
Dateien: <Größe>_<Boss>_<Teil>.png
"""
from PIL import Image, ImageDraw

from make_enemy_sprites import (BLADE, BRONZE, CHAR, EARTH, GEODE, GRANITE, HORN, PATINA,
                                SHROUD, carve, crack, mirror)
from make_sprites import INK, IRON, RUST, block, guardian, moss, save

SIZES = {"mini": 1.5, "final": 2.0}


class Sculptor:
    """Rechnet alle Maße einer normalen Figur auf die Bossgröße um."""

    def __init__(self, size, boss):
        self.scale = SIZES[size]
        self.prefix = f"{size}_{boss}"

    def at(self, *values):
        return tuple(round(value * self.scale) for value in values)

    def spots(self, *points):
        return [self.at(*point) for point in points]

    def carve(self, width, height, colors, *points):
        # Der letzte Pixel eines Polygons liegt bei Breite - 1.
        w, h = self.at(width, height)
        form = [(round(x * (w - 1) / (width - 1)), round(y * (h - 1) / (height - 1))) for x, y in points]
        return carve(w, h, colors, lambda draw: draw.polygon(form, fill=255))

    def round(self, width, height, colors):
        w, h = self.at(width, height)
        return carve(w, h, colors, lambda draw: draw.ellipse((0, 0, w - 1, h - 1), fill=255))

    def block(self, width, height, colors, cut):
        return block(*self.at(width, height), colors, self.at(cut)[0])

    def save(self, part, image):
        save(f"{self.prefix}_{part}", image)

    def head(self, make, carve_face):
        """Hinterkopf ohne Gesicht, Vorderseite mit Augenöffnung."""
        self.save("head_back", make()[0])
        image, draw = make()
        carve_face(draw)
        self.save("head_front", image)

    def slit(self, *box):
        return lambda draw: draw.rectangle(self.at(*box), fill=INK)


def colossus(size):
    """Steinkoloss: Steinwächter mit der Spitze eines Obelisken als Kopf."""
    s = Sculptor(size, "colossus")
    guardian(s.prefix, RUST, s.scale)

    def eye(draw):
        draw.ellipse(s.at(3, 6, 10, 13), fill=INK)
        draw.arc(s.at(3, 6, 10, 13), 180, 350, fill=RUST[3])
    s.head(lambda: s.carve(14, 17, RUST, (6, 0), (7, 0), (11, 5), (13, 16), (0, 16), (2, 5)), eye)


def thunder(size):
    """Donnerwidder: Steinplatte auf Säulenbeinen, davor ein Widderkopf."""
    s = Sculptor(size, "thunder")
    image, draw = s.block(28, 13, GRANITE, 4)
    crack(draw, GRANITE, *s.spots((20, 1), (18, 4), (21, 7), (19, 11)))
    moss(draw, s.spots((5, 1), (6, 1), (7, 2), (8, 1), (5, 2), (6, 3), (4, 3)))
    s.save("body", image)
    s.save("foot", s.carve(12, 12, GRANITE, (2, 0), (9, 0), (9, 6), (11, 8), (11, 11), (0, 11), (0, 8), (2, 6))[0])

    def skull():
        head, _ = s.carve(17, 14, GRANITE, (4, 0), (12, 0), (14, 5), (11, 13), (5, 13), (2, 5))
        horn, draw = s.carve(10, 12, HORN, (9, 0), (4, 0), (0, 4), (0, 8), (3, 11), (7, 11), (8, 8), (9, 5))
        draw.line(s.at(4, 6, 6, 6), fill=INK)
        draw.line(s.at(6, 6, 6, 8), fill=INK)
        image = Image.new("RGBA", s.at(27, 15))
        image.alpha_composite(head, ((image.width - head.width) // 2, s.at(1)[0]))
        image.alpha_composite(horn, (0, 0))
        image.alpha_composite(mirror(horn), (image.width - horn.width, 0))
        return image, ImageDraw.Draw(image)
    s.head(skull, s.slit(9.5, 6, 16.5, 8))


def leaper(size):
    """Springwächter: Schildträger mit einer Kuppel auf Sprungfedern."""
    s = Sculptor(size, "leaper")
    guardian(s.prefix, PATINA, s.scale)
    shape = ((3, 0), (15, 0), (18, 3), (18, 15), (9, 21), (0, 15), (0, 3))
    image, draw = s.carve(19, 22, BRONZE, *shape)
    draw.polygon(s.spots((9, 4), (14, 9), (9, 15), (4, 9)), outline=INK)
    s.save("shield_front", image)
    image, draw = s.carve(19, 22, BRONZE, *shape)
    draw.rectangle(s.at(4, 8, 14, 10), fill=BRONZE[0])
    s.save("shield_back", image)
    s.save("shield_side", s.carve(8, 22, BRONZE, (2, 0), (5, 0), (7, 4), (7, 16), (4, 21), (2, 21), (0, 16), (0, 4))[0])

    def dome():
        w, h = s.at(18, 12)
        image, draw = carve(w, h, PATINA, lambda draw: draw.ellipse((0, 0, w - 1, 2 * h - 4), fill=255))
        crack(draw, PATINA, *s.spots((12, 2), (10, 4), (12, 5)))
        return image, draw
    s.head(dome, s.slit(3, 6, 14, 9))
    s.save("coil", s.round(12, 4, IRON)[0])


def priest(size):
    """Klingenpriester: Mantel aus Steinplatten, darüber schwebt eine Maske."""
    s = Sculptor(size, "priest")
    image, draw = s.carve(23, 19, SHROUD, (7, 0), (15, 0), (19, 7), (22, 17), (18, 18), (15, 16),
                          (11, 18), (7, 16), (4, 18), (0, 17), (3, 7))
    draw.line(s.at(11, 3, 11, 15), fill=SHROUD[0])
    crack(draw, SHROUD, *s.spots((7, 5), (5, 13)))
    crack(draw, SHROUD, *s.spots((15, 5), (17, 13)))
    s.save("body", image)
    s.save("stone", s.carve(7, 7, SHROUD, (3, 0), (6, 3), (3, 6), (0, 3))[0])
    s.save("blade", s.carve(7, 13, BLADE, (3, 0), (6, 5), (3, 12), (0, 5))[0])
    s.head(lambda: s.carve(15, 17, BLADE, (2, 0), (6, 2), (8, 2), (12, 0), (14, 6), (11, 11), (7, 16), (3, 11), (0, 6)),
           s.slit(3, 6, 11, 8))


def bombard(size):
    """Bombarde: Mörser, in dessen Mündung ein Geschütz sitzt."""
    s = Sculptor(size, "bombard")
    w, h = s.at(25, 19)
    image, draw = carve(w, h, IRON, lambda draw: (
        draw.ellipse((0, s.at(3)[0], w - 1, h - 1), fill=255),
        draw.rectangle((s.at(3)[0], 0, w - 1 - s.at(3)[0], s.at(5)[0]), fill=255)))
    draw.ellipse(s.at(5, 0.6, 19, 4), fill=INK)
    for x in (3, 12, 21):
        draw.point(s.at(x, 10), IRON[3])
    draw.line(s.at(2, 12, 22, 12), fill=IRON[0])
    s.save("body", image)
    s.save("foot", s.block(8, 6, IRON, 1)[0])
    s.head(lambda: s.round(15, 15, IRON), lambda draw: None)
    image, draw = s.round(9, 9, IRON)
    draw.ellipse(s.at(1.4, 1.4, 6.6, 6.6), fill=INK)
    s.save("lens", image)


def drill(size):
    """Bohrkern: geplatzte Kugel mit glühendem Kern, Schaufeln und einem Bohrkegel."""
    s = Sculptor(size, "drill")
    image, draw = s.round(21, 18, CHAR)
    draw.ellipse(s.at(6, 5, 14, 13), fill=INK)
    for line in ((6, 6, 3, 4), (14, 6, 17, 3), (7, 13, 5, 15), (14, 12, 17, 14)):
        draw.line(s.at(*line), fill=INK)
    s.save("body", image)
    s.save("foot", s.block(7, 5, CHAR, 1)[0])
    claw, _ = s.carve(9, 9, IRON, (0, 2), (3, 0), (8, 3), (8, 6), (5, 8), (3, 5), (0, 6))
    s.save("claw_right", claw)
    s.save("claw_left", mirror(claw))
    # Unter der Erde verraten ihn mehrere kleine Hügel.
    image, draw = s.carve(11, 6, EARTH, (0, 5), (2, 2), (5, 0), (7, 0), (9, 3), (10, 5))
    crack(draw, EARTH, *s.spots((5, 2), (6, 4)))
    s.save("hill_large", image)
    s.save("hill_small", s.carve(7, 4, EARTH, (0, 3), (2, 0), (4, 0), (6, 3))[0])

    def cone():
        image, draw = s.carve(15, 17, EARTH, (7, 0), (9, 4), (14, 11), (13, 16), (1, 16), (0, 11), (5, 4))
        for y, half in ((4.5, 1.5), (8, 3.5)):
            draw.line(s.at(7 - half, y + 1, 7 + half, y - 1), fill=EARTH[0])
            draw.line(s.at(7 - half, y + 1.7, 7 + half, y - 0.3), fill=EARTH[3])
        return image, draw
    s.head(cone, s.slit(2.5, 10.5, 11, 13))


def geode(size):
    """Geodenkopf: Der Riss verrät, dass dieser Boss zerbricht. Hat keinen eigenen Körper."""
    s = Sculptor(size, "geode")

    def halves():
        half, _ = s.carve(9, 15, GEODE, (4, 0), (8, 0), (6, 4), (8, 7), (6, 10), (8, 14), (3, 14), (0, 10), (0, 4))
        image = Image.new("RGBA", s.at(19, 15))
        image.alpha_composite(half, (0, 0))
        image.alpha_composite(mirror(half), (image.width - half.width, 0))
        return image, ImageDraw.Draw(image)

    def eyes(draw):
        draw.rectangle(s.at(2, 6, 5, 8), fill=INK)
        draw.rectangle(s.at(12.6, 6, 15.6, 8), fill=INK)
    s.head(halves, eyes)


if __name__ == "__main__":
    for boss_size in SIZES:
        for draw_boss in (colossus, thunder, leaper, priest, bombard, drill, geode):
            draw_boss(boss_size)
