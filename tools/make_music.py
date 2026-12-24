#!/usr/bin/env python3
"""Writes the soundtrack: every note, drum and echo is made here from sums of sines
and noise. Usage: tools/make_music.py [name ...]   (needs numpy, and ffmpeg for Ogg)

Each piece is mixed on to a ring the length of the loop, echoes included, so the
end runs into the beginning without a seam. Results go to art/music.
"""
import os, subprocess, sys
import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "music")
SCALES = {"minor": [0, 2, 3, 5, 7, 8, 10], "dorian": [0, 2, 3, 5, 7, 9, 10], "phrygian": [0, 1, 3, 5, 7, 8, 10], "mixo": [0, 2, 4, 5, 7, 9, 10]}


def hz(note):
    return 440.0 * 2.0 ** ((note - 69) / 12.0)


def ramp(n):
    return np.arange(n) / SR


def fade(x, a=0.002, r=0.01):
    n = len(x)
    i, o = min(int(a * SR) + 1, n), min(int(r * SR) + 1, n)
    x[:i] *= np.linspace(0, 1, i)
    x[-o:] *= np.linspace(1, 0, o)
    return x


def band(x, low, high):
    """Zero-phase band filter with soft skirts."""
    f = np.fft.rfftfreq(len(x), 1 / SR) + 1e-3
    return np.fft.irfft(np.fft.rfft(x) / np.sqrt(1 + (low / f) ** 6) / np.sqrt(1 + (f / high) ** 6), len(x))


# --- Instruments ------------------------------------------------------------

def tone(f, dur, cut=(3000, 400, 8.0), res=1.0, odd=False, detune=0.0, a=0.003, r=0.03, glide=0.0):
    """Saw or square through a resonant low-pass that closes from cut[0] to cut[1] at
    rate cut[2]. Built harmonic by harmonic, so it never aliases."""
    t = ramp(int((dur + r) * SR))
    c = cut[1] + (cut[0] - cut[1]) * np.exp(-cut[2] * t)
    out = np.zeros(len(t))
    for d in ([-detune, detune] if detune else [0.0]):
        base = f * 2 ** (d / 1200.0)
        bend = base * (1 + glide * np.exp(-t * 30)) if glide else np.full(len(t), base)
        ph = 2 * np.pi * np.cumsum(bend) / SR + (1.7 if d > 0 else 0.0)
        for k in range(1, 48, 2 if odd else 1):
            if base * k > min(cut[0] * 3.5 + 400, 14000):
                break
            q = base * k / c
            amp = 1 / np.sqrt((1 - q * q) ** 2 + (q / res) ** 2 + 0.02)
            out += np.sin(ph * k) / k * np.minimum(amp, 3.0)
    return fade(out * 0.45, a, r)


def fm(f, dur, ratio=2.0, depth=3.0, fall=6.0, a=0.003, r=0.08, vib=0.0):
    t = ramp(int((dur + r) * SR))
    w = 2 * np.pi * f * t + vib * np.sin(2 * np.pi * 5.4 * t) * np.clip(t * 4 - 0.8, 0, 1)
    return fade(np.sin(w + depth * np.exp(-fall * t) * np.sin(w * ratio)) * np.exp(-1.2 * t), a, r)


def noise(n, seed):
    return np.random.default_rng(seed).uniform(-1, 1, n)


