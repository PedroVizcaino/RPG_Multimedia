"""Original procedural soundtrack for the RPG. Every note is composed here and
every sound is synthesized from scratch (no samples), so the result is free of
third-party copyright.

Usage: python compose.py OUTPUT_DIR
"""
import sys
import os
import numpy as np
from scipy import signal
import soundfile as sf

SR = 44100
RNG = np.random.default_rng(1234)

NOTE_INDEX = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(name):
    letter = name[0]
    pos = 1
    acc = 0
    while pos < len(name) and name[pos] in "#b":
        acc += 1 if name[pos] == "#" else -1
        pos += 1
    octave = int(name[pos:])
    return 12 * (octave + 1) + NOTE_INDEX[letter] + acc


def freq(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


CHORD_SHAPES = {
    "": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "maj7": [0, 4, 7, 11],
    "m7": [0, 3, 7, 10], "sus4": [0, 5, 7], "sus2": [0, 2, 7], "dim": [0, 3, 6],
    "add9": [0, 4, 7, 14], "m9": [0, 3, 7, 10, 14], "5": [0, 7],
}


def parse_chord(token):
    root = token[0]
    pos = 1
    acc = 0
    while pos < len(token) and token[pos] in "#b":
        acc += 1 if token[pos] == "#" else -1
        pos += 1
    quality = token[pos:]
    return (NOTE_INDEX[root] + acc) % 12, CHORD_SHAPES[quality]


# --------------------------------------------------------------------------
# Oscillators (band-limited with PolyBLEP so leads are clean, not harsh)
# --------------------------------------------------------------------------

def poly_blep(t, dt):
    out = np.zeros_like(t)
    m = t < dt
    x = t[m] / dt[m]
    out[m] = x + x - x * x - 1.0
    m2 = t > 1.0 - dt
    x = (t[m2] - 1.0) / dt[m2]
    out[m2] = x * x + x + x + 1.0
    return out


def phase_from_freq(f_inst):
    dt = f_inst / SR
    return np.cumsum(dt) % 1.0, dt


def saw(f_inst):
    ph, dt = phase_from_freq(f_inst)
    return 2.0 * ph - 1.0 - poly_blep(ph, dt)


def pulse(f_inst, duty):
    ph, dt = phase_from_freq(f_inst)
    a = 2.0 * ph - 1.0 - poly_blep(ph, dt)
    ph2 = (ph + 1.0 - duty) % 1.0
    b = 2.0 * ph2 - 1.0 - poly_blep(ph2, dt)
    return (a - b) * 0.5


def triangle(f_inst):
    ph, _ = phase_from_freq(f_inst)
    return 4.0 * np.abs(ph - 0.5) - 1.0


def sine(f_inst):
    return np.sin(2 * np.pi * np.cumsum(f_inst / SR))


def adsr(n, a, d, s, r, gate_n):
    env = np.zeros(n)
    a_n = max(1, int(a * SR))
    d_n = max(1, int(d * SR))
    r_n = max(1, int(r * SR))
    gate_n = min(gate_n, n)
    idx = np.arange(n)
    att = np.clip(idx / a_n, 0, 1)
    dec = s + (1 - s) * np.exp(-np.maximum(idx - a_n, 0) / (d_n / 3.0))
    env = np.where(idx < a_n, att, dec)
    level_at_release = env[gate_n - 1] if gate_n > 0 else 0.0
    rel = level_at_release * np.exp(-np.maximum(idx - gate_n, 0) / (r_n / 4.0))
    env = np.where(idx < gate_n, env, rel)
    return env


def vibrato(n, f0, depth=0.006, rate=5.5, delay=0.18):
    t = np.arange(n) / SR
    ramp = np.clip((t - delay) / 0.25, 0, 1)
    return f0 * (1 + depth * ramp * np.sin(2 * np.pi * rate * t))


# --------------------------------------------------------------------------
# Instruments: each returns a mono buffer for one note
# --------------------------------------------------------------------------

def inst_lead_square(f0, dur, vel):
    n = int((dur + 0.35) * SR)
    f = vibrato(n, f0)
    x = 0.65 * pulse(f, 0.25) + 0.35 * pulse(f * 1.003, 0.5)
    return x * adsr(n, 0.008, 0.15, 0.72, 0.12, int(dur * SR)) * vel


def inst_lead_soft(f0, dur, vel):
    # warm "ocarina/flute" lead: sine + few harmonics + breath
    n = int((dur + 0.45) * SR)
    f = vibrato(n, f0, depth=0.005, rate=5.0, delay=0.25)
    x = sine(f) + 0.28 * sine(2 * f) + 0.1 * sine(3 * f)
    breath = RNG.standard_normal(n) * 0.02
    env = adsr(n, 0.05, 0.2, 0.85, 0.25, int(dur * SR))
    return (x + breath) * env * vel * 0.8


def inst_brass(f0, dur, vel):
    n = int((dur + 0.3) * SR)
    f = vibrato(n, f0, depth=0.004, rate=5.0, delay=0.3)
    x = 0.5 * saw(f) + 0.5 * saw(f * 1.004)
    env = adsr(n, 0.035, 0.25, 0.8, 0.18, int(dur * SR))
    # simple "opening filter" effect: blend between dark and bright copies
    b, a = signal.butter(2, min(0.99, 1400 / (SR / 2)))
    dark = signal.lfilter(b, a, x)
    bright_amt = np.clip(np.arange(n) / (0.08 * SR), 0, 1) * 0.55
    return (dark * (1 - bright_amt) + x * bright_amt * 0.6) * env * vel


def inst_bell(f0, dur, vel):
    n = int((dur + 1.2) * SR)
    t = np.arange(n) / SR
    mod_env = np.exp(-t * 6.0)
    mod = np.sin(2 * np.pi * f0 * 3.5 * t) * 2.2 * mod_env
    x = np.sin(2 * np.pi * f0 * t + mod)
    env = np.exp(-t * 2.6) * np.clip(t / 0.003, 0, 1)
    return x * env * vel * 0.7


def inst_epiano(f0, dur, vel):
    n = int((dur + 0.8) * SR)
    t = np.arange(n) / SR
    mod = np.sin(2 * np.pi * f0 * t) * 1.2 * np.exp(-t * 5)
    x = np.sin(2 * np.pi * f0 * t + mod) + 0.15 * np.sin(2 * np.pi * 2 * f0 * t)
    env = adsr(n, 0.004, 1.2, 0.35, 0.35, int(dur * SR))
    return x * env * vel * 0.6


def inst_pluck(f0, dur, vel):
    n = int((dur + 0.5) * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for h in range(1, 14):
        if f0 * h > SR / 2 - 1000:
            break
        x += np.sin(2 * np.pi * f0 * h * t) / h * np.exp(-t * (3 + 2.2 * h))
    env = np.clip(t / 0.002, 0, 1) * adsr(n, 0.001, 0.1, 1.0, 0.08, int(dur * SR))
    return x * env * vel


def inst_pad(f0, dur, vel):
    n = int((dur + 0.9) * SR)
    x = np.zeros(n)
    for det in (-0.007, 0.0, 0.0065):
        x += saw(np.full(n, f0 * (1 + det)))
    b, a = signal.butter(2, 1700 / (SR / 2))
    x = signal.lfilter(b, a, x) / 3
    return x * adsr(n, 0.35, 0.5, 0.85, 0.7, int(dur * SR)) * vel


def inst_strings(f0, dur, vel):
    n = int((dur + 0.5) * SR)
    f = vibrato(n, f0, depth=0.003, rate=5.5, delay=0.1)
    x = np.zeros(n)
    for det in (-0.005, 0.0, 0.005):
        x += saw(f * (1 + det))
    b, a = signal.butter(2, 3200 / (SR / 2))
    x = signal.lfilter(b, a, x) / 3
    return x * adsr(n, 0.08, 0.3, 0.9, 0.35, int(dur * SR)) * vel


def inst_bass_tri(f0, dur, vel):
    n = int((dur + 0.12) * SR)
    f = np.full(n, f0)
    x = 0.8 * triangle(f) + 0.4 * sine(f)
    return x * adsr(n, 0.004, 0.2, 0.8, 0.05, int(dur * SR)) * vel


def inst_bass_saw(f0, dur, vel):
    n = int((dur + 0.1) * SR)
    f = np.full(n, f0)
    x = 0.6 * saw(f) + 0.5 * sine(f)
    b, a = signal.butter(2, 900 / (SR / 2))
    x = signal.lfilter(b, a, x)
    return x * adsr(n, 0.003, 0.12, 0.7, 0.04, int(dur * SR)) * vel * 1.4


def inst_chug(f0, dur, vel):
    # power-chord stab (root + fifth + octave), slightly overdriven
    n = int((dur + 0.06) * SR)
    x = np.zeros(n)
    for ratio in (1.0, 1.4983, 2.0):
        x += saw(np.full(n, f0 * ratio))
    x = np.tanh(x * 1.8)
    b, a = signal.butter(2, 2400 / (SR / 2))
    x = signal.lfilter(b, a, x)
    return x * adsr(n, 0.002, 0.08, 0.55, 0.03, int(dur * SR)) * vel * 0.5


INSTRUMENTS = {
    "lead_square": inst_lead_square, "lead_soft": inst_lead_soft, "brass": inst_brass,
    "bell": inst_bell, "epiano": inst_epiano, "pluck": inst_pluck, "pad": inst_pad,
    "strings": inst_strings, "bass_tri": inst_bass_tri, "bass_saw": inst_bass_saw,
    "chug": inst_chug,
}


# --------------------------------------------------------------------------
# Drums
# --------------------------------------------------------------------------

def drum_kick(vel):
    n = int(0.4 * SR)
    t = np.arange(n) / SR
    f = 48 + 110 * np.exp(-t * 32)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9)
    click = RNG.standard_normal(n) * np.exp(-t * 400) * 0.3
    return np.tanh((x + click) * 1.5) * vel


def drum_snare(vel):
    n = int(0.3 * SR)
    t = np.arange(n) / SR
    noise = RNG.standard_normal(n)
    b, a = signal.butter(2, [1200 / (SR / 2), 9000 / (SR / 2)], btype="band")
    noise = signal.lfilter(b, a, noise) * np.exp(-t * 16)
    tone = np.sin(2 * np.pi * 185 * t) * np.exp(-t * 28)
    return (noise * 0.9 + tone * 0.6) * vel


def drum_hat(vel, open_=False):
    n = int((0.35 if open_ else 0.08) * SR)
    t = np.arange(n) / SR
    noise = RNG.standard_normal(n)
    b, a = signal.butter(2, 7000 / (SR / 2), btype="high")
    noise = signal.lfilter(b, a, noise)
    return noise * np.exp(-t * (9 if open_ else 55)) * vel * 0.5


def drum_shaker(vel):
    n = int(0.09 * SR)
    t = np.arange(n) / SR
    noise = RNG.standard_normal(n)
    b, a = signal.butter(2, [4000 / (SR / 2), 11000 / (SR / 2)], btype="band")
    env = np.clip(t / 0.012, 0, 1) * np.exp(-t * 45)
    return signal.lfilter(b, a, noise) * env * vel * 0.45


def drum_crash(vel):
    n = int(2.0 * SR)
    t = np.arange(n) / SR
    noise = RNG.standard_normal(n)
    b, a = signal.butter(2, 4500 / (SR / 2), btype="high")
    return signal.lfilter(b, a, noise) * np.exp(-t * 2.2) * vel * 0.45


def drum_tom(vel, pitch=110):
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    f = pitch * (1 + 0.6 * np.exp(-t * 18))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 7) * vel


