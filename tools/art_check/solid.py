"""Measures the rule about space (written at the top of scripts/way.gd) on the real shapes of a board.
   python3 solid.py FOLDER BOARD
It reads what tests/drive.gd "solids:BOARD" wrote, and lists every pair of things that share space, every pair that
stands closer than a line's width, every foot that is not flat on its floor, and everything in the way of a player."""
import json, sys, numpy as np
from collections import defaultdict
SINK, GAP, LEVEL = .06, .15, .03
d, board = sys.argv[1:3]; event = len(sys.argv) > 3   # a third word: this was measured while an event ran, so players are not looked at
J = json.load(open(f"{d}/solid_{board}.json")); raw = open(f"{d}/solid_{board}.bin", "rb").read()
rng = np.random.default_rng(1)

class Part:
    def __init__(s, name, v, t):
        s.name, s.v, s.t = name, v, v[t] if len(t) else np.zeros((0, 3, 3))
        n = np.cross(s.t[:, 1] - s.t[:, 0], s.t[:, 2] - s.t[:, 0]); s.area = np.linalg.norm(n, axis=1) / 2
        k = s.area > 1e-7; s.t = s.t[k]; n = n[k]; s.area = s.area[k]
        s.lo, s.hi = (v.min(0), v.max(0)) if len(v) else (np.zeros(3), np.zeros(3))
        n = n / np.linalg.norm(n, axis=1, keepdims=True)
        s.sheet = len(n) == 0 or bool(np.all(np.abs(n @ n[0]) > .999) and np.ptp(s.t.reshape(-1, 3) @ n[0]) < .02)

at = defaultdict(list)
for m, name, pid, o, nv, ni in J["parts"]:
    v = np.frombuffer(raw, np.float32, nv * 3, o).reshape(-1, 3).astype(np.float64)
    t = np.frombuffer(raw, np.int32, ni, o + nv * 12).reshape(-1, 3)
    if nv and not name.startswith("~"): at[m].append((pid, name, v, t))
first = {p[0]: p[2] for p in at[0]}
moving = {p[0] for m in at for p in at[m] if p[0] not in first or first[p[0]].shape != p[2].shape or np.abs(first[p[0]] - p[2]).max() > .01}
to = J["things"]; floors = J["floors"]; ground = defaultdict(list)
for f in floors: ground[f["n"]].append(f["y"])
joined = lambda a, b: a == b or b in to.get(a, []) or a in to.get(b, [])

def inside(p, t):
    """how many times the shape wraps each point: 1 inside, 0 outside, and it does not mind a small hole"""
    out = np.zeros(len(p))
    for i in range(0, len(p), 256):
        q = t[None] - p[i:i + 256, None, None]
        l = np.linalg.norm(q, axis=3); a, b, c = q[:, :, 0], q[:, :, 1], q[:, :, 2]
        num = np.einsum("ijk,ijk->ij", a, np.cross(b, c))
        den = l.prod(2) + np.einsum("ijk,ijk->ij", a, b) * l[:, :, 2] + np.einsum("ijk,ijk->ij", b, c) * l[:, :, 0] + np.einsum("ijk,ijk->ij", c, a) * l[:, :, 1]
        out[i:i + 256] = np.arctan2(num, den).sum(1) / (2 * np.pi)
    return np.abs(out) > .5

def far(p, t):
    """how far each point is from the surface"""
    a = t[:, 0]; ab = t[:, 1] - a; ac = t[:, 2] - a; n = np.cross(ab, ac); n /= np.linalg.norm(n, axis=1, keepdims=True)
    out = np.empty(len(p))
    for i in range(0, len(p), 256):
        q = p[i:i + 256, None]; w = q - a
        d00 = (ab * ab).sum(1); d01 = (ab * ac).sum(1); d11 = (ac * ac).sum(1); d20 = (w * ab).sum(2); d21 = (w * ac).sum(2)
        k = np.maximum(d00 * d11 - d01 * d01, 1e-14); v = (d11 * d20 - d01 * d21) / k; u = (d00 * d21 - d01 * d20) / k
        plane = np.abs((w * n).sum(2)); best = np.where((v >= 0) & (u >= 0) & (u + v <= 1), plane, 1e9)
        for x, y in ((0, 1), (1, 2), (2, 0)):
            e = t[:, y] - t[:, x]; g = q - t[:, x]; h = np.clip((g * e).sum(2) / np.maximum((e * e).sum(1), 1e-14), 0, 1)
            best = np.minimum(best, np.linalg.norm(g - h[..., None] * e, axis=2))
        out[i:i + 256] = best.min(1)
    return out

