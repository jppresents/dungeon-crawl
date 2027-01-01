#!/usr/bin/env python3
"""Berechnet die Kampfsounds (braucht numpy, scipy und soundfile).

Aufruf im Repo:
python3 tools/make_sounds.py spiel [Name ...]    die ausgesuchten Sounds nach game/assets/sounds/
python3 tools/make_sounds.py dungeon [Name ...]  Vorschläge für den Dungeon nach build/dungeon_sounds/,
                                                 anhören mit ./start.sh sounds
Mit Namen entstehen nur diese Sounds, etwa hit_hammer. Alle Regler erklärt docs/sound.md.

Alles entsteht hier aus Rauschen und Schwingungen, es gibt keine fremden Aufnahmen.

Waffen    Schwingende Körper: Klinge, Stein und Holz als Summe vieler gedämpfter
          Eigenschwingungen, der Schwung als Luftwirbel hinter der Schneide
Treffer   Schichten wie im Trailer: Knall, Körper, Tiefbass, Sättigung
Gegner    Rauschen durch wandernde, sehr schmale Spektren über einem Steinkörper

Jeder Klang hat drei Fassungen, damit sich im Kampf nichts wiederholt.
"""
import json
import os
import sys
import time
import wave
import zlib
from pathlib import Path

# Ein Kern genügt, der Laptop soll nebenher benutzbar bleiben.
for name in ("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS"):
    os.environ[name] = "1"

import numpy as np
from scipy.ndimage import gaussian_filter1d, maximum_filter1d, minimum_filter1d
from scipy.signal import butter, fftconvolve, istft, sosfilt, stft

SR = 44100
ROOT = Path(__file__).resolve().parent.parent
GAME = ROOT / "game" / "assets" / "sounds"
PROPOSALS = ROOT / "build" / "dungeon_sounds"
TAKES = 3

# windup und active wie in game/actors/player/weapons/*.tres.
# air: Tonlage des Schwungs in Hz. blade: Grundton der Klinge. stone: tiefste
# Schwingung des getroffenen Steins. contact: Dauer der Berührung in Sekunden.
WEAPONS = {
    "sword": dict(title="Schwert", windup=.06, active=.08, air=800, heft=.45,
                  blade=620, ring=.30, stone=340, contact=.0004, level=0),
    "daggers": dict(title="Dolche", windup=.03, active=.06, air=1500, heft=.12,
                    blade=1350, ring=.22, stone=620, contact=.0002, level=-4),
    "spear": dict(title="Speer", windup=.10, active=.08, air=640, heft=.35,
                  blade=900, ring=.14, stone=420, contact=.0004, level=-1),
    "hammer": dict(title="Kriegshammer", windup=.40, active=.10, air=250, heft=1.0,
                   blade=210, ring=.12, stone=95, contact=.0022, level=3),
    "scythe": dict(title="Sense", windup=.22, active=.16, air=520, heft=.6,
                   blade=430, ring=.38, stone=260, contact=.0005, level=1),
    "bow": dict(title="Bogen", windup=.20, active=.05, air=2100, heft=.25,
                blade=0, ring=0, stone=460, contact=.0005, level=-2),
    "crossbow": dict(title="Armbrust", windup=.15, active=.05, air=1500, heft=.7,
                     blade=0, ring=0, stone=210, contact=.0008, level=2),
}

# size: >1 größer und tiefer. bright: Höhenanteil. ring: Nachklingen der Klinge.
# sub: Tiefbass. room: Hallanteil. drive: Sättigung.
BASE = dict(size=1, bright=1, ring=1, sub=.5, room=.10, rt=.45, drive=1.2)
# Vom Projektinhaber ausgesucht.
BALANCED = BASE
DULL = BASE | dict(size=1.6, bright=.5, ring=.4, sub=.9)
RINGING = BASE | dict(size=.9, bright=1.3, ring=2.4, sub=.35, room=.16)
HARD = BASE | dict(size=.9, sub=.9, drive=3.4, room=.04, bright=1.4)
# Startwerte für den Zufall. Sie hängen nicht von den Reglern ab, damit ein geänderter
# Regler nur das ändert, wofür er da ist. Eine andere Zahl würfelt alle Fassungen neu.
SEEDS = dict(balanced=2463963570, dull=3252410118, ringing=2918807244, hard=933116793)

# Leuchten. tone und chord: Grundton und Vielfache. width: Breite der Bänder in Oktaven.
# fall: Tonhöhe beim Ausklingen. arcs: Knistern.
EMBER = dict(tone=170, chord=(1, 1.5, 2, 3, 4), width=.05, fall=-.5, arcs=.15)
CRYSTAL = dict(tone=740, chord=(1, 1.5, 2.25, 3.4, 5.1), width=.012, fall=-.05, arcs=.1)
UNDERTOW = dict(tone=95, chord=(1, 1.41, 2, 2.9, 4.3, 6), width=.09, fall=-1.2, arcs=.2)
# Gegner und Bosse, vom Projektinhaber ausgesucht. body: Anteil des Steinkörpers.
# glow: Anteil des Leuchtens. deep: größer und tiefer.
FOE = BASE | EMBER | dict(drive=1.6, deep=1, body=.8, glow=.8)
BOSS = BASE | EMBER | dict(drive=1.6, deep=1.6, body=1, glow=.8, room=.26, rt=1.0)

# Dungeon: vier Arten in je vier Stärken. Im Spiel ist zurzeit "Stein", "Ausgewogen".
# mech: Stein und Metall. chime: Glocken, note ist ihr Grundton in Hz.
STYLES = {
    "Stein": EMBER | dict(mech=1, glow=.2, chime=.12, note=392),
    "Glut": EMBER | dict(mech=.55, glow=1, chime=.25, note=330),
    "Kristall": CRYSTAL | dict(mech=.35, glow=.6, chime=.8, note=587),
    "Runen": UNDERTOW | dict(mech=.55, glow=.9, chime=.5, note=220),
}
# louder: Lautstärke in dB.
STRENGTHS = {
    "Dezent": dict(sub=.2, bright=.7, louder=-5),
    "Ausgewogen": {},
    "Kräftig": dict(sub=1.1, bright=1.25, drive=2.4, louder=2),
    "Hallend": dict(room=.36, rt=1.7),
}

DUNGEON_CHOICE = ("Stein", "Ausgewogen")


# --- Werkzeug ---

def samples(seconds):
    return int(seconds * SR)


def times(n):
    return np.arange(n) / SR


def norm(x):
    return x / (np.abs(x).max() + 1e-9)


def noise(rng, n):
    """Weißes Rauschen, links und rechts verschieden."""
    return rng.standard_normal((n, 2))


def band(x, low=None, high=None, order=2):
    if low and high:
        sos = butter(order, [low, high], "bandpass", fs=SR, output="sos")
    elif low:
        sos = butter(order, low, "highpass", fs=SR, output="sos")
    else:
        sos = butter(order, high, "lowpass", fs=SR, output="sos")
    return sosfilt(sos, x, axis=0)


def pan(x, place):
    """Setzt einen Monoklang zwischen links (-1) und rechts (1)."""
    angle = (place + 1) * np.pi / 4
    return np.outer(x, [np.cos(angle), np.sin(angle)]) * np.sqrt(2)


def place(target, x, at, gain=1.0):
    """Mischt x ab at Sekunden dazu. Was hinten übersteht, fällt weg."""
    start = max(0, samples(at))
    count = min(len(x), len(target) - start)
    if count > 0:
        target[start:start + count] += x[:count] * gain