def drum(kind):
    if kind == "K":
        t = ramp(int(0.30 * SR))
        x = np.sin(2 * np.pi * (46 * t + 150 / 34 * (1 - np.exp(-34 * t)))) * np.exp(-9 * t)
        return fade(np.tanh(1.9 * x + 0.5 * band(noise(len(t), 1), 1500, 7000) * np.exp(-190 * t)), 0.0005, 0.03)
    if kind in "SG":
        t = ramp(int(0.26 * SR))
        body = (np.sin(2 * np.pi * (186 * t + 1.1 * (1 - np.exp(-60 * t)))) + 0.6 * np.sin(2 * np.pi * 331 * t)) * np.exp(-24 * t)
        wires = band(noise(len(t), 2), 1300, 9000) * np.exp(-15 * t)
        x = np.tanh(1.5 * body + 1.9 * wires)
        return fade(x if kind == "S" else band(x * np.exp(-22 * t), 250, 5000), 0.0005, 0.04)
    if kind in "HO":
        t = ramp(int((0.07 if kind == "H" else 0.32) * SR))
        metal = sum(np.sign(np.sin(2 * np.pi * q * t)) for q in (3170, 4330, 5410, 6270, 7230)) / 5
        return fade(band(noise(len(t), 3) + metal, 6500, 14000) * np.exp(-(55 if kind == "H" else 11) * t), 0.0005, 0.01)
    if kind == "R":
        t = ramp(int(0.5 * SR))
        ping = sum(np.sin(2 * np.pi * q * t) for q in (2790, 3650, 5120, 6710)) / 4
        return fade((band(noise(len(t), 4), 5000, 13000) * 0.6 + ping) * np.exp(-9 * t), 0.0005, 0.05)
    if kind == "C":
        t = ramp(int(1.9 * SR))
        return fade(band(noise(len(t), 5), 2600, 13000) * np.exp(-2.6 * t), 0.001, 0.2)
    if kind == "T":
        t = ramp(int(0.34 * SR))
        return fade(np.tanh(1.6 * np.sin(2 * np.pi * (96 * t + 2.2 * (1 - np.exp(-22 * t)))) * np.exp(-9 * t)), 0.0005, 0.03)
    if kind == "P":  # wooden knock
        t = ramp(int(0.09 * SR))
        return fade((np.sin(2 * np.pi * 820 * t) + 0.6 * np.sin(2 * np.pi * 1310 * t)) * np.exp(-55 * t), 0.0005, 0.01)
    raise KeyError(kind)


LEVEL = {"K": 1.0, "S": 0.80, "G": 0.42, "H": 0.26, "O": 0.26, "R": 0.22, "C": 0.36, "T": 0.70, "P": 0.36}
PAN = {"H": 0.25, "O": 0.25, "R": -0.3, "C": -0.2, "T": 0.2, "P": -0.4}


