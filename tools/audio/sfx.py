"""Synthesizes every sound effect of Oddball Lanes into audio/<name>.ogg.
Run from the project root:  python3 tools/audio/sfx.py [name ...]
Sfx (scripts/sfx.gd) loads these files by name."""
import sys
import os
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from dsp import *  # noqa: E402,F401,F403

OUT = "audio"
SOUNDS = {}


def sound(peak):
    def reg(fn):
        SOUNDS[fn.__name__[2:]] = (fn, peak)
        return fn
    return reg


def gate(d, step, keep, seed=3):
    """Random on/off pattern (crackle), switched every `step` seconds."""
    r = np.random.default_rng(seed)
    n = n_of(d)
    k = n_of(step)
    g = (r.uniform(0, 1, n // k + 1) < keep).astype(float)
    return np.repeat(g, k)[:n]


def keys(f, d, bright=2600):
    x = osc(f, d, "saw") * 0.35 + osc(f, d, "tri") * 0.65 + osc(f * 2, d, "pulse") * 0.08
    return lp(x, bright) * adsr(d, 0.004, 0.2, 0.35, 0.06)


def brass(f, d, vib=True):
    t = T(d)
    fv = f * (1 + (0.006 * np.sin(2 * np.pi * 5.5 * t) * np.minimum(1, t / 0.25) if vib else 0))
    x = osc(fv, None, "saw") + osc(fv * 1.004, None, "saw") * 0.7 + osc(fv * 0.996, None, "saw") * 0.7
    cut = 500 + 3200 * np.minimum(1, t / 0.06) * (0.6 + 0.4 * np.exp(-t / 0.3))
    return svf(x * 0.3, cut, q=0.9) * adsr(d, 0.025, 0.25, 0.75, 0.09)


def coin_ping(f1=988, f2=1319, gap=0.07, tail=0.35):
    a = (osc(f1, gap + 0.02, "square") * 0.35 + bell(f1, gap + 0.02, 0.2, 2.0, 0.6, 0.05)) * env_ad(gap + 0.02, 0.002, 0.6)
    b = (osc(f2, tail, "square") * 0.3 + bell(f2, tail, 0.25, 2.0, 0.8, 0.08)) * env_exp(tail, 0.11, 0.002)
    return lp(mix(a, (b, gap)), 7000)


def metal(fs, amps, taus, d):
    return partials(fs, amps, taus, d) * np.minimum(1, T(d) / 0.0008)


# ------------------------------------------------------------------ UI
@sound(0.5)
def s_tap():
    d = 0.06
    body = osc(glide(1150, 760, d)) * env_exp(d, 0.016, 0.001)
    click = hp(noise(0.004), 3000) * 0.35
    return mix(body, click)


@sound(0.5)
def s_pick():
    flick = bp(noise(0.035), 2500, 7000) * env_exp(0.035, 0.007)
    tone = osc(glide(620, 1000, 0.09)) * env_exp(0.09, 0.03, 0.002) * 0.6
    return mix(flick * 0.7, tone)


@sound(0.6)
def s_place():
    thump = osc(glide(170, 60, 0.16)) * env_exp(0.16, 0.05, 0.001)
    slap = bp(noise(0.05), 900, 3500) * env_exp(0.05, 0.011)
    return mix(thump, slap * 0.8)


@sound(0.36)
def s_tick():
    wood = metal([1650, 2480, 4100], [1, 0.4, 0.15], [0.025, 0.015, 0.008], 0.07)
    return mix(wood, hp(noise(0.003), 4000) * 0.3)


@sound(0.55)
def s_found():
    a = mix(bell(hz("E5"), 0.5, 0.3, 2.0, 1.2, 0.08), bell(hz("B5"), 0.5, 0.3, 2.0, 1.0, 0.08) * 0.7)
    b = mix(bell(hz("B5"), 0.8, 0.4, 2.0, 1.2, 0.1), bell(hz("E6"), 0.8, 0.4, 2.0, 1.0, 0.1) * 0.8)
    sw = svf(noise(0.3), glide(600, 3000, 0.3), q=1.2, mode="bp") * env_ad(0.3, 0.12, 1.2) * 0.25
    return reverb(mix(sw, (a * 0.6, 0.12), (b * 0.7, 0.24)), 0.2, 1.0, 0.3)


@sound(0.5)
def s_coin():
    return reverb(coin_ping(), 0.12, 0.6, 0.18)


@sound(0.5)
def s_whoosh():
    d = 0.38
    u = T(d) / d
    fc = 500 + 2300 * np.sin(np.pi * u) ** 2
    return svf(noise(d), fc, q=1.3, mode="bp") * np.sin(np.pi * u) ** 1.5


@sound(0.6)
def s_fuse():
    notes = ["C5", "E5", "G5", "C6", "E6"]
    parts = [(bell(hz(n), 0.7, 0.28, 2.0, 1.3, 0.07) * 0.5, i * 0.055) for i, n in enumerate(notes)]
    d = 0.7
    shimmer = hp(hp(noise(d), 6500), 6500) * env_ad(d, 0.15, 2) * (0.5 + 0.5 * np.sin(2 * np.pi * 21 * T(d))) * 0.13
    up = osc(glide(380, 1700, 0.32), None, "tri") * env_ad(0.32, 0.02, 1.5) * 0.18
    return reverb(mix(*parts, (shimmer, 0.08), up), 0.2, 1.0, 0.28)


@sound(0.62)
def s_chest():
    creak = svf(osc(glide(150, 92, 0.32), None, "saw") * 0.5, 850, q=4) * env_ad(0.32, 0.04, 1.0)
    thud = osc(glide(120, 60, 0.15)) * env_exp(0.15, 0.04, 0.001)
    burst = mix(*[(bell(hz(n), 0.9, 0.35, 2.0, 1.4, 0.1) * 0.45, 0.32 + i * 0.05) for i, n in enumerate(["C6", "E6", "G6", "C7"])])
    coins = mix(*[(coin_ping(988 * k, 1319 * k, 0.05, 0.25) * 0.5, 0.42 + i * 0.075) for i, k in enumerate([1, 1.12, 0.95, 1.26, 1.06, 1.34])])
    shimmer = hp(hp(noise(1.0), 6500), 6500) * env_ad(1.0, 0.1, 2.2) * 0.1
    return reverb(mix(creak * 0.7, (thud, 0.3), burst, coins, (shimmer, 0.3)), 0.2, 1.2, 0.3)


@sound(0.72)
def s_arena():
    # new arena: brass fanfare with a timpani roll and a cymbal
    seq = [("G4", 0.0, 0.11), ("G4", 0.13, 0.11), ("G4", 0.26, 0.11), ("C5", 0.4, 0.3), ("E5", 0.72, 0.22), ("G5", 0.96, 0.9)]
    lead = mix(*[(brass(hz(n), dd) * 0.7, o) for n, o, dd in seq])
    low = mix(*[(brass(hz(n), dd) * 0.5, o) for n, o, dd in [("C4", 0.4, 0.3), ("C4", 0.72, 0.22), ("E4", 0.96, 0.9)]])
    timp = mix(*[(osc(glide(98, 80, 0.25)) * env_exp(0.25, 0.12, 0.002) * (0.4 + i * 0.06), i * 0.06) for i in range(6)])
    cym = hp(hp(noise(1.6), 6000), 6000) * env_exp(1.6, 0.35, 0.002) * 0.14
    return reverb(mix(lead, low, (timp * 0.7, 0.55), (cym, 0.96)), 0.22, 1.4, 0.35)


# ------------------------------------------------------------------ round / match
@sound(0.62)
def s_round_win():
    seq = [("G4", 0.0), ("C5", 0.08), ("E5", 0.16), ("G5", 0.24)]
    run = mix(*[(keys(hz(n), 0.2) * 0.6 + bell(hz(n), 0.2, 0.12, 2.0, 0.8, 0.05) * 0.3, o) for n, o in seq])
    chord = mix(*[keys(hz(n), 0.7) * 0.4 for n in ["C5", "E5", "G5", "C6"]])
    spark = bell(hz("G6"), 0.6, 0.25, 2.7, 1.0, 0.06) * 0.2
    return reverb(mix(run, (chord, 0.33), (spark, 0.36)), 0.18, 1.0, 0.3)


@sound(0.6)
def s_round_lose():
    # sad trombone: wah, wah, wah, waaah
    parts = []
    for i, (n, d) in enumerate([("G3", 0.24), ("F#3", 0.24), ("F3", 0.24), ("E3", 0.75)]):
        t = T(d)
        f = hz(n) * (1 + (0.02 * np.sin(2 * np.pi * 6 * t) * np.minimum(1, t / 0.3) if i == 3 else 0 * t))
        x = osc(f, None, "saw") * 0.5 + osc(f * 1.003, None, "saw") * 0.4
        wah = 350 + 1400 * np.sin(np.pi * np.minimum(1, t / min(d, 0.24))) ** 1.5
        parts.append((svf(x, wah, q=2.2) * adsr(d, 0.02, 0.2, 0.8, 0.06), i * 0.26))
    return reverb(mix(*parts), 0.15, 0.9, 0.25)


@sound(0.72)
def s_win():
    seq = [("C5", 0.0, 0.1), ("C5", 0.12, 0.1), ("C5", 0.24, 0.1), ("C5", 0.38, 0.28), ("Ab4", 0.68, 0.24), ("Bb4", 0.94, 0.24), ("C5", 1.2, 0.2), ("Bb4", 1.36, 0.1), ("C5", 1.48, 1.0)]
    lead = mix(*[(brass(hz(n), dd) * 0.7, o) for n, o, dd in seq])
    harm = mix(*[(brass(hz(n), dd) * 0.45, o) for n, o, dd in [("E4", 0.38, 0.28), ("C4", 0.68, 0.24), ("D4", 0.94, 0.24), ("E4", 1.2, 0.26), ("G4", 1.48, 1.0)]])
    bass = mix(*[(osc(hz(n), dd, "tri") * adsr(dd, 0.01, 0.2, 0.7, 0.05) * 0.5, o) for n, o, dd in [("C3", 0.38, 0.28), ("Ab2", 0.68, 0.24), ("Bb2", 0.94, 0.24), ("C3", 1.48, 1.0)]])
    cym = hp(hp(noise(1.8), 6000), 6000) * env_exp(1.8, 0.4, 0.002) * 0.14
    snare = mix(*[(bp(noise(0.08), 900, 5000) * env_exp(0.08, 0.025) * 0.35, i * 0.12) for i in range(3)])
    spark = mix(*[(bell(hz(n), 0.7, 0.3, 2.0, 1.0, 0.08) * 0.2, 1.5 + i * 0.06) for i, n in enumerate(["C6", "E6", "G6", "C7"])])
    return reverb(mix(lead, harm, bass, snare, (cym, 1.48), spark), 0.22, 1.5, 0.38)


@sound(0.6)
def s_lose():
    chords = [(["A3", "C4", "E4"], 0.0, 0.55), (["F3", "A3", "C4"], 0.5, 0.55), (["E3", "G#3", "B3", "D4"], 1.0, 1.1)]
    parts = []
    for ns, o, d in chords:
        for n in ns:
            parts.append((keys(hz(n), d, 1500) * 0.35, o))
    melody = mix(*[(keys(hz(n), d, 2200) * 0.45, o) for n, o, d in [("E5", 0.0, 0.5), ("C5", 0.5, 0.5), ("B4", 1.0, 1.1)]])
    return reverb(mix(*parts, melody), 0.25, 1.4, 0.4, 3500)


# ------------------------------------------------------------------ battle: generic
@sound(0.5)
def s_hit():
    d = 0.12
    body = osc(glide(190, 85, d)) * env_exp(d, 0.033, 0.001)
    crack = lp(noise(0.06), 2800) * env_exp(0.06, 0.011)
    return drive(mix(body, crack * 0.9), 1.5)


@sound(0.6)
def s_hit_heavy():
    d = 0.3
    body = osc(glide(140, 42, d)) * env_exp(d, 0.08, 0.001)
    crunch = lp(noise(0.16), 1400) * env_exp(0.16, 0.04)
    snap = hp(noise(0.02), 2000) * env_exp(0.02, 0.004) * 0.5
    return drive(mix(body * 1.1, crunch, snap), 2.5)


@sound(0.55)
def s_pop():
    bloop = osc(glide(380, 1300, 0.07)) * env_ad(0.07, 0.002, 1.5)
    poof = bp(noise(0.32), 300, 1600) * env_ad(0.32, 0.01, 2.5) * 0.7
    spark = bell(hz("A6"), 0.25, 0.08, 2.7, 1.0, 0.05) * 0.18
    return mix(bloop * 0.8, (poof, 0.03), (spark, 0.04))


@sound(0.65)
def s_boom():
    d = 0.9
    rumble = svf(noise(d), glide(1800, 110, d), q=0.7) * env_exp(d, 0.22, 0.003)
    sub = osc(glide(90, 32, 0.5)) * env_exp(0.5, 0.15, 0.002)
    crack = hp(noise(0.05), 1200) * env_exp(0.05, 0.01) * 0.6
    crackles = bp(noise(d) * gate(d, 0.006, 0.12, 5), 1500, 6000) * env_exp(d, 0.3) * 0.35
    return drive(mix(rumble * 1.1, sub, crack, (crackles, 0.08)), 2.2)


@sound(0.6)
def s_zap():
    d = 0.32
    buzz = bp(osc(glide(190, 95, d), None, "saw"), 200, 4000) * 0.5
    crack = hp(noise(d), 2500) * gate(d, 0.004, 0.45, 9)
    tss = hp(noise(0.05), 5000) * env_exp(0.05, 0.012)
    return lp(drive(mix((buzz + crack * 0.7) * env_exp(d, 0.1, 0.002), tss * 0.6), 1.8), 7000)


# ------------------------------------------------------------------ battle: fighters
@sound(0.55)
def s_baton():          # Патрульный: shock baton
    d = 0.14
    thump = osc(glide(160, 70, 0.12)) * env_exp(0.12, 0.035, 0.001)
    buzz = bp(osc(120, d, "saw"), 300, 3000) * env_exp(d, 0.05) * 0.3
    sizzle = lp(hp(noise(d), 3000), 8000) * gate(d, 0.004, 0.5, 11) * env_exp(d, 0.045) * 0.3
    return drive(mix(thump, buzz, sizzle), 1.8)


@sound(0.6)
def s_slash():          # Ронин: katana
    d = 0.14
    sw = svf(noise(d), glide(1200, 7000, d), q=1.4, mode="bp") * env_ad(d, 0.06, 1.2)
    shing = metal([2350, 3720, 5130, 6800], [0.5, 0.35, 0.25, 0.15], [0.18, 0.12, 0.09, 0.06], 0.35) * 0.35
    return mix(sw, (shing, 0.06))


@sound(0.5)
def s_punch():          # Зомби, Байкер
    thud = osc(glide(130, 55, 0.14)) * env_exp(0.14, 0.04, 0.001)
    slap = bp(noise(0.04), 700, 3000) * env_exp(0.04, 0.01) * 0.9
    return drive(mix(thud, slap), 2.0)


@sound(0.55)
def s_clang():          # Робот-автомат
    ring = metal([523, 1167, 1741, 2633, 3550], [1, 0.6, 0.45, 0.3, 0.2], [0.3, 0.2, 0.13, 0.08, 0.05], 0.45)
    thud = osc(glide(110, 55, 0.12)) * env_exp(0.12, 0.03, 0.001)
    return mix(ring * 0.45, thud)


@sound(0.6)
def s_lock():           # Курьер: U-lock
    ring = metal([1320, 2210, 3420, 4700], [1, 0.6, 0.4, 0.2], [0.14, 0.09, 0.06, 0.04], 0.25)
    click = hp(noise(0.01), 2500) * env_exp(0.01, 0.002)
    sw = svf(noise(0.08), glide(900, 3000, 0.08), q=1.2, mode="bp") * env_ad(0.08, 0.03, 1.3) * 0.5
    return mix(sw, (ring * 0.45, 0.05), (click, 0.05))


@sound(0.6)
def s_crash():          # Байкер: charged ram
    heavy = SOUNDS["hit_heavy"][0]()
    ring = metal([410, 980, 1530, 2310], [1, 0.6, 0.4, 0.3], [0.25, 0.15, 0.1, 0.07], 0.4) * 0.35
    debris = bp(noise(0.4) * gate(0.4, 0.01, 0.35, 13), 1200, 6000) * env_exp(0.4, 0.12) * 0.3
    return drive(mix(heavy, ring, (debris, 0.04)), 1.6)


@sound(0.55)
def s_shot():           # Стрелок пустоши
    crack = hp(noise(0.03), 1500) * env_exp(0.03, 0.006, 0.0005)
    body = lp(noise(0.25), 900) * env_exp(0.25, 0.06)
    thump = osc(glide(110, 50, 0.15)) * env_exp(0.15, 0.04)
    return drive(echo(mix(crack * 0.9, body * 0.8, thump * 0.6), 0.09, 0.3, 0.22, 3, 2000), 2.0)


@sound(0.55)
def s_goo():            # Безумный учёный
    d = 0.32
    f = glide(320, 140, d) * (1 + 0.15 * np.sin(2 * np.pi * 18 * T(d)))
    blob = osc(f) * env_ad(d, 0.01, 1.8)
    splat = lp(noise(0.12), 1200) * env_exp(0.12, 0.03) * 0.5
    bubbles = mix(*[(osc(glide(500 + 120 * i, 1100 + 200 * i, 0.04)) * env_ad(0.04, 0.003, 2) * 0.35, 0.08 + i * 0.06) for i in range(3)])
    return mix(blob, splat, bubbles)


@sound(0.45)
def s_amp():            # Панк: power chord
    d = 0.34
    f = hz("E2")
    x = osc(f, d, "saw") + osc(f * 1.5, d, "saw") * 0.8 + osc(f * 2, d, "saw") * 0.6
    x = lp(drive(lp(x, 2500), 6), 3200) * adsr(d, 0.003, 0.09, 0.5, 0.08)
    pick = hp(noise(0.01), 2000) * env_exp(0.01, 0.002) * 0.3
    return mix(x, pick)


@sound(0.5)
def s_wub():            # Панк: the sound wave lands
    d = 0.42
    t = T(d)
    x = osc(55, d, "saw") + osc(55 * 1.01, d, "saw")
    fc = 200 + 1000 * (0.5 + 0.5 * np.sin(2 * np.pi * 7 * t - np.pi / 2))
    x = svf(x * 0.5, fc, q=2.5)
    sub = osc(glide(70, 45, d)) * 0.7
    return drive(mix(x, sub) * env_ad(d, 0.005, 1.3), 1.5)


@sound(0.45)
def s_heal():           # Кристальная гуру
    parts = [(bell(hz(n), 0.6, 0.3, 1.0, 0.6, 0.1) * 0.5, i * 0.06) for i, n in enumerate(["A5", "E6", "A6"])]
    sh = hp(hp(noise(0.5), 6500), 6500) * env_ad(0.5, 0.1, 2) * 0.09
    return reverb(mix(*parts, (sh, 0.05)), 0.25, 1.0, 0.3)


@sound(0.5)
def s_whistle():        # Физрук
    d = 0.5
    t = T(d)
    trill = 1 + 0.035 * np.sin(2 * np.pi * 33 * t)
    bend = 1 - 0.08 * np.exp(-t / 0.04)
    tone = osc(2900 * trill * bend) * (0.75 + 0.25 * np.sin(2 * np.pi * 33 * t + 1.0))
    breath = bp(noise(d), 2300, 4300) * 0.25
    return (tone * 0.8 + breath) * adsr(d, 0.012, 0.1, 0.85, 0.07)


@sound(0.6)
def s_ball():           # Физрук: dodgeball
    sw = svf(noise(0.12), glide(800, 2500, 0.12), q=1.2, mode="bp") * env_ad(0.12, 0.04, 1.5) * 0.5
    boing = osc(glide(250, 150, 0.26) * (1 + 0.06 * np.sin(2 * np.pi * 14 * T(0.26)))) * env_exp(0.26, 0.08, 0.002)
    thud = lp(noise(0.05), 600) * env_exp(0.05, 0.012) * 0.7
    return mix(sw, (boing, 0.1), (thud, 0.1))


@sound(0.7)
def s_flash():          # Папарацци
    c1 = bp(noise(0.012), 2000, 6000) * env_exp(0.012, 0.002)
    c2 = bp(noise(0.02), 1500, 5000) * env_exp(0.02, 0.004) * 0.8
    pff = hp(noise(0.06), 4000) * env_exp(0.06, 0.015) * 0.5
    whine = osc(glide(1800, 7000, 0.45)) * env_ad(0.45, 0.05, 1.0) * 0.1
    return mix(c1, (c2, 0.045), (pff, 0.05), (whine, 0.08))


@sound(0.42)
def s_beep():           # Дрон: laser
    d = 0.12
    return lp(osc(glide(1700, 420, d), None, "square") * env_exp(d, 0.05, 0.001), 5000) * 0.7


@sound(0.5)
def s_drone():          # Хакер: drone launched
    b1 = lp(osc(hz("E6"), 0.07, "square") * env_ad(0.07, 0.003, 1), 4000) * 0.45
    b2 = lp(osc(hz("B6"), 0.1, "square") * env_ad(0.1, 0.003, 1), 4000) * 0.45
    t = T(0.45)
    whirr = bp(osc(glide(170, 330, 0.45), None, "saw") * (0.6 + 0.4 * np.sin(2 * np.pi * 55 * t)), 300, 3000) * env_ad(0.45, 0.08, 1.2) * 0.35
    return mix(b1, (b2, 0.08), (whirr, 0.05))


@sound(0.45)
def s_rev():            # Байкер: engine
    d = 0.8
    t = T(d)
    rpm = np.interp(t, [0, 0.08, 0.45, 0.8], [32, 40, 105, 92])
    x = osc(rpm, None, "saw") + osc(rpm * 2, None, "square") * 0.4
    x = drive(lp(x * (1 + 0.35 * osc(rpm * 0.5)), 900), 3) * adsr(d, 0.02, 0.4, 0.85, 0.12)
    pops = bp(noise(0.25) * gate(0.25, 0.012, 0.3, 17), 400, 2500) * env_exp(0.25, 0.08) * 0.5
    return mix(x, (pops, 0.6))


@sound(0.6)
def s_crackle():        # Дед-пиротехник: fuse and launch
    fizz = lp(hp(noise(0.3), 3000), 9000) * env_ad(0.3, 0.01, 0.8) * 0.2
    pops = bp(noise(0.3) * gate(0.3, 0.005, 0.1, 21), 1000, 5000) * 0.6
    launch = svf(noise(0.35), glide(600, 3500, 0.35), q=1.0, mode="bp") * env_ad(0.35, 0.1, 1.2)
    return mix(fizz, pops, (launch, 0.15))


def main(names):
    todo = names or list(SOUNDS)
    for name in todo:
        fn, peak = SOUNDS[name]
        x = norm(fn(), peak)
        # drop the near-silent end of reverb tails
        loud = np.nonzero(np.abs(x) > 0.002)[0]
        x = fade(x[: loud[-1] + 1 if len(loud) else len(x)], 0.001, 0.015)
        write_ogg(x, os.path.join(OUT, name + ".ogg"), 4)
        print("%-11s %.2fs" % (name, len(x) / SR))


if __name__ == "__main__":
    main(sys.argv[1:])