def paint(rng, n, picture, window=1024):
    """Rauschen, dessen Spektrum sich über die Zeit formt.

    picture(t, f) liefert die Lautstärke für Zeiten t (Zeile) und Frequenzen f (Spalte).
    Weil jede Frequenz aus Rauschen entsteht, klingt nie ein nackter Ton heraus."""
    source = noise(rng, n).T
    f, t, spectrum = stft(source, SR, nperseg=window, noverlap=window * 3 // 4)
    spectrum *= picture(t[None, :], np.maximum(f, 20)[:, None])[None]
    _, x = istft(spectrum, SR, nperseg=window, noverlap=window * 3 // 4)
    x = x.T
    return x[:n] if len(x) >= n else np.pad(x, ((0, n - len(x)), (0, 0)))


def hump(f, center, octaves):
    """Glocke um eine Frequenz, Breite in Oktaven."""
    return np.exp(-.5 * (np.log2(f / center) / octaves) ** 2)


def modes(rng, n, freqs, decays, gains, contact):
    """Summe gedämpfter Eigenschwingungen, angestoßen von einer kurzen Berührung.

    Jede Schwingung ist doppelt und leicht verstimmt wie bei echten, nie ganz
    symmetrischen Körpern. Eine längere Berührung dämpft die Höhen."""
    t = times(n)
    out = np.zeros((n, 2))
    for f, decay, gain in zip(freqs, decays, gains):
        if not 25 < f < 17000:
            continue
        length = min(n, samples(decay * 7) + 1)
        fade = np.exp(-t[:length] / decay)
        for side in (0, 1):
            tone = np.sin(2 * np.pi * f * rng.uniform(.997, 1.003) * t[:length]
                          + rng.uniform(0, 2 * np.pi))
            out[:length, side] += gain * tone * fade
    pulse = np.hanning(max(3, samples(contact * 2) + 2))
    return fftconvolve(out, (pulse / pulse.sum())[:, None])[:n]


def stone(rng, n, low, bright=1.0, contact=.0004):
    """Stein: viele dichte Schwingungen, die fast sofort verklingen."""
    freqs = np.sort(low * 2 ** rng.uniform(0, 5.2, 46))
    freqs[0] = low
    decays = 1 / (22 + freqs * .035) * rng.uniform(.6, 1.4, len(freqs))
    gains = (freqs / low) ** (-.75 + .3 * (bright - 1)) * rng.uniform(.4, 1, len(freqs))
    return norm(modes(rng, n, freqs, decays, gains, contact))


def steel(rng, n, low, ring, contact=.0002):
    """Klinge: Biegeschwingungen eines freien Stabs, dazu dichte schwache Zwischentöne."""
    bar = low * np.array([1, 2.756, 5.404, 8.933, 13.34, 18.64])
    extra = low * 2 ** rng.uniform(.8, 4.4, 22)
    freqs = np.concatenate([bar * rng.uniform(.985, 1.015, 6), extra])
    decays = ring / (1 + freqs / 3500) * rng.uniform(.5, 1.1, len(freqs))
    gains = np.concatenate([[.35, .8, 1, .8, .55, .35], rng.uniform(.1, .45, 22)])
    return norm(modes(rng, n, freqs, decays, gains, contact))


def wood(rng, n, low, decay=.035):
    freqs = low * np.array([1, 1.58, 2.44, 3.1, 4.7, 6.9, 9.8]) * rng.uniform(.95, 1.05, 7)
    return norm(modes(rng, n, freqs, decay / (1 + freqs / 1800),
                      1 / np.arange(1, 8) ** .7, .0005))


def crack(rng, n, bright=1.0, length=.006):
    """Der allererste Moment: ein trockener Knall aus wenigen Millisekunden Rauschen."""
    x = noise(rng, n) * np.exp(-times(n) / length)[:, None]
    return norm(band(x, 900 * bright, min(15000, 9500 * bright)))


def thud(rng, n, high, low, decay):
    """Tiefbass, der beim Fallen leiser wird. Leichte Sättigung macht ihn auch auf
    kleinen Lautsprechern hörbar."""
    t = times(n)
    f = low + (high - low) * np.exp(-t / .022)
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / decay)
    body *= np.minimum(1, t / .0015)
    puff = band(noise(rng, n), 60, 420).mean(axis=1) * np.exp(-t / (decay * .5))
    return pan(norm(np.tanh(body * 2.2) + .5 * norm(puff)), 0)


_grains = {}


def grain_bank(low, high, metal):
    """Vorrat an Bruchstücken: kleine Steine oder Späne in allen Größen."""
    key = (low, high, metal)
    if key not in _grains:
        rng = np.random.default_rng(zlib.crc32(repr(key).encode()))
        bank = []
        for _ in range(48):
            f = low * (high / low) ** rng.random()
            if metal:
                n = samples(.12)
                bank.append(steel(rng, n, f, rng.uniform(.015, .05)).mean(axis=1))
            else:
                n = samples(min(.06, 14 / f + .012))
                x = stone(rng, n, f, 1.2, .3 / f).mean(axis=1)
                bank.append(x + .3 * crack(rng, n, 1, .0015).mean(axis=1))
        _grains[key] = [norm(x) for x in bank]
    return _grains[key]


def crumble(rng, n, count, density, low, high, metal=False, width=.7):
    """Streut count Bruchstücke nach der Verteilung density(Zufall) -> Sekunden."""
    bank = grain_bank(low, high, metal)
    out = np.zeros((n, 2))
    for _ in range(int(count)):
        x = bank[rng.integers(len(bank))]
        # Wenige laute, viele leise, wie bei echtem Geröll.
        place(out, pan(x, rng.uniform(-width, width)), density(rng), rng.pareto(2.2) * .4 + .06)
    return norm(np.tanh(out / (np.abs(out).max() + 1e-9) * 2))


def arcs(rng, n, rate, start, length):
    """Elektrisches Knistern: unregelmäßige winzige Entladungen."""
    out = np.zeros((n, 2))
    for _ in range(int(rate)):
        size = samples(rng.uniform(.001, .006))
        burst = rng.standard_normal(size) * np.exp(-np.linspace(0, 5, size))
        place(out, pan(burst, rng.uniform(-.8, .8)), start + rng.exponential(length),
              rng.pareto(2) * .4 + .1)
    return norm(band(out, 1800, 12000))


_rooms = {}


def room(x, amount, seconds):
    """Hall eines Steinraums, berechnet: frühe Echos und ein dunkler werdender Nachklang."""
    if amount <= 0:
        return x
    if seconds not in _rooms:
        rng = np.random.default_rng(7)
        n = samples(seconds)
        t = times(n)[:, None]
        tail = sum(norm(band(noise(rng, n), lo, hi)) * np.exp(-6.9 * t / (seconds * share)) * gain
                   for lo, hi, share, gain in
                   [(120, 500, 1, .8), (500, 2200, .8, 1), (2200, 8000, .45, .7)])
        tail *= np.minimum(1, t / .012)
        for _ in range(14):
            at = rng.uniform(.006, .05)
            place(tail, np.array([[rng.uniform(-1, 1), rng.uniform(-1, 1)]]), at, 3 * (1 - at * 12))
        _rooms[seconds] = tail / np.sqrt((tail ** 2).sum(axis=0))
    wet = fftconvolve(x, _rooms[seconds], axes=0)
    dry = np.pad(x, ((0, len(wet) - len(x)), (0, 0)))
    return dry + wet * amount * 1.6


def master(x, level, drive, highpass=38):
    """Sättigung, gleiche empfundene Lautstärke für alle Vorschläge, Begrenzer."""
    x = band(x, highpass)
    # Bass getrennt sättigen, sonst drückt er den Knall und die Höhen weg.
    x = norm(x)
    low = band(x, None, 160, 1)
    x = np.tanh(low * drive) / drive ** .7 + np.tanh((x - low) * drive * 1.4) / drive ** .5
    x += .45 * band(x, 2600, None, 1)
    # Näherung der Hörkurve: Bass zählt kaum, Mitten und Höhen voll.
    heard = band(x, 180, 9000, 1)
    power = fftconvolve((heard ** 2).mean(axis=1), np.ones(samples(.06)) / samples(.06))
    x = x * 10 ** ((-15 + level) / 20) / np.sqrt(power.max() + 1e-12)
    peak = maximum_filter1d(np.abs(x).max(axis=1), 220)
    gain = np.minimum(1, .92 / np.maximum(peak, 1e-9))
    x = x * gaussian_filter1d(minimum_filter1d(gain, 220), 40)[:, None]
    # Das stille Ende abschneiden und weich ausblenden.
    loud = np.nonzero(np.abs(x).max(axis=1) > .0015)[0]
    x = x[:loud[-1] + 1]
    fade = min(len(x), samples(.03))
    x[-fade:] *= np.linspace(1, 0, fade)[:, None] ** 2
    return np.clip(x, -.98, .98)


# --- Angriffe ---

def is_shot(w):
    return w["blade"] == 0


def strike_time(w):
    """Hier ist der Schwung am schnellsten, beim Schuss löst sich hier die Sehne."""
    return w["windup"] if is_shot(w) else w["windup"] + w["active"] * .4


def swing_speed(w, t):
    """Tempo der Schneide von 0 bis 1."""
    peak = strike_time(w)
    if is_shot(w):
        return np.where(t < peak, 0, np.exp(-(t - peak) / .07))
    rise = max(.035, w["windup"] * .38)
    fall = max(.045, w["active"] * .7)
    return np.exp(-.5 * ((t - peak) / np.where(t < peak, rise, fall)) ** 2)


def attack_length(w):
    return w["windup"] + w["active"] + .3


def flutter(rng, n, depth, speed=45):
    """Verwirbelte Luft ist nie gleichmäßig laut."""
    wobble = band(rng.standard_normal(n), None, speed)
    return np.maximum(0, 1 + depth * wobble / (wobble.std() + 1e-9))[:, None]


def air_physical(rng, w, p):
    """Wirbel lösen sich an jeder Stelle der Klinge mit einer Tonlage, die zum örtlichen
    Tempo passt (Strouhal). Außen schnell und hell, am Griff langsam und tief."""
    n = samples(attack_length(w))
    top = w["air"] / p["size"] ** .7

    def picture(t, f):
        v = swing_speed(w, t)
        total = 0
        for r in (.45, .6, .75, .88, 1):
            center = np.maximum(60, top * r * (.25 + .75 * v))
            total = total + (r * v) ** 2.4 * (hump(f, center, .28) + .35 * hump(f, center * 1.6, .9))
        hiss = v ** 4 * hump(f, 5200 * p["bright"] ** .5, .8) * .35 * p["bright"]
        return (total + hiss) * (f / 1000) ** -.25
    return norm(paint(rng, n, picture) * flutter(rng, n, .22))


def string(rng, w, p):
    """Sehne und Wurfarme: dumpfer Schlag, kurzes Schnarren, Holz. Vorher das Spannen."""
    heavy = w["windup"] < .2
    reload = 1.2 if heavy else 0
    n = samples(attack_length(w) + reload)
    out = np.zeros((n, 2))
    release = strike_time(w)
    m = samples(.35)
    t = times(m)
    base = (78 if heavy else 112) / p["size"] ** .4
    # Dichte Obertöne, die schnell von oben her verstummen, klingen nach Sehne, nicht nach Ton.
    twang = sum(np.sin(2 * np.pi * base * k * rng.uniform(.985, 1.015) * t + rng.uniform(0, 6)) / k ** .8
                * np.exp(-t * (9 + 5 * k)) for k in range(1, 22))
    place(out, pan(norm(twang), 0), release, .45)
    place(out, thud(rng, m, 190, base * .8, .05), release, .5 + .35 * heavy)
    place(out, wood(rng, m, 210 if heavy else 330), release, .55)
    place(out, crack(rng, m, p["bright"], .003), release, .3 + .3 * heavy)
    if heavy:
        # Die Falle klickt, bevor der Bolzen losfliegt, und später rastet der nächste ein.
        place(out, steel(rng, m, 1500, .02), .02, .13)
        place(out, wood(rng, m, 620, .012), .02, .13)
        for i in range(6):
            at = .55 + i * .085 + rng.uniform(-.008, .008)
            place(out, steel(rng, m, 1150 + 70 * i, .018), at, .06)
            place(out, wood(rng, m, 420 + 15 * i, .015), at, .13)
        place(out, wood(rng, m, 230, .03), 1.17, .3)
        place(out, steel(rng, m, 900, .035), 1.17, .11)
    else:
        # Knarzen: Holz und Sehne haften und rutschen, immer schneller.
        at = 0.0
        while at < w["windup"] - .02:
            place(out, wood(rng, m, rng.uniform(480, 560) * (1 + at), .008), at, .03 + .25 * at)
            at += rng.uniform(.6, 1.3) * (.022 - .06 * at)
    return out


def attack_physik(rng, w, p):
    air = air_physical(rng, w, p)
    if is_shot(w):
        out = string(rng, w, p)
        place(out, air, 0, .35)
        return out
    out = air
    if w["ring"] > .2 and p["ring"] > .8:
        # Die Klinge singt leise mit.
        m = samples(.4)
        song = steel(rng, m, w["blade"] * 1.5, .1 * p["ring"], .002)
        song *= np.minimum(1, times(m) / .05)[:, None]
        out = np.pad(out, ((0, samples(.15)), (0, 0)))
        place(out, song, strike_time(w) - .04, .035 * p["ring"])
    return out


def energy(rng, n, p, tone, loud, glide):
    """Akkord aus schmalen Rauschbändern. loud(t) formt die Lautstärke, glide(t) die Tonlage."""
    def picture(t, f):
        total = 0
        for i, ratio in enumerate(p["chord"]):
            center = np.clip(tone * ratio * 2 ** glide(t), 40, 15000)
            total = total + hump(f, center, p["width"] + 12 / center) / (i + 1) ** .5
        return total * loud(t)
    return norm(paint(rng, n, picture, 2048) * flutter(rng, n, .3, 28))


# --- Treffer ---

def hit_body(rng, w, p, n):
    """Grundlage fast aller Treffer: Knall, Stein, Klinge oder Pfeilschaft, Tiefbass."""
    out = np.zeros((n, 2))
    place(out, crack(rng, n, p["bright"], .003 + .004 * w["heft"]), 0, .55 * p["bright"])
    place(out, stone(rng, n, w["stone"] / p["size"], p["bright"], w["contact"] * p["size"]), 0, .9)
    place(out, thud(rng, n, 170 / p["size"] ** .5, (75 - 27 * w["heft"]) / p["size"] ** .3,
                    .05 + .09 * w["heft"]), 0, p["sub"] * (.14 + .9 * w["heft"]))
    if is_shot(w):
        # Der Schaft zittert nach.
        t = times(n)
        shaft = wood(rng, n, 190 if w["heft"] > .5 else 290, .09)
        shaft *= (.55 + .45 * np.cos(2 * np.pi * rng.uniform(34, 42) * t))[:, None]
        place(out, shaft, .001, .55)
        place(out, steel(rng, n, 1900, .03), 0, .18)
    else:
        blade = steel(rng, n, w["blade"], w["ring"] * p["ring"] * .55, .0001 / p["bright"])
        place(out, blade, .0005, .42 * min(1.6, p["ring"]) * (1 - .4 * w["heft"]))
    return out


def rubble(rng, w, p, n, amount):
    size = p["size"]
    return crumble(rng, n, amount * (14 + 50 * w["heft"]),
                   lambda r: .012 + r.exponential(.05 + .07 * w["heft"]), 420 / size, 3800 / size)


def hit_physik(rng, w, p):
    return hit_body(rng, w, p, samples(.75))


def hit_kino(rng, w, p, debris=False):
    """Trümmer prasseln nur, wenn etwas zerbricht."""
    n = samples(.9)
    out = np.tanh(hit_body(rng, w, p, n) * 1.6)
    t = times(n)[:, None]
    # Dicker Körper aus Rauschen, dessen Höhen zuerst verschwinden.
    body = paint(rng, n, lambda t, f: np.exp(-t * (11 + f / 160) / (.6 + w["heft"]))
                 * (f / 300) ** -.35 * (f > 110), 512)
    out += norm(body) * .75
    place(out, crack(rng, n, 1.3 * p["bright"], .004), 0, 1.0)
    # Ein zweiter, kleinerer Bruch kurz danach macht den Schlag größer.
    place(out, stone(rng, n, w["stone"] * 1.4 / p["size"], 1, .0004), .028 + .02 * w["heft"], .35)
    if debris:
        out += rubble(rng, w, p, n, 1.3) * .35
    # Kurzes Wegducken nach dem Knall lässt Bass und Trümmer nachdrücken.
    return out * (1 - .35 * np.exp(-((t - .02) / .009) ** 2))


# --- Zerfall und eigener Schaden ---

BREAK = dict(WEAPONS["hammer"], stone=170, heft=.75, blade=330, ring=.2, contact=.001)
WALL = dict(WEAPONS["hammer"], stone=140, heft=.9, blade=260, ring=.08, contact=.0016)


def kill(rng, p):
    """Eine Maschine zerfällt: Bruch, dann poltern die Teile zu Boden."""
    n = samples(1.25)
    out = np.zeros((n, 2))
    place(out, hit_kino(rng, BREAK, p, True), 0, .8)
    low, high = 260 / p["size"], 2600 / p["size"]
    out += crumble(rng, n, 110, lambda r: .03 + r.gamma(2, .11), low, high, False, .9) * .6
    at = .13
    for i in range(5):
        chunk = stone(rng, samples(.2), rng.uniform(150, 420) / p["size"], .9, .0008)
        place(out, pan(chunk.mean(axis=1), rng.uniform(-.6, .6)), at, .6 * .75 ** i)
        at += rng.uniform(.06, .13)
    return out


# Ausruf des Golems: ein sanftes "Au". mouth: Resonanzen des Mundraums vom Anfang zum Ende.
# glide: Verlauf der Tonhöhe, at: wann welcher Wert erreicht ist. fade: kleiner klingt
# früher ab.
AU = dict(mouth=((800, 1300, 2700), (420, 850, 2500)), glide=(1, 1.22, .85), at=(0, .35, 1),
          length=.2, fade=1.6)
CALLS = {
    "Original": AU,
    "Knapper": AU | dict(length=.16),
    "Flacher": AU | dict(glide=(1, 1.08, .93)),
    "Lebhafter": AU | dict(glide=(.92, 1.38, .8)),
    "Au-u": AU | dict(glide=(1, 1.22, .92, 1.1, .85), at=(0, .22, .5, .72, 1), length=.25, fade=2.4),
    "Verschluckt": AU | dict(fade=.8),
}
# pitch: Grundton in Hz. small: kleinerer Kopf, hellerer Klang. breath: Hauch.
# pure: 0 volle Stimme, 1 fast nur der Grundton.
HIGH = dict(pitch=425, small=1.24, breath=.06, pure=.55)
VOICES = {
    "Original": HIGH,
    "Noch höher": HIGH | dict(pitch=485, small=1.3),
    "Voller": HIGH | dict(pure=.25),
    "Runder": HIGH | dict(pure=.85),
}
HURT_CHOICE = ("Original", "Original")


def voice(rng, n, pitch, vowels, pure):
    """Stimme: Obertöne eines Grundtons, geformt von einem Mundraum, der sich bewegt.

    pitch: Grundton in Hz je Sample. vowels: drei Resonanzen in Hz je Sample."""
    phase = 2 * np.pi * np.cumsum(pitch) / SR
    x = np.zeros(n)
    for k in range(1, 24):
        f = k * pitch
        mouth = sum(gain / (1 + ((f - vowel) / width) ** 2)
                    for vowel, gain, width in zip(vowels, (1, .5, .15), (160, 190, 260)))
        # Der Grundton bleibt immer kräftig, das klingt rund statt quäkend.
        gain = (mouth + (.5 if k == 1 else .01)) / k ** .8 * (1 if k == 1 else (1 - pure) + .04)
        x += np.sin(k * phase + rng.uniform(0, 2 * np.pi)) * gain * np.clip((6500 - f) / 1500, 0, 1)
    return norm(x)


def call(rng, c, v):
    """Kurzer Ausruf, wenn der Golem Schaden nimmt."""
    length = c["length"] * rng.uniform(.92, 1.1)
    n = samples(length + .15)
    t = times(n)
    along = np.clip(t / length, 0, 1)
    turn = along * along * (3 - 2 * along)
    pitch = v["pitch"] * rng.uniform(.94, 1.07) * np.interp(turn, c["at"], c["glide"])
    vowels = [v["small"] * (a + (b - a) * turn) for a, b in zip(*c["mouth"])]
    # Weich herein und weich hinaus, ohne Knacken.
    loud = np.sin(np.pi / 2 * np.clip(t / .026, 0, 1)) ** 2 * np.cos(np.pi / 2 * along ** c["fade"]) ** 1.3
    x = voice(rng, n, pitch, vowels, v["pure"])
    air = paint(rng, n, lambda t, f: np.exp(-t / .05) * hump(f, 1300 * v["small"], .7), 256)
    return band((x[:, None] + norm(air) * v["breath"]) * loud[:, None], 150, 7000)


# --- Benommen ---

def daze(rng, n, low, ring):
    """Dröhnender Schädel: Metall klingt nach und kreist immer langsamer von Ohr zu Ohr."""
    t = times(n)
    turns = 2 * np.pi * np.cumsum(4 + 7 * np.exp(-t / .3)) / SR
    x = steel(rng, n, low, ring, .0015)
    x = band(x, None, 3200)
    return norm(x * (.6 + .4 * np.sin(turns[:, None] + [0, np.pi * .7])))


def crash(rng, p):
    """Gegner prallt im Ansturm gegen Wand oder Säule. Ohne Trümmer, die gehören zum Zerfall."""
    n = samples(1.2)
    out = np.zeros((n, 2))
    place(out, hit_kino(rng, WALL, p), 0, 1)
    # Der Körper schiebt nach: ein zweiter, dumpferer Stoß.
    place(out, stone(rng, n, 130, .7, .002), .055, .45)
    place(out, thud(rng, n, 110, 46, .1), .055, .35)
    place(out, daze(rng, n, 300, .5), .04, .30)
    return out


def stun(rng, p):
    """Der Golem selbst ist benommen. Klingt zusätzlich zu hurt."""
    n = samples(1.3)
    out = np.zeros((n, 2))
    place(out, wood(rng, n, 240, .05), 0, .6)
    place(out, thud(rng, n, 150, 62, .07), 0, .5)
    place(out, daze(rng, n, 440, .6), .02, .6)
    return out


# --- Ansturm ---

def rush(rng, p):
    """Langes Rauschen eines schweren Körpers in vollem Lauf. Länger als jeder Ansturm,
    das Spiel blendet es beim Aufprall aus."""
    length = 2.6
    n = samples(length)

    def speed(t):
        return 1 - np.exp(-t / .09)

    def picture(t, f):
        v = speed(t)
        # Der Luftzug schwankt langsam, sonst klänge er nach Föhn.
        sway = 1 + .16 * np.sin(2 * np.pi * 1.7 * t + 1) + .09 * np.sin(2 * np.pi * 4.3 * t)
        center = (170 + 430 * v) * sway / p["size"] ** .5
        wind = hump(f, center, .38) + .45 * hump(f, center * 2.3, .7)
        roar = 1.1 * hump(f, 105 / p["size"] ** .3, .6)
        hiss = .07 * p["bright"] * v ** 3 * hump(f, 4300, .8)
        return v ** 1.6 * (wind + roar + hiss) * (.85 + .15 * np.minimum(1, t / 1.2)) * (f / 500) ** -.6
    return norm(paint(rng, n, picture) * flutter(rng, n, .24, 26))


# --- Angriffe der Gegner ---

def gust(rng, n, air, active, p, rise=.03):
    """Luftzug eines Schlags, der sofort nach dem Start gipfelt."""
    w = dict(windup=rise, active=active, air=air / p["deep"] ** .6, blade=1)
    out = np.zeros((n, 2))
    place(out, air_physical(rng, w, p), 0)
    return out


def enemy_charge(rng, p):
    """Aufladen. Endet genau dann, wenn der Schlag kommt."""
    n = samples(CHARGE)
    out = energy(rng, n, p, p["tone"] / p["deep"], lambda t: (t / CHARGE) ** 2.5,
                 lambda t: -1.1 + 1.4 * t / CHARGE) * p["glow"]
    rumble = paint(rng, n, lambda t, f: (t / CHARGE) ** 2 * hump(f, 170 / p["deep"], .8))
    out += norm(rumble) * .5 * p["body"]
    for _ in range(int(50 * p["arcs"])):
        x = pan(rng.standard_normal(130) * np.exp(-np.linspace(0, 5, 130)), rng.uniform(-.7, .7))
        place(out, x, CHARGE * rng.power(3), .12)
    return out


def enemy_swing(rng, p):
    """Schwere Steinfaust oder Schild."""
    n = samples(.55)
    out = gust(rng, n, 330, .13, p)
    place(out, thud(rng, n, 120, 55 / p["deep"] ** .3, .08), .05, .45 * p["body"])
    out += energy(rng, n, p, p["tone"] * 1.3 / p["deep"],
                  lambda t: np.exp(-.5 * ((t - .07) / np.where(t < .07, .03, .1)) ** 2),
                  lambda t: .6 * np.exp(-((t - .07) / .08) ** 2) + p["fall"] * t) * p["glow"] * .7
    return out


def enemy_bite(rng, p):
    """Kleine Kiefer schnappen zu."""
    n = samples(.3)
    out = gust(rng, n, 1500, .05, p, .02) * .6
    for at in (.035, .055):
        place(out, stone(rng, n, 900 / p["deep"], 1.2, .0003), at, .55 * p["body"])
    out += energy(rng, n, p, p["tone"] * 2.6 / p["deep"], lambda t: np.exp(-((t - .04) / .035) ** 2),
                  lambda t: 5 * t) * p["glow"] * .5
    return out


def enemy_shot(rng, p):
    """Eine Energiekugel löst sich."""
    n = samples(.6)
    out = gust(rng, n, 1300, .1, p, .01) * .45
    place(out, crack(rng, n, 1, .005), 0, .5)
    place(out, thud(rng, n, 210, 70 / p["deep"] ** .3, .06), 0, .7 * p["body"])
    out += energy(rng, n, p, p["tone"] * 2 / p["deep"],
                  lambda t: np.exp(-t / .07) + .2 * np.exp(-t / .2),
                  lambda t: 1.3 * np.exp(-t / .05) + p["fall"] * t * 2) * p["glow"]
    out += arcs(rng, n, 60 * p["arcs"], 0, .05) * .5 * p["arcs"]
    return out


def enemy_lob(rng, p):
    """Mörser: dumpfer Abschuss aus einem hohlen Rohr, die Kugel steigt."""
    n = samples(.8)
    out = np.zeros((n, 2))
    place(out, thud(rng, n, 180, 52 / p["deep"] ** .3, .11), 0, p["body"])
    pipe = 150 / p["deep"] ** .5 * np.array([1, 2.02, 3.01, 4.05, 5.1])
    place(out, norm(modes(rng, n, pipe, .07 / np.arange(1, 6) ** .5, 1 / np.arange(1, 6) ** .8, .0015)),
          0, .55 * p["body"])
    place(out, crack(rng, n, .8, .008), 0, .4)
    out += energy(rng, n, p, p["tone"] * 1.4 / p["deep"],
                  lambda t: np.exp(-t / .2) * np.minimum(1, t / .015), lambda t: 1.2 * t) * p["glow"] * .8
    return out


def enemy_slam(rng, p):
    """Landung, Tritt oder Ausbruch aus dem Boden."""
    n = samples(.95)
    heavy = dict(WEAPONS["hammer"], stone=120, heft=.85, blade=200, ring=.05, contact=.002)
    body = hit_kino(rng, heavy, HARD | dict(size=p["deep"], bright=.8), True)
    out = np.zeros((n, 2))
    place(out, body, 0, .8 * p["body"])
    out += energy(rng, n, p, p["tone"] / p["deep"], lambda t: np.exp(-t / .16),
                  lambda t: .9 * np.exp(-t / .05) + p["fall"] * t) * p["glow"] * .8
    out += arcs(rng, n, 80 * p["arcs"], 0, .1) * .5 * p["arcs"]
    return out


def enemy_blast(rng, p):
    """Einschlag des Mörsers und Explosion des Kernsprengers."""
    n = samples(1.3)
    out = np.zeros((n, 2))
    place(out, crack(rng, n, 1, .012), 0, .8)
    place(out, thud(rng, n, 140, 38, .2), 0, 1.1 * p["body"] + .2)
    fire = paint(rng, n, lambda t, f: np.exp(-t * (5 + f / 260)) * (f / 300) ** -.45 * (f > 60), 512)
    out += np.tanh(norm(fire) * 3) * .7
    out += crumble(rng, n, 60, lambda r: .05 + r.gamma(2, .1), 300, 3200, False, .9) * .3 * p["body"]
    out += energy(rng, n, p, p["tone"] * 1.2 / p["deep"], lambda t: np.exp(-t / .25),
                  lambda t: 1.2 * np.exp(-t / .06) + p["fall"] * t) * p["glow"] * .8
    out += arcs(rng, n, 140 * p["arcs"], 0, .15) * .5 * p["arcs"]
    return out


def enemy_dash(rng, p):
    """Schneller Stoß des Umkreisers."""
    n = samples(.6)
    out = gust(rng, n, 950, .22, p, .02)
    out += energy(rng, n, p, p["tone"] * 1.8 / p["deep"],
                  lambda t: np.minimum(1, t / .02) * np.exp(-(t / .2) ** 2),
                  lambda t: 1.1 * np.exp(-t / .1)) * p["glow"] * .8
    place(out, thud(rng, n, 150, 65, .05), 0, .35 * p["body"])
    return out


def enemy_beam(rng, p):
    """Dauerstrahl. Länger als jeder Angriff, das Spiel blendet ihn aus."""
    length = 3.0
    n = samples(length)

    def loud(t):
        return np.minimum(1, t / .03) * (.75 + .5 * np.exp(-t / .12))
    out = energy(rng, n, p, p["tone"] * 1.5 / p["deep"], loud,
                 lambda t: .5 * np.exp(-t / .08) + .04 * np.sin(t * 9)) * p["glow"]
    heat = paint(rng, n, lambda t, f: loud(t) * (hump(f, 140 / p["deep"], .6) + .3 * hump(f, 2600, .9)))
    out += norm(heat * flutter(rng, n, .3, 30)) * .7 * p["body"]
    crackle = np.zeros((n, 2))
    for _ in range(int(110 * (.25 + p["arcs"]))):
        x = pan(rng.standard_normal(180) * np.exp(-np.linspace(0, 5, 180)), rng.uniform(-.8, .8))
        place(crackle, x, rng.uniform(0, length), rng.pareto(2) * .4 + .1)
    out += norm(band(crackle, 1800, 12000)) * .4
    place(out, crack(rng, samples(.1), 1, .008), 0, .5)
    return out


def enemy_summon(rng, p):
    """Bröckchen wirbeln zusammen, dann erscheint ein Splitterling."""
    n = samples(.9)
    out = energy(rng, n, p, p["tone"] * 1.6 / p["deep"],
                 lambda t: np.minimum(1, t / .05) * np.exp(-t / .28),
                 lambda t: 1.1 * np.minimum(1, t / .35)) * p["glow"]
    out += crumble(rng, n, 55, lambda r: .3 * r.power(2.5), 600, 4500, False, .9) * .55 * p["body"]
    place(out, stone(rng, samples(.2), 420 / p["deep"], 1, .0006), .3, .6 * p["body"])
    return out


def enemy_spawn(rng, p):
    """Teile fliegen zusammen und rasten ein."""
    n = samples(.95)
    out = crumble(rng, n, 45, lambda r: .62 * r.power(2.2), 350 / p["deep"], 2600 / p["deep"],
                  False, .9) * .6 * p["body"]
    out += energy(rng, n, p, p["tone"] / p["deep"], lambda t: np.minimum(1, t / .5) ** 2 * np.exp(
        -np.maximum(0, t - .6) / .08), lambda t: -.6 + t) * p["glow"] * .5
    place(out, stone(rng, samples(.3), 210 / p["deep"], .8, .001), .64, .7 * p["body"])
    place(out, thud(rng, samples(.3), 120, 60, .05), .64, .3)
    return out


def enemy_wake(rng, p):
    """Eine Statue bricht auf."""
    n = samples(.8)
    out = crumble(rng, n, 32, lambda r: .02 + r.exponential(.13), 500, 3400, False, .7) * .45
    for at in (0, .07, .16):
        place(out, stone(rng, samples(.3), rng.uniform(260, 420), 1, .0005), at, .5)
    out += energy(rng, n, p, p["tone"] * .8, lambda t: np.minimum(1, t / .2) * np.exp(-t / .3),
                  lambda t: -.5 + .9 * t) * p["glow"] * .6
    return out


def enemy_jump(rng, p):
    """Abstoßen vom Boden, dann Luft."""
    n = samples(.7)
    out = np.zeros((n, 2))
    place(out, stone(rng, samples(.3), 190 / p["deep"], .8, .001), 0, .5 * p["body"])
    place(out, thud(rng, samples(.3), 130, 60 / p["deep"] ** .3, .05), 0, .5)
    lift = paint(rng, n, lambda t, f: np.minimum(1, t / .06) * np.exp(-t / .2)
                 * hump(f, (300 + 900 * t) / p["deep"] ** .5, .5))
    out += norm(lift) * .7
    return out


def enemy_dig(rng, p):
    """Verschwindet im Boden: Mahlen und Rieseln."""
    n = samples(1.0)
    grind = paint(rng, n, lambda t, f: np.minimum(1, t / .08) * np.exp(-t / .35)
                  * (hump(f, 210 / p["deep"], .7) + .2 * hump(f, 1100, .8)))
    out = norm(grind * flutter(rng, n, .6, 16)) * .8
    out += crumble(rng, n, 70, lambda r: r.exponential(.25), 500, 3800, False, .8) * .45
    return out


def enemy_ward(rng, p):
    """Ein Schutzband spannt sich."""
    n = samples(.9)
    out = energy(rng, n, p, p["tone"] * 1.8, lambda t: np.minimum(1, t / .12) * np.exp(-t / .28),
                 lambda t: .5 * np.minimum(1, t / .25)) * p["glow"]
    place(out, bell(rng, samples(.8), 520, .16), .1, .12)
    return out


CHARGE = 1.2
# Lautstärke gegenüber einem Schwerttreffer, in dB.
ENEMY = dict(charge=(enemy_charge, -13), swing=(enemy_swing, -4), bite=(enemy_bite, -9),
             shot=(enemy_shot, -4), lob=(enemy_lob, -3), slam=(enemy_slam, 0), blast=(enemy_blast, 2),
             dash=(enemy_dash, -5), beam=(enemy_beam, -10),
             summon=(enemy_summon, -5), spawn=(enemy_spawn, -13), wake=(enemy_wake, -8),
             jump=(enemy_jump, -9), dig=(enemy_dig, -12), ward=(enemy_ward, -14))
# Das macht kein Boss.
NEVER_BOSS = ("bite", "wake", "ward")


# --- Spieler ---

def roll(rng, p):
    """Steinkörper rollt sich ab, leise und weich."""
    n = samples(.45)
    out = norm(paint(rng, n, lambda t, f: np.exp(-((t - .09) / .075) ** 2)
                     * hump(f, 330 + 500 * np.exp(-((t - .09) / .06) ** 2), .55))) * .6
    for at, gain in ((.03, .3), (.1, .22), (.19, .4)):
        place(out, stone(rng, samples(.2), rng.uniform(230, 330), .5, .0014), at, gain)
    return out


def footstep(weight):
    def make(rng, p):
        """Nur ein weicher Luftstoß. Ohne Stein, Bass und Knall, sonst fällt jeder Schritt
        auf. Er schwillt aus völliger Stille an und wieder ab, jeder Sprung wäre ein Klick."""
        n = samples(.15)
        x = paint(rng, n, lambda t, f: hump(f, 330 / weight ** .5, .6) * (f > 120))
        return band(x, None, 900) * np.hanning(n)[:, None] ** 1.5
    return make


def death(rng, p):
    """Der Golem zerfällt, zuletzt verlischt sein Kern."""
    n = samples(1.9)
    out = np.zeros((n, 2))
    place(out, kill(rng, p | dict(size=1.15)), 0, .9)
    out += energy(rng, n, FOE, 260, lambda t: np.minimum(1, t / .05) * np.exp(-t / .5),
                  lambda t: -1.6 * t) * .5
    at = .55
    for i in range(4):
        place(out, stone(rng, samples(.2), rng.uniform(260, 520), .7, .0008), at, .3 * .7 ** i)
        at += rng.uniform(.09, .2)
    return out


def plink(rng, p):
    """Pfeilspitze an der Mauer, der Schaft fällt."""
    n = samples(.5)
    out = np.zeros((n, 2))
    place(out, steel(rng, n, 2300, .06, .0002), 0, .5)
    place(out, stone(rng, n, 900, 1, .0003), 0, .45)
    place(out, wood(rng, n, 520, .03), .004, .4)
    place(out, wood(rng, n, 640, .02), rng.uniform(.17, .22), .16)
    return out


def power(rng, p):
    """Eine Stufe der Spezialfähigkeit ist geladen: kurzes Aufglühen mit zwei Glocken."""
    n = samples(.9)
    out = energy(rng, n, p | EMBER, 330, lambda t: np.minimum(1, t / .08) * np.exp(-t / .18), lambda t: .8 * t) * .5
    return out + chimes(rng, n, dict(note=392, chime=.6), [(.03, 7), (.12, 12)], .35)


def special(rng, p):
    """Die Spezialfähigkeit bricht los. Die Waffe selbst klingt zusätzlich."""
    n = samples(.9)
    out = energy(rng, n, p | EMBER, 220, lambda t: np.minimum(1, t / .04) * np.exp(-t / .2), lambda t: 1.2 * np.minimum(1, t / .25))
    place(out, thud(rng, n, 150, 55, .09), 0, .6)
    return out


# --- Menü ---

def click(rng, p):
    """Eine kleine Steintaste rastet ein."""
    n = samples(.25)
    out = stone(rng, n, 520, .7, .0007) * .6
    place(out, thud(rng, n, 190, 95, .025), 0, .5)
    place(out, stone(rng, n, 760, .8, .0004), .035, .3)
    place(out, bell(rng, n, 660, .05), .03, .12)
    return out


def fold(opening):
    def make(rng, p):
        """Der Luftzug des Ansturms, kurz: aufwärts beim Ausklappen, abwärts beim Einklappen."""
        n = samples(.5)

        def picture(t, f):
            v = np.exp(-.5 * ((t - .15) / np.where(t < .15, .055, .085)) ** 2)
            way = np.clip(t / .32, 0, 1)
            center = 230 * 2 ** (1.5 * (way if opening else 1 - way))
            return v * (hump(f, center, .38) + .45 * hump(f, center * 2.3, .7)) * (f / 500) ** -.6
        return norm(paint(rng, n, picture) * flutter(rng, n, .15, 26))
    return make


# --- Dungeon ---

def bell(rng, n, note, decay):
    """Weiche Glocke aus Glas und Metall, leicht verstimmt."""
    k = np.arange(1, 7)
    x = modes(rng, n, note * np.array([1, 2.003, 3.01, 4.12, 5.43, 6.79]),
              decay / k ** .8, np.array([1, .5, .32, .2, .12, .07]), .001)
    return norm(x * np.minimum(1, times(n) / .004)[:, None])


def chimes(rng, n, p, notes, decay):
    """notes: Paare aus Sekunde und Halbtönen über dem Grundton."""
    out = np.zeros((n, 2))
    for at, step in notes:
        place(out, bell(rng, n, p["note"] * 2 ** (step / 12), decay), at)
    return norm(out) * p["chime"]


def glowing(rng, n, p, pitch, loud, glide):
    return energy(rng, n, p, p["tone"] * pitch, loud, glide) * p["glow"]


def slab(rng, n, p, low, at, gain):
    """Schwerer Stein setzt auf."""
    out = np.zeros((n, 2))
    place(out, stone(rng, n, low, p["bright"], .0014), at, gain * p["mech"])
    place(out, thud(rng, n, 130, 52, .09), at, gain * p["sub"])
    return out


def scrape(rng, n, p, start, length, center):
    """Stein schleift über Stein."""
    x = paint(rng, n, lambda t, f: np.clip((t - start) / .04, 0, 1) * np.clip((start + length - t) / .05, 0, 1)
              * (hump(f, center, .8) + .25 * hump(f, center * 5, .8)))
    return norm(x * flutter(rng, n, .5, 30)) * p["mech"]


def dungeon_swap(rng, p):
    n = samples(.8)
    out = np.zeros((n, 2))
    place(out, wood(rng, n, 260, .03), 0, .4 * p["mech"])
    draw = steel(rng, n, 1500, .16, .0006) * np.minimum(1, times(n) / .05)[:, None]
    place(out, draw, .05, .3)
    out += scrape(rng, n, p, .02, .12, 1900) * .25
    out += glowing(rng, n, p, 2, lambda t: np.minimum(1, t / .08) * np.exp(-t / .14), lambda t: t) * .5
    return out + chimes(rng, n, p, [(.1, 12)], .25) * .5


def dungeon_gate_close(rng, p):
    n = samples(1.1)
    out = scrape(rng, n, p, 0, .2, 420) * .4
    out += slab(rng, n, p, 150, .2, 1)
    place(out, steel(rng, n, 520, .12), .2, .22 * p["mech"])
    out += glowing(rng, n, p, 1.4, lambda t: np.minimum(1, t / .2) ** 2 * np.exp(-np.maximum(0, t - .2) / .2),
                   lambda t: .7 - 1.2 * np.minimum(1, t / .3)) * .8
    return out + chimes(rng, n, p, [(.2, -5), (.2, -12)], .3) * .7


def dungeon_gate_open(rng, p):
    n = samples(1.1)
    out = slab(rng, n, p, 240, 0, .45)
    out += scrape(rng, n, p, .04, .38, 520) * .4
    out += glowing(rng, n, p, 1.2, lambda t: np.minimum(1, t / .03) * np.exp(-t / .3), lambda t: 1.3 * t) * .8
    return out + chimes(rng, n, p, [(.04, 0), (.15, 7)], .35) * .7


def dungeon_unlock(rng, p):
    n = samples(1.4)
    out = np.zeros((n, 2))
    for at, low in ((0, 1300), (.11, 1050)):
        place(out, steel(rng, n, low, .03), at, .3)
        place(out, wood(rng, n, low / 3, .012), at, .3)
    out += slab(rng, n, p, 180, .26, .9)
    out += scrape(rng, n, p, .34, .4, 380) * .35
    out += glowing(rng, n, p, 1.5, lambda t: np.clip((t - .24) / .04, 0, 1) * np.exp(-np.maximum(0, t - .28) / .35),
                   lambda t: np.maximum(0, t - .26)) * .8
    return out + chimes(rng, n, p, [(.28, 0), (.4, 7), (.52, 12)], .5) * .9


def dungeon_key(rng, p):
    n = samples(1.2)
    out = crumble(rng, n, 9, lambda r: r.uniform(0, .16), 1800, 5200, True, .5) * .3
    out += glowing(rng, n, p, 2.5, lambda t: np.minimum(1, t / .03) * np.exp(-t / .25), lambda t: .8 * t) * .5
    # Auch die steinerne Fassung braucht hier etwas Klang.
    return out + chimes(rng, n, p | dict(chime=max(.4, p["chime"])), [(.02, 7), (.12, 12), (.22, 19)], .45)


def dungeon_heal(rng, p):
    n = samples(1.4)
    out = glowing(rng, n, p, 1.5, lambda t: np.minimum(1, t / .15) * np.exp(-t / .4), lambda t: .6 * np.minimum(1, t / .5))
    out += norm(paint(rng, n, lambda t, f: np.exp(-((t - .18) / .13) ** 2) * hump(f, 300 + 700 * t, .6))) * .4
    return out + chimes(rng, n, p | dict(chime=max(.3, p["chime"])), [(.05, 0), (.13, 4), (.21, 7)], .6) * .8


def dungeon_wave(rng, p):
    n = samples(1.5)
    out = glowing(rng, n, p, .8, lambda t: np.minimum(1, t / .4) ** 2 * np.exp(-np.maximum(0, t - .4) / .3),
                  lambda t: -.7 + 1.2 * np.minimum(1, t / .4))
    out += slab(rng, n, p, 110, .4, .9)
    out += crumble(rng, n, 18, lambda r: .42 + r.exponential(.12), 350, 2200) * .25 * p["mech"]
    return out + chimes(rng, n, p, [(.4, -12), (.4, -11)], .6) * .7


def dungeon_cleared(rng, p):
    n = samples(2.0)
    out = slab(rng, n, p, 170, 0, .6)
    out += glowing(rng, n, p, 1.2, lambda t: np.minimum(1, t / .1) * np.exp(-t / .6), lambda t: .25 * np.minimum(1, t)) * .8
    return out + chimes(rng, n, p | dict(chime=max(.35, p["chime"])), [(.05, 0), (.17, 7), (.29, 12), (.29, 16)], .9)


def dungeon_portal(rng, p):
    n = samples(2.4)
    out = glowing(rng, n, p, 1, lambda t: np.minimum(1, t / .9) ** 1.6 * np.exp(-np.maximum(0, t - .9) / .45),
                  lambda t: -1 + 1.3 * np.minimum(1, t / .9))
    whirl = paint(rng, n, lambda t, f: np.minimum(1, t / .9) * np.exp(-np.maximum(0, t - .9) / .4)
                  * hump(f, 420 * 2 ** (.4 * np.sin(2 * np.pi * 2.2 * t)), .4))
    out += norm(whirl) * .5
    out += slab(rng, n, p, 140, .9, .5)
    return out + chimes(rng, n, p, [(.9, 0), (.98, 7), (1.06, 14)], .9) * .8


def dungeon_teleport_out(rng, p):
    """Der Golem löst sich in 0,7 Sekunden auf."""
    n = samples(1.1)
    out = glowing(rng, n, p, 1.3, lambda t: np.minimum(1, t / .5) ** 1.3 * np.exp(-np.maximum(0, t - .55) / .1),
                  lambda t: 2.2 * np.minimum(1, t / .7) ** 1.5)
    out += norm(paint(rng, n, lambda t, f: np.minimum(1, t / .55) ** 2 * np.exp(-np.maximum(0, t - .6) / .07)
                      * hump(f, 300 * 2 ** (3 * np.minimum(1, t / .7)), .5))) * .5
    out += crumble(rng, n, 50, lambda r: .7 * r.random(), 1500, 6500, p["chime"] > .4, .9) * .22
    return out + chimes(rng, n, p, [(.1 * i, 5 * i) for i in range(6)], .2) * .4


def dungeon_teleport_in(rng, p):
    """Und setzt sich wieder zusammen."""
    n = samples(1.3)
    out = glowing(rng, n, p, 1.3, lambda t: np.minimum(1, t / .04) * np.exp(-t / .35),
                  lambda t: 2 * np.exp(-t / .22))
    out += crumble(rng, n, 45, lambda r: .62 * r.power(1.6), 900, 4500, p["chime"] > .4, .9) * .25
    out += slab(rng, n, p, 260, .66, .6)
    return out + chimes(rng, n, p, [(.12 * i, 24 - 6 * i) for i in range(5)], .25) * .4


DUNGEON = dict(swap=(dungeon_swap, -10), gate_close=(dungeon_gate_close, -4),
               gate_open=(dungeon_gate_open, -7), unlock=(dungeon_unlock, -5), key=(dungeon_key, -8),
               heal=(dungeon_heal, -8), wave=(dungeon_wave, -5), cleared=(dungeon_cleared, -5),
               portal=(dungeon_portal, -6), teleport_out=(dungeon_teleport_out, -6),
               teleport_in=(dungeon_teleport_in, -6))


# --- Alles zusammen ---

def finish(x, p, level, wet=1.0):
    return master(norm(room(norm(x), p["room"] * wet, p["rt"])), level, p["drive"])


def generator(*key):
    """Gleicher Name, gleicher Klang."""
    return np.random.default_rng(zlib.crc32(" ".join(map(str, key)).encode()))


def seeded(style, name, take):
    return np.random.default_rng(zlib.crc32(f"{name} {take}".encode(), SEEDS[style]))


def weapon_sound(kind, name, take):
    """attack: Schwung oder Schuss. hit: Treffer. block: prallt ab."""
    w = dict(WEAPONS[name])
    swing = ("dull", DULL) if name == "crossbow" else ("balanced", BALANCED)
    style, p, make = dict(attack=(*swing, attack_physik), hit=("hard", HARD, hit_kino),
                          block=("ringing", RINGING, hit_physik))[kind]
    rng = seeded(style, f"{'attack' if kind == 'attack' else 'hit'}_{name}", take)
    # Jede Fassung fällt etwas größer oder kleiner aus.
    for key in ("air", "blade", "stone"):
        w[key] *= rng.uniform(.93, 1.07)
    level = w["level"]
    if kind == "attack":
        # Schwünge bleiben hinter den Treffern zurück, Schüsse etwas weniger.
        return finish(make(rng, w, p), p, level * .7 - (4 if is_shot(w) else 7), .5)
    return finish(make(rng, w, p), p, level)


# Klang, Regler, Lautstärke gegenüber einem Schwerttreffer in dB.
CALL = BASE | dict(room=.05, rt=.3, drive=1)
EVENTS = dict(kill=(kill, HARD, 2), hurt=(lambda rng, p: call(rng, CALLS[HURT_CHOICE[0]], VOICES[HURT_CHOICE[1]]), CALL, 0), crash=(crash, HARD, 2),
              stun=(stun, BASE | dict(room=.14), -4), rush=(rush, BASE | dict(size=1.2), -6),
              roll=(roll, BASE, -14), step=(footstep(1), BASE | dict(room=0), -32), run=(footstep(1.4), BASE | dict(room=0), -30),
              death=(death, HARD, 2), plink=(plink, BASE, -11), power=(power, BASE, -8), special=(special, BASE, -6), click=(click, BASE | dict(room=.05), -9),
              menu_open=(fold(True), BASE, -11), menu_close=(fold(False), BASE, -11))


def event_sound(name, take):
    make, p, level = EVENTS[name]
    return finish(make(seeded("hard", name, take), p), p, level)


def enemy_sound(who, name, take):
    make, level = ENEMY[name]
    p = dict(enemy=FOE, boss=BOSS)[who]
    rng = generator("Glut", dict(enemy=2, boss=4)[who], name, take)
    return finish(make(rng, p), p, level, 0 if name == "charge" else 1)


def dungeon_sound(title, strength, name, take):
    make, level = DUNGEON[name]
    p = BASE | dict(drive=1.5, room=.16, rt=.8, louder=0) | STYLES[title] | STRENGTHS[strength]
    return finish(make(generator(title, name, take), p), p, level + p["louder"])


def pick(names, wanted):
    """Alle Namen oder nur die gewünschten."""
    unknown = set(wanted) - set(names)
    if unknown:
        sys.exit(f"Unbekannt: {', '.join(sorted(unknown))}. Möglich: {', '.join(names)}")
    return [name for name in names if not wanted or name in wanted]


def make_game(wanted):
    import soundfile
    GAME.mkdir(parents=True, exist_ok=True)
    makers = {f"{kind}_{weapon}": (weapon_sound, kind, weapon)
              for weapon in WEAPONS for kind in ("attack", "hit", "block")}
    makers |= {name: (event_sound, name) for name in EVENTS}
    makers |= {f"{who}_{name}": (enemy_sound, who, name) for who in ("enemy", "boss") for name in ENEMY
               if who == "enemy" or name not in NEVER_BOSS}
    makers |= {f"dungeon_{name}": (dungeon_sound, *DUNGEON_CHOICE, name) for name in DUNGEON}
    for name in pick(list(makers), wanted):
        make, *key = makers[name]
        for take in range(1, TAKES + 1):
            soundfile.write(GAME / f"{name}_{take}.ogg", make(*key, take), SR, format="OGG", subtype="VORBIS")


def write_wav(path, x):
    with wave.open(str(path), "wb") as file:
        file.setnchannels(2)
        file.setsampwidth(2)
        file.setframerate(SR)
        file.writeframes((x * 32767).astype("<i2").tobytes())


def make_calls(_wanted):
    """Ausrufe bei Schaden: jede Art in jeder Stimme, sonst mit denselben Zufallswerten."""
    folder = PROPOSALS.parent / "calls"
    for i, title in enumerate(CALLS, 1):
        for j, who in enumerate(VOICES, 1):
            (folder / str(i) / str(j)).mkdir(parents=True, exist_ok=True)
            for take in range(1, TAKES + 1):
                x = finish(call(seeded("hard", "hurt", take), CALLS[title], VOICES[who]), CALL, 0)
                write_wav(folder / str(i) / str(j) / f"{take}.wav", x)
    (folder / "index.json").write_text(json.dumps(dict(calls=list(CALLS), voices=list(VOICES)), ensure_ascii=False),
                                       encoding="utf-8")


def make_dungeon(wanted):
    chosen = pick(list(DUNGEON), wanted)
    started = time.time()
    for i, title in enumerate(STYLES, 1):
        for j, strength in enumerate(STRENGTHS, 1):
            folder = PROPOSALS / str(i) / str(j)
            folder.mkdir(parents=True, exist_ok=True)
            for name in chosen:
                for take in range(1, TAKES + 1):
                    x = dungeon_sound(title, strength, name, take)
                    write_wav(folder / f"{name}_{take}.wav", x)
        print(f"{title} fertig nach {time.time() - started:.0f} s", flush=True)
    if wanted and not (PROPOSALS / "index.json").exists():
        return
    # Zuletzt, daran erkennt start.sh, dass alles da ist.
    index = [dict(title=title, variations=list(STRENGTHS)) for title in STYLES]
    (PROPOSALS / "index.json").write_text(json.dumps(index, ensure_ascii=False), encoding="utf-8")


def main():
    jobs = dict(spiel=make_game, dungeon=make_dungeon, ouch=make_calls)
    if len(sys.argv) < 2 or sys.argv[1] not in jobs:
        sys.exit(f"Aufruf: python3 tools/make_sounds.py {'|'.join(jobs)} [Name ...]")
    try:
        os.nice(10)
    except OSError:
        pass
    jobs[sys.argv[1]](sys.argv[2:])


if __name__ == "__main__":
    main()
