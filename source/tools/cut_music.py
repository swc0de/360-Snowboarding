#!/usr/bin/env python3
"""Cuts each downloaded piece of music into a loop for the game.

Usage: tools/cut_music.py <folder of downloads> [name...]
Needs numpy, scipy and ffmpeg. Where each piece comes from is in art/CREDITS.md.

The loop is a whole number of bars. Its ends are the two places, that far apart,
where the music around them is most alike, and the last moments are blended into
the run-up to the start, so it repeats without a bump. Anything before the loop
start plays once, as an introduction. Prints the start for src/audio/music.gd.
"""
import os, subprocess, sys
import numpy as np
from scipy.signal import fftconvolve

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "art", "music")
LOUD = 0.19           # Level of every piece, so none jumps out.
PIECES = {            # name: file, beats a minute, last second worth using
    "hut": ("funked-up.mp3", 87.0, 999),
    "emberwood": ("space-bass.ogg", 130.0, 999),
    "lanternfall": ("km_Enter_the_Party.mp3", 120.0, 176),
    "glassthroat": ("black-diamond.mp3", 143.0, 999),
    "kilowatt": ("km_Club_Diver.mp3", 140.0, 138),
    "whiteroom": ("hyper-ultra-racing.wav", 0, 999),
    "blackvent": ("km_In_a_Heartbeat.mp3", 130.0, 999),
    "deadlode": ("km_Southern_Gothic.mp3", 126.0, 999),
    "wreckwater": ("Kim_Lightyear_Aurora.mp3", 160.0, 999),
    "scrapyard": ("km_Got_Funk.mp3", 98.0, 190),
}

WHOLE = ["glassthroat"]
STINGS = {"win": ("km_Got_Funk.mp3", 5.0), "place": ("km_Aces_High.mp3", 3.1)}     # the last seconds of each


def read(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "2", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).copy()


def shape(x):
    """What the music sounds like every 10 ms: loudness in 24 bands."""
    hop, n = RATE // 100, 2048
    m = x.mean(1)
    fr = np.lib.stride_tricks.sliding_window_view(np.pad(m, (n // 2, n)), n)[::hop]
    mag = np.abs(np.fft.rfft(fr * np.hanning(n), axis=1))
    edge = np.unique(np.geomspace(2, n // 2, 25).astype(int))
    return np.log1p(20 * np.stack([mag[:, a:b].mean(1) for a, b in zip(edge[:-1], edge[1:])], 1))


def whole(x, bpm):
    """For a piece written to repeat: the ending rings on over the first bar."""
    bar = int(round(240 / bpm * RATE))
    end = int(round(len(x) / bar)) * bar if len(x) % bar > bar // 2 else len(x) // bar * bar
    x = np.pad(x, ((0, max(0, end + bar - len(x))), (0, 0)))[:end + bar]
    x[end:end + bar] += x[:bar]
    return x, bar, end + bar


def cut(name, folder):
    path, bpm, last = PIECES.get(name) or (STINGS[name][0], 0, 999)
    x = read(os.path.join(folder, path))
    live = np.where(np.abs(x).max(1) > 0.01)[0]
    if name in STINGS:
        x = x[live[-1] - int(STINGS[name][1] * RATE):live[-1]]
        x[:RATE // 25] *= np.linspace(0, 1, RATE // 25)[:, None]
        x[-RATE:] *= np.linspace(1, 0, RATE)[:, None]
        return finish(name, x, 0, len(x), 1.0)
    x = x[live[0]:min(live[-1] + 1, int(last * RATE))]
    if name in WHOLE:
        x, a, b = whole(x, bpm)
        return finish(name, x, a, b, 1.0)
    f = shape(x)
    f = f - f.mean(0)
    n = len(f)
    view = 300                                          # compare three seconds
    best = (-1, 0, 0)
    norm = np.sqrt(np.convolve((f ** 2).sum(1), np.ones(view), "valid")) + 1e-6
    for lag in range(int(n * 0.45), n - view):
        if bpm:                                         # whole bars only
            bars = lag / 100 * bpm / 240
            if abs(bars - round(bars)) * 240 / bpm > 0.03:
                continue
        dot = np.convolve((f[:-lag] * f[lag:]).sum(1), np.ones(view), "valid")
        like = dot / (norm[:len(dot)] * norm[lag:lag + len(dot)])
        like = like[:max(1, int(n * 0.45))]
        k = int(like.argmax())
        score = like[k] + 0.10 * lag / n                # a longer loop is better if as good
        if score > best[0]:
            best = (score, k, lag, like[k])
    _, k, lag, like = best
    mid = (k + view // 2) * RATE // 100
    a, b = mid, mid + lag * RATE // 100
    # Line the two up to the sample.
    w, r = RATE // 2, RATE // 40
    one = x[a:a + w].mean(1)
    two = x[b - r:b + w + r].mean(1)
    if len(two) > w:
        b += int(fftconvolve(two, one[::-1], "valid").argmax()) - r
    # Start on a quiet moment just before a hit.
    e = np.convolve((x[:, 0] ** 2 + x[:, 1] ** 2), np.ones(200) / 200, "same")
    lo = max(a - RATE // 4, RATE // 20)
    step = lo + int(e[lo:a + RATE // 4].argmin()) - a
    a, b = a + step, min(b + step, len(x))
    fade = min(RATE // 20, a)
    t = np.linspace(0, np.pi / 2, fade)[:, None]
    x[b - fade:b] = x[b - fade:b] * np.cos(t) + x[a - fade:a] * np.sin(t)
    return finish(name, x[:b], a, b, like)


def finish(name, x, a, b, like):
    x *= LOUD / np.sqrt((x ** 2).mean())
    top = np.abs(x)
    x = np.where(top > 0.7, np.sign(x) * (0.7 + 0.28 * np.tanh((top - 0.7) / 0.28)), x)
    x[:200] *= np.linspace(0, 1, 200)[:, None]
    os.makedirs(OUT, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-", "-map_metadata", "-1",
        "-c:a", "libvorbis", "-q:a", "3.5", os.path.join(OUT, name + ".ogg")], input=x.astype(np.float32).tobytes(), check=True)
    return "%-12s start %.4f  end %.2f s  alike %.3f  peak %.2f" % (name, a / RATE, b / RATE, like, np.abs(x).max())


if __name__ == "__main__":
    for name in sys.argv[2:] or [*PIECES, *STINGS]:
        print(cut(name, sys.argv[1]), flush=True)
