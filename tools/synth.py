#!/usr/bin/env python3
"""Synthetisiert die Klaenge, die es so nirgends gibt: Drones, Tinnitus, Glitches, Johns Spieluhr."""
import os, subprocess, sys
import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 32000
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio")
TMP = "/tmp/ls_synth"
os.makedirs(OUT, exist_ok=True)
os.makedirs(TMP, exist_ok=True)
rng = np.random.default_rng(1998)

def t(d):
    return np.arange(int(SR * d)) / SR

def lp(x, hz, order=4):
    b, a = signal.butter(order, hz / (SR / 2), "low")
    return signal.lfilter(b, a, x, axis=0)

def hp(x, hz, order=2):
    b, a = signal.butter(order, hz / (SR / 2), "high")
    return signal.lfilter(b, a, x, axis=0)

def bp(x, lo, hi, order=2):
    b, a = signal.butter(order, [lo / (SR / 2), hi / (SR / 2)], "band")
    return signal.lfilter(b, a, x, axis=0)

def noise(n):
    return rng.standard_normal(n)

def brown(n):
    x = np.cumsum(noise(n))
    x = hp(x, 12.0)
    return x / np.max(np.abs(x))

def env(n, a, r):
    e = np.ones(n)
    na = int(a * SR); nr = int(r * SR)
    if na > 0: e[:na] = np.linspace(0, 1, na)
    if nr > 0: e[-nr:] *= np.linspace(1, 0, nr)
    return e

def loopify(x, xf=2.0):
    """Macht einen nahtlosen Loop: das Ende wird in den Anfang geblendet."""
    n = int(xf * SR)
    head = x[:n]; tail = x[-n:]
    w = np.linspace(0, 1, n)
    if x.ndim == 2: w = w[:, None]
    out = x[:-n].copy()
    out[:n] = head * w + tail * (1 - w)
    return out

def stereo(l, r):
    return np.stack([l, r], axis=1)

