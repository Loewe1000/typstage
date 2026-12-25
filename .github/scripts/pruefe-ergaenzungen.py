#!/usr/bin/env python3
"""
pruefe-ergaenzungen.py — kommen Striche und Texte einer Klasse richtig aufs Papier?

    python3 .github/scripts/pruefe-ergaenzungen.py [--vergleich ORDNER] [--bilder ORDNER]

 1  Die Folienschlüssel eines Probedecks, so wie der Vertrag sie festlegt. An
    ihnen hängen gespeicherte Striche: eine geänderte Regel verwaist sie alle.
 2  Mit `--vergleich`: jedes Beispieldeck ohne Ergänzungen, als Seite je Folie
    und Schritt für Schritt, Bildpunkt für Bildpunkt wie mit dem Paket in
    ORDNER. Ohne die Angabe wird Punkt 2 übersprungen und das gesagt.
 3  `data-schluessel` im HTML ist der Schlüssel der Papierseite.
 4  Ein Rahmen um ein Rechteck bekannter Lage sitzt: je Folie, Schritt für
    Schritt, als Handzettel mit 2 und 3 Folien, im Bündel, in fremdem Format.
 5  Dasselbe auf einer Leinwand und mit einem Kameraausschnitt `k`.
 6  `bis` schneidet das Deck ab, und Zahlen, Verzeichnis und Verweise bleiben
    die des ganzen Decks. Von den Folien dahinter steht nichts im PDF.
 7  Die Wege hinein und ihre Meldungen; die HTML ignoriert alles.
 8  Keine Übersetzung meldet mangelnde Konvergenz, auch nicht die Beispieldecks
    mit Strichen, Texten und einem `bis` in ihrer Mitte.
 9  Ein Auftritt mitten im Satz ist mit Ergänzungen ein eigener Block.
10  Was keinen Platz mehr hat, steht am Ende: verwaister Strich, verwaister,
    verdrängter und zu langer Text. Gelöschtes nicht.
11  Der Textmarker mischt sich mit dem, was unter ihm steht, hell und dunkel:
    auf Folie, Fläche, Tafel, Handzettel, in fremdem Format, mit Ausschnitt und
    verwaist. Und wo der Radierer hindurchging, ist nichts (`ab`).

Rückgabewert 0, wenn alles stimmt, sonst 1. Braucht poppler-utils.
"""
import glob, html, json, os, re, shutil, subprocess, sys, tempfile, zlib
from concurrent.futures import ThreadPoolExecutor

WURZEL = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
VERSION = re.search(r'^version\s*=\s*"([^"]+)"',
                    open(os.path.join(WURZEL, "typst.toml"), encoding="utf-8").read(),
                    re.M).group(1)
IMPORT = f'#import "@preview/typstage:{VERSION}": *\n'
B, H = 841.89, 473.56


def arg(name, vorgabe=None):
    return sys.argv[sys.argv.index(name) + 1] if name in sys.argv else vorgabe


VERGLEICH = arg("--vergleich", os.environ.get("TYPSTAGE_VERGLEICH"))
BILDER = arg("--bilder")
klagen = []
anzahl = 0


def soll(gut, was, mehr=None):
    global anzahl
    anzahl += 1
    print(("  ok    " if gut else "  FEHLT ") + was
          + ("" if gut or mehr is None else "  -- " + str(mehr)[:400]))
    if not gut:
        klagen.append(was)


def paketpfad(wurzel, ziel):
    for name in ("preview", "schule"):
        d = os.path.join(ziel, name, "typstage")
        os.makedirs(d)
        os.symlink(wurzel, os.path.join(d, VERSION))
    return ziel


TMP = tempfile.mkdtemp(prefix="typstage-ergaenzungen-")
PAKET = paketpfad(WURZEL, os.path.join(TMP, "pkg"))
unruhig = []


def typst(quelle, ziel, *mehr, erg=None, paket=None, wurzel=None, befehl="compile"):
    """Übersetzt und gibt (Rückgabewert, Meldungen, Ausgabe) zurück."""
    if erg is not None:
        mehr += ("--input", "typstage-annotations=" + (erg if type(erg) is str else json.dumps(erg)))
    r = subprocess.run(["typst", befehl, "--root", wurzel or TMP, "--package-path", paket or PAKET,
                        quelle, *([ziel] if ziel else []), *mehr],
                       capture_output=True, text=True)
    if re.search(r"converge|stabilize", r.stderr):
        unruhig.append((os.path.basename(quelle), mehr[:4], r.stderr[:200]))
    return r.returncode, r.stderr, r.stdout


def deck(name, inhalt):
    p = os.path.join(TMP, name + ".typ")
    with open(p, "w", encoding="utf-8") as f:
        f.write(IMPORT + inhalt)
    return p


def pdf(name, quelle, *mehr, **k):
    ziel = os.path.join(TMP, name + ".pdf")
    rc, meldung, _ = typst(quelle, ziel, *mehr, **k)
    if rc:
        soll(False, f"{name} übersetzt", meldung)
        return None
    if BILDER:
        os.makedirs(BILDER, exist_ok=True)
        subprocess.run(["pdftoppm", "-r", "72", "-png", ziel, os.path.join(BILDER, name)])
    return ziel


