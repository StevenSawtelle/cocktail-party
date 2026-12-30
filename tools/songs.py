#!/usr/bin/env python3
"""Eight more songs for the jukebox, from the same homemade instruments as synth.py plus a few new ones.
python3 tools/songs.py OUTDIR [NAME ...]   Every note here was written for this game."""
import sys, os, tempfile, re
import numpy as np
out = sys.argv[1]; want = sys.argv[2:]
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "synth.py")).read()
# the instruments only: leave out the lines that make the sound effects
keep = src[:src.index("which=sys.argv")]
sys.argv = ["synth.py", tempfile.mkdtemp()]
real = {}
exec(compile(keep, "synth.py", "exec"), real)
R, T, f, lp, hp, noise, fade, env = (real[k] for k in "R T f lp hp noise fade env".split())
vib, pluck, bass, organ, sweep, sw, mix, wood = (real[k] for k in "vib pluck bass organ sweep sw mix wood".split())
real["mix"].__globals__["sys"].argv = ["synth.py", out]
for g in ("out", "OUT", "D", "d"):
    if g in real and isinstance(real[g], str): real[g] = out

# ---- new instruments
def bell(d, a=.004): return np.minimum(1, T(d) / a)
def adsr(d, a, r):
    t = T(d); return np.minimum(1, t / a) * np.minimum(1, (d - t) / r)
def flute(m, d):
    t = T(d); v = np.minimum(1, t / .35) * .007 * np.sin(2 * np.pi * 5.2 * t); p = 2 * np.pi * np.cumsum(f(m) * (1 + v)) / R
    b = lp(hp(noise(d), 1500), 4500) * .10
    return (np.sin(p) + .22 * np.sin(2 * p) + .06 * np.sin(3 * p) + b * (.5 + .5 * np.exp(-t * 14))) * adsr(d, .05, .07)
def horn(m, d):                     # a trumpet with a cup over the end
    t = T(d); v = np.minimum(1, np.maximum(0, t - .12) / .25) * .008 * np.sin(2 * np.pi * 5.6 * t); p = 2 * np.pi * np.cumsum(f(m) * (1 + v - .018 * np.exp(-t * 40))) / R
    x = sum(np.sin(k * p) * a for k, a in ((1, .5), (2, .8), (3, 1), (4, .75), (5, .5), (6, .3), (7, .16)))
    return x * adsr(d, .025, .05) * (.75 + .25 * np.exp(-t * 7)) * .42
def marimba(m, d=.45):
    t = T(d); w = 2 * np.pi * f(m) * t
    return fade((np.sin(w) * np.exp(-t * 8) + .35 * np.sin(3.93 * w) * np.exp(-t * 26) + .12 * np.sin(9.2 * w) * np.exp(-t * 60)))
def steel(m, d, frm=None):          # a lap steel, sliding into the note
    t = T(d); s = (frm or m - 1.5) - m; g = s * np.exp(-t * 16)
    v = .16 * np.sin(2 * np.pi * 5 * t) * np.minimum(1, t / .4); p = 2 * np.pi * np.cumsum(440 * 2 ** ((m + g + v - 69) / 12)) / R
    return (np.sin(p) + .5 * np.sin(2 * p) + .22 * np.sin(3 * p) + .1 * np.sin(4 * p)) * adsr(d, .015, .08) * np.exp(-t * .9)
def saucer(m, d, frm=None):         # a voice from outer space
    t = T(d); s = (frm if frm else m) - m; g = s * np.exp(-t * 9); v = .32 * np.sin(2 * np.pi * 6 * t) * np.minimum(1, t / .2)
    p = 2 * np.pi * np.cumsum(440 * 2 ** ((m + g + v - 69) / 12)) / R
    return (np.sin(p) + .12 * np.sin(2 * p) + .05 * np.sin(3 * p)) * adsr(d, .06, .1)
def twang(m, d, z=0):               # low guitar with the wobble turned up
    x = pluck(m, d, 1, .7, m + z); t = T(d)[:len(x)]; return x[:len(t)] * (1 + .35 * np.sin(2 * np.pi * 6.5 * t))
