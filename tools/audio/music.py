"""Synthesizes the two music loops of Oddball Lanes into audio/music_<name>.ogg.
Run from the project root:  python3 tools/audio/music.py [menu|battle]
Both loops are seamless: the reverb and delay tails are folded onto the start."""
import sys
import os
import numpy as np
from scipy import signal
sys.path.insert(0, os.path.dirname(__file__))
from dsp import *  # noqa: E402,F401,F403

rnd = np.random.default_rng(42)


class Song:
    def __init__(self, bpm, bars, swing=0.0, tail=4.5):
        self.s16 = 60.0 / bpm / 4
        self.swing = swing
        self.L = n_of(bars * 16 * self.s16)
        self.N = self.L + n_of(tail)
        self.dry = np.zeros((self.N, 2))
        self.rev = np.zeros((self.N, 2))
        self.dly = np.zeros(self.N)

    def sec(self, bar, step):
        st = bar * 16 + step
        return st * self.s16 + (self.swing * self.s16 if int(round(step * 2)) % 2 == 0 and int(step) % 2 == 1 else 0.0)

    def dur(self, steps):
        return steps * self.s16

    def add(self, x, bar, step, pan=0.0, gain=1.0, rev=0.0, dly=0.0):
        s = int(round(self.sec(bar, step) * SR)) % self.L
        x = x * gain
        e = min(self.N, s + len(x))
        x = x[: e - s]
        lg, rg = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        self.dry[s:e, 0] += x * lg
        self.dry[s:e, 1] += x * rg
        if rev:
            self.rev[s:e, 0] += x * lg * rev
            self.rev[s:e, 1] += x * rg * rev
        if dly:
            self.dly[s:e] += x * dly

    def render(self, rev_d=2.2, rev_decay=0.45, dly_steps=3, fb=0.38, peak=0.9):
        out = self.dry.copy()
        for ch in range(2):
            out[:, ch] += signal.fftconvolve(self.rev[:, ch], ir(rev_d, rev_decay, 6500, seed=ch + 1))[: self.N]
        # ping-pong delay, dotted eighths by default
        dn = n_of(self.dur(dly_steps))
        tap = self.dly
        for k in range(1, 7):
            tap = lp(tap, 3200) * (fb if k > 1 else 0.9)
            s = dn * k
            if s >= self.N:
                break
            out[s:, (k + 1) % 2] += tap[: self.N - s]
        # fold the tail onto the start so the loop is seamless
        L = self.L
        tail = out[L:]
        out = out[:L].copy()
        out[: len(tail)] += tail[:L]
        for ch in range(2):
            out[:, ch] = hp(out[:, ch], 38) + bp(out[:, ch], 1800, 5000) * 0.35
        out = out / np.max(np.abs(out)) * peak
        return np.tanh(out * 1.15) / np.tanh(1.15)


# ------------------------------------------------------------------ instruments
def kick(v=1.0):
    d = 0.42
    f = 48 + 115 * np.exp(-T(d) / 0.028)
    body = osc(f) * env_exp(d, 0.12, 0.001)
    click = hp(noise(0.006), 2000) * env_exp(0.006, 0.0015) * 0.5
    return drive(mix(body, click), 1.6) * v


def snare(v=1.0):
    d = 0.26
    tone = osc(glide(215, 165, 0.12)) * env_exp(0.12, 0.045, 0.001) * 0.55
    nz = bp(noise(d), 1200, 9000) * env_exp(d, 0.07, 0.001)
    return mix(tone, nz) * v


def clap(v=1.0):
    hits = [(bp(noise(0.02), 900, 4500) * env_exp(0.02, 0.004), o) for o in (0.0, 0.009, 0.019)]
    tail = bp(noise(0.22), 900, 4500) * env_exp(0.22, 0.06) * 0.7
    return mix(*hits, (tail, 0.025)) * v


def hat(v=1.0, open_=False):
    d = 0.3 if open_ else 0.07
    return hp(hp(noise(d), 7000), 7000) * env_exp(d, 0.1 if open_ else 0.018, 0.0005) * v


def crash(v=1.0):
    d = 2.2
    return hp(hp(noise(d), 4500), 4500) * env_exp(d, 0.65, 0.001) * v


def shaker(v=1.0):
    d = 0.08
    return bp(noise(d), 5000, 12000) * env_ad(d, 0.02, 2.0) * v


def filt_env(x, hi, lo, tau):
    """Cheap filter envelope: crossfade a bright and a dark copy."""
    e = np.exp(-T(len(x) / SR) / tau)[: len(x)]
    return lp(x, hi) * e + lp(x, lo) * (1 - e)


