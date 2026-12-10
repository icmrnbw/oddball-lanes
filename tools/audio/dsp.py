"""Small DSP kit for Oddball Lanes audio: oscillators, envelopes, filters,
effects and OGG export. Everything is synthesized, no samples.
Used by sfx.py and music.py (run them from the project root)."""
import os
import subprocess
import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
rng = np.random.default_rng(1207)


def n_of(d):
    return max(1, int(round(d * SR)))


def T(d):
    return np.arange(n_of(d)) / SR


def glide(f0, f1, d, curve="exp"):
    """Frequency array moving from f0 to f1 over d seconds."""
    u = T(d) / d
    if curve == "exp":
        return f0 * (f1 / f0) ** u
    return f0 + (f1 - f0) * u


def osc(f, d=None, wave="sine", ph0=0.0, os_=4):
    """Oscillator; f is a number or a per-sample array. Square/saw/pulse are
    rendered 4x oversampled and decimated to keep aliasing down."""
    if np.isscalar(f):
        f = np.full(n_of(d), float(f))
    if wave in ("sine", "tri"):
        ph = np.cumsum(f) / SR + ph0
        if wave == "sine":
            return np.sin(2 * np.pi * ph)
        return 2 * np.abs(2 * (ph % 1) - 1) - 1
    fu = np.repeat(f, os_)
    ph = np.cumsum(fu) / (SR * os_) + ph0
    if wave == "saw":
        y = 2 * (ph % 1) - 1
    elif wave == "square":
        y = np.where(ph % 1 < 0.5, 1.0, -1.0)
    elif wave == "pulse":
        y = np.where(ph % 1 < 0.25, 1.0, -1.0)
    else:
        raise ValueError(wave)
    return signal.resample_poly(y, 1, os_)[: len(f)]


def noise(d):
    return rng.uniform(-1, 1, n_of(d))


def env_exp(d, tau, att=0.002):
    t = T(d)
    e = np.exp(-t / tau)
    if att > 0:
        e *= np.minimum(1.0, t / att)
    return e


def env_ad(d, att, pw=2.0):
    """Quick attack, then a power-curve fall to zero at d."""
    t = T(d)
    u = t / d
    return np.minimum(1.0, t / max(att, 1e-4)) * (1 - u) ** pw


def adsr(d, a, dc, s, r):
    n = n_of(d)
    t = np.arange(n) / SR
    e = np.where(t < a, t / max(a, 1e-4), s + (1 - s) * np.exp(-(t - a) / max(dc, 1e-4)))
    rel = n_of(r)
    if rel < n:
        e[-rel:] *= np.linspace(1, 0, rel) ** 1.5
    return e


def fade(x, a=0.002, r=0.01):
    x = x.copy()
    na, nr = min(len(x), n_of(a)), min(len(x), n_of(r))
    x[:na] *= np.linspace(0, 1, na)
    x[len(x) - nr:] *= np.linspace(1, 0, nr)
    return x


def _ba(kind, fc, order=2):
    nyq = SR / 2
    if kind == "band":
        lo, hi = fc
        return signal.butter(order, [max(lo, 10) / nyq, min(hi, nyq * 0.95) / nyq], "band")
    return signal.butter(order, min(max(fc, 10), nyq * 0.95) / nyq, kind)


def lp(x, fc, order=2):
    return signal.lfilter(*_ba("low", fc, order), x)


def hp(x, fc, order=2):
    return signal.lfilter(*_ba("high", fc, order), x)


def bp(x, lo, hi, order=2):
    return signal.lfilter(*_ba("band", (lo, hi), order), x)


def svf(x, fc, q=0.8, mode="lp"):
    """State-variable filter with a moving cutoff (fc: number or array)."""
    fc = np.broadcast_to(np.asarray(fc, float), x.shape)
    g = np.tan(np.pi * np.clip(fc, 20, SR * 0.45) / SR)
    k = 1.0 / q
    a1 = 1 / (1 + g * (g + k))
    a2 = g * a1
    a3 = g * a2
    y = np.empty_like(x)
    ic1 = ic2 = 0.0
    m = {"lp": 0, "bp": 1, "hp": 2}[mode]
    for i in range(len(x)):
        v3 = x[i] - ic2
        v1 = a1[i] * ic1 + a2[i] * v3
        v2 = ic2 + a2[i] * ic1 + a3[i] * v3
        ic1 = 2 * v1 - ic1
        ic2 = 2 * v2 - ic2
        y[i] = v2 if m == 0 else (v1 if m == 1 else x[i] - k * v1 - v2)
    return y


def drive(x, g):
    return np.tanh(x * g) / np.tanh(g)


def mix(*parts):
    """Sum signals of different lengths; parts are arrays or (array, offset_s)."""
    items = [(p, 0.0) if isinstance(p, np.ndarray) else p for p in parts]
    n = max(len(a) + int(round(o * SR)) for a, o in items if len(a))
    out = np.zeros(n)
    for a, o in items:
        s = int(round(o * SR))
        out[s:s + len(a)] += a
    return out


def ir(d=1.2, decay=0.35, tone=5000, seed=0):
    r = np.random.default_rng(seed)
    t = T(d)
    h = r.uniform(-1, 1, len(t)) * np.exp(-t / decay)
    h = lp(h, tone)
    h[: n_of(0.004)] *= np.linspace(0, 1, n_of(0.004))
    return h / np.sqrt(np.sum(h ** 2))


def reverb(x, wet=0.2, d=1.2, decay=0.35, tone=5000):
    y = signal.fftconvolve(x, ir(d, decay, tone))[: len(x) + n_of(d)]
    out = np.zeros(len(y))
    out[: len(x)] += x * (1 - wet * 0.5)
    return out + y * wet


def echo(x, delay, fb=0.35, wet=0.3, n=4, tone=3500):
    out = np.zeros(len(x) + n_of(delay) * n)
    out[: len(x)] += x
    tap = x
    for i in range(1, n + 1):
        tap = lp(tap, tone) * fb if i > 1 else lp(tap, tone) * wet
        s = n_of(delay) * i
        out[s:s + len(tap)] += tap
    return out


def bell(f, d, tau=0.4, ratio=3.5, index=2.0, itau=0.15):
    """FM bell/chime: carrier f, modulator f*ratio with a decaying index."""
    t = T(d)
    mod = np.sin(2 * np.pi * f * ratio * t) * index * np.exp(-t / itau)
    return np.sin(2 * np.pi * f * t + mod) * env_exp(d, tau, 0.001)


def partials(fs, amps, taus, d):
    t = T(d)
    y = np.zeros(len(t))
    for f, a, tau in zip(fs, amps, taus):
        y += a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / tau)
    return y


def norm(x, peak):
    m = np.max(np.abs(x))
    return x if m == 0 else x / m * peak


def write_ogg(x, path, q=5):
    """x: mono (n,) or stereo (n, 2) float. Writes 16-bit WAV, encodes Vorbis."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path[:-4] + ".tmp.wav"
    pcm = np.clip(x, -1, 1)
    wavfile.write(tmp, SR, (pcm * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", tmp, "-c:a", "libvorbis", "-q:a", str(q), path], check=True)
    os.remove(tmp)


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


NOTE = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def nm(s):
    """'C4', 'F#3' -> midi number."""
    name, octv = (s[:2], s[2:]) if len(s) > 2 and s[1] in "#b" else (s[:1], s[1:])
    return NOTE[name] + 12 * (int(octv) + 1)


def hz(s):
    return midi(nm(s))