def seiten(p):
    return int(re.search(r"Pages:\s+(\d+)", subprocess.run(
        ["pdfinfo", p], capture_output=True, text=True).stdout).group(1)) if p else 0


def text(p, *mehr):
    return subprocess.run(["pdftotext", *mehr, p, "-"], capture_output=True, text=True).stdout if p else ""


def woerter(p):
    """Wort -> (Seite, x, y) seiner linken oberen Ecke, das erste gilt."""
    raus, s = {}, 0
    for z in text(p, "-bbox").splitlines():
        if "<page " in z:
            s += 1
        m = re.search(r'<word xMin="([\d.]+)" yMin="([\d.]+)".*?>(.*)</word>', z)
        if m:
            raus.setdefault(html.unescape(m.group(3)), (s, float(m.group(1)), float(m.group(2))))
    return raus


def bilder(p, dpi=144):
    """Jede Seite als (Breite, Höhe, Zeilen aus RGB-Bytes)."""
    if not p:
        return []
    stamm = p[:-4] + "-bild"
    subprocess.run(["pdftoppm", "-r", str(dpi), "-aa", "no", "-aaVector", "no", p, stamm], check=True)
    raus = []
    for f in sorted(glob.glob(stamm + "-*.ppm")):
        roh = open(f, "rb").read()
        m = re.match(rb"P6\s+(\d+)\s+(\d+)\s+255\s", roh)
        b, h = int(m.group(1)), int(m.group(2))
        o = m.end()
        raus.append((b, h, [roh[o + j * b * 3: o + (j + 1) * b * 3] for j in range(h)]))
        os.remove(f)
    return raus


def kasten(bild, farbe, dpi=144):
    """Umriss einer reinen Farbe in pt: links, oben, rechts, unten."""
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
    f = 72 / dpi
    return None if o is None else (l * f, o * f, (r + 1) * f, (u + 1) * f)


def zug(*punkte):
    raus, x, y = [], 0, 0
    for a, b in punkte:
        a, b = round(a * 10), round(b * 10)
        raus += [a - x, b - y]
        x, y = a, b
    return raus


ROT, BLAU = b"\xff\x00\x00", b"\x00\x00\xff"


def rahmen(an, x, y, b, h, luft=12, k=None, nr=1, skala=1.0):
    """Ein roter Rahmen um das Rechteck, wie ihn die Bühne ablegte."""
    ecken = [(x - luft, y - luft), (x + b + luft, y - luft), (x + b + luft, y + h + luft),
             (x - luft, y + h + luft), (x - luft, y - luft)]
    s = {"i": f"aaaaaa-{nr}", "an": an, "f": "#ff0000", "w": 3.2 * skala}
    if k:
        ecken = [((p - k[0] * B) / k[2], (q - k[1] * H) / k[3]) for p, q in ecken]
        s["k"] = k
        s["w"] /= k[2]
    s["p"] = zug(*[(p * skala, q * skala) for p, q in ecken])
    return s


def dokument(**k):
    return {"v": 1, "art": "typstage-klasse", "format": [B, H], **k}


def sitzt(bild, luft=12, dick=3.2, b=120, h=40):
    """Sitzt der rote Rahmen um das blaue Rechteck? Gibt die Abweichung in pt der
    Folie zurück, oder einen Satz."""
    r, q = kasten(bild, ROT), kasten(bild, BLAU)
    if not r or not q:
        return "nichts Rotes" if not r else "nichts Blaues"
    f = (q[2] - q[0]) / b
    weit = luft + dick / 2
    return max(abs(q[0] - r[0] - weit * f), abs(q[1] - r[1] - weit * f),
               abs(r[2] - q[2] - weit * f), abs(r[3] - q[3] - weit * f)) / f


# ── 1 und 3: Schlüssel ──────────────────────────────────────────────────────
print("1 — Folienschlüssel")
NENNT = '#context [#metadata(state("typstage-info", none).get().schluessel) <schl>]\n'
SCHL = deck("schluessel", '#show: presentation.with(title: [Deck])\n= Teil\n'
            + "".join(t + "\n" + NENNT for t in (
                "== Aufgabe", "== Aufgabe", "== Aufgabe <dritte>", "== Ableitung von $x^2$",
                "== Grün", '== Gru#text("\\u{308}")n', "==", "== Doppelt <d>", "== Nochmal <d>",
                "== Mit  viel \\ Luft #invert", "== *Fett* und `roh` $a/b$",
                "== " + "lang" * 30))
            + "= Teil\n== Ende\n" + NENNT)
SOLL = ["t:", "a:Teil", "f:Aufgabe", "f:Aufgabe~2", "#dritte", "f:Ableitung von x2",
        "f:Grün", "f:Grün~2", "f:", "#d", "#d~2", "f:Mit viel Luft", "f:Fett und roh ab",
        "f:" + "lang" * 20, "a:Teil~2", "f:Ende"]


def aus_html(quelle, name, *mehr, **k):
    ziel = os.path.join(TMP, name + ".html")
    rc, meldung, _ = typst(quelle, ziel, "--features", "html", "--format", "html", *mehr, **k)
    if rc:
        soll(False, f"{name} als HTML", meldung)
        return ""
    return open(ziel, encoding="utf-8").read()


def schluessel(seite):
    return [html.unescape(s) for s in
            re.findall(r'<section class="ts-slide" data-schluessel="([^"]*)"', seite)]