def drum_timpani(vel, pitch=65):
    n = int(1.4 * SR)
    t = np.arange(n) / SR
    f = pitch * (1 + 0.15 * np.exp(-t * 12))
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.4 * np.sin(2 * np.pi * np.cumsum(f * 1.5) / SR)
    noise = RNG.standard_normal(n) * np.exp(-t * 40) * 0.2
    return (x * np.exp(-t * 2.8) + noise) * vel


DRUMS = {
    "k": lambda v: drum_kick(v), "s": lambda v: drum_snare(v), "h": lambda v: drum_hat(v),
    "o": lambda v: drum_hat(v, True), "z": lambda v: drum_shaker(v), "c": lambda v: drum_crash(v),
    "t": lambda v: drum_tom(v, 140), "T": lambda v: drum_tom(v, 95), "p": lambda v: drum_timpani(v),
}


# --------------------------------------------------------------------------
# Song container
# --------------------------------------------------------------------------

class Song:
    def __init__(self, bpm, bars, beats_per_bar=4):
        self.bpm = bpm
        self.bars = bars
        self.bpb = beats_per_bar
        self.beat = 60.0 / bpm
        self.length = int(round(bars * beats_per_bar * self.beat * SR))
        self.tail = int(3.5 * SR)
        self.buses = {}

    def bus(self, name):
        if name not in self.buses:
            self.buses[name] = np.zeros((self.length + self.tail, 2))
        return self.buses[name]

    def add(self, bus, buf, start_beat, pan=0.0, gain=1.0):
        start = int(round(start_beat * self.beat * SR))
        out = self.bus(bus)
        end = min(start + len(buf), len(out))
        if end <= start:
            return
        seg = buf[: end - start] * gain
        left = np.cos((pan + 1) * np.pi / 4)
        right = np.sin((pan + 1) * np.pi / 4)
        out[start:end, 0] += seg * left
        out[start:end, 1] += seg * right

    def note(self, bus, inst, m, start_beat, beats, vel=0.8, pan=0.0, gate=0.92):
        dur = beats * self.beat * gate
        self.add(bus, INSTRUMENTS[inst](freq(m), dur, vel), start_beat, pan)

    # melody: "E5:1 r:.5 G5:.5" ; bar_start lets one write section by section
    def melody(self, bus, inst, text, start_bar=0, vel=0.8, pan=0.0, transpose=0, gate=0.92, check_bars=None):
        beat = start_bar * self.bpb
        for tok in text.split():
            name, length = tok.split(":")
            length = float(length)
            if name != "r":
                accent = vel * (1.0 if abs((beat % 1.0)) < 1e-6 else 0.88)
                self.note(bus, inst, midi(name) + transpose, beat, length, accent, pan, gate)
            beat += length
        if check_bars is not None:
            expected = (start_bar + check_bars) * self.bpb
            assert abs(beat - expected) < 0.02, f"melody length {beat} != {expected}: {text[:40]}"
        return beat

    def chords(self, prog):
        """prog: list of (bar_index_float, beats, chord_token)"""
        result = []
        for item in prog:
            result.append((item[0], item[1], parse_chord(item[2])))
        return result

    def drums(self, bus, pattern, start_bar, bars=1, vel=0.8, steps=16, pan_map=None):
        """pattern: dict instrument-letter -> step string ('x' full, 'g' ghost)."""
        step_beats = self.bpb / steps
        for b in range(bars):
            for letter, steps_str in pattern.items():
                for i, ch in enumerate(steps_str):
                    if ch in ".-":
                        continue
                    v = vel * (0.35 if ch == "g" else 1.0)
                    pan = (pan_map or {}).get(letter, 0.0)
                    self.add(bus, DRUMS[letter](v), (start_bar + b) * self.bpb + i * step_beats, pan)

    def render(self, mix, reverb_send, reverb_size=2.2, delay_bus=None, delay_beats=0.75, delay_fb=0.35):
        total = np.zeros((self.length + self.tail, 2))
        rev_in = np.zeros_like(total)
        for name, buf in self.buses.items():
            g = mix.get(name, 1.0)
            total += buf * g
            rev_in += buf * g * reverb_send.get(name, 0.0)
        if delay_bus:
            d = int(delay_beats * self.beat * SR)
            src = self.buses[delay_bus] * mix.get(delay_bus, 1.0)
            echo = np.zeros_like(total)
            tap = src.copy()
            for i in range(4):
                shifted = np.zeros_like(total)
                shifted[d * (i + 1):] = tap[: len(total) - d * (i + 1)]
                shifted *= delay_fb ** (i + 1)
                # ping-pong
                if i % 2 == 0:
                    shifted[:, 1] *= 0.4
                else:
                    shifted[:, 0] *= 0.4
                echo += shifted
            b, a = signal.butter(1, 3500 / (SR / 2))
            echo = signal.lfilter(b, a, echo, axis=0)
            total += echo * 0.5
            rev_in += echo * 0.3
        total += reverb(rev_in, reverb_size)
        # wrap the tail onto the start so the loop is seamless
        out = total[: self.length].copy()
        tail = total[self.length:]
        out[: len(tail)] += tail[: len(out)]
        return out


