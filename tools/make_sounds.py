#!/usr/bin/env python3
"""Writes Angry Turds' sound effects: WAV files made here, from physics rather than recordings, so every one is the
game's own. Nothing is sampled: each sound is built from the thing that makes it.

    python tools/make_sounds.py                 # writes media/angryturds/shared/sounds/*.wav and checks each
    python tools/make_sounds.py --previews      # and footage/sounds/all.wav: every sound in turn, to listen to
    python tools/make_sounds.py --analyse       # and spectral numbers for each (centroid, bands, pitch, formants)
    python tools/make_sounds.py --spectrograms  # and footage/sounds/<name>.png with ffmpeg
    python tools/make_sounds.py fart1 eww2      # only these

How they are made:
  - Knocks (thud_*, the flush's lever, a shard of glass) are modal: a contact force (a half sine, shorter the harder
    the things are) rings a bank of damped resonators at the mode ratios of the material (a free bar for wood, a cup
    for glass, heavily damped panels for cardboard, a tube's air column for a toilet roll).
  - Wet sounds are bubbles (Minnaert resonance, damped as van den Doel gives it, the pitch rising as the bubble nears
    the surface), droplets, and the crackle of wet surfaces coming apart.
  - Farts are a flapping valve: a pulse a cycle (a Rosenberg flow pulse; what radiates is its slope), the pitch
    following the pressure, with jitter, shimmer and skipped cycles when the pressure falls below what opens it (so
    they sputter), through a fleshy low resonance, with breath, and for the wet ones slaps, crackle and bubbles.
  - "Ewww" is a formant voice: a glottal pulse with vibrato, jitter, shimmer and breath, through a Klatt cascade whose
    formants glide from /i/ to /u/, a nasal pole and zero, and a lift near 3 kHz (the cartoon twang).
  - The creak is stick-slip: friction lets go in quasi-periodic slips, each ringing the plank's modes.
  - The flush, the whoosh and the rush are shaped noise through resonances that move.
  - Each goes through a small, tiled room (early reflections and a short diffuse tail), kept quiet.
Every random choice comes from a seeded generator, so the files are the same each time.
"""
import math
import os
import random
import struct
import subprocess
import sys
import time
import wave
from array import array

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, '..', 'media', 'angryturds', 'shared', 'sounds'))
PREVIEWS = os.path.normpath(os.path.join(HERE, '..', 'footage', 'sounds'))
SR = 22050
TAU = 2 * math.pi
PEAK = 10 ** (-1 / 20.0)   # -1 dBFS


def secs(t):
    return int(round(t * SR))


# ------------------------------------------------------------------------------------------------------------ shapes
def curve(pts, n, smooth=True):
    """Breakpoints [(seconds, value)] to one value a sample; eased between points unless smooth is False."""
    out = [0.0] * n
    pts = [(secs(t), float(v)) for t, v in pts]
    if pts[0][0] > 0:
        pts.insert(0, (0, pts[0][1]))
    for (i0, v0), (i1, v1) in zip(pts, pts[1:]):
        span = float(max(1, i1 - i0))
        for i in range(max(0, i0), min(n, i1)):
            u = (i - i0) / span
            if smooth:
                u = u * u * (3 - 2 * u)
            out[i] = v0 + (v1 - v0) * u
    i_last, v_last = pts[-1]
    for i in range(max(0, i_last), n):
        out[i] = v_last
    return out


