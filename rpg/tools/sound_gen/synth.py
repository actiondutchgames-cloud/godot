"""Small sound-synthesis toolkit for build_sounds.py, in the spirit of sfxr: oscillators, noise,
envelopes, pitch sweeps, filters and a WAV writer. Everything works on numpy float arrays at
RATE samples per second, values roughly in -1..1.

Filtering is done in the frequency domain (fft_filter), which wraps around the end of the
array: for a loop that is exactly what's wanted (the loop joins with no seam). For one-shots,
pad first (one_shot_filter) so the tail doesn't wrap onto the start.
"""
import struct
import wave
from pathlib import Path

import numpy as np

RATE = 44100


def rng(seed):
    """A random generator; every sound has its own seed so rebuilding gives the same file."""
    return np.random.default_rng(seed)


def samples(seconds):
    return max(1, int(round(seconds * RATE)))


def times(seconds):
    return np.arange(samples(seconds)) / RATE


# --- Oscillators -------------------------------------------------------------------------------

def phase_of(freq, n=None):
    """Running phase (in cycles) of a frequency that may change every sample."""
    freq = np.broadcast_to(np.asarray(freq, dtype=float), (n,) if n else np.shape(freq))
    return np.cumsum(freq) / RATE


def sine(freq, seconds=None, n=None):
    n = n or (samples(seconds) if seconds is not None else None)
    return np.sin(2 * np.pi * phase_of(freq, n))


def saw(freq, seconds=None, n=None):
    n = n or (samples(seconds) if seconds is not None else None)
    p = phase_of(freq, n)
    return 2.0 * (p - np.floor(p + 0.5))


def square(freq, seconds=None, n=None, duty=0.5):
    n = n or (samples(seconds) if seconds is not None else None)
    p = phase_of(freq, n) % 1.0
    return np.where(p < duty, 1.0, -1.0)


def triangle(freq, seconds=None, n=None):
    return 2.0 * np.abs(saw(freq, seconds, n)) - 1.0


def sweep(start, end, seconds, curve=1.0):
    """A frequency (or any value) moving from start to end; curve > 1 moves late, < 1 early."""
    x = np.linspace(0.0, 1.0, samples(seconds)) ** curve
    return start + (end - start) * x


def exp_sweep(start, end, seconds):
    """A frequency moving from start to end evenly in pitch (exponentially)."""
    return start * (end / start) ** np.linspace(0.0, 1.0, samples(seconds))


# --- Noise -------------------------------------------------------------------------------------

def white(seconds, r):
    return r.uniform(-1.0, 1.0, samples(seconds))


def colored(seconds, r, slope_db_per_octave):
    """Noise whose loudness falls by slope dB per octave: -3 pink, -6 brown. Loops seamlessly."""
    n = samples(seconds)
    spectrum = np.fft.rfft(r.normal(0.0, 1.0, n))
    f = np.fft.rfftfreq(n, 1.0 / RATE)
    f[0] = f[1]
    spectrum *= (f / 1000.0) ** (slope_db_per_octave / 6.0206)
    out = np.fft.irfft(spectrum, n)
    return out / (np.max(np.abs(out)) + 1e-9)


# --- Envelopes ---------------------------------------------------------------------------------

def adsr(seconds, attack, decay, sustain, release):
    """Attack/decay/sustain/release envelope filling seconds (release at the end)."""
    n = samples(seconds)
    a, d, r_ = samples(attack), samples(decay), samples(release)
    s = max(0, n - a - d - r_)
    env = np.concatenate([
        np.linspace(0.0, 1.0, a, endpoint=False),
        np.linspace(1.0, sustain, d, endpoint=False),
        np.full(s, sustain),
        np.linspace(sustain, 0.0, r_),
    ])
    return fit(env, n)


def decay(seconds, half_life, attack=0.002):
    """Quick attack then exponential decay: halves every half_life seconds."""
    t = times(seconds)
    env = 0.5 ** (t / half_life)
    a = samples(attack)
    env[:a] *= np.linspace(0.0, 1.0, a)
    return env