ist = schluessel(aus_html(SCHL, "schluessel"))
soll(ist == SOLL, "wie im Vertrag", [(a, b) for a, b in zip(ist, SOLL) if a != b] or ist)
ARG = deck("argumente", '''#presentation(
  slide(title: [Aufgabe], key: "eins")[A], slide(title: [Aufgabe])[B],
  section([Teil], key: <zwei>), slide(title: [C])[C])
''')
ist = schluessel(aus_html(ARG, "argumente"))
soll(ist == ["#eins", "f:Aufgabe", "#zwei", "f:C"], "`key:` in slide() und section()", ist)
rc, meldung, _ = typst(deck("doppelt", '#presentation(slide(key: "third")[A], slide(key: "third")[B])'),
                       os.path.join(TMP, "x.pdf"))
soll(rc and 'typstage: two slides carry key: "third". A key names one slide.' in meldung,
     "derselbe `key:` zweimal bricht ab", meldung)
VORN = deck("vorn", '#presentation(slide(title: [A], key: "d~2")[A], ..(1, 2).map(_ => '
            '(slide(title: [B])[B] + (key: <d>))))')
ist = schluessel(aus_html(VORN, "vorn"))
soll(ist == ["#d~2", "#d", "#d~3"], "ein ausdrücklicher Schlüssel wird nicht überzählt", ist)

print("3 — Browser und Papier nennen denselben")
rc, meldung, aus = typst(SCHL, None, "<schl>", "--field", "value", befehl="query")
papier = json.loads(aus) if not rc else meldung
soll(papier == [s for s in SOLL if s[:2] not in ("t:", "a:")], "je Folie gleich", papier)

# ── 2: ohne Ergänzungen unverändert ─────────────────────────────────────────
print("2 — ohne Ergänzungen bildgleich")
BEISPIELE = sorted(glob.glob(os.path.join(WURZEL, "examples", "*.typ")))


def als_bilder(quelle, name, *mehr, **k):
    ziel = os.path.join(TMP, "b", name)
    os.makedirs(ziel)
    rc, meldung, _ = typst(quelle, os.path.join(ziel, "{0p}.png"), "--ppi", "60", *mehr, **k)
    raus = [open(f, "rb").read() for f in sorted(glob.glob(ziel + "/*.png"))]
    shutil.rmtree(ziel)
    return meldung if rc else raus


if VERGLEICH:
    # Beide Pakete setzen dieselben Quellen, die der Arbeitskopie, nur ohne die
    # Zeile `annotations:`. Ohne Eingabe tut sie nichts, und ein älteres Paket
    # kennt sie nicht.
    andere = paketpfad(os.path.abspath(VERGLEICH), os.path.join(TMP, "pkg-vergleich"))
    faelle = []
    ex = os.path.join(TMP, "ex")
    shutil.copytree(os.path.join(WURZEL, "examples"), ex)
    os.symlink(os.path.join(WURZEL, "assets"), os.path.join(TMP, "assets"))
    for q in BEISPIELE:
        n = os.path.basename(q)[:-4]
        quelltext = re.sub(r"(?m)^ *annotations: p => json\(p\),\n", "", open(q, encoding="utf-8").read())
        q = os.path.join(ex, n + ".typ")
        open(q, "w", encoding="utf-8").write(quelltext)
        faelle.append((q, n))
        schritt, k = re.subn(r"presentation\.with\(", 'presentation.with(pages: "step", ', quelltext, count=1)
        if k and not re.search(r"^\s*(?:#show.*)?\bpages:|handout:", quelltext, re.M):
            p = os.path.join(ex, n + "-schritt.typ")
            open(p, "w", encoding="utf-8").write(schritt)
            faelle.append((p, n + "-schritt"))
    with ThreadPoolExecutor(4) as ex:
        neu = ex.map(lambda f: als_bilder(f[0], f[1] + "-n", wurzel="/"), faelle)
        alt = ex.map(lambda f: als_bilder(f[0], f[1] + "-a", wurzel="/", paket=andere), faelle)
        anders = [f[1] for f, a, b in zip(faelle, neu, alt) if a != b or type(a) is str]
    soll(not anders and len(faelle) > 30, f"{len(faelle)} Fassungen von {len(BEISPIELE)} Beispielen", anders)
else:
    print("  --    übersprungen: --vergleich ORDNER nennt den Stand, gegen den verglichen wird")

# ── 4 und 5: Lage ───────────────────────────────────────────────────────────
print("4 — Striche sitzen")
RECHT = "#place(top + left, dx: 300pt, dy: 120pt, rect(width: 120pt, height: 40pt, inset: 0pt, stroke: none, fill: rgb(0, 0, 255)))\n"
RUMPF = ("== Eins\n#place(top + left, dx: 300pt, dy: 120pt, context [#metadata(here().position()) <ort>])\n"
         + RECHT + "Text #anim[später]\n== Zwei\nText\n== Weit\n" + RECHT
         + "#place(top + left, dx: 1100pt, dy: 500pt, rect(width: 90pt, height: 30pt))\n")
