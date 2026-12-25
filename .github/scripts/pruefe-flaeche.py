#!/usr/bin/env python3
"""
pruefe-flaeche.py — Schreibflächen, Lücken und Tafeln auf Papier.

    python3 .github/scripts/pruefe-flaeche.py [--bilder ORDNER]

P1  Die Lösung einer Lücke fehlt im PDF und steht da, wenn die Klasse sie
    aufgedeckt hat oder der Handzettel der der Lehrkraft ist. `solution:` steht
    nie auf den Folien. Ohne Lehrkraft (`students`) fehlt beides im HTML-Pult.
P2  Ein Strich auf einer Fläche und in einer Lücke sitzt auf einen Bildpunkt:
    auf der Folie, der Schrittseite, dem Handzettel.
P3  Flächen und Lücken ohne Namen heißen im Browser wie auf Papier. Daran
    hängt, was eine Klasse geschrieben hat.
P4  Eine Tafel ist eine Seite hinter ihrer Folie, heißt „2 + Tafel 1“ und
    zählt nicht mit. Leere und gelöschte erscheinen nicht, verwaiste am Ende.
P5  Die Lösung steht auf der Grundlinie des Satzes, und die Linie der Lücke
    läuft nicht durch sie hindurch.
P6  Jedes Raster bleibt in seinem Rahmen, auch neben anderem und mit `1fr`,
    sitzt darin mittig, und seine Punkte sind rund.
P7  Falsche Angaben brechen mit einer Meldung ab, die den Ausweg nennt.
P9  Eine lange Lösung bricht in ihrer Lücke um, mit Abstand zwischen den
    Zeilen. `frame: "box"` steht in einer Hochzahl, wo eine Linie wie ein
    Bruch aussähe. Auf dunkler Karte ist die Lösung zu lesen, auf dunkler
    Fläche das Raster, und runde Ecken bleiben rund.
P10 Die Seitenzahl liegt über dem Inhalt der Folie.
P11 `height: 1fr` nimmt auch nach `#pause`, in `anim`, in einer Karte und in
    einer Spalte nur den Rest der Folie, im HTML wie im PDF; auch an `rect`,
    `square`, `ellipse`, `circle`, `image` und in einem `stack`.
P12 Eine Lücke ohne `width` bleibt in ihrer Spalte und in ihrer Zelle.
P8  Ein Deck ohne Flächen und Lücken bekommt nichts davon ins HTML, und die
    vier Gründe der Tafel bleiben klein.

Rückgabewert 0, wenn alles stimmt, sonst 1. Braucht poppler-utils.
"""
import glob, html, json, os, re, subprocess, sys, tempfile

WURZEL = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
VERSION = re.search(r'^version\s*=\s*"([^"]+)"',
                    open(os.path.join(WURZEL, "typst.toml"), encoding="utf-8").read(),
                    re.M).group(1)
IMPORT = f'#import "@preview/typstage:{VERSION}": *\n'
KOPF = ('#show: presentation.with(title: [Deck], pages: sys.inputs.at("p", default: "slide"), '
        'handout: if "h" in sys.inputs { int(sys.inputs.h) } else { false })\n')
SCHRITT, ZETTEL = ("--input", "p=step"), ("--input", "h=2")
LEHRKRAFT = ("--input", "typstage-audience=teacher")
BILDER = sys.argv[sys.argv.index("--bilder") + 1] if "--bilder" in sys.argv else None
klagen, anzahl = [], 0


def soll(gut, was, mehr=None):
    global anzahl
    anzahl += 1
    print(("  ok    " if gut else "  FEHLT ") + was
          + ("" if gut or mehr is None else "  -- " + str(mehr)[:400]))
    if not gut:
        klagen.append(was)


_tmp = tempfile.TemporaryDirectory(prefix="typstage-flaeche-")
TMP = _tmp.name
PAKET = os.path.join(TMP, "pkg")
os.makedirs(os.path.join(PAKET, "preview", "typstage"))
os.symlink(WURZEL, os.path.join(PAKET, "preview", "typstage", VERSION))
unruhig = []


def typst(quelle, ziel, *mehr, erg=None, befehl="compile"):
    if erg is not None:
        mehr += ("--input", "typstage-annotations=" + json.dumps(erg))
    r = subprocess.run(["typst", befehl, "--root", TMP, "--package-path", PAKET,
                        quelle, *([ziel] if ziel else []), *mehr], capture_output=True, text=True)
    if re.search(r"converge|stabilize", r.stderr):
        unruhig.append((os.path.basename(quelle), mehr[:4]))
    return r


def deck(name, inhalt, kopf=KOPF):
    p = os.path.join(TMP, name + ".typ")
    with open(p, "w", encoding="utf-8") as f:
        f.write(IMPORT + kopf + inhalt)
    return p