def bongo(hi=True, v=1.): return fade(env(sweep(430 if hi else 290, 380 if hi else 235, .16) + .15 * lp(noise(.16), 3000), 26)) * v
def conga(hi=True): return fade(env(sweep(230 if hi else 165, 205 if hi else 148, .3), 13))
def tom(p=95): return fade(env(sweep(p * 1.35, p, .5), 7))
SHAKE = fade(env(hp(noise(.07), 5200), 45)); TICK = fade(env(hp(noise(.05), 7000), 80)); RIDE = fade(env(hp(noise(.28), 6500), 13))
KICK = env(sweep(120, 48, .2), 16); SNAP = fade(env(hp(lp(noise(.07), 4200), 1100), 60)); BRUSH = fade(env(hp(lp(noise(.2), 7000), 1500), 22)); CLAVE = wood(88, .07)
def cow():
    t = T(.22); return fade((np.sign(np.sin(2 * np.pi * 562 * t)) + np.sign(np.sin(2 * np.pi * 845 * t))) * np.exp(-t * 17)) * .3
def guiro(d):
    t = T(d); return fade(hp(noise(d), 2600) * (.5 + .5 * np.sign(np.sin(2 * np.pi * (55 + 60 * t / d) * t))) * np.linspace(.4, 1, len(t)))
COW = cow()

# ---- writing it down
N = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)
def n(s):                           # "F#5" to a number
    k = N[s[0]]; i = 1
    while s[i] in "#b": k += 1 if s[i] == "#" else -1; i += 1
    return 12 * (int(s[i:]) + 1) + k
def tune(s):                        # bars split by |, notes as NAME:beats, - for a rest
    o = []
    for b, bar in enumerate(s.split("|")):
        at = 0.
        for w in bar.split():
            k, d = (w.split(":") + ["1"])[:2]; d = float(d)
            if k != "-": o.append((b, at, n(k), d))
            at += d
    return o
CHORD = {"": [0, 4, 7, 12], "m": [0, 3, 7, 12], "7": [0, 4, 7, 10], "m7": [0, 3, 7, 10], "M7": [0, 4, 7, 11], "6": [0, 4, 7, 9], "m6": [0, 3, 7, 9], "9": [0, 4, 10, 14], "dim": [0, 3, 6, 9]}
def ch(s):                          # name to (low root, four notes round middle C)
    m = re.match(r"([A-G][#b]?)(.*)", s); r = n(m[1] + "2"); up = [r + 24 + i for i in CHORD[m[2]]]
    return (r if r >= 40 else r + 0), [x - 12 if x > 72 else x for x in up]
CHECK = []
def fits(name, chords, notes, per=4):  # how many long or strong notes belong to the chord under them
    good = [(m % 12) in {x % 12 for x in ch(chords[b % len(chords)])[1]} | {(ch(chords[b % len(chords)])[0] + 14) % 12, (ch(chords[b % len(chords)])[0] + 21) % 12} for b, a, m, d in notes if d >= 1 or a % 2 == 0]
    CHECK.append((name, round(sum(good) / len(good), 2)))

