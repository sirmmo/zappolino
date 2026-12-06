#!/usr/bin/env python3
"""Synthesises Zappolino 1325's sounds and its theme (original, made here from sine waves, noise
and plucked strings; no samples, no recordings): python3 tools/make_sounds.py
Writes assets/sounds/*.wav (22,050 Hz, 16-bit, mono). Standard library only; deterministic."""
import math
import os
import random
import struct
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "sounds")
rng = random.Random(1325)


def write(name, samples, gain=0.9):
    peak = max(1e-6, max(abs(s) for s in samples))
    k = gain / peak
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s * k)) * 32767)) for s in samples))


def env(t, a, d):
    """Attack a, then exponential decay with time constant d."""
    if t < a:
        return t / a
    return math.exp(-(t - a) / d)


def noise(n):
    return [rng.uniform(-1, 1) for _ in range(n)]


def lowpass(x, cut):
    a = 1 - math.exp(-2 * math.pi * cut / RATE)
    y, out = 0.0, []
    for s in x:
        y += a * (s - y)
        out.append(y)
    return out


def highpass(x, cut):
    lp = lowpass(x, cut)
    return [a - b for a, b in zip(x, lp)]


def bandpass(x, lo, hi):
    return highpass(lowpass(x, hi), lo)


def mix(*tracks):
    n = max(len(t) for t in tracks)
    return [sum(t[i] for t in tracks if i < len(t)) for i in range(n)]


def secs(s):
    return int(s * RATE)


def pluck(freq, dur, damp=0.996, bright=0.5):
    """Karplus-Strong plucked string."""
    p = max(2, int(RATE / freq))
    buf = [rng.uniform(-1, 1) * bright + rng.uniform(-1, 1) * (1 - bright) * 0.3 for _ in range(p)]
    out = []
    for i in range(secs(dur)):
        v = buf[i % p]
        nxt = buf[(i + 1) % p]
        buf[i % p] = damp * 0.5 * (v + nxt)
        out.append(v)
    return out


# ---- effects

def swing():
    n = secs(0.32)
    x = noise(n)
    out = []
    for i, s in enumerate(x):
        t = i / RATE
        out.append(s * math.sin(math.pi * t / 0.32) ** 2)
    return bandpass(out, 500, 2600)


def clang():
    n = secs(0.7)
    parts = [(820, 1.0), (1310, 0.7), (2090, 0.5), (2760, 0.35), (3530, 0.25)]
    out = []
    for i in range(n):
        t = i / RATE
        s = sum(a * math.sin(2 * math.pi * f * t) * math.exp(-t * (5 + f / 600)) for f, a in parts)
        out.append(s)
    hit = [v * math.exp(-i / 200) for i, v in enumerate(noise(secs(0.05)))]
    return mix(out, hit)


def thud():
    n = secs(0.35)
    out = []
    for i in range(n):
        t = i / RATE
        f = 110 * math.exp(-t * 6) + 50
        out.append(math.sin(2 * math.pi * f * t) * env(t, 0.004, 0.08))
    nz = lowpass([v * env(i / RATE, 0.001, 0.03) for i, v in enumerate(noise(n))], 900)
    return mix(out, [v * 0.8 for v in nz])


def bolt():
    tw = pluck(180, 0.45, 0.993, 0.9)
    tw = [v * env(i / RATE, 0.001, 0.15) for i, v in enumerate(tw)]
    click = [v * math.exp(-i / 80) for i, v in enumerate(noise(secs(0.02)))]
    whiz = bandpass([v * math.sin(math.pi * min(1, i / secs(0.25))) * math.exp(-i / secs(0.12)) for i, v in enumerate(noise(secs(0.25)))], 1500, 4000)
    return mix(tw, click, [v * 0.4 for v in [0] * secs(0.03) + whiz])


def block():
    n = secs(0.3)
    out = []
    for i in range(n):
        t = i / RATE
        out.append((math.sin(2 * math.pi * 240 * t) + 0.6 * math.sin(2 * math.pi * 410 * t) + 0.3 * math.sin(2 * math.pi * 690 * t)) * env(t, 0.002, 0.05))
    knock = lowpass([v * math.exp(-i / 150) for i, v in enumerate(noise(secs(0.06)))], 1800)
    return mix(out, knock)


