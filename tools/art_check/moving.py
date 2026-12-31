# moving.py FOLDER : each frame as the running game drew it, against the same instant drawn again. They must be the same.
import sys, glob, numpy as np
from PIL import Image
D = sys.argv[1]; F = sorted(glob.glob(D + '/mov_*_a.png')); bad = 0
for f in F:
    a, b = (np.asarray(Image.open(x).convert('RGB')).astype(int) for x in (f, f.replace('_a.', '_b.')))
    n = int((np.abs(a - b).max(-1) > 60).sum())
    if n > 40: bad += 1; print(f.split('mov_')[1][:-6], n, 'dots trail behind')
print(f'{len(F)} moving frames compared, {bad} to look at')
sys.exit(bad > 0 or not F)