def palms():                        # bossa nova, a flute and a nylon guitar
    bpm, P = 116, []; s = 60 / bpm
    A = "Dm7 Dm7 Gm7 C9 FM7 BbM7 Em7 A7".split(); B = "Gm7 C9 FM7 Dm7 Gm7 A7 Dm7 A7".split(); C = A + A + B + A[:6] + ["A7", "Dm7"]
    a = "A5:1.5 F5:.5 D5:1 E5:1|F5:1.5 E5:.5 D5:2|D5:1.5 F5:.5 Bb5:1 A5:1|G5:2.5 E5:.5 G5:1|A5:1.5 G5:.5 F5:1 E5:1|D5:1.5 F5:.5 A5:2|G5:1.5 F5:.5 E5:1 D5:1|C#5:2 E5:1 G5:1"
    b = "Bb5:2 A5:1 G5:1|E5:1.5 G5:.5 C6:2|A5:2 G5:1 F5:1|D5:1.5 F5:.5 A5:2|Bb5:1 A5:.5 G5:.5 F5:1 G5:1|E5:1.5 G5:.5 C#6:2|D6:1.5 C6:.5 A5:1 F5:1|E5:2 - G5:1"
    z = a.rsplit("|", 2)[0] + "|E5:1 G5:.5 E5:.5 C#5:1 E5:1|D5:3 -"
    m = tune("|".join([a, a, b, z])); fits("palms", C, m)
    for i, c in enumerate(C):
        r, v = ch(c); at = i * 4; lo = r if r > 38 else r + 12
        for e, q in ((0, r), (1.5, r + 7), (2, r + 7), (3.5, r)): P.append((at + e, bass(q if q > 39 else q + 12, .34), 0, .46))
        for e in ((0, 1, 2.5, 3.5) if i % 2 == 0 else (.5, 1.5, 3)):
            for k, x in enumerate(v[1:]): P.append((at + e + k * .012, pluck(x, .5, 1, .4, x + i), -.35, .15))
        for q in range(8): P.append((at + q / 2, SHAKE, .4, .13 if q % 2 else .2))
        for e in ((0, 1.5, 3) if i % 2 == 0 else (1, 2.5)): P.append((at + e, CLAVE, -.4, .15))
        P.append((at, KICK, 0, .3)); P.append((at + 2, KICK, 0, .22))
    for b_, e, x, d in m:
        P.append((b_ * 4 + e, flute(x, max(.2, d * s * .97)), .18, .2))
        if 16 <= b_ < 24 and d >= 1: P.append((b_ * 4 + e, vib(x - 12, .9), -.3, .16))
    mix("palms", bpm, len(C), P, .26)

def getaway():                      # a spy on the run: low twang, bongos, a cup-muted trumpet
    bpm, P = 142, []; s = 60 / bpm
    A = "Em Em Em Em Am Am B7 Em".split(); B = "C D Em Em C B7 Em B7".split(); C = A + A + B + A
    rif = [(0, 0), (.5, 0), (1, 3), (1.5, 0), (2, 7), (2.5, 6), (3, 5), (3.5, 3)]
    a = "-:4|B4:.5 E5:.5 G5:1 F#5:.5 E5:1.5|-:4|B4:.5 E5:.5 G5:1 A5:.5 B5:1.5|C6:1.5 B5:.5 A5:2|E5:.5 A5:.5 C6:1 B5:.5 A5:1.5|D#5:1 F#5:1 A5:1 B5:1|G5:1 E5:2 -"
    b = "E5:1.5 G5:.5 C6:2|D6:1.5 A5:.5 F#5:2|G5:1 B5:1 E6:2|-:1 B5:.5 G5:.5 E5:2|E5:1.5 G5:.5 C6:2|B5:1 A5:1 F#5:1 D#5:1|E5:3 -|B5:1 A5:.5 F#5:.5 D#5:2"
    m = tune("|".join([a, a, b, a])); fits("getaway", C, m)
    for i, c in enumerate(C):
        r, v = ch(c); at = i * 4; r = r if r >= 40 else r + 12; minor = 3 if "m" in c else 4
        for e, k in rif:
            k = minor if k == 3 else k
            P.append((at + e, twang(r + k + 12, .3, i), .25, .34)); P.append((at + e, bass(r + (k if e in (0, 2) else 0), .2), 0, .34))
        for q in range(4):
            for e, h, g in ((0, 1, .5), (.5, 1, .28), (.75, 0, .4)): P.append((at + q + e, bongo(h), -.35, g * .5))
            P.append((at + q + .5, TICK, .4, .16)); P.append((at + q, KICK if q % 2 == 0 else SNAP, 0, .4 if q % 2 == 0 else .55))
        if i % 8 in (0, 2):
            for e in (1, 1.5): P.append((at + e, sum(horn(x, .13) for x in v[1:]), -.2, .09))
    for b_, e, x, d in m:
        if 16 <= b_ < 24: P.append((b_ * 4 + e, steel(x - 12, max(.25, d * s)), .2, .2))
        else: P.append((b_ * 4 + e, horn(x - 12, max(.16, d * s * .9)), .1, .19))
    mix("getaway", bpm, len(C), P, .24)