def swell(seconds, peak_at=0.5, power=2.0):
    """Rises from silence to a peak (as a share of the length) and falls back: a gust."""
    x = np.linspace(0.0, 1.0, samples(seconds))
    up = np.clip(x / peak_at, 0, 1)
    down = np.clip((1 - x) / (1 - peak_at), 0, 1)
    return (np.sin(np.minimum(up, down) * np.pi / 2)) ** power


def fade_edges(x, fade_in=0.003, fade_out=0.01):
    """Short fades so a one-shot never starts or ends with a click."""
    x = x.copy()
    a, b = min(samples(fade_in), len(x)), min(samples(fade_out), len(x))
    x[:a] *= np.linspace(0.0, 1.0, a)
    x[len(x) - b:] *= np.linspace(1.0, 0.0, b)
    return x


# --- Filters -----------------------------------------------------------------------------------

def _response(f, kind, cutoff, high=None, q=0.7, order=2):
    f = np.maximum(f, 1e-3)
    if kind == "low":
        return 1.0 / np.sqrt(1.0 + (f / cutoff) ** (2 * order))
    if kind == "high":
        return 1.0 / np.sqrt(1.0 + (cutoff / f) ** (2 * order))
    if kind == "band":
        # Band from cutoff to high, smooth edges.
        return _response(f, "high", cutoff, order=order) * _response(f, "low", high, order=order)
    if kind == "peak":
        # Resonant bump at cutoff, width set by q.
        return 1.0 / (1.0 + ((f - cutoff) / (cutoff / (2 * q))) ** 2)
    raise ValueError(kind)


def fft_filter(x, kind, cutoff, high=None, q=0.7, order=2):
    """Zero-phase filter in the frequency domain. Wraps around: right for loops."""
    spectrum = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / RATE)
    return np.fft.irfft(spectrum * _response(f, kind, cutoff, high, q, order), len(x))


def one_shot_filter(x, kind, cutoff, high=None, q=0.7, order=2, tail=0.25):
    """fft_filter for one-shots: pads with silence so nothing wraps from the end to the start."""
    pad = samples(tail)
    y = fft_filter(np.concatenate([x, np.zeros(pad)]), kind, cutoff, high, q, order)
    return y[:len(x)]


def formants(x, peaks):
    """Sum of resonant bumps [(freq, q, gain), ...]: vowels and body resonances."""
    out = np.zeros_like(x)
    for freq, q, gain in peaks:
        out += gain * one_shot_filter(x, "peak", freq, q=q)
    return out


def lowpass_sweep(x, start, end, steps=24):
    """A low-pass whose cutoff moves from start to end over the sound (done in short pieces)."""
    n = len(x)
    out = np.zeros(n)
    edges = np.linspace(0, n, steps + 1).astype(int)
    cutoffs = np.geomspace(start, end, steps)
    window_pad = samples(0.02)
    for i in range(steps):
        a, b = edges[i], edges[i + 1]
        lo, hi = max(0, a - window_pad), min(n, b + window_pad)
        piece = one_shot_filter(x[lo:hi], "low", cutoffs[i], tail=0.02)
        out[a:b] = piece[a - lo:b - lo]
    return out


# --- Building blocks ---------------------------------------------------------------------------

def place(track, sound, at_seconds, gain=1.0, wrap=False):
    """Adds sound into track starting at at_seconds. wrap: spill past the end onto the start
    (for loops)."""
    start = samples(at_seconds) if at_seconds > 0 else 0
    n = len(track)
    if wrap:
        idx = (start + np.arange(len(sound))) % n
        np.add.at(track, idx, sound * gain)
        return track
    end = min(n, start + len(sound))
    if end > start:
        track[start:end] += sound[:end - start] * gain
    return track


def silence(seconds):
    return np.zeros(samples(seconds))


def fit(x, n):
    if len(x) >= n:
        return x[:n]
    return np.concatenate([x, np.zeros(n - len(x))])


def mix(*parts):
    n = max(len(p) for p in parts)
    return sum(fit(p, n) for p in parts)