def bass_funk(f, d):
    x = osc(f, d, "saw") * 0.5 + osc(f, d, "square") * 0.25 + osc(f / 2, d) * 0.25
    return drive(filt_env(x, 2600, 380, 0.07), 1.4) * adsr(d, 0.004, 0.12, 0.65, 0.03)


def bass_drive(f, d):
    x = osc(f, d, "saw") * 0.5 + osc(f * 1.005, d, "saw") * 0.35 + osc(f / 2, d) * 0.22
    return drive(filt_env(x, 2200, 700, 0.05), 2.2) * adsr(d, 0.003, 0.1, 0.7, 0.025)


def epiano(f, d):
    t = T(d)
    idx = 1.6 * np.exp(-t / 0.22) + 0.25
    car = np.sin(2 * np.pi * f * t + np.sin(2 * np.pi * f * t) * idx)
    tine = np.sin(2 * np.pi * f * 7.0 * t) * np.exp(-t / 0.03) * 0.12
    trem = 1 + 0.12 * np.sin(2 * np.pi * 4.5 * t)
    return (car + tine) * trem * adsr(d, 0.003, 0.6, 0.4, 0.09)


def lead_sq(f, d):
    t = T(d)
    vib = 1 + 0.007 * np.sin(2 * np.pi * 5.6 * t) * np.clip((t - 0.12) / 0.2, 0, 1)
    x = osc(f * vib, None, "square") * 0.45 + osc(f * vib * 1.003, None, "pulse") * 0.35
    return lp(x, 3600) * adsr(d, 0.008, 0.18, 0.7, 0.05)


def lead_saw(f, d):
    t = T(d)
    vib = 1 + 0.008 * np.sin(2 * np.pi * 6.0 * t) * np.clip((t - 0.1) / 0.2, 0, 1)
    x = osc(f * vib, None, "saw") * 0.5 + osc(f * vib * 1.006, None, "saw") * 0.4 + osc(f * vib * 0.5, None, "square") * 0.15
    return filt_env(x, 5000, 2600, 0.12) * adsr(d, 0.006, 0.2, 0.75, 0.05)


def arp(f, d):
    return lp(osc(f, d, "pulse") * 0.6 + osc(f, d, "square") * 0.25, 4200) * env_exp(d, 0.07, 0.002)


def pluck_bell(f, d):
    return bell(f, d, 0.35, 3.5, 1.1, 0.06) * 0.6 + bell(f * 2, d, 0.2, 1.0, 0.5, 0.05) * 0.2


def stab(fs, d):
    x = sum(osc(f, d, "saw") + osc(f * 1.006, d, "saw") * 0.7 for f in fs)
    return filt_env(x * 0.25, 4200, 900, 0.06) * adsr(d, 0.004, 0.08, 0.45, 0.04)


def pad(fs, d):
    t = T(d)
    x = sum(osc(f * (1 + 0.002 * np.sin(2 * np.pi * 0.3 * t + i)), None, "saw") * 0.5 for i, f in enumerate(fs))
    return lp(x * 0.3, 1800) * adsr(d, 0.25, 0.5, 0.8, 0.3)


def notes(s):
    """'E5:0:3 G5:3:1' -> [(hz, step, len)]"""
    out = []
    for tok in s.split():
        n, st, ln = tok.split(":")
        out.append((hz(n), float(st), float(ln)))
    return out


