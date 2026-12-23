#!/usr/bin/env python3
"""Zeichnet die Pixelschriften nach game/assets/ (braucht Pillow).

Aufruf im Repo: python3 tools/make_fonts.py
Heraus kommen BMFont-Dateien (.fnt mit .png), die Godot direkt einliest.
- Meißel: kleine Texte. Weiß mit Schatten, das Spiel gibt die Farbe.
- Quader: Knöpfe, nur Großbuchstaben. Ebenfalls weiß mit Schatten.
- Quader-Titel: große Meldungen aus Golemstein mit glühenden Rissen, fertig gefärbt.

Je Zeile ein Zeichen, seine Pixelreihen sind durch / getrennt. Die siebte Reihe
steht auf der Grundlinie, weitere hängen darunter. Umlaute entstehen aus dem
Grundbuchstaben.
"""
import random

from PIL import Image

from make_sprites import CLAY, GOLD, INK, OUT, rgb

MEISSEL = """
. ./././././#/#
, ../../../../../.#/.#/#.
: ./#/#/./#/#/.
! #/#/#/#/#/./#
- .../.../.../###/.../.../...
/ ....#/....#/...#./..#../.#.../#..../#....
( .#/#./#./#./#./#./.#
) #./.#/.#/.#/.#/.#/#.
+ ...../..#../..#../#####/..#../..#../.....
% ##..#/##..#/...#./..#../.#.../#..##/#..##
? .###./#...#/....#/..##./..#../...../..#..
A .###./#...#/#...#/#####/#...#/#...#/#...#
B ####./#...#/#...#/####./#...#/#...#/####.
C .####/#..../#..../#..../#..../#..../.####
D ####./#...#/#...#/#...#/#...#/#...#/####.
E #####/#..../#..../####./#..../#..../#####
F #####/#..../#..../####./#..../#..../#....
G .####/#..../#..../#..##/#...#/#...#/.####
H #...#/#...#/#...#/#####/#...#/#...#/#...#
I ###/.#./.#./.#./.#./.#./###
J ..###/....#/....#/....#/....#/#...#/.###.
K #...#/#..#./#.#../##.../#.#../#..#./#...#
L #..../#..../#..../#..../#..../#..../#####
M #...#/##.##/#.#.#/#.#.#/#...#/#...#/#...#
N #...#/##..#/#.#.#/#..##/#...#/#...#/#...#
O .###./#...#/#...#/#...#/#...#/#...#/.###.
P ####./#...#/#...#/####./#..../#..../#....
Q .###./#...#/#...#/#...#/#.#.#/#..#./.##.#
R ####./#...#/#...#/####./#.#../#..#./#...#
S .####/#..../#..../.###./....#/....#/####.
T #####/..#../..#../..#../..#../..#../..#..
U #...#/#...#/#...#/#...#/#...#/#...#/.###.
V #...#/#...#/#...#/#...#/#...#/.#.#./..#..
W #...#/#...#/#...#/#.#.#/#.#.#/##.##/#...#
X #...#/#...#/.#.#./..#../.#.#./#...#/#...#
Y #...#/#...#/.#.#./..#../..#../..#../..#..
Z #####/....#/...#./..#../.#.../#..../#####
0 .###./#...#/#..##/#.#.#/##..#/#...#/.###.
1 .#./##./.#./.#./.#./.#./###
2 .###./#...#/....#/..##./.#.../#..../#####
3 ####./....#/....#/.###./....#/....#/####.
4 #..#./#..#./#..#./#####/...#./...#./...#.
5 #####/#..../####./....#/....#/#...#/.###.
6 .###./#..../#..../####./#...#/#...#/.###.
7 #####/....#/...#./..#../..#../..#../..#..
8 .###./#...#/#...#/.###./#...#/#...#/.###.
9 .###./#...#/#...#/.####/....#/....#/.###.
a ..../..../.##./...#/.###/#..#/.###
b #.../#.../###./#..#/#..#/#..#/###.
c ..../..../.###/#.../#.../#.../.###
d ...#/...#/.###/#..#/#..#/#..#/.###
e ..../..../.##./#..#/####/#.../.###
f .##/#../###/#../#../#../#..
g ..../..../.###/#..#/#..#/#..#/.###/...#/.##.
h #.../#.../###./#..#/#..#/#..#/#..#
i #/./#/#/#/#/#
j .#/../.#/.#/.#/.#/.#/.#/#.
k #.../#.../#..#/#.#./##../#.#./#..#
l #./#./#./#./#./#./.#
m ...../...../####./#.#.#/#.#.#/#.#.#/#.#.#
n ..../..../###./#..#/#..#/#..#/#..#
o ..../..../.##./#..#/#..#/#..#/.##.
p ..../..../###./#..#/#..#/#..#/###./#.../#...
q ..../..../.###/#..#/#..#/#..#/.###/...#/...#
r .../.../#.#/##./#../#../#..
s ..../..../.###/#.../.##./...#/###.
t #../#../###/#../#../#../.##
u ..../..../#..#/#..#/#..#/#..#/.###
v ...../...../#...#/#...#/#...#/.#.#./..#..
w ...../...../#.#.#/#.#.#/#.#.#/#.#.#/.#.#.
x ...../...../#...#/.#.#./..#../.#.#./#...#
y ..../..../#..#/#..#/#..#/#..#/.###/...#/.##.
z ..../..../####/...#/.##./#.../####
ß .##./#..#/#..#/#.#./#..#/#..#/#.#.
"""