class Song:
    def __init__(self, bpm, bars, root, scale, swing=0.0):
        self.step = 60.0 / bpm / 4
        self.bars, self.root, self.scale, self.swing = bars, root, SCALES[scale], swing
        self.n = int(round(bars * 16 * self.step * SR))
        self.bus, self.made, self.kicks = {}, {}, []

    def note(self, degree, octave=0):
        return self.root + 12 * octave + self.scale[degree % 7] + 12 * (degree // 7)

    def at(self, step):
        late = self.swing * self.step if int(step) % 2 else 0.0
        return int((step * self.step + late) * SR)

    def put(self, bus, x, step, gain=1.0, pan=0.0):
        b = self.bus.setdefault(bus, np.zeros((2, self.n)))
        at = self.at(step) % self.n
        while len(x):          # round the ring as often as it takes
            m = min(len(x), self.n - at)
            b[0, at:at + m] += x[:m] * gain * min(1.0, 1 - pan)
            b[1, at:at + m] += x[:m] * gain * min(1.0, 1 + pan)
            x, at = x[m:], 0

    def cached(self, key, make):
        if key not in self.made:
            self.made[key] = make()
        return self.made[key]

    def drums(self, start, bars, parts, every=0, fill=None, crash=False):
        """parts: voice -> steps, a digit for each hit's strength. `fill` replaces the
        last bar of every `every` bars."""
        for bar in range(bars):
            use = fill if fill and every and bar % every == every - 1 else parts
            for voice, line in use.items():
                bit = line[(bar * 16) % len(line):][:16]
                for i, c in enumerate(bit):
                    if c == ".":
                        continue
                    s = (start + bar) * 16 + i
                    self.put("drums", self.cached(voice, lambda: drum(voice)), s, LEVEL[voice] * int(c) / 9, PAN.get(voice, 0.0))
                    if voice == "K":
                        self.kicks.append(self.at(s))
        if crash:
            self.put("drums", self.cached("C", lambda: drum("C")), start * 16, LEVEL["C"], PAN["C"])

    def line(self, bus, start, bars, notes, make, chords=(0,), octave=0, gain=1.0, pan=0.0, span=1, follow=True):
        """notes: (step, degree, length) repeating every `span` bars; chords: one degree a bar."""
        for bar in range(0, bars, span):
            for s, d, long in notes:
                if s >= (bars - bar) * 16:
                    continue
                shift = chords[(bar + int(s) // 16) % len(chords)] if follow else 0
                m = self.note(d + shift, octave)
                x = self.cached((bus, make.__name__, m, long), lambda: make(hz(m), long * self.step))
                self.put(bus, x, (start + bar) * 16 + s, gain, pan)

    def chord(self, bus, start, bars, hits, make, chords, voicing=(0, 2, 4), octave=1, gain=1.0):
        for i, v in enumerate(voicing):
            self.line(bus, start, bars, [(s, v, long) for s, long in hits], make, chords, octave, gain / len(voicing) ** 0.7, (i - len(voicing) / 2 + 0.5) * 0.35)

    def echo(self, bus, steps, back=0.45, times=5, wet=0.5, tone_at=3200):
        b = self.bus[bus]
        dry, d = b.copy(), int(steps * self.step * SR)
        for ch in range(2):
            x = dry[ch]
            for i in range(1, times + 1):
                x = band(np.roll(x, d), 180, tone_at) * back if i > 1 else band(np.roll(x, d), 180, tone_at)
                b[(ch + i) % 2] += x * wet

    def room(self, bus, seconds=1.4, wet=0.25):
        b = self.bus[bus]
        m = int(seconds * SR)
        for ch in range(2):
            tail = np.zeros(self.n)
            tail[:m] = band(noise(m, 40 + ch) * np.exp(-5.5 * np.arange(m) / m), 250, 6000)
            tail /= np.sqrt((tail ** 2).sum())
            b[ch] += wet * np.fft.irfft(np.fft.rfft(b[ch]) * np.fft.rfft(tail), self.n)

    def duck(self, bus, depth):
        """Everything else makes way for the kick drum."""
        t = ramp(int(0.20 * SR))
        dip = 1 - depth * np.exp(-14 * t) * np.minimum(t * 300, 1)
        g = np.ones(self.n)
        for k in self.kicks:
            i = (k + np.arange(len(dip))) % self.n
            g[i] = np.minimum(g[i], dip)
        self.bus[bus] *= g

    def mix(self, levels):
        d = self.bus["drums"]
        # Drums as an old sampler would hold them: 12 bits and a squeeze.
        self.bus["drums"] = np.round(np.tanh(d * 1.15) * 700) / 700
        out = sum(self.bus[k] * v for k, v in levels.items())
        out = np.stack([band(c, 32, 13500) for c in out])
        out += 0.40 * np.stack([band(c, 900, 9000) for c in out])      # presence
        out *= 0.20 / np.sqrt((out ** 2).mean())
        out = np.tanh(out * 1.12)
        return out * min(1.0, 0.94 / np.abs(out).max())


# --- Voices, one setting of the instruments each ----------------------------

def reese(f, d): return np.tanh(1.5 * tone(f, d, (700, 420, 3), 0.9, detune=14, r=0.02)) * 0.8
def rubber(f, d): return np.tanh(1.8 * tone(f, d, (1500, 160, 13), 1.6, glide=0.25, r=0.02)) * 0.8
def acid(f, d): return np.tanh(1.7 * tone(f, d, (2600, 260, 16), 3.0, r=0.015)) * 0.6
def upright(f, d): return tone(f, d, (520, 170, 7), 0.8, r=0.05) + 0.35 * fm(f, d, 1.0, 1.2, 9, r=0.05)
def stab(f, d): return tone(f, d, (4200, 500, 13), 1.3, detune=9, r=0.05)
def organ(f, d): return tone(f, d, (2100, 1500, 4), 0.8, odd=True, r=0.03) * 0.8
def grit(f, d): return band(np.tanh(5 * (tone(f, d, (2600, 1300, 5), 0.9, detune=6) + 0.8 * tone(f * 1.4983, d, (2600, 1300, 5), 0.9))), 110, 4200) * 0.42
def pad(f, d): return tone(f, d, (650, 1300, 0.8), 0.7, detune=11, a=0.35, r=0.45) * 0.7
def bell(f, d): return fm(f, d + 0.35, 3.51, 2.0, 5.0, r=0.3)
def keys(f, d): return fm(f, d + 0.15, 1.0, 1.7, 5.0, r=0.2) + 0.25 * fm(f * 2, d + 0.15, 7.0, 0.8, 14.0, r=0.2)
def lead(f, d): return tone(f, d, (3400, 1700, 5), 1.2, odd=True, detune=7, glide=-0.06, r=0.05) * 0.75
def whistle(f, d): return fm(f, d, 1.0, 0.45, 1.0, a=0.02, r=0.10, vib=0.35)
def pluck(f, d): return tone(f, d, (5200, 700, 22), 1.6, r=0.04)


# --- The pieces -------------------------------------------------------------

def hut():
    """In the hut: slow, warm, brushed beat and electric piano."""
    s = Song(88, 32, 45, "dorian", 0.22)
    ch = (0, 0, 3, 3, 5, 5, 4, 4)
    beat = {"K": "9.....6.9.......9......79.6.....", "S": "....8.......8...", "G": "......3..3.....3", "H": "6.4.6.4.6.4.6.43"}
    s.drums(0, 8, {"K": beat["K"], "H": beat["H"], "P": "....7.......7..5"})
    s.drums(8, 16, beat, 8, {"K": "9.....6.9.6.....", "S": "....8..5.6..8.68", "H": "6.4.6.4.6.4.6.4."})
    s.drums(24, 8, {"K": "9.....6.9.......", "H": "6.4.6.4.6.4.6.43", "P": "....7.......7..5"})
    s.line("bass", 0, 32, [(0, 0, 3), (6, 0, 1.5), (8, 4, 3), (14, 2, 1.5)], upright, ch)
    s.chord("keys", 0, 32, [(0, 5), (7, 2), (10, 4)], keys, ch, (0, 2, 4, 6), 1, 0.9)
    s.chord("pad", 8, 16, [(0, 16)], pad, ch, (0, 4, 9), 1, 0.7)
    tune = [(0, 4, 3), (4, 5, 1.5), (6, 4, 3), (11, 2, 3), (16, 1, 4), (22, 2, 1.5), (24, 0, 6), (34, 2, 1.5), (36, 4, 3), (40, 6, 3), (44, 5, 3), (48, 4, 9)]
    s.line("top", 8, 16, tune, whistle, octave=2, gain=0.55, span=4, follow=False)
    s.line("top", 24, 8, [(2, 7, 2), (10, 4, 2), (18, 6, 2), (27, 2, 2)], bell, octave=2, gain=0.35, span=2, follow=False)
    s.echo("top", 3, 0.5, 5, 0.40); s.echo("keys", 6, 0.3, 2, 0.18); s.room("top", 1.8, 0.3); s.room("keys", 1.4, 0.25); s.room("drums", 0.5, 0.10)
    return s.mix({"drums": 0.62, "bass": 0.62, "keys": 0.55, "pad": 0.30, "top": 0.60})


def ember():
    """Emberwood: big beat. Fuzz riff, rubber bass, a horn-like answer."""
    s = Song(134, 40, 40, "minor", 0.08)
    ch = (0, 0, 0, 5, 0, 0, 3, 4)
    beat = {"K": "9..6..9...6.....9..6..9..56.....", "S": "....9.......9...", "G": ".......4.4.....3", "H": "7.5.7.5.7.5.7.5.", "O": "..............5."}
    roll = {"K": "9..6..9.........", "S": "....9..6.6.69.89", "H": "7.5.7.5.........", "T": "..........7.6..."}
    s.drums(0, 8, beat, 8, roll, True)
    s.drums(8, 8, beat, 4, roll, True)
    s.drums(16, 8, {"K": "9.......9.......", "H": "7.5.7.5.7.5.7.5.", "P": "..7..7....7..7.."}, 8, {"S": "5.5.6.6.7.7.7888", "K": "9...9...9.9.9999"})
    s.drums(24, 16, dict(beat, R="6...6...6...6..."), 8, roll, True)
    riff = [(0, 0, 1.5), (3, 0, 1), (6, 2, 1.5), (8, 0, 1), (10, 3, 1.5), (13, 2, 1), (16, 0, 1.5), (19, 0, 1), (22, 4, 1.5), (24, 3, 1), (26, 2, 1.5), (29, 6, 1.5)]
    s.line("bass", 0, 16, riff, rubber, ch, 0, span=2); s.line("bass", 24, 16, riff, rubber, ch, 0, span=2)
    s.line("bass", 16, 8, [(i, 0, 1.2) for i in range(0, 16, 2)], rubber, (0, 5, 3, 4), 0, 0.8)
    s.line("grit", 8, 8, riff, grit, ch, 1, 0.8, span=2); s.line("grit", 24, 16, riff, grit, ch, 1, 0.8, span=2)
    s.chord("stab", 0, 16, [(4, 1.2), (7, 1), (12, 1.2)], stab, ch, (0, 2, 4, 6), 2, 0.6)
    s.chord("pad", 16, 8, [(0, 16)], pad, (0, 5, 3, 4), (0, 2, 4), 2, 0.8)
    call = [(0, 7, 3), (4, 9, 1.5), (6, 7, 1.5), (10, 6, 1.5), (12, 4, 4), (32, 7, 3), (36, 9, 1.5), (38, 11, 3), (42, 10, 1.5), (44, 9, 6)]
    s.line("lead", 16, 8, call, lead, octave=1, gain=0.7, span=4, follow=False); s.line("lead", 32, 8, call, lead, octave=1, gain=0.8, span=4, follow=False)
    s.echo("lead", 3, 0.5, 5, 0.4); s.echo("stab", 3, 0.45, 4, 0.35); s.room("lead", 1.2, 0.2); s.room("drums", 0.45, 0.12); s.duck("pad", 0.6); s.duck("grit", 0.25)
    return s.mix({"drums": 0.80, "bass": 0.60, "grit": 0.42, "stab": 0.42, "pad": 0.32, "lead": 0.42})


def lantern():
    """Lanternfall: rolling funk breaks, organ off the beat, bells in the square."""
    s = Song(122, 40, 43, "dorian", 0.18)
    ch = (0, 0, 3, 3, 0, 0, 5, 4)
    beat = {"K": "9..7..4..79.....9.7...4...9..5..", "S": "....9..3.3..9..3", "H": "7576757675767576", "O": "......4........."}
    fill = {"K": "9..7....9.......", "S": "....9..6.76.9797", "H": "75767576........"}
    s.drums(0, 16, beat, 8, fill, True)
    s.drums(16, 8, {"K": "9..7..4..79.....", "H": "7.7.7.7.7.7.7.7.", "P": "7..7..7...7.7..."}, 8, fill)
    s.drums(24, 16, dict(beat, R="7.5.7.5.7.5.7.5."), 4, fill, True)
    walk = [(0, 0, 1.5), (3, 7, 1), (4, 6, 1), (6, 4, 1.5), (9, 0, 1), (10, 2, 1.5), (12, 3, 1), (13, 4, 1), (14, 6, 1.5)]
    s.line("bass", 0, 40, walk, rubber, ch, 0, 0.9)
    s.chord("organ", 0, 40, [(2, 1), (6, 1), (10, 1), (11, 1), (14, 1)], organ, ch, (0, 2, 4, 6), 1, 0.7)
    tune = [(0, 7, 1.5), (2, 8, 1.5), (4, 9, 3), (8, 7, 1.5), (10, 6, 3), (14, 4, 1.5), (16, 6, 4), (22, 4, 1.5), (24, 2, 6), (32, 7, 1.5), (34, 8, 1.5), (36, 9, 3), (40, 11, 3), (44, 9, 3), (48, 8, 4), (54, 7, 6)]
    s.line("top", 8, 8, tune, pluck, octave=1, gain=0.8, span=4, follow=False)
    s.line("top", 16, 8, tune, bell, octave=2, gain=0.7, span=4, follow=False)
    s.line("top", 32, 8, tune, lead, octave=1, gain=0.7, span=4, follow=False)
    s.chord("pad", 16, 8, [(0, 16)], pad, ch, (0, 4, 8), 1, 0.7)
    s.echo("top", 3, 0.45, 5, 0.35); s.echo("organ", 4, 0.3, 2, 0.2); s.room("top", 1.6, 0.25); s.room("drums", 0.4, 0.10); s.duck("pad", 0.5)
    return s.mix({"drums": 0.74, "bass": 0.62, "organ": 0.42, "pad": 0.28, "top": 0.46})


def glass():
    """Glassthroat: fast broken drums under cold bells and a low growl."""
    s = Song(168, 48, 41, "minor")
    ch = (0, 0, 5, 5, 3, 3, 4, 4)
    beat = {"K": "9.7.......7.....9.7.......77....", "S": "....9..4.4..9..4....9..4.4....9.", "H": "7.7.7.7.7.7.7.7.", "R": "6...6...6...6..."}
    fill = {"K": "9.7.......7..7..", "S": "....9..7.7.79.99", "H": "7.7.7.7.7......."}
    s.drums(0, 16, beat, 8, fill, True)
    s.drums(16, 8, {"H": "7.5.7.5.7.5.7.5.", "K": "9..............."}, 8, {"S": "4.4.5.5.6.6.7899"})
    s.drums(24, 24, beat, 8, fill, True)
    low = [(0, 0, 5), (6, 0, 1.5), (10, 0, 3), (14, 4, 1.5), (16, 0, 5), (22, 2, 1.5), (26, 0, 5)]
    s.line("bass", 0, 16, low, reese, ch, -1, span=2); s.line("bass", 24, 24, low, reese, ch, -1, span=2)
    s.line("sub", 0, 16, low, upright, ch, 0, 0.6, span=2); s.line("sub", 24, 24, low, upright, ch, 0, 0.6, span=2)
    ice = [(0, 0, 1), (3, 4, 1), (6, 7, 1), (8, 9, 1), (11, 7, 1), (14, 4, 1)]
    s.line("ice", 0, 48, ice, bell, ch, 2, 0.6)
    s.chord("pad", 0, 48, [(0, 16)], pad, ch, (0, 2, 4), 2, 0.8)
    tune = [(0, 7, 8), (10, 9, 4), (16, 8, 6), (24, 7, 6), (32, 5, 8), (42, 7, 4), (48, 6, 14)]
    s.line("lead", 16, 8, tune, whistle, octave=2, gain=0.7, span=4, follow=False); s.line("lead", 32, 16, tune, lead, octave=1, gain=0.65, span=4, follow=False)
    s.echo("ice", 3, 0.55, 6, 0.5, 5000); s.echo("lead", 6, 0.5, 4, 0.4); s.room("ice", 2.4, 0.4); s.room("lead", 2.0, 0.3); s.room("drums", 0.35, 0.10); s.duck("pad", 0.45)
    return s.mix({"drums": 0.74, "bass": 0.46, "sub": 0.42, "ice": 0.36, "pad": 0.34, "lead": 0.44})


def kilowatt():
    """Kilowatt: electro under the floodlights. Acid line, rave stabs."""
    s = Song(144, 40, 45, "phrygian")
    ch = (0, 0, 0, 0, 5, 5, 1, 1)
    beat = {"K": "9...7.....9..7..9...7..7..9.....", "S": "....9.......9..5", "H": "7.757.757.757.75", "O": "..6...6...6...6."}
    fill = {"K": "9...9...9.9.9.9.", "S": "....9.6.9.6.9999", "O": "..6...6........."}
    s.drums(0, 16, beat, 8, fill, True)
    s.drums(16, 8, {"K": "9...9...9...9...", "O": "..7...7...7...7.", "H": "7.757.757.757.75"}, 8, {"K": "9.9.9.9.9999....", "S": "7.7.7.7.7777..99"})
    s.drums(24, 16, beat, 4, fill, True)
    a = [(0, 0, 1), (2, 0, 1), (3, 7, 1), (5, 0, 1), (6, 1, 1), (8, 0, 1), (10, 0, 1), (11, 4, 1), (13, 7, 1), (14, 6, 1), (15, 1, 1)]
    s.line("acid", 0, 40, a, acid, ch, 0, 0.9)
    s.line("bass", 0, 40, [(0, 0, 2), (4, 0, 2), (10, 0, 2), (13, 0, 2)], upright, ch, 0, 0.8)
    s.chord("stab", 8, 8, [(0, 1.5), (3, 1.5), (6, 1.5), (12, 1)], stab, ch, (0, 2, 4), 2, 0.8); s.chord("stab", 24, 16, [(0, 1.5), (3, 1.5), (6, 1.5), (12, 1)], stab, ch, (0, 2, 4, 6), 2, 0.8)
    s.chord("pad", 16, 8, [(0, 16)], pad, ch, (0, 2, 4), 2, 0.9)
    tune = [(0, 7, 2), (3, 7, 2), (6, 8, 3), (10, 7, 2), (12, 4, 4), (16, 5, 2), (19, 5, 2), (22, 7, 3), (26, 5, 2), (28, 4, 4)]
    s.line("lead", 16, 8, tune, pluck, octave=2, gain=0.6, span=2, follow=False); s.line("lead", 32, 8, tune, lead, octave=1, gain=0.8, span=2, follow=False)
    s.echo("stab", 3, 0.5, 5, 0.4); s.echo("lead", 3, 0.45, 4, 0.35); s.echo("acid", 3, 0.3, 2, 0.18); s.room("stab", 1.5, 0.25); s.room("drums", 0.3, 0.08); s.duck("pad", 0.7); s.duck("acid", 0.3)
    return s.mix({"drums": 0.80, "acid": 0.40, "bass": 0.55, "stab": 0.42, "pad": 0.34, "lead": 0.42})


def white():
    """The White Room: heavy half-time breaks in a storm."""
    s = Song(156, 40, 38, "phrygian")
    ch = (0, 0, 1, 0, 0, 0, 5, 4)
    beat = {"K": "9.....7...9..7..9..7......9.....", "S": "........9.......", "G": "...3..3......3.4", "H": "7.7.7.7.7.7.7.7.", "T": "............5.6."}
    full = {"K": "9..7..9...7.....9..7..9...77....", "S": "....9.......9...", "G": ".......4.4.....4", "H": "7.7.7.7.7.7.7.7.", "R": "6...6...6...6..."}
    fill = {"K": "9..7..9.........", "S": "....9..7.7.79.99", "T": "........8.7.6.5."}
    s.drums(0, 8, beat, 8, fill, True); s.drums(8, 8, full, 8, fill, True)
    s.drums(16, 8, {"T": "9..7..6...7..6..", "H": "5.5.5.5.5.5.5.5."}, 8, {"T": "9.9.8.8.7.7.6.6.", "S": "......5.6.7.8.99"})
    s.drums(24, 16, full, 4, fill, True)
    riff = [(0, 0, 3), (4, 0, 1), (6, 1, 2), (10, 0, 1.5), (12, 4, 2), (14, 3, 1.5), (16, 0, 3), (20, 0, 1), (22, 6, 2), (26, 5, 1.5), (28, 4, 3)]
    s.line("grit", 0, 16, riff, grit, ch, 1, 0.9, span=2); s.line("grit", 24, 16, riff, grit, ch, 1, 0.9, span=2)
    s.line("bass", 0, 40, riff, reese, ch, 0, 0.9, span=2)
    s.chord("pad", 0, 40, [(0, 16)], pad, ch, (0, 4, 7), 2, 0.8)
    tune = [(0, 7, 6), (8, 8, 3), (12, 7, 3), (16, 4, 10), (32, 7, 6), (40, 10, 3), (44, 8, 3), (48, 7, 12)]
    s.line("lead", 8, 8, tune, whistle, octave=2, gain=0.7, span=4, follow=False); s.line("lead", 16, 8, tune, bell, octave=2, gain=0.9, span=4, follow=False); s.line("lead", 32, 8, tune, lead, octave=1, gain=0.8, span=4, follow=False)
    s.echo("lead", 6, 0.55, 5, 0.45); s.room("lead", 2.4, 0.35); s.room("pad", 2.0, 0.4); s.room("drums", 0.7, 0.16); s.duck("pad", 0.5); s.duck("grit", 0.3)
    return s.mix({"drums": 0.80, "grit": 0.44, "bass": 0.44, "pad": 0.34, "lead": 0.44})


def scrap():
    """Scrapyard and the practice slope: lazy boom-bap with scrap-metal knocks."""
    s = Song(102, 32, 43, "mixo", 0.24)
    ch = (0, 0, 6, 6, 3, 3, 0, 4)
    beat = {"K": "9......79.7.....9..7...7..9.....", "S": "....9.......9...", "G": ".......3......3.", "H": "7.5.7.5.7.5.7.57", "P": "..6.....6..6...."}
    fill = {"K": "9......79.......", "S": "....9..6..7.9.79", "H": "7.5.7.5.........", "P": "..6..6..6..6.66."}
    s.drums(0, 16, beat, 8, fill, True); s.drums(16, 8, {"K": beat["K"], "P": "7..6..7...6.7...", "H": "7.5.7.5.7.5.7.57"}, 8, fill); s.drums(24, 8, beat, 4, fill, True)
    s.line("bass", 0, 32, [(0, 0, 3), (5, 0, 1), (7, 2, 2), (10, 4, 2), (13, 6, 1.5), (15, 7, 1)], rubber, ch, 0, 0.9)
    s.chord("keys", 0, 32, [(3, 1.5), (6, 1), (11, 2)], organ, ch, (0, 2, 4, 6), 1, 0.7)
    tune = [(0, 4, 1.5), (2, 5, 1), (3, 7, 2), (7, 5, 1), (8, 4, 2), (12, 2, 3), (18, 4, 1.5), (20, 2, 1.5), (22, 0, 5), (32, 4, 1.5), (34, 5, 1), (35, 7, 2), (39, 8, 1), (40, 9, 3), (44, 7, 3), (50, 5, 1.5), (52, 4, 1.5), (54, 2, 6)]
    s.line("top", 8, 8, tune, lead, octave=1, gain=0.7, span=4, follow=False); s.line("top", 24, 8, tune, pluck, octave=2, gain=0.7, span=4, follow=False)
    s.line("top", 16, 8, [(2, 4, 1), (6, 7, 1), (11, 9, 1)], bell, ch, 2, 0.6)
    s.echo("top", 3, 0.45, 4, 0.35); s.echo("keys", 3, 0.35, 3, 0.25); s.room("top", 1.2, 0.2); s.room("drums", 0.4, 0.12)
    return s.mix({"drums": 0.78, "bass": 0.64, "keys": 0.42, "top": 0.46})


def sting(win):
    """A few notes for the end of a run."""
    s = Song(134, 3, 45 if win else 43, "mixo" if win else "minor")
    s.drums(0, 1, {"K": "9.......9.......", "S": "........9.9.9..." if win else "........7.......", "C": "........9......."})
    notes = [(0, 0, 1.5), (2, 2, 1.5), (4, 4, 1.5), (6, 6, 1.5), (8, 7, 10)] if win else [(0, 4, 3), (4, 2, 3), (8, 0, 10)]
    s.line("lead", 0, 1, notes, lead, octave=2 if win else 1, gain=0.8, follow=False)
    s.chord("stab", 0, 1, [(8, 10)], pad if not win else stab, (0,), (0, 2, 4, 7), 1, 1.0)
    s.line("bass", 0, 1, [(0, 0, 3), (4, 4, 3), (8, 0, 10)], rubber, octave=0, gain=0.9)
    s.echo("lead", 3, 0.4, 3, 0.3); s.room("lead", 1.0, 0.2); s.room("stab", 1.2, 0.3)
    x = s.mix({"drums": 0.7, "bass": 0.5, "stab": 0.5, "lead": 0.5})
    cut = int(2.9 * SR)
    x = x[:, :cut]
    x[:, -SR:] *= np.linspace(1, 0, SR) ** 1.5
    return x


PIECES = {"hut": hut, "emberwood": ember, "lanternfall": lantern, "glassthroat": glass, "kilowatt": kilowatt, "whiteroom": white, "scrapyard": scrap,
          "win": lambda: sting(True), "place": lambda: sting(False)}


def save(name):
    x = PIECES[name]()
    pcm = (np.clip(x.T, -1, 1) * 32000).astype("<i2").tobytes()
    path = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "3",
                    "-map_metadata", "-1", "-fflags", "+bitexact", path], input=pcm, check=True)
    print("%-12s %5.1f s  peak %.2f  rms %.2f  %d kB" % (name, x.shape[1] / SR, np.abs(x).max(), np.sqrt((x ** 2).mean()), os.path.getsize(path) // 1024))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for n in sys.argv[1:] or PIECES:
        save(n)