def pdf(name, quelle, *mehr, **k):
    ziel = os.path.join(TMP, name + ".pdf")
    r = typst(quelle, ziel, *mehr, **k)
    if r.returncode:
        soll(False, f"{name} übersetzt", r.stderr)
        return None
    if BILDER:
        os.makedirs(BILDER, exist_ok=True)
        subprocess.run(["pdftoppm", "-r", "72", "-png", ziel, os.path.join(BILDER, name)])
    return ziel


def aus_html(name, quelle, *mehr, **k):
    ziel = os.path.join(TMP, name + ".html")
    r = typst(quelle, ziel, "--features", "html", "--format", "html", *mehr, **k)
    if r.returncode:
        soll(False, f"{name} als HTML", r.stderr)
        return ""
    return open(ziel, encoding="utf-8").read()


def seitentexte(p):
    """Der Text jeder Seite, Leerraum zusammengezogen."""
    if not p:
        return []
    roh = subprocess.run(["pdftotext", p, "-"], capture_output=True, text=True).stdout
    return [" ".join(s.split()) for s in roh.split("\f")[:-1]]


def woerter(p):
    """Wort -> alle (Seite, links, oben, rechts, unten)."""
    raus, s = {}, 0
    roh = subprocess.run(["pdftotext", "-bbox", p, "-"], capture_output=True, text=True).stdout if p else ""
    for z in roh.splitlines():
        s += "<page " in z
        m = re.search(r'<word xMin="([\d.]+)" yMin="([\d.]+)" xMax="([\d.]+)" yMax="([\d.]+)">(.*)</word>', z)
        if m:
            raus.setdefault(html.unescape(m.group(5)), []).append(
                (s, *(float(m.group(i)) for i in range(1, 5))))
    return raus


def bilder(p, dpi):
    """Jede Seite als (Breite, Höhe, Zeilen aus RGB-Bytes)."""
    if not p:
        return []
    stamm = p[:-4] + "-bild"
    subprocess.run(["pdftoppm", "-r", str(dpi), "-aa", "no", "-aaVector", "no", p, stamm], check=True)
    raus = []
    for f in sorted(glob.glob(stamm + "-*.ppm")):
        roh = open(f, "rb").read()
        m = re.match(rb"P6\s+(\d+)\s+(\d+)\s+255\s", roh)
        b, h, o = int(m.group(1)), int(m.group(2)), m.end()
        raus.append((b, h, [roh[o + j * b * 3: o + (j + 1) * b * 3] for j in range(h)]))
        os.remove(f)
    return raus