def chacha():                       # cha-cha-cha with a scraper and a cowbell
    bpm, P = 124, []; s = 60 / bpm
    A = "G6 G6 Am7 D7 Am7 D7 G6 D7".split(); B = "C6 Cm6 G6 E7 A7 A7 D7 D7".split(); C = A + A + B + A
    a = "B4:.5 D5:.5 G5:1 -:.5 G5:.5 F#5:.5 E5:.5|D5:1 B4:1 -:2|C5:.5 E5:.5 A5:1 -:.5 A5:.5 G5:.5 E5:.5|F#5:1 D5:1 -:2|E5:.5 G5:.5 C6:1 -:.5 B5:.5 A5:.5 G5:.5|F#5:.5 A5:.5 D6:1 C6:1 A5:1|B5:1 G5:1 D5:.5 E5:.5 G5:1|A5:1 F#5:1 D5:1 -"
    b = "E5:1.5 G5:.5 C6:2|Eb6:1.5 C6:.5 G5:2|B5:1.5 A5:.5 G5:1 D5:1|G#5:1.5 B5:.5 E6:2|C#6:1 A5:1 E5:1 G5:1|A5:.5 B5:.5 C#6:1 E6:2|D6:1 C6:1 A5:1 F#5:1|D5:.5 E5:.5 F#5:.5 A5:.5 C6:1 -"
    m = tune("|".join([a, a, b, a])); fits("chacha", C, m)
    for i, c in enumerate(C):
        r, v = ch(c); at = i * 4; r = r if r >= 40 else r + 12
        for e, q in ((0, 0), (1.5, 7), (2, 12), (3, 7)): P.append((at + e, bass(r + q if r + q < 58 else r + q - 12, .28), 0, .46))
        for q in range(4): P.append((at + q, COW, .45, .16 if q else .24))
        for e, d in ((0, .22), (1, .1), (1.5, .1), (2, .22), (3, .1), (3.5, .1)): P.append((at + e, guiro(d), -.45, .12))
        for e, h in ((1, 1), (3, 0), (3.5, 0)): P.append((at + e, conga(h), .2, .5))
        P.append((at, KICK, 0, .34)); P.append((at + 3, SNAP, 0, .32)); P.append((at + 3.5, SNAP, 0, .32))
        for e, k in ((0, 0), (.5, 2), (1, 1), (1.5, 3), (2.5, 2), (3, 1), (3.5, 3)):
            for o in (0, 12): P.append((at + e, pluck(v[k] + o, .22, 1, .75, v[k] + int(e * 2)), -.2, .13))
    for b_, e, x, d in m:
        if 16 <= b_ < 24: P.append((b_ * 4 + e, flute(x, max(.2, d * s * .92)), .2, .2))
        else:
            P.append((b_ * 4 + e, horn(x - 12, max(.14, d * s * .85)), .15, .17))
            if b_ >= 24: P.append((b_ * 4 + e, horn(x - 16 if (x - 16) % 12 in {y % 12 for y in ch(C[b_])[1]} else x - 15, max(.14, d * s * .85)), -.15, .09))
    mix("chacha", bpm, len(C), P, .2)