ORT = deck("lage", '''#show: presentation.with(theme: "klar", title: [T],
  handout: if "h" in sys.inputs { int(sys.inputs.h) } else { false },
  pages: sys.inputs.at("p", default: "slide"))
''' + RUMPF)
rc, meldung, aus = typst(ORT, None, "<ort>", "--field", "value", "--one", befehl="query")
ort = {k: float(v[:-2]) for k, v in json.loads(aus).items() if k != "page"}
x, y = ort["x"], ort["y"]
K = [0.25, 0.3, 0.5, 0.5]
eins = dokument(striche=[rahmen("folie:f:Eins", x, y, 120, 40)])


def lage(name, bild, **k):
    d = sitzt(bild, **k)
    soll(type(d) is not str and d <= 1, f"{name}: {d if type(d) is str else '%.2f pt daneben' % d}")


def seite_mit(p, farbe=ROT):
    return [i for i, b in enumerate(bilder(p)) if kasten(b, farbe)]


p = pdf("lage-folie", ORT, erg=eins)
bs = bilder(p)
lage("eine Seite je Folie", bs[1])
soll([i for i, b in enumerate(bs) if kasten(b, ROT)] == [1], "nur auf seiner Folie")
bs = bilder(pdf("lage-schritt", ORT, "--input", "p=step", erg=eins))
soll(len(bs) == 5, "Schritt für Schritt fünf Seiten", len(bs))
lage("Schrittseite 1", bs[1])
lage("Schrittseite 2", bs[2])
for n in (2, 3):
    # Auf dem Blatt stehen Eins und Weit womöglich zusammen: nur Eins trägt Blau.
    nur = deck("lage-h", open(ORT).read()[len(IMPORT):].split("== Weit")[0])
    bs = bilder(pdf(f"lage-hand-{n}", nur, "--input", f"h={n}", erg=eins), 288)
    b = next((b for b in bs if kasten(b, ROT, 288)), bs[0])
    r, q = kasten(b, ROT, 288), kasten(b, BLAU, 288)
    f = (q[2] - q[0]) / 120
    d = max(abs((q[0] - r[0]) / f - 13.6), abs((r[3] - q[3]) / f - 13.6)) if r else 99
    soll(d <= 1, f"Handzettel, {n} je Blatt: {d:.2f} pt daneben, auf {f:.2f} verkleinert")
buendel = deck("buendel", '#bundle(title: [T], theme: "klar", handout: "h.pdf", html: "t.html")['
               + RUMPF.split("== Weit")[0] + "]")
ziel = os.path.join(TMP, "buendel")
rc, meldung, _ = typst(buendel, ziel, "--features", "bundle,html", "--format", "bundle", erg=eins)
soll(not rc, "das Bündel übersetzt", meldung)
if not rc:
    lage("im Bündel", bilder(os.path.join(ziel, "slides.pdf"))[1])
    soll(len(seite_mit(os.path.join(ziel, "h.pdf"))) == 1, "auch im Handzettel des Bündels")
    soll("ff0000" not in open(os.path.join(ziel, "t.html")).read().split("<script>")[0],
         "und nicht in seiner HTML")
halb = dokument(striche=[rahmen("folie:f:Eins", x, y, 120, 40, skala=0.5)])
halb["format"] = [B / 2, H / 2]
lage("Bühne halb so groß", bilder(pdf("lage-halb", ORT, erg=halb))[1])
# Eine 4:3-Bühne: H bleibt, der Strich steht um den halben Rest nach rechts.
schmal = dokument(striche=[rahmen("folie:f:Eins", x - (B - H * 4 / 3) / 2, y, 120, 40)])
schmal["format"] = [H * 4 / 3, H]
lage("Bühne in 4:3, mittig eingepasst", bilder(pdf("lage-schmal", ORT, erg=schmal))[1])

print("5 — Leinwand und Kamera")
lage("Leinwand", bilder(pdf("lage-leinwand", ORT, erg=dokument(
    striche=[rahmen("folie:f:Weit", x, y, 120, 40)])))[3])
lage("Kameraausschnitt auf der Leinwand", bilder(pdf("lage-kamera", ORT, erg=dokument(
    striche=[rahmen("folie:f:Weit", x, y, 120, 40, k=K)])))[3])
lage("Kameraausschnitt auf einer gewöhnlichen Folie", bilder(pdf("lage-kamera-2", ORT, erg=dokument(
    striche=[rahmen("folie:f:Eins", x, y, 120, 40, k=K)])))[1])

b = bilder(pdf("arten", ORT, erg=dokument(geloescht=["aaaaaa-3"], striche=[
    {"i": "aaaaaa-1", "an": "folie:f:Zwei", "f": "#ff0000", "w": 20, "p": [4000, 3000]},
    {"i": "aaaaaa-2", "an": "folie:f:Zwei", "f": "#ffffff", "w": 6, "p": zug((100, 200), (300, 200))},
    {"i": "aaaaaa-3", "an": "folie:f:Zwei", "f": "#0000ff", "w": 6, "p": zug((100, 300), (300, 300))},
    ])))[2]
k = kasten(b, ROT)
soll(k and max(abs(k[0] - 390), abs(k[1] - 290), abs(k[2] - 410), abs(k[3] - 310)) <= 1,
     "ein einzelner Punkt ist ein Tupfer von der Dicke des Stifts", k)