def kasten(bild, farbe):
    """Umriss einer reinen Farbe in Bildpunkten: links, oben, rechts, unten."""
    b, h, zeilen = bild
    l, r, o, u = b, -1, None, None
    for j, z in enumerate(zeilen):
        i = z.find(farbe)
        while i >= 0 and i % 3:
            i = z.find(farbe, i + 1)
        if i < 0:
            continue
        k = z.rfind(farbe)
        while k % 3:
            k = z.rfind(farbe, 0, k + 2)
        l, r, u = min(l, i // 3), max(r, k // 3), j
        o = j if o is None else o
    return None if o is None else (l, o, r + 1, u + 1)


ROT, BLAU = b"\xff\x00\x00", b"\x00\x00\xff"


def strich(an, *punkte, nr=1, f="#ff0000", w=4):
    p, x, y = [], 0, 0
    for a, b in punkte:
        a, b = round(a * 10), round(b * 10)
        p += [a - x, b - y]
        x, y = a, b
    return {"i": f"aaaaaa-{nr}", "an": an, "f": f, "w": w, "p": p}


def dokument(**k):
    return {"v": 1, "art": "typstage-klasse", "format": [841.89, 473.56], **k}


# ── P1: Lösungen ────────────────────────────────────────────────────────────
print("P1 — die Lösung einer Lücke")
L = deck("loesung", '''== Eins
Vorn #gap("eine")[Zimt] hinten, #gap(solution: [Pfeffer])[Salbei] und
#gap("schritt", reveal: auto)[Minze]. #ink-area("feld", height: 60pt, solution: [Kerbel])
''')
WORTE = ("Zimt", "Salbei", "Minze", "Pfeffer", "Kerbel")


def stehen(p):
    t = " ".join(seitentexte(p))
    return [w for w in WORTE if w in t]


offen = dokument(luecken={"eine": {"auf": True}, "schritt": {"auf": False}})
for was, p, erwartet in (
        ("ohne Ergänzungen leer", pdf("p1", L), []),
        ("auch Schritt für Schritt ohne die der anderen Lücken", pdf("p1s", L, *SCHRITT), ["Minze"]),
        ("mit `teacher` als Folien leer", pdf("p1f", L, *LEHRKRAFT), []),
        ("mit `students` auch Schritt für Schritt leer",
         pdf("p1k", L, *SCHRITT, "--input", "typstage-audience=students"), []),
        ("Handzettel der Klasse leer", pdf("p1h", L, *ZETTEL), []),
        ("Handzettel der Lehrkraft hat alle", pdf("p1t", L, *ZETTEL, *LEHRKRAFT), list(WORTE)),
        ("`auf` deckt nur diese auf, und `auf: false` schlägt den Schritt",
         pdf("p1a", L, erg=offen), ["Zimt"]),
        ("`auf: false` auch auf den Schrittseiten", pdf("p1as", L, *SCHRITT, erg=offen), ["Zimt"]),
        ("mit Ergänzungen ist ein gezeigter Schritt offen",
         pdf("p1e", L, erg=dokument()), ["Minze"]),
        ("Handzettel einer Klasse nie mit Lösungen, auch nicht mit `teacher`",
         pdf("p1x", L, *ZETTEL, *LEHRKRAFT, erg=offen), ["Zimt"])):
    ist = stehen(p)
    soll(p and ist == erwartet, was, ist)
FUER = r'<template class="ts-solution" data-for="([^"]*)">(.*?)</template>'
fuer = dict(re.findall(FUER, aus_html("p1", L), re.S))
soll({k: re.sub("<.*?>", "", v) for k, v in fuer.items()}
     == {"eine": "Zimt", "f:Eins/l2": "Pfeffer", "schritt": "Minze", "feld": "Kerbel"},
     "im Pult hängt jede an ihrem Namen", fuer)
klasse = aus_html("p1k", L, "--input", "typstage-audience=students")
soll(klasse and not re.findall(FUER, klasse, re.S) and "Pfeffer" not in klasse
     and "Kerbel" not in klasse, "mit `students` ist im Browser keine Musterlösung")

# ── P2: Lage der Striche ────────────────────────────────────────────────────
print("P2 — Striche sitzen")
# Der Körper ist blau und so groß, wie er heißt; der rote Rahmen steht 10pt
# innen. Im Bild muss das Blau rundum gleich weit vom Rot entfernt sein.
P2 = deck("lage", '''#set align(center + horizon)
== Davor
A
== Fläche
#side-by-side[x][#anim[#ink-area("f", width: 200pt, height: 100pt, fill: rgb("#0000ff"), stroke: none)]]
== Lücke
Wort #box(gap("g", width: 200pt, height: 100pt)) Wort
== Ende
B
''')
RAHMEN = [(10, 10), (190, 10), (190, 90), (10, 90), (10, 10)]
# Der Kameraausschnitt `k` darf hier nichts verschieben.
E2 = dokument(striche=[strich("flaeche:f", *RAHMEN) | {"k": [.2, .2, .5, .5]},
                       strich("flaeche:g", *RAHMEN, nr=2) | {"k": [.1, .3, .5, .5]}])
for was, mehr, dpi, grad in (("Folie", (), 144, 1), ("Schrittseite", SCHRITT, 144, 1),
                             ("Handzettel", ZETTEL, 288, None)):
    p = pdf("p2" + was[0], P2, *mehr, erg=E2)
    rot = [(b, kasten(b, ROT)) for b in bilder(p, dpi)]
    rot = [(b, r) for b, r in rot if r]
    if not rot:
        soll(False, f"{was}: der Strich ist da")
        continue
    # Fläche: gegen das Blau. Auf dem Handzettel stehen beide auf einem Blatt.
    b, r = rot[0]
    q = kasten(b, BLAU)
    f = (q[2] - q[0]) / 200 if q else 1
    if was == "Handzettel":
        # nur die Zeilen der Fläche, sonst zählte die Lücke darunter mit
        r = kasten((b[0], q[3], b[2][:q[3]]), ROT) if q else r
    ab = [r[0] - q[0] - 8 * f, r[1] - q[1] - 8 * f, q[2] - r[2] - 8 * f, q[3] - r[3] - 8 * f] if q else [99]
    soll(max(map(abs, ab)) <= 1.01, f"{was}: auf der Fläche, höchstens ein Bildpunkt daneben", ab)
    # Lücke: die Größe des Rahmens, 184 auf 84pt, und seine Mitte zwischen den
    # Wörtern links und rechts der Lücke.
    if was != "Handzettel":
        b, r = rot[-1]
        f = dpi / 72
        ab = [r[2] - r[0] - 184 * f, r[3] - r[1] - 84 * f]
        soll(max(map(abs, ab)) <= 1.01, f"{was}: in der Lücke, unverzerrt", ab)
        ws = woerter(p).get("Wort", [])[-2:]
        mitte = (ws[0][3] + ws[1][1]) / 2 * f if len(ws) == 2 else 0
        soll(abs((r[0] + r[2]) / 2 - mitte) <= 1.5,
             f"{was}: in der Lücke, mittig zwischen den Wörtern", ((r[0] + r[2]) / 2, mitte))

# ── P3: Namen ───────────────────────────────────────────────────────────────
print("P3 — ohne Namen heißt es im Browser wie auf Papier")
EINS = '''#gap[a] #anim[#gap[b]] #ink-area(height: 30pt)
#alternatives[#gap[c]][#gap[d] #gap("n")[e]]
#gap[viel Platz] #ink-area(height: 30pt)
'''
P3 = deck("namen", "== Erste\n" + EINS + "= Teil\n== Danach\n" + EINS + "== Danach\n" + EINS)
NAMEN = [f"{s}/{k}" for s in ("f:Erste", "f:Danach", "f:Danach~2")
         for k in ("l1", "l2", "a1", "l3", "l4", "n", "l6", "a2")]
NAMEN = ["n" if x.endswith("/n") else x for x in NAMEN]
ist = [html.unescape(n) for n in re.findall(r'data-fl-name="([^"]*)"', aus_html("p3", P3))]
soll(sorted(ist) == sorted(NAMEN), "im Browser", ist)
for was, mehr in (("Folie", ()), ("Schrittseiten", SCHRITT), ("Handzettel", ZETTEL)):
    r = typst(P3, None, "<typstage-flaeche-hier>", "--field", "value", *mehr, befehl="query")
    ist = json.loads(r.stdout or "[]")
    soll(set(ist) == set(NAMEN) and (mehr == SCHRITT or sorted(ist) == sorted(NAMEN)),
         was, r.stderr or ist)
# Der Name allein genügt nicht: Es muss auch an der richtigen Stelle stehen.
p = pdf("p3t", P3, erg=dokument(luecken={"f:Danach/l6": {"t": "Zimt"}}))
t = seitentexte(p)
soll([i for i, s in enumerate(t) if "Zimt" in s] == [3], "der Text steht auf seiner Folie", t)

# ── P4: Tafeln ──────────────────────────────────────────────────────────────
print("P4 — Tafeln")
P4 = deck("tafel", '#let g = context [Gesamt #info().slide.total Nummer #info().slide.number]\n'
          '== Eins\n#g\n== Zwei\n#anim[#g]\n== Drei\n#g\n== Vier\n#g #contents()\n')


def tafel(n):
    return strich(f"tafel:tafel-aaaaaa-{n}", (100, 100), (300, 200), nr=n)


E4 = dokument(striche=[tafel(n) for n in (1, 2, 3, 5, 6)],
              folien={"f:Weg": {"titel": "Früher", "nr": 9}},
              tafeln={"tafel-aaaaaa-1": {"nach": "f:Zwei", "nr": 2, "grund": "karo"},
                      "tafel-aaaaaa-2": {"nach": "f:Zwei", "nr": 1, "grund": "koordinaten"},
                      "tafel-aaaaaa-3": {"nach": "f:Vier", "nr": 1, "grund": "leer"},
                      "tafel-aaaaaa-4": {"nach": "f:Eins", "nr": 1, "grund": "karo"},
                      "tafel-aaaaaa-5": {"nach": "f:Eins", "nr": 2, "grund": "karo", "weg": True},
                      "tafel-aaaaaa-6": {"nach": "f:Weg", "nr": 1, "grund": "punkte"}})


def art(s):
    m = re.search(r"(\d+) \+ (?:Tafel|Board) (\d+)", s)
    return (f"{m.group(1)}+{m.group(2)}" if m else "rest" if "Früher" in s
            else (re.search(r"Nummer (\d+)", s) or [0, "t"])[1])


for was, mehr, erwartet in (
        ("Folien", (), ["t", "1", "2", "2+1", "2+2", "3", "4", "4+1", "rest"]),
        ("Schrittseiten: einmal, nach der letzten", SCHRITT,
         ["t", "1", "t", "2", "2+1", "2+2", "3", "4", "4+1", "rest"])):
    t = seitentexte(pdf("p4", P4, *mehr, erg=E4))
    ist = [art(s) for s in t]
    # Folie 2 hat einen Schritt davor, auf dem noch nichts steht.
    soll(ist == erwartet or (mehr and [x for x in ist if x != "t"] == erwartet[1:2] + erwartet[3:]),
         was, ist)
    # Die mit `nr: 1` ist die mit den Achsen; ihre Kennung ist die spätere.
    eins = [s for s in t if art(s) == "2+1"]
    soll(len(eins) == 1 and "−" in eins[0], was.split(":")[0] + ": in der Reihenfolge von `nr`", eins)
    soll(all("Gesamt 4" in s for s in t if "Nummer" in s), was.split(":")[0] + ": die Gesamtzahl bleibt")
t = " ".join(seitentexte(pdf("p4h", P4, *ZETTEL, erg=E4)))
soll(re.findall(r"\d \+ (?:Tafel|Board) \d", t.replace("Tafel", "Board"))
     == ["2 + Board 1", "2 + Board 2", "4 + Board 1"], "Handzettel", t)
rot = [i for i, b in enumerate(bilder(pdf("p4b", P4, erg=E4), 36)) if kasten(b, ROT)]
soll(rot == [3, 4, 7, 8], "auf jeder Tafel steht ihr Strich", rot)

# ── P5: Grundlinie ──────────────────────────────────────────────────────────
print("P5 — Grundlinie und Linie der Lücke")
FAELLE = {"9": "", "y_2": "$y_2$", "1/2": "$1/2$", "x_1^2/y_2": "$x_1^2/y_2$"}
P5 = deck("linie", "#set text(font: \"Libertinus Serif\")\n" + "".join(
    f'== F{i}\nDavor #text(fill: rgb("#0000ff"), gap("l{i}", color: rgb("#ff0000"))[Mitte {m}]) '
    "danach\n" for i, m in enumerate(FAELLE.values())))
p = pdf("p5", P5, erg=dokument(luecken={f"l{i}": {"auf": True} for i in range(4)}))
w, seiten = woerter(p), bilder(p, 144)
for i, name in enumerate(FAELLE):
    y = [w.get(x, [(0, 0, 0)] * 4)[i][2] for x in ("Davor", "Mitte", "danach")]
    soll(y[0] and max(y) - min(y) <= 0.35, f"{name}: eine Grundlinie", y)
    r, q = kasten(seiten[i + 1], ROT), kasten(seiten[i + 1], BLAU)
    soll(r and q and r[3] < q[3] and (r[3] <= q[3] - 3), f"{name}: die Linie liegt darunter", (r, q))

# ── P6: Raster ──────────────────────────────────────────────────────────────
print("P6 — Raster")
RASTER = {"Karos": '"squares"', "Linien": '"lines"', "Punkte": '"dots"',
          "Koordinaten": "(x: (-5, 5), y: (-3, 3), labels: none)",
          "Koordinaten, ungleich": "(x: (0, 1), y: (0, 60), step: (0.1, 10), equal: false, labels: none)"}
WIRTE = {"neben anderem": '#side-by-side[x \\ x \\ x][{}]', "allein": "{}"}


def flaeche(raster, wirt, hoehe):
    return wirt.format(f'#ink-area(grid: {raster}, height: {hoehe}, fill: white, '
                       f'stroke: 1pt + rgb("#0000ff"))')


RF = [(n, w, h) for n in RASTER for w in WIRTE for h in ("131pt", "1fr")]
seiten = bilder(pdf("p6", deck("raster", "#set align(center + horizon)\n" + "".join(
    "==\n" + flaeche(RASTER[n], WIRTE[w], h) + "\n" for n, w, h in RF))), 144)[1:]
leer = bilder(pdf("p6l", deck("rasterlos", "#set align(center + horizon)\n" + "".join(
    "==\n" + flaeche("none", WIRTE[w], h) + "\n" for n, w, h in RF))), 144)[1:]
for n in RASTER:
    raus = []
    for (m, w, h), a, l in zip(RF, seiten, leer):
        if m != n:
            continue
        q = kasten(l, BLAU)
        # Umriss dessen, was das Raster dazutut
        zeilen = [j for j in range(a[1]) if a[2][j] != l[2][j]]
        spalten = [i for j in zeilen for i in range(0, a[0]) if a[2][j][3 * i:3 * i + 3] != l[2][j][3 * i:3 * i + 3]]
        if not zeilen:
            raus.append((w, h, "leer"))
            continue
        o, u, li, re_ = q[1] - zeilen[0], zeilen[-1] + 1 - q[3], q[0] - min(spalten), max(spalten) + 1 - q[2]
        if max(o, u, li, re_) > 1:
            raus.append((w, h, "ragt hinaus", (li, o, re_, u)))
        # Karos und Punkte teilen den Rest gleich auf.
        if n in ("Karos", "Punkte") and (abs(o - u) > 2 or abs(li - re_) > 2):
            raus.append((w, h, "nicht mittig", (li, o, re_, u)))
        if n == "Punkte":
            # Erster Punkt: zusammenhängende Zeilen und Spalten von der Ecke aus.
            hoch = next(k for k in range(1, 99) if zeilen[0] + k not in zeilen)
            erste = sorted({i for i in range(a[0]) for j in zeilen[:hoch]
                            if a[2][j][3 * i:3 * i + 3] != l[2][j][3 * i:3 * i + 3]})
            breit = next(k for k in range(1, 99) if erste[0] + k not in erste)
            if abs(hoch - breit) > 1 or hoch < 2:
                raus.append((w, h, "unrund", (breit, hoch)))
    soll(not raus and len(seiten) == len(RF), n, raus)

# ── P7: Meldungen ───────────────────────────────────────────────────────────
print("P7 — Meldungen")
for ruf, satz in (
        ('#gap("9")', "a gap without an answer needs a width; for an answer write gap[9]"),
        ('#gap("n", "9")', 'the answer of a gap is content, not string. Write gap("n")[9]'),
        ("#gap(9)", "a gap takes its answer as content"),
        ('#gap(width: 3em)', "gap() takes the answer, a name, or a name and the answer"),
        ('#gap("n", width: 3em, reveal: auto)', "has nothing to reveal here"),
        ('#gap("n", width: 3em, tap: "reveal")', "has nothing to reveal"),
        ("#gap(answer: 9)[9]", "gap() does not know answer"),
        ("#gap[9#footnote[x]]", "footnote"),
        ('#ink-area(grid: "karo")', 'does not know "karo"'),
        ("#ink-area(grid: 3)", "ink-area(grid: …) got int"),
        ("#ink-area(grid: (x: (5, -5), y: (0, 1)))", "wants x as a range from small to large"),
        ("#ink-area(grid: (x: (0, 5)))", "wants y as a range"),
        ("#ink-area(grid: (x: (0, 5), y: (0, 5), schritt: 1))", 'has no entry "schritt"'),
        ("#ink-area(grid: (x: (0, 5), y: (0, 5), step: 0))", "wants step as a number above 0"),
        ("#ink-area(grid: (x: (0, 5), y: (0, 5000)))", "lines along y, more than"),
        ('#ink-area(cell: 1pt)', "at least 4pt"),
        ('#ink-area("a", [b])', "takes one name at most"),
        ('#ink-area(" a")', "wants a name of"),
        ('#ink-area("slide")', "needs another name"),
        ('#gap(frame: "rund")[9]', "frame"),
        ('#scene(x => gap[9], stops: (1, 2))', "gap() cannot stand in the drawing of a scene"),
        ('#scene(x => ink-area(width: 90pt, height: 60pt), stops: (1, 2))',
         "ink-area() cannot stand in the drawing of a scene"),
        ('#gap("a")[9] #ink-area("a")', "names a gap (slide 1) and an ink-area (slide 1)"),
        ('#textbox("a")\n== B\n#gap("a")[9]', "names a textbox (slide 1) and a gap (slide 2)"),
        ('#ink-area(fill: "red")', 'ink-area(fill: …) is a colour, none or auto, not "red"'),
        ("#ink-area(width: 5)", "ink-area(width: …) is a length or a share such as 60%, not 5"),
        ('#ink-area(stroke: "x")', "ink-area(stroke: …) is a stroke such as"),
        ('#ink-area(enter: "x")', 'ink-area(enter: "x")'),
        ('#gap(color: "red")[2]', 'gap(color: …) is a colour or auto, not "red"'),
        ("#fit[#ink-area()]", "ink-area() cannot stand inside fit()"),
        ("Text#footnote[Fuß #gap[9]]", "gap() cannot stand in a footnote"),
        ("Text#footnote[Fuß #ink-area()]", "ink-area() cannot stand in a footnote"),
        ("#speaker-note[Die #gap[9].]", "gap() cannot stand in a speaker note or a solution"),
        ("#slide(title: [B], note: [GEHEIM])[c]", 'slide() stands in the text of a slide (the slide "A")'),
        ("#block[#section[B]]", "section() stands in the text of a slide")):
    r = typst(deck("meldung", "== A\n" + ruf + "\n"), os.path.join(TMP, "x.pdf"))
    soll(r.returncode and satz in r.stderr, ruf, r.stderr or "übersetzt")
quelle = deck("gut", '== A\n#gap("a")[9] #gap("a")[9]\n== B\n#ink-area("b", height: 9pt)\n'
              '== C\n#ink-area(<b>, height: 9pt)\n')
r = typst(quelle, os.path.join(TMP, "x.pdf"))
soll(not r.returncode, "ein Name an zwei Lücken, an zwei Flächen ist erlaubt", r.stderr)

r = typst(deck("danach", "== A\n#scene(x => [#x], stops: (1, 2)) #gap[9]\n"), os.path.join(TMP, "x.pdf"))
soll(not r.returncode, "nach einer Szene darf wieder eine Lücke stehen", r.stderr)

# ── P9: Umbruch, Kasten, dunkler Grund ──────────────────────────────────────
print("P9 — lange Lösungen, Kasten, dunkler Grund")
SATZ = ("die Ableitung der Funktion an der Stelle null ist gerade die Steigung ihrer Tangente dort, "
        "und wer sie kennt, kennt auch die beste lineare Näherung in der Nähe dieser Stelle")
LANG = {"12em": "width: 12em, ", "100%": "width: 100%, ", "ohne Breite": ""}
P9 = deck("lang", "#set text(size: 20pt)\n" + "".join(
    f'== F{i}\n#text(fill: rgb("#0000ff"), gap("l{i}", {b}color: rgb("#ff0000"))[{SATZ}])\n' for i, b in enumerate(LANG.values())))
p = pdf("p9", P9, erg=dokument(luecken={f"l{i}": {"auf": True} for i in range(3)}))
w, seiten = woerter(p), bilder(p, 144)
for i, name in enumerate(LANG):
    da = [x[1:] for t in dict.fromkeys(SATZ.split()) for x in w.get(t, []) if x[0] == i + 2]
    r = kasten(seiten[i + 1], BLAU) if len(seiten) > i + 1 else None
    soll(da and r and min(x[0] for x in da) >= r[0] / 2 - 1 and max(x[2] for x in da) <= r[2] / 2 + 1
         and r[0] / 2 >= 20 and r[2] / 2 <= 822, f"{name}: die Lösung bleibt über ihrer Linie", (r, da))
    y = sorted({round(x[3], 1) for x in da})
    soll(len(y) > 1 and min(b - a for a, b in zip(y, y[1:])) >= 20, f"{name}: Zeilen mit Abstand", y)

P9K = deck("kasten", '== A\nGrund #text(fill: rgb("#ff0000"), $x^#gap("h", frame: "box")[2]$)\n')
p = pdf("p9k", P9K)
if p:
    r, g = kasten(bilder(p, 144)[1], ROT), woerter(p)["Grund"][-1]
    soll(r and r[1] / 2 < g[2] and r[3] - r[1] > 30, "der Kasten einer Hochzahl steht oben", (r, g))


def hell(rgb):
    k = [x / 255 for x in rgb]
    k = [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in k]
    return .2126 * k[0] + .7152 * k[1] + .0722 * k[2]


def kontrast(bild, l, o, r, u, grund):
    """Der größte Kontrast eines Bildpunkts im Ausschnitt gegen `grund`."""
    g = hell(grund)
    ist = [hell(bild[2][j][3 * i:3 * i + 3]) for j in range(int(o), int(u)) for i in range(int(l), int(r))]
    return max(((max(x, g) + .05) / (min(x, g) + .05) for x in ist), default=0)


P9D = deck("dunkel", '''== A
#block(fill: rgb("#0b1020"), inset: 12pt)[#set text(fill: white); Karte #gap("d")[Antwort]]
== B
#ink-area(grid: "squares", height: 200pt, width: 300pt, fill: rgb("#0000ff"), stroke: none, radius: 40pt)
== C
#ink-area(grid: (x: (0, 0.000001), y: (0, 2), step: (0.00000025, 1), equal: false), height: 200pt)
''')
p = pdf("p9d", P9D, erg=dokument(luecken={"d": {"auf": True}}))
if p:
    s, x = bilder(p, 144), woerter(p).get("Antwort", [(0, 0, 0, 0, 0)])[0]
    k = kontrast(s[1], *(2 * v for v in x[1:]), (11, 16, 32))
    soll(k >= 7, "die Lösung auf dunkler Karte", k)
    q = kasten(s[2], BLAU)
    k = kontrast(s[2], (q[0] + q[2]) // 2 - 60, (q[1] + q[3]) // 2 - 60,
                 (q[0] + q[2]) // 2 + 60, (q[1] + q[3]) // 2 + 60, (0, 0, 255))
    soll(k >= 1.5, "das Raster auf dunkler Fläche", k)
    ecke = {bytes(s[2][2][j][3 * i:3 * i + 3]) for i in range(q[0], q[0] + 14) for j in range(q[1], q[1] + 14)}
    soll(len(ecke) == 1, "kein Raster in der runden Ecke", ecke)
    t = seitentexte(p)[3]
    soll(all(re.search(r"0[.,]000000" + z + r"\b", t) for z in ("25", "5", "75")), "kleine Schritte stehen ausgeschrieben an der Achse", t)

# ── P10: Seitenzahl ─────────────────────────────────────────────────────────
print("P10 — die Seitenzahl liegt oben")
p = pdf("p10", deck("zahl", "== A\n#context place(top + left, dx: -200pt, dy: -200pt, "
                    'rect(width: 1500pt, height: 900pt, fill: rgb("#0000ff")))\n'))
b = bilder(p, 144)[1]
blau = sum(z.count(BLAU) for z in b[2])
soll(0 < blau < b[0] * b[1] - 40, "über einer gefüllten Fläche", (blau, b[0] * b[1]))

# ── P11: 1fr ────────────────────────────────────────────────────────────────
print("P11 — `height: 1fr` nimmt den Rest der Folie")
BL = '#ink-area(height: 1fr, fill: none, stroke: 1pt + rgb("#0000ff"))'
WO = {"ohne alles": "Vor\n\n" + BL, "nach #pause": "Vor\n#pause\n" + BL, "in anim": f"Vor\n#anim[{BL}]",
      "in anim, mit Text danach": f"Vor\n#anim[{BL}]\nNach",
      "in einer Karte": f"Vor\n#pause\n#card[{BL}]", "in einer Spalte": f"Vor\n#pause\n#side-by-side[{BL}][x]",
      "zwei teilen sich den Platz": f"{BL}\n#pause\n{BL}"}
P11 = deck("rest", "".join(f"== R{i}\n{r}\n" for i, r in enumerate(WO.values())))
hoehen = [[float(h) for h in re.findall(r'<div class="ts-el ts-surface"[^>]*><svg[^>]* height="([\d.]+)pt"', t)]
          for t in re.split(r'<section[^>]*class="[^"]*ts-slide', aus_html("p11", P11))[2:]]
for name, q, h in zip(WO, [kasten(b, BLAU) for b in bilder(pdf("p11", P11), 144)[1:]], hoehen + [[]] * len(WO)):
    papier = (q[3] - q[1]) / 2 if q else 0
    netz = sum(h) + (papier - sum(h) if len(h) == 2 and 5 < papier - sum(h) < 40 else 0)
    soll(q and h and q[3] / 2 < 473.56 - 15 and abs(netz - papier) < 2 and max(h) - min(h) < 2,
         name, (q, h))

# Dasselbe für Typsts eigene Formen: hinter #pause, davor Text, danach Text, und zu zweit.
FB = 'fill: rgb("#0000ff")'
open(os.path.join(TMP, "blau.svg"), "w").write(
    '<svg xmlns="http://www.w3.org/2000/svg" width="20" height="10"><rect width="20" height="10" fill="#0000ff"/></svg>')
FORM = {"block": f"block(height: 1fr, width: 60pt, {FB})", "rect": f"rect(height: 1fr, width: 60pt, {FB})",
        "square": f"square(height: 1fr, {FB})", "ellipse": f"ellipse(height: 1fr, width: 60pt, {FB})",
        "circle": f"circle(height: 1fr, {FB})", "image": 'image("blau.svg", height: 1fr)',
        "rect in grid": f"grid(columns: 2, rect(height: 1fr, width: 60pt, {FB}), [b])",
        "rect in stack": f"stack([a], 10pt, rect(height: 1fr, width: 60pt, {FB}))",
        "stack mit 1fr": f"stack(1fr, rect(height: 20pt, width: 60pt, {FB}))"}
FALL = [(n, w, r) for n, f in FORM.items() for w, r in (("allein", f"Vor\n#anim[#{f}]\nNach"), ("zu zweit", f"#{f}\n#pause\n#{f}"))
        if w == "allein" or "in " not in n and "1fr" not in n]
P11F = deck("formen", "".join(f"== R{i}\n{r}\n" for i, (n, w, r) in enumerate(FALL)))
netz = [[float(h) for h in re.findall(r'<div class="ts-el ts-anim"[^>]*><svg[^>]* height="([\d.]+)pt"', t)]
        for t in re.split(r'<section[^>]*class="[^"]*ts-slide', aus_html("p11f", P11F))[2:]]
mass = {}
for (n, w, r), q, h in zip(FALL, [kasten(b, BLAU) for b in bilder(pdf("p11f", P11F), 144)[1:]], netz + [[]] * len(FALL)):
    # Der Rest ist auf jeder dieser Folien derselbe, also auch die Höhe im Browser und
    # die Unterkante auf Papier. Das Maß gibt der Block; seines wird am Papier geprüft.
    hier = (h[-1], q[3] / 2) if q and h else (0, 0)
    soll_h, soll_u = mass.setdefault(w, hier)
    papier = (q[3] - q[1]) / 2 - (hier[0] if w == "zu zweit" else 0) if q else 0
    soll(0 < hier[1] < 473.56 - 15 and abs(hier[0] - soll_h) < 0.5 and abs(hier[1] - soll_u) < 1.5
         and (n != "block" or -2 < papier - hier[0] < (40 if w == "zu zweit" else 2)), f"{n}, {w}", (q, h, soll_h, soll_u))

# ── P12: Lücke in der Spalte ────────────────────────────────────────────────
print("P12 — eine Lücke bleibt in ihrer Spalte")
P12 = deck("spalte", """== S
#side-by-side[Links #gap("a", color: rgb("#0000ff"))[eine ziemlich lange Antwort, die hier nicht passt] weiter][#rect(width: 100%, fill: rgb("#ff0000"))[Daneben]]
== T
#table(columns: (3.6cm, 3.6cm), [A], gap("b", color: rgb("#0000ff"))[Die Beschleunigung ist konstant],
  [B], table.cell(fill: rgb("#ff0000"), gap("c", color: white)[x]))
""")
b = bilder(pdf("p12", P12, erg=dokument(luecken={"a": {"auf": True}, "b": {"auf": True}})), 144)
for name, s in zip(("Spalte", "Zelle"), b[1:]):
    t, r = kasten(s, BLAU), kasten(s, ROT)
    soll(t and r and (t[2] < r[0] - 10 if name == "Spalte" else t[3] <= r[1] and t[2] <= r[2]), name, (t, r))

# ── P8: was nicht da sein soll ──────────────────────────────────────────────
print("P8 — HTML")
s = aus_html("p8", deck("ohne", "== A\n#anim[B]\n"))
soll(s and not re.search(r'class="ts-(fl|gap-loesung)"|ts-el ts-(gap|surface)|data-fl-', s),
     "ohne Flächen und Lücken steht nichts davon da")
gr = dict(re.findall(r'<template class="ts-tafel-grund" data-grund="(\w+)">(.*?)</template>', s, re.S))
soll(list(gr) == ["karo", "linien", "punkte", "koordinaten"] and all("<svg" in v for v in gr.values()),
     "die vier Gründe der Tafel", list(gr))
soll(0 < sum(map(len, gr.values())) < 40000, "zusammen unter 40 kB", sum(map(len, gr.values())))

print()
soll(not unruhig, "alles konvergiert", unruhig)
print(f"\n{anzahl} Angaben, {len(klagen)} Fehler")
sys.exit(1 if klagen else 0)