# ------------------------------------------------------------------ menu theme
def menu():
    S = Song(100, 16, swing=0.14)
    CH = {"Cmaj7": ["C4", "E4", "G4", "B4"], "Am7": ["C4", "E4", "G4", "A4"], "Fmaj7": ["C4", "E4", "F4", "A4"],
          "G7": ["B3", "D4", "F4", "G4"], "Dm7": ["C4", "D4", "F4", "A4"], "Em7": ["B3", "D4", "E4", "G4"]}
    ROOT = {"Cmaj7": "C3", "Am7": "A2", "Fmaj7": "F2", "G7": "G2", "Dm7": "D3", "Em7": "E2"}
    prog = ["Cmaj7", "Am7", "Fmaj7", "G7", "Cmaj7", "Am7", "Dm7", "G7",
            "Fmaj7", "Em7", "Dm7", "Cmaj7", "Fmaj7", "Em7", "Dm7", "G7"]
    for b, ch in enumerate(prog):
        r = hz(ROOT[ch])
        nxt = hz(ROOT[prog[(b + 1) % 16]])
        # drums
        S.add(kick(0.75), b, 0)
        S.add(kick(0.62), b, 8)
        if b % 2 == 1: S.add(kick(0.42), b, 10)
        for st in (4, 12):
            S.add(clap(0.55), b, st, rev=0.18)
            S.add(snare(0.3), b, st, rev=0.1)
        for st in range(0, 16, 2):
            S.add(hat(0.3 if st % 4 == 2 else 0.2), b, st, pan=0.25, rev=0.04)
        if b >= 8:
            for st in range(1, 16, 2):
                S.add(shaker(0.14 + 0.05 * rnd.random()), b, st, pan=-0.3)
        S.add(hat(0.2, True), b, 14, pan=0.25, rev=0.06)
        if b in (7, 15):
            for st in (13, 14, 15): S.add(snare(0.25 + 0.08 * (st - 13)), b, st, rev=0.1)
        if b in (0, 8): S.add(crash(0.32), b, 0, pan=-0.2, rev=0.1)
        # bass: funky, with an approach note into the next chord
        for st, kind, ln in [(0, "R", 3), (3, "R", 1), (6, "O", 2), (8, "R", 2), (10, "5", 1), (12, "R", 2), (14, "A", 2)]:
            f = {"R": r, "O": r * 2, "5": r * 1.5, "A": nxt * 2 ** (-1 / 12)}[kind]
            S.add(bass_funk(f, S.dur(ln) * 0.85), b, st, gain=0.62)
        # electric piano comping
        hits = [(0, 5), (10, 4)] if b < 8 else [(0, 4), (6, 2), (10, 4)]
        for st, ln in hits:
            for i, n in enumerate(CH[ch]):
                S.add(epiano(hz(n), S.dur(ln) + 0.1), b, st, pan=-0.35 + i * 0.2, gain=0.19, rev=0.25)
        # bell arpeggio over the intro
        if b < 4:
            tones = [hz(n) * 2 for n in CH[ch]]
            for k in range(8):
                S.add(pluck_bell(tones[k % 4] * (2 if k >= 4 else 1), 0.6), b, k * 2, pan=0.4 if k % 2 else -0.1, gain=0.1, rev=0.3, dly=0.25)
    lead = {
        3: "G4:8:2 A4:10:2 B4:12:2 D5:14:2",
        4: "E5:0:3 G5:3:1 A5:4:2 G5:6:2 E5:8:4 D5:12:2 C5:14:2",
        5: "E5:0:6 C5:6:2 D5:8:2 E5:10:2 G5:12:4",
        6: "A5:0:3 G5:3:1 F5:4:2 E5:6:2 D5:8:4 F5:12:2 E5:14:2",
        7: "D5:0:6 G4:6:2 B4:8:2 D5:10:2 F5:12:4",
        8: "E5:0:2 F5:2:2 A5:4:4 C6:8:6 A5:14:2",
        9: "B5:0:4 G5:4:2 E5:6:2 G5:8:4 A5:12:2 G5:14:2",
        10: "F5:0:2 E5:2:2 D5:4:4 A5:8:4 F5:12:4",
        11: "E5:0:8 D5:8:2 C5:10:2 D5:12:2 E5:14:2",
        12: "A5:0:2 G5:2:2 A5:4:2 C6:6:6 A5:12:2 G5:14:2",
        13: "G5:0:4 E5:4:2 D5:6:2 E5:8:4 G5:12:4",
        14: "F5:0:2 A5:2:2 D6:4:4 C6:8:2 A5:10:2 F5:12:4",
        15: "G5:0:6 F5:6:2 D5:8:2 B4:10:2 G4:12:4",
    }
    for b, s in lead.items():
        for f, st, ln in notes(s):
            S.add(lead_sq(f, S.dur(ln) * 0.92), b, st, pan=0.12, gain=0.27, rev=0.16, dly=0.3)
    return S.render(rev_d=2.4, rev_decay=0.5, dly_steps=3, fb=0.35)


