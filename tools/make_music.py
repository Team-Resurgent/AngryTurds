#!/usr/bin/env python3
"""Writes Angry Turds' music: FastTracker 2 XM modules whose every sample and note is made here, so the soundtrack is
the game's own. Twelve pieces share one hook (sol sol mi DO', and a chromatic run up into it), heard in the title, in
each world's own style, on the map, in the stingers and in the ending.

    python tools/make_music.py              # writes media/angryturds/shared/music/*.xm and checks each
    python tools/make_music.py --previews   # and renders each to footage/music/*.wav with ffmpeg (libopenmpt)

Only what Nexgen's tracker (engine/audio/tracker.cpp) plays is used: volume envelopes with sustain, fadeout,
instrument auto-vibrato, forward sample loops, 16 and 8-bit delta samples; the effects 1 and 2 (slides: the riser,
the flush, falls), 3 (glides), 4 (vibrato), 7 (tremolo, the vibraphone), 8 (pan), EDx (note delay: guitar strums),
F (speed: the space lounge's swing, set row by row) and R (retrigger: snare and timpani rolls, the marimba's); and the
volume column's set volume and slide down. Every looped wave is a whole number of its cycles (several detuned voices
each a whole number of cycles over the loop), so nothing clicks where a loop goes round; every one-shot ends at
nothing.
"""
import itertools
import math
import os
import random
import struct
import subprocess
import sys
import wave
from array import array

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, '..', 'media', 'angryturds', 'shared', 'music'))
PREVIEWS = os.path.normpath(os.path.join(HERE, '..', 'footage', 'music'))
SR = 22050

# ------------------------------------------------------------------------------------------------------------ notes
PC = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}


def midi(name):
    """'C4' is 60; 'F#3', 'Bb5'."""
    n, i = PC[name[0]], 1
    while i < len(name) and name[i] in '#b':
        n += 1 if name[i] == '#' else -1
        i += 1
    return n + 12 * (int(name[i:]) + 1)


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


QUALITY = {
    '': [0, 4, 7], 'm': [0, 3, 7], '7': [0, 4, 7, 10], 'maj7': [0, 4, 7, 11], 'm7': [0, 3, 7, 10],
    'dim': [0, 3, 6], 'aug': [0, 4, 8], 'sus4': [0, 5, 7], '6': [0, 4, 7, 9], 'm6': [0, 3, 7, 9],
    '9': [0, 4, 7, 10, 14], 'maj9': [0, 4, 7, 11, 14], 'm9': [0, 3, 7, 10, 14], '7b9': [0, 4, 7, 10, 13],
}


def chord(name):
    """'Gm7' -> (7, [0, 3, 7, 10])."""
    root, i = PC[name[0]], 1
    while i < len(name) and name[i] in '#b':
        root += 1 if name[i] == '#' else -1
        i += 1
    return root % 12, QUALITY[name[i:]]


# ------------------------------------------------------------------------------------------------------------ waves
def norm(x, peak=0.95):
    m = max(abs(v) for v in x) or 1.0
    return [v * peak / m for v in x]


def lp_gain(k, kc, order=2):
    return 1.0 / (1.0 + (k / kc) ** order)


def formant(f, centres):
    return sum(w * math.exp(-((f - c) / bw) ** 2) for c, bw, w in centres)


def onepole_lp(x, fc, sr=SR, passes=1, circular=False):
    a = 1.0 - math.exp(-2 * math.pi * fc / sr)
    for _ in range(passes):
        y = 0.0
        if circular:   # once round first, so the start follows on from the end
            for v in x:
                y += (v - y) * a
        out = []
        for v in x:
            y += (v - y) * a
            out.append(y)
        x = out
    return x


def onepole_hp(x, fc, sr=SR, passes=1, circular=False):
    for _ in range(passes):
        low = onepole_lp(x, fc, sr, 1, circular)
        x = [a - b for a, b in zip(x, low)]
    return x


def bandpass(x, f, q, sr=SR):
    w = 2 * math.pi * f / sr
    alpha = math.sin(w) / (2 * q)
    b0, b2 = alpha, -alpha
    a0, a1, a2 = 1 + alpha, -2 * math.cos(w), 1 - alpha
    y1 = y2 = x1 = x2 = 0.0
    out = []
    for v in x:
        y = (b0 * v + b2 * x2 - a1 * y1 - a2 * y2) / a0
        x2, x1 = x1, v
        y2, y1 = y1, y
        out.append(y)
    return out


class Sample:
    """Floats -1..1. f0: the pitch it holds (a note of that pitch plays it as it is); None for drums, played as they
    are on C-4. A loop of loop_len from loop_start, or none."""

    def __init__(self, data, loop_start=0, loop_len=0, sr=SR, f0=None, bits=16):
        self.data, self.loop_start, self.loop_len, self.sr, self.f0, self.bits = data, loop_start, loop_len, sr, f0, bits

    def tuning(self):
        f0 = self.f0 if self.f0 else hz(60)
        x = 12 * math.log2(440.0 * self.sr / (8363.0 * f0)) - 9
        rel = int(math.floor(x + 0.5))
        fine = int(round((x - rel) * 128))
        if fine > 127:
            rel, fine = rel + 1, fine - 128
        if fine < -128:
            rel, fine = rel - 1, fine + 128
        return rel, fine


def tone(N, amp, K, T=0.03, voices=((0, 1.0),), M=1, sr=SR, attack=None, seed=1, f0=None):
    """An instrument's wave: harmonics of an N-sample cycle, amp(k, t) loud at t seconds and held from T on, one or more
    voices each detuned by d whole cycles over the loop of M cycles, so the loop (M * N samples, from T) joins up."""
    L = M * N
    Tn = max(32, int(round(T * sr)))
    T = Tn / float(sr)
    total = Tn + L
    table = [math.sin(2 * math.pi * j / L) for j in range(L)]
    out = [0.0] * total
    rnd = random.Random(seed)
    B = 32
    nb = Tn // B + 2
    for d, g in voices:
        step = M + d
        for k in range(1, K + 1):
            if 2 * k * step >= L * 0.95:
                break
            ph = rnd.randrange(L) if d else 0
            inc = (k * step) % L
            end = g * amp(k, T)
            pts = [g * amp(k, min(T, b * B / sr)) for b in range(nb)]
            if abs(end) < 1e-7 and max(abs(p) for p in pts) < 1e-7:
                continue
            j = ph
            for i in range(Tn):
                b, f = divmod(i, B)
                a = pts[b] + (pts[b + 1] - pts[b]) * f / B
                out[i] += a * table[j]
                j += inc
                if j >= L:
                    j -= L
            for i in range(Tn, total):
                out[i] += end * table[j]
                j += inc
                if j >= L:
                    j -= L
    if attack:
        for a in attack:
            a(out, Tn, sr, sr / float(N))
    for i in range(16):
        out[i] *= i / 16.0
    return Sample(norm(out), Tn, L, sr, f0 if f0 else sr / float(N))


def noise_burst(level, dur, lp=None, hp=None, seed=5):
    """A short noise in the attack, gone before the loop begins."""
    def add(out, Tn, sr, f0):
        n = min(int(dur * sr), Tn)
        rnd = random.Random(seed)
        x = [rnd.uniform(-1, 1) for _ in range(n)]
        if lp:
            x = onepole_lp(x, lp, sr)
        if hp:
            x = onepole_hp(x, hp, sr)
        m = max(abs(v) for v in x) or 1
        for i in range(n):
            out[i] += x[i] / m * level * (1 - i / float(n)) ** 2
    return add


def mallet(parts):
    """Inharmonic partials (ratio to the fundamental, level, decay a second) that ring only in the attack, faded to
    nothing by the loop, so what loops is the harmonic part alone."""
    def add(out, Tn, sr, f0):
        for ratio, level, decay in parts:
            w = 2 * math.pi * f0 * ratio / sr
            for i in range(Tn):
                t = i / float(sr)
                out[i] += level * math.sin(w * i) * math.exp(-t * decay) * (1 - i / float(Tn)) ** 2
    return add


class Inst:
    def __init__(self, name, sample, env=None, sus=None, fade=0.0, vib=None):
        self.name, self.sample, self.env, self.sus, self.fade, self.vib = name, sample, env, sus, fade, vib


# ------------------------------------------------------------------------------------------------------ instruments
def i_chip():
    def amp(k, t):
        kc = 7 + 8 * max(0.0, 1 - t / 0.12)
        return (0.6 * abs(math.sin(math.pi * k * 0.25)) + 0.4) / k * lp_gain(k, kc)
    s = tone(64, amp, 18, T=0.12, voices=((0, 1.0), (-1, 0.45), (1, 0.45)), M=150, seed=11)
    return Inst('chip lead', s, [(0, 0), (0.006, 1), (0.15, 0.8), (0.5, 0.68)], 3, 0.12, (0, 60, 3, 20))


def i_kazoo():
    f0 = SR / 64.0

    def amp(k, t):
        g = 0.22 + formant(k * f0, [(560, 200, 1.0), (1450, 380, 0.8), (2700, 650, 0.45)])
        return g / k ** 0.6
    s = tone(64, amp, 24, T=0.03, voices=((0, 1.0), (1, 0.55)), M=90, seed=12)
    return Inst('kazoo', s, [(0, 0), (0.02, 1), (0.12, 0.9)], 2, 0.08, (0, 30, 8, 24))


def i_slap():
    def amp(k, t):
        kc = 4 + 26 * math.exp(-t / 0.04)
        return (1.0 / k) * lp_gain(k, kc) * (1.4 if k == 2 else 1.0)
    s = tone(256, amp, 40, T=0.18, attack=[noise_burst(0.3, 0.006, lp=3000)], seed=3)
    return Inst('slap bass', s, [(0, 0), (0.004, 1), (0.1, 0.72), (0.5, 0.5), (1.5, 0.3)], None, 0.06)


def i_stab():
    s = tone(64, lambda k, t: k ** -0.9 * lp_gain(k, 6 + 8 * math.exp(-t / 0.03)), 20, T=0.08,
             voices=((0, 1.0), (-1, 0.6), (1, 0.6)), M=120, seed=13)
    return Inst('stab', s, [(0, 0), (0.004, 1), (0.1, 0.48), (0.3, 0.14), (0.5, 0)], None, 0.05)


def i_pad():
    s = tone(64, lambda k, t: (1.0 / k) * lp_gain(k, 5), 16, T=0.03, voices=((-1, 0.8), (0, 1.0), (1, 0.8)), M=200, seed=14)
    return Inst('pad', s, [(0, 0), (0.25, 0.8), (0.6, 1)], 2, 0.35)


def i_sslead():
    s = tone(64, lambda k, t: (1.0 / k) * lp_gain(k, 14), 18, T=0.03,
             voices=((-2, 0.55), (-1, 0.8), (0, 1.0), (1, 0.8), (2, 0.55)), M=128, seed=15)
    return Inst('supersaw lead', s, [(0, 0), (0.01, 1), (0.3, 0.82)], 2, 0.1, (0, 40, 3, 22))


def i_ssstab():
    s = tone(64, lambda k, t: (1.0 / k) * lp_gain(k, 6 + 10 * math.exp(-t / 0.05)), 18, T=0.12,
             voices=((-2, 0.55), (-1, 0.8), (0, 1.0), (1, 0.8), (2, 0.55)), M=128, seed=16)
    return Inst('supersaw stab', s, [(0, 0), (0.005, 1), (0.2, 0.5), (0.45, 0.2)], 3, 0.06)


def i_sawbass():
    s = tone(256, lambda k, t: (1.0 / k) * lp_gain(k, 6 + 18 * math.exp(-t / 0.06)), 40, T=0.16, seed=17)
    return Inst('saw bass', s, [(0, 0), (0.004, 1), (0.2, 0.72)], 2, 0.05)


def i_pluck():
    s = tone(64, lambda k, t: (1.0 / k) * lp_gain(k, 2 + 22 * math.exp(-t / 0.05)), 20, T=0.25, seed=18)
    return Inst('pluck', s, [(0, 0), (0.003, 1), (0.15, 0.4), (0.5, 0)], None, 0.08)


def i_accordion():
    s = tone(64, lambda k, t: (0.6 * abs(math.sin(math.pi * k * 0.3)) + 0.4) / k * lp_gain(k, 12), 20, T=0.03,
             voices=((0, 1.0), (1, 0.85)), M=48, seed=19)
    return Inst('accordion', s, [(0, 0), (0.02, 1), (0.1, 0.86)], 2, 0.08)


def i_clarinet():
    def amp(k, t):
        return (1.0 / k) * lp_gain(k, 8) if k % 2 else 0.09 / k
    s = tone(64, amp, 20, T=0.05, attack=[noise_burst(0.12, 0.04, lp=4000, hp=800)], seed=20)
    return Inst('clarinet', s, [(0, 0), (0.03, 1), (0.2, 0.86)], 2, 0.08, (0, 40, 5, 18))


def i_tuba():
    f0 = SR / 256.0

    def amp(k, t):
        kc = 3 + 6 * min(1.0, t / 0.06)
        return k ** -1.1 * lp_gain(k, kc) * (1 + formant(k * f0, [(330, 160, 0.8)]))
    s = tone(256, amp, 24, T=0.08, seed=21)
    return Inst('tuba', s, [(0, 0), (0.012, 1), (0.12, 0.72), (0.6, 0.58)], 3, 0.07, (0, 50, 3, 16))


def i_trumpet():
    f0 = SR / 64.0

    def amp(k, t):
        kc = 4 + 10 * min(1.0, t / 0.06)
        return k ** -0.8 * lp_gain(k, kc) * (0.6 + formant(k * f0, [(1300, 500, 0.9)]))
    s = tone(64, amp, 18, T=0.08, seed=22)
    return Inst('trumpet', s, [(0, 0), (0.015, 1), (0.1, 0.82), (0.6, 0.72)], 3, 0.07, (0, 60, 4, 20))


def i_horn():
    s = tone(64, lambda k, t: k ** -1.6 * lp_gain(k, 2.5 + 3.5 * min(1.0, t / 0.08)), 16, T=0.1,
             voices=((0, 1.0), (1, 0.5)), M=100, seed=23)
    return Inst('horn', s, [(0, 0), (0.04, 1), (0.4, 0.86)], 2, 0.12)


def i_whistle():
    s = tone(32, lambda k, t: {1: 1.0, 2: 0.04, 3: 0.02}.get(k, 0.0), 3, T=0.06,
             attack=[noise_burst(0.18, 0.05, lp=6000, hp=1500)], seed=24)
    return Inst('whistle', s, [(0, 0), (0.04, 1), (0.3, 0.85)], 2, 0.1, (0, 40, 10, 22))


def i_melodica():
    s = tone(64, lambda k, t: (0.5 * abs(math.sin(math.pi * k * 0.42)) + 0.5) / k * lp_gain(k, 10), 20, T=0.05,
             voices=((0, 1.0), (1, 0.5)), M=120, attack=[noise_burst(0.15, 0.04, lp=5000, hp=1000)], seed=25)
    return Inst('melodica', s, [(0, 0), (0.03, 1), (0.25, 0.85)], 2, 0.1, (0, 40, 5, 20))


def i_theremin():
    s = tone(64, lambda k, t: {1: 1.0, 2: 0.12, 3: 0.05}.get(k, 0.0), 3, T=0.03, seed=26)
    return Inst('theremin', s, [(0, 0), (0.08, 1)], 1, 0.25, (0, 0, 14, 26))


def i_villain():
    def amp(k, t):
        return ((1.0 / k) if k % 2 else 0.15 / k) * lp_gain(k, 12)
    s = tone(64, amp, 18, T=0.03, voices=((0, 1.0), (1, 0.6)), M=100, seed=27)
    return Inst('villain', s, [(0, 0), (0.005, 1), (0.2, 0.8)], 2, 0.06, (0, 30, 6, 24))


def i_strings():
    s = tone(64, lambda k, t: (1.0 / k) * lp_gain(k, 9), 24, T=0.03,
             voices=((-1, 0.8), (0, 1.0), (1, 0.8), (2, 0.5)), M=160, seed=28)
    return Inst('strings', s, [(0, 0), (0.01, 1), (0.15, 0.55), (0.35, 0.35)], 3, 0.1)