def points(part, lo, hi, h, most=1500):
    """points all over the part of a surface that lies in a box"""
    t = part.t
    for _ in range(9):
        t = t[(t.min(1) <= hi).all(1) & (t.max(1) >= lo).all(1)]
        e = np.stack([np.linalg.norm(t[:, i] - t[:, (i + 1) % 3], axis=1) for i in range(3)], 1) if len(t) else np.zeros((0, 3))
        big = e.max(1) > h if len(t) else np.zeros(0, bool)
        if not big.any(): break
        if len(t) > 6000: t = t[rng.permutation(len(t))[:6000]]; continue
        b, k = t[big], e[big].argmax(1); r = np.arange(len(b)); x, y, z = b[r, k], b[r, (k + 1) % 3], b[r, (k + 2) % 3]; m = (x + y) / 2
        t = np.concatenate([t[~big], np.stack([x, m, z], 1), np.stack([m, y, z], 1)])
    p = np.concatenate([t.reshape(-1, 3), t.mean(1)]) if len(t) else np.zeros((0, 3))
    p = np.unique(p[((p >= lo) & (p <= hi)).all(1)].round(3), axis=0)
    return p if len(p) <= most else p[rng.permutation(len(p))[:most]]

def near(a, b, grow):
    lo, hi = np.maximum(a.lo, b.lo) - grow, np.minimum(a.hi, b.hi) + grow
    return (lo, hi) if (lo < hi).all() else None

worst = {}; close = {}
def note(d_, a, b, x, p):
    k = tuple(sorted((a, b)))
    if d_ is worst and x > d_.get(k, (0,))[0] or d_ is close and x < d_.get(k, (9,))[0]: d_[k] = (x, p)

def pair(a, b, grow=GAP):
    """a's surface against b's body"""
    if b.sheet: return
    box = near(a, b, grow)
    if not box: return
    size = box[1] - box[0]; p = points(a, *box, float(np.clip(np.sort(size)[1] / 5, .06, .6)))
    if not len(p): return
    # only the triangles close by can be the nearest ones, unless it is very deep
    c = b.t[((b.t.min(1) <= box[1] + 1.5) & (b.t.max(1) >= box[0] - 1.5)).all(1)]
    f = np.minimum(far(p, c), 1.5) if len(c) else np.full(len(p), 1.5); ok = np.ones(len(p), bool)
    # standing on a floor is what floors are for
    calm = np.ones(len(p), bool)
    for y in ground.get(b.name, ()): ok &= ~((p[:, 1] > y - SINK) & (p[:, 1] < y + .3) & (f < .3))
    for y in ground.get(a.name, ()): ok &= ~(p[:, 1] > y - SINK) | (f > SINK); calm &= p[:, 1] < y - .3
    if not ok.any(): return
    p, f, calm = p[ok], f[ok], calm[ok]
    k = (f > SINK) & ((p > b.lo) & (p < b.hi)).all(1)
    if k.any():
        q, g = p[k], f[k]; i = inside(q, b.t)
        if i.any(): j = g[i].argmax(); note(worst, a.name, b.name, float(g[i][j]), q[i][j])
    if grow and not a.sheet and calm.any(): p, f = p[calm], f[calm]; j = f.argmin(); f[j] < GAP and note(close, a.name, b.name, float(f[j]), p[j])

def tube(name, x, y, z, r, h):
    a = np.linspace(0, 2 * np.pi, 13)[:-1]; lo = np.stack([x + np.cos(a) * r, a * 0 + y, z + np.sin(a) * r], 1); hi = lo + [0, h, 0]
    v = np.concatenate([lo, hi, [[x, y, z], [x, y + h, z]]]); t = []
    for i in range(12): j = (i + 1) % 12; t += [[i, j, 12 + i], [j, 12 + j, 12 + i], [i, 24, j], [12 + i, 12 + j, 25]]
    return Part(name, v, np.array(t))

block = defaultdict(lambda: (0, None))
for m in sorted(at):
    all_ = [(p[0], Part(p[1], p[2], p[3])) for p in at[m] if m == 0 or p[0] in moving]
    if m == 0: still = [q for q in all_ if q[0] not in moving]
    now = [q for q in all_ if q[0] in moving] ; every = still + now
    lo = np.array([q[1].lo for q in every]); hi = np.array([q[1].hi for q in every])
    for i, (pid, a) in enumerate(every):
        if m and pid not in moving: continue
        hit = np.flatnonzero((lo < a.hi + GAP).all(1) & (hi > a.lo - GAP).all(1))
        for j in hit:
            b = every[j][1]
            if a.name.startswith("space") and b.name.startswith(("road", "space")) or b.name.startswith("space") and a.name.startswith("road"): continue
            if a.name.startswith("road") or b.name.startswith("road"): continue
            if m and "plane" in (a.name, b.name) and (a.name + b.name).startswith(("space", "planespace")): continue   # they fly together
            if not joined(a.name, b.name):
                pair(a, b)
                if m and every[j][0] not in moving: pair(b, a)
    if m or event: continue
    # whoever stands on a space, and whoever walks the road between two
    who = [("whoever is on space " + k, [tube("", *p, 1.5, 3.0)]) for k, p in J["at"].items()]
    who += [("whoever goes " + k, [tube("", p[0], p[1] + .12, p[2], r, 2.2) for p in w]) for k, w in J["walk"].items() if J["rides"].get(k) != "hop" for r in (.6, .3)]
    RIDE = {"escalator": ("escalator", "lounge"), "ladder": ("ladder",), "zip": ("zip",), "slide": ("slide", "lemon", "plane"), "stairs": ("stairs",), "dive": ("diving",), "walk": ("tray", "tunnel")}
    for name, bits in who:
        for b in bits:
            b.lo = b.lo + 0; hit = np.flatnonzero((lo < b.hi).all(1) & (hi > b.lo).all(1))
            for j in hit:
                a = every[j][1]
                if a.name.startswith(("road", "space", "float", "suitcase", "beach", "flamingo", "car ")): continue
                key = name.split()[-1]; mine = RIDE.get(J["rides"].get(key, ""), ()) if "goes" in name else ()
                if b.hi[0] - b.lo[0] > .8 and any(q in a.name for q in mine) and "goes" in name: continue
                if b.hi[0] - b.lo[0] < .8 and "goes" in name and not any(q in a.name for q in mine): continue
                box = near(a, b, 0)
                if not box: continue
                p = points(a, *box, .3, 300)
                if not len(p): continue
                f = far(p, b.t); i = inside(p, b.t) & (f > .1)
                if i.any() and f[i].max() > block[(a.name, name)][0]: block[(a.name, name)] = (float(f[i].max()), p[i][f[i].argmax()])

