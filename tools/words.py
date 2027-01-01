#!/usr/bin/env python3
"""Lists every word the game can show, from the scripts, into scripts/copylist.gd. tools/build.sh runs this.
Each row: where it appears, the words ({1} is filled in by the game), and the host lines spoken with it."""
import re, os, json
os.chdir(os.path.dirname(os.path.abspath(__file__)) + "/../scripts")
SKIP = {"words","kit","sets","dress","mic","props","cards","copy","copylist","lib","btn","ui","wording","tests","garnish","voices"}
NAMES = {"wordpad":"Feedback page","g":"Everywhere","mini":"All mini games","title":"Main menu","setup":"Setting up a game","select":"Choosing characters","results":"Results","online":"Online","net":"Online","board":"Board game","airport":"Board: Airport","way":"Board game","lounge":"Board: Starlite Lounge","pool":"Board: Motel Pool","train":"Board: Sleeper Train","duel":"All mini games","postcard":"Practice card","sides":"Practice card","versus":"Team intro","studio":"Voice recorder","notes":"Feedback page","knobs":"Settings page","tune":"Settings page","arena":"All mini games","plat":"All mini games","stage":"Everywhere","knob":"Settings page"}
mini = open("mini.gd").read()
for i, n in re.findall(r'\{id = "(\w+)", name = "([^"]+)"', mini): NAMES[i] = n
STR = re.compile(r'"((?:[^"\\]|\\.)*)"')
FMT = re.compile(r'%[-+0-9.]*[sdf]')
NOT = re.compile(r'(?<![A-Za-z_])(load|has_node|get_node|find_child|get_meta|set_meta|has_meta|print|push_error|connect|is_action\w*|Input\.\w+|has_method|get_setting|set|get|emit_signal|name_to_tag|call|has|erase|tween_property|add_theme\w+|add_user_signal|begins_with|ends_with|sfx|G\.say|G\.then|_speak|remark|tell|req|ask|meet|go|shout|_put|_shout|tu|tv|replace|split|join|OS\.\w+|EnvPath|has_feature|open|tune)\($')
rows, seen = [], {}
def add(group, s, voice=()):
    if s in seen:
        r = seen[s]; r[2] += [v for v in voice if v not in r[2]]; group in r[0] or r[0].append(group); return
    seen[s] = [[group], s, list(voice)]; rows.append(seen[s])
def looks(s):
    if not re.search(r'[A-Za-z]{2}', FMT.sub('', s)): return False
    if re.search(r'://|^#|\.(gd|wav|png|cfg|json|txt|md|ttf|gdshader)\b|_|^[0-9a-f]{6}$|\\', s): return False
    return " " in s.strip() or s[0].isupper() or s[-1] in "!?."
files = sorted(f for f in os.listdir('.') if f.endswith('.gd') and f[:-3] not in SKIP)
order = ["title","select","setup","online","board","airport","lounge","pool","train","postcard","versus","mini"]
files.sort(key=lambda f: (order.index(f[:-3]) if f[:-3] in order else 50 if f[:-3] not in ("notes","knobs","tune","studio") else 90, NAMES.get(f[:-3], f)))
for f in files:
    k = f[:-3]; g = NAMES.get(k, k.capitalize()); L = open(f).read().split("\n"); infacts = False
    for n, line in enumerate(L):
        if line.startswith(("func ", "static func ")): infacts = "_facts" in line or "_save(" in line and k == "notes"
        if infacts or line.lstrip().startswith("#"): continue
        near = " ".join(L[max(0, n-1):n+2])
        voice = [v for v in re.findall(r'(?:say|_speak|remark)\("(\w+)"', near) if "%" not in v]
        pos = 0; quoted = []
        for m in STR.finditer(line):
            if "#" in STR.sub(lambda q: " " * len(q.group(0)), line[:m.start()]) : break
            quoted.append(m)
        who = re.search(r'\{id = "\w+", name = "([^"]+)"', line)
        per = re.match(r'\s*(\w+) = \{goal', line) or (re.match(r'\s*(\w+) = ', line) if k == "tune" else None)
        for m in quoted:
            s = m.group(1).replace('\\"', '"').replace("\\n", "\n"); a = line[:m.start()]; b = line[m.end():]
            if NOT.search(a) or re.match(r'\s*(:|= )', b) and not re.match(r'\s*:\s*$', b) and k != "tune": continue
            if re.search(r'(==|!=|\bin)\s*$', a) or re.match(r'\s*(==|!=|in\b)', b): continue
            if not looks(s) and s != "vs" and not (k == "usual" and re.search(r'\bo = \[', a) and s.isalpha()): continue
            t = s
            if re.search(r'\+\s*$', a) and not re.search(r'%\s*$', a): t = "%s" + t
            if re.match(r'\s*(%\s*(\[([^\[\]]|\[[^\]]*\])*\]|[\w.]+(\([^)]*\))?)\s*)?\+[^=]', b): t = t + "%s"
            if s.endswith(' ') and not t.endswith('%s'): t += '%s'
            if s.startswith(' ') and not t.startswith('%s'): t = '%s' + t
            i = [0]
            def num(_): i[0] += 1; return "{%d}" % i[0]
            t = FMT.sub(num, t).replace("%%", "%")
            grp = who.group(1) if who else NAMES.get(per.group(1), g) if per else g
            if k == "tune" and per: grp = NAMES.get(per.group(1), g) + ": settings"
            add(grp, t, voice)