def i_banjo():
    def amp(k, t):
        w = {1: 0.7, 2: 1.0, 3: 0.9, 4: 0.8, 5: 0.6}.get(k, 1.4 / k ** 0.8)
        return w * math.exp(-t * (4 + 3 * k))
    s = tone(128, amp, 30, T=0.3, attack=[noise_burst(0.5, 0.005, hp=2000)], seed=29)
    return Inst('banjo', s, [(0, 1), (0.3, 0.8), (0.9, 0)], None, 0.15)


def i_guitar():
    def amp(k, t):
        return (abs(math.sin(math.pi * k * 0.12)) + 0.05) / k ** 0.8 * math.exp(-t * (1.5 + 0.9 * k))
    s = tone(256, amp, 48, T=0.35, attack=[noise_burst(0.2, 0.006, hp=1500)], seed=30)
    return Inst('guitar', s, [(0, 1), (0.35, 0.9), (1.8, 0)], None, 0.2)


def i_upright():
    def amp(k, t):
        return {1: 1.0, 2: 0.5, 3: 0.25, 4: 0.12}.get(k, 0.4 / k ** 2) * math.exp(-t * (3 + 4 * k))
    s = tone(256, amp, 12, T=0.25, attack=[noise_burst(0.3, 0.012, lp=900)], seed=31)
    return Inst('upright bass', s, [(0, 1), (0.25, 0.9), (1.2, 0)], None, 0.12)


def i_sub():
    def amp(k, t):
        return {1: 1.0, 2: 0.25 + 0.3 * math.exp(-t / 0.03), 3: 0.08 + 0.2 * math.exp(-t / 0.02)}.get(k, 0.0)
    s = tone(256, amp, 3, T=0.05, seed=32)
    return Inst('sub bass', s, [(0, 0), (0.01, 1), (0.5, 0.85)], 2, 0.15)


def i_chop():
    def amp(k, t):
        return (abs(math.sin(math.pi * k * 0.2)) + 0.05) / k * math.exp(-t * (8 + 3 * k))
    s = tone(128, amp, 36, T=0.08, attack=[noise_burst(0.25, 0.004, hp=2500)], seed=33)
    return Inst('skank chop', s, [(0, 1), (0.05, 0.6), (0.14, 0)], None, 0.05)


def i_organ():
    s = tone(64, lambda k, t: {1: 1.0, 2: 0.8, 3: 0.6, 4: 0.5, 6: 0.3, 8: 0.25}.get(k, 0.0), 8, T=0.03,
             attack=[noise_burst(0.3, 0.003, hp=3000)], seed=34)
    return Inst('organ', s, [(0, 0), (0.003, 1), (0.08, 0.5), (0.18, 0)], None, 0.05)


def i_rhodes():
    def amp(k, t):
        return {1: 1.0, 2: 0.25 * math.exp(-t * 3) + 0.08, 3: 0.1 * math.exp(-t * 6),
                7: 0.35 * math.exp(-t * 14), 8: 0.2 * math.exp(-t * 16)}.get(k, 0.0)
    s = tone(128, amp, 8, T=0.3, seed=35)
    return Inst('electric piano', s, [(0, 0), (0.004, 1), (0.5, 0.62), (2.5, 0.25), (5, 0)], None, 0.2)


def i_vibes():
    s = tone(64, lambda k, t: {1: 1.0, 4: 0.3 * math.exp(-t * 8)}.get(k, 0.0), 4, T=0.25,
             attack=[mallet([(9.9, 0.12, 60)]), noise_burst(0.1, 0.002, hp=3000)], seed=36)
    return Inst('vibraphone', s, [(0, 0), (0.003, 1), (1.0, 0.45), (3.0, 0.1), (4.5, 0)], None, 0.25)


def i_marimba():
    s = tone(64, lambda k, t: {1: 1.0, 4: 0.5 * math.exp(-t * 30)}.get(k, 0.0), 4, T=0.15,
             attack=[mallet([(9.9, 0.2, 60)]), noise_burst(0.15, 0.003, lp=3000)], seed=37)
    return Inst('marimba', s, [(0, 0), (0.002, 1), (0.25, 0.35), (0.9, 0)], None, 0.1)


def i_glock():
    s = tone(32, lambda k, t: 1.0 if k == 1 else 0.0, 1, T=0.2,
             attack=[mallet([(2.76, 0.5, 12), (5.4, 0.25, 25), (8.9, 0.1, 40)])], seed=38)
    return Inst('glockenspiel', s, [(0, 0), (0.002, 1), (0.6, 0.4), (2.0, 0)], None, 0.3)


def i_timpani():
    def amp(k, t):
        return {2: 1.0 * math.exp(-t * 1.0), 3: 0.5 * math.exp(-t * 4), 4: 0.3 * math.exp(-t * 6),
                5: 0.15 * math.exp(-t * 8)}.get(k, 0.0)
    s = tone(256, amp, 5, T=0.3, attack=[noise_burst(0.5, 0.03, lp=700)], seed=39, f0=2 * SR / 256.0)
    return Inst('timpani', s, [(0, 1), (0.3, 0.85), (1.8, 0)], None, 0.3)


def one_shot(x, sr=SR, f0=None, bits=16):
    x = norm(x)
    n = len(x)
    for i in range(min(64, n)):
        x[n - 1 - i] *= i / 64.0
    return Sample(x, 0, 0, sr, f0, bits)


def i_kick():
    n = int(0.36 * SR)
    out, ph = [], 0.0
    rnd = random.Random(40)
    for i in range(n):
        t = i / float(SR)
        f = 46 + 120 * math.exp(-t / 0.028) + 60 * math.exp(-t / 0.004)
        ph += f / SR
        a = math.exp(-t / 0.16) * (1 - i / float(n))
        click = rnd.uniform(-1, 1) * 0.3 * math.exp(-t / 0.002)
        out.append(math.tanh(2.0 * math.sin(2 * math.pi * ph) * a) + click)
    return Inst('kick', one_shot(out))


def i_snare():
    n = int(0.3 * SR)
    rnd = random.Random(41)
    nz = onepole_hp([rnd.uniform(-1, 1) for _ in range(n)], 1200)
    out = []
    for i in range(n):
        t = i / float(SR)
        tone_ = 0.55 * math.sin(2 * math.pi * 185 * t) * math.exp(-t / 0.045) + 0.3 * math.sin(2 * math.pi * 330 * t) * math.exp(-t / 0.03)
        out.append(math.tanh(1.3 * (tone_ + nz[i] * 1.1 * math.exp(-t / 0.075))))
    return Inst('snare', one_shot(out))


def metal(n, sr, freqs, squares=True):
    out = []
    for i in range(n):
        t = i / float(sr)
        if squares:
            out.append(sum(1.0 if math.sin(2 * math.pi * f * t) >= 0 else -1.0 for f in freqs) / len(freqs))
        else:
            out.append(sum(a * math.sin(2 * math.pi * f * t) for f, a in freqs))
    return out


def hat(decay, length, seed):
    sr = 32000
    n = int(length * sr)
    rnd = random.Random(seed)
    m = metal(n, sr, [205.3 * 2, 304.4 * 2, 369.6 * 2, 522.7 * 2, 540 * 2, 800 * 2])
    x = [0.6 * a + 0.6 * rnd.uniform(-1, 1) for a in m]
    x = onepole_hp(x, 6500, sr, passes=2)
    out = [x[i] * math.exp(-i / float(sr) / decay) for i in range(n)]
    return one_shot(out, sr, bits=8)


def i_hatc():
    return Inst('hat closed', hat(0.015, 0.07, 42))


def i_hato():
    return Inst('hat open', hat(0.12, 0.42, 43))


def i_crash():
    sr = SR
    n = int(1.4 * sr)
    rnd = random.Random(44)
    m = metal(n, sr, [205.3 * 3.4, 304.4 * 3.4, 369.6 * 3.4, 522.7 * 3.4, 540 * 3.4, 800 * 3.4])
    x = [0.4 * a + 0.8 * rnd.uniform(-1, 1) for a in m]
    x = onepole_hp(x, 3000, sr, passes=2)
    out = [x[i] * min(1.0, i / 40.0) * math.exp(-i / float(sr) / 0.45) for i in range(n)]
    return Inst('crash', one_shot(out, sr, bits=8))


def i_ride():
    sr = SR
    n = int(1.0 * sr)
    rnd = random.Random(45)
    parts = [(523, 0.5), (741, 0.4), (1102, 0.5), (1480, 0.35), (1907, 0.3), (2513, 0.4), (3170, 0.3), (4020, 0.25), (5200, 0.2)]
    m = metal(n, sr, parts, squares=False)
    nz = onepole_hp([rnd.uniform(-1, 1) for _ in range(n)], 4000, sr, passes=2)
    out = []
    for i in range(n):
        t = i / float(sr)
        out.append(m[i] * 0.35 * math.exp(-t / 0.6) + nz[i] * (0.5 * math.exp(-t / 0.25) + 1.5 * math.exp(-t / 0.003)))
    return Inst('ride', one_shot(out, sr, bits=8))


def i_clap():
    n = int(0.28 * SR)
    rnd = random.Random(46)
    x = bandpass([rnd.uniform(-1, 1) for _ in range(n)], 1150, 1.4)
    out = []
    for i in range(n):
        t = i / float(SR)
        bursts = sum(math.exp(-(t - s0) / 0.006) for s0 in (0.0, 0.009, 0.018) if t >= s0)
        out.append(x[i] * (bursts * 0.6 + 0.8 * math.exp(-max(0, t - 0.02) / 0.06) * (t >= 0.02)))
    return Inst('clap', one_shot(out))


def i_tom():
    n = int(0.5 * SR)
    rnd = random.Random(47)
    out, ph = [], 0.0
    for i in range(n):
        t = i / float(SR)
        ph += 150 * (1 + 0.6 * math.exp(-t / 0.05)) / SR
        out.append(math.sin(2 * math.pi * ph) * math.exp(-t / 0.22) + rnd.uniform(-1, 1) * 0.2 * math.exp(-t / 0.004))
    return Inst('tom', one_shot(out, f0=150.0))


def i_bloop():
    n = int(0.18 * SR)
    out, ph = [], 0.0
    for i in range(n):
        t = i / float(SR)
        ph += 450 * (1 + 1.6 * (1 - math.exp(-t / 0.025))) / SR
        out.append(math.sin(2 * math.pi * ph) * min(1.0, t / 0.003) * math.exp(-t / 0.05))
    return Inst('bloop', one_shot(out, f0=600.0))


def i_rim():
    n = int(0.06 * SR)
    rnd = random.Random(48)
    nz = bandpass([rnd.uniform(-1, 1) for _ in range(n)], 2500, 2.0)
    out = [math.sin(2 * math.pi * 1750 * i / SR) * math.exp(-i / SR / 0.01) + nz[i] * 1.5 * math.exp(-i / SR / 0.005) for i in range(n)]
    return Inst('rim', one_shot(out))


def i_brush():
    n = int(0.3 * SR)
    rnd = random.Random(49)
    x = onepole_hp(onepole_lp([rnd.uniform(-1, 1) for _ in range(n)], 7000), 1500)
    out = []
    for i in range(n):
        t = i / float(SR)
        out.append(x[i] * (t / 0.012 if t < 0.012 else math.exp(-(t - 0.012) / 0.09)))
    return Inst('brush', one_shot(out, bits=8))


def i_shaker():
    sr = 32000
    n = int(0.1 * sr)
    rnd = random.Random(50)
    x = onepole_hp([rnd.uniform(-1, 1) for _ in range(n)], 5000, sr, passes=2)
    out = []
    for i in range(n):
        t = i / float(sr)
        out.append(x[i] * ((t / 0.01) ** 2 if t < 0.01 else math.exp(-(t - 0.01) / 0.03)))
    return Inst('shaker', one_shot(out, sr, bits=8))


def i_cricket():
    n = int(0.12 * SR)
    out = []
    for i in range(n):
        t = i / float(SR)
        p = (t % 0.028) / 0.018
        env = math.sin(math.pi * p) ** 2 if p < 1 and t < 0.084 else 0.0
        out.append(math.sin(2 * math.pi * 4300 * t) * env)
    return Inst('cricket', one_shot(out))


def i_woodblock():
    n = int(0.1 * SR)
    out = [math.sin(2 * math.pi * 900 * i / SR) * math.exp(-i / SR / 0.025) + 0.35 * math.sin(2 * math.pi * 2480 * i / SR) * math.exp(-i / SR / 0.01) for i in range(n)]
    return Inst('woodblock', one_shot(out, f0=900.0))


def i_duck():
    n = int(0.13 * SR)
    out, ph = [], 0.0
    for i in range(n):
        t = i / float(SR)
        f = 900 + 600 * min(1.0, t / 0.03) if t < 0.03 else 1500 - 400 * min(1.0, (t - 0.03) / 0.08)
        ph += f / SR
        v = sum(math.sin(2 * math.pi * ph * k) / k for k in range(1, 7))
        env = min(1.0, t / 0.005) * min(1.0, (0.13 - t) / 0.02)
        out.append(v * env)
    bp = bandpass(out, 1800, 2.0)
    m1, m2 = max(abs(v) for v in out), max(abs(v) for v in bp)
    return Inst('duck squeak', one_shot([a / m1 * 0.5 + b / m2 * 0.8 for a, b in zip(out, bp)], f0=1200.0))


def i_whoosh():
    """Noise that loops: filtered round its own loop, so it joins up; slid in pitch it rises or flushes."""
    L = 8192
    rnd = random.Random(51)
    x = [rnd.uniform(-1, 1) for _ in range(L)]
    x = onepole_hp(onepole_lp(x, 4000, SR, 2, circular=True), 500, SR, 1, circular=True)
    x = norm(x)
    data = [x[i] * i / 32.0 for i in range(32)] + x[32:] + x[:32]   # the loop is x from 32 round to 32 again
    return Inst('whoosh', Sample(data, 32, L, SR, None), [(0, 0), (0.05, 1)], 1, 0.3)


MAKERS = {name[2:]: fn for name, fn in globals().items() if name.startswith('i_')}
_cache = {}


def instrument(name):
    if name not in _cache:
        _cache[name] = MAKERS[name]()
    return _cache[name]