def fall():
    """The mock-epic fall: a slide whistle going down, and a soft bump."""
    n = secs(0.75)
    out, ph = [], 0.0
    for i in range(n):
        t = i / RATE
        f = 1400 * math.exp(-t * 2.4) + 180
        ph += 2 * math.pi * f / RATE
        vib = 1 + 0.02 * math.sin(2 * math.pi * 7 * t)
        out.append(math.sin(ph * vib) * env(t, 0.02, 0.5) * 0.6)
    bump = [0.0] * secs(0.6) + thud()
    return mix(out, [v * 0.7 for v in bump])


def pickup():
    """The bucket: an iron handle's clink and a wooden knock."""
    clink = []
    for i in range(secs(0.4)):
        t = i / RATE
        clink.append((math.sin(2 * math.pi * 2300 * t) + 0.5 * math.sin(2 * math.pi * 3410 * t)) * math.exp(-t * 18))
    wood = []
    for i in range(secs(0.3)):
        t = i / RATE
        wood.append((math.sin(2 * math.pi * 330 * t) + 0.5 * math.sin(2 * math.pi * 560 * t)) * env(t, 0.002, 0.05))
    return mix(clink, [0.0] * secs(0.06) + wood)


def brass(freqs, dur, vib=5.0):
    """A bright reed-brass voice (bandlimited sawtooth through a softening filter)."""
    out = []
    for i in range(secs(dur)):
        t = i / RATE
        s = 0.0
        for f in freqs:
            fv = f * (1 + 0.004 * math.sin(2 * math.pi * vib * t))
            for h in range(1, 9):
                s += math.sin(2 * math.pi * fv * h * t) / h * (0.9 ** h)
        out.append(s * env(t, 0.04, dur * 0.8) * min(1, (dur - t) / 0.08))
    return lowpass(out, 2600)


def horn():
    """The goal: a short fanfare of chiarine (C-G-C), with a drum."""
    notes = [(262, 0.18), (392, 0.18), (523, 0.6)]
    out = []
    for f, d in notes:
        out += brass([f, f * 1.5], d)
    return mix(out, drum(), [0.0] * secs(0.36) + drum())


def rally():
    out = brass([392], 0.14) + brass([392], 0.14) + brass([523], 0.4)
    return out


def drum():
    n = secs(0.4)
    out = []
    for i in range(n):
        t = i / RATE
        f = 90 * math.exp(-t * 9) + 60
        out.append(math.sin(2 * math.pi * f * t) * env(t, 0.003, 0.12))
    sn = bandpass([v * env(i / RATE, 0.001, 0.05) for i, v in enumerate(noise(n))], 300, 3000)
    return mix(out, [v * 0.5 for v in sn])


def bell():
    """The end: a bronze bell (inharmonic partials)."""
    n = secs(3.0)
    parts = [(220, 1.0, 1.2), (440 * 1.19, 0.6, 1.6), (440 * 1.5, 0.4, 2.2), (440 * 2.0, 0.5, 2.6), (440 * 2.66, 0.25, 3.5), (110, 0.5, 0.9)]
    out = []
    for i in range(n):
        t = i / RATE
        out.append(sum(a * math.sin(2 * math.pi * f * t) * math.exp(-t * k) for f, a, k in parts) * env(t, 0.002, 10))
    return out


def cheer():
    """A crowd: band-passed noise swelling, with many voices' formants."""
    n = secs(2.2)
    x = noise(n)
    a = bandpass(x, 350, 1100)
    b = bandpass(noise(n), 1100, 2600)
    out = []
    for i in range(n):
        t = i / RATE
        e = math.sin(math.pi * min(1, t / 2.2)) ** 0.7
        wob = 1 + 0.3 * math.sin(2 * math.pi * 3.1 * t) * math.sin(2 * math.pi * 0.7 * t)
        out.append((a[i] + 0.6 * b[i]) * e * wob)
    return out


def splash():
    n = secs(0.5)
    return bandpass([v * env(i / RATE, 0.01, 0.15) for i, v in enumerate(noise(n))], 400, 5000)


# ---- the theme: an original tune in D dorian over a drone, on a shawm, a lute and a tabor