# Wunsch des Nutzers: kein Schatten und kein Rand unter Strichen, nirgends.
soll(b == bilder(pdf("arten-ohne", ORT, erg=dokument(striche=[
    {"i": "aaaaaa-1", "an": "folie:f:Zwei", "f": "#ff0000", "w": 20, "p": [4000, 3000]}])))[2],
     "Weiß auf Weiß hinterlässt nichts, auch keinen Rand")
soll(kasten(b, BLAU) is None, "ein gelöschter Strich bleibt weg")

# ── 6: bis zur letzten gezeigten Folie ──────────────────────────────────────
print("6 — bis zur letzten gezeigten Folie")
BIS = deck("bis", '''#show: presentation.with(title: [T], ..if "h" in sys.inputs { (handout: 2) })
#let nr = context [Nr#info().slide.number von#info().slide.total]
#set math.equation(numbering: "(1)")
== Inhalt
#contents(..if "eigen" in sys.inputs { (title: (e, d) => link(d)[eigen: #e.title]) })
= Anfang
== Eins
#nr, siehe @spaet
= Schluss
== Zwei
#nr GEHEIM #link("https://geheim.example")[GEHEIM]
#anim(at: 3)[GEHEIM]#footnote[GEHEIM] #context assert(info().step.total == 3)
$ x = 1 $ <spaet>
#textbox("dahinter", height: 60pt)
#speaker-note[GEHEIM]
''')
# Lang und verdrängt: beides käme sonst auf die Seiten am Ende.
halt = dokument(bis="f:Eins", texte={"dahinter": {"t": "\n".join(["GEHEIM"] * 60)}},
                verdraengt=[{"art": "text", "name": "dahinter", "t": "GEHEIM"}],
                striche=[{"i": "aaaaaa-1", "an": "folie:f:Zwei", "f": "#ff0000", "p": [100, 100, 500, 0]}])
p = pdf("bis", BIS, erg=halt)
t = text(p)
soll(seiten(p) == 4, "vier von sechs Seiten, keine Restseite", seiten(p))
soll("Nr2 von3" in t, "die Zahl der Folien bleibt die des Decks", t)
soll("Anfang" in t and "Schluss" in t, "das Verzeichnis nennt auch, was noch kommt", t)
soll("siehe Equation 1" in t.replace("\xa0", " "), "ein Verweis nach hinten findet sein Ziel", t)
roh = open(p, "rb").read() if p else b""
alles = roh
for m in re.finditer(rb"stream\r?\n", roh):
    try:
        alles += zlib.decompressobj().decompress(roh[m.end():])
    except zlib.error:
        pass
soll("GEHEIM" not in t and b"geheim.example" not in alles and b"GEHEIM" not in alles,
     "von den Folien dahinter steht nichts im PDF")
soll(not seite_mit(p), "auch kein Strich von dort")
soll("eigen: Schluss" in text(pdf("bis-eigen", BIS, "--input", "eigen=1", erg=halt)),
     "eine eigene Zeile im Verzeichnis bekommt einen Ort")
t = text(pdf("bis-hand", BIS, "--input", "h=1", erg=halt))
soll("Nr2 von3" in t and "GEHEIM" not in t, "der Handzettel endet dort auch", t)
p = pdf("bis-alle", BIS, "--input", "typstage-annotations-until=all", erg=halt)
soll(seiten(p) > 6 and seite_mit(p) == [5] and "dahinter · full text" in text(p),
     "`until=all` setzt alle, mit dem, was dort nicht passte", seiten(p))
soll(seiten(pdf("bis-fort", BIS, erg=dokument(bis="f:Weg"))) == 6, "eine Folie, die es nicht mehr gibt, schneidet nichts ab")
rc, meldung, _ = typst(BIS, os.path.join(TMP, "x.pdf"), "--input", "typstage-annotations-until=heute")
soll(rc and "typstage: --input typstage-annotations-until=" in meldung, "ein anderer Wert bricht ab", meldung)

# ── 7: Wege hinein ──────────────────────────────────────────────────────────
print("7 — Wege hinein")
WEG = '#show: presentation.with(title: [T]%s)\n== Eins\n#textbox("a", height: 80pt, default: "Vorgabe")\n'
with open(os.path.join(TMP, "7a.json"), "w") as f:
    json.dump(dokument(texte={"a": {"t": "ausderdatei"}}), f)
wege = {n: deck("weg-" + n, WEG % (", annotations: " + a if a else "")) for n, a in dict(
    ohne="", funktion="p => json(p)", pfad='path("7a.json")', bytes='read("7a.json", encoding: none)',
    woerter='json("7a.json")', text='"7a.json"').items()}
gesagt = dokument(texte={"a": {"t": "vonaussen"}})
soll("vonaussen" in text(pdf("weg-ohne", wege["ohne"], erg=gesagt)), "der Inhalt, ohne eine Zeile im Deck")
aussen = os.path.join(tempfile.mkdtemp(prefix="typstage-draussen-", dir=TMP), "7a mit Leerraum.json")
json.dump(gesagt, open(aussen, "w"), indent=1)
r = subprocess.run(["sh", "-c", 'typst compile --root "$1" --package-path "$2" "$3" "$4" '
                    '--input typstage-annotations="$(cat "$5")"', "sh", os.path.join(TMP, "pkg"), PAKET,
                    shutil.copy(wege["ohne"], os.path.join(TMP, "pkg", "d.typ")),
                    os.path.join(TMP, "cat.pdf"), aussen], capture_output=True, text=True)
