#!/usr/bin/env python3
"""Zeichnet Texte und Knöpfe der Startsperre nach game/web/ (braucht Pillow).

Aufruf im Repo: python3 tools/make_gate.py
Die Startsperre ist HTML und kann Schrift und Knöpfe des Spiels nicht selbst benutzen.
Wer hier einen Text ändert, ändert auch den Vorlesetext in game/web/gate.js.
"""
from PIL import Image

from make_fonts import ABOVE, BELOW, CAP, MEISSEL, QUADER, draw_line, parse, plain, stone
from make_sprites import CLAY, GOLD, OUT, rgb

WEB = OUT.parent / "web"
WIDTH = 210
BUTTON_SIZE = (200, 56)  # wie im Hauptmenü
BUTTON_MARGIN = 4  # wie in theme.tres


def tinted(color):
    """Wie plain, aber mit der Farbe, die sonst das Spiel gibt."""
    def paint(pixels, char):
        return plain(pixels, char) | dict.fromkeys(pixels, rgb(color))

    return paint


def text(name, lines, glyphs, paint, scale=1):
    height = (ABOVE + CAP + BELOW) * scale
    image = Image.new("RGBA", (WIDTH, height * len(lines)))
    for index, line in enumerate(lines):
        draw_line(image, (WIDTH // 2, ABOVE * scale + index * height), line, glyphs, paint, scale)
    image.save(WEB / f"{name}.png", optimize=True)


def button(name, source, label, glyphs, color):
    """Dehnt die Mitte des Knopfs, die Ränder bleiben."""
    part = Image.open(OUT / f"{source}.png").convert("RGBA")

    def nearest(at, new, old):
        if at < BUTTON_MARGIN:
            return at
        return old - (new - at) if at >= new - BUTTON_MARGIN else old // 2

    image = Image.new("RGBA", BUTTON_SIZE)
    for x in range(image.width):
        for y in range(image.height):
            image.putpixel((x, y), part.getpixel((
                nearest(x, image.width, part.width), nearest(y, image.height, part.height))))
    draw_line(image, (BUTTON_SIZE[0] // 2, (BUTTON_SIZE[1] - CAP) // 2), label, glyphs, tinted(color))
    image.save(WEB / f"{name}.png", optimize=True)


if __name__ == "__main__":
    quader = parse(QUADER, 2)
    title = stone(2, GOLD[1:])
    text("gate_rotate", ("BITTE DAS HANDY", "QUER HALTEN"), quader, title, 2)
    text("gate_ready", ("BEREIT?",), quader, title, 2)
    text("gate_hint", ("Vollbild gibt es als App: Seite über", "Teilen zum Home-Bildschirm hinzufügen.",
        "Dort beginnt ein eigener Spielstand."), parse(MEISSEL, 1), tinted(CLAY[3]))
    button("gate_button", "button_normal", "VOLLBILD STARTEN", quader, CLAY[3])
    button("gate_button_pressed", "button_pressed", "VOLLBILD STARTEN", quader, GOLD[1])
    button("gate_browser", "button_normal", "IM BROWSER SPIELEN", quader, CLAY[3])
    button("gate_browser_pressed", "button_pressed", "IM BROWSER SPIELEN", quader, GOLD[1])
