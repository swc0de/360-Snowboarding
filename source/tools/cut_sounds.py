#!/usr/bin/env python3
"""Cuts the game's sound effects out of downloaded recordings.

Usage: tools/cut_sounds.py <folder of downloads, named by Freesound number>
Needs numpy, scipy and ffmpeg. Who recorded what is in art/CREDITS.md.
"""
import os, subprocess, sys
import numpy as np
from scipy.signal import butter, sosfiltfilt

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "art", "sound")
SRC = sys.argv[1]
_read = {}


def rec(n):
    if n not in _read:
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(SRC, "%d.ogg" % n), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
        _read[n] = np.frombuffer(raw, np.float32).astype(np.float64)
    return _read[n]


def band(x, low=0, high=0):
    if low:
        x = sosfiltfilt(butter(2, low, "high", fs=RATE, output="sos"), x)
    if high:
        x = sosfiltfilt(butter(2, high, "low", fs=RATE, output="sos"), x)
    return x


def part(n, start, end, low=40, high=0, fade_in=0.004, fade_out=0.08, pitch=1.0):
    x = band(rec(n)[int(start * RATE):int(end * RATE)].copy(), low, high)
    if pitch != 1.0:
        x = np.interp(np.arange(0, len(x) - 1, pitch), np.arange(len(x)), x)
    a, b = int(fade_in * RATE), min(int(fade_out * RATE), len(x))
    x[:a] *= np.linspace(0, 1, a)
    x[-b:] *= np.linspace(1, 0, b) ** 1.5
    return x


def loudest(x, w=0.06):
    k = int(w * RATE)
    return np.sqrt(np.convolve(x ** 2, np.ones(k) / k, "same").max()) + 1e-9


def mix(*layers):
    """Each layer is (sound, level, seconds late)."""
    out = np.zeros(max(len(x) + int(d * RATE) for x, _, d in layers))
    for x, g, d in layers:
        i = int(d * RATE)
        out[i:i + len(x)] += x * g / loudest(x)
    return out


def even(x, much=0.7):
    """Takes the swells out of a recording, so the game can put its own in."""
    k = int(0.35 * RATE)
    e = np.sqrt(np.convolve(np.pad(x ** 2, k, "reflect"), np.hanning(k) / np.hanning(k).sum(), "same")[k:-k]) + 1e-6
    return x * (np.median(e) / e) ** much


def loop(x, fold=0.6):
    k = int(fold * RATE)
    t = np.linspace(0, np.pi / 2, k)
    y = x[:-k].copy()
    y[:k] = x[:k] * np.sin(t) + x[-k:] * np.cos(t)
    return y


def patch(n, spots, fold=0.12):
    """One long scrape made of several short ones."""
    k, out = int(fold * RATE), None
    t = np.linspace(0, np.pi / 2, k)
    for a, b in spots:
        x = rec(n)[int(a * RATE):int(b * RATE)].copy()
        x /= np.sqrt((x ** 2).mean()) + 1e-9
        if out is None:
            out = x
        else:
            out[-k:] = out[-k:] * np.cos(t) + x[:k] * np.sin(t)
            out = np.concatenate([out, x[k:]])
    return out


def save(name, x, level, whole=False):
    x = x * level / (np.sqrt((x ** 2).mean()) if whole else loudest(x))
    top = np.abs(x)
    x = np.where(top > 0.7, np.sign(x) * (0.7 + 0.25 * np.tanh((top - 0.7) / 0.25)), x)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-map_metadata", "-1",
        "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, name + ".ogg")], input=x.astype(np.float32).tobytes(), check=True)
    print("%-10s %5.2f s  peak %.2f" % (name, len(x) / RATE, np.abs(x).max()))