def pluck(freq, seconds, r, brightness=0.5, damping=0.996):
    """Karplus-Strong plucked string: a twang. brightness 0-1 (more high end), damping < 1."""
    n = samples(seconds)
    period = max(2, int(round(RATE / freq)))
    buf = r.uniform(-1.0, 1.0, period)
    buf = one_shot_filter(buf, "low", 800 + 9000 * brightness, tail=0.0)
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % period]
        nxt = buf[(i + 1) % period]
        buf[i % period] = damping * 0.5 * (out[i] + nxt)
    return out


def metal(freqs, seconds, half_lives, r, detune=0.003):
    """Struck or scraped metal: inharmonic partials ringing down at their own rates."""
    t = times(seconds)
    out = np.zeros_like(t)
    for f, h in zip(freqs, half_lives):
        f2 = f * (1 + r.uniform(-detune, detune))
        out += np.sin(2 * np.pi * f2 * t + r.uniform(0, 2 * np.pi)) * 0.5 ** (t / h)
    return out / len(freqs)


def knock(freqs, seconds, half_life, r, click=0.4):
    """A hollow wooden knock: a few damped modes plus a short click of noise."""
    out = metal(freqs, seconds, [half_life * (1.0 - 0.15 * i) for i in range(len(freqs))], r, 0.01)
    burst = white(0.006, r) * click
    return place(out, one_shot_filter(burst, "band", 800, 6000), 0.0)


def chirp(f_start, f_end, seconds, r, curve=1.0, wobble=0.0, wobble_rate=30.0):
    """A bird-like pitch glide with an optional fast wobble (vibrato) and a soft envelope."""
    f = sweep(f_start, f_end, seconds, curve)
    if wobble:
        f = f * (1 + wobble * np.sin(2 * np.pi * wobble_rate * times(seconds)))
    env = np.sin(np.linspace(0, np.pi, samples(seconds))) ** 1.5
    return sine(f) * env


def note(midi, seconds, timbre="bell", r=None):
    """A musical note for jingles. midi 69 = A4."""
    f = 440.0 * 2 ** ((midi - 69) / 12)
    t = times(seconds)
    if timbre == "bell":
        out = (np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * f * 2.0 * t) * 0.5 ** (t / 0.15)
               + 0.18 * np.sin(2 * np.pi * f * 3.01 * t) * 0.5 ** (t / 0.08))
        return out * decay(seconds, 0.22, 0.003)
    if timbre == "pluck":
        return (np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * f * 2 * t)) * decay(seconds, 0.09)
    if timbre == "soft":
        return np.sin(2 * np.pi * f * t) * adsr(seconds, 0.01, 0.1, 0.6, seconds * 0.5)
    raise ValueError(timbre)


# --- Output ------------------------------------------------------------------------------------

def normalize(x, peak_db=-3.0):
    peak = np.max(np.abs(x)) + 1e-12
    return x / peak * 10 ** (peak_db / 20)


def normalize_rms(x, rms_db=-20.0, ceiling_db=-1.0):
    """Sets the average loudness (for loops), never letting peaks pass ceiling_db."""
    rms = np.sqrt(np.mean(x ** 2)) + 1e-12
    y = x / rms * 10 ** (rms_db / 20)
    peak = np.max(np.abs(y))
    ceiling = 10 ** (ceiling_db / 20)
    return y * (ceiling / peak) if peak > ceiling else y


def write_wav(path, x, loop=False):
    """Writes 16-bit mono WAV. loop: adds a 'smpl' chunk marking the whole file as a forward
    loop, which Godot's importer reads (its loop mode defaults to Detect From WAV)."""
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    data = (np.clip(x, -1.0, 1.0) * 32767).astype("<i2").tobytes()
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data)
    if loop:
        _add_loop_chunk(path, len(x))


def _add_loop_chunk(path, frame_count):
    raw = bytearray(path.read_bytes())
    smpl = struct.pack(
        "<9I", 0, 0, int(1e9 / RATE), 60, 0, 0, 0, 1, 0,
    ) + struct.pack("<6I", 0, 0, 0, frame_count - 1, 0, 0)
    raw += b"smpl" + struct.pack("<I", len(smpl)) + smpl
    raw[4:8] = struct.pack("<I", len(raw) - 8)
    path.write_bytes(bytes(raw))