def theme():
    bpm = 104
    beat = 60.0 / bpm
    # (midi note or None, beats): sixteen bars of 3/4, written for this game.
    tune = [
        (62, 1), (65, 1), (67, 1), (69, 2), (67, 1), (65, 1), (64, 1), (62, 1), (64, 3),
        (65, 1), (67, 1), (69, 1), (72, 2), (71, 1), (69, 1), (67, 1), (65, 1), (67, 3),
        (69, 1), (72, 1), (74, 1), (72, 1.5), (71, 0.5), (69, 1), (67, 1), (65, 1), (64, 1), (62, 3),
        (69, 1), (67, 1), (65, 1), (64, 1), (65, 1), (67, 1), (65, 1), (64, 1), (60, 1), (62, 3),
        (74, 1), (72, 1), (71, 1), (69, 2), (67, 1), (65, 2), (67, 1), (69, 3),
        (67, 1), (65, 1), (64, 1), (62, 1), (60, 1), (62, 1), (64, 1.5), (65, 0.5), (64, 1), (62, 3),
    ]
    total = sum(b for _, b in tune) * beat
    n = secs(total)
    mel = [0.0] * n
    t0 = 0.0
    for note, b in tune:
        d = b * beat
        f = 440 * 2 ** ((note - 69) / 12)
        i0 = secs(t0)
        for i in range(secs(d)):
            t = i / RATE
            vib = 1 + 0.006 * math.sin(2 * math.pi * 5.5 * t) * min(1, t / 0.2)
            s = 0.0
            for h, a in ((1, 1.0), (2, 0.55), (3, 0.42), (4, 0.25), (5, 0.18), (6, 0.1)):
                s += a * math.sin(2 * math.pi * f * h * vib * t)
            e = min(1, t / 0.03) * min(1, (d - t) / 0.06) * (0.85 + 0.15 * math.exp(-t * 4))
            if i0 + i < n:
                mel[i0 + i] += s * e * 0.32
        t0 += d
    mel = lowpass(mel, 3000)
    # The drone: D and A, a soft bagpipe.
    drone = []
    for i in range(n):
        t = i / RATE
        s = 0.0
        for f, a in ((73.42, 0.5), (110.0, 0.35), (146.83, 0.2)):
            for h in range(1, 6):
                s += a * math.sin(2 * math.pi * f * h * t) / h
        drone.append(s * 0.18 * min(1, t / 1.5) * min(1, (total - t) / 1.5 + 0.0001) if t < total else 0)
    drone = lowpass(drone, 900)
    # A lute strumming the bar's chord on the first beat, a tabor on beats one and three.
    lute = [0.0] * n
    chords = [50, 53, 50, 48, 53, 55, 50, 45, 50, 53, 57, 50, 45, 48, 50, 50]
    bar = 3 * beat
    for k in range(int(total / bar)):
        root = chords[k % len(chords)]
        for j, off in enumerate((0, 7, 12)):
            p = pluck(440 * 2 ** ((root + off - 69) / 12), 1.4, 0.995, 0.6)
            i0 = secs(k * bar + j * 0.03)
            for i, v in enumerate(p):
                if i0 + i < n:
                    lute[i0 + i] += v * 0.22
    tab = [0.0] * n
    hit = drum()
    for k in range(int(total / beat)):
        if k % 3 in (0, 2):
            i0 = secs(k * beat)
            g = 0.35 if k % 3 == 0 else 0.2
            for i, v in enumerate(hit):
                if i0 + i < n:
                    tab[i0 + i] += v * g
    return mix(mel, drone, lute, tab)


def main():
    write("swing", swing(), 0.55)
    write("clang", clang(), 0.6)
    write("thud", thud(), 0.8)
    write("bolt", bolt(), 0.6)
    write("block", block(), 0.7)
    write("fall", fall(), 0.6)
    write("pickup", pickup(), 0.7)
    write("horn", horn(), 0.75)
    write("rally", rally(), 0.6)
    write("drum", drum(), 0.8)
    write("bell", bell(), 0.7)
    write("cheer", cheer(), 0.5)
    write("splash", splash(), 0.4)
    write("theme", theme(), 0.6)
    for f in sorted(os.listdir(OUT)):
        print(f, os.path.getsize(os.path.join(OUT, f)) // 1024, "KB")


if __name__ == "__main__":
    main()