def save(name, x, peak=0.9, q=4):
    x = np.nan_to_num(x)
    m = np.max(np.abs(x))
    if m > 0: x = x / m * peak
    wav = os.path.join(TMP, name + ".wav")
    wavfile.write(wav, SR, (x * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", str(q), os.path.join(OUT, name + ".ogg")], check=True)
    print("synth", name, "%.1fs" % (len(x) / SR))

def saw(f, tt, detune=0.0):
    ph = np.cumsum(np.full(len(tt), f * (1 + detune)) / SR)
    return 2 * (ph % 1.0) - 1

# --- Koerper ----------------------------------------------------------------
def heart():
    tt = t(0.55)
    def thump(at, f, amp):
        x = np.zeros(len(tt))
        i = int(at * SR)
        d = tt[: len(tt) - i]
        x[i:] = np.sin(2 * np.pi * (f * (1 + 0.6 * np.exp(-d * 40))) * d) * np.exp(-d * 22) * amp
        return x
    x = thump(0.0, 48, 1.0) + thump(0.17, 40, 0.7)
    x += lp(noise(len(tt)), 180) * np.exp(-tt * 30) * 0.25
    save("heart", lp(x, 220) * env(len(tt), 0.002, 0.1))

def tinnitus():
    tt = t(10)
    x = np.sin(2 * np.pi * 4186 * tt) + 0.5 * np.sin(2 * np.pi * 6270 * tt + 1) + 0.25 * np.sin(2 * np.pi * 9030 * tt)
    x *= 1 + 0.08 * np.sin(2 * np.pi * 0.7 * tt)
    save("tinnitus", loopify(x, 1.0), 0.5)

def pulse():
    tt = t(1.6)
    x = np.sin(2 * np.pi * 36 * tt) * np.sin(np.pi * tt / 1.6) ** 2
    x += 0.3 * np.sin(2 * np.pi * 72 * tt) * np.sin(np.pi * tt / 1.6) ** 4
    save("pulse", x, 0.85)

# --- Drones -----------------------------------------------------------------
def drone_low():
    d = 34; tt = t(d)
    l = lp(brown(len(tt)), 70) * 2.0 + np.sin(2 * np.pi * 41 * tt) * 0.5 + np.sin(2 * np.pi * 43.3 * tt) * 0.45
    r = lp(brown(len(tt)), 70) * 2.0 + np.sin(2 * np.pi * 41.4 * tt) * 0.5 + np.sin(2 * np.pi * 43.0 * tt + 1) * 0.45
    lfo = 0.7 + 0.3 * np.sin(2 * np.pi * tt / 11.0)
    save("drone_low", loopify(stereo(l * lfo, r * lfo), 3.0), 0.8)

def drone_dread():
    d = 44; tt = t(d)
    notes = [34.65, 36.71, 49.0, 69.3, 73.4, 103.8]   # C#1, D1, G1, C#2, D2, G#2: Sekundreibung + Tritonus
    l = np.zeros(len(tt)); r = np.zeros(len(tt))
    for i, f in enumerate(notes):
        a = 0.5 + 0.5 * np.sin(2 * np.pi * tt / (13 + i * 3.7) + i)
        l += saw(f, tt, 0.0015 * i) * a
        r += saw(f, tt, -0.0019 * i) * (1.2 - a)
    l = lp(l, 420); r = lp(r, 420)
    # gestrichenes Metall: unharmonische Teiltoene, die auftauchen und verschwinden
    for f in [311, 466, 587, 831, 1109, 1480]:
        a = np.clip(np.sin(2 * np.pi * tt / rng.uniform(9, 21) + rng.uniform(0, 6)), 0, 1) ** 3
        s = np.sin(2 * np.pi * f * (1 + 0.002 * np.sin(2 * np.pi * 0.3 * tt)) * tt) * a * 0.12
        l += s * rng.uniform(0.3, 1); r += s * rng.uniform(0.3, 1)
    save("drone_dread", loopify(stereo(l, r), 4.0), 0.8)

def drone_void():
    d = 40; tt = t(d)
    n1 = bp(noise(len(tt)), 300, 900); n2 = bp(noise(len(tt)), 300, 900)
    air = 0.5 + 0.5 * np.sin(2 * np.pi * tt / 17)
    l = n1 * air * 0.6; r = n2 * (1 - air * 0.5) * 0.6
    for f in [1244, 1865, 2489, 3322]:
        a = np.clip(np.sin(2 * np.pi * tt / rng.uniform(7, 16) + rng.uniform(0, 6)), 0, 1) ** 4
        s = np.sin(2 * np.pi * f * tt + 3 * np.sin(2 * np.pi * 0.11 * tt)) * a * 0.1
        l += s * rng.uniform(0.2, 1); r += s * rng.uniform(0.2, 1)
    l += np.sin(2 * np.pi * 55 * tt) * 0.3; r += np.sin(2 * np.pi * 55.5 * tt) * 0.3
    save("drone_void", loopify(stereo(l, r), 4.0), 0.75)

def drone_memory():
    d = 40; tt = t(d)
    wow = 1 + 0.004 * np.sin(2 * np.pi * 0.45 * tt) + 0.0015 * np.sin(2 * np.pi * 5.1 * tt)
    ph = np.cumsum(wow) / SR
    l = np.zeros(len(tt)); r = np.zeros(len(tt))
    for i, f in enumerate([174.6, 220.0, 261.6, 329.6, 87.3]):   # Fmaj7
        a = 0.6 + 0.4 * np.sin(2 * np.pi * tt / (9 + i * 2.3) + i)
        s = (np.sin(2 * np.pi * f * ph) + 0.3 * np.sin(2 * np.pi * 2 * f * ph)) * a
        l += s * (0.5 + 0.1 * i); r += s * (0.9 - 0.1 * i)
    hiss = bp(noise(len(tt)), 2500, 7000) * 0.05
    save("drone_memory", loopify(stereo(lp(l, 1400) + hiss, lp(r, 1400) + hiss), 4.0), 0.75)

def rocket_hum():
    d = 24; tt = t(d)
    x = sum(np.sin(2 * np.pi * 50 * k * tt + k) / k for k in [1, 2, 3, 5, 7])
    l = x + bp(noise(len(tt)), 150, 1200) * 0.6 + np.sin(2 * np.pi * 412 * tt) * 0.05
    r = x + bp(noise(len(tt)), 150, 1200) * 0.6 + np.sin(2 * np.pi * 414 * tt) * 0.05
    save("rocket_hum", loopify(stereo(l, r), 2.0), 0.8)

def lamp_buzz():
    d = 8; tt = t(d)
    x = sum(np.sin(2 * np.pi * 100 * k * tt) / k for k in range(1, 12))
    x = bp(x, 150, 4000) + bp(noise(len(tt)), 3000, 8000) * 0.05
    crack = (rng.random(len(tt)) > 0.9994).astype(float)
    x += lp(crack * 6, 5000)
    save("lamp_buzz", loopify(x, 1.0), 0.6)

def wind():
    d = 36; tt = t(d)
    out = []
    for ch in range(2):
        n = noise(len(tt))
        lfo = 0.5 + 0.5 * np.sin(2 * np.pi * tt / (9 + ch * 2.3) + ch * 2) * np.sin(2 * np.pi * tt / 23 + ch)
        a = bp(n, 180, 700) * (0.5 + lfo * 0.8)
        b = bp(n, 700, 2200) * lfo ** 2 * 0.35
        out.append(a + b)
    save("wind", loopify(stereo(*out), 4.0), 0.7)

def static():
    d = 7; tt = t(d)
    x = bp(noise(len(tt)), 600, 9000) * (0.6 + 0.4 * (rng.random(len(tt)) > 0.5))
    pops = (rng.random(len(tt)) > 0.9985).astype(float) * rng.uniform(1, 5, len(tt))
    x += lp(pops, 6000) * 2
    x *= 0.8 + 0.2 * np.sin(2 * np.pi * 50 * tt)
    save("static", loopify(x, 0.5), 0.7)

# --- Akzente ----------------------------------------------------------------
def riser():
    d = 7; tt = t(d)
    p = tt / d
    f = 80 * 2 ** (p * 4.2)
    ph = np.cumsum(f) / SR
    x = np.sin(2 * np.pi * ph) * 0.4 + np.sin(2 * np.pi * ph * 1.059) * 0.4 + np.sin(2 * np.pi * ph * 1.414) * 0.3
    n = noise(len(tt))
    sw = np.zeros(len(tt))
    seg = len(tt) // 14
    for i in range(14):
        a = i * seg; b = len(tt) if i == 13 else (i + 1) * seg
        hi = 300 + 9000 * ((i + 1) / 14) ** 2
        sw[a:b] = bp(n, 200, hi)[a:b]
    x = (x + sw * 0.5) * p ** 2.2
    x[-int(0.01 * SR):] *= np.linspace(1, 0, int(0.01 * SR))
    save("riser", x, 0.9)

def shepard():
    d = 12; tt = t(d)
    x = np.zeros(len(tt))
    for k in range(7):
        pos = (k + tt / d) % 7 / 7.0
        f = 40 * 2 ** (pos * 7)
        ph = np.cumsum(f) / SR
        x += np.sin(2 * np.pi * ph) * np.sin(np.pi * pos) ** 2
    save("shepard", x, 0.7)

def boom():
    tt = t(3.2)
    f = 28 + 70 * np.exp(-tt * 5)
    x = np.tanh(np.sin(2 * np.pi * np.cumsum(f) / SR) * 3) * np.exp(-tt * 1.5)
    x += lp(noise(len(tt)), 900) * np.exp(-tt * 14) * 1.2
    save("boom", lp(x, 500) * env(len(tt), 0.001, 0.5), 0.95)

def sting():
    tt = t(4.5)
    x = np.zeros(len(tt))
    for f in [110, 116.5, 155.6, 233, 246.9, 466, 493.9, 932]:
        x += saw(f, tt, rng.uniform(-0.004, 0.004)) * np.exp(-tt * rng.uniform(0.8, 1.6))
    x = lp(x, 3200) + bp(noise(len(tt)), 2000, 9000) * np.exp(-tt * 9) * 2.0
    x += np.sin(2 * np.pi * 45 * tt) * np.exp(-tt * 2) * 3
    save("sting", x * env(len(tt), 0.002, 1.0), 0.95)

def hit_dull():
    tt = t(1.2)
    x = np.sin(2 * np.pi * np.cumsum(38 + 90 * np.exp(-tt * 30)) / SR) * np.exp(-tt * 7) * 2
    x += lp(noise(len(tt)), 700) * np.exp(-tt * 35) * 2.5
    x += bp(noise(len(tt)), 900, 3000) * np.exp(-tt * 70) * 0.8
    save("hit_dull", np.tanh(x * 1.5) * env(len(tt), 0.001, 0.3), 0.98)

def glitches():
    for i in range(6):
        d = rng.uniform(0.12, 0.7); tt = t(d)
        f = rng.choice([220, 440, 880, 1760, 55, 3520])
        x = np.sign(np.sin(2 * np.pi * f * tt * (1 + rng.uniform(-0.5, 0.5) * np.floor(tt * 30) % 3)))
        gate = (np.floor(tt * rng.uniform(18, 60)) % 2 == 0).astype(float)
        x = x * gate * 0.6 + noise(len(tt)) * (1 - gate) * rng.uniform(0, 0.6)
        step = int(rng.integers(2, 9))
        x = np.repeat(x[::step], step)[: len(tt)]          # Sample-Rate-Zerfall
        x = np.round(x * 6) / 6                            # Bitcrush
        save("glitch_%d" % (i + 1), x * env(len(x), 0.001, 0.01), 0.7)

def stutter():
    # haengende Schallplatte: derselbe Knacks immer wieder
    d = 2.0; tt = t(d)
    x = np.zeros(len(tt))
    grain = bp(noise(int(0.05 * SR)), 500, 4000) * np.exp(-np.arange(int(0.05 * SR)) / SR * 60)
    for k in range(int(d / 0.125)):
        i = int(k * 0.125 * SR)
        x[i:i + len(grain)] += grain[: len(x) - i]
    save("stutter", x, 0.6)

def typeblip():
    tt = t(0.035)
    x = np.sign(np.sin(2 * np.pi * 1850 * tt)) * np.exp(-tt * 90)
    save("type", lp(x, 6000), 0.5)

def beeps():
    tt = t(0.14)
    save("beep", np.sin(2 * np.pi * 988 * tt) * env(len(tt), 0.004, 0.03), 0.6)
    tt = t(0.5)
    x = np.sin(2 * np.pi * 660 * tt) * (tt < 0.12) + np.sin(2 * np.pi * 440 * tt) * ((tt > 0.18) & (tt < 0.42))
    save("beep_err", lp(x, 5000) * env(len(tt), 0.004, 0.05), 0.6)
    tt = t(0.9)
    x = np.sin(2 * np.pi * 523 * tt) * np.exp(-tt * 4) + np.sin(2 * np.pi * 784 * tt) * np.exp(-tt * 4) * (tt > 0.15)
    save("beep_ok", x, 0.5)

def whoosh_rev():
    tt = t(2.2)
    p = tt / 2.2
    x = bp(noise(len(tt)), 200, 5000) * p ** 3 + np.sin(2 * np.pi * np.cumsum(60 + 500 * p ** 2) / SR) * p ** 3 * 0.5
    x[-int(0.005 * SR):] = 0
    save("whoosh_rev", x, 0.9)

def mirror_tone():
    d = 9; tt = t(d)
    p = tt / d
    x = np.zeros(len(tt))
    for f, dt in [(1318, 0), (1975, 0.3), (2637, 0.7), (1396, 1.5), (2093, 2.2)]:
        ph = 2 * np.pi * f * (1 + 0.012 * p ** 2 * np.sin(2 * np.pi * (3 + 9 * p) * tt)) * tt
        x += np.sin(ph + 2.0 * p * np.sin(2 * np.pi * f * 1.5 * tt)) * np.clip((tt - dt) / 2.0, 0, 1)
    x += bp(noise(len(tt)), 4000, 9000) * p ** 2 * 0.4
    save("mirror_tone", x * env(len(tt), 0.5, 0.02), 0.7)

# --- Johns Spieluhr ---------------------------------------------------------
NOTE = {"A3": 220.0, "C4": 261.63, "D4": 293.66, "E4": 329.63, "F4": 349.23, "G4": 392.0, "A4": 440.0, "B4": 493.88,
        "C5": 523.25, "D5": 587.33, "E5": 659.25, "F5": 698.46, "G5": 783.99, "A5": 880.0, "-": 0.0}
MELODY = [  # 3/4, a-Moll: ein Schlaflied, das nicht zu Ende gesungen wird
    ("E5", 1), ("C5", 1), ("A4", 1), ("E5", 1), ("D5", 1), ("B4", 1), ("C5", 2), ("A4", 1), ("B4", 2), ("-", 1),
    ("E5", 1), ("C5", 1), ("A4", 1), ("F5", 1), ("E5", 1), ("D5", 1), ("E5", 2), ("C5", 1), ("A4", 2), ("-", 1),
    ("A5", 1), ("G5", 1), ("E5", 1), ("F5", 1), ("D5", 1), ("B4", 1), ("C5", 1), ("B4", 1), ("A4", 1), ("A4", 3),
]
BASS = ["A3", "E4", "A3", "E4", "A3", "D4", "A3", "E4", "D4", "A3"]

def pluck(f, d, warble=0.0):
    tt = t(d)
    fr = f * (1 + warble * np.sin(2 * np.pi * rng.uniform(2, 7) * tt + rng.uniform(0, 6)))
    ph = 2 * np.pi * np.cumsum(fr) / SR
    x = np.sin(ph) * np.exp(-tt * 3.5) + 0.35 * np.sin(ph * 2.76) * np.exp(-tt * 9) + 0.15 * np.sin(ph * 5.4) * np.exp(-tt * 18)
    x[: int(0.002 * SR)] *= np.linspace(0, 1, int(0.002 * SR))
    return x

def musicbox(name, beat, warble, drop, pitch=1.0, tail=3.0):
    total = sum(n for _, n in MELODY) * beat + tail
    x = np.zeros(int(total * SR))
    pos = 0.0
    for bi, (n, beats) in enumerate(MELODY):
        f = NOTE[n] * pitch
        if f > 0 and rng.random() >= drop:
            jit = rng.uniform(-0.012, 0.012) + (rng.uniform(0, 0.09) if warble > 0 else 0)
            p = pluck(f, 2.4, warble)
            i = int(max(0, pos + jit) * SR)
            x[i:i + len(p)] += p[: len(x) - i] * rng.uniform(0.75, 1.0)
        pos += beats * beat
    pos = 0.0
    k = 0
    while pos < total - tail:
        f = NOTE[BASS[k % len(BASS)]] * pitch * 0.5
        if rng.random() >= drop * 0.6:
            p = pluck(f, 2.6, warble) * 0.5
            i = int(pos * SR)
            x[i:i + len(p)] += p[: len(x) - i]
        pos += 3 * beat
        k += 1
    x = hp(x, 180) + bp(noise(len(x)), 1500, 6000) * 0.004     # Mechanikrauschen
    save(name, x * env(len(x), 0.0, 1.0), 0.7)

if __name__ == "__main__":
    only = sys.argv[1:]
    jobs = {
        "heart": heart, "tinnitus": tinnitus, "pulse": pulse, "drone_low": drone_low, "drone_dread": drone_dread,
        "drone_void": drone_void, "drone_memory": drone_memory, "rocket_hum": rocket_hum, "lamp_buzz": lamp_buzz,
        "wind": wind, "static": static, "riser": riser, "shepard": shepard, "boom": boom, "sting": sting,
        "hit_dull": hit_dull, "glitches": glitches, "stutter": stutter, "type": typeblip, "beeps": beeps,
        "whoosh_rev": whoosh_rev, "mirror_tone": mirror_tone,
        "musicbox": lambda: musicbox("musicbox", 0.42, 0.0, 0.0),
        "musicbox_broken": lambda: musicbox("musicbox_broken", 0.56, 0.012, 0.22, 0.84),
        "musicbox_slow": lambda: musicbox("musicbox_slow", 0.7, 0.004, 0.0, 0.5, 5.0),
    }
    for k, fn in jobs.items():
        if not only or k in only:
            fn()
