# leak.py FOLDER : finds ink that has come through the front of what it belongs to (black patches on cups and stems).
# Each game is photographed twice, with its lines lifted towards the eye as usual, and with them left where they are.
import sys, glob, os, re, numpy as np
from PIL import Image, ImageDraw
D = sys.argv[1]; bad = 0; L = sorted(glob.glob(f'{D}/leak_*_0.png'))
def wide(m, k):
    """what is left of the black when everything thinner than k dots (a line close to the camera is about 9) is taken away"""
    c = np.pad(m.astype(int).cumsum(0).cumsum(1), ((1, 0), (1, 0)))
    return c[k:, k:] - c[:-k, k:] - c[k:, :-k] + c[:-k, :-k] >= k * k * .97
for f in L:
    n = re.match(r'leak_(.*)_0.png', os.path.basename(f))[1]
    a, b = (np.asarray(Image.open(f'{D}/leak_{n}_{k}.png').convert('RGB')).astype(int) for k in (0, 1))
    ink = lambda q: (np.abs(q - np.array([18, 13, 36])).max(-1) < 26)
    w = wide(ink(a) & ~ink(b), 11)
    ys, xs = np.where(w)
    if not len(ys): continue
    bad += 1; p = Image.fromarray(a.astype('uint8')); r = ImageDraw.Draw(p); seen = {(y // 40, x // 40) for y, x in zip(ys, xs)}
    for y, x in seen: r.rectangle([x * 40 - 6, y * 40 - 6, x * 40 + 46, y * 40 + 46], outline=(0, 255, 0), width=2)
    p.save(f'{D}/leaked_{n}.png'); print(f'{n}: ink comes through in {len(seen)} places, see leaked_{n}.png')
print(f'{len(L)} pictures compared, {bad} with ink coming through'); sys.exit(bad > 0)