def torch():                        # an island at night: marimba, slow drums, birds
    bpm, P = 98, []; s = 60 / bpm
    A = "Am7 Am7 FM7 E7 Am7 Dm7 E7 Am7".split(); B = "Dm7 Am7 Bdim E7".split(); C = A + B + A[:4] + ["Dm7", "E7", "Am7", "Am7"]
    a = "E5:2 A5:1 C6:1|B5:1.5 A5:.5 G5:2|A5:2 F5:1 E5:1|G#5:3 E5:1|C6:2 B5:1 A5:1|F5:1.5 A5:.5 D6:2|B5:1 G#5:1 E5:1 D5:1|C5:1 E5:1 A5:2"
    b = "F5:1 A5:1 D6:2|E5:1 A5:1 C6:2|B5:1 D6:1 F5:2|E5:1 G#5:1 B5:2"
    z = "E5:2 A5:1 C6:1|B5:1.5 A5:.5 G5:2|A5:2 F5:1 E5:1|G#5:3 E5:1|D6:1.5 C6:.5 A5:2|B5:1 G#5:1 E5:2|A5:4|-:4"
    m = tune("|".join([a, b, z])); fits("torch", C, m)
    for i, c in enumerate(C):
        r, v = ch(c); at = i * 4; r = r if r >= 40 else r + 12
        P.append((at, bass(r, 1.0), 0, .48)); P.append((at + 2.5, bass(r + 7 if r + 7 < 56 else r - 5, .5), 0, .36))
        for q, k in enumerate((0, 2, 1, 3, 2, 1, 3, 2)): P.append((at + q / 2, marimba(v[k]), -.4 if q % 2 else -.15, .3 if q % 4 == 0 else .2))
        for e, p, g in ((0, 82, .55), (1.5, 110, .3), (2, 82, .34), (3, 130, .3), (3.5, 110, .3)): P.append((at + e, tom(p), .1, g * .8))
        for q in range(8): P.append((at + q / 2, SHAKE, .5, .07 if q % 2 else .13))
        if i % 4 == 3:
            t = T(.32); bird = np.sin(2 * np.pi * np.cumsum(2300 + 700 * np.sin(2 * np.pi * 11 * t) * np.linspace(1, .2, len(t))) / R) * np.exp(-t * 7)
            P.append((at + 2.6, fade(bird), .7, .05)); P.append((at + 3.2, fade(bird), .7, .035))
    for b_, e, x, d in m:
        P.append((b_ * 4 + e, vib(x, max(.9, d * s * 1.6)), .2, .32))
        if 8 <= b_ < 12: P.append((b_ * 4 + e, flute(x - 12, max(.3, d * s)), -.1, .16))
    mix("torch", bpm, len(C), P, .34)