def reverb(x, size):
    n = int(size * SR)
    t = np.arange(n) / SR
    ir = np.zeros((n, 2))
    for ch in range(2):
        noise = RNG.standard_normal(n)
        b, a = signal.butter(1, 5000 / (SR / 2))
        noise = signal.lfilter(b, a, noise)
        ir[:, ch] = noise * np.exp(-t * 6.9 / size)
    ir[: int(0.012 * SR)] = 0  # pre-delay
    ir /= np.sqrt(np.sum(ir ** 2, axis=0, keepdims=True))
    out = np.zeros_like(x)
    for ch in range(2):
        out[:, ch] = signal.fftconvolve(x[:, ch], ir[:, ch])[: len(x)]
    return out * 0.6


def master(x, target_peak=0.89, drive=1.15):
    # gentle high-pass + soft clip + normalize
    b, a = signal.butter(1, 30 / (SR / 2), btype="high")
    x = signal.lfilter(b, a, x, axis=0)
    x = x / (np.max(np.abs(x)) + 1e-9)
    x = np.tanh(x * drive) / np.tanh(drive)
    return x * target_peak


# --------------------------------------------------------------------------
# Accompaniment helpers
# --------------------------------------------------------------------------

def chord_notes(root_pc, shape, center):
    """Voice chord tones close to the `center` midi note."""
    notes = []
    for iv in shape:
        m = root_pc + iv
        while m < center - 6:
            m += 12
        while m >= center + 6:
            m -= 12
        notes.append(m)
    return sorted(notes)