# ------------------------------------------------------------------ battle theme
def battle():
    S = Song(132, 24)
    CH = {"Am": ["A3", "C4", "E4"], "F": ["A3", "C4", "F4"], "G": ["B3", "D4", "G4"], "E": ["B3", "E4", "G#4"],
          "C": ["C4", "E4", "G4"], "Dm": ["A3", "D4", "F4"], "E7": ["B3", "D4", "G#4"]}
    ROOT = {"Am": "A2", "F": "F2", "G": "G2", "E": "E2", "C": "C3", "Dm": "D3", "E7": "E2"}
    prog = ["Am", "Am", "F", "G", "Am", "Am", "F", "E",
            "F", "G", "Am", "C", "F", "G", "E", "E7",
            "Dm", "Am", "F", "C", "Dm", "Am", "E", "E"]
    for b, ch in enumerate(prog):
        r = hz(ROOT[ch])
        sec = b // 8
        build = b == 23
        # drums: four on the floor, backbeat, offbeat open hats
        for st in ((0, 8) if build else (0, 4, 8, 12)):
            S.add(kick(0.8), b, st)
        for st in (4, 12):
            if not (build and st == 12):
                S.add(snare(0.62), b, st, rev=0.14)
                S.add(clap(0.25), b, st, rev=0.1)
        for st in range(16):
            S.add(hat(0.2 if st % 2 == 0 else 0.11), b, st, pan=0.3, rev=0.03)
        if sec < 2:
            for st in (2, 6, 10, 14): S.add(hat(0.17, True), b, st, pan=-0.25, rev=0.05)
        if b in (7, 15):
            for st in (12, 13, 14, 15): S.add(snare(0.35 + 0.08 * (st - 12)), b, st, rev=0.12)
        if build:
            for st in range(8, 16): S.add(snare(0.22 + 0.06 * (st - 8)), b, st, rev=0.12)
            riser = svf(noise(S.dur(8)), glide(400, 6000, S.dur(8)), q=1.5, mode="bp") * np.linspace(0, 1, n_of(S.dur(8))) ** 2
            S.add(riser, b, 8, gain=0.3, rev=0.2)
        if b in (0, 8, 16): S.add(crash(0.4), b, 0, pan=0.2, rev=0.12)
        # bass: driving eighths
        for st, kind in [(0, "R"), (2, "R"), (4, "O"), (6, "R"), (8, "R"), (10, "R"), (12, "O"), (14, "5")]:
            f = {"R": r, "O": r * 2, "5": r * 1.5}[kind]
            S.add(bass_drive(f, S.dur(2) * 0.8), b, st, gain=0.4)
        # chiptune arpeggio in sixteenths
        tones = [hz(n) * 2 for n in CH[ch]]
        seq = [tones[0], tones[1], tones[2], tones[0] * 2, tones[2], tones[1]]
        for st in range(16):
            S.add(arp(seq[st % 6], S.dur(1) * 1.6), b, st, pan=-0.35 if st % 2 else 0.35, gain=0.15 if sec == 1 else 0.2, rev=0.12)
        # chords: punchy stabs, a pad in the last section
        if sec == 2:
            if b % 2 == 0:
                S.add(pad([hz(n) for n in CH[ch]] + [hz(CH[ch][0]) * 2], S.dur(32) * 0.98), b, 0, gain=0.2, rev=0.3)
        else:
            for st in (0, 3, 6):
                S.add(stab([hz(n) for n in CH[ch]], S.dur(2)), b, st, pan=-0.15, gain=0.27, rev=0.15)
    lead = {
        4: "E5:0:2 A5:2:2 C6:4:2 B5:6:2 A5:8:4 E5:12:4",
        5: "G5:0:2 A5:2:2 G5:4:2 E5:6:2 D5:8:4 E5:12:4",
        6: "F5:0:2 A5:2:2 C6:4:4 A5:8:8",
        7: "G#5:0:4 B5:4:4 E5:8:8",
        8: "A5:0:4 C6:4:4 B5:8:2 A5:10:2 G5:12:4",
        9: "G5:0:2 A5:2:2 B5:4:4 D6:8:6 B5:14:2",
        10: "C6:0:4 B5:4:2 A5:6:2 E5:8:8",
        11: "G5:0:4 E5:4:2 G5:6:2 C6:8:4 E6:12:4",
        12: "D6:0:4 C6:4:4 A5:8:4 C6:12:4",
        13: "B5:0:4 D6:4:4 G5:8:4 B5:12:4",
        14: "G#5:0:4 B5:4:4 E6:8:8",
        15: "D6:0:4 B5:4:4 G#5:8:4 E5:12:4",
        20: "D5:0:2 F5:2:2 A5:4:2 D6:6:2 C6:8:4 A5:12:4",
        21: "E5:0:2 A5:2:2 C6:4:4 B5:8:4 A5:12:4",
        22: "G#5:0:4 B5:4:4 D6:8:4 E6:12:4",
    }
    for b, s in lead.items():
        for f, st, ln in notes(s):
            S.add(lead_saw(f, S.dur(ln) * 0.92), b, st, pan=0.1, gain=0.23, rev=0.14, dly=0.25)
    return S.render(rev_d=1.8, rev_decay=0.35, dly_steps=3, fb=0.3)


if __name__ == "__main__":
    which = sys.argv[1:] or ["menu", "battle"]
    for w in which:
        x = {"menu": menu, "battle": battle}[w]()
        path = os.path.join("audio", "music_%s.ogg" % w)
        write_ogg(x, path, 4)
        print(w, "%.1fs" % (len(x) / SR), os.path.getsize(path) // 1024, "KB")