# ------------------------------------------------------------------------------------------------------------ songs
class Song:
    """Rows on one long line, cut into patterns at the end; cells are dicts of n (XM note, 97 off), i, v (0-64), vc
    (a raw volume column), e, p."""

    def __init__(self, name, title, bpm, channels, bar=16, pattern=64, speed=6, swing=None):
        self.name, self.title, self.bpm, self.channels = name, title, bpm, channels
        self.bar, self.pattern_rows, self.speed, self.swing = bar, pattern, speed, swing
        self.cells = {}
        self.insts, self.inst_pan = [], []
        self.chpan = {}
        self.restart_row = 0
        self.end = 0
        self.stinger = False
        self.clashes = 0
        self.length = None
        self.level = 1.0   # every note's volume scaled by this, as the song is written out

    def use(self, name, pan=128):
        self.insts.append(instrument(name))
        self.inst_pan.append(pan)
        return len(self.insts)

    def put(self, row, ch, n=None, i=None, v=None, vc=None, e=None, p=0):
        assert 0 <= ch < self.channels and row >= 0, (row, ch)
        c = self.cells.setdefault((row, ch), {})
        if n is not None:
            if n != 97:
                assert 1 <= n <= 96, ('note out of range', self.name, row, ch, n)
            c['n'] = n
            if n == 97:
                c.pop('i', None)
        if i is not None:
            c['i'] = i
        if v is not None:
            c['v'] = max(0, min(64, int(round(v))))
            c.pop('vc', None)
        if vc is not None and 'v' not in c:
            c['vc'] = vc
        if e is not None:
            if 'e' in c and (c['e'], c['p']) != (e, p):
                self.clashes += 1
            else:
                c['e'], c['p'] = e, p
        self.end = max(self.end, row + 1)

    def off(self, row, ch):
        c = self.cells.get((row, ch))
        if c is None or 'n' not in c:
            self.put(row, ch, n=97)

    def glob(self, row, e, p):
        for ch in range(self.channels - 1, -1, -1):
            c = self.cells.get((row, ch))
            if c is None or 'e' not in c:
                self.put(row, ch, e=e, p=p)
                return
        raise ValueError('no free effect column on row %d of %s' % (row, self.name))

    def patterns(self):
        rows = self.length or self.end
        # What would follow the last row: a note let go there is let go where the song goes round to (if nothing
        # starts there already); anything else is dropped.
        for (r, ch) in sorted(k for k in self.cells if k[0] >= rows):
            c = self.cells.pop((r, ch))
            to = (self.restart_row + r - rows, ch)
            if c.get('n') == 97 and not self.stinger and to not in self.cells:
                self.cells[to] = {'n': 97}
        if self.swing:
            last = None
            for r in range(rows):
                sp = self.swing[r % len(self.swing)]
                if sp != last or r == self.restart_row:
                    self.glob(r, 0xF, sp)
                last = sp
        for (r, ch), c in self.cells.items():
            if ch in self.chpan and c.get('i') and 0 < c.get('n', 0) < 97 and 'e' not in c:
                c['e'], c['p'] = 8, self.chpan[ch]
        count = (rows + self.pattern_rows - 1) // self.pattern_rows
        pats = []
        for k in range(count):
            pat = []
            for r in range(k * self.pattern_rows, (k + 1) * self.pattern_rows):
                pat.append(tuple(self.cell_bytes(self.cells.get((r, ch))) for ch in range(self.channels)))
            pats.append((self.pattern_rows, tuple(pat)))
        if self.stinger:
            pats.append((4, tuple(tuple(bytes(5) for _ in range(self.channels)) for _ in range(4))))
        unique, order = [], []
        for p in pats:
            if p not in unique:
                unique.append(p)
            order.append(unique.index(p))
        restart = len(pats) - 1 if self.stinger else self.restart_row // self.pattern_rows
        assert self.stinger or self.restart_row % self.pattern_rows == 0
        return unique, order, restart

    def cell_bytes(self, c):
        if not c:
            return bytes(5)
        vol = 0x10 + min(64, int(round(c['v'] * self.level))) if 'v' in c else c.get('vc', 0)
        return bytes([c.get('n', 0), c.get('i', 0), vol, c.get('e', 0), c.get('p', 0)])


def kit(d):
    """Drum letters: (instrument, volume[, note[, effect, param]])."""
    out = {}
    for ch_, t in d.items():
        ins, vol = t[0], t[1]
        note = midi(t[2]) if len(t) > 2 and t[2] else 60
        e, p = (t[3], t[4]) if len(t) > 3 else (None, 0)
        out[ch_] = (ins, vol, note, e, p)
    return out


def drums(s, start, ch, kitmap, bars):
    for b, pat in enumerate(bars):
        pat = pat.replace(' ', '')
        assert len(pat) == s.bar, (s.name, pat)
        for r, c in enumerate(pat):
            if c in '.-':
                continue
            ins, vol, note, e, p = kitmap[c]
            s.put(start + b * s.bar + r, ch, n=note - 11, i=ins, v=vol, e=e, p=p)


def ramp(s, start, rows, ch, v0, v1):
    """The volumes of the notes on a channel, from v0 to v1 over so many rows."""
    for r in range(rows):
        c = s.cells.get((start + r, ch))
        if c and 0 < c.get('n', 0) < 97:
            c['v'] = int(round(v0 + (v1 - v0) * r / max(1, rows - 1)))


FLAGS = '!~_v.*'


def parse(text):
    """'C5/2 r/4 F5/4!~' -> [(row, midi or None, rows, flags)], rows in all."""
    out, pos = [], 0
    for tok in text.split():
        flags = ''
        while tok[-1] in FLAGS:
            flags += tok[-1]
            tok = tok[:-1]
        name, length = tok.split('/') if '/' in tok else (tok, '2')
        length = int(length)
        out.append((pos, None if name == 'r' else midi(name), length, flags))
        pos += length
    return out, pos


def melody(s, start, ch, ins, bars, vol=48, gate=1.0, vib=0x52, vib_after=3, trem=None, transpose=0, accent=8,
           glide=0x10, fall=0x0C):
    """A tune. ! accent, ~ vibrato (also on any note of 6 rows or more), _ glide from the note before, v fall away at
    the end, . short, * rolled (retriggered). A note followed by a rest is let go where the rest begins."""
    text = ' '.join(bars) if isinstance(bars, (list, tuple)) else bars
    ev, total = parse(text)
    if isinstance(bars, (list, tuple)):
        assert total == len(bars) * s.bar, (s.name, total, len(bars) * s.bar, text)
    for idx, (pos, m, l, fl) in enumerate(ev):
        if m is None:
            continue
        r = start + pos
        v = min(64, vol + (accent if '!' in fl else 0))
        n = m + transpose - 11
        if '_' in fl:
            s.put(r, ch, n=n, v=v, e=3, p=glide)
            for k in range(1, min(3, l)):   # sliding on, if it is wider than a row's worth
                s.put(r + k, ch, e=3, p=0)
        else:
            s.put(r, ch, n=n, i=ins, v=v)
        fall_from = l // 2 if 'v' in fl else l
        if '*' in fl:
            for k in range(0, l):
                s.put(r + k, ch, e=27, p=0x03)
        elif trem and l >= 4:
            for k in range(2, fall_from):
                s.put(r + k, ch, e=7, p=trem)
        elif vib and ('~' in fl or l >= 6):
            for k in range(vib_after, fall_from):
                s.put(r + k, ch, e=4, p=vib)
        if 'v' in fl:
            for k in range(fall_from, l):
                s.put(r + k, ch, e=2, p=fall, vc=0x63)
        g = 1 if '.' in fl else max(1, min(l, int(round(l * gate))))
        nxt = ev[idx + 1][1] if idx + 1 < len(ev) else None
        if g < l or nxt is None:
            s.off(r + g, ch)