def booth():                        # a waltz for the corner booth. Three beats to a bar
    bpm, P = 152, []; s = 60 / bpm
    A = "FM7 FM7 Gm7 C9 Gm7 C9 F6 C9".split(); B = "Bb6 Bbm6 FM7 D7 Gm7 C9 F6 F6".split(); C = A + B + A + B
    a = "A5:2 C6|A5:1.5 G5:.5 F5|D5:2 F5|E5:2 G5|Bb5:2 A5|G5:1.5 F5:.5 E5|F5:2 A5|G5:3"
    b = "D6:2 Bb5|C#6:2 Bb5|C6:1.5 A5:.5 F5|F#5:2 A5|Bb5:2 G5|E5:1.5 G5:.5 Bb5|A5 G5 F5|F5:3"
    m = tune("|".join([a, b, a, b])); fits("booth", C, m)
    for i, c in enumerate(C):
        r, v = ch(c); at = i * 3; r = r if r >= 40 else r + 12
        P.append((at, bass(r if i % 2 == 0 else (r + 7 if r + 7 < 55 else r - 5), .5), 0, .5))
        for e in (1, 2):
            for k, x in enumerate(v[1:]): P.append((at + e + k * .01, pluck(x, .3, 1, .45, x), -.3, .15))
            P.append((at + e, BRUSH, .3, .2))
        P.append((at, RIDE, .4, .08)); P.append((at + 1, RIDE, .4, .05)); P.append((at + 1.67, RIDE, .4, .05)); P.append((at, KICK, 0, .22))
    for b_, e, x, d in m:
        if b_ < 16: P.append((b_ * 3 + e, vib(x, max(.7, d * s * 1.8)), .15, .33))
        else:
            P.append((b_ * 3 + e, horn(x - 12, max(.25, d * s * .95)), .1, .15)); P.append((b_ * 3 + e, vib(x, max(.6, d * s * 1.4)), -.25, .14))
    mix("booth", bpm, len(C) * 3 // 4, P, .3)

def mambo():                        # mambo, the loud one
    bpm, P = 184, []; s = 60 / bpm
    A = "Am Am Dm E7".split(); B = "F G Am Am F E7 Am E7".split(); C = A * 4 + B + A * 2 + A * 2
    r1 = "A4:.5 -:.5 A4:.5 C5:1 A4:.5 E5:1|-:.5 D5:.5 C5:.5 A4:1.5 -:1|D5:.5 -:.5 D5:.5 F5:1 D5:.5 A5:1|G#5:1 E5:1 D5:.5 B4:1.5"
    a = "E5:1 A5:1 C6:1.5 B5:.5|A5:2 -:2|D6:1 C6:.5 A5:1.5 F5:1|E5:2 G#5:1 B5:1"
    b = "C6:1.5 A5:.5 F5:2|D6:1.5 B5:.5 G5:2|E6:2 C6:1 A5:1|-:1 E5:1 A5:1 C6:1|A5:1.5 C6:.5 F5:2|G#5:1 B5:1 E6:2|A5:3 -|E5:1 G#5:1 B5:1 -"
    m = tune("|".join([r1, r1, a, a, b, a, a, r1, r1])); fits("mambo", C, m)
    for i, c in enumerate(C):
        r, v = ch(c); at = i * 4; r = r if r >= 40 else r + 12
        for e, q in ((0, 0), (1.5, 7), (3, 12)): P.append((at + e, bass(r + q if r + q < 58 else r + q - 12, .26), 0, .5))
        for e in (0, 1, 1.5, 2, 3, 3.5): P.append((at + e, COW, .45, .17 if e % 1 == 0 else .1))
        for e, h in ((.5, 1), (1, 1), (2, 1), (3, 0), (3.5, 0)): P.append((at + e, conga(h), -.3, .45))
        for e in ((0, 1.5, 3) if i % 2 == 0 else (1, 2)): P.append((at + e, CLAVE, -.5, .22))
        P.append((at, KICK, 0, .42)); P.append((at + 3, SNAP, 0, .4))
        for e, k in ((0, 0), (.5, 1), (1, 2), (2, 1), (2.5, 3), (3.5, 2)):
            for o in (0, 12): P.append((at + e, pluck(v[k] + o, .2, 1, .78, v[k] + i), -.15, .13))
        if i % 4 == 3 and i > 7:
            for e in (2, 2.5): P.append((at + e, sum(horn(x, .12) for x in v), .2, .08))
    for b_, e, x, d in m:
        P.append((b_ * 4 + e, horn(x - (0 if b_ < 8 or b_ >= 32 else 12), max(.12, d * s * .85)), .15, .17))
        if b_ >= 16: P.append((b_ * 4 + e, horn(x - 12 if b_ < 8 or b_ >= 32 else x, max(.12, d * s * .8)), -.2, .06))
    mix("mambo", bpm, len(C), P, .2)

def vacancy():                      # a shuffle for the neon sign, organ on top
    bpm, P = 134, []; s = 60 / bpm
    C = "G7 C7 G7 G7 C7 C7 G7 E7 A7 D7 G7 D7".split() * 2
    a = "D5:.5 E5:.5 G5:1 Bb5:.5 B5:.5 G5:1|E5:.5 G5:.5 C6:1 Bb5:1 G5:1|D5:.5 E5:.5 G5:1 Bb5:.5 B5:.5 D6:1|B5:2 -:2|C6:.5 Bb5:.5 G5:1 E5:1 G5:1|Bb5:1 C6:1 E6:1 C6:1|D6:.5 B5:.5 G5:1 F5:1 D5:1|E5:1 G#5:1 B5:1 D6:1|C#6:1 A5:1 G5:1 E5:1|F#5:.5 A5:.5 C6:1 A5:1 F#5:1|G5:1 B4:.5 D5:.5 G5:1 -|D5:.5 F#5:.5 A5:1 C6:1 -"
    b = "G5:1.5 G5:.5 B5:1 D6:1|E6:1 C6:1 Bb5:2|D6:1 B5:1 G5:1 F5:1|G5:.5 F5:.5 D5:1 B4:2|E5:1 G5:.5 Bb5:.5 C6:2|E6:1 C6:.5 Bb5:.5 G5:2|B5:1 D6:1 F6:1 D6:1|E6:1 D6:.5 B5:.5 G#5:2|A5:1 C#6:1 E6:1 G5:1|F#5:1 A5:1 C6:1 D6:1|B5:1 G5:1 D5:.5 E5:.5 G5:1|A5:1 F#5:1 D5:2"
    m = tune(a + "|" + b); fits("vacancy", C, m)
    for i, c in enumerate(C):
        r, v = ch(c); at = i * 4; r = r if r >= 40 else r + 12
        for q, k in enumerate((0, 4, 7, 9, 10, 9, 7, 4)): P.append((at + (sw(q / 2)), bass(r + k if r + k < 60 else r + k - 12, .2), 0, .42 if q % 2 == 0 else .26))
        for q in range(4):
            P.append((at + q, RIDE, .35, .09)); P.append((at + sw(q + .5), RIDE, .35, .06)); P.append((at + q, KICK if q % 2 == 0 else SNAP, 0, .38 if q % 2 == 0 else .6))
            P.append((at + sw(q + .5), pluck(v[1] , .12, 1, .6, q) + pluck(v[3], .12, 1, .6, q + 3), -.4, .2))
    for b_, e, x, d in m: P.append((b_ * 4 + sw(e), organ([x, x - 12] if b_ >= 12 else [x], max(.14, d * s * .9)), .15, .16)); P.append((b_ * 4 + sw(e), pluck(x - 12, max(.25, d * s), 1, .6, x), .3, .16))
    mix("vacancy", bpm, len(C), P, .2)

def rocket():                       # the future, as it sounded in 1962
    bpm, P = 120, []; s = 60 / bpm
    A = "CM7 Am7 Dm7 G7 Em7 A7 Dm7 G7".split(); B = "AbM7 AbM7 CM7 CM7 AbM7 Bb7 Dm7 G7".split(); C = A + A[:6] + ["G7", "C6"] + B + A[:6] + ["G7", "C6"]
    a = "G5:3 E5:1|A5:2 E5:2|F5:2 A5:1 C6:1|B5:3 G5:1|G5:2 B5:1 D6:1|C#6:2 A5:2|F5:1 A5:1 D6:1 C6:1|B5:2 D6:2"
    z = a.rsplit("|", 2)[0] + "|B5:1 D6:1 F5:1 G5:1|E5:4"
    b = "Eb6:3 C6:1|Ab5:2 G5:2|E6:3 B5:1|G5:4|Eb6:2 C6:1 Ab5:1|D6:2 F5:2|A5:1 C6:1 F6:1 D6:1|B5:2 G5:2"
    m = tune("|".join([a, z, b, z])); fits("rocket", C, m)
    last = None
    for i, c in enumerate(C):
        r, v = ch(c); at = i * 4; r = r if r >= 40 else r + 12
        for q, k in enumerate((0, 7, 12, 7) if i % 2 == 0 else (0, 4, 7, 9)): P.append((at + q, bass(r + (k if not (k == 4 and "m" in c) else 3) if r + k < 60 else r + k - 12, .36), 0, .42))
        for q in range(8): P.append((at + sw(q / 2), vib(v[(q * 3) % 4] + 12, .4), -.45 if q % 2 else .45, .11))
        for q in range(4): P.append((at + q, BRUSH, .3, .14)); P.append((at + sw(q + .5), RIDE, .35, .06)); P.append((at + q, KICK if q % 2 == 0 else SNAP, 0, .28 if q % 2 == 0 else .3))
        P.append((at + sw(1.5), organ(v, .16), -.3, .035)); P.append((at + sw(3.5), organ(v, .16), -.3, .035))
        if i % 8 == 7: P.append((at + 2, sweep(300, 1500, .9) * np.linspace(1, 0, int(.9 * R)), .5, .04))
    for b_, e, x, d in m:
        P.append((b_ * 4 + e, saucer(x, max(.3, d * s), last), 0, .19)); last = x
        if b_ >= 24: P.append((b_ * 4 + e, vib(x, max(.8, d * s)), .25, .16))
    mix("rocket", bpm, len(C), P, .32)

for k in want or ["palms", "getaway", "chacha", "torch", "booth", "mambo", "vacancy", "rocket"]: globals()[k]()
print(CHECK)
