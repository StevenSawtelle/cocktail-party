# look.py FOLDER : compares each set of six pictures taken a hundredth of a pixel apart.
# Ordinary edges hardly change over that distance. Two surfaces fighting for the same place do.
import sys, glob, os, re, numpy as np
from PIL import Image, ImageDraw
D = sys.argv[1]; bad = 0
want = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'games.txt')).read().split() + [f'{b}_{k}' for b in ('air', 'pool', 'star', 'train') for k in range(4)]
for n in want:
    try: im = [np.asarray(Image.open(f'{D}/jit_{n}_{k}.png').convert('RGB')).astype(int) for k in range(6)]
    except FileNotFoundError: print(f'{n}: NOT PHOTOGRAPHED'); bad += 1; continue
    if not any((x != im[0]).any() for x in im[1:]): print(f'{n}: the camera never moved, so this proves nothing'); bad += 1; continue
    # a line may move over by a dot. A fault shows a colour that was nowhere near before
    d = np.zeros(im[0].shape[:2], bool)
    for x in im[1:]:
        if not (x != im[0]).any(): continue
        near = np.full(d.shape, 999)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1): near = np.minimum(near, np.abs(x - np.roll(im[0], (dy, dx), (0, 1))).max(-1))
        near[[0, -1]] = 0; near[:, [0, -1]] = 0
        d |= near > 90
    h, w = d.shape; b = 16; g = d[:h//b*b, :w//b*b].reshape(h//b, b, w//b, b).sum((1, 3))
    ys, xs = np.where(g > 16)      # a row of single dots along an edge is 16
    if len(ys) == 0: continue
    bad += 1
    p = Image.fromarray(im[0].astype('uint8')); r = ImageDraw.Draw(p)
    for y, x in zip(ys, xs): r.rectangle([x*b-6, y*b-6, x*b+b+6, y*b+b+6], outline=(0, 255, 0), width=2)
    p.save(f'{D}/flicker_{n}.png'); print(f'{n}: {len(ys)} flickering patches, see flicker_{n}.png')
print(f'{len(want)} pictures looked at, {bad} with something wrong')
sys.exit(bad > 0)
