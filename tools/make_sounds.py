#!/usr/bin/env python3
"""Berechnet Vorschläge für die Kampfsounds nach build/sounds/ (braucht numpy und scipy).

Aufruf im Repo: python3 tools/make_sounds.py [Technik ...]
Anhören: ./start.sh sounds

Alles entsteht hier aus Rauschen und Schwingungen, es gibt keine fremden Aufnahmen.
Fünf Techniken, jede mit vier Variationen:

physik    Schwingende Körper: Klinge, Stein und Holz als Summe vieler gedämpfter
          Eigenschwingungen, der Schwung als Luftwirbel hinter der Schneide
koerner   Hunderte winzige Bruchstücke ergeben Geröll, Sand, Splitter oder Späne
kino      Schichten wie im Trailer: Knall, Körper, Tiefbass, Raum, Sättigung
energie   Rauschen durch wandernde, sehr schmale Spektren: Glut, Funken, Kristall, Sog
mischung  Kombinationen daraus

Je Waffe gibt es Angriff und Treffer, dazu Zerfall (kill) und eigenen Schaden (hurt).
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
OUT = Path(__file__).resolve().parent.parent / "build" / "sounds"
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
# sub: Tiefbass. debris: Bruchstücke. room: Hallanteil. drive: Sättigung.
BASE = dict(size=1, bright=1, ring=1, sub=.5, debris=.4, room=.10, rt=.45, drive=1.2)
TECHNIQUES = {
    "physik": ("Physik", {
        "Ausgewogen": {},
        "Schwer und dumpf": dict(size=1.6, bright=.5, ring=.4, sub=.9, debris=.5),
        "Klingender Stahl": dict(size=.9, bright=1.3, ring=2.4, sub=.35, debris=.25, room=.16),
        "Trocken und knackig": dict(size=.85, bright=1.4, ring=.25, sub=.6, debris=.3, room=.03),
    }),
    "koerner": ("Körner", {
        "Geröll": dict(grain=(180, 1500), density=1.0, spread=.30, sub=.7),
        "Sand": dict(grain=(1500, 7000), density=3.0, spread=.22, sub=.5),
        "Splitter": dict(grain=(700, 5200), density=1.1, spread=.16, sub=.45, room=.14),
        "Metallspäne": dict(grain=(900, 6500), density=.7, spread=.26, sub=.45, metal=1, room=.14),
    }),
    "kino": ("Kino", {
        "Wuchtig": dict(sub=1.1, drive=2.2, room=.16, rt=.6),
        "Donner": dict(size=1.7, sub=1.5, drive=3.0, room=.28, rt=1.1, bright=.7),
        "Hart und eng": dict(size=.9, sub=.9, drive=3.4, room=.04, bright=1.4),
        "Große Halle": dict(size=1.2, sub=.9, drive=1.6, room=.42, rt=1.5, ring=1.5),
    }),
    "energie": ("Energie", {
        "Glut": dict(tone=170, chord=(1, 1.5, 2, 3, 4), width=.05, fall=-.5, arcs=.15, sub=.7),
        "Funken": dict(tone=420, chord=(1, 2.1, 3.3, 5.2), width=.12, fall=-.9, arcs=1.0, sub=.5),
        "Kristall": dict(tone=740, chord=(1, 1.5, 2.25, 3.4, 5.1), width=.012, fall=-.05,
                         arcs=.1, room=.3, rt=1.1, sub=.4),
        "Sog": dict(tone=95, chord=(1, 1.41, 2, 2.9, 4.3, 6), width=.09, fall=-1.2, arcs=.2,
                    size=1.4, room=.22, rt=.9, sub=1.1),
    }),
    # Anteile der vier Techniken mit der Nummer ihrer Variation.
    "mischung": ("Mischung", {
        "Stahl und Geröll": dict(mix=[("physik", 0, 1), ("koerner", 0, .6)]),
        "Kino mit Biss": dict(mix=[("kino", 0, 1), ("physik", 3, .55), ("koerner", 2, .35)]),
        "Stahl mit Glut": dict(mix=[("physik", 0, 1), ("energie", 0, .5), ("koerner", 0, .25)]),
        "Alles zusammen": dict(mix=[("kino", 0, .8), ("physik", 2, .55), ("koerner", 0, .4),
                                    ("energie", 0, .35)]),
    }),
}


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


def attack_koerner(rng, w, p):
    """Der Schwung besteht aus vielen kurzen Luftstößen und mitgerissenen Bröckchen."""
    n = samples(attack_length(w))
    out = np.zeros((n, 2))
    base = air_physical(rng, w, BASE | dict(bright=.8))
    t = times(n)
    chance = swing_speed(w, t) ** 2
    chance /= chance.sum()
    starts = rng.choice(n, int(130 * (1 + w["heft"])), p=chance)
    for start in starts:
        size = samples(rng.uniform(.008, .03))
        source = rng.integers(0, max(1, n - size))
        piece = base[np.clip(np.arange(size) + int(start * .8 + source * .2), 0, n - 1)]
        place(out, piece * np.hanning(size)[:, None], start / SR - size / SR / 2, rng.uniform(.3, 1))
    out = norm(out)
    low, high = p["grain"]
    peak = strike_time(w)
    grit = crumble(rng, n, 26 * p["density"] * (1 + w["heft"]),
                   lambda r: peak + r.normal(0, .035) + r.exponential(.03),
                   low * 1.5, high * 1.3, bool(p.get("metal")))
    out += grit * .22
    if is_shot(w):
        shot = string(rng, w, p)
        place(shot, out, 0, .4)
        return shot
    return out


def attack_kino(rng, w, p):
    """Drei Schwünge übereinander, die kurz nacheinander gipfeln, mit Druckwelle."""
    air = air_physical(rng, w, p)
    n = len(air)
    peak = strike_time(w)

    def picture(t, f):
        v = swing_speed(w, t)
        roar = v ** 1.5 * hump(f, (130 + 260 * v) / p["size"] ** .5, .7) * (1 + w["heft"])
        tear = swing_speed(w, t - .012) ** 5 * hump(f, 3200 * p["bright"], .7) * .5
        return roar + tear
    out = air * .8 + norm(paint(rng, n, picture)) * .9
    boom = thud(rng, samples(.3), 120, 48 / p["size"] ** .3, .09)
    place(out, boom, peak, .3 * w["heft"] * p["sub"])
    if is_shot(w):
        shot = string(rng, w, p)
        place(shot, out, 0, .4)
        place(shot, crack(rng, samples(.1), 1.2, .01), peak, .3)
        return shot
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


def attack_energie(rng, w, p):
    n = samples(attack_length(w) + .1)
    pitch = p["tone"] * (w["air"] / 700) ** .45
    glow = energy(rng, n, p, pitch, lambda t: swing_speed(w, t) ** 1.3 + .12 * swing_speed(w, t - .1),
                  lambda t: .7 * swing_speed(w, t) + p["fall"] * .3)
    out = glow * .75
    place(out, air_physical(rng, w, BASE | dict(size=p["size"])), 0, .6)
    peak = strike_time(w)
    out += arcs(rng, n, 60 * p["arcs"], peak - .03, .06) * .5 * p["arcs"]
    if is_shot(w):
        shot = string(rng, w, p)
        place(shot, out, 0, .6)
        return shot
    return out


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
    n = samples(.75)
    out = hit_body(rng, w, p, n)
    return out + rubble(rng, w, p, n, 1) * p["debris"] * .7


def hit_koerner(rng, w, p):
    n = samples(.8)
    low, high = p["grain"]
    scale = (w["stone"] / 340) ** .35
    spread = p["spread"] * (.5 + .8 * w["heft"])
    metal = bool(p.get("metal"))
    # Der Aufprall ist eine sehr dichte Wolke, danach prasselt es aus.
    burst = crumble(rng, n, 120 * p["density"], lambda r: abs(r.normal(0, .004)),
                    low * scale, high * scale, metal, .4)
    fall = crumble(rng, n, 90 * p["density"] * (.6 + w["heft"]), lambda r: .008 + r.exponential(spread * .45),
                   low * scale, high * scale, metal, .9)
    out = burst + fall * .6
    place(out, crack(rng, n, 1.1, .003), 0, .4)
    place(out, thud(rng, n, 160, 72 - 25 * w["heft"], .05 + .08 * w["heft"]), 0,
          p["sub"] * (.2 + .9 * w["heft"]))
    place(out, stone(rng, n, w["stone"], 1, w["contact"]), 0, .45)
    return out


def hit_kino(rng, w, p):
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
    out += rubble(rng, w, p, n, 1.3) * .35
    # Kurzes Wegducken nach dem Knall lässt Bass und Trümmer nachdrücken.
    return out * (1 - .35 * np.exp(-((t - .02) / .009) ** 2))


def hit_energie(rng, w, p):
    n = samples(.9)
    length = .07 + .11 * w["heft"]
    pitch = p["tone"] * (w["stone"] / 340) ** .3
    glow = energy(rng, n, p, pitch, lambda t: np.exp(-t / length) + .15 * np.exp(-t / (length * 3)),
                  lambda t: .9 * np.exp(-t / .03) + p["fall"] * np.minimum(1, t / .3))
    # Unter dem Leuchten bleibt ein echter Aufprall, sonst fehlt die Wucht.
    out = hit_body(rng, w, BASE | dict(size=p["size"], ring=.5, sub=p["sub"]), n) * .75
    out += glow * .8
    out += arcs(rng, n, 90 * p["arcs"] * (1 + w["heft"]), 0, .05 + .06 * w["heft"]) * .6 * p["arcs"]
    return out


# --- Zerfall und eigener Schaden ---

BREAK = dict(WEAPONS["hammer"], stone=170, heft=.75, blade=330, ring=.2, contact=.001)
CORE = dict(WEAPONS["hammer"], stone=230, heft=.6, blade=480, ring=.25, contact=.0012)


def kill(rng, technique, p):
    """Eine Maschine zerfällt: Bruch, dann poltern die Teile zu Boden."""
    n = samples(1.25)
    out = np.zeros((n, 2))
    place(out, HITS[technique](rng, BREAK, p), 0, .8)
    low, high = p.get("grain", (260 / p["size"], 2600 / p["size"]))
    out += crumble(rng, n, 110, lambda r: .03 + r.gamma(2, .11), low, high,
                   bool(p.get("metal")), .9) * .6
    at = .13
    for i in range(5):
        chunk = stone(rng, samples(.2), rng.uniform(150, 420) / p["size"], .9, .0008)
        place(out, pan(chunk.mean(axis=1), rng.uniform(-.6, .6)), at, .6 * .75 ** i)
        at += rng.uniform(.06, .13)
    if technique == "energie":
        # Der Kern erlischt.
        out += energy(rng, n, p, p["tone"] * 1.6, lambda t: np.exp(-t / .3) * np.minimum(1, t / .02),
                      lambda t: -2.2 * t) * .45
    return out


def hurt(rng, technique, p):
    """Der Golem selbst wird getroffen: dumpfer, hohler Körper statt harter Klinge."""
    n = samples(.8)
    out = np.zeros((n, 2))
    place(out, HITS[technique](rng, CORE, p | dict(bright=.55)), 0, .8)
    hollow = 105 * np.array([1, 1.52, 2.31, 3.4, 4.6])
    place(out, norm(modes(rng, n, hollow * rng.uniform(.97, 1.03, 5), .11 / np.arange(1, 6) ** .6,
                          1 / np.arange(1, 6), .003)), 0, .7)
    return band(out, None, 5500)


ATTACKS = dict(physik=attack_physik, koerner=attack_koerner, kino=attack_kino, energie=attack_energie)
HITS = dict(physik=hit_physik, koerner=hit_koerner, kino=hit_kino, energie=hit_energie)


# --- Alles zusammen ---

def presets(technique):
    return [BASE | values for values in TECHNIQUES[technique][1].values()]


def raw(technique, p, name, take):
    """Ein Klang samt Raum, noch ohne Endlautstärke."""
    if "mix" in p:
        parts = [raw(other, presets(other)[i], name, take) * gain for other, i, gain in p["mix"]]
        out = np.zeros((max(map(len, parts)), 2))
        for part in parts:
            place(out, part, 0)
        return out
    rng = np.random.default_rng(zlib.crc32(f"{technique} {sorted(p.items())} {name} {take}".encode()))
    kind, _, weapon = name.partition("_")
    if weapon:
        # Jede Fassung fällt etwas größer oder kleiner aus.
        w = dict(WEAPONS[weapon])
        for key in ("air", "blade", "stone"):
            w[key] *= rng.uniform(.93, 1.07)
        x = (ATTACKS if kind == "attack" else HITS)[technique](rng, w, p)
    else:
        x = dict(kill=kill, hurt=hurt)[kind](rng, technique, p)
    amount = p["room"] * (.5 if kind == "attack" else 1)
    return norm(room(norm(x), amount, p["rt"]))


def level_of(name):
    kind, _, weapon = name.partition("_")
    if kind == "attack":
        # Schwünge bleiben hinter den Treffern zurück, Schüsse etwas weniger.
        return WEAPONS[weapon]["level"] * .7 - (4 if is_shot(WEAPONS[weapon]) else 7)
    return WEAPONS[weapon]["level"] if weapon else 2


def save(path, x):
    with wave.open(str(path), "wb") as file:
        file.setnchannels(2)
        file.setsampwidth(2)
        file.setframerate(SR)
        file.writeframes((x * 32767).astype("<i2").tobytes())


def main():
    try:
        os.nice(10)
    except OSError:
        pass
    wanted = sys.argv[1:] or list(TECHNIQUES)
    unknown = set(wanted) - set(TECHNIQUES)
    if unknown:
        sys.exit(f"Unbekannte Technik: {', '.join(unknown)}. Möglich: {', '.join(TECHNIQUES)}")
    names = [f"{kind}_{weapon}" for weapon in WEAPONS for kind in ("attack", "hit")] + ["kill", "hurt"]
    started = time.time()
    for technique in wanted:
        for number, p in enumerate(presets(technique), 1):
            folder = OUT / technique / str(number)
            folder.mkdir(parents=True, exist_ok=True)
            for name in names:
                for take in range(1, TAKES + 1):
                    x = master(raw(technique, p, name, take), level_of(name), p["drive"])
                    save(folder / f"{name}_{take}.wav", x)
            print(f"{technique} {number} fertig nach {time.time() - started:.0f} s", flush=True)
    if not all((OUT / technique / "4").is_dir() for technique in TECHNIQUES):
        return
    # Zuletzt, daran erkennt start.sh, dass alles da ist.
    index = [dict(id=key, title=title, variations=list(values))
             for key, (title, values) in TECHNIQUES.items()]
    (OUT / "index.json").write_text(json.dumps(index, ensure_ascii=False, indent=1), encoding="utf-8")


if __name__ == "__main__":
    main()