soll(r.returncode == 0 and "vonaussen" in text(os.path.join(TMP, "cat.pdf")),
     "per $(cat …) aus einem Ordner außerhalb der Wurzel", r.stderr)
soll("ausderdatei" in text(pdf("weg-funktion", wege["funktion"], erg="7a.json")), "ein Dateiname mit `p => json(p)`")
for n in ("pfad", "bytes", "woerter"):
    soll("ausderdatei" in text(pdf("weg-" + n, wege[n])), f"das Argument als {n}")
soll("vonaussen" in text(pdf("weg-vorrang", wege["pfad"], erg=gesagt)), "die Eingabe geht vor")
soll("Vorgabe" in text(pdf("weg-still", wege["funktion"])), "eine Funktion ohne Eingabe heißt: keine")


def bricht(quelle, erg, satz, was):
    rc, meldung, _ = typst(quelle, os.path.join(TMP, "x.pdf"), erg=erg)
    soll(rc and "typstage: " in meldung and satz in meldung, was, meldung)


bricht(wege["ohne"], "7a.json", "annotations: p => json(p)", "ein Dateiname ohne Funktion nennt die Zeile")
bricht(wege["text"], None, "a package cannot open a file by its name", "eine Zeichenkette als Argument")
bricht(wege["ohne"], dict(gesagt, v=2), "newer typstage, format 2", "eine neuere Fassung")
bricht(wege["ohne"], {"v": 1}, "not a class document", "eine fremde Datei")
bricht(wege["ohne"], dokument(striche=[{"i": "aaaaaa-1", "an": "folie:f:Eins", "f": "red", "p": [1, 2]}]),
       'the stroke "aaaaaa-1" is broken', "ein kaputter Strich")
strich = {"i": "aaaaaa-1", "an": "folie:f:Eins", "f": "#ff0000", "p": [1, 2]}
bricht(wege["ohne"], dokument(striche=[dict(strich, p=[1e30, 2])]), 'the stroke "aaaaaa-1" is broken', "eine Riesenzahl")
bricht(wege["ohne"], dokument(striche=[dict(strich, k=[0, 0, 0, 0])]), 'the stroke "aaaaaa-1" is broken', "ein leerer Ausschnitt")
for ab in ([0], [2], [1.5], "1"):
    bricht(wege["ohne"], dokument(striche=[dict(strich, p=[1, 2, 3, 4], ab=ab)]), 'the stroke "aaaaaa-1" is broken', f"ab: {ab}")
bricht(wege["ohne"], dokument(verdraengt=[{"name": ["b"], "t": "x"}]), 'a text in "verdraengt" is broken', "ein kaputter verdrängter Text")
bricht(wege["ohne"], " ", "typstage-annotations= is empty", "eine leere Eingabe")
soll("Vorgabe" in text(pdf("weg-null", wege["ohne"], erg=dokument(
    striche=None, texte=None, folien=None, geloescht=None, verdraengt=None, bis=None))), "`null` heißt: nicht da")
a = aus_html(wege["ohne"], "weg-html")
soll(a and a == aus_html(wege["ohne"], "weg-html-2", erg=gesagt)
     and "ausderdatei" not in aus_html(wege["pfad"], "weg-html-3"), "die HTML bleibt Byte für Byte")

# ── 9: gleicher Umbruch ─────────────────────────────────────────────────────
print("9 — ein Auftritt mitten im Satz")
SATZ = deck("satz", '#show: presentation.with(title: [T])\n== Eins\nLinks #anim(at: 2)[mitten] rechts\n\nunten\n'
            '== Zwei\nLinks2 #morph("m")[mitten2] rechts2\n')
frei, mit = woerter(pdf("satz-frei", SATZ)), woerter(pdf("satz-mit", SATZ, erg=dokument()))
soll(abs(frei["Links"][2] - frei["mitten"][2]) < 1, "ohne Ergänzungen fließt er mit")
soll(mit["mitten"][2] - mit["Links"][2] > 10 and mit["rechts"][2] - mit["mitten"][2] > 10,
     "mit Ergänzungen ist er ein Block", (mit["Links"], mit["mitten"], mit["rechts"]))
soll(mit["Links2"] == frei["Links2"] and mit["mitten2"] == frei["mitten2"], "ein `morph` in der Zeile bleibt dort")

# ── 10: Restseiten ──────────────────────────────────────────────────────────
print("10 — was keinen Platz mehr hat")
REST = deck("rest", '''#set text(lang: "de")
#show: presentation.with(title: [T], theme: "klar", ..if "h" in sys.inputs { (handout: 3) })
== Eins
#textbox("a", height: 60pt)
#textbox("b", height: 120pt)
#speaker-note[Notizzettel]
''')
rest = dokument(
    folien={"f:Alt~2": {"titel": "Alt", "nr": 4, "gleiche": 2}},
    texte={"a": {"t": "\n".join(f"Zeile{i}" for i in range(60))}, "b": {"t": "\n".join("abcdef")},
           "fort": {"t": "verwaist *hier*"}, "leer": {"t": " "}, "weg": {"t": "geloescht", "weg": True}},
    verdraengt=[{"art": "text", "name": "b", "t": "verdraengt", "zeit": "2026-12-22T09:41:00+01:00"}],
    striche=[rahmen("folie:f:Alt~2", 300, 200, 120, 40)])