def bass_root(root_pc, octave_base=36):
    m = octave_base + root_pc
    if m > octave_base + 7:
        m -= 12
    return m


def add_pad(song, prog, inst="pad", center=60, vel=0.32, bus="pad"):
    for bar, beats, (root, shape) in prog:
        for i, m in enumerate(chord_notes(root, shape, center)):
            song.note(bus, inst, m, bar * song.bpb, beats, vel, pan=(-0.5 + i * 0.33), gate=1.0)


def add_bass(song, prog, style, inst="bass_tri", vel=0.7, base=36):
    for bar, beats, (root, shape) in prog:
        r = bass_root(root, base)
        fifth = r + 7
        start = bar * song.bpb
        if style == "whole":
            song.note("bass", inst, r, start, beats, vel, gate=0.98)
        elif style == "half":
            for k in range(int(beats // 2)):
                song.note("bass", inst, r if k % 2 == 0 else fifth, start + 2 * k, 2, vel, gate=0.95)
        elif style == "bounce":   # root / octave eighths
            for k in range(int(beats * 2)):
                song.note("bass", inst, r + (12 if k % 2 else 0), start + k * 0.5, 0.5, vel * (1 if k % 2 == 0 else 0.8), gate=0.7)
        elif style == "root_fifth":
            pat = [0, 0, 7, 0, 12, 0, 7, 0]
            for k in range(int(beats * 2)):
                song.note("bass", inst, r + pat[k % 8], start + k * 0.5, 0.5, vel * (1 if k % 2 == 0 else 0.75), gate=0.75)
        elif style == "drive":    # straight eighths with octave pops
            pat = [0, 0, 12, 0, 0, 12, 0, 7]
            for k in range(int(beats * 2)):
                song.note("bass", inst, r + pat[k % 8], start + k * 0.5, 0.5, vel * (1 if k % 2 == 0 else 0.8), gate=0.8)
        elif style == "cozy":     # root on 1, fifth on 3, passing note on 4.5
            song.note("bass", inst, r, start, 1.5, vel, gate=0.9)
            if beats >= 4:
                song.note("bass", inst, fifth, start + 2, 1.5, vel * 0.85, gate=0.9)
                song.note("bass", inst, r + 12, start + 3.5, 0.5, vel * 0.6, gate=0.8)
            elif beats >= 2:
                song.note("bass", inst, fifth, start + 1.5, 0.5, vel * 0.7, gate=0.8)


def add_arp(song, prog, inst, pattern, step, center=72, vel=0.35, bus="arp", pan=0.25):
    for bar, beats, (root, shape) in prog:
        tones = chord_notes(root, shape, center)
        tones = tones + [tones[0] + 12]
        steps = int(round(beats / step))
        for k in range(steps):
            idx = pattern[k % len(pattern)]
            m = tones[idx % len(tones)] + 12 * (idx // len(tones))
            song.note(bus, inst, m, bar * song.bpb + k * step, step, vel * (1.0 if k % 2 == 0 else 0.8), pan=pan, gate=0.9)


def add_comp(song, prog, inst, offsets, length, center=64, vel=0.3, bus="comp"):
    """Chord stabs at the given beat offsets inside each chord span."""
    for bar, beats, (root, shape) in prog:
        for off in offsets:
            if off >= beats:
                continue
            for i, m in enumerate(chord_notes(root, shape, center)):
                song.note(bus, inst, m, bar * song.bpb + off, length, vel, pan=(-0.35 + 0.35 * i), gate=0.9)


def prog_from_bars(tokens, beats_per_bar=4):
    """'Am F C G' -> one chord per bar; 'Gm7|C7' inside a token -> split bar."""
    prog = []
    for bar, tok in enumerate(tokens.split()):
        parts = tok.split("|")
        span = beats_per_bar / len(parts)
        for i, part in enumerate(parts):
            prog.append((bar + i * span / beats_per_bar, span, parse_chord(part)))
    return prog


def slice_prog(prog, first_bar, last_bar):
    return [p for p in prog if first_bar <= p[0] < last_bar]


# --------------------------------------------------------------------------
# Tracks
# --------------------------------------------------------------------------

def track_title():
    s = Song(bpm=92, bars=16)
    prog = prog_from_bars("Am F C G Am F C G Am F C E F G Am E")
    add_pad(s, prog, "pad", center=60, vel=0.3)
    add_arp(s, prog, "bell", [0, 1, 2, 3, 2, 1, 0, 2], 0.5, center=72, vel=0.22)
    add_bass(s, prog, "whole", "bass_tri", vel=0.55)
    s.melody("lead", "lead_soft", " ".join([
        "A4:1.5 B4:.5 C5:1 E5:1", "F5:1.5 E5:.5 C5:2", "G4:1 C5:1 E5:1 G5:1", "F5:1.5 E5:.5 D5:2",
        "A4:1.5 B4:.5 C5:1 E5:1", "A5:2 G5:1 F5:1", "E5:1.5 D5:.5 C5:1 E5:1", "B4:3 G#4:1",
    ]), start_bar=4, vel=0.62, check_bars=8)
    s.melody("lead2", "strings", " ".join([
        "A5:1 C6:1 F6:1.5 E6:.5", "D6:1 G6:1 B6:1.5 A6:.5", "A6:3 E6:1", "G#6:1 E6:1 B5:2",
    ]), start_bar=12, vel=0.3, transpose=-12, check_bars=4)
    s.melody("lead", "lead_soft", " ".join([
        "A4:1 C5:1 F5:1.5 E5:.5", "D5:1 G5:1 B5:1.5 A5:.5", "A5:3 E5:1", "G#5:1 E5:1 B4:2",
    ]), start_bar=12, vel=0.62, check_bars=4)
    for bar in (4, 8, 12):
        s.drums("drums", {"p": "x.......x......."}, bar, bars=4, vel=0.5)
    s.drums("drums", {"c": "x..............."}, 4, vel=0.5)
    s.drums("drums", {"p": "x...x...x.x.x.xx"}, 15, vel=0.45)
    mix = {"pad": 0.9, "arp": 0.8, "bass": 0.9, "lead": 1.0, "lead2": 0.8, "drums": 0.8}
    send = {"pad": 0.5, "arp": 0.6, "lead": 0.45, "lead2": 0.5, "drums": 0.3, "bass": 0.1}
    return s.render(mix, send, reverb_size=3.0, delay_bus="arp", delay_beats=0.75, delay_fb=0.3)


def track_village():
    s = Song(bpm=120, bars=32)
    chords = ("G D Em C G D C D " "G D Em C Am D G G " "Em C G D Em C Am D " "G D Em C Am D G G")
    prog = prog_from_bars(chords)
    a_main = ["B4:.5 D5:.5 G5:1 F#5:.5 G5:.5 A5:1", "F#5:1 D5:1 A4:1.5 r:.5",
              "G5:.5 F#5:.5 E5:1 B4:1 E5:.5 F#5:.5", "G5:1.5 E5:.5 C5:2"]
    a_end1 = ["B4:.5 D5:.5 G5:1 A5:.5 B5:.5 D6:1", "C6:.5 B5:.5 A5:1 F#5:2",
              "E5:.5 G5:.5 C6:1 B5:.5 A5:.5 G5:1", "A5:3 r:1"]
    a_end2 = ["A5:.5 G5:.5 E5:1 C5:1 E5:1", "D5:1 F#5:1 A5:1 C6:1", "B5:1.5 A5:.5 G5:2",
              "r:1 D5:.5 E5:.5 F#5:.5 G5:.5 A5:1"]
    b_sec = ["B5:2 G5:1 E5:1", "E5:1 G5:1 C6:2", "B5:1 A5:.5 G5:.5 D5:2", "F#5:1 G5:1 A5:2",
             "B5:1.5 C6:.5 B5:1 G5:1", "E6:2 D6:1 C6:1", "C6:1 B5:1 A5:1 G5:1", "F#5:2 A5:1 D5:1"]
    a_end3 = a_end2[:3] + ["G5:2 r:1 D5:1"]
    s.melody("lead", "lead_square", " ".join(a_main + a_end1), 0, vel=0.42, check_bars=8)
    s.melody("lead", "lead_square", " ".join(a_main + a_end2), 8, vel=0.42, check_bars=8)
    s.melody("lead", "lead_square", " ".join(b_sec), 16, vel=0.42, check_bars=8)
    s.melody("lead", "lead_square", " ".join(a_main + a_end3), 24, vel=0.42, check_bars=8)
    # soft octave-down double in the last A for extra body
    s.melody("lead2", "lead_soft", " ".join(a_main + a_end3), 24, vel=0.35, transpose=-12, check_bars=8)
    add_bass(s, prog, "bounce", "bass_tri", vel=0.6)
    add_comp(s, prog, "pluck", [0.5, 1.5, 2.5, 3.5], 0.4, center=64, vel=0.22)
    add_arp(s, slice_prog(prog, 16, 24), "bell", [0, 2, 1, 3, 2, 1, 3, 2], 0.5, center=79, vel=0.16)
    add_pad(s, slice_prog(prog, 16, 24), "pad", center=62, vel=0.2)
    groove = {"k": "x.......x.x.....", "s": "....x.......x...", "h": "x.x.x.x.x.x.x.x."}
    groove_b = {"k": "x..x....x.x.....", "s": "....x.......x..g", "h": "x.xxx.x.x.xxx.x."}
    fill = {"k": "x.......x.......", "s": "....x...x.x.xgxx", "h": "x.x.x.x........."}
    for bar in range(32):
        pat = groove_b if 16 <= bar < 24 else groove
        if bar % 8 == 7:
            pat = fill
        s.drums("drums", pat, bar, vel=0.55, pan_map={"h": 0.3})
    for bar in (0, 16, 24):
        s.drums("drums", {"c": "x..............."}, bar, vel=0.45)
    mix = {"lead": 1.0, "lead2": 0.7, "bass": 1.0, "comp": 0.9, "arp": 0.8, "pad": 0.8, "drums": 0.75}
    send = {"lead": 0.3, "lead2": 0.3, "comp": 0.25, "arp": 0.5, "pad": 0.4, "drums": 0.12}
    return s.render(mix, send, reverb_size=1.6, delay_bus="lead", delay_beats=0.75, delay_fb=0.25)


def track_wilds():
    s = Song(bpm=112, bars=24)
    prog = prog_from_bars("Dm7 G Dm7 G Bb C Dm Dm " "Bb C Am Dm Bb C A A " "Dm7 G Dm7 G Bb C Dm Dm")
    a = ["D5:1 F5:.5 A5:1 G5:.5 F5:1", "E5:1.5 D5:.5 B4:2", "D5:1 F5:.5 A5:1 C6:.5 B5:.5 A5:.5",
         "G5:3 r:1", "F5:1 D5:.5 F5:.5 Bb5:2", "A5:.5 G5:.5 E5:1 C5:2", "D5:1 E5:1 F5:1 A5:1"]
    b = ["F5:2 D5:1 F5:1", "G5:2 E5:1 G5:1", "A5:1.5 G5:.5 E5:1 C5:1", "D5:3 F5:1",
         "Bb5:1.5 A5:.5 F5:1 D5:1", "C6:1.5 Bb5:.5 G5:1 E5:1", "C#6:2 A5:1 E5:1", "A5:2 G5:1 E5:1"]
    s.melody("lead", "lead_soft", " ".join(a + ["D6:2 r:2"]), 0, vel=0.55, check_bars=8)
    s.melody("lead", "brass", " ".join(b), 8, vel=0.42, check_bars=8)
    s.melody("lead2", "lead_soft", " ".join(b), 8, vel=0.3, transpose=12, check_bars=8)
    s.melody("lead", "lead_soft", " ".join(a + ["D5:2 r:2"]), 16, vel=0.55, check_bars=8)
    s.melody("lead2", "strings", " ".join(a + ["D5:2 r:2"]), 16, vel=0.22, transpose=-12, check_bars=8)
    add_bass(s, prog, "root_fifth", "bass_tri", vel=0.6)
    add_arp(s, prog, "pluck", [0, 1, 2, 3, 2, 1, 2, 3, 0, 1, 2, 3, 4, 3, 2, 1], 0.25, center=67, vel=0.18, pan=-0.3)
    add_pad(s, prog, "strings", center=58, vel=0.14)
    groove = {"k": "x..x..x.x.......", "s": "....x.......x...", "z": "xgxgxgxgxgxgxgxg"}
    fill = {"k": "x..x..x.........", "s": "....x.....g.xxxx", "T": "........x.x.....", "z": "xgxgxgxg........"}
    for bar in range(24):
        s.drums("drums", fill if bar % 8 == 7 else groove, bar, vel=0.5, pan_map={"z": 0.35, "T": -0.3})
    for bar in (0, 8, 16):
        s.drums("drums", {"c": "x..............."}, bar, vel=0.4)
    mix = {"lead": 1.0, "lead2": 0.6, "bass": 1.0, "arp": 0.85, "pad": 0.9, "drums": 0.75}
    send = {"lead": 0.35, "lead2": 0.4, "arp": 0.35, "pad": 0.5, "drums": 0.15}
    return s.render(mix, send, reverb_size=2.2, delay_bus="arp", delay_beats=0.75, delay_fb=0.3)


def track_house():
    s = Song(bpm=80, bars=16)
    prog = prog_from_bars("Fmaj7 Am7 Bbmaj7 C7 Fmaj7 Dm7 Gm7 C7 Bbmaj7 Am7 Gm7 C7 Fmaj7 Dm7 Gm7|C7 Fmaj7")
    s.melody("lead", "lead_soft", " ".join([
        "A5:1.5 G5:.5 F5:1 C5:1", "E5:2 C5:1 E5:1", "D5:1.5 F5:.5 A5:2", "G5:3 r:1",
        "A5:1.5 C6:.5 A5:1 F5:1", "D5:1 F5:1 A5:1 D6:1", "C6:1.5 Bb5:.5 A5:1 G5:1", "E5:3 r:1",
    ]), 0, vel=0.5, check_bars=8)
    s.melody("lead", "bell", " ".join([
        "F5:1 A5:1 D6:1.5 C6:.5", "C6:2 E5:1 G5:1", "Bb5:1.5 A5:.5 G5:1 D5:1", "E5:1 G5:1 Bb5:1 C6:1",
        "A5:3 F5:1", "D5:1.5 E5:.5 F5:1 A5:1", "G5:2 E5:2", "F5:3 r:1",
    ]), 8, vel=0.45, check_bars=8)
    s.melody("lead2", "lead_soft", "r:4 r:4 r:4 r:4 C6:4 A5:4 Bb5:2 G5:2 A5:4", 8, vel=0.22, check_bars=8)
    add_comp(s, prog, "epiano", [0, 1.5, 2.5], 0.9, center=62, vel=0.26)
    add_bass(s, prog, "cozy", "bass_tri", vel=0.5)
    for bar in range(16):
        s.drums("drums", {"z": "..x...x...x...x.", "k": "x.......x......." if bar >= 4 else "................"},
                bar, vel=0.4, pan_map={"z": 0.4})
    mix = {"lead": 1.0, "lead2": 0.8, "comp": 1.0, "bass": 0.9, "drums": 0.6}
    send = {"lead": 0.45, "lead2": 0.5, "comp": 0.35, "drums": 0.2}
    return s.render(mix, send, reverb_size=2.4, delay_bus="lead", delay_beats=1.0, delay_fb=0.25)


def track_battle():
    s = Song(bpm=152, bars=16)
    prog = prog_from_bars("Em C D B Em C Am B C D Bm Em C D B B")
    s.melody("lead", "lead_square", " ".join([
        "E5:.5 r:.5 E5:.5 G5:.5 B5:1 A5:.5 G5:.5", "E5:1.5 G5:.5 C6:1 B5:1",
        "A5:.5 r:.5 A5:.5 B5:.5 D6:1 C6:.5 B5:.5", "A5:1 F#5:1 D#5:1 B4:1",
        "E5:.5 r:.5 E5:.5 G5:.5 B5:1 E6:1", "D6:.5 C6:.5 B5:.5 C6:.5 G5:2",
        "A5:.5 B5:.5 C6:1 E6:1 C6:1", "B5:2 A5:1 F#5:1",
        "G5:1.5 E5:.5 C5:1 E5:1", "F#5:1.5 D5:.5 A4:1 D5:1", "B4:1 D5:1 F#5:1 B5:1", "G5:1.5 F#5:.5 E5:2",
        "E5:.5 G5:.5 C6:.5 G5:.5 E6:1 D6:1", "D6:.5 A5:.5 F#5:.5 A5:.5 D6:1 C6:1",
        "B5:1 A5:1 G5:1 F#5:1", "D#5:1 F#5:1 B5:2",
    ]), 0, vel=0.45, check_bars=16)
    s.melody("lead2", "brass", " ".join([
        "r:4 r:4 r:4 r:4 r:4 r:4 r:4 r:4",
        "E5:4 D5:4 D5:4 B4:4", "C5:2 E5:2 D5:2 F#5:2 D#5:4 F#5:4",
    ]), 0, vel=0.3, check_bars=16)
    add_bass(s, prog, "drive", "bass_saw", vel=0.55, base=28)
    for bar, beats, (root, shape) in prog:
        r = bass_root(root, 40)
        pat = "x.xx.xx.x.xx.x.x" if bar % 4 != 3 else "x.x.x.x.xxxxxxxx"
        for i, ch in enumerate(pat):
            if ch == "x":
                s.note("comp", "chug", r, bar * 4 + i * 0.25, 0.25, 0.55 if i % 4 == 0 else 0.4, pan=-0.3, gate=0.7)
    add_pad(s, prog, "strings", center=64, vel=0.12)
    groove = {"k": "x...x...x...x.x.", "s": "....x..g....x...", "h": "xxxxxxxxxxxxxxxx"}
    fill = {"k": "x...x...x.......", "s": "....x...xgxgxxxx", "t": "........x.x.....", "T": "............x.x.",
            "h": "xxxxxxxx........"}
    for bar in range(16):
        s.drums("drums", fill if bar % 4 == 3 else groove, bar, vel=0.55, pan_map={"h": 0.35, "t": 0.2, "T": -0.2})
    for bar in (0, 8):
        s.drums("drums", {"c": "x..............."}, bar, vel=0.5)
    mix = {"lead": 1.0, "lead2": 0.75, "bass": 1.0, "comp": 0.7, "pad": 0.8, "drums": 0.85}
    send = {"lead": 0.22, "lead2": 0.3, "pad": 0.4, "drums": 0.1, "comp": 0.08}
    return s.render(mix, send, reverb_size=1.4, delay_bus="lead", delay_beats=0.5, delay_fb=0.2)


def track_boss():
    s = Song(bpm=164, bars=16)
    prog = prog_from_bars("Dm Bb Gm A Dm Bb Gm A Bb C A Dm Gm Bb A A")
    mel = " ".join([
        "D5:1 A5:1 F5:.5 E5:.5 D5:1", "F5:1 Bb5:1 A5:.5 G5:.5 F5:1", "G5:1 D6:1 Bb5:.5 A5:.5 G5:1",
        "C#6:2 A5:1 E5:1", "D6:1.5 C#6:.5 D6:1 A5:1", "Bb5:1.5 A5:.5 Bb5:1 F5:1",
        "G5:.5 A5:.5 Bb5:.5 C6:.5 D6:1 Bb5:1", "A5:2 C#6:1 E6:1", "F6:2 D6:1 Bb5:1", "E6:2 C6:1 G5:1",
        "C#6:1 E6:1 A5:1 C#6:1", "D6:3 r:1", "Bb5:1 A5:1 G5:1 D5:1", "F5:1 G5:1 A5:1 Bb5:1",
        "C#6:2 B5:1 C#6:1", "E6:2 C#6:1 A5:1",
    ])
    s.melody("lead", "brass", mel, 0, vel=0.4, check_bars=16)
    s.melody("lead2", "lead_square", mel, 0, vel=0.2, transpose=-12, check_bars=16)
    add_bass(s, prog, "drive", "bass_saw", vel=0.6, base=26)
    for bar, beats, (root, shape) in prog:
        r = bass_root(root, 38)
        pat = "x.x.xx.xx.x.xx.x"
        for i, ch in enumerate(pat):
            if ch == "x":
                s.note("comp", "chug", r, bar * 4 + i * 0.25, 0.25, 0.5, pan=0.3, gate=0.7)
    add_pad(s, prog, "strings", center=62, vel=0.2)
    add_arp(s, prog, "bell", [0, 1, 2, 3], 0.25, center=79, vel=0.08, pan=-0.4)
    groove = {"k": "x.x...x.x.x...x.", "s": "....x.......x...", "h": "x.x.x.x.x.x.x.x."}
    fill = {"k": "x.x...x.x.......", "s": "....x.......xxxx", "t": "........xx......", "T": "..........xx....",
            "h": "x.x.x.x........."}
    for bar in range(16):
        s.drums("drums", fill if bar % 4 == 3 else groove, bar, vel=0.6, pan_map={"h": 0.3, "t": 0.25, "T": -0.25})
        if bar % 4 == 0:
            s.drums("drums", {"c": "x...............", "p": "x..............."}, bar, vel=0.5)
    mix = {"lead": 1.0, "lead2": 0.8, "bass": 1.0, "comp": 0.65, "pad": 0.9, "arp": 0.7, "drums": 0.85}
    send = {"lead": 0.3, "lead2": 0.25, "pad": 0.45, "arp": 0.5, "drums": 0.15}
    return s.render(mix, send, reverb_size=1.8)


def track_victory():
    s = Song(bpm=116, bars=16)
    prog = prog_from_bars("C C F G C Am F G C Am Dm G F G C G7")
    s.melody("lead", "brass", " ".join([
        "G4:.333 G4:.333 G4:.334 C5:3", "G4:.333 G4:.333 G4:.334 E5:1 G5:2", "A5:1.5 G5:.5 F5:1 A5:1", "G5:3 r:1",
        "E5:1 G5:1 C6:1.5 B5:.5", "A5:1 E5:1 C5:2", "F5:1 A5:1 C6:1 A5:1", "G5:2 B4:1 D5:1",
        "E5:1 G5:1 C6:1.5 D6:.5", "E6:1.5 D6:.5 C6:1 A5:1", "F5:1 A5:1 D6:1 C6:1", "B5:2 D6:2",
        "C6:2 A5:1 F5:1", "D6:2 B5:1 G5:1", "C6:4", "r:2 D5:.5 E5:.5 F5:1",
    ]), 0, vel=0.42, check_bars=16)
    s.melody("lead2", "lead_soft", " ".join(["r:4"] * 4 + [
        "E5:1 G5:1 C6:1.5 B5:.5", "A5:1 E5:1 C5:2", "F5:1 A5:1 C6:1 A5:1", "G5:2 B4:1 D5:1",
        "E5:1 G5:1 C6:1.5 D6:.5", "E6:1.5 D6:.5 C6:1 A5:1", "F5:1 A5:1 D6:1 C6:1", "B5:2 D6:2",
    ] + ["r:4"] * 4), 0, vel=0.3, transpose=12, check_bars=16)
    add_pad(s, prog, "strings", center=60, vel=0.2)
    add_bass(s, prog, "half", "bass_tri", vel=0.6)
    add_arp(s, slice_prog(prog, 4, 16), "bell", [0, 1, 2, 3], 0.5, center=76, vel=0.12)
    s.drums("drums", {"p": "x.....x.x......."}, 0, bars=2, vel=0.7)
    s.drums("drums", {"p": "x.......x...x...", "s": "........xgxgxxxx"}, 2, bars=1, vel=0.6)
    s.drums("drums", {"s": "xgxgxgxgxxxxxxxx"}, 3, bars=1, vel=0.4)
    march = {"k": "x.......x.......", "s": "....x.g.....x.gg", "h": "x.x.x.x.x.x.x.x."}
    for bar in range(4, 16):
        s.drums("drums", march, bar, vel=0.5, pan_map={"h": 0.3})
    for bar in (0, 4, 12):
        s.drums("drums", {"c": "x..............."}, bar, vel=0.45)
    mix = {"lead": 1.0, "lead2": 0.7, "pad": 0.9, "bass": 0.9, "arp": 0.8, "drums": 0.8}
    send = {"lead": 0.35, "lead2": 0.4, "pad": 0.5, "arp": 0.5, "drums": 0.2}
    return s.render(mix, send, reverb_size=2.2)


def track_game_over():
    s = Song(bpm=66, bars=8)
    prog = prog_from_bars("Am F Dm E Am F E7 Am")
    s.melody("lead", "epiano", " ".join([
        "E5:2 C5:1 A4:1", "A4:1 C5:1 F5:2", "E5:1.5 D5:.5 A4:2", "B4:2 G#4:2",
        "A4:1 C5:1 E5:2", "F5:1.5 E5:.5 C5:2", "D5:1 B4:1 G#4:2", "A4:3 r:1",
    ]), 0, vel=0.6, check_bars=8)
    add_pad(s, prog, "pad", center=57, vel=0.3)
    add_bass(s, prog, "whole", "bass_tri", vel=0.4)
    mix = {"lead": 1.0, "pad": 0.9, "bass": 0.8}
    send = {"lead": 0.55, "pad": 0.6, "bass": 0.2}
    return s.render(mix, send, reverb_size=3.5)


def jingle_battle_win():
    """Short non-looping fanfare after winning a battle."""
    s = Song(bpm=140, bars=3)
    s.melody("lead", "lead_square", "C5:.333 E5:.333 G5:.334 C6:.333 G5:.333 C6:.334 E6:2", 0, vel=0.45)
    s.melody("lead", "lead_square", "D6:.5 E6:.5 F6:.5 D6:.5 G6:6", 1, vel=0.45)
    for m, start, beats in ((48, 0, 4), (55, 4, 1), (48, 5, 7)):
        s.note("bass", "bass_tri", m, start, beats, 0.6)
    for chord_start, chord in ((0, [60, 64, 67]), (4, [62, 65, 71]), (5, [60, 64, 67, 72])):
        for m in chord:
            s.note("pad", "brass", m, chord_start, 1 if chord_start == 4 else (4 if chord_start == 0 else 7), 0.18)
    s.drums("drums", {"s": "xgxgxxxx........", "c": "................"}, 0, vel=0.45)
    s.drums("drums", {"c": "....x...........", "p": "....x..........."}, 1, vel=0.55)
    mix = {"lead": 1.0, "bass": 0.9, "pad": 0.9, "drums": 0.8}
    send = {"lead": 0.3, "pad": 0.4, "drums": 0.2}
    # not a loop: render with the tail appended instead of wrapped
    total_len = s.length + s.tail
    out = np.zeros((total_len, 2))
    rev_in = np.zeros_like(out)
    for name, buf in s.buses.items():
        out += buf * mix.get(name, 1.0)
        rev_in += buf * mix.get(name, 1.0) * send.get(name, 0.0)
    out += reverb(rev_in, 1.8)
    fade = int(0.5 * SR)
    out[-fade:] *= np.linspace(1, 0, fade)[:, None]
    return out


TRACKS = {
    "title": track_title, "village": track_village, "wilds": track_wilds, "house": track_house,
    "battle": track_battle, "boss": track_boss, "victory": track_victory, "game_over": track_game_over,
    "battle_win": jingle_battle_win,
}

if __name__ == "__main__":
    out_dir = sys.argv[1]
    only = sys.argv[2:] or list(TRACKS)
    os.makedirs(out_dir, exist_ok=True)
    for name in only:
        audio = master(TRACKS[name]())
        path = os.path.join(out_dir, name + ".ogg")
        data = audio.astype(np.float32)
        with sf.SoundFile(path, "w", SR, 2, format="OGG", subtype="VORBIS", compression_level=0.35) as f:
            for i in range(0, len(data), 8192):
                f.write(data[i:i + 8192])
        sf.write(os.path.join(out_dir, name + ".wav"), audio.astype(np.float32), SR)
        rms = np.sqrt(np.mean(audio ** 2))
        print(f"{name:10s} {len(audio)/SR:6.1f}s  rms={20*np.log10(rms):6.1f} dBFS  {os.path.getsize(path)//1024} KiB")
