# glide.py FOLDER : does anything shimmer when the camera slides? A dot an edge passes over changes once. One that
# changes and changes back is shimmer. Counted with the ink lines and without them; the lines should add very little.
import sys, glob, os, re, numpy as np
from PIL import Image
D = sys.argv[1]; T = 45
def load(n, k):
    L = sorted(glob.glob(f'{D}/glide_{n}_{k}_*.raw'), key=lambda f: int(f.rsplit('_', 1)[1][:-4])); o = []
    for f in L:
        b = np.fromfile(f, np.uint8); w, h = np.frombuffer(b[:8].tobytes(), np.uint32); o.append(b[8:].reshape(h, w))
    return np.stack(o).astype(np.int16)
def shimmer(s):
    """how many times each dot turns round by more than T"""
    n = np.zeros(s.shape[1:], np.uint8); hi = s[0].copy(); lo = s[0].copy(); way = np.zeros(s.shape[1:], np.int8)
    for x in s[1:]:
        up = (x - lo > T) & (way <= 0); dn = (hi - x > T) & (way >= 0)
        n += (up & (way < 0)) | (dn & (way > 0))
        way[up] = 1; way[dn] = -1
        hi = np.where(up, x, np.where(way >= 0, np.maximum(hi, x), x)); lo = np.where(dn, x, np.where(way <= 0, np.minimum(lo, x), x))
        hi = np.maximum(hi, x); lo = np.minimum(lo, x)
        hi[dn] = x[dn]; lo[up] = x[up]
    return n
for f in sorted(glob.glob(f'{D}/glide_*_0.png')):
    n = re.match(r'glide_(.*)_0.png', os.path.basename(f))[1]
    a, b = shimmer(load(n, 0)), shimmer(load(n, 1))
    print(f'{n}: {int((a > 0).sum())} dots shimmer with lines, {int((b > 0).sum())} without; twice or more {int((a > 1).sum())} / {int((b > 1).sum())}')
    m = np.asarray(Image.open(f).convert('RGB')).copy(); m[a > 1] = (0, 255, 0); Image.fromarray(m).save(f'{D}/shimmer_{n}.png')