src = open("garnish.gd").read()
for i, (n, l) in enumerate(re.findall(r'\{n = "([^"]+)".*?line = "([^"]+)"', src)):
    add("Characters", n, ["hi_%d" % i]); add("Characters", l, ["hi_%d" % i])
v = open("voices.gd").read()
plain = lambda s: re.sub(r'[^a-z0-9]+', ' ', s.lower()).strip()
by = {plain(r[1]): r for r in rows}
for m in re.finditer(r'^\t\t\["(\w+)", "([^"]*)", "((?:[^"\\]|\\.)*)"\]', v, re.M):
    key, _, s = m.groups(); r = by.get(plain(s))
    if r: r[2][:] = [key] + [x for x in r[2] if x != key]
    if not r or r[1] != s: add("What the host says", s, [key])
crew = v[v.index("const CREW"):v.index("const PART")]
for i, l in enumerate(re.findall(r'^\t\[(.*)\],$', crew, re.M)):
    for j, s in enumerate(STR.findall(l)): add("What the host says", s, [["in","up","won","lost"][j] + "_%d" % i])
for i, n in re.findall(r'\{id = "(\w+)", name = "([^"]+)"', mini):
    own = re.search(r'\{id = "%s".*?voice = "(\w+)"' % i, mini)     # a renamed game has a line of its own
    if n in seen: seen[n][2][:] = ["g_" + (own.group(1) if own else i)]
real = set(re.findall(r'^\t\t\["(\w+)", ', v, re.M)) | {p + str(i) for p in ("hi_", "in_", "up_", "won_", "lost_") for i in range(12)} | {"g_" + i for i, _ in re.findall(r'\{id = "(\w+)", name = "([^"]+)"', mini)} | {"g_" + i for i in re.findall(r'voice = "(\w+)"', mini)}
for r in rows: r[2] = [x for x in r[2] if x in real]
# lines that go together but are not next to each other in the scripts, and pairs that only look like they do
for k, x in {"Golden shaker!": "bought", "Happy hour": "happy", "A toast": "toast", "Split the bill": "split", "Wrong stool": "stool", "Closing time": "closing", "A new shaker appears": "fresh", "The register": "till", "{1} takes all {2}": "till", "{1} earns 6 tips": "happy", "Everyone takes a drink": "toast", "{1} and {2} swap places": "stool", "Who is thirsty?": "give", "Go!": "go", "Go": "", "Next mini game": "next", "Last round": "last", "Paused": "pause", "Play again": "again", "Game skipped": "skip", "Practice": "teach", "Banana peel": "peel", "Board game": "", "Your name": "", "The golden shaker": "shaker"}.items():
    if k not in seen: print("not in the game any more:", k); continue
    seen[k][2][:] = [x] + [y for y in seen[k][2] if y != x] if x else []
out = 'class_name CopyList\n## Made by tools/words.py. Do not edit: change words inside the game, or in the scripts.\nconst ALL := [\n'
out += "".join("\t%s,\n" % json.dumps(r, ensure_ascii=False) for r in rows) + "]\n"
open("copylist.gd", "w").write(out)
print(len(rows), "pieces of text listed")
