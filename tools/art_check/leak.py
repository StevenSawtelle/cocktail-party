# leak.py FOLDER : finds ink where none belongs. Each game is photographed twice, with its lines and without them.
#   patches  black far thicker than any line
#   specks   a crumb of black with nothing black round it: a line that broke up. A few are fair, small things have small lines
import sys, glob, os, re, numpy as np
from PIL import Image, ImageDraw
D = sys.argv[1]; bad = 0; L = sorted(glob.glob(f'{D}/leak_*_0.png'))
def wide(m, k):
    """what is left of the black when everything thinner than k dots is taken away"""
    c = np.pad(m.astype(int).cumsum(0).cumsum(1), ((1, 0), (1, 0)))
    return c[k:, k:] - c[:-k, k:] - c[k:, :-k] + c[:-k, :-k] >= k * k * .97
def specks(m, had):
    """crumbs of 4 to 24 dots, alone in a square of 17 that had no black of its own"""
    sums = lambda q: np.pad(q.astype(int).cumsum(0).cumsum(1), ((1, 0), (1, 0)))
    box = lambda k, c=sums(m): c[k:, k:] - c[:-k, k:] - c[k:, :-k] + c[:-k, :-k]
    a, b, h = box(7)[5:-5, 5:-5], box(17), box(17, sums(had))
    ys, xs = np.where((a == b) & (a >= 4) & (a <= 24) & (h == 0)); out = []
    for y, x in zip(ys + 8, xs + 8):
        if all(abs(y - v) > 9 or abs(x - u) > 9 for v, u in out): out.append((y, x))
    return out
for f in L:
    n = re.match(r'leak_(.*)_0.png', os.path.basename(f))[1]
    a, b = (np.asarray(Image.open(f'{D}/leak_{n}_{k}.png').convert('RGB')).astype(int) for k in (0, 1))
    ink = lambda q: (np.abs(q - np.array([18, 13, 36])).max(-1) < 26)
    new = np.abs(a - b).max(-1) > 30             # half dark counts too: a line fighting with a floor shows as bands
    s = specks(np.abs(a - b).max(-1) > 30, ink(b))      # everything the lines changed, half black dots too
    if len(s) > {'air2': 12}.get(n, 6):      # looked at closely: clean edges of the plane and its slide
        p = Image.fromarray(a.astype('uint8')); r = ImageDraw.Draw(p)
        for y, x in s: r.rectangle([x - 14, y - 14, x + 14, y + 14], outline=(0, 255, 0), width=2)
        p.save(f'{D}/specks_{n}.png'); print(f'{n}: {len(s)} loose specks, see specks_{n}.png'); bad += 1
    w = wide(new, round(a.shape[0] * .02))   # more than two lines side by side
    ys, xs = np.where(w)
    if not len(ys): continue
    bad += 1; p = Image.fromarray(a.astype('uint8')); r = ImageDraw.Draw(p); seen = {(y // 40, x // 40) for y, x in zip(ys, xs)}
    for y, x in seen: r.rectangle([x * 40 - 6, y * 40 - 6, x * 40 + 46, y * 40 + 46], outline=(0, 255, 0), width=2)
    p.save(f'{D}/leaked_{n}.png'); print(f'{n}: ink comes through in {len(seen)} places, see leaked_{n}.png')
print(f'{len(L)} pictures compared, {bad} to look at'); sys.exit(bad > 0)