def harmonize(bars, key, prog, minor=False, bar=16):
    """A second voice below the tune: a note held a beat's half or more takes the nearest tone of the chord under it a
    third below (else a fourth or a sixth); a quick one moves a third down the key, one out of the key a major or
    minor third, whichever lands in it."""
    scale = [(PC[key[0]] + (-1 if 'b' in key[1:] else 1 if '#' in key[1:] else 0) + i) % 12
             for i in ([0, 2, 3, 5, 7, 8, 10] if minor else [0, 2, 4, 5, 7, 9, 11])]
    chg = changes_of(prog, bar)

    def diatonic(m):
        if m % 12 not in scale:
            return next((m - d for d in (4, 3) if (m - d) % 12 in scale), m - 3)
        for _ in range(2):
            m -= 1
            while m % 12 not in scale:
                m -= 1
        return m

    def below(m, row, length):
        root, ivs = chord_at(chg, row)[1]
        pcs = set((root + i) % 12 for i in ivs)
        if length >= 2:
            for d in (3, 4, 5, 8, 9):
                if (m - d) % 12 in pcs:
                    return m - d
        return diatonic(m)

    text = ' '.join(bars)
    out, pos = [], 0
    for tok in text.split():
        flags = ''
        while tok[-1] in FLAGS:
            flags += tok[-1]
            tok = tok[:-1]
        name, length = tok.split('/')
        if name != 'r':
            m = below(midi(name), pos, int(length))
            name = NAME[m % 12] + str(m // 12 - 1)
        out.append('%s/%s%s' % (name, length, flags.replace('!', '')))
        pos += int(length)
    return [' '.join(out)] + [''] * (len(bars) - 1)   # as many 'bars', so that melody() checks the length


NAME = ['C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'G#', 'A', 'Bb', 'B']


def changes_of(prog, bar):
    out = []
    for b, txt in enumerate(prog):
        parts = txt.split()
        for j, p in enumerate(parts):
            out.append((b * bar + j * bar // len(parts), chord(p)))
    return out


def chord_at(ch, row):
    cur = ch[0]
    for c in ch:
        if c[0] <= row:
            cur = c
    return cur


def chord_after(ch, row, after):
    for c in ch:
        if c[0] > row:
            return c[1]
    return chord(after) if after else ch[0][1]


def voice(ch, n, lo, hi, prev=None):
    root, ivs = ch
    pcs = [(root + i) % 12 for i in ivs]
    if len(pcs) > n:
        prio = [1, 3, 4, 2, 0]
        chosen = [pcs[i] for i in prio if i < len(pcs)][:n]
    else:
        chosen = pcs + [root] * (n - len(pcs))
    opts = [[m for m in range(lo, hi + 1) if m % 12 == pc] for pc in chosen]
    best, best_cost = None, None
    centre = (lo + hi) / 2.0
    for combo in itertools.product(*opts):
        if len(set(combo)) < len(combo):
            continue
        c = sorted(combo)
        if c[-1] - c[0] > 14:
            continue
        cost = 0.25 * abs(sum(c) / float(len(c)) - centre)
        if prev:
            cost += sum(abs(a - b) for a, b in zip(c, prev))
        if best is None or cost < best_cost:
            best, best_cost = c, cost
    assert best, (ch, n, lo, hi)
    return best


def per_bar(pattern, b):
    """A pattern for every bar, or a list of them a bar each, round again."""
    if pattern and isinstance(pattern[0], list):
        return pattern[b % len(pattern)]
    return pattern


def comp(s, start, prog, chs, ins, rhythm, lo, hi, strum=0, scale=1.0):
    """Chords on so many channels, voiced near each other: rhythm is (row, rows held or 0 to ring, volume)."""
    ch = changes_of(prog, s.bar)
    prev = None
    for b in range(len(prog)):
        for r, l, v in per_bar(rhythm, b):
            row = b * s.bar + r
            vo = voice(chord_at(ch, row)[1], len(chs), lo, hi, prev)
            prev = vo
            for k, (c, m) in enumerate(zip(chs, vo)):
                e, p = (0xE, 0xD0 + k * strum) if strum and k else (None, 0)
                s.put(start + row, c, n=m - 11, i=ins, v=v * scale, e=e, p=p)
                if l:
                    s.off(start + row + l, c)


def arp(s, start, prog, ch, ins, steps, every, vol, lo, hi, n=3, accent=None):
    """A chord broken: steps index its notes low to high (and the lowest an octave up after them)."""
    chg = changes_of(prog, s.bar)
    prev = None
    for b in range(len(prog)):
        for k in range(s.bar // every):
            row = b * s.bar + k * every
            vo = voice(chord_at(chg, row)[1], n, lo, hi, prev)
            prev = vo
            tones = vo + [vo[0] + 12, vo[1] + 12]
            m = tones[steps[k % len(steps)]]
            v = vol + (accent if accent and k % 4 == 0 else 0)
            s.put(start + row, ch, n=m - 11, i=ins, v=v)


def bass_note(what, cur, nxt, lo):
    root = lo + (cur[0] - lo) % 12
    ivs = cur[1]
    third = 3 if 3 in ivs else 4
    sev = 11 if 11 in ivs else 10
    fifth = 6 if (6 in ivs and 7 not in ivs) else 7
    nroot = lo + (nxt[0] - lo) % 12
    return {'R': root, '8': root + 12, '5': root + fifth, '5-': root + fifth - 12, '3': root + third, '7': root + sev,
            'b5': root + 6, 'A': nroot - 1, 'a': nroot + 1, 'N': nroot}[what]


def bass(s, start, prog, ch, ins, pattern, lo, after=None, scale=1.0, skip=()):
    """A bass line from chord to chord: (row, R 5 5- 8 3 7 b5 A(pproach from below) a N, rows or 0, volume)."""
    chg = changes_of(prog, s.bar)
    for b in range(len(prog)):
        if b in skip:
            continue
        for r, what, l, v in per_bar(pattern, b):
            row = b * s.bar + r
            cur = chord_at(chg, row)[1]
            nxt = chord_after(chg, row, after)
            m = bass_note(what, cur, nxt, lo)
            s.put(start + row, ch, n=m - 11, i=ins, v=v * scale)
            if l:
                s.off(start + row + l, ch)


def riff(s, start, prog, ch, ins, minor, major, lo, vol=56, skip=()):
    """A bass riff in semitones from each bar's root, the minor or major one as the chord is."""
    for b, txt in enumerate(prog):
        if b in skip:
            continue
        root, ivs = chord(txt.split()[0])
        lines = minor if 3 in ivs else major
        base = lo + (root - lo) % 12
        pos = 0
        for tok in lines[b % len(lines)].split():
            name, l = tok.split('/')
            l = int(l)
            if name != 'r':
                s.put(start + b * s.bar + pos, ch, n=base + int(name) - 11, i=ins, v=vol)
                s.off(start + b * s.bar + pos + l, ch)
            pos += l
        assert pos == s.bar, (s.name, lines)


def walk(s, start, prog, ch, ins, lo, vol=46, after=None, seed=4):
    """A walking bass, a note a beat: the root as a chord begins, a step to the next one's root before it changes."""
    chg = changes_of(prog, s.bar)
    total = len(prog) * s.bar
    q = s.bar // 4
    rnd = random.Random(seed)
    prev = lo + 5

    def near(pc, ref):
        return min((m for m in range(lo, lo + 20) if m % 12 == pc), key=lambda m: abs(m - ref))
    for beat in range(total // q):
        row = beat * q
        start_row, cur = chord_at(chg, row)
        nxt_row = row + q
        nxt = chord_at(chg, nxt_row)[1] if nxt_row < total else (chord(after) if after else chg[0][1])
        changing = nxt_row >= total or chord_at(chg, nxt_row)[0] != start_row
        if start_row == row:
            m = near(cur[0], prev)
        elif changing:
            target = near(nxt[0], prev)
            m = target - 1 if rnd.random() < 0.6 else target + 1
        else:
            options = [(cur[0] + i) % 12 for i in cur[1][1:3]] + [cur[0]]
            cands = [near(pc, prev) for pc in options]
            cands = [c for c in cands if c != prev] or cands
            m = rnd.choice(cands)
        v = vol + (4 if beat % 2 == 0 else 0)
        s.put(start + row, ch, n=m - 11, i=ins, v=v)
        prev = m


def echo(s, src, dst, delays, first=0, last=None, pan_vol=None):
    """Another channel plays a channel's notes again, later and quieter: delays are (rows, volume factor)."""
    last = last if last is not None else s.end
    notes = sorted((r, c) for (r, ch), c in s.cells.items() if ch == src and first <= r < last and 'n' in c)
    for idx, (r, c) in enumerate(notes):
        if c['n'] == 97:
            continue
        end = notes[idx + 1][0] if idx + 1 < len(notes) else r + 4
        for d, f in delays:
            row = r + d
            if row >= s.end:
                continue
            ins = c.get('i')
            if ins is None:
                continue
            s.put(row, dst, n=c['n'], i=ins, v=c.get('v', 48) * f)
            s.off(row + (end - r), dst)


# ------------------------------------------------------------------------------------------------------------ the tunes
# The hook, in F: sol sol mi DO', and the run up into it.
TITLE_A = ["C5/2 C5/1 A4/1 F5/4! E5/2 F5/2 C5/4",
           "r/1 A4/1 Bb4/1 B4/1 C5/2 D5/2 C5/2 A4/2 F4/4",
           "D5/2 D5/1 Bb4/1 F5/4! D5/2 C5/2 Bb4/4",
           "C5/2 E5/2 G5/2 Bb5/2 A5/1 G5/1 E5/2 C5/2 r/2",
           "C5/2 C5/1 A4/1 F5/4! E5/2 F5/2 C5/4",
           "r/1 A4/1 Bb4/1 B4/1 C5/2 D5/2 F#5/2 A5/2 C6/3 A5/1",
           "Bb5/2 A5/1 G5/1 F5/2 D5/2 C5/2 E5/2 G5/2 E5/2"]
TITLE_A8_AGAIN = "F5/4! r/2 C5/1 r/1 F4/4v r/1 A4/1 Bb4/1 B4/1"
TITLE_A8_ON = "F5/4! r/4 E5/2 F5/2 G5/2 G#5/2"
TITLE_A8_END = "F5/4! r/2 C5/1 r/1 F4/4v r/4"
TITLE_PROG_A = ['F', 'F', 'Bb', 'C7', 'F', 'D7', 'Gm7 C7', 'F']
TITLE_B = ["A5/6 G5/2 F5/4 E5/2 D5/2", "F5/8 D5/4 Bb4/4", "G5/6 F5/2 D5/4 Bb4/2 D5/2", "C5/12~ r/4",
           "E5/6 D5/2 C5/4 B4/2 A4/2", "F5/8 A5/4 F5/4", "G5/4 F5/2 E5/2 D5/2 B4/2 G4/4"]
TITLE_PROG_B = ['Dm', 'Bb', 'Gm', 'C', 'Am', 'Dm', 'G7', 'C7']
BASS_BOUNCE = [(0, 'R', 3, 60), (3, 'R', 1, 40), (4, '8', 2, 48), (6, '5', 2, 44), (8, 'R', 2, 56), (10, '8', 2, 42),
               (12, '5', 2, 48), (14, 'A', 2, 44)]
OFFBEATS = [(2, 2, 32), (6, 2, 28), (10, 2, 32), (14, 2, 28)]
PUSH = [(2, 2, 32), (6, 2, 28), (10, 2, 32), (13, 3, 34)]


def transpose(bars, semis):
    def one(text):
        out = []
        for tok in text.split():
            flags = ''
            while tok[-1] in FLAGS:
                flags += tok[-1]
                tok = tok[:-1]
            name, length = tok.split('/')
            if name != 'r':
                m = midi(name) + semis
                name = NAME[m % 12] + str(m // 12 - 1)
            out.append('%s/%s%s' % (name, length, flags))
        return ' '.join(out)
    return [one(b) for b in bars]


def song_title():
    s = Song('title', 'Angry Turds', 144, 10)
    LEAD, CTR, BASS, C1, C2, C3, KICK, SNR, HAT, FX = range(10)
    lead, kaz, bs = s.use('chip', 120), s.use('kazoo', 160), s.use('slap')
    stab, pad = s.use('stab'), s.use('pad')
    kick, snare, hc, ho = s.use('kick'), s.use('snare', 140), s.use('hatc', 172), s.use('hato', 172)
    crash, tom, bloop = s.use('crash', 96), s.use('tom', 110), s.use('bloop', 150)
    s.chpan = {C1: 84, C2: 128, C3: 172}
    KK = kit({'X': (kick, 64), 'x': (kick, 44)})
    KS = kit({'X': (snare, 54), 'x': (snare, 38), 'o': (snare, 20)})
    KH = kit({'x': (hc, 34), 'o': (hc, 20), 'O': (ho, 28)})
    KF = kit({'C': (crash, 46), 'T': (tom, 44, 'A3'), 't': (tom, 44, 'D3'), 'b': (bloop, 34, 'C5'), 'B': (bloop, 34, 'G5')})
    I, A1, A2, B, BR, A3 = 0, 64, 192, 320, 448, 576
    s.restart_row = A1
    chords_ = [C1, C2, C3]
    groove_k = ["X.....x.X.x....."] * 7 + ["X.....x.X.x...x."]
    groove_s = ["....X.......X..."] * 7 + ["....X.....x.xXXX"]
    fills = ["C..............."] + ["." * 16] * 6 + ["........T.T.t.t."]

    # Intro: the band vamps, the kazoo teases the hook, the lead runs up into it.
    pi = ['F', 'F', 'Bb', 'C7']
    comp(s, I, pi, chords_, stab, OFFBEATS, 55, 72)
    bass(s, I, pi, BASS, bs, BASS_BOUNCE, 29)
    drums(s, I, KICK, KK, ["X.......X.......", "X.....x.X.x.....", "X.....x.X.x.....", "X.....x.X.x....."])
    drums(s, I, SNR, KS, ["." * 16, "....x.......x...", "....X.......X...", "....X.....x.xXXX"])
    drums(s, I, HAT, KH, ["x.o.x.o.x.o.x.o."] * 4)
    drums(s, I, FX, KF, ["C" + "." * 15, "." * 16, "." * 16, "........T.T.t.t."])
    melody(s, I + 32, CTR, kaz, "C5/2 C5/1 A4/1 F5/4 r/8", vol=40)
    melody(s, I + 48, LEAD, lead, "r/12 r/1 A4/1 Bb4/1 B4/1", vol=44)

    # A: the hook.
    melody(s, A1, LEAD, lead, TITLE_A + [TITLE_A8_AGAIN], vol=48)
    comp(s, A1, TITLE_PROG_A, chords_, stab, OFFBEATS, 55, 72)
    bass(s, A1, TITLE_PROG_A, BASS, bs, BASS_BOUNCE, 29)
    drums(s, A1, KICK, KK, groove_k)
    drums(s, A1, SNR, KS, groove_s)
    drums(s, A1, HAT, KH, ["x.o.x.o.x.o.x.o."] * 8)
    drums(s, A1, FX, KF, fills)

    # A again: the kazoo a third below, the chords pushed, the hats busier.
    melody(s, A2, LEAD, lead, TITLE_A + [TITLE_A8_ON], vol=48)
    melody(s, A2, CTR, kaz, harmonize(TITLE_A + [TITLE_A8_ON], 'F', TITLE_PROG_A), vol=32)
    comp(s, A2, TITLE_PROG_A, chords_, stab, PUSH, 55, 72)
    bass(s, A2, TITLE_PROG_A, BASS, bs, BASS_BOUNCE, 29)
    drums(s, A2, KICK, KK, groove_k)
    drums(s, A2, SNR, KS, groove_s)
    drums(s, A2, HAT, KH, ["xoxoxoxoxoxoxoxo"] * 8)
    drums(s, A2, FX, KF, fills)

    # B: a longer line over a pad, the drums at half time; the kazoo answers.
    melody(s, B, LEAD, lead, TITLE_B + ["C5/2 r/2 E5/2 G5/2 Bb5/4 A5/2 G5/2"], vol=46)
    melody(s, B + 48, CTR, kaz, "r/4 G4/2 A4/2 Bb4/2 C5/2 E5/4", vol=30)
    comp(s, B, TITLE_PROG_B, chords_, pad, [(0, 16, 26)], 55, 72)
    bass(s, B, TITLE_PROG_B, BASS, bs, BASS_BOUNCE, 29, scale=0.9)
    drums(s, B, KICK, KK, ["X.......X.......", "X.......X.....x.", "X.......X.......", "X.......X.x....."] * 2)
    drums(s, B, SNR, KS, ["........X.......", "........X.......", "........X.......", "........X...x.xx"] * 2)
    drums(s, B, HAT, KH, ["x.o.x.o.x.o.x.o."] * 8)
    drums(s, B, FX, KF, ["C" + "." * 15] + ["." * 16] * 6 + ["........T.T.t.t."])

    # Bridge: stop-time calls and kazoo answers, a bloop in each gap, then a build up to the hook.
    pb = ['Bb', 'C', 'Am', 'Dm', 'Bb', 'C', 'Db', 'C7']
    melody(s, BR, LEAD, lead, ["F5/3 F5/1 D5/2 Bb4/2 r/8", "G5/3 G5/1 E5/2 C5/2 r/8", "A5/3 A5/1 E5/2 C5/2 r/8",
                               "D5/4 F5/4 A5/8~", "Bb5/4 A5/2 G5/2 F5/4 D5/4", "E5/4 G5/4 C6/8~",
                               "Db6/2 Ab5/2 F5/2 Db5/2 F5/4 Ab5/4", "G5/8~ E5/2 C5/2 r/1 A4/1 Bb4/1 B4/1"], vol=48)
    melody(s, BR, CTR, kaz, ["r/8 Bb4/2 C5/2 D5/4", "r/8 C5/2 D5/2 E5/4", "r/8 A4/2 B4/2 C5/4", "r/16",
                             "G5/4 F5/2 Eb5/2 D5/4 Bb4/4", "C5/4 E5/4 G5/8", "Ab5/2 F5/2 Db5/2 Ab4/2 Db5/4 F5/4",
                             "E5/8 C5/2 G4/2 r/4"], vol=34)
    hits = [(0, 2, 40), (6, 2, 36)]
    drive = [(r, 2, 34 if r % 4 == 0 else 28) for r in range(0, 16, 2)]
    comp(s, BR, pb, chords_, stab, [hits, hits, hits, hits + [(10, 2, 36)], OFFBEATS, OFFBEATS, drive, drive], 55, 72)
    stop = [(0, 'R', 2, 60), (6, 'R', 2, 50)]
    bass(s, BR, pb, BASS, bs, [stop, stop, stop, stop + [(10, '5', 2, 50), (14, 'A', 2, 50)], BASS_BOUNCE,
                               BASS_BOUNCE, BASS_BOUNCE, BASS_BOUNCE], 29)
    drums(s, BR, KICK, KK, ["X.....X........."] * 3 + ["X.....X...X....."] + ["X.....x.X.x....."] * 2
          + ["X...X...X...X...", "X...X...X...X.X."])
    drums(s, BR, SNR, KS, ["......X........."] * 3 + ["......X...X....."] + ["....X.......X..."] * 2
          + ["x.x.x.x.x.x.x.x.", "xxxxxxxxXXXXXXXX"])
    ramp(s, BR + 96, 32, SNR, 18, 58)
    drums(s, BR, HAT, KH, ["x...x...x...x..."] * 4 + ["x.o.x.o.x.o.x.o."] * 2 + ["x.x.x.x.x.x.x.x."] * 2)
    drums(s, BR, FX, KF, ["C...........b...", "............B...", "............b.B.", "." * 16, "." * 16,
                          "." * 16, "." * 16, "." * 16])

    # A, the last time round: everything, and a fill back to the top.
    melody(s, A3, LEAD, lead, TITLE_A + [TITLE_A8_AGAIN], vol=50)
    melody(s, A3, CTR, kaz, harmonize(TITLE_A + [TITLE_A8_AGAIN], 'F', TITLE_PROG_A), vol=32)
    comp(s, A3, TITLE_PROG_A, chords_, stab, PUSH, 55, 72)
    bass(s, A3, TITLE_PROG_A, BASS, bs, BASS_BOUNCE, 29)
    drums(s, A3, KICK, KK, groove_k)
    drums(s, A3, SNR, KS, groove_s[:7] + ["....X...x.x.XXXX"])
    drums(s, A3, HAT, KH, ["x.O.x.o.x.O.x.o."] * 8)
    drums(s, A3, FX, KF, ["C" + "." * 15, "." * 16, "." * 16, "." * 16, "C" + "." * 15, "." * 16, "." * 16,
                          "........T.T.t.t."])
    s.length = 704
    return s


def song_bathroom():
    s = Song('bathroom', 'Bathroom Brawl', 136, 11)
    CLAR, ACC, C1, C2, C3, TUBA, KICK, SNR, CYM, DUCK, FX = range(11)
    clar, acc, tuba = s.use('clarinet', 150), s.use('accordion', 100), s.use('tuba')
    duck, kick, snare, crash = s.use('duck', 180), s.use('kick'), s.use('snare', 140), s.use('crash', 90)
    whoosh, bloop = s.use('whoosh', 110), s.use('bloop', 150)
    s.chpan = {C1: 90, C2: 128, C3: 166}
    chords_ = [C1, C2, C3]
    KK = kit({'X': (kick, 50), 'x': (kick, 36)})
    KS = kit({'x': (snare, 24), 'X': (snare, 44), 'o': (snare, 16)})
    KC = kit({'C': (crash, 42)})
    I, A1, A2, B, C, A3 = 0, 64, 192, 320, 448, 576
    s.restart_row = A1
    OOM = [(0, 'R', 2, 58), (4, '5-', 2, 50), (8, 'R', 2, 56), (12, '5-', 2, 50)]
    OOM_WALK = [(0, 'R', 2, 58), (4, '5-', 2, 50), (8, '3', 2, 52), (12, 'A', 2, 50)]
    PAH = [(2, 2, 30), (6, 2, 26), (10, 2, 30), (14, 2, 26)]
    pa = ['Bb', 'F7', 'F7', 'Bb', 'Bb', 'Eb', 'F7', 'Bb']
    A = ["F5/2 F5/1 D5/1 Bb5/4! A5/2 Bb5/2 F5/4",
         "Eb5/2 D5/2 C5/2 A4/2 F4/2 A4/2 C5/2 Eb5/2",
         "Eb5/4 r/2 C5/1 D5/1 Eb5/2 F5/2 G5/2 A5/2",
         "Bb5/4! F5/2 D5/2 Bb4/4 r/4",
         "F5/2 F5/1 D5/1 Bb5/4! A5/2 Bb5/2 F5/4",
         "G5/2 G5/1 Eb5/1 C6/4! Bb5/2 G5/2 Eb5/4",
         "D5/2 F5/2 A5/2 C6/2 Eb6/2 D6/2 C6/2 A5/2"]
    A8 = "Bb5/4 F5/2 D5/2 Bb4/4 r/4"
    A8_ON = "Bb5/4 F5/2 D5/2 Bb4/2 C5/2 D5/2 F5/2"
    groove_k = ["X...x...X...x..."] * 8
    groove_s = ["..x...x...x...x."] * 7 + ["..x...x...X.XXXX"]

    def squeaks(start, rows_notes):
        for r, note in rows_notes:
            s.put(start + r, DUCK, n=midi(note) - 11, i=duck, v=40)

    # Intro: a flush, the tuba clears its throat, then the oom-pah starts.
    s.put(I, FX, n=midi('C6') - 11, i=whoosh, v=44)
    for r in range(1, 22):
        s.put(I + r, FX, e=2, p=0x05, v=max(0, 44 - r * 2))
    s.off(I + 22, FX)
    s.put(I + 20, FX, n=midi('C5') - 11, i=bloop, v=40)
    s.put(I + 24, FX, n=midi('G4') - 11, i=bloop, v=36)
    pi = ['Bb', 'Bb', 'F7', 'F7']
    bass(s, I, pi, TUBA, tuba, [[], [(0, 'R', 2, 56), (8, '5-', 2, 50)], OOM, OOM_WALK], 31)
    comp(s, I, pi, chords_, acc, [[], [], PAH, PAH], 58, 72)
    drums(s, I, KICK, KK, ["." * 16, "." * 16, "X...x...X...x...", "X...x...X...x..."])
    drums(s, I, SNR, KS, ["." * 16, "." * 16, "..x...x...x...x.", "..x...x...X.XXXX"])
    melody(s, I + 48, CLAR, clar, "r/10 C5/2 D5/2 Eb5/2", vol=44)

    # A: the clarinet, the duck in the gaps.
    melody(s, A1, CLAR, clar, A + [A8], vol=50, gate=0.85)
    bass(s, A1, pa, TUBA, tuba, [OOM, OOM, OOM, OOM_WALK], 31)
    comp(s, A1, pa, chords_, acc, PAH, 58, 72)
    drums(s, A1, KICK, KK, groove_k)
    drums(s, A1, SNR, KS, groove_s)
    drums(s, A1, CYM, KC, ["C" + "." * 15] + ["." * 16] * 7)
    squeaks(A1, [(48 + 12, 'D6'), (48 + 14, 'A6'), (112 + 12, 'A6'), (112 + 14, 'D6')])

    # A again: the accordion a third below.
    melody(s, A2, CLAR, clar, A + [A8_ON], vol=50, gate=0.85)
    melody(s, A2, ACC, acc, harmonize(A + [A8_ON], 'Bb', pa), vol=34, gate=0.85)
    bass(s, A2, pa, TUBA, tuba, [OOM, OOM, OOM, OOM_WALK], 31)
    comp(s, A2, pa, chords_, acc, PAH, 58, 72)
    drums(s, A2, KICK, KK, groove_k)
    drums(s, A2, SNR, KS, groove_s)
    drums(s, A2, CYM, KC, ["C" + "." * 15] + ["." * 16] * 7)
    squeaks(A2, [(48 + 12, 'E6'), (48 + 14, 'B6')])

    # B: the trio, in E flat: the accordion sings, the clarinet a third below.
    pb = ['Eb', 'Eb', 'Bb', 'Bb', 'F7', 'F7', 'Bb', 'Bb F7']
    Bt = ["G5/6 F5/2 Eb5/4 Bb4/4", "C5/4 Eb5/4 G5/4 Bb5/4", "Bb5/6 A5/2 G5/4 F5/4", "D5/12 r/4",
          "C5/4 D5/2 Eb5/2 F5/4 A5/4", "C6/6 Bb5/2 A5/4 F5/4", "D5/4 F5/4 Bb5/4 D6/4", "Bb5/4 r/4 F5/2 G5/2 A5/2 C6/2"]
    melody(s, B, ACC, acc, Bt, vol=48, vib=0)
    melody(s, B, CLAR, clar, harmonize(Bt, 'Bb', pb), vol=34)
    bass(s, B, pb, TUBA, tuba, [OOM, OOM, OOM, OOM_WALK], 31)
    comp(s, B, pb, chords_, acc, PAH, 58, 72, scale=0.85)
    drums(s, B, KICK, KK, groove_k)
    drums(s, B, SNR, KS, groove_s)
    drums(s, B, CYM, KC, ["C" + "." * 15] + ["." * 16] * 7)
    squeaks(B, [(48 + 12, 'C6'), (48 + 14, 'G6')])

    # C: the tuba takes the tune, two octaves down, and the duck answers it.
    melody(s, C, TUBA, tuba, A + [A8_ON], vol=56, transpose=-24, gate=0.8)
    comp(s, C, pa, chords_, acc, PAH, 58, 72)
    drums(s, C, KICK, KK, ["X...X...X...X..."] * 8)
    drums(s, C, SNR, KS, ["..o...o...o...o."] * 7 + ["..x...x...X.XXXX"])
    drums(s, C, CYM, KC, ["C" + "." * 15] + ["." * 16] * 7)
    squeaks(C, [(16 + 0, 'D6'), (48 + 12, 'D6'), (48 + 13, 'F6'), (48 + 14, 'A6'), (80 + 8, 'G6'),
                (112 + 12, 'A6'), (112 + 14, 'D7')])

    # A, the last time: clarinet and accordion together, an octave apart.
    melody(s, A3, CLAR, clar, A + [A8], vol=50, gate=0.85)
    melody(s, A3, ACC, acc, A + [A8], vol=38, gate=0.85, transpose=-12)
    bass(s, A3, pa, TUBA, tuba, [OOM, OOM, OOM, OOM_WALK], 31)
    comp(s, A3, pa, chords_, acc, PAH, 58, 72)
    drums(s, A3, KICK, KK, groove_k)
    drums(s, A3, SNR, KS, groove_s)
    drums(s, A3, CYM, KC, ["C" + "." * 15, "." * 16, "." * 16, "." * 16, "C" + "." * 15, "." * 16, "." * 16, "." * 16])
    squeaks(A3, [(48 + 12, 'D6'), (48 + 14, 'A6'), (112 + 12, 'A6'), (112 + 13, 'F6'), (112 + 14, 'D6')])
    s.length = 704
    return s


def song_festival():
    s = Song('festival', 'Festival Portaloo', 128, 11)
    LEAD, HARM, BASS, C1, C2, C3, ARP, KICK, CLAP, HAT, FX = range(11)
    lead, stab, bs = s.use('sslead', 128), s.use('ssstab'), s.use('sawbass')
    pad, pl = s.use('pad'), s.use('pluck', 150)
    kick, clap, snare = s.use('kick'), s.use('clap', 120), s.use('snare', 136)
    hc, ho, crash, riser = s.use('hatc', 170), s.use('hato', 170), s.use('crash', 90), s.use('whoosh', 128)
    s.chpan = {C1: 72, C2: 128, C3: 184}
    chords_ = [C1, C2, C3]
    KK = kit({'X': (kick, 64), 'x': (kick, 48)})
    KC = kit({'X': (clap, 50), 'x': (clap, 34), 'S': (snare, 40), 'R': (snare, 40, 'C4', 27, 0x03)})
    KH = kit({'x': (hc, 28), 'o': (hc, 18), 'O': (ho, 30)})
    KF = kit({'C': (crash, 48)})
    I, BU1, DA, BRK, BU2, DB = 0, 128, 192, 320, 448, 512
    s.restart_row = BRK
    pg = ['G', 'D', 'Em', 'C']
    pdrop = ['G', 'D', 'Em', 'C', 'G', 'D', 'Em', 'C D']
    pbrk = ['Em', 'C', 'G', 'D', 'Em', 'C', 'G', 'D']
    pbu = ['C', 'C', 'D', 'D']
    DROP = ["D5/2 D5/1 B4/1 G5/3! F#5/1 G5/2 A5/2 B5/2 G5/2",
            "A5/3 F#5/1 r/2 D5/2 A5/2 G5/2 F#5/2 D5/2",
            "E5/2 E5/1 B4/1 G5/3 F#5/1 E5/2 G5/2 B5/2 E6/2",
            "D6/3 C6/1 r/2 B5/2 A5/2 G5/2 E5/2 D5/2",
            "D5/2 D5/1 B4/1 G5/3! F#5/1 G5/2 A5/2 B5/2 G5/2",
            "A5/3 F#5/1 r/2 D5/2 F#5/2 A5/2 D6/2 C6/2",
            "B5/3 G5/1 r/2 E5/2 G5/2 B5/2 E6/2 D6/2",
            "C6/4 G5/2 E5/2 F#5/2 A5/2 D6/4"]
    BOUNCE = [(2, 'R', 2, 58), (6, '8', 2, 50), (10, 'R', 2, 58), (14, '8', 2, 50)]
    STABS = [(0, 3, 36), (3, 3, 30), (6, 2, 30), (10, 3, 36), (13, 3, 30)]
    four = "X...X...X...X..."
    up16 = [0, 1, 2, 3, 1, 2, 3, 4, 0, 1, 2, 3, 1, 2, 3, 4]

    def build(at, hook_vol):
        comp(s, at, pbu, chords_, pad, [(0, 16, 26)], 55, 72)
        arp(s, at, pbu, ARP, pl, up16, 1, 22, 60, 76, accent=6)
        bass(s, at, pbu, BASS, bs, [(0, 'R', 14, 44)], 31)
        drums(s, at, KICK, KK, [four, four, four, "." * 16])
        drums(s, at, CLAP, KC, ["S...S...S...S...", "S.S.S.S.S.S.S.S.", "SSSSSSSSSSSSSSSS", "RRRRRRRRRRRR...."])
        ramp(s, at, 64, CLAP, 14, 54)
        s.put(at, FX, n=midi('C4') - 11, i=riser, v=6)
        for r in range(1, 60):
            s.put(at + r, FX, e=1, p=0x01, v=6 + 42 * r / 59.0)
        s.off(at + 60, FX)
        melody(s, at, LEAD, lead, ["G4/2 G4/1 E4/1 C5/4 r/8", "G5/2 G5/1 E5/1 C6/4 r/8",
                                   "A4/2 A4/1 F#4/1 D5/4 E5/2 F#5/2 G5/2 G#5/2", "A5/8~ r/8"], vol=hook_vol)

    # Intro: a plucked arpeggio over the kick, the hats, the claps and the bass coming in.
    arp(s, I, pg * 2, ARP, pl, [0, 1, 2, 3, 2, 1, 2, 3], 2, 30, 60, 76, accent=6)
    drums(s, I, KICK, KK, [four] * 7 + ["X...X...X...X.X."])
    drums(s, I, HAT, KH, ["." * 16] * 2 + ["..x...x...x...x."] * 2 + ["..O...O...O...O."] * 4)
    drums(s, I, CLAP, KC, ["." * 16] * 4 + ["....X.......X..."] * 3 + ["....X.......X.xx"])
    bass(s, I + 64, pg, BASS, bs, BOUNCE, 31, scale=0.8)
    melody(s, I + 96, LEAD, lead, ["D5/2 D5/1 B4/1 G5/4 r/8", "E5/2 E5/1 C5/1 A5/4 r/8"], vol=40)
    build(BU1, 42)

    def drop(at, harmony):
        melody(s, at, LEAD, lead, DROP, vol=50)
        if harmony:
            melody(s, at, HARM, lead, harmonize(DROP, 'G', pdrop), vol=34)
        else:
            melody(s, at, HARM, pl, DROP, vol=30, transpose=12)
        comp(s, at, pdrop, chords_, stab, STABS, 55, 72)
        bass(s, at, pdrop, BASS, bs, BOUNCE, 31)
        arp(s, at, pdrop, ARP, pl, up16, 1, 16, 60, 76)
        drums(s, at, KICK, KK, [four] * 8)
        drums(s, at, CLAP, KC, ["....X.......X..."] * 7 + ["....X.......X.XX"])
        hats = "x.O.x.O.x.O.x.O." if not harmony else "xxOxxxOxxxOxxxOx"
        drums(s, at, HAT, KH, [hats] * 8)
        drums(s, at, FX, KF, ["C" + "." * 15, "." * 16, "." * 16, "." * 16, "C" + "." * 15, "." * 16, "." * 16, "." * 16])

    drop(DA, False)

    # Break: no kick, a pad, the arpeggio running, a slow tune.
    comp(s, BRK, pbrk, chords_, pad, [(0, 16, 28)], 55, 72)
    arp(s, BRK, pbrk, ARP, pl, up16, 1, 22, 60, 76, accent=6)
    bass(s, BRK, pbrk, BASS, bs, [(0, 'R', 14, 40)], 31)
    BT = ["G5/8 F#5/4 E5/4", "E5/8 D5/4 C5/4", "D5/12 B4/4", "A4/8 r/8",
          "G5/8 B5/4 E6/4", "C6/8 B5/4 G5/4", "B5/8 A5/4 G5/4", "A5/16"]
    melody(s, BRK, LEAD, lead, BT, vol=38)
    melody(s, BRK, HARM, pl, BT, vol=26, transpose=12)
    drums(s, BRK, HAT, KH, ["." * 16] * 4 + ["x...x...x...x..."] * 4)
    drums(s, BRK, CLAP, KC, ["." * 16] * 4 + ["....x.......x..."] * 4)
    drums(s, BRK, KICK, KK, ["." * 16] * 6 + ["X.......X.......", "X.......X...X..."])
    build(BU2, 46)
    drop(DB, True)
    drums(s, DB + 112, CLAP, KC, ["....X...X.X.XXXX"])
    s.length = 640
    return s


def song_woods():
    s = Song('woods', 'Do It In The Woods', 99, 10, bar=12, pattern=48)
    LEAD, BANJO, G1, G2, G3, BASS, PERC, SHK, WOOD, CRK = range(10)
    wh, bj, gt, ub = s.use('whistle', 128), s.use('banjo', 168), s.use('guitar', 90), s.use('upright')
    kick, brush, shaker, wb, crk = s.use('kick'), s.use('brush', 140), s.use('shaker', 180), s.use('woodblock', 70), s.use('cricket', 200)
    s.chpan = {G1: 70, G2: 96, G3: 122}
    gtr = [G1, G2, G3]
    KP = kit({'K': (kick, 30), 'x': (brush, 26), 'o': (brush, 16)})
    KS = kit({'x': (shaker, 24), 'o': (shaker, 14)})
    KW = kit({'h': (wb, 30, 'A5'), 'l': (wb, 26, 'E5')})
    KC = kit({'c': (crk, 18), 'C': (crk, 12, 'G3')})
    I, A1, A2, B, A3 = 0, 48, 144, 240, 336
    s.restart_row = A1
    pa = ['G', 'G', 'C', 'G', 'G', 'Em', 'A7', 'D7']
    pa2 = ['G', 'G', 'C', 'G', 'G', 'Em', 'D7', 'G']
    pb = ['C', 'G', 'C', 'G', 'Em', 'Am', 'D7', 'G']
    A = ["D5/2 D5/2 B4/2 G5/4 F#5/2", "E5/2 D5/2 B4/2 D5/6", "E5/2 E5/2 C5/2 G5/4 E5/2", "D5/6 B4/4 r/2",
         "D5/2 D5/2 B4/2 G5/4 A5/2", "B5/4 G5/2 E5/4 G5/2", "A5/2 G5/2 E5/2 C#5/4 E5/2", "D5/6 r/2 F#4/2 A4/2"]
    A_HOME = A[:6] + ["A5/2 F#5/2 D5/2 C5/4 A4/2", "G4/6 r/6"]
    Bt = ["E5/4 G5/2 C6/4 B5/2", "B5/4 A5/2 G5/6", "E5/4 F5/2 G5/4 E5/2", "D5/6 r/6",
          "E5/4 F#5/2 G5/4 B5/2", "C6/4 B5/2 A5/4 E5/2", "F#5/4 E5/2 D5/2 C5/2 A4/2", "G4/6 r/2 B4/2 C5/2"]
    OOM = [(0, 'R', 4, 52), (6, '5-', 4, 44)]
    WALK = [(0, 'R', 4, 52), (6, '5-', 2, 44), (8, '3', 2, 40), (10, 'A', 2, 42)]
    STRUM = [(2, 0, 28), (4, 0, 22), (8, 0, 28), (10, 0, 22)]
    roll = [0, 1, 2, 3, 2, 1]

    def band(at, prog, banjo_roll=22, perc="K.....x....."):
        comp(s, at, prog, gtr, gt, STRUM, 55, 69, strum=1)
        bass(s, at, prog, BASS, ub, [OOM, OOM, OOM, WALK], 36)
        if banjo_roll:
            arp(s, at, prog, BANJO, bj, roll, 2, banjo_roll, 62, 79)
        drums(s, at, PERC, KP, [perc] * 8)
        drums(s, at, SHK, KS, ["x.o.o.x.o.o."] * 8)

    # Intro: crickets, the guitar and the bass by the fire, the banjo rolling in.
    pi = ['G', 'C', 'G', 'D7']
    comp(s, I, pi, gtr, gt, STRUM, 55, 69, strum=1)
    bass(s, I, pi, BASS, ub, [OOM, OOM, OOM, WALK], 36)
    arp(s, I + 24, pi[2:], BANJO, bj, roll, 2, 20, 62, 79)
    drums(s, I, CRK, KC, ["c......c....", "....C.......", "c......c....", "............"])
    drums(s, I, SHK, KS, ["." * 12] * 2 + ["x.o.o.x.o.o."] * 2)
    melody(s, I + 36, LEAD, wh, "r/8 B4/2 C5/2", vol=40)

    # A: the whistle.
    band(A1, pa)
    melody(s, A1, LEAD, wh, A, vol=44)
    drums(s, A1, CRK, KC, ["." * 12] * 3 + ["......c....."] + ["." * 12] * 4)

    # A again: the banjo takes the tune; the whistle comes back to bring it home.
    band(A2, pa2, banjo_roll=0, perc="K.....x...o.")
    melody(s, A2, BANJO, bj, A_HOME, vol=44)
    melody(s, A2 + 72, LEAD, wh, ["A5/2 F#5/2 D5/2 C5/4 A4/2", "G4/6 r/6"], vol=36)

    # B: the whistle again, the banjo rolling louder, the woodblock clip-clopping.
    band(B, pb, banjo_roll=26, perc="K.....x...o.")
    melody(s, B, LEAD, wh, Bt, vol=44)
    drums(s, B, WOOD, KW, ["h...l.h...l."] * 7 + ["h...l.h.h.h."])
    drums(s, B, CRK, KC, ["." * 12] * 3 + ["c......c...."] + ["." * 12] * 3 + ["....C......."])

    # A, the last time: the banjo a third below the whistle.
    band(A3, pa, banjo_roll=0, perc="K.....x...o.")
    melody(s, A3, LEAD, wh, A, vol=46)
    melody(s, A3, BANJO, bj, harmonize(A, 'G', pa), vol=32)
    drums(s, A3, WOOD, KW, ["." * 12] * 7 + ["......h.h.h."])
    s.level = 1.45
    s.length = 432
    return s


def song_sewer():
    s = Song('sewer', 'Down The Pipes', 80, 12)
    LEAD, LECHO, BASS, SK1, SK2, SKE, BUB, KICK, RIM, HAT, DRIP, DRE = range(12)
    mel, sub, chop, org = s.use('melodica', 110), s.use('sub'), s.use('chop', 150), s.use('organ', 80)
    kick, rim, hc, ho, drip = s.use('kick'), s.use('rim', 140), s.use('hatc', 176), s.use('hato', 176), s.use('bloop', 100)
    s.chpan = {SK1: 150, SK2: 170, SKE: 40, LECHO: 200, DRE: 200}
    KK = kit({'X': (kick, 60), 'x': (kick, 44)})
    KR = kit({'x': (rim, 42), 'o': (rim, 24)})
    KH = kit({'x': (hc, 22), 'o': (hc, 14), 'O': (ho, 20)})
    I, V1, V2, B = 0, 64, 192, 320
    s.restart_row = V1
    pv = ['Am7', 'Dm7', 'Am7', 'Em7', 'Am7', 'Dm7', 'Am7', 'Em7']
    pb = ['Fmaj7', 'G', 'Am7', 'Am7', 'Fmaj7', 'G', 'Em7', 'Em7']
    MINOR = ["0/6 r/4 7/2 10/2 12/2", "0/4 3/2 r/2 5/4 3/2 0/2"]
    MAJOR = ["0/6 r/4 7/2 9/2 12/2", "0/4 4/2 r/2 7/4 4/2 0/2"]
    V = ["E5/2 E5/1 C5/1 A5/6 r/6", "G5/2 F5/2 E5/2 D5/4 r/6", "E5/2 E5/1 C5/1 A5/4 B5/2 C6/4 r/2", "B5/6 G5/2 E5/8",
         "E5/2 E5/1 C5/1 A5/6 r/6", "A5/2 G5/2 F5/2 D5/4 F5/2 E5/4", "C5/4 E5/4 A5/4 G5/4", "E5/12 r/4"]
    V2t = V[:4] + ["A5/2 A5/1 E5/1 C6/6 r/6", "D6/2 C6/2 A5/2 F5/4 r/6", "C6/4 B5/4 A5/4 G5/4", "E5/12 r/4"]
    Bt = ["A5/8 G5/4 F5/4", "G5/8 r/8", "E5/4 G5/4 A5/8", "r/16", "C6/8 A5/4 E5/4", "B5/8 D6/8", "E6/6 D6/2 B5/8", "r/16"]
    SKANK = [(4, 1, 40), (12, 1, 40)]
    BUBBLE = [(6, 1, 24), (7, 1, 16), (14, 1, 24), (15, 1, 16)]
    onedrop_k, onedrop_r = "........X.......", "........x......."
    hats = "x.o.x.o.x.o.x.oO"

    def drips(at, rows_notes):
        for r, note in rows_notes:
            s.put(at + r, DRIP, n=midi(note) - 11, i=drip, v=30)

    # Intro: drips in the dark, the bass and the rim, then the skank.
    riff(s, I, ['Am7', 'Dm7', 'Am7', 'Em7'], BASS, sub, MINOR, MAJOR, 28, vol=58)
    comp(s, I + 32, ['Am7', 'Em7'], [SK1, SK2], chop, SKANK, 64, 76)
    drums(s, I, KICK, KK, [onedrop_k] * 4)
    drums(s, I, RIM, KR, [onedrop_r] * 4)
    drums(s, I, HAT, KH, ["." * 16] * 2 + [hats] * 2)
    drips(I, [(0, 'C6'), (10, 'G5'), (20, 'E6'), (36, 'A5'), (44, 'C6'), (60, 'E6')])

    def verse(at, tune, steppers):
        melody(s, at, LEAD, mel, tune, vol=44)
        riff(s, at, pv, BASS, sub, MINOR, MAJOR, 28, vol=58)
        comp(s, at, pv, [SK1, SK2], chop, SKANK, 64, 76)
        comp(s, at, pv, [BUB], org, BUBBLE, 55, 67)
        drums(s, at, KICK, KK, ["X...x...X...x..."] * 8 if steppers else [onedrop_k] * 8)
        drums(s, at, RIM, KR, [onedrop_r] * 7 + ["........x...x.xx"])
        drums(s, at, HAT, KH, [hats] * 8)

    verse(V1, V, False)
    drips(V1, [(28, 'G5'), (60, 'C6'), (92, 'E6'), (124, 'G6')])
    verse(V2, V2t, True)
    drips(V2, [(14, 'A5'), (46, 'E6'), (78, 'C6')])

    # B: the dub: the drums drop away, then the bass, and only the echoes and the drips are left; then all back.
    melody(s, B, LEAD, mel, Bt, vol=44)
    riff(s, B, pb, BASS, sub, MINOR, MAJOR, 28, vol=58, skip=(3,))
    s.put(B + 48, BASS, n=midi('A1') - 11, i=sub, v=58)   # the bass drops out after one low A
    s.off(B + 54, BASS)
    comp(s, B, pb, [SK1, SK2], chop, [SKANK, SKANK, SKANK, [(4, 1, 46), (12, 1, 46)], SKANK, SKANK, SKANK, SKANK], 64, 76)
    comp(s, B + 64, pb[4:], [BUB], org, BUBBLE, 55, 67)
    drums(s, B, KICK, KK, [onedrop_k, onedrop_k, "X...............", "." * 16, onedrop_k, onedrop_k, onedrop_k, onedrop_k])
    drums(s, B, RIM, KR, [onedrop_r, onedrop_r, "." * 16, "........x.......", onedrop_r, onedrop_r, onedrop_r,
                          "........x.x.xxxx"])
    ramp(s, B + 120, 8, RIM, 20, 46)
    drums(s, B, HAT, KH, ["." * 16, "x...x...x...x...", "." * 16, "." * 16, hats, hats, hats, hats])
    drips(B, [(36, 'C6'), (48, 'G5'), (52, 'E6'), (58, 'C7'), (100, 'A5')])

    # The echoes: the melodica's, the skank's and the drips', on their own channels, panned away.
    echo(s, LEAD, LECHO, [(3, 0.42), (6, 0.2)])
    echo(s, SK2, SKE, [(3, 0.5), (6, 0.25)])
    echo(s, DRIP, DRE, [(3, 0.55), (6, 0.3), (9, 0.15)])
    s.level = 1.25
    s.length = 448
    return s


def song_space():
    s = Song('space', 'Number Two In Space', 100, 11, speed=8, swing=(8, 8, 4, 4))
    VIB, VIB2, THER, BASS, E1, E2, E3, RIDE, SNR, HAT, FX = range(11)
    vib, ther, ub, ep = s.use('vibes', 110), s.use('theremin', 150), s.use('upright'), s.use('rhodes')
    ride, brush, hc, kick, blip = s.use('ride', 176), s.use('brush', 150), s.use('hatc', 160), s.use('kick'), s.use('bloop', 64)
    s.chpan = {E1: 90, E2: 120, E3: 150, VIB2: 150}
    eps = [E1, E2, E3]
    KR = kit({'X': (ride, 30), 'x': (ride, 22)})
    KS = kit({'k': (kick, 28), 'x': (brush, 26), 'o': (brush, 16)})
    KH = kit({'x': (hc, 16)})
    I, A1, A2, B = 0, 64, 192, 320
    s.restart_row = A1
    pa = ['Fmaj7', 'D7', 'Gm7', 'C7', 'Am7', 'D7', 'Gm7 C7', 'Fmaj7 C7']
    pa2 = pa[:7] + ['Fmaj7 F7']
    pb = ['Bbmaj7', 'Bbm7 Eb7', 'Am7', 'D7', 'Gm7', 'C7', 'Fmaj7 D7', 'Gm7 C7']
    A = ["C5/2 C5/2 A4/4 F5/6 E5/2", "F#5/4 A5/4 C6/6 A5/2", "Bb5/2 A5/2 G5/4 D5/6 F5/2", "E5/8 r/4 G4/2 Bb4/2",
         "C5/2 C5/2 A4/4 E5/6 D5/2", "C5/2 D5/2 F#5/4 A5/6 G5/2", "G5/2 F5/2 D5/2 Bb4/2 A4/2 Bb4/2 C5/2 E5/2",
         "F5/8 r/2 A4/2 Bb4/2 B4/2"]
    A_ON = A[:7] + ["F5/8 r/8"]
    Bt = ["D6/8 C6/4_ A5/4_", "Db6/8_ C6/4 Bb5/4_", "C6/12_ r/4", "C6/4 A5/4_ F#5/8_",
          "Bb5/8 A5/4_ G5/4_", "E5/8 G5/4_ Bb5/4_", "A5/8 F#5/8_", "G5/8_ r/2 A4/2 Bb4/2 B4/2"]
    CHARLESTON = [[(0, 6, 28), (6, 8, 24)], [(0, 4, 26), (10, 6, 26)]]
    ride_p = "X...x.x.X...x.x."

    def rhythm(at, bars, snare):
        drums(s, at, RIDE, KR, [ride_p] * bars)
        drums(s, at, HAT, KH, ["....x.......x..."] * bars)
        drums(s, at, SNR, KS, snare)

    def blips(at, rows_notes):
        for r, note in rows_notes:
            s.put(at + r, FX, n=midi(note) - 11, i=blip, v=22)

    # Intro: the electric piano, the bass in two, the ride; blips from far off.
    pi = ['Fmaj7', 'D7', 'Gm7', 'C7']
    comp(s, I, pi, eps, ep, CHARLESTON, 53, 72)
    bass(s, I, pi, BASS, ub, [(0, 'R', 8, 50), (8, '5', 8, 44)], 28)
    rhythm(I, 4, ["k.......k......."] * 4)
    blips(I, [(8, 'C6'), (28, 'G6'), (42, 'E6'), (44, 'A6')])
    melody(s, I + 48, VIB, vib, "r/8 r/2 A4/2 Bb4/2 B4/2", vol=40)

    # A: the vibraphone.
    melody(s, A1, VIB, vib, A, vol=46, trem=0x63, vib=0)
    comp(s, A1, pa, eps, ep, CHARLESTON, 53, 72)
    walk(s, A1, pa, BASS, ub, 28, vol=48, after='Fmaj7', seed=7)
    rhythm(A1, 8, ["k.....o.....o..."] * 7 + ["k.....o...x.x.x."])
    blips(A1, [(60, 'E6'), (124, 'C7')])

    # A again: a second vibraphone a third below, more brushes, more blips.
    melody(s, A2, VIB, vib, A_ON, vol=46, trem=0x63, vib=0)
    melody(s, A2, VIB2, vib, harmonize(A_ON, 'F', pa2), vol=30, trem=0x63, vib=0)
    comp(s, A2, pa2, eps, ep, CHARLESTON, 53, 72)
    walk(s, A2, pa2, BASS, ub, 28, vol=48, after='Bbmaj7', seed=8)
    rhythm(A2, 8, ["k.....o...o.x..."] * 7 + ["k.....x.x.x.x.x."])
    blips(A2, [(30, 'G6'), (62, 'E6'), (94, 'A6'), (120, 'C7'), (122, 'G6')])

    # B: the theremin glides over the bridge, then runs back into the tune.
    melody(s, B, THER, ther, Bt, vol=44, vib=0, glide=0x08)
    comp(s, B, pb, eps, ep, CHARLESTON, 53, 72)
    walk(s, B, pb, BASS, ub, 28, vol=48, after='Fmaj7', seed=9)
    rhythm(B, 8, ["k.......k...o..."] * 7 + ["k.....x.x.x.x.x."])
    blips(B, [(44, 'C6'), (92, 'E6'), (108, 'G6')])
    s.level = 1.15
    s.length = 448
    return s


def song_royal():
    s = Song('royal', 'The Royal Flush', 112, 11)
    TR1, TR2, GLK, H1, H2, H3, TUBA, TIMP, SNR, BD, CYM = range(11)
    tr, hn, gl, tb = s.use('trumpet', 128), s.use('horn'), s.use('glock', 170), s.use('tuba')
    tp, sn, bd, cr = s.use('timpani', 100), s.use('snare', 150), s.use('kick'), s.use('crash', 100)
    s.chpan = {TR2: 150, H1: 70, H2: 96, H3: 122}
    horns = [H1, H2, H3]
    KS = kit({'X': (sn, 48), 'x': (sn, 34), 'o': (sn, 20), 'R': (sn, 30, 'C4', 27, 0x03)})
    KB = kit({'X': (bd, 52, 'G3'), 'x': (bd, 40, 'G3')})
    KC = kit({'C': (cr, 46)})
    I, A1, A2, TRIO, INT = 0, 64, 192, 320, 448
    s.restart_row = A1
    pa = ['Bb', 'F7', 'F7', 'Bb', 'Bb', 'Eb', 'Bb F7', 'Bb']
    pa2 = pa[:7] + ['Bb Bb7']
    pt = ['Eb', 'Ab', 'Eb', 'Bb7', 'Eb', 'Ab Fm', 'Bb7', 'Eb']
    A = ["F5/3 F5/1 D5/2 r/2 Bb5/6 A5/2", "G5/3 F5/1 Eb5/2 D5/2 C5/4 F4/4", "C5/3 D5/1 Eb5/2 F5/2 G5/3 A5/1 Bb5/2 C6/2",
         "D6/4 Bb5/4 F5/4 r/4", "F5/3 F5/1 D5/2 r/2 Bb5/6 A5/2", "G5/3 G5/1 Eb5/2 r/2 C6/6 Bb5/2",
         "Bb5/3 A5/1 G5/2 F5/2 Eb5/3 D5/1 C5/2 A4/2", "Bb4/4 r/2 F4/1 F4/1 Bb4/4 r/4"]
    T = ["G5/8 F5/4 Eb5/4", "C6/8 Bb5/4 Ab5/4", "G5/4 Bb5/4 Eb6/8", "D6/8 C6/4 Bb5/4", "G5/8 F5/4 Eb5/4",
         "C6/6 Ab5/2 F5/8", "F5/6 G5/2 Ab5/4 D5/4", "Eb5/12 r/4"]
    MARCH = "X.x.x.xxX.x.x.x."
    OOM = [(0, 'R', 3, 56), (8, '5', 3, 50)]
    PAH = [(4, 2, 30), (12, 2, 30)]

    def timp(at, rows_notes, vol=50):
        for r, note in rows_notes:
            roll = note.endswith('*')
            s.put(at + r, TIMP, n=midi(note.rstrip('*')) - 11, i=tp, v=vol, e=27 if roll else None, p=0x02)
            if roll:
                for k in range(1, 8):
                    s.put(at + r + k, TIMP, e=27, p=0x02, v=vol - 14 + k * 3)

    # Fanfare: two trumpets, the horns, the timpani; a roll into the march.
    pi = ['Bb', 'Bb', 'Eb F', 'Bb F7']
    F = ["F4/2 F4/1 F4/1 Bb4/4! D5/2 D5/1 D5/1 F5/4!", "Bb5/6 A5/2 G5/2 F5/2 Eb5/2 D5/2",
         "Eb5/4 G5/4 F5/4 A5/4", "Bb5/8! r/8"]
    melody(s, I, TR1, tr, F, vol=50)
    melody(s, I, TR2, tr, harmonize(F[:3], 'Bb', pi[:3]) + ["D5/8 r/8"], vol=34)
    comp(s, I, pi, horns, hn, [(0, 8, 32), (8, 8, 32)], 53, 70)
    bass(s, I, pi, TUBA, tb, [(0, 'R', 8, 50), (8, '5', 8, 46)], 31)
    timp(I, [(0, 'Bb2'), (8, 'F2'), (16, 'Bb2*'), (32, 'Eb2'), (40, 'F2'), (48, 'Bb2'), (56, 'F2*')])
    drums(s, I, SNR, KS, ["X.x.x.x.X.x.x.x.", "X.x.x.x.X.x.x.x.", "X.x.x.x.X.x.x.x.", "X.......RRRRRRRR"])
    ramp(s, I + 56, 8, SNR, 20, 50)
    drums(s, I, CYM, KC, ["C" + "." * 15, "." * 16, "." * 16, "." * 16])
    drums(s, I, BD, KB, ["X.......X......."] * 3 + ["X..............."])

    def march(at, prog, glock):
        melody(s, at, TR1, tr, A if prog is pa else A[:7] + ["Bb4/4 r/2 F4/1 F4/1 Bb4/4 r/4"], vol=50)
        if glock:
            melody(s, at, TR2, tr, harmonize(A, 'Bb', prog), vol=32)
            melody(s, at, GLK, gl, A, vol=30, transpose=12)
        comp(s, at, prog, horns, hn, PAH, 53, 70)
        bass(s, at, prog, TUBA, tb, [OOM, OOM, OOM, [(0, 'R', 3, 56), (8, '5', 3, 50), (12, 'A', 3, 50)]], 31)
        timp(at, [(0, 'Bb2'), (48, 'Bb2'), (56, 'F2'), (64, 'Bb2'), (112, 'Bb2'), (120, 'F2*')])
        drums(s, at, SNR, KS, [MARCH] * 3 + ["X.x.x.xxX...RRRR"] + [MARCH] * 3 + ["X.x.X.x.X...RRRR"])
        drums(s, at, BD, KB, ["X.......X......."] * 8)
        drums(s, at, CYM, KC, ["C" + "." * 15, "." * 16, "." * 16, "........C.......", "C" + "." * 15, "." * 16,
                               "." * 16, "." * 16])

    # A, and A again with the second trumpet and the glockenspiel.
    march(A1, pa, False)
    march(A2, pa2, True)

    # Trio: the broad tune in E flat.
    melody(s, TRIO, TR1, tr, T, vol=46)
    melody(s, TRIO, GLK, gl, T, vol=28, transpose=12)
    melody(s, TRIO, TR2, tr, harmonize(T, 'Eb', pt), vol=28)
    comp(s, TRIO, pt, horns, hn, [(0, 8, 28), (8, 8, 28)], 53, 70)
    bass(s, TRIO, pt, TUBA, tb, [(0, 'R', 4, 50), (8, '5', 4, 44)], 31)
    timp(TRIO, [(b * 16, n) for b, n in enumerate(['Eb2', 'Ab2', 'Eb2', 'Bb2', 'Eb2', 'Ab2', 'Bb2', 'Eb2'])], vol=44)
    drums(s, TRIO, SNR, KS, ["x...o...x...o..."] * 7 + ["x...o...x.x.RRRR"])
    drums(s, TRIO, BD, KB, ["x.......x......."] * 8)
    drums(s, TRIO, CYM, KC, ["C" + "." * 15] + ["." * 16] * 7)

    # Interlude: the horns swell on F7, the drums beat the march back in.
    pin = ['F7'] * 4
    comp(s, INT, pin, horns, hn, [[(0, 16, 24)], [(0, 16, 30)], [(0, 16, 36)], [(0, 12, 42)]], 53, 70)
    bass(s, INT, pin, TUBA, tb, [(0, 'R', 3, 52), (8, 'R', 3, 48)], 31)
    timp(INT, [(0, 'F2'), (4, 'C2'), (8, 'F2'), (12, 'C2'), (16, 'F2'), (20, 'C2'), (24, 'F2'), (28, 'C2'),
               (32, 'F2*'), (48, 'F2*')])
    drums(s, INT, SNR, KS, [MARCH, MARCH, "R...R...R...R...", "RRRRRRRRRRRR...."])
    ramp(s, INT + 32, 28, SNR, 18, 52)
    drums(s, INT, BD, KB, ["X.......X......."] * 3 + ["X..............."])
    melody(s, INT + 48, TR1, tr, "r/8 C5/2 C5/1 C5/1 D5/2 E5/2", vol=48)
    s.level = 0.95
    s.length = 512
    return s


def song_boss():
    s = Song('boss', 'Boss', 168, 11)
    LEAD, HONK, BASS, S1, S2, S3, KICK, SNR, HAT, TOM, CYM = range(11)
    vl, kz, sb, st = s.use('villain', 116), s.use('kazoo', 170), s.use('sawbass'), s.use('strings')
    kick, sn, hc, ho, tom, cr = s.use('kick'), s.use('snare', 140), s.use('hatc', 176), s.use('hato', 176), s.use('tom', 90), s.use('crash', 100)
    s.chpan = {S1: 70, S2: 128, S3: 186}
    strs = [S1, S2, S3]
    KK = kit({'X': (kick, 64), 'x': (kick, 46)})
    KS = kit({'X': (sn, 54), 'x': (sn, 36), 'o': (sn, 18)})
    KH = kit({'x': (hc, 30), 'o': (hc, 18), 'O': (ho, 26)})
    KT = kit({'T': (tom, 46, 'A3'), 'M': (tom, 46, 'E3'), 't': (tom, 48, 'B2')})
    KC = kit({'C': (cr, 48)})
    I, A1, A2, B, BRK, A3 = 0, 64, 192, 320, 448, 512
    s.restart_row = A1
    pa = ['Cm', 'Cm', 'Ab', 'G', 'Cm', 'Cm', 'Ab Bb', 'G']
    pb = ['Fm', 'Fm', 'Cm', 'Cm', 'Ab', 'Bb', 'G', 'G7']
    A = ["G4/2 G4/1 Eb4/1 C5/4! B4/2 C5/2 G4/4", "r/1 Eb4/1 F4/1 F#4/1 G4/2 Ab4/2 G4/2 F4/2 Eb4/4",
         "C5/2 C5/1 Ab4/1 Eb5/4! Db5/2 C5/2 Ab4/4", "B4/2 D5/2 F5/2 Ab5/2 G5/8~",
         "G5/2 G5/1 Eb5/1 C6/4! B5/2 C6/2 G5/4", "r/1 Eb5/1 F5/1 F#5/1 G5/2 Ab5/2 Bb5/2 Ab5/2 G5/4",
         "Ab5/4 C6/2 Ab5/2 Bb5/4 D6/2 Bb5/2", "B5/8! r/2 G4/1 Ab4/1 A4/1 Bb4/1 B4/2"]
    Bt = ["C5/4 Ab4/2 F4/2 C5/4 Db5/4", "C5/4 Ab4/2 F4/2 r/2 F5/2 E5/2 Eb5/2", "D5/4 Eb5/2 G5/2 C6/4 Bb5/4",
          "G5/12~ r/4", "Ab5/4 G5/2 F5/2 Eb5/4 C5/4", "D5/4 F5/2 Bb5/2 D6/4 C6/4", "B5/4 D6/4 B5/4 G5/4",
          "F5/2 r/2 F5/2 r/2 G5/1 Ab5/1 A5/1 Bb5/1 B5/4"]
    OST = [(0, 'R', 1, 56), (2, 'R', 1, 42), (4, '8', 1, 50), (6, 'R', 1, 42), (8, '3', 1, 52), (10, 'R', 1, 42),
           (12, '5', 1, 50), (14, 'b5', 1, 48)]
    STABS = [(0, 3, 38), (6, 2, 30), (10, 2, 30)]
    four = "X...X...X...X..."
    back = "....X.......X..."

    # Intro: the ostinato and the kick, string hits, the toms tumbling into it.
    pi = ['Cm', 'Cm', 'Ab', 'G']
    bass(s, I, pi, BASS, sb, OST, 31)
    comp(s, I, pi, strs, st, [(0, 6, 42)], 55, 72)
    drums(s, I, KICK, KK, [four] * 4)
    drums(s, I, HAT, KH, ["." * 16] * 2 + ["x.x.x.x.x.x.x.x."] * 2)
    drums(s, I, TOM, KT, ["." * 16] * 3 + ["T.T.M.M.t.t.tttt"])
    drums(s, I, CYM, KC, ["C" + "." * 15, "." * 16, "." * 16, "." * 16])

    def a(at, harmony, strong):
        melody(s, at, LEAD, vl, A, vol=48)
        if harmony:
            melody(s, at, HONK, kz, harmonize(A, 'C', pa, minor=True), vol=30)
        bass(s, at, pa, BASS, sb, OST, 31)
        comp(s, at, pa, strs, st, STABS, 55, 72)
        drums(s, at, KICK, KK, [four] * 7 + ["X...X...X.X.X.X."])
        drums(s, at, SNR, KS, [back] * 7 + ["....X...X.X.XXXX"])
        drums(s, at, HAT, KH, (["xoxoxoxoxoxoxoxO"] if strong else ["x.x.x.x.x.x.x.x."]) * 8)
        drums(s, at, CYM, KC, ["C" + "." * 15, "." * 16, "." * 16, "." * 16, "C" + "." * 15, "." * 16, "." * 16, "." * 16])

    a(A1, False, False)
    a(A2, True, True)

    # B: the villain sneers, the honks heckle.
    melody(s, B, LEAD, vl, Bt, vol=48)
    melody(s, B, HONK, kz, ["r/16", "r/16", "r/16", "r/12 C4/2. C4/2.", "r/16", "r/16", "r/16", "r/16"], vol=40)
    bass(s, B, pb, BASS, sb, OST, 31)
    comp(s, B, pb, strs, st, [(0, 8, 34), (8, 8, 30)], 55, 72)
    drums(s, B, KICK, KK, ["X.....X...X....."] * 7 + ["X...X...X...X.X."])
    drums(s, B, SNR, KS, [back] * 7 + ["....X...XXXXXXXX"])
    ramp(s, B + 112, 16, SNR, 20, 56)
    drums(s, B, HAT, KH, ["x.x.x.x.x.x.x.x."] * 8)
    drums(s, B, CYM, KC, ["C" + "." * 15] + ["." * 16] * 7)

    # Break: drums, the ostinato, and the kazoo honking the hook.
    melody(s, BRK, HONK, kz, ["G4/2 G4/1 Eb4/1 C5/4 r/8", "r/16", "Ab4/2 Ab4/1 F4/1 C5/4 r/8",
                              "B4/4 r/4 B4/2 C5/2 D5/2 F5/2"], vol=44)
    bass(s, BRK, pi, BASS, sb, OST, 31)
    drums(s, BRK, KICK, KK, ["X.....X...X.....", "X.....X...X.....", "X.....X...X.....", "X...X...X...X..."])
    drums(s, BRK, SNR, KS, [back, back, back, "....X...X.X.XXXX"])
    drums(s, BRK, TOM, KT, ["........T.M.t...", "..T...M...t.t...", "........T.M.t...", "." * 16])
    drums(s, BRK, HAT, KH, ["x.x.x.x.x.x.x.x."] * 4)

    a(A3, True, True)
    s.length = 640
    return s


def song_map():
    s = Song('map', 'World Map', 120, 8, pattern=32)
    MAR, MAR2, BASS, P1, P2, P3, SHK, KICK = range(8)
    mar, ub, pad = s.use('marimba', 110), s.use('upright'), s.use('pad')
    shaker, rim, kick = s.use('shaker', 176), s.use('rim', 150), s.use('kick')
    s.chpan = {P1: 80, P2: 128, P3: 176, MAR2: 160}
    pads = [P1, P2, P3]
    KS = kit({'x': (shaker, 20), 'o': (shaker, 12)})
    KK = kit({'X': (kick, 30), 'r': (rim, 26)})
    I, A1, A2 = 0, 32, 160
    s.restart_row = A1
    pa = ['F', 'Bb', 'C', 'F', 'Dm', 'Bb', 'Gm C7', 'F']
    pa2 = pa[:7] + ['F C7']
    M = ["C5/2 C5/2 A4/2 F5/6 r/4", "D5/2 D5/2 Bb4/2 F5/6 r/4", "E5/2 G5/2 C6/4 Bb5/2 G5/2 E5/4", "F5/8* r/4 A4/2 C5/2",
         "D5/2 F5/2 A5/4 G5/2 F5/2 E5/4", "D5/4 F5/4 Bb5/6 A5/2", "G5/4 Bb5/4 E5/4 G5/4"]
    BASSP = [(0, 'R', 4, 48), (6, '5', 2, 34), (8, '8', 4, 42), (12, '5', 4, 38)]

    pi = ['F', 'C7']
    comp(s, I, pi, pads, pad, [(0, 16, 20)], 57, 72)
    bass(s, I, pi, BASS, ub, BASSP, 29)
    drums(s, I, SHK, KS, ["x.o.x.o.x.o.x.o."] * 2)
    melody(s, I + 16, MAR, mar, "r/8 r/2 A4/2 Bb4/2 B4/2", vol=42)

    melody(s, A1, MAR, mar, M + ["F5/8* r/8"], vol=46)
    comp(s, A1, pa, pads, pad, [(0, 16, 20)], 57, 72)
    bass(s, A1, pa, BASS, ub, BASSP, 29)
    drums(s, A1, SHK, KS, ["x.o.x.o.x.o.x.o."] * 8)
    drums(s, A1, KICK, KK, ["X.......X......."] * 8)

    melody(s, A2, MAR, mar, M + ["F5/8* r/2 A4/2 Bb4/2 B4/2"], vol=46)
    melody(s, A2, MAR2, mar, harmonize(M, 'F', pa2[:7]) + ["A4/8* r/8"], vol=28)
    comp(s, A2, pa2, pads, pad, [(0, 16, 20)], 57, 72)
    bass(s, A2, pa2, BASS, ub, BASSP, 29)
    drums(s, A2, SHK, KS, ["x.o.x.o.x.o.x.o."] * 8)
    drums(s, A2, KICK, KK, ["X...r...X...r..."] * 7 + ["X...r...X.r.r.r."])
    s.level = 1.35
    s.length = 288
    return s


def song_win():
    s = Song('win', 'Level Cleared', 150, 8, pattern=32)
    L1, L2, BASS, C1, C2, C3, DR, CY = range(8)
    lead, bs, stab, hn = s.use('chip', 120), s.use('slap'), s.use('stab'), s.use('horn')
    kick, sn, cr = s.use('kick'), s.use('snare', 140), s.use('crash', 100)
    s.chpan = {C1: 84, C2: 128, C3: 172, L2: 150}
    s.stinger = True
    chords_ = [C1, C2, C3]
    melody(s, 0, L1, lead, "C5/2 C5/1 A4/1 F5/3! G5/1 A5/2 C6/2 F6/12! r/8", vol=50)
    melody(s, 0, L2, lead, "A4/2 A4/1 F4/1 C5/3 E5/1 F5/2 A5/2 C6/12 r/8", vol=32)
    comp(s, 0, ['F Bb Dm F'], chords_, stab, [(0, 3, 40), (4, 3, 40), (8, 3, 40)], 55, 72)
    comp(s, 0, ['F'], chords_, hn, [(12, 12, 46)], 55, 72)
    bass(s, 0, ['F Bb Dm F'], BASS, bs, [(0, 'R', 3, 56), (4, 'R', 3, 56), (8, 'R', 3, 56), (12, 'R', 12, 60)], 29)
    drums(s, 0, DR, kit({'X': (kick, 60), 'R': (sn, 30, 'C4', 27, 0x03)}), ["X...RRRRRRRRX...", "." * 16])
    ramp(s, 4, 8, DR, 18, 52)
    drums(s, 0, CY, kit({'C': (cr, 50)}), ["............C...", "." * 16])
    s.length = 32
    return s


def song_lose():
    s = Song('lose', 'Level Failed', 120, 7, pattern=28)
    LEAD, TUBA, C1, C2, C3, DR, FX = range(7)
    kz, tb, acc = s.use('kazoo', 128), s.use('tuba'), s.use('accordion')
    sn, kick, bloop = s.use('snare', 140), s.use('kick'), s.use('bloop', 128)
    s.chpan = {C1: 96, C2: 128, C3: 160}
    s.stinger = True
    melody(s, 0, LEAD, kz, "C5/2 C5/1 A4/1 F5/8v r/16", vol=48, fall=0x0A)
    melody(s, 0, TUBA, tb, "F2/4 Db2/6 C2/4 F1/10~ r/4", vol=54, vib=0x46, vib_after=4)
    comp(s, 0, ['F Db Db Fm'], [C1, C2, C3], acc, [(0, 3, 30), (4, 8, 26), (12, 10, 26)], 55, 70)
    drums(s, 0, DR, kit({'K': (kick, 40), 'x': (sn, 26)}), ["K...x.......K..."])
    s.put(12, FX, n=midi('G4') - 11, i=bloop, v=40)
    s.put(14, FX, n=midi('C4') - 11, i=bloop, v=40)
    s.put(22, FX, n=midi('F3') - 11, i=bloop, v=34)
    s.length = 28
    return s


def song_ending():
    s = Song('ending', 'Angry Turds - The End', 132, 12)
    TR, LD2, GLK, BASS, H1, H2, H3, KICK, SNR, HAT, CYM, TIMP = range(12)
    tr, chip, gl, bs, hn = s.use('trumpet', 128), s.use('chip', 160), s.use('glock', 96), s.use('slap'), s.use('horn')
    kick, sn, hc, ho, cr, tp = s.use('kick'), s.use('snare', 140), s.use('hatc', 172), s.use('hato', 172), s.use('crash', 100), s.use('timpani', 110)
    s.chpan = {H1: 76, H2: 110, H3: 144}
    horns = [H1, H2, H3]
    KK = kit({'X': (kick, 64), 'x': (kick, 44)})
    KS = kit({'X': (sn, 52), 'x': (sn, 36), 'R': (sn, 30, 'C4', 27, 0x03)})
    KH = kit({'x': (hc, 32), 'o': (hc, 20), 'O': (ho, 28)})
    KC = kit({'C': (cr, 48)})
    I, A1, B, A2, TAG = 0, 64, 192, 320, 448
    s.restart_row = A1

    def timp(at, rows_notes, vol=48):
        for r, note in rows_notes:
            roll = note.endswith('*')
            s.put(at + r, TIMP, n=midi(note.rstrip('*')) - 11, i=tp, v=vol, e=27 if roll else None, p=0x02)
            if roll:
                for k in range(1, 8):
                    s.put(at + r + k, TIMP, e=27, p=0x02, v=vol - 14 + k * 3)

    groove_k = ["X.....x.X.x....."] * 7 + ["X.....x.X.x...x."]
    groove_s = ["....X.......X..."] * 7 + ["....X.....x.xXXX"]

    # Fanfare: the hook, slow and grand.
    pi = ['F', 'Bb', 'C', 'C7']
    F = ["C5/4 C5/2 A4/2 F5/8!", "D5/4 D5/2 Bb4/2 F5/8!", "E5/4 E5/2 C5/2 G5/8!", "G5/8! E5/4 r/1 A4/1 Bb4/1 B4/1"]
    melody(s, I, TR, tr, F, vol=50)
    melody(s, I, LD2, chip, harmonize(F[:3], 'F', pi[:3]) + ["E5/8 C5/4 r/4"], vol=30)
    comp(s, I, pi, horns, hn, [(0, 16, 34)], 53, 70)
    bass(s, I, pi, BASS, bs, [(0, 'R', 8, 56), (8, '5', 8, 50)], 29)
    timp(I, [(0, 'F2'), (8, 'C2'), (16, 'Bb2'), (24, 'F2'), (32, 'C2'), (40, 'G2'), (48, 'C2*')])
    drums(s, I, SNR, KS, ["." * 16, "." * 16, "........x.x.x.x.", "X.......RRRRRRRR"])
    ramp(s, I + 56, 8, SNR, 20, 50)
    drums(s, I, CYM, KC, ["C" + "." * 15, "." * 16, "." * 16, "." * 16])

    # A: the title's tune on the trumpet, the chip lead a third below, the glockenspiel an octave up.
    melody(s, A1, TR, tr, TITLE_A + [TITLE_A8_ON], vol=50)
    melody(s, A1, LD2, chip, harmonize(TITLE_A + [TITLE_A8_ON], 'F', TITLE_PROG_A), vol=30)
    melody(s, A1, GLK, gl, TITLE_A + [TITLE_A8_ON], vol=24, transpose=12)
    comp(s, A1, TITLE_PROG_A, horns, hn, OFFBEATS, 53, 70)
    bass(s, A1, TITLE_PROG_A, BASS, bs, BASS_BOUNCE, 29)
    drums(s, A1, KICK, KK, groove_k)
    drums(s, A1, SNR, KS, groove_s)
    drums(s, A1, HAT, KH, ["x.o.x.o.x.o.x.o."] * 8)
    drums(s, A1, CYM, KC, ["C" + "." * 15] + ["." * 16] * 3 + ["C" + "." * 15] + ["." * 16] * 3)

    # B: the title's middle, turning to D7 to lift into G.
    pb = TITLE_PROG_B[:7] + ['D7']
    melody(s, B, TR, tr, TITLE_B + ["C5/2 r/2 F#5/2 A5/2 C6/4 r/1 B4/1 C5/1 C#5/1"], vol=48)
    melody(s, B + 48, LD2, chip, "r/4 G4/2 A4/2 Bb4/2 C5/2 E5/4", vol=30)
    comp(s, B, pb, horns, hn, [(0, 16, 30)], 53, 70)
    bass(s, B, pb, BASS, bs, BASS_BOUNCE, 29, scale=0.9)
    drums(s, B, KICK, KK, ["X.......X.......", "X.......X.....x.", "X.......X.......", "X.......X.x....."] * 2)
    drums(s, B, SNR, KS, ["........X......."] * 7 + ["....X...X.x.XXXX"])
    ramp(s, B + 112, 16, SNR, 22, 56)
    drums(s, B, HAT, KH, ["x.o.x.o.x.o.x.o."] * 8)
    drums(s, B, CYM, KC, ["C" + "." * 15] + ["." * 16] * 7)

    # A in G: a tone up, everything.
    A_G = transpose(TITLE_A + [TITLE_A8_END], 2)
    pg = ['G', 'G', 'C', 'D7', 'G', 'E7', 'Am7 D7', 'G']
    melody(s, A2, TR, tr, A_G, vol=52)
    melody(s, A2, LD2, chip, harmonize(A_G, 'G', pg), vol=32)
    melody(s, A2, GLK, gl, A_G, vol=26, transpose=12)
    comp(s, A2, pg, horns, hn, PUSH, 53, 70)
    bass(s, A2, pg, BASS, bs, BASS_BOUNCE, 29)
    drums(s, A2, KICK, KK, groove_k)
    drums(s, A2, SNR, KS, groove_s)
    drums(s, A2, HAT, KH, ["x.O.x.o.x.O.x.o."] * 8)
    drums(s, A2, CYM, KC, ["C" + "." * 15] + ["." * 16] * 3 + ["C" + "." * 15] + ["." * 16] * 3)
    timp(A2, [(0, 'G2'), (64, 'G2')])

    # Tag: E flat, F, G, and C7 to turn round to F again.
    pt = ['Eb', 'F', 'G', 'C7']
    melody(s, TAG, TR, tr, ["Eb5/4 G5/4 Bb5/8!", "F5/4 A5/4 C6/8!", "D6/12! r/4", "r/12 r/1 A4/1 Bb4/1 B4/1"], vol=52)
    melody(s, TAG, LD2, chip, ["C5/4 Eb5/4 G5/8", "D5/4 F5/4 A5/8", "B5/12 r/4", "r/16"], vol=32)
    comp(s, TAG, pt, horns, hn, [[(0, 16, 36)], [(0, 16, 40)], [(0, 12, 46)], [(0, 6, 34), (8, 6, 34)]], 53, 70)
    bass(s, TAG, pt, BASS, bs, [[(0, 'R', 8, 56), (8, 'R', 8, 52)], [(0, 'R', 8, 56), (8, 'R', 8, 52)],
                                [(0, 'R', 12, 60)], [(0, 'R', 2, 56), (8, '5', 2, 50), (12, 'A', 2, 50)]], 29)
    timp(TAG, [(0, 'Eb2'), (8, 'Bb2'), (16, 'F2'), (24, 'C2*'), (32, 'G2'), (48, 'C2'), (56, 'C2')])
    drums(s, TAG, KICK, KK, ["X.......X.......", "X.......X.......", "X...............", "X.....x.X.x....."])
    drums(s, TAG, SNR, KS, ["....X.......X...", "....X...RRRRRRRR", "." * 16, "....X.....x.xXXX"])
    drums(s, TAG, HAT, KH, ["x.o.x.o.x.o.x.o."] * 2 + ["." * 16, "x.o.x.o.x.o.x.o."])
    drums(s, TAG, CYM, KC, ["C" + "." * 15, "." * 16, "C" + "." * 15, "." * 16])
    s.level = 0.9
    s.length = 512
    return s


SONGS = [song_title, song_bathroom, song_festival, song_woods, song_sewer, song_space, song_royal, song_boss,
         song_map, song_win, song_lose, song_ending]


# ------------------------------------------------------------------------------------------------------------ XM
def envelope(inst, bpm):
    if not inst.env:
        return b'\0' * 48, 0, 0, 0
    pts, last = [], -1
    for sec, level in inst.env[:12]:
        tick = max(last + 1, int(round(sec * bpm * 0.4)))
        pts.append((tick, int(round(level * 64))))
        last = tick
    data = b''.join(struct.pack('<HH', x, y) for x, y in pts).ljust(48, b'\0')
    flags = 1 | (2 if inst.sus is not None else 0)
    return data, len(pts), inst.sus or 0, flags


def write_xm(song, path):
    pats, order, restart = song.patterns()
    head = b'Extended Module: ' + song.title.encode('ascii')[:20].ljust(20, b' ') + b'\x1a'
    head += b'FastTracker v2.00   ' + struct.pack('<H', 0x0104)
    head += struct.pack('<IHHHHHHHH', 276, len(order), restart, song.channels, len(pats), len(song.insts), 1,
                        song.swing[0] if song.swing else song.speed, song.bpm)
    head += bytes(order).ljust(256, b'\0')
    body = b''
    for rows, pat in pats:
        data = b''
        for row in pat:
            for cell in row:
                parts = [cell[k] for k in range(5)]
                if all(parts):
                    data += bytes(parts)
                else:
                    mask = 0x80
                    out = b''
                    for k in range(5):
                        if parts[k]:
                            mask |= 1 << k
                            out += bytes([parts[k]])
                    data += bytes([mask]) + out
        body += struct.pack('<IBHH', 9, 0, rows, len(data)) + data
    for inst, pan in zip(song.insts, song.inst_pan):
        smp = inst.sample
        env, npts, sus, flags = envelope(inst, song.bpm)
        fade = 0
        if inst.fade:
            ticks = max(1.0, inst.fade * song.bpm * 0.4)
            fade = max(1, min(4095, int(65536 / (2 * ticks))))
        vib = inst.vib or (0, 0, 0, 0)
        ih = struct.pack('<I', 263) + inst.name.encode('ascii')[:22].ljust(22, b'\0') + b'\0' + struct.pack('<H', 1)
        ih += struct.pack('<I', 40) + bytes(96) + env + b'\0' * 48
        ih += bytes([npts, 0, sus, 0, 0, 0, 0, 0, flags, 0, vib[0], vib[1], vib[2], vib[3]])
        ih += struct.pack('<HH', fade, 0) + b'\0' * 20
        assert len(ih) == 263
        wide = smp.bits == 16
        unit = 2 if wide else 1
        vals = [int(round(v * (32767 if wide else 127))) for v in smp.data]
        rel, fine = smp.tuning()
        loop = 1 if smp.loop_len else 0
        sh = struct.pack('<III', len(vals) * unit, smp.loop_start * unit, smp.loop_len * unit)
        sh += struct.pack('<BbBBbB', 64, fine, loop | (0x10 if wide else 0), pan, rel, 0)
        sh += inst.name.encode('ascii')[:22].ljust(22, b'\0')
        prev = 0
        if wide:
            delta = array('h', [0] * len(vals))
            for k, v in enumerate(vals):
                d = (v - prev) & 0xFFFF
                delta[k] = d - 0x10000 if d >= 0x8000 else d
                prev = v
            if sys.byteorder != 'little':
                delta.byteswap()
            sd = delta.tobytes()
        else:
            sd = bytes(((v - p) & 0xFF) for v, p in zip(vals, [0] + vals[:-1]))
        body += ih + sh + sd
    data = head + body
    with open(path, 'wb') as f:
        f.write(data)
    return data


# ------------------------------------------------------------------------------------------------------------ checks
SUPPORTED = {0x1, 0x2, 0x3, 0x4, 0x7, 0x8, 0xE, 0xF, 27}


def check(path):
    """Reads an XM back as the engine would, and works out how long it plays: once round, and from the restart."""
    b = open(path, 'rb').read()
    assert b[:17] == b'Extended Module: ' and b[37] == 0x1A and struct.unpack_from('<H', b, 58)[0] == 0x0104
    hs, nord, restart, nch, npat, nins, flags, speed, bpm = struct.unpack_from('<IHHHHHHHH', b, 60)
    orders = list(b[80:80 + nord])
    at = 60 + hs
    pats = []
    for p in range(npat):
        plen, ptype, rows, packed = struct.unpack_from('<IBHH', b, at)
        at += plen
        end = at + packed
        cells = []
        while at < end:
            m = b[at]
            at += 1
            if m & 0x80:
                vals = []
                for k in range(5):
                    if m & (1 << k):
                        vals.append(b[at])
                        at += 1
                    else:
                        vals.append(0)
            else:
                vals = [m] + list(b[at:at + 4])
                at += 4
            cells.append(vals)
        assert at == end and len(cells) == rows * nch, (path, p, len(cells), rows * nch)
        pats.append([cells[r * nch:(r + 1) * nch] for r in range(rows)])
    sample_bytes = 0
    for i in range(nins):
        isize = struct.unpack_from('<I', b, at)[0]
        ns = struct.unpack_from('<H', b, at + 27)[0]
        assert ns == 1
        npts = b[at + 225]
        assert npts <= 12
        at += isize
        slen, ls, ll = struct.unpack_from('<III', b, at)
        typ = b[at + 14]
        if typ & 3:
            assert ls + ll <= slen, (path, i)
        at += 40 + slen
        sample_bytes += slen
    assert at == len(b), (path, at, len(b))
    for p in pats:
        for row in p:
            for n, ins, vol, e, par in row:
                assert n <= 97 and ins <= nins
                assert e == 0 or e in SUPPORTED, (path, e)
                if e == 0:
                    assert par == 0, (path, 'arpeggio is not used')

    def play(start_order):
        t, sp, tempo, o, row = 0.0, speed, bpm, start_order, 0
        while True:
            pat = pats[orders[o]]
            jump = None
            for n, ins, vol, e, par in pat[row]:
                if e == 0xF and par:
                    if par < 32:
                        sp = par
                    else:
                        tempo = par
                if e == 0xD:
                    jump = par
            t += sp * 2.5 / tempo
            row += 1
            if jump is not None or row >= len(pat):
                row = 0
                o += 1
                if o >= nord:
                    return t
    return {'orders': nord, 'restart': restart, 'channels': nch, 'patterns': npat, 'instruments': nins, 'bpm': bpm,
            'speed': speed, 'samples': sample_bytes, 'size': len(b), 'first': play(0), 'loop': play(restart)}


def wav_levels(path):
    w = wave.open(path, 'rb')
    n, ch, width, rate = w.getnframes(), w.getnchannels(), w.getsampwidth(), w.getframerate()
    data = array('h', w.readframes(n))
    w.close()
    if sys.byteorder != 'little':
        data.byteswap()
    peak = max(abs(v) for v in data) or 1
    rms = math.sqrt(sum(v * v for v in data) / float(len(data) or 1))
    clipped = sum(1 for v in data if abs(v) >= 32767)
    return n / float(rate), 20 * math.log10(peak / 32768.0), 20 * math.log10(max(rms, 1) / 32768.0), clipped


def main():
    os.makedirs(OUT, exist_ok=True)
    previews = '--previews' in sys.argv
    only = [a for a in sys.argv[1:] if not a.startswith('--')]
    for make in SONGS:
        song = make()
        if only and song.name not in only:
            continue
        path = os.path.join(OUT, song.name + '.xm')
        write_xm(song, path)
        info = check(path)
        print('%-9s %7d bytes  %2d ch  %2d inst  %2d pat  %2d orders  restart %2d  bpm %3d  %5.1f s, loop %5.1f s%s%s' % (
            song.name, info['size'], info['channels'], info['instruments'], info['patterns'], info['orders'],
            info['restart'], info['bpm'], info['first'], info['loop'], '  swing' if song.swing else '',
            ('  effect clashes %d' % song.clashes) if song.clashes else ''))
        if previews:
            os.makedirs(PREVIEWS, exist_ok=True)
            wav = os.path.join(PREVIEWS, song.name + '.wav')
            subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', path, '-ar', '44100', '-ac', '2', '-c:a', 'pcm_s16le', wav],
                           check=True)
            secs, peak, rms, clipped = wav_levels(wav)
            print('          openmpt: %.1f s  peak %.1f dBFS  rms %.1f dBFS  clipped %d' % (secs, peak, rms, clipped))


if __name__ == '__main__':
    main()