def wander(n, rate, rng):
    """Smooth random -1..1, a new target rate times a second."""
    step = max(1, int(SR / rate))
    pts = [rng.uniform(-1, 1) for _ in range(n // step + 3)]
    out = [0.0] * n
    cos = math.cos
    for i in range(n):
        j, r = divmod(i, step)
        u = 0.5 - 0.5 * cos(math.pi * r / step)
        out[i] = pts[j] + (pts[j + 1] - pts[j]) * u
    return out


def noise(n, rng):
    r = rng.random
    return [2 * r() - 1 for _ in range(n)]


def add(dst, src, at=0, gain=1.0):
    """Mixes src into dst from sample at, growing dst if src runs past its end."""
    end = at + len(src)
    if end > len(dst):
        dst.extend([0.0] * (end - len(dst)))
    for i, v in enumerate(src):
        dst[at + i] += v * gain
    return dst


def mul(x, env):
    return [a * b for a, b in zip(x, env)]


def scale(x, g):
    return [v * g for v in x]


def peak(x):
    return max(abs(v) for v in x) or 1e-12


def rms(x):
    return math.sqrt(sum(v * v for v in x) / max(1, len(x))) or 1e-12


def unit(x):
    """To peak 1."""
    p = peak(x)
    return [v / p for v in x]


def unit_rms(x):
    r = rms(x)
    return [v / r for v in x]


def pad(x, n):
    return x + [0.0] * (n - len(x)) if len(x) < n else x[:n]


# ----------------------------------------------------------------------------------------------------------- filters
def biquad(x, c):
    b0, b1, b2, a1, a2 = c
    y1 = y2 = x1 = x2 = 0.0
    out = [0.0] * len(x)
    for i, v in enumerate(x):
        y = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2 = x1
        x1 = v
        y2 = y1
        y1 = y
        out[i] = y
    return out


def rbj(kind, f, q=0.7071, db=0.0):
    """Robert Bristow-Johnson's cookbook: lp, hp, bp (0 dB at the centre), peak."""
    f = min(max(f, 5.0), 0.46 * SR)
    w = TAU * f / SR
    c, s = math.cos(w), math.sin(w)
    al = s / (2 * q)
    if kind == 'lp':
        b0, b1, b2, a0, a1, a2 = (1 - c) / 2, 1 - c, (1 - c) / 2, 1 + al, -2 * c, 1 - al
    elif kind == 'hp':
        b0, b1, b2, a0, a1, a2 = (1 + c) / 2, -(1 + c), (1 + c) / 2, 1 + al, -2 * c, 1 - al
    elif kind == 'bp':
        b0, b1, b2, a0, a1, a2 = al, 0.0, -al, 1 + al, -2 * c, 1 - al
    elif kind == 'peak':
        A = 10 ** (db / 40.0)
        b0, b1, b2, a0, a1, a2 = 1 + al * A, -2 * c, 1 - al * A, 1 + al / A, -2 * c, 1 - al / A
    else:
        raise ValueError(kind)
    return b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0


def lp(x, f, q=0.7071):
    return biquad(x, rbj('lp', f, q))


def hp(x, f, q=0.7071):
    return biquad(x, rbj('hp', f, q))


def bp(x, f, q=1.0):
    return biquad(x, rbj('bp', f, q))


def eq(x, f, q, db):
    return biquad(x, rbj('peak', f, q, db))


def onepole_lp(x, fc):
    a = 1.0 - math.exp(-TAU * fc / SR)
    y = 0.0
    out = [0.0] * len(x)
    for i, v in enumerate(x):
        y += (v - y) * a
        out[i] = y
    return out


def tv_bp(x, freqs, q, step=16):
    """A band pass whose centre follows freqs (a value a sample), recalculated every step samples."""
    n = len(x)
    out = [0.0] * n
    y1 = y2 = x1 = x2 = 0.0
    for s0 in range(0, n, step):
        qq = q[s0] if isinstance(q, list) else q
        b0, b1, b2, a1, a2 = rbj('bp', freqs[s0], qq)
        for i in range(s0, min(n, s0 + step)):
            v = x[i]
            y = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
            x2 = x1
            x1 = v
            y2 = y1
            y1 = y
            out[i] = y
    return out


def klatt(x, freq, bw, step=8):
    """Klatt's resonator (unity gain at 0 Hz), freq and bw numbers or a value a sample."""
    n = len(x)
    out = [0.0] * n
    y1 = y2 = 0.0
    T = 1.0 / SR
    exp, cos = math.exp, math.cos
    fl, bl = isinstance(freq, list), isinstance(bw, list)
    for s0 in range(0, n, step):
        f = freq[s0] if fl else freq
        b = bw[s0] if bl else bw
        f = min(f, 0.46 * SR)
        C = -exp(-TAU * b * T)
        B = 2 * exp(-math.pi * b * T) * cos(TAU * f * T)
        A = 1 - B - C
        for i in range(s0, min(n, s0 + step)):
            y = A * x[i] + B * y1 + C * y2
            y2 = y1
            y1 = y
            out[i] = y
    return out


def anti_klatt(x, freq, bw):
    """Klatt's antiresonator: a zero pair (the nasal zero)."""
    T = 1.0 / SR
    C = -math.exp(-TAU * bw * T)
    B = 2 * math.exp(-math.pi * bw * T) * math.cos(TAU * freq * T)
    A = 1 - B - C
    a, b, c = 1 / A, -B / A, -C / A
    out = [0.0] * len(x)
    x1 = x2 = 0.0
    for i, v in enumerate(x):
        out[i] = a * v + b * x1 + c * x2
        x2 = x1
        x1 = v
    return out


def dc_block(x, fc=18.0):
    """Removes what is below fc: a first-order high pass, forwards and backwards so nothing is smeared in time."""
    a = math.exp(-TAU * fc / SR)
    for _ in range(2):
        y = xp = 0.0
        out = [0.0] * len(x)
        for i, v in enumerate(x):
            y = a * (y + v - xp)
            xp = v
            out[i] = y
        x = out[::-1]
    return x


# ------------------------------------------------------------------------------------------------------------- physics
def modal(exc, modes, n=None):
    """A bank of damped resonators: modes [(hertz, t60 seconds, amplitude)], rung by exc. An impulse of 1 rings each
    mode at its amplitude."""
    n = n or len(exc)
    exc = pad(exc, n)
    out = [0.0] * n
    nyq = 0.47 * SR
    for f, t60, amp in modes:
        if f >= nyq or amp == 0:
            continue
        r = 10 ** (-3.0 / (t60 * SR))
        w = TAU * f / SR
        a1, a2, g = 2 * r * math.cos(w), -r * r, amp * math.sin(w)
        y1 = y2 = 0.0
        for i in range(n):
            y = g * exc[i] + a1 * y1 + a2 * y2
            y2 = y1
            y1 = y
            out[i] += y
    return out


def contact(tc, n, amp=1.0):
    """The force of a contact lasting tc seconds: a half sine, unit area (so softer is quieter only in the highs)."""
    m = max(1, int(round(tc * SR)))
    out = [0.0] * n
    s = 0.0
    for i in range(min(m, n)):
        out[i] = math.sin(math.pi * (i + 0.5) / m)
        s += out[i]
    return [v * amp / s for v in out]


def bubble(f0, amp=1.0, xi=0.1, damp=1.0, rng=None):
    """A bubble ringing at its Minnaert frequency f0, damped as van den Doel (2005) gives it, its pitch rising as it
    rises (xi: how fast). Starts at zero, so no click of its own."""
    d = (0.043 * f0 + 0.0014 * f0 ** 1.5) * damp
    n = secs(min(0.6, 6.9 / d))
    out = [0.0] * n
    ph = 0.0
    sig = xi * d
    sin, exp = math.sin, math.exp
    for i in range(n):
        t = i / SR
        ph += TAU * f0 * (1 + sig * t) / SR
        out[i] = amp * sin(ph) * exp(-d * t)
    return out


def rosenberg(p, oq):
    """Rosenberg's flow pulse over one cycle: opens over 0.68 of the open time, closes over the rest, then shut."""
    tp = oq * 0.68
    if p < tp:
        return 0.5 - 0.5 * math.cos(math.pi * p / tp)
    if p < oq:
        return math.cos(0.5 * math.pi * (p - tp) / (oq - tp))
    return 0.0


# ---------------------------------------------------------------------------------------------------------------- room
ER = [(0.0027, 0.55), (0.0041, -0.45), (0.0058, 0.42), (0.0077, -0.36), (0.0094, 0.31), (0.0121, -0.26),
      (0.0149, 0.21), (0.0177, -0.16)]
COMBS = [389, 419, 443, 467, 491, 521, 547, 571]
ALLPASSES = [(173, 0.5), (127, 0.5), (83, 0.5)]


def room(x, wet=0.1, rt=0.45, damp=0.25, early=0.6, tail=True):
    """A small tiled room: early reflections off near walls, then a short diffuse tail (Schroeder/Freeverb: combs with
    a damped loop, then allpasses). wet is how loud the room is against the sound."""
    extra = secs(rt) if tail else 0
    xin = list(x) + [0.0] * extra
    n = len(xin)
    e = [0.0] * n
    for d, g in ER:
        D = secs(d)
        for i in range(n - D):
            e[i + D] += g * xin[i]
    late = [0.0] * n
    pre = secs(0.004)
    for D in COMBS:
        g = 10 ** (-3.0 * D / (rt * SR))
        buf = [0.0] * D
        idx = 0
        fs = 0.0
        for i in range(n):
            o = buf[idx]
            fs = o * (1 - damp) + fs * damp
            j = i - pre
            buf[idx] = (xin[j] if j >= 0 else 0.0) + fs * g
            idx += 1
            if idx == D:
                idx = 0
            late[i] += o
    for D, g in ALLPASSES:
        buf = [0.0] * D
        idx = 0
        for i in range(n):
            v = late[i]
            bo = buf[idx]
            late[i] = bo - v
            buf[idx] = v + bo * g
            idx += 1
            if idx == D:
                idx = 0
    k = wet * 0.18
    return [a + wet * early * b + k * c for a, b, c in zip(xin, e, late)]


def room_loop(x, **kw):
    """The room for a loop: run three times round, keep the last, so the tail of the end is in the start."""
    n = len(x)
    y = room(x * 3, tail=False, **kw)
    return y[2 * n:3 * n]


# ------------------------------------------------------------------------------------------------------------- finish
def finish(x, fade_in=0.0015, fade_out=0.015, floor_db=-56.0, loop=False):
    """No DC, trimmed where it falls below floor_db of its peak, short fades so it neither starts nor ends with a
    click, peak at -1 dBFS. A loop is only centred and scaled."""
    if loop:
        m = sum(x) / len(x)
        x = [v - m for v in x]
        g = PEAK / peak(x)
        return [v * g for v in x]
    x = dc_block(x)
    pk = peak(x)
    thr = pk * 10 ** (floor_db / 20.0)
    blk = secs(0.005)
    blocks = [max(abs(v) for v in x[i:i + blk]) for i in range(0, len(x), blk)]
    first = next(i for i, b in enumerate(blocks) if b > thr)
    last = max(i for i, b in enumerate(blocks) if b > thr)
    x = x[first * blk:(last + 1) * blk]
    m = sum(x) / len(x)
    x = [v - m for v in x]
    n = len(x)
    fi, fo = max(1, secs(fade_in)), max(1, secs(fade_out))
    for i in range(min(fi, n)):
        x[i] *= 0.5 - 0.5 * math.cos(math.pi * i / fi)
    for i in range(min(fo, n)):
        x[n - 1 - i] *= 0.5 - 0.5 * math.cos(math.pi * i / fo)
    g = PEAK / peak(x)
    return [v * g for v in x]


def write_wav(path, x):
    data = array('h', [max(-32767, min(32767, int(round(v * 32767)))) for v in x])
    if sys.byteorder != 'little':
        data.byteswap()
    with open(path, 'wb') as f:
        w = wave.open(f, 'wb')
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
        w.close()


def read_wav(path):
    w = wave.open(path, 'rb')
    assert w.getnchannels() == 1 and w.getsampwidth() == 2 and w.getframerate() == SR, path
    data = array('h', w.readframes(w.getnframes()))
    w.close()
    if sys.byteorder != 'little':
        data.byteswap()
    return [v / 32768.0 for v in data]


# =============================================================================================================== farts
def fart(seed, dur, f0, pitch, pressure, wet=0.0, oq=0.45, jitter=0.03, shimmer=0.1, flesh=(180, 130),
         cheek=(650, 380), bright=2800, breath=0.12, flutter=(0.0, 0.0), sputter=0.0, squeal=0.0, double=0.0,
         room_wet=0.07):
    """A fart: the sphincter as a valve flapping open once a cycle. pitch and pressure are breakpoints; f0 follows
    the pressure a little, as it does; below the pressure that opens it a cycle is skipped, so it sputters."""
    rng = random.Random(seed)
    n = secs(dur)
    P = curve(pressure, n)
    wob = wander(n, 9, rng)
    fr_w = wander(n, 3, rng)
    sin = math.sin
    ph = rng.uniform(0, TAU)
    for i in range(n):
        p = P[i] * (1 + 0.12 * wob[i])
        if flutter[0]:
            ph += TAU * flutter[1] * (1 + 0.25 * fr_w[i]) / SR
            p *= 1 - flutter[0] * (0.5 + 0.5 * sin(ph))
        P[i] = p
    if sputter:   # the end breaks up into little puffs, further apart and weaker
        t, h = dur - sputter + 0.01, 0.75
        while t < dur - 0.03:
            w = rng.uniform(0.012, 0.03)
            hh = h * rng.uniform(0.6, 1.0)
            for i in range(secs(t), min(n, secs(t + w))):
                P[i] += hh * (0.5 - 0.5 * math.cos(TAU * (i - secs(t)) / max(1, secs(w))))
            t += w + rng.uniform(0.012, 0.05) * (1 + (t - (dur - sputter)) / sputter)
            h *= 0.86
    F = curve(pitch, n)
    pw = wander(n, 5, rng)
    for i in range(n):
        F[i] = f0 * F[i] * (0.78 + 0.22 * min(1.2, P[i] / 0.8)) * (1 + 0.035 * pw[i])

    src = [0.0] * n
    flow = [0.0] * n
    slap = [0.0] * n
    thr = 0.1
    r = rng.random
    g_ = rng.gauss
    p = 0.999
    cj, ca, coq, gprev, burst, alt = 1.0, 0.0, oq, 0.0, 0.0, 1.0
    bdec = math.exp(-1.0 / (0.003 * SR))
    for i in range(n):
        Pi = P[i]
        p += F[i] * cj / SR
        if p >= 1.0:
            p -= 1.0
            if Pi < thr or r() < 0.25 * max(0.0, 0.3 - Pi):
                ca = 0.0
            else:
                ca = (Pi - thr) ** 0.8 * max(0.2, 1 + g_(0, shimmer))
                alt = -alt
                ca *= 1 + alt * double
            cj = min(1.5, max(0.6, 1 + g_(0, jitter)))
            coq = min(0.85, max(0.2, oq * (1 + g_(0, 0.08))))
            if ca > 0 and r() < wet * 0.8:
                burst = ca * rng.uniform(0.3, 1.0)
        g = rosenberg(p, coq) * ca
        src[i] = g - gprev
        gprev = g
        flow[i] = g
        burst *= bdec
        slap[i] = burst * (2 * r() - 1)

    # the flesh: a soft, low resonance and the cheeks' broader one, damping the highs
    body = lp(src, bright)
    body = eq(body, flesh[0], 1.2, 6.0)
    body = eq(body, cheek[0], 1.3, 7.0)
    if squeal:
        body = eq(body, 1150, 4.0, 10 * squeal)
    body = lp(body, bright * 1.4)
    body = hp(body, 45)
    body = unit_rms(body)
    body = [math.tanh(0.3 * v) / 0.3 for v in body]   # the flesh can only go so far
    out = body[:]

    nz = noise(n, rng)
    air = [v * (0.12 * Pi + 0.88 * g) for v, Pi, g in zip(nz, P, flow)]
    air = lp(bp(air, 1100, 0.6), 3500)
    add(out, unit_rms(air), 0, breath)

    if wet:
        add(out, unit_rms(lp(bp(slap, 1700, 0.7), 5000)), 0, 0.45 * wet)
        crack = [0.0] * n
        for i in range(n):
            if r() < wet * P[i] * 220.0 / SR:
                crack[i] = g_(0, 1)
        crack = lp(hp(crack, 1500), 6500)
        if peak(crack) > 1e-9:
            add(out, unit_rms(crack), 0, 0.3 * wet)
        bub = [0.0] * n
        for _ in range(int(wet * dur * 34) + 1):
            for _try in range(40):
                i = rng.randrange(n)
                if P[i] > 0.25:
                    break
            f = math.exp(rng.uniform(math.log(280), math.log(2200)))
            add(bub, bubble(f, rng.uniform(0.3, 1.0), xi=rng.uniform(0.05, 0.25)), i)
        bub = bub[:n]
        add(out, unit_rms(bub), 0, 0.35 * wet)
    out = room(out, wet=room_wet, rt=0.3)
    return finish(out, fade_out=0.012)


def s_fart1():   # dry and squeaky: a tight, high, bright reed of a fart
    return fart(11, 0.38, 172, [(0, 0.88), (0.05, 1.08), (0.2, 1.16), (0.3, 1.02), (0.38, 0.82)],
                [(0, 0), (0.018, 0.85), (0.12, 1.0), (0.3, 0.8), (0.36, 0.3), (0.38, 0)],
                oq=0.3, jitter=0.012, shimmer=0.05, flesh=(280, 160), cheek=(950, 300), bright=4200, breath=0.07,
                squeal=0.9)


def s_fart2():   # a clean toot
    return fart(12, 0.48, 118, [(0, 1.04), (0.08, 1.12), (0.3, 1.0), (0.48, 0.78)],
                [(0, 0), (0.022, 1.0), (0.3, 0.85), (0.44, 0.45), (0.48, 0)],
                wet=0.06, oq=0.42, jitter=0.03, shimmer=0.09, flesh=(210, 140), cheek=(720, 340), bright=3200,
                breath=0.1)


def s_fart3():   # a low, flappy brap
    return fart(13, 0.56, 80, [(0, 1.0), (0.1, 1.08), (0.56, 0.84)],
                [(0, 0), (0.02, 1.0), (0.4, 0.9), (0.53, 0.3), (0.56, 0)],
                wet=0.15, oq=0.5, jitter=0.05, shimmer=0.18, flutter=(0.45, 11), flesh=(150, 120), cheek=(540, 380),
                bright=2500, breath=0.12, double=0.25)


def s_fart4():   # pff-pff-prrrt: three goes, then a sputter
    return fart(14, 0.64, 100, [(0, 1.1), (0.1, 1.0), (0.14, 1.15), (0.25, 1.0), (0.28, 1.12), (0.5, 0.85),
                                (0.64, 0.75)],
                [(0, 0), (0.015, 0.95), (0.07, 0.8), (0.09, 0.02), (0.125, 0.02), (0.14, 1.0), (0.2, 0.85),
                 (0.22, 0.02), (0.26, 0.02), (0.275, 1.0), (0.42, 0.8), (0.48, 0.0)],
                wet=0.25, oq=0.45, jitter=0.05, shimmer=0.14, flesh=(170, 130), cheek=(620, 380), bright=2700,
                breath=0.13, sputter=0.16, double=0.15)


def s_fart5():   # moist
    return fart(15, 0.74, 68, [(0, 1.06), (0.1, 1.12), (0.5, 0.92), (0.74, 0.8)],
                [(0, 0), (0.025, 1.0), (0.35, 0.92), (0.52, 0.6), (0.58, 0.0)],
                wet=0.6, oq=0.52, jitter=0.08, shimmer=0.22, flesh=(145, 120), cheek=(500, 400), bright=2300,
                breath=0.14, sputter=0.17, double=0.3, flutter=(0.25, 8))


def s_fart6():   # wet and sloppy: don't ask
    return fart(16, 0.88, 52, [(0, 1.1), (0.12, 1.15), (0.5, 0.95), (0.88, 0.8)],
                [(0, 0), (0.03, 1.0), (0.3, 0.95), (0.55, 0.7), (0.63, 0.0)],
                wet=1.0, oq=0.55, jitter=0.12, shimmer=0.3, flesh=(135, 120), cheek=(470, 420), bright=2100,
                breath=0.18, sputter=0.25, double=0.4, flutter=(0.4, 7))


def s_fart_long():   # a long one in three parts: a rumble, a rise to a squeak, and a sputter
    return fart(17, 1.62, 88, [(0, 1.1), (0.15, 1.2), (0.4, 1.0), (0.55, 0.78), (0.68, 0.85), (0.85, 1.35),
                               (0.96, 1.32), (1.1, 0.92), (1.62, 0.7)],
                [(0, 0), (0.03, 0.9), (0.35, 1.0), (0.5, 0.6), (0.54, 0.06), (0.58, 0.06), (0.61, 0.9), (0.8, 0.95),
                 (0.92, 0.8), (1.05, 0.8), (1.2, 0.35), (1.25, 0.0)],
                wet=0.35, oq=0.48, jitter=0.06, shimmer=0.16, flesh=(160, 125), cheek=(580, 380), bright=2600,
                breath=0.13, sputter=0.37, double=0.2, flutter=(0.25, 6))


# ============================================================================================================= splats
def splat(seed, size):
    """A soft wet mass landing: the thump of its weight, the squelch of it spreading and coming unstuck (wet
    surfaces parting in a crackle through the cavity they make), a spray of droplets, and a few bubbles popping."""
    rng = random.Random(seed)
    dur = (0.34, 0.46, 0.64)[size]
    n = secs(dur)
    out = [0.0] * n
    # the thump: a soft contact rings a low, damped body whose pitch drops as the mass spreads
    tc = (0.006, 0.009, 0.013)[size]
    fh, fl = ((170, 82), (140, 70), (115, 55))[size]
    exc = contact(tc, n)
    fcurve = curve([(0, fh), (0.07, fl), (dur, fl)], n)
    th = klatt(exc, fcurve, 55)
    th = klatt(th, fcurve, 90)
    smear = lp([v * math.exp(-i / (SR * (0.03 + 0.03 * size))) for i, v in enumerate(noise(n, rng))], 260)
    add(out, unit(th), 0, 1.0)
    add(out, unit(smear), 0, 0.45)
    # the squelch: wet surfaces parting (a dense, thinning crackle) in a cavity that closes as it spreads
    sq_len = (0.09, 0.16, 0.28)[size]
    m = secs(sq_len + 0.05)
    crk = [0.0] * m
    t = 0.004
    while t < sq_len:
        i = secs(t)
        if i < m:
            crk[i] += rng.gauss(0, 1) * math.exp(-t / (sq_len * 0.5))
        t += rng.expovariate(1500 * math.exp(-t / (sq_len * 0.6)) + 80)
    f1 = curve([(0, 1500 - 200 * size), (sq_len, 650 - 100 * size), (sq_len + 0.05, 550)], m)
    f2 = curve([(0, 2900 - 300 * size), (sq_len, 1700 - 200 * size), (sq_len + 0.05, 1500)], m)
    s1 = klatt(crk, f1, 260)
    s2 = klatt(crk, f2, 480)
    hiss = mul(noise(m, rng), curve([(0, 0), (0.006, 1), (sq_len * 0.6, 0.5), (sq_len + 0.04, 0)], m))
    hiss = tv_bp(hiss, f1, 2.5)
    sq = [a + 0.7 * b for a, b in zip(s1, s2)]
    flap = wander(m, 45, rng)
    sq = [v * (0.65 + 0.35 * w) for v, w in zip(sq, flap)]
    add(out, unit_rms(sq), secs(0.003), (0.22, 0.26, 0.3)[size])
    add(out, unit_rms(hiss), secs(0.003), 0.08)
    # the spray: droplets landing around, each a tiny ping and a tick
    drops = (14, 26, 46)[size]
    spray = [0.0] * n
    for _ in range(drops):
        t = 0.008 + rng.expovariate(1 / (0.035 + 0.025 * size))
        if t > dur - 0.05:
            continue
        a = rng.uniform(0.2, 1.0) * math.exp(-t / 0.18)
        f = math.exp(rng.uniform(math.log(1400), math.log(5200)))
        add(spray, bubble(f, a, xi=0.3, damp=1.5), secs(t))
        tick = secs(t)
        if tick < n:
            spray[tick] += a * rng.choice((-1, 1)) * 0.6
    spray = hp(spray[:n], 900)
    add(out, unit_rms(spray), 0, (0.05, 0.06, 0.07)[size])
    # a few bubbles burst in the mess
    for k in range((1, 3, 5)[size]):
        t = rng.uniform(0.05, dur * 0.65)
        f = math.exp(rng.uniform(math.log(320), math.log(1100)))
        b = bubble(f, rng.uniform(0.5, 1.0), xi=rng.uniform(0.08, 0.18), damp=1.8)
        b[0] += 0.3
        add(out, b, secs(t), (0.08, 0.09, 0.1)[size])
    out = room(out[:n + secs(0.2)], wet=0.09, rt=0.42)
    return finish(out, fade_out=0.02)


def s_splat1():
    return splat(21, 0)


def s_splat2():
    return splat(22, 1)


def s_splat3():
    return splat(23, 2)


# =============================================================================================================== voice
def eww(seed, f0, tract, dur):
    """A disgusted cartoon "Ewww!": a glottal source (Rosenberg pulse, its slope radiated) with vibrato, jitter,
    shimmer and breath, through a Klatt cascade gliding /i/ to /u/, nasalised, with a cartoon twang near 3 kHz.
    tract scales the formants: a shorter vocal tract for a smaller character."""
    rng = random.Random(seed)
    n = secs(dur)
    pitch = curve([(0, 0.9), (0.07, 1.06), (0.2, 1.12), (dur * 0.55, 1.0), (dur * 0.85, 0.84), (dur, 0.72)], n)
    amp = curve([(0, 0), (0.04, 0.75), (0.1, 1.0), (dur * 0.6, 0.9), (dur * 0.85, 0.55), (dur, 0)], n)
    vdep = curve([(0, 0.004), (dur * 0.3, 0.012), (dur, 0.03)], n)
    wv = wander(n, 4, rng)
    src = [0.0] * n
    flow = [0.0] * n
    p, cj, ca, gprev = 0.999, 1.0, 1.0, 0.0
    vib = 0.0
    vr = rng.uniform(5.3, 6.2)
    for i in range(n):
        vib += TAU * vr / SR
        f = f0 * pitch[i] * (1 + vdep[i] * math.sin(vib) + 0.008 * wv[i]) * cj
        p += f / SR
        if p >= 1:
            p -= 1
            cj = 1 + rng.gauss(0, 0.009)
            ca = 1 + rng.gauss(0, 0.05)
        g = rosenberg(p, 0.58) * ca * amp[i]
        src[i] = g - gprev
        gprev = g
        flow[i] = g
    # breath: turbulence at the glottis while it is open, more at the start and the end
    breath_amt = curve([(0, 1.0), (0.06, 0.35), (dur * 0.7, 0.35), (dur, 1.0)], n)
    asp = [v * (0.25 * a + g) * b for v, a, g, b in zip(noise(n, rng), amp, flow, breath_amt)]
    asp = hp(asp, 900)
    src = unit_rms(src)
    add(src, unit_rms(asp), 0, 0.11)
    # formants, /i/ (held a moment) to /u/
    glide = curve([(0, 0), (dur * 0.12, 0), (dur * 0.6, 1), (dur, 1)], n)
    def track(a, b):
        return [(a + (b - a) * u) * tract for u in glide]
    F1, F2, F3, F4 = track(290, 340), track(2250, 950), track(2950, 2350), track(3600, 3250)
    def level(a, b):   # decibels, /i/ to /u/
        return [10 ** ((a + (b - a) * u) / 20.0) for u in glide]
    # in parallel, each formant its own band at its own level (the classic recipe: alternate signs)
    y = [0.0] * n
    for F, B, A, sign in [(F1, 80, level(0, 0), 1), (F2, 110, level(-6, -4), -1), (F3, 170, level(-11, -20), 1),
                          (F4, 260, level(-19, -27), -1), ([4400 * tract] * n, 350, level(-26, -32), 1)]:
        q = [f / B for f in F]
        band = tv_bp(src, F, q, step=8)
        for k in range(n):
            y[k] += sign * A[k] * band[k]
    y = add(y, scale(tv_bp(src, [270 * tract] * n, 270 * tract / 100.0), 0.5))   # the nasal murmur ...
    y = anti_klatt(y, 620 * tract, 160)                                              # ... and the nose's zero
    y = eq(y, 3000 * tract, 2.0, 4.0)         # the twang that cartoon voices have
    y = hp(y, 90)
    y = room(y, wet=0.08, rt=0.3)
    return finish(y, fade_out=0.02)


def s_eww1():
    return eww(31, 430, 1.22, 0.5)


def s_eww2():
    return eww(32, 300, 1.11, 0.56)


def s_eww3():
    return eww(33, 190, 1.0, 0.62)


# ============================================================================================================ elastic
def s_twang():
    """The waistband of a giant pair of Y-fronts let go: the slap of the elastic, then the band flapping, low and
    fast-damped, its pitch falling as the tension goes, rattling against the cotton; and the air it pushes."""
    rng = random.Random(41)
    dur = 0.45
    n = secs(dur)
    f = [78 + 150 * math.exp(-i / (SR * 0.025)) + 22 * math.exp(-i / (SR * 0.15)) for i in range(n)]
    band = [0.0] * n
    for k in range(1, 11):
        a = abs(math.sin(k * math.pi * 0.17)) / k ** 1.05
        t60 = 0.32 / (1 + 0.45 * (k - 1))
        d = 6.9 / t60
        inh = 1 + 0.0018 * k * k
        ph = rng.uniform(0, 0.3)
        for i in range(n):
            ph += TAU * k * f[i] * inh / SR
            band[i] += a * math.sin(ph) * math.exp(-d * i / SR)
    band = unit(band)
    band = [math.tanh(2.2 * v) for v in band]     # the band slapping the cotton: a rattle in the highs
    band = lp(band, 3000)
    out = scale(band, 1.0)
    # the slap at release: broad, short
    sl = [v * math.exp(-i / (SR * 0.0025)) for i, v in enumerate(noise(secs(0.03), rng))]
    add(out, unit(bp(sl, 1900, 0.7)), 0, 0.55)
    add(out, unit(klatt(contact(0.004, secs(0.08)), 190, 110)), 0, 0.5)
    # the whoosh: air shoved aside, the band of it sweeping up and back down
    wn = secs(0.4)
    centre = curve([(0, 380), (0.07, 1700), (0.22, 900), (0.4, 450)], wn)
    wh = tv_bp(noise(wn, rng), centre, 1.3)
    wh = mul(wh, curve([(0, 0), (0.06, 1), (0.14, 0.6), (0.4, 0)], wn))
    wh = [v * (0.8 + 0.2 * w) for v, w in zip(wh, wander(wn, 30, rng))]
    add(out, unit(wh), secs(0.005), 0.45)
    out = room(out, wet=0.07, rt=0.4)
    return finish(out, fade_in=0.0008, fade_out=0.02)


# ================================================================================================================ wood
WOOD = [(185, 0.11, 1.0), (330, 0.09, 0.75), (515, 0.08, 0.9), (770, 0.065, 0.6), (1060, 0.055, 0.5),
        (1430, 0.045, 0.38), (1890, 0.04, 0.28), (2560, 0.032, 0.17), (3300, 0.025, 0.1)]


def s_creak():
    """Wood creaking under strain: stick-slip friction lets go in little slips, slow and ticking at first, then fast
    enough to groan, then slowing; each slip rings the plank's modes, and rubs a little noise."""
    rng = random.Random(51)
    dur = 0.62
    n = secs(dur)
    rate = curve([(0, 28), (0.1, 60), (0.26, 145), (0.42, 120), (0.55, 55), (dur, 30)], n)
    force = curve([(0, 0.35), (0.08, 0.8), (0.3, 1.0), (0.5, 0.75), (0.58, 0.35), (dur, 0.0)], n)
    exc = [0.0] * n
    rub = [0.0] * n
    t = 0.004
    while t < dur - 0.02:
        i = secs(t)
        a = force[i] * rng.uniform(0.55, 1.0)
        exc[i] += a
        exc[min(n - 1, i + 1)] -= 0.4 * a          # the slip: a sharp drop in force
        for j in range(i, min(n, i + secs(0.0015))):
            rub[j] += a * (2 * rng.random() - 1) * math.exp(-(j - i) / (SR * 0.0004))
        period = 1.0 / rate[i]
        t += period * (1 + rng.gauss(0, 0.035))
    for _ in range(3):                         # now and then a bigger slip
        i = rng.randrange(secs(0.1), secs(0.5))
        exc[i] += 0.7
    modes = [(f * rng.uniform(0.97, 1.03), t60, a * rng.uniform(0.7, 1.2)) for f, t60, a in WOOD]
    body = modal(exc, modes, n + secs(0.15))
    rub = hp(pad(rub, len(body)), 1800)
    out = unit(body)
    add(out, unit_rms(rub), 0, 0.05)
    out = hp(lp(out, 4500), 110)
    out = room(out, wet=0.08, rt=0.35)
    return finish(out, fade_out=0.02)


# =============================================================================================================== knocks
def impact(seed, tc, modes, n_secs, click=0.0, click_band=(2000, 8000), rattle=None, wet=0.08, rt=0.4, jitter=0.04):
    rng = random.Random(seed)
    n = secs(n_secs)
    exc = contact(tc, n)
    modes = [(f * (1 + rng.uniform(-jitter, jitter) * 0.25), t60, a * rng.uniform(1 - jitter * 5, 1 + jitter * 5))
             for f, t60, a in modes]
    out = unit(modal(exc, modes, n))
    if click:
        m = secs(0.012)
        c = [v * math.exp(-i / (SR * 0.0012)) for i, v in enumerate(noise(m, rng))]
        c = lp(hp(c, click_band[0]), click_band[1])
        add(out, unit(c), 0, click)
    if rattle:
        r = rattle(rng, n)
        add(out, r, 0, 1.0)
    out = room(out, wet=wet, rt=rt)
    return out


def s_thud_roll():
    """A cardboard toilet-roll tube knocked: a soft contact (paper gives), the tube wall's heavily damped low modes,
    the air column of an open tube ringing hollow, and a papery rustle."""
    modes = [(105, 0.07, 0.55), (180, 0.06, 0.8), (290, 0.05, 0.6), (410, 0.045, 0.4),
             (520, 0.15, 0.9), (531, 0.13, 0.4),         # the air column, open at both ends (a big roll)
             (1040, 0.09, 0.25), (1560, 0.06, 0.08)]
    def paper(rng, n):
        m = secs(0.05)
        p = [0.0] * m
        for _ in range(9):
            i = int(rng.expovariate(1 / (0.008 * SR)))
            if i < m:
                p[i] += rng.gauss(0, 1)
        p = [a + 0.3 * b * math.exp(-i / (SR * 0.006)) for i, (a, b) in enumerate(zip(p, noise(m, rng)))]
        p = lp(hp(p, 2200), 6000)
        return scale(unit(p), 0.11)
    return finish(impact(61, 0.0011, modes, 0.35, rattle=paper, rt=0.3), fade_in=0.0005, fade_out=0.02)


def s_thud_card():
    """A cardboard box or thin plastic: a firmer contact, a dense cluster of panel modes, all short; flat and dry."""
    rng = random.Random(62)
    modes = []
    for _ in range(18):
        f = math.exp(rng.uniform(math.log(260), math.log(3000)))
        modes.append((f, 0.025 + 0.035 * rng.random() * (300 / f) ** 0.3, (700 / f) ** 0.2 * rng.uniform(0.5, 1)))
    modes.append((160, 0.035, 0.3))
    return finish(impact(63, 0.0004, modes, 0.25, click=0.45, click_band=(1200, 5000), wet=0.07, rt=0.3),
                  fade_in=0.0005, fade_out=0.015)


def s_thud_hard():
    """A solid knock on wood (or stone, or metal): a hard contact, a free bar's modes (1 : 2.756 : 5.404 : 8.933)
    ringing clearly, a few plate modes, the low weight of the block, a tick of contact."""
    f1 = 410
    modes = [(f1, 0.26, 1.0), (f1 * 2.756, 0.15, 0.8), (f1 * 5.404, 0.08, 0.5), (f1 * 8.933, 0.045, 0.3),
             (f1 * 1.62, 0.09, 0.35), (f1 * 3.9, 0.06, 0.3), (115, 0.08, 0.5)]
    return finish(impact(64, 0.0003, modes, 0.45, click=0.22, click_band=(3000, 9000), wet=0.09, rt=0.32),
                  fade_in=0.0003, fade_out=0.02)


def s_thud_glass():
    """Glass or porcelain knocked, not broken: a very hard, short contact, and a cup's inharmonic modes (each a
    near pair, beating) ringing bright and long."""
    f1 = 1720
    modes = []
    for ratio, t60, a in [(1.0, 0.7, 1.0), (2.32, 0.5, 0.9), (3.86, 0.36, 0.7), (5.81, 0.24, 0.45),
                          (0.61, 0.3, 0.25)]:
        f = f1 * ratio
        modes.append((f * 0.9985, t60, a * 0.6))
        modes.append((f * 1.0015, t60 * 0.9, a * 0.45))
    return finish(impact(65, 0.00012, modes, 0.85, click=0.25, click_band=(4000, 10000), wet=0.1),
                  fade_in=0.0003, fade_out=0.03)


def s_thud_squeak():
    """A rubber duck squeezed by a hit: a soft rubbery thump, then air forced through the reed in its base, a squeak
    that rises and falls, coloured by the hollow body."""
    rng = random.Random(66)
    dur = 0.36
    n = secs(dur)
    thump = unit(modal(contact(0.003, n), [(150, 0.07, 1.0), (330, 0.05, 0.6), (690, 0.03, 0.3)], n))
    out = scale(thump, 0.55)
    sq0 = secs(0.012)
    m = secs(0.3)
    f = curve([(0, 980), (0.035, 1480), (0.12, 1640), (0.24, 1380), (0.3, 1120)], m)
    a = curve([(0, 0), (0.014, 1), (0.22, 0.9), (0.3, 0)], m)
    wob = wander(m, 25, rng)
    reed = [0.0] * m
    p = 0.0
    gprev = 0.0
    for i in range(m):
        p += f[i] * (1 + 0.012 * wob[i]) / SR
        if p >= 1:
            p -= 1
        g = rosenberg(p, 0.42) * a[i]
        reed[i] = g - gprev
        gprev = g
    air = mul(noise(m, rng), a)
    reed = unit_rms(reed)
    add(reed, unit_rms(hp(air, 2000)), 0, 0.12)
    reed = klatt(reed, 2300, 600)
    reed = lp(reed, 6000)
    add(out, unit(reed), sq0, 1.0)
    out = room(out, wet=0.08, rt=0.4)
    return finish(out, fade_in=0.0005, fade_out=0.02)


# ============================================================================================================== shatter
def s_shatter():
    """Glass and porcelain smashing: the crack (a broadband snap and a crunch of many breaks at once), then the
    shards: each its own tiny, bright, inharmonic resonator, landing and bouncing, lower and longer the bigger it is,
    each bounce a little sooner and softer than the last."""
    rng = random.Random(71)
    dur = 1.25
    n = secs(dur)
    out = [0.0] * n
    # the crack
    sn = secs(0.02)
    snap = [v * math.exp(-i / (SR * 0.0018)) for i, v in enumerate(noise(sn, rng))]
    add(out, unit(hp(snap, 700)), 0, 1.0)
    crunch = [0.0] * n
    for _ in range(45):
        t = rng.expovariate(1 / 0.012)
        f = math.exp(rng.uniform(math.log(900), math.log(7000)))
        modes = [(f, rng.uniform(0.02, 0.06), 1.0), (f * rng.uniform(1.6, 2.4), 0.03, 0.6)]
        add(crunch, modal(contact(0.0001, secs(0.08)), modes), secs(t), rng.uniform(0.3, 1.0))
    add(out, unit(crunch[:n]), 0, 0.8)
    body = modal(contact(0.0003, secs(0.25)), [(1150, 0.12, 1.0), (2680, 0.09, 0.6), (4400, 0.06, 0.4)])
    add(out, unit(body), 0, 0.35)
    # the shards
    tink = [0.0] * n
    for k in range(150):
        size = rng.paretovariate(1.6)          # many small, a few big
        size = min(size, 6.0)
        f = min(9800, 9500 / size ** 0.75 * rng.uniform(0.8, 1.2))
        f = max(f, 1500)
        modes = [(f, 0.03 + 0.04 * size ** 0.5, 1.0)]
        for ratio in (rng.uniform(1.5, 2.1), rng.uniform(2.6, 3.4)):
            if f * ratio < 10300:
                modes.append((f * ratio, 0.025 + 0.02 * size ** 0.5, rng.uniform(0.3, 0.7)))
        ir = modal(contact(0.0001, secs(0.25)), modes)
        lim = 1e-4 * peak(ir)
        e = [i for i in range(len(ir)) if abs(ir[i]) > lim]
        ir = ir[:e[-1] + 1] if e else ir
        amp = size ** 0.6 * rng.uniform(0.4, 1.0)
        t = 0.015 + rng.expovariate(1 / 0.07)
        hop = rng.uniform(0.06, 0.22) * size ** 0.15
        e_rest = rng.uniform(0.35, 0.55)
        while t < dur - 0.06 and amp > 0.04:
            add(tink, ir, secs(t), amp * rng.uniform(0.8, 1.1))
            t += hop
            hop *= e_rest
            amp *= e_rest + 0.1
            if hop < 0.008:
                break
    tink = tink[:n]
    add(out, unit(tink), 0, 0.5)
    out = room(out, wet=0.12, rt=0.45)
    return finish(out, fade_in=0.0003, fade_out=0.04)


# ================================================================================================================ water
def s_flush():
    """A toilet flushing: the lever's clunk and the flapper lifting, the rush of water (broad turbulence, a swirl
    resonance that rises as the bowl fills and falls as it empties, the heavy low weight of it), froth, the siphon's
    gurgling, and the final glug as it pulls air."""
    rng = random.Random(81)
    dur = 2.45
    n = secs(dur)
    out = [0.0] * n
    # the lever: a plastic handle clacks, the tank thunks
    lever = unit(modal(contact(0.0004, secs(0.15)), [(830, 0.05, 1.0), (1650, 0.04, 0.6), (2900, 0.03, 0.4),
                                                     (4300, 0.02, 0.2)]))
    tank = unit(modal(contact(0.0016, secs(0.2)), [(210, 0.08, 1.0), (470, 0.06, 0.5), (930, 0.05, 0.3)]))
    add(out, lever, 0, 0.6)
    add(out, tank, 0, 0.45)
    add(out, lever, secs(0.11), 0.2)
    # the water
    A = curve([(0, 0), (0.09, 0), (0.3, 0.75), (0.55, 1.0), (1.25, 0.95), (1.65, 0.7), (2.0, 0.45), (2.3, 0.22),
               (dur, 0.0)], n)
    centre = curve([(0, 380), (0.5, 900), (1.0, 1250), (1.5, 820), (2.0, 450), (dur, 300)], n)
    sw = wander(n, 1.5, rng)
    ph = 0.0
    for i in range(n):
        ph += TAU * (2.6 + 0.6 * sw[i]) / SR
        centre[i] *= 1 + 0.17 * math.sin(ph)
    nz = noise(n, rng)
    swirl = tv_bp(nz, centre, 1.4)
    hiss = lp(hp(noise(n, rng), 700), 6500)
    rumble = lp(lp(noise(n, rng), 160), 160)
    gate = [1.0] * n
    gw = wander(n, 13, rng)
    late = curve([(0, 0), (1.25, 0), (1.9, 0.75), (dur, 0.9)], n)
    for i in range(n):
        gate[i] = 1 - late[i] * (0.5 + 0.5 * gw[i]) ** 2
    water = [(0.9 * a + 0.45 * b + 0.55 * c) for a, b, c in
             zip(unit_rms(swirl), unit_rms(hiss), unit_rms(rumble))]
    water = [v * e * g for v, e, g in zip(water, A, gate)]
    add(out, scale(unit(water), 1.0), 0, 0.75)
    # froth: many small bubbles while it pours, then bigger ones as it gurgles away
    froth = [0.0] * n
    rate = curve([(0, 0), (0.2, 25), (0.6, 60), (1.3, 60), (1.7, 35), (2.2, 15), (dur, 0)], n)
    t = 0.15
    while t < dur - 0.1:
        f = math.exp(rng.uniform(math.log(600), math.log(2800)))
        add(froth, bubble(f, rng.uniform(0.2, 1.0), xi=0.1), secs(t))
        t += rng.expovariate(max(1.0, rate[secs(t)]))
    add(out, unit_rms(froth[:n]), 0, 0.05)
    gurg = [0.0] * n
    t = 1.3
    while t < 2.25:
        f = math.exp(rng.uniform(math.log(160), math.log(650)))
        add(gurg, bubble(f, rng.uniform(0.3, 1.0), xi=rng.uniform(0.08, 0.25), damp=1.5), secs(t))
        t += rng.expovariate(16)
    add(out, unit(gurg[:n]), 0, 0.22)
    # the glug: the siphon breaks and gulps air
    g0 = 2.08
    sl = secs(0.22)
    slurp = tv_bp(noise(sl, rng), curve([(0, 1100), (0.22, 260)], sl), 3.0)
    slurp = mul(slurp, curve([(0, 0), (0.03, 1), (0.1, 0.8), (0.22, 0)], sl))
    add(out, unit(slurp), secs(g0), 0.32)
    for dt, f, a in [(0.05, 190, 0.8), (0.13, 150, 1.0), (0.21, 118, 0.7)]:
        add(out, bubble(f, a, xi=0.35, damp=3.0), secs(g0 + dt), 0.4)
    out = hp(hp(out[:n + secs(0.1)], 70), 70)
    out = room(out, wet=0.13, rt=0.45)
    return finish(out, fade_in=0.0005, fade_out=0.06)


def s_pop():
    """A pop: a sharp snap of air, then the little cavity it leaves ringing up in pitch as it closes, and a puff."""
    rng = random.Random(91)
    n = secs(0.12)
    out = [0.0] * n
    snap = [0.0] * n
    snap[0], snap[1], snap[2] = 1.0, -0.6, 0.2
    add(out, lp(snap, 7000), 0, 0.8)
    ring = [0.0] * n
    ph = 0.0
    for i in range(n):
        t = i / SR
        ph += TAU * (520 + 480 * (1 - math.exp(-t / 0.02))) / SR
        ring[i] = math.sin(ph) * math.exp(-t / 0.016)
    add(out, ring, 0, 0.9)
    puff = mul(noise(n, rng), [math.exp(-i / (SR * 0.006)) for i in range(n)])
    add(out, unit(lp(puff, 2200)), 0, 0.3)
    out = room(out, wet=0.04, rt=0.25)
    return finish(out, fade_in=0.0003, fade_out=0.01, floor_db=-48)


# ================================================================================================================= fly
def s_buzz():
    """A housefly, to loop: wings beating near 205 Hz (a whole number of cycles in the second; the pitch wanders only
    by sines that are themselves whole numbers of cycles, so the phase comes back where it began), harmonics up to
    about 4 kHz in a pulse each wingbeat, the loudness and the brightness swaying as it turns. Its air noise repeats
    each second, and the filters and the room run round the loop until they settle."""
    rng = random.Random(101)
    N = SR                                  # exactly one second
    f0 = 205
    mods = [(1, 6.0), (2, 3.5), (3, 4.0), (7, 1.5)]   # (cycles a second, hertz of swing)
    ampmods = [(1, 0.12), (2, 0.08), (5, 0.06), (11, 0.04)]
    brimods = [(1, 0.3), (3, 0.25), (4, 0.15)]
    pm = [rng.uniform(0, TAU) for _ in mods]
    pa = [rng.uniform(0, TAU) for _ in ampmods]
    pb = [rng.uniform(0, TAU) for _ in brimods]
    K = 20
    hph = [rng.uniform(0, TAU) for _ in range(K + 1)]
    T = 2048
    def table(lo, hi):
        tb = [0.0] * T
        for k in range(lo, hi + 1):
            a = 1.0 / k ** 0.55
            for j in range(T):
                tb[j] += a * math.sin(TAU * k * j / T + hph[k])
        return tb
    low, high = table(1, 3), table(4, K)
    # each of the 205 wingbeats a little different in strength and brightness, the same each time round
    beat_a = [1 + rng.gauss(0, 0.07) for _ in range(f0)]
    beat_b = [rng.gauss(0, 0.12) for _ in range(f0)]
    mods += [(13, 2.0), (19, 1.6), (29, 1.2)]
    pm += [rng.uniform(0, TAU) for _ in range(3)]
    ampmods += [(23, 0.05), (37, 0.04)]
    pa += [rng.uniform(0, TAU) for _ in range(2)]
    out = [0.0] * N
    sin, cos = math.sin, math.cos
    for i in range(N):
        t = i / SR
        ph = f0 * t
        for (c, d), p0 in zip(mods, pm):
            ph += d / (TAU * c) * (cos(p0) - cos(TAU * c * t + p0))  # the integral of d*sin(2*pi*c*t + p0)
        x = (ph % 1.0) * T
        beat = int(math.floor(ph)) % f0
        nb = (beat + 1) % f0
        u = ph % 1.0
        ba = beat_a[beat] + (beat_a[nb] - beat_a[beat]) * u
        bb = beat_b[beat] + (beat_b[nb] - beat_b[beat]) * u
        j = int(x)
        fr = x - j
        j1 = (j + 1) % T
        lv = low[j] + (low[j1] - low[j]) * fr
        hv = high[j] + (high[j1] - high[j]) * fr
        a = 1.0
        for (c, d), p0 in zip(ampmods, pa):
            a += d * sin(TAU * c * t + p0)
        b = 0.9
        for (c, d), p0 in zip(brimods, pb):
            b += d * 0.5 * sin(TAU * c * t + p0)
        out[i] = a * ba * (lv + (b + bb) * hv)
    # wing air: noise that repeats each second, swaying with the wings
    nz = noise(N, rng)
    air = lp(hp(nz * 3, 1500), 5000)[2 * N:]
    air = [v * (0.6 + 0.4 * sin(TAU * f0 * i / SR)) for i, v in enumerate(air)]
    out = unit_rms(out)
    add(out, unit_rms(air), 0, 0.12)
    out = (lp(out * 3, 4200))[2 * N:]
    out = (hp(out * 3, 90))[2 * N:]
    out = room_loop(out, wet=0.06, rt=0.35)
    return finish(out, loop=True)


SOUNDS = [
    ('fart1', s_fart1), ('fart2', s_fart2), ('fart3', s_fart3), ('fart4', s_fart4), ('fart5', s_fart5),
    ('fart6', s_fart6), ('fart_long', s_fart_long),
    ('splat1', s_splat1), ('splat2', s_splat2), ('splat3', s_splat3),
    ('eww1', s_eww1), ('eww2', s_eww2), ('eww3', s_eww3),
    ('twang', s_twang), ('creak', s_creak),
    ('thud_roll', s_thud_roll), ('thud_card', s_thud_card), ('thud_hard', s_thud_hard), ('thud_glass', s_thud_glass),
    ('thud_squeak', s_thud_squeak), ('shatter', s_shatter),
    ('flush', s_flush), ('pop', s_pop), ('buzz', s_buzz),
]


# ============================================================================================================ checking
def fft(re, im):
    """In place, radix 2."""
    n = len(re)
    j = 0
    for i in range(1, n):
        bit = n >> 1
        while j & bit:
            j ^= bit
            bit >>= 1
        j |= bit
        if i < j:
            re[i], re[j] = re[j], re[i]
            im[i], im[j] = im[j], im[i]
    size = 2
    while size <= n:
        half = size // 2
        w = -TAU / size
        for k in range(half):
            c, s = math.cos(w * k), math.sin(w * k)
            for a in range(k, n, size):
                b = a + half
                tr = re[b] * c - im[b] * s
                ti = re[b] * s + im[b] * c
                re[b], im[b] = re[a] - tr, im[a] - ti
                re[a] += tr
                im[a] += ti
        size *= 2


def power(frame):
    n = len(frame)
    re = [v * (0.5 - 0.5 * math.cos(TAU * i / n)) for i, v in enumerate(frame)]
    im = [0.0] * n
    fft(re, im)
    return [re[k] * re[k] + im[k] * im[k] for k in range(n // 2 + 1)]


def frames(x, size=1024, hop=512):
    x = x + [0.0] * size
    return [(i, x[i:i + size]) for i in range(0, max(1, len(x) - 2 * size + hop), hop)]


def centroid(pw):
    hzb = SR / (2.0 * (len(pw) - 1))
    s = sum(pw) or 1e-20
    return sum(k * hzb * p for k, p in enumerate(pw)) / s


def f0_of(x, lo=40, hi=2200):
    """Autocorrelation pitch of the loudest 2048 samples: (hertz, clarity 0..1)."""
    size = min(2048, len(x))
    best, at = -1, 0
    for i in range(0, len(x) - size + 1, 256):
        e = sum(v * v for v in x[i:i + size:4])
        if e > best:
            best, at = e, i
    seg = x[at:at + size]
    m = sum(seg) / len(seg)
    seg = [v - m for v in seg]
    r0 = sum(v * v for v in seg) or 1e-20
    lmin, lmax = int(SR / hi), min(int(SR / lo), size // 2)
    rs = [sum(seg[i] * seg[i + L] for i in range(0, size - L, 2)) * 2 / r0 for L in range(lmin, lmax)]
    start = next((q for q in range(len(rs)) if rs[q] < 0.2), 0)   # past the first lobe
    k = max(range(start, len(rs)), key=lambda q: rs[q])
    # prefer the shortest lag that is nearly as strong (avoid octave errors down)
    for q in range(max(1, start), len(rs) - 1):
        if rs[q] > 0.85 * rs[k] and rs[q] >= rs[q - 1] and rs[q] >= rs[q + 1]:
            k = q
            break
    return SR / float(k + lmin), rs[k]


def lpc_peaks(seg, order=14, fmax=4500):
    pre = [seg[0]] + [seg[i] - 0.9 * seg[i - 1] for i in range(1, len(seg))]
    n = len(pre)
    w = [v * (0.54 - 0.46 * math.cos(TAU * i / (n - 1))) for i, v in enumerate(pre)]
    r = [sum(w[i] * w[i + k] for i in range(n - k)) for k in range(order + 1)]
    r[0] *= 1.0001
    a = [1.0] + [0.0] * order
    e = r[0]
    for i in range(1, order + 1):
        acc = r[i] + sum(a[j] * r[i - j] for j in range(1, i))
        k = -acc / e
        a = [a[j] + k * a[i - j] if 0 < j < i else a[j] for j in range(order + 1)]
        a[i] = k
        e *= 1 - k * k
    spec = []
    for f in range(100, fmax, 10):
        w0 = TAU * f / SR
        re = sum(a[j] * math.cos(w0 * j) for j in range(order + 1))
        im = sum(a[j] * math.sin(w0 * j) for j in range(order + 1))
        spec.append((f, -10 * math.log10(re * re + im * im + 1e-20)))
    return [spec[i][0] for i in range(1, len(spec) - 1) if spec[i][1] > spec[i - 1][1] and spec[i][1] > spec[i + 1][1]]


def db(v):
    return 20 * math.log10(max(v, 1e-9))


def basic(name, x):
    n = len(x)
    pk = peak(x)
    five = secs(0.005)
    line = '%-11s %5.3f s %7d B  peak %5.1f dBFS  rms %5.1f dBFS  dc %+.5f  first/last sample %.4f/%.4f  ' \
           'first/last 5 ms peak %5.1f/%5.1f dBFS' % (
               name, n / float(SR), 44 + 2 * n, db(pk), db(rms(x)), sum(x) / n, abs(x[0]), abs(x[-1]),
               db(max(abs(v) for v in x[:five])), db(max(abs(v) for v in x[-five:])))
    if name == 'buzz':
        steps = sorted(abs(x[i + 1] - x[i]) for i in range(n - 1))
        jump = abs(x[0] - x[-1])
        line += '\n            loop: last->first jump %.4f; sample steps median %.4f, 99%% %.4f, max %.4f' % (
            jump, steps[len(steps) // 2], steps[int(len(steps) * 0.99)], steps[-1])
    return line


def analyse(name, x):
    fr = frames(x)
    pws = [(i, power(f)) for i, f in fr]
    hzb = SR / 1024.0
    tot = [0.0] * 513
    for _, pw in pws:
        for k, p in enumerate(pw):
            tot[k] += p
    allp = sum(tot) or 1e-20
    bands = [(0, 250), (250, 1000), (1000, 4000), (4000, SR / 2 + 1)]
    bp_ = [sum(p for k, p in enumerate(tot) if lo <= k * hzb < hi) / allp * 100 for lo, hi in bands]
    energies = [sum(pw) for _, pw in pws]
    emax = max(energies)
    cs = []
    for q in (0.1, 0.3, 0.5, 0.7, 0.9):
        j = min(len(pws) - 1, int(q * len(pws)))
        cs.append('%5.0f' % centroid(pws[j][1]) if energies[j] > emax * 1e-4 else '    -')
    pkbin = max(range(1, 513), key=lambda k: tot[k])
    line = '            centroid %5.0f Hz overall; at 10/30/50/70/90%%: %s; strongest %4.0f Hz; ' \
           'energy <250/250-1k/1-4k/>4k: %2.0f/%2.0f/%2.0f/%2.0f %%' % (
               centroid(tot), ' '.join(cs), pkbin * hzb, bp_[0], bp_[1], bp_[2], bp_[3])
    if name.startswith(('fart', 'eww', 'buzz', 'thud_squeak', 'twang', 'creak')):
        f, c = f0_of(x)
        line += '\n            pitch %.0f Hz (clarity %.2f)' % (f, c)
    if name.startswith('eww'):
        n = len(x)
        for q in (0.12, 0.7):
            i = int(q * n)
            line += '; LPC peaks at %d%%: %s' % (q * 100, ' '.join('%d' % v for v in lpc_peaks(x[i:i + 512])[:4]))
    return line


def spectrogram(wav, png):
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', wav, '-lavfi',
                    'showspectrumpic=s=1024x512:legend=1:scale=log:fscale=log:color=intensity:drange=90', png], check=True)


def main():
    args = sys.argv[1:]
    out_dir = OUT
    if '--out' in args:   # somewhere else, to try things
        out_dir = args[args.index('--out') + 1]
        args = args[:args.index('--out')] + args[args.index('--out') + 2:]
    only = [a for a in args if not a.startswith('--')]
    os.makedirs(out_dir, exist_ok=True)
    total = 0
    made = []
    for name, make in SOUNDS:
        path = os.path.join(out_dir, name + '.wav')
        if not only or name in only:
            t0 = time.time()
            x = make()
            try:
                write_wav(path, x)
            except PermissionError:   # open in a player, say
                print('%s: could not write %s (open in another program?); left as it was' % (name, path))
            if '--times' in args:
                print('%-11s made in %.1f s' % (name, time.time() - t0))
        x = read_wav(path)
        made.append((name, x))
        total += os.path.getsize(path)
        if only and name not in only:
            continue
        print(basic(name, x), flush=True)
        if '--analyse' in args:
            print(analyse(name, x), flush=True)
        if '--spectrograms' in args:
            os.makedirs(PREVIEWS, exist_ok=True)
            spectrogram(path, os.path.join(PREVIEWS, name + '.png'))
    print('%d sounds, %d bytes' % (len(made), total))
    if '--previews' in args:
        os.makedirs(PREVIEWS, exist_ok=True)
        gap = [0.0] * secs(0.4)
        allx = []
        for name, x in made:
            allx += x + gap
        write_wav(os.path.join(PREVIEWS, 'all.wav'), allx)
        print('footage/sounds/all.wav: %.1f s' % (len(allx) / float(SR)))


if __name__ == '__main__':
    main()