def scrapes(n, count, low=300):
    """The loudest separate stretches of a recording with gaps in it."""
    x = band(rec(n), low)
    k = RATE // 20
    e = np.sqrt((x[:len(x) // k * k].reshape(-1, k) ** 2).mean(1))
    wide = np.convolve(e, np.ones(8) / 8, "valid")          # 0.4 s
    least = np.array([e[i:i + 8].min() for i in range(len(wide))])
    score = np.minimum(wide, least * 2.5)
    spots = []
    for i in np.argsort(-score):
        if all(abs(i - j) > 12 for j in spots):
            spots.append(int(i))
        if len(spots) == count:
            break
    return [(i * 0.05, i * 0.05 + 0.4) for i in sorted(spots)]


os.makedirs(OUT, exist_ok=True)

# Riding: a real board on real snow.
save("glide", loop(even(band(rec(612665), 60, 7000))), 0.17, True)
save("carve", loop(even(band(rec(667729)[int(144.3 * RATE):int(149.6 * RATE)], 80, 9000), 0.8), 0.5), 0.19, True)
save("powder", loop(even(band(rec(612662), 90, 2600))), 0.17, True)
save("ice", loop(even(band(patch(570990, scrapes(570990, 18)), 250, 8000), 0.9), 0.3), 0.17, True)
save("wind", loop(even(band(rec(454092)[2 * RATE:26 * RATE], 60, 3500), 0.5), 2.0), 0.17, True)
save("fire", loop(even(band(rec(532191)[12 * RATE:52 * RATE], 70), 0.3), 1.5), 0.08, True)

# On and off the snow.
hits = [(167080, 0.0, 0.5), (167081, 0.0, 0.6), (167076, 0.0, 0.7)]
falls = [(4.95, 5.7), (10.45, 11.2), (16.4, 17.2), (23.2, 24.0)]
for i, (n, a, b) in enumerate(hits):
    thump = part(675895, *falls[i], high=900, fade_out=0.3)
    save("land_%d" % (i + 1), mix((thump, 1.0, 0), (part(n, a, b, high=7000, fade_out=0.25), 0.6, 0)), 0.30)
for i, (a, b) in enumerate(falls):
    n, c, d = hits[i % 3]
    save("crash_%d" % (i + 1), mix((part(675895, a, b, fade_out=0.3), 1.0, 0), (part(457741, 0.38, 0.9, high=500, fade_out=0.3), 0.5, 0.01),
        (part(n, c, d, high=6000, fade_out=0.3), 0.5, 0.22)), 0.34)
for i, (a, b) in enumerate([(0.42, 0.85), (3.9, 4.4)]):
    save("jump_%d" % (i + 1), part(592379, a, b, 120, 7000, 0.03, 0.3), 0.22)

# Bodies and cloth.
cloth = scrapes(171592, 5, 150)
for i, (a, b) in enumerate(cloth[:3]):
    save("grab_%d" % (i + 1), part(171592, a, b, 100, 7000, 0.02, 0.2), 0.22)
save("bump", mix((part(457741, 0.38, 0.8, high=900, fade_out=0.25), 1.0, 0), (part(171592, *cloth[3], 150, 6000, 0.01, 0.2), 0.5, 0)), 0.32)

# People and the course.
save("cheer_1", part(182571, 0.45, 2.9, 120, 6500, 0.08, 1.2), 0.20)
save("cheer_2", part(400590, 0.7, 3.1, 120, 6500, 0.10, 1.2), 0.20)
save("cheer_3", part(264377, 9.6, 12.0, 120, 6500, 0.15, 1.3), 0.20)
save("count", part(275679, 0.03, 0.3, 120, 4000, 0.001, 0.1, 0.55), 0.26)
gate = part(126041, 0.55, 1.0, 80, 7000, 0.002, 0.2, 0.85)
save("go", mix((gate, 1.0, 0), (part(182571, 0.4, 2.8, 120, 6500, 0.1, 1.2), 0.6, 0.12)), 0.28)
save("flag", part(451958, *scrapes(451958, 1, 200)[0], 80, 6000, 0.03, 0.2), 0.22)
whoosh = part(683101, 0.08, 0.36, 100, 5000, 0.04, 0.12)
save("gate", mix((whoosh, 1.0, 0), (part(451958, *scrapes(451958, 2, 200)[1], 80, 6000, 0.03, 0.2), 0.5, 0.05)), 0.24)
knock = part(742356, 0.03, 0.2, 60, 3000, 0.001, 0.08)
save("miss", mix((part(742356, 0.03, 0.2, 60, 2000, 0.001, 0.08, 0.7), 1.0, 0), (part(742356, 0.03, 0.2, 60, 2000, 0.001, 0.08, 0.6), 0.8, 0.17)), 0.26)

# The hut and its papers.
save("flick_1", part(397548, 0.0, 0.42, 120, 7000, 0.01, 0.15), 0.18)
save("flick_2", part(457767, 0.0, 0.32, 120, 7000, 0.01, 0.12), 0.18)
save("take", knock, 0.26)
save("back", part(421585, 0.0, 0.15, 60, 2500, 0.002, 0.06, 0.8), 0.22)
save("door", part(850566, 0.0, 2.6, 60, 8000, 0.01, 0.6), 0.26)