# ---- feet
def within(p, poly):
    x, y = p; r = False; n = len(poly)
    for i in range(n):
        a, b = poly[i], poly[i - 1]
        if (a[1] > y) != (b[1] > y) and x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0]: r = not r
    return r
feet = []; by = defaultdict(list)
for pid, name, v, t in at[0]:
    if pid not in moving: by[name].append(v)
for name, vs in by.items():
    how = to.get(name, [])
    if "air" in how or "fixed" in how or name in ground or name.startswith(("road", "space")): continue
    v = np.concatenate(vs); low = v[:, 1].min(); foot = v[v[:, 1] < low + .02]; mid = foot.mean(0)
    on = [f for f in floors if abs(f["y"] - low) < 1.2 and within((mid[0], mid[2]), f["p"]) and not (f["hole"] and within((mid[0], mid[2]), f["hole"]))]
    if not on and how: continue
    if not on: feet.append(f"{name}: there is no floor under it, at {mid.round(1)}"); continue
    f = max(on, key=lambda q: q["y"]); gap = low - f["y"]
    if gap > .05: feet.append(f"{name}: hovers {gap:.2f} over the floor")
    if gap < -.05: feet.append(f"{name}: sinks {-gap:.2f} into the floor")
    for q in vs:
        b = q[:, 1].min()
        if b > low + .5 or np.ptp(q[:, 2]) < .02: continue
        # every piece that comes down to the floor comes down flat
        e = q[q[:, 1] < b + .12]; r = np.ptp(e[:, 1]) if len(e) else 0
        if "rolls" in how and b < low + .1 and np.ptp(q[:, 1]) < 1.6 and len(q) > 60: continue
        flat = q[q[:, 1] < b + .01]; wide = q[q[:, 1] < b + .25]
        if np.ptp(q[:, 1]) > .2 and b < low + .3 and np.ptp(wide[:, 0]) > .3 and np.ptp(flat[:, 0]) < np.ptp(wide[:, 0]) * .6 and np.ptp(q[:, 2]) > .01: feet.append(f"{name}: the foot is not flat, {np.ptp(flat[:, 0]):.2f} of {np.ptp(wide[:, 0]):.2f} touches, at {q.mean(0).round(1)}")
        elif LEVEL < b - f["y"] < .5 and b - low > LEVEL and np.ptp(q[:, 1]) > .3 and not any(o is not q and o[:, 1].min() < b - .02 and (np.minimum(o.max(0), q.max(0)) - np.maximum(o.min(0), q.min(0)) > -.05).all() for o in vs): feet.append(f"{name}: one piece hovers {b - f['y']:.2f}, at {q.mean(0).round(1)}")
    out = [q for q in foot if not within((q[0], q[2]), f["p"]) or f["hole"] and within((q[0], q[2]), f["hole"])]
    if out: feet.append(f"{name}: its foot goes over the edge of the floor at {np.round(out[0], 1)}")
for n in sorted({p[1] for p in at[0] if p[1] == "?"}): feet.append(f"{sum(p[1] == '?' for p in at[0])} pieces have no name")
say = lambda s: print(f"{board} {sys.argv[3] if event else ''} {s}")
for k, (x, p) in sorted(worst.items(), key=lambda q: -q[1][0]): say(f"CLIP  {k[0]} and {k[1]} share space, {x:.2f} deep at {p.round(1)}")
for k, (x, p) in sorted(close.items(), key=lambda q: q[1][0]):
    if k not in worst: say(f"CLOSE {k[0]} and {k[1]} are {x:.2f} apart at {p.round(1)}")
for k, (x, p) in sorted(block.items(), key=lambda q: -q[1][0]): x and say(f"WAY   {k[0]} is in the way of {k[1]}, {x:.2f} at {p.round(1)}")
for q in dict.fromkeys(feet): say("FOOT  " + q)
say(f"SOLID {len(by)} things, {len(worst) + len(close.keys() - worst.keys()) + sum(1 for q in block.values() if q[0]) + len(dict.fromkeys(feet))} to look at")