QUADER = """
. ../../../../../##/##
, .../.../.../.../.../.##/.##/##.
: ../##/##/../##/##/..
! ##/##/##/##/../##/##
- ..../..../..../####/####/..../....
/ ....##/....##/...##./..##../.##.../##..../##....
( .##/##./##./##./##./##./.##
) ##./.##/.##/.##/.##/.##/##.
+ ....../..##../..##../######/..##../..##../......
% ##..##/##..##/...##./..##../.##.../##..##/##..##
? #####./....##/....##/..###./..##../....../..##..
A .####./######/##..##/##..##/######/##..##/##..##
B #####./##..##/##..##/#####./##..##/##..##/#####.
C .#####/######/##..../##..../##..../######/.#####
D #####./######/##..##/##..##/##..##/######/#####.
E ######/######/##..../#####./##..../######/######
F ######/######/##..../#####./#####./##..../##....
G .#####/######/##..../##.###/##..##/######/.####.
H ##..##/##..##/##..##/######/######/##..##/##..##
I ##/##/##/##/##/##/##
J ....##/....##/....##/....##/##..##/######/.####.
K ##..##/##..##/##.##./####../##.##./##..##/##..##
L ##..../##..../##..../##..../##..../######/######
M ##...##/###.###/#######/##.#.##/##...##/##...##/##...##
N ##..##/###.##/######/######/##.###/##..##/##..##
O .####./######/##..##/##..##/##..##/######/.####.
P #####./######/##..##/######/#####./##..../##....
Q .####./######/##..##/##..##/##.###/######/.###.#
R #####./######/##..##/######/#####./##.##./##..##
S .#####/######/##..../.####./....##/######/#####.
T ######/######/..##../..##../..##../..##../..##..
U ##..##/##..##/##..##/##..##/##..##/######/.####.
V ##..##/##..##/##..##/##..##/######/.####./..##..
W ##...##/##...##/##...##/##.#.##/#######/###.###/##...##
X ##..##/##..##/.####./..##../.####./##..##/##..##
Y ##..##/##..##/######/.####./..##../..##../..##..
Z ######/######/...##./..##../.##.../######/######
0 .####./######/##..##/##..##/##..##/######/.####.
1 .##/###/###/.##/.##/.##/.##
2 #####./######/....##/.#####/#####./######/######
3 #####./######/....##/..###./....##/######/#####.
4 ##..##/##..##/##..##/######/######/....##/....##
5 ######/######/##..../#####./....##/######/#####.
6 .####./#####./##..../#####./##..##/######/.####.
7 ######/######/....##/...##./..##../..##../..##..
8 .####./##..##/##..##/.####./##..##/##..##/.####.
9 .####./######/##..##/.#####/....##/.#####/.####.
ß .####./##..##/##..##/##.##./##..##/##..##/##.##.
"""

UMLAUTS = {"ä": "a", "ö": "o", "ü": "u", "Ä": "A", "Ö": "O", "Ü": "U"}
EMBERS = ("#ff4d4d", "#ffd9c4")  # Risse bei einer Niederlage
CAP = 7  # Höhe der Großbuchstaben
ABOVE = 4  # Platz darüber: Umlautpunkte und Umriss
BELOW = 3  # Platz darunter: Unterlängen und Schatten
SPACE = 3
SHEET_WIDTH = 256


def parse(text, dot):
    """Liest Zeichen als (Breite, Pixelmenge). [dot] ist die Größe der Umlautpunkte."""
    glyphs = {" ": (SPACE, set())}
    for line in text.strip().splitlines():
        char, rows = line.split(maxsplit=1)
        rows = rows.split("/")
        assert len({len(row) for row in rows}) == 1, f"Ungleiche Reihen: {char}"
        glyphs[char] = len(rows[0]), {
            (x, y) for y, row in enumerate(rows) for x, cell in enumerate(row) if cell == "#"}
    for char, base in UMLAUTS.items():
        if base not in glyphs:
            continue
        width, pixels = glyphs[base]
        bottom = 0 if base.islower() else -2
        inset = 1 if dot == 1 and base.isupper() else 0
        columns = [*range(inset, inset + dot), *range(width - inset - dot, width - inset)]
        glyphs[char] = width, pixels | {(x, bottom - y) for x in columns for y in range(dot)}
    return glyphs