p = pdf("rest", REST, erg=rest)
t = text(p)
ws = woerter(p)
soll(seite_mit(p) == [2], "der verwaiste Strich auf einer eigenen Seite", seite_mit(p))
soll("Nicht zugeordnet · Alt (war Folie 4)" in t, "mit seiner alten Folie darüber", t)
soll(ws.get("Zeile0", (0,))[0] == 2 and "…" in t and ws.get("Zeile59", (0,))[0] > 3,
     "ein zu langer Text endet mit … und steht am Ende ganz", ws.get("Zeile59"))
soll("a · vollständiger Text" in t, "und ist so benannt")
soll(ws.get("f", (0,))[0] == 2 and "b · vollständiger" not in t, "einer, der verkleinert passt, steht nur im Kasten")
soll("Nicht zugeordnet · fort" in t and "verwaist hier" in t, "ein Text ohne Feld")
soll("verdraengt" in t and "2026-12-22 09:41" in t, "ein verdrängter Text mit seiner Zeit")
soll("geloescht" not in t and "leer" not in t, "Leeres und Gelöschtes nicht")
p = pdf("rest-hand", REST, "--input", "h=1", erg=rest)
t = text(p)
soll(len(seite_mit(p)) == 1 and "war Folie 4" in t and "Zeile59" in t, "dasselbe als Handzettel")
# Der Zettel zur Klasse geht an die Klasse: Notizen nur in der Fassung für die Lehrkraft.
soll("Notizzettel" not in t, "ohne Notizen")
t = text(pdf("rest-lehrkraft", REST, "--input", "h=1", "--input", "typstage-audience=teacher", erg=rest))
soll(t.count("Notizzettel") == 1, "für die Lehrkraft mit; die der letzten Folie steht nicht noch einmal daneben")
# Ein Text am Stück, zweimal betont je Handvoll Wörter: Typst bricht bei gut
# siebzig verschachtelten Aufrufen ab, und dann gibt es gar kein PDF.
t = text(pdf("rest-betont", REST, erg=dokument(texte={
    "b": {"t": " ".join(f"**fett{i}** und *schief{i}*" for i in range(100))}})))
ganz = t.split("vollständiger Text")[-1].replace("\n", " ")
soll("fett0 und" in ganz and "fett99 und schief99" in ganz and "*" not in ganz, "zweihundert Hervorhebungen in einer Zeile")
soll(seiten(pdf("rest-ohne", REST, erg=dokument(texte={"b": {"t": "x"}}))) == 2, "ohne Rest keine Restseite")

# ── 11: Textmarker und Radierstellen ─────────────────────────────────────────
print("11 — Textmarker")


def feld(bild, x, y, dpi=144):
    """Die Farbe an einer Stelle in pt."""
    z, i = bild[2][round(y * dpi / 72)], round(x * dpi / 72) * 3
    return tuple(z[i:i + 3])


def nah(a, b, um=4):
    return max(abs(x - y) for x, y in zip(a, b)) <= um


def gemischt(grund, farbe, dunkel):
    """Dieselbe Rechnung wie im Browser: malnehmen, oder aufhellen mit einem Drittel."""
    if dunkel:
        return tuple(255 - (255 - g) * (255 - .34 * f) / 255 for g, f in zip(grund, farbe))
    return tuple(g * f / 255 for g, f in zip(grund, farbe))


GELB = (255, 230, 0)


def marker(nr, an, *punkte, **k):
    return {"i": f"aaaaaa-{nr}", "an": an, "f": "#ffe600", "w": 20, "m": 1, "p": zug(*punkte), **k}


