# borders.py FOLDER : reads what the border check printed, and leaves out what loose.txt says may stick out.
import sys, os, re
D = sys.argv[1]; ok = {}
for l in open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'loose.txt')):
    l = l.split('#')[0].split()
    if l: ok[l[0]] = l[1:]
# 'player' stands for the colour of whoever is playing
CAST = set(re.findall(r'"([0-9a-f]{6})"', open('scripts/kit.gd').read()))
seen = bad = 0
for l in open(f'{D}/borders.txt'):
    if l.startswith('SPILLED'): seen += 1; continue
    m = re.match(r'SPILL (\w+): (\w+) on', l)
    if m and (m[2] in ok.get(m[1], []) or 'player' in ok.get(m[1], []) and m[2] in CAST): continue
    bad += 1; print(l.strip()[:200])
want = len(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'games.txt')).read().split()) + 3
if seen != want: bad += 1; print(f'only {seen} of {want} scenes were looked at')
print(f'{seen} scenes measured, {bad} patterns over a border'); sys.exit(bad > 0)