def around(pixels):
    return {(x + i, y + j) for x, y in pixels for i in (-1, 0, 1) for j in (-1, 0, 1)}


def plain(pixels, _char):
    """Weiß mit Schatten nach rechts unten."""
    colors = {(x + i, y + j): rgb(INK) for x, y in pixels for i in (0, 1) for j in (0, 1)}
    return colors | dict.fromkeys(pixels, (255, 255, 255))


def stone(scale, glow):
    """Steinblock mit Umriss, Licht von oben, Fuge und einem glühenden Riss."""
    shadow, base, light, edge = map(rgb, CLAY)

    def paint(pixels, char):
        outline = around(pixels)
        colors = {(x, y + drop): rgb(INK) for x, y in outline for drop in range(3)}
        for x, y in pixels:
            if (x, y - 1) not in pixels:
                tone = edge
            elif (x, y + 1) not in pixels or (x + 1, y) not in pixels or y == 4 * scale - 1:
                tone = shadow
            elif (x - 1, y) not in pixels or y < 3 * scale:
                tone = light
            else:
                tone = base
            colors[x, y] = tone
        inner = sorted(p for p in pixels if p[1] > 1 and around({p}) <= pixels)
        if inner:
            rng = random.Random(char)
            x, y = rng.choice(inner)
            for step in range(7):
                if {(x, y - 1), (x, y), (x, y + 1)} <= pixels:
                    colors[x, y] = rgb(glow[1] if step in (2, 3) else glow[0])
                x, y = x + rng.choice((-1, 0, 1)), y + 1
        return colors

    return paint


def enlarge(dots, scale):
    return {(a * scale + i, b * scale + j)
        for a, b in dots for i in range(scale) for j in range(scale)}


def draw_line(image, at, text, glyphs, paint, scale=1):
    """Schreibt [text] fertig ins Bild, mittig um [at] auf der Oberkante der Buchstaben."""
    width = sum(glyphs[char][0] + 1 for char in text) * scale - scale
    x, y = at[0] - width // 2, at[1]
    for index, char in enumerate(text):
        advance, dots = glyphs[char]
        # Der Index gibt gleichen Buchstaben verschiedene Risse.
        for (a, b), color in paint(enlarge(dots, scale), f"{char}{index}").items():
            image.putpixel((x + a, y + b), color + (255,))
        x += (advance + 1) * scale


def write(name, glyphs, paint, scale=1):
    """Packt alle Zeichen in ein Bild und beschreibt sie im BMFont-Textformat."""
    cells, x, y, row = [], 0, 0, 0
    for char, (width, dots) in glyphs.items():
        colors = paint(enlarge(dots, scale), char)
        left = min((a for a, _ in colors), default=0)
        top = min((b for _, b in colors), default=0)
        size = (max((a for a, _ in colors), default=left - 1) - left + 1,
            max((b for _, b in colors), default=top - 1) - top + 1)
        if x + size[0] > SHEET_WIDTH:
            x, y, row = 0, y + row + 1, 0
        cells.append((char, colors, x, y, left, top, size, (width + 1) * scale))
        x, row = x + size[0] + 1, max(row, size[1])
    sheet = Image.new("RGBA", (SHEET_WIDTH, y + row))
    chars = []
    for char, colors, x, y, left, top, size, advance in cells:
        for (a, b), color in colors.items():
            sheet.putpixel((x + a - left, y + b - top), color + (255,))
        # Schriften ohne Kleinbuchstaben zeigen dafür die großen.
        codes = {char} if char.lower() in glyphs else {char, char.lower()}
        for code in sorted(codes):
            chars.append(f"char id={ord(code)} x={x} y={y} width={size[0]} height={size[1]} "
                f"xoffset={left} yoffset={top + ABOVE * scale} xadvance={advance} page=0 chnl=15")
    sheet.save(OUT / f"{name}.png", optimize=True)
    (OUT / f"{name}.fnt").write_text("\n".join([
        f'info face="{name}" size={10 * scale} bold=0 italic=0 charset="" unicode=1 '
        "stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=0,0 outline=0",
        f"common lineHeight={(ABOVE + CAP + BELOW) * scale} base={(ABOVE + CAP) * scale} "
        f"scaleW={sheet.width} scaleH={sheet.height} pages=1 packed=0 "
        "alphaChnl=0 redChnl=0 greenChnl=0 blueChnl=0",
        f'page id=0 file="{name}.png"',
        f"chars count={len(chars)}", *chars, ""]), encoding="utf-8")


if __name__ == "__main__":
    write("font_meissel", parse(MEISSEL, 1), plain)
    quader = parse(QUADER, 2)
    write("font_quader", quader, plain)
    write("font_title", quader, stone(2, GOLD[1:]), 2)
    write("font_defeat", quader, stone(3, EMBERS), 3)