for thema, tinte, dunkel in (("klar", "#0000ff", False), ("legacy.night", "#fdfcfb", True)):
    q = deck("marker-" + thema, f"""
#show: presentation.with(theme: "{thema}", handout: if "h" in sys.inputs {{ 2 }} else {{ false }})
== Eins
#place(top + left, dx: 40pt, dy: 10pt, rect(width: 120pt, height: 40pt, fill: rgb("{tinte}"), stroke: none))
== Zwei
#ink-area("fl", width: 300pt, height: 100pt)
""")
    ohne = bilder(pdf("marker-ohne-" + thema, q))
    ka = kasten(ohne[0], bytes.fromhex(tinte[1:]))
    soll(ka and abs(ka[2] - ka[0] - 120) < 2, thema + ": der Kasten ist da", ka)
    x, y = ka[0], (ka[1] + ka[3]) / 2
    papier = feld(ohne[0], x + 200, y)
    quer = [(x + 20, y), (x + 300, y)]
    voll = gemischt(papier, GELB, dunkel)
    def liegt(b, was, f=1, dx=0, dy=0):
        innen, neben = feld(b, (x + 60) * f + dx, y * f + dy), feld(b, (x + 200) * f + dx, y * f + dy)
        kern = gemischt(bytes.fromhex(tinte[1:]), GELB, dunkel)
        soll(nah(innen, kern) and nah(neben, voll), f"{thema}: {was}", (innen, kern, neben, voll))
    p = pdf("marker-" + thema, q, erg=dokument(striche=[
        marker(1, "folie:f:Eins", *quer), marker(2, "folie:f:Eins", *quer),
        # Über den Rand der Fläche nach links oben: negative Punkte.
        marker(3, "flaeche:fl", (-20, -15), (150, 50)), marker(4, "folie:f:Weg", *quer),
        marker(5, "tafel:tafel-aaaaaa-1", *quer)],
        tafeln={"tafel-aaaaaa-1": {"nach": "f:Eins", "grund": "blank", "zeit": "2026-12-22T09:41:00+01:00"}}))
    b = bilder(p)
    liegt(b[0], "zwei übereinander sind eine Farbe, und der Kasten bleibt")
    soll(not subprocess.run(["pdfimages", "-list", p], capture_output=True, text=True).stdout.split("\n")[2:3][0],
         thema + ": als Vektor, nicht als Bild")
    # Die Mitte des Zugs liegt bei (65, 17,5) der Fläche, ein Punkt davor außerhalb.
    fl = [i for i, (v, n) in enumerate(zip(ohne, bilder(pdf("marker-fl-" + thema, q, erg=dokument(
        striche=[marker(3, "flaeche:fl", (-20, -15), (150, 50))]))))) if v[2] != n[2]]
    soll(fl == [1], thema + ": auf der Fläche, und nur dort", fl)
    n = sum(1 for i in b if any(nah(feld(i, xx, yy), gemischt(feld(i, 830, 460), GELB, dunkel))
                                or nah(feld(i, xx, yy), GELB) for xx in range(20, 800, 20) for yy in range(20, 460, 5)))
    soll(n == len(b) == 4, thema + ": auf Folie, Fläche, Tafel und verwaist am Ende", (n, len(b)))
    # Fremdes Format und Ausschnitt.
    doppelt = marker(1, "folie:f:Eins", *[(2 * a, 2 * c) for a, c in quer])
    doppelt["w"] = 40
    liegt(bilder(pdf("marker-fremd", q, erg=dict(dokument(striche=[doppelt]), format=[2 * B, 2 * H])))[0], "in doppelt großem Format")
    k = [.1, .05, .5, .5]
    liegt(bilder(pdf("marker-k", q, erg=dokument(striche=[dict(marker(1, "folie:f:Eins", *[
        ((a - k[0] * B) / k[2], (c - k[1] * H) / k[3]) for a, c in quer]), k=k, w=40)])))[0], "mit einem Ausschnitt")
    hand = bilder(pdf("marker-hand", q, "--input", "h=1", erg=dokument(striche=[marker(1, "folie:f:Eins", *quer)])))[0]
    farben = [z[i:i + 3] for z in hand[2][::3] for i in range(0, len(z), 9)]
    soll(sum(nah(f, voll) for f in farben) > 50, thema + ": auf dem Handzettel")
    # Wo der Radierer war, steht die Folie wie zuvor. Ein Stück aus einem Punkt bleibt ein Tupfer.
    teile = [(x + 180, y), (x + 210, y), (x + 250, y), (x + 280, y), (x + 320, y)]
    for art, mehr, soll_f in (("Marker", {"m": 1, "w": 8}, voll), ("Stift", {"w": 8, "f": "#ff0000"}, (255, 0, 0))):
        s = {k: v for k, v in marker(1, "folie:f:Eins", *teile).items() if k != "m"} | mehr
        b1 = bilder(pdf("ab", q, erg=dokument(striche=[dict(s, ab=[2, 4], r=1)])))[0]
        soll([nah(feld(b1, x + a, y), papier) for a in (195, 230, 265, 300, 320)] == [False, True, False, True, False]
             and nah(feld(b1, x + 195, y), soll_f), f"{thema}, {art}: die Lücken sind Lücken")

# ── 8: Konvergenz ───────────────────────────────────────────────────────────
print("8 — Konvergenz")


def beispiel(q):
    n = os.path.basename(q)[:-4]
    s = schluessel(aus_html(q, "bsp-" + n, wurzel=WURZEL))
    if not s:
        return n, None, "keine Schlüssel"
    erg = dokument(bis=s[len(s) * 2 // 3], texte={"ideen": {"t": "# Neu\n- eins"}, "fort": {"t": "x"}},
                   striche=[{"i": f"aaaaaa-{i}", "an": "folie:" + k, "f": "#eb5e28", "p": zug((90, 90), (400, 300))}
                            for i, k in enumerate(s + ["f:gibt es nicht"])])
    ziel = os.path.join(TMP, "bsp-" + n + ".pdf")
    rc, meldung, _ = typst(q, ziel, erg=erg, wurzel=WURZEL)
    return n, s, meldung if rc else ""


GROSS = BEISPIELE + [os.path.join(WURZEL, "example.typ"),
                     os.path.join(WURZEL, ".github", "scripts", "decklauf", "pruefdeck.typ")]
with ThreadPoolExecutor(4) as ex:
    faule = [(n, m) for n, s, m in ex.map(beispiel, GROSS) if m]
soll(not faule, f"{len(GROSS)} große Decks mit Strichen, Texten und `bis`", faule)
soll(not unruhig, "keine Übersetzung in diesem Lauf meldet sich", unruhig)

shutil.rmtree(TMP)
print(f"\n{anzahl} Angaben, {len(klagen)} Fehler")
for k in klagen:
    print("  - " + k)
sys.exit(1 if klagen else 0)
