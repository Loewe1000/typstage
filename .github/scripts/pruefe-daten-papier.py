#!/usr/bin/env python3
"""Tabelle, Balken und Punktwolke auf Papier.

    python3 .github/scripts/pruefe-daten-papier.py [--bilder ORDNER]

D1  ohne Klasse: leere Zeilen und Achsen, keine Zahl zu viel
D2  gezeigte Werte stehen im PDF, so wie sie eingegeben wurden („0,40“)
D3  Verdecktes nie: bildgleich mit dem leeren Deck, nichts in den Strömen
D4  die Musterlösung nur im Pult und im Blatt der Lehrkraft
D5  Schrittseiten, Handzettel, Bündel: Seitenzahl, Werte, keine Warnung
D6  Balken und Punkte sitzen, wo die Achse sie verlangt
D7  Sammlungen, die das Deck nicht mehr zeigt
D8  jede Meldung bricht mit ihrem Satz ab
D9  HTML: Attribute lesbar, kein Wert darin
"""
import html as entities
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import zlib
from concurrent.futures import ThreadPoolExecutor

WURZEL = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
with open(os.path.join(WURZEL, "typst.toml"), encoding="utf-8") as f:
    VERSION = re.search(r'^version *= *"([^"]+)"', f.read(), re.M).group(1)
TMP = tempfile.mkdtemp(prefix="typstage-daten-")
os.makedirs(os.path.join(TMP, "pk", "preview", "typstage"))
os.symlink(WURZEL, os.path.join(TMP, "pk", "preview", "typstage", VERSION))
fehler = zahl = 0


def soll(gut, was, mehr=None):
    global fehler, zahl
    zahl += 1
    fehler += not gut
    print(("  ok    " if gut else "  FEHLT ") + was
          + ("" if gut or mehr is None else "  -- " + str(mehr)[:400]))


KOPF = f'#import "@preview/typstage:{VERSION}": *\n#set text(lang: "de")\n'
WIE = ('#show: presentation.with(title: [T], annotations: p => json(p),\n'
       '  pages: sys.inputs.at("seiten", default: "slide"),\n'
       '  handout: if "h" in sys.inputs { 2 } else { false })\n')
RUMPF = '''#let wurf = collection("wurf", fields: range(1, 7), groups: 7, total: 80)
#let ohm = collection("ohm", multiple: true, fields: (
  number-field("I", label: [$I$], unit: [A], min: 0, axis: (0, 0.6)),
  number-field("U", label: [$U$], unit: [V], min: 0, axis: (0, 12))))
#let stimmen = collection("stimmen", fields: ("dafür", "dagegen", "unsicher"))
== Würfeln
#side-by-side(data-table(wurf, solution: [MUSTERLOESUNG]), bar-chart(wurf, percent: true, reference: 1/6))
== Kennlinie
#side-by-side(data-table(ohm, height: 1fr), scatter-chart(ohm, fit: "proportional", height: 1fr))
== Abstimmung
#bar-chart(stimmen, height: 1fr, at: 2)
'''


def typst(name, quelle, art="pdf", erg=None, **ein):
    """Übersetzt und gibt (Code, Meldungen, Ziel)."""
    p = os.path.join(TMP, name + ".typ")
    with open(p, "w", encoding="utf-8") as f:
        f.write(quelle)
    ziel = os.path.join(TMP, name if art == "bundle" else name + "." + art)
    b = ["typst", "compile", "--format", art, "--features", "bundle,html",
         "--package-path", os.path.join(TMP, "pk"), "--root", TMP]
    if erg is not None:
        with open(os.path.join(TMP, name + ".json"), "w", encoding="utf-8") as f:
            json.dump(dict({"art": "typstage-klasse", "v": 1}, **erg), f)
        b += ["--input", "typstage-annotations=/" + name + ".json"]
    for k, v in ein.items():
        b += ["--input", k.replace("_", "-") + "=" + v]
    lauf = subprocess.run(b + [p, ziel], capture_output=True, text=True)
    meldung = "\n".join(z for z in lauf.stderr.split("\n") if not re.search("(html|bundle) export", z))
    return lauf.returncode, meldung, ziel


def text(pdf):
    r = subprocess.run(["pdftotext", "-layout", pdf, "-"], capture_output=True, text=True)
    return r.stdout.replace("\xa0", " ")


def seiten(pdf):
    r = subprocess.run(["pdfinfo", pdf], capture_output=True, text=True)
    m = re.search(r"Pages: *(\d+)", r.stdout)
    return int(m.group(1)) if m else 0


def bild(pdf, seite=None):
    z = [] if seite is None else ["-f", str(seite), "-l", str(seite)]
    return subprocess.run(["pdftoppm", "-r", "72", *z, pdf], capture_output=True).stdout


def alles(pdf):
    """Der rohe Inhalt samt ausgepackten Strömen."""
    with open(pdf, "rb") as f:
        roh = f.read()
    raus = roh
    for m in re.finditer(rb"stream\r?\n", roh):
        try:
            raus += zlib.decompressobj().decompress(roh[m.end():])
        except zlib.error:
            pass
    return raus


def reihe(felder, *zeilen, gruppen=False):
    return {("g:%d" % (i + 1) if gruppen else "aaaaaa-%d" % i):
            dict({"nr": i + 1, "roh": dict(zip(felder, z)), "st": "ok"},
                 **({"g": str(i + 1)} if gruppen else {}))
            for i, z in enumerate(zeilen)}


SECHS = [str(i) for i in range(1, 7)]
WURF = reihe(SECHS, "12 14 9 15 13 17".split(), "13 11 16 12 15 13".split(),
             "14 13 13 12 14 14".split(), "71 1 2 3 1 2".split(), gruppen=True)
WURF["g:4"]["st"] = "aus"
OHM = reihe(["I", "U"], ["0,10", "2,2"], ["0,40", "8,8"], ["0.30", "6,6"], ["0,50", "11,1"])
WAHL = {"e": {"nr": 1, "roh": {"dafür": "12", "dagegen": "7", "unsicher": "33"}}}


def stand(gezeigt, **mehr):
    s = {"wurf": {"gezeigt": gezeigt, "eintraege": WURF, "heute": 6},
         "ohm": {"gezeigt": gezeigt, "eintraege": OHM, "ansicht": {"gerade": True}},
         "stimmen": {"gezeigt": gezeigt, "eintraege": WAHL}}
    for k, v in mehr.items():
        s[k] = dict(s.get(k, {}), **v)
    return {"sammlungen": s}


DECK = KOPF + WIE + RUMPF
BUENDEL = KOPF + ('#show: bundle.with(html: "a.html", slides: "s.pdf", handout: "h.pdf", '
                  'title: [T], pages: "step", annotations: p => json(p))\n') + RUMPF
MASS = KOPF + '''#set page(width: 400pt, height: 300pt, margin: 0pt)
#show: presentation.with(title: [T], annotations: p => json(p), theme: "legacy.plain")
#let c = collection("c", fields: ("a", "b"))
#let p = collection("p", multiple: true, fields: (number-field("x", axis: (0, 10)), number-field("y", axis: (0, 10))))
== A
#bar-chart(c, axis: (0, 40), fill: rgb("#ff0000"), height: 300pt)
== B
#scatter-chart(p, fill: rgb("#ff0000"), height: 300pt)
'''
EINE = KOPF + WIE + '#let a = collection("a", fields: (1, 2))\n== A\n#data-table(a)\n'
auftraege = {
    "leer": (DECK, {}),
    "voll": (DECK, {"erg": stand(True)}),
    "zu": (DECK, {"erg": stand(False)}),
    "bis": (DECK, {"erg": stand(True, wurf={"ansicht": {"bis": 2}})}),
    "schritt": (DECK, {"erg": stand(True), "seiten": "step"}),
    "blatt": (DECK, {"erg": stand(True), "h": "1"}),
    "lehrkraft": (DECK, {"h": "1", "typstage_audience": "teacher"}),
    "lehrkraft-klasse": (DECK, {"h": "1", "typstage_audience": "teacher", "erg": stand(True)}),
    "netz": (DECK, {"art": "html"}),
    "netz-sus": (DECK, {"art": "html", "typstage_audience": "students"}),
    "netz-eins": (EINE, {"art": "html"}),
    "buendel": (BUENDEL, {"art": "bundle", "erg": stand(True)}),
    "mass": (MASS, {"erg": {"sammlungen": {
        "c": {"gezeigt": True, "eintraege": {"e": {"nr": 1, "roh": {"a": "10", "b": "30"}}}},
        "p": {"gezeigt": True, "eintraege": reihe(["x", "y"], ["5", "5"])}}}}),
    "rest": (EINE, {"erg": {"sammlungen": {
        "alt": {"gezeigt": True, "eintraege": dict(reihe(["u"], ["0,40"]), z={"nr": 9, "st": "aus", "roh": {"u": "777"}})},
        "geheim": {"gezeigt": False, "eintraege": reihe(["u"], ["888"])},
        "teil": {"gezeigt": True, "ansicht": {"bis": 1}, "eintraege": reihe(["u"], ["41"], ["999"], gruppen=True)}}}}),
    # Was verdrängt wurde oder nie zu sehen war, gehört auf keine Seite.
    "rest-heikel": (EINE, {"erg": {
        "sammlungen": {"fort": {"gezeigt": True, "heute": 1, "eintraege": reihe(["u"], ["51"], ["998"], gruppen=True)},
                       "fort2": {"gezeigt": True, "heute": 2, "ansicht": {"bis": 3}, "eintraege": reihe(["u"], ["52"], ["53"], ["997"], gruppen=True)}},
        "texte": {"alttext": {"t": "ein Text ohne Feld"}},
        "verdraengt": [{"art": "werte", "name": "wurf", "t": "Gruppe 1: 996", "zeit": "2026-01-01T10:00:00"},
                       {"art": "text", "name": "x", "t": "ein alter Text", "zeit": "2026-01-01T10:00:00"}]}}),
    "namen": (KOPF + WIE + '#let s = collection("s", fields: ("trifft voll zu", "trifft eher zu", "trifft eher nicht zu", "trifft nicht zu"))\n'
              '== A\n#side-by-side[x][#bar-chart(s)]\n', {}),
    "rest-bis": (DECK, {"erg": dict(stand(True), bis="f:Würfeln")}),
}
with ThreadPoolExecutor(4) as pool:
    laeufe = {n: pool.submit(typst, n, q, **k) for n, (q, k) in auftraege.items()}
E = {n: f.result() for n, f in laeufe.items()}
for n, (rc, meldung, _) in E.items():
    # Welche Schriften da sind, hängt am Rechner und nicht am Paket.
    if rc or "warning:" in re.sub(r"(?m)^warning: unknown font.*$", "", meldung):
        soll(False, n + ": übersetzt ohne Warnung", meldung)
P = {n: e[2] for n, e in E.items()}
SICHTBAR = ["0,40", "11,1", "16,3", "33", "n = 240"]

print("D1 — leer")
t = text(P["leer"])
soll(seiten(P["leer"]) == 4, "vier Seiten", seiten(P["leer"]))
soll(all(w in t for w in ("Gruppe 7", "Summe", "dagegen", "in A")), "Namen und Titel stehen da")
soll(re.findall(r"\d+,\d+", t) == ["0,2", "0,4", "0,6"], "Kommazahlen nur an der festen Achse", re.findall(r"\d+,\d+", t))
soll("n =" not in t and "%" not in t and " von " not in t, "keine Anteile, kein „n =“, kein „von“")

print("D2 — gezeigt")
t = text(P["voll"])
soll(all(w in t for w in SICHTBAR), "Werte, Anteile und Anzahl", [w for w in SICHTBAR if w not in t])
soll("0,30" in t and "0.30" not in t, "der Punkt wird zum Komma")
soll("71" not in t and "(1 ausgeblendet)" in t, "die ausgeblendete Gruppe ohne Zahlen, aber genannt")
soll("U = 22,1 · I" in t, "die Gerade mit Gleichung", t)
t = text(P["bis"])
soll("n = 160" in t and not re.search(r"\b14 +13 +13\b", t) and re.search(r"\b13 +11 +16\b", t), "„zeige Gruppen 1–2“ gilt auch hier")

print("D3 — verdeckt")
soll(bild(P["zu"]) == bild(P["leer"]) != b"", "bildgleich mit dem leeren Deck")
soll(text(P["zu"]) == text(P["leer"]), "auch der Text", text(P["zu"]))

print("D4 — Musterlösung")
roh = {n: b"MUSTERLOESUNG" in alles(P[n]) or "MUSTERLOESUNG" in text(P[n])
       for n in ("leer", "voll", "schritt", "blatt", "lehrkraft-klasse")}
soll(not any(roh.values()), "auf keiner Folie und in keinem Blatt mit Werten", roh)
soll("MUSTERLOESUNG" in text(P["lehrkraft"]), "im Blatt der Lehrkraft")
with open(P["netz"], encoding="utf-8") as f:
    netz = f.read()
ohne = re.sub(r'<template class="ts-solution" data-for="wurf">.*?</template>', "", netz, flags=re.S)
soll("MUSTERLOESUNG" in netz and "MUSTERLOESUNG" not in ohne, "im HTML nur in der Vorlage fürs Pult")
with open(P["netz-sus"], encoding="utf-8") as f:
    soll("MUSTERLOESUNG" not in f.read(), "nicht in der Fassung für die Klasse")

print("D5 — die übrigen Ausgaben")
soll(seiten(P["schritt"]) == 5, "Schrittseiten: `at: 2` gibt eine Seite mehr", seiten(P["schritt"]))
soll(all(w in text(P["schritt"]) for w in SICHTBAR), "mit den Werten")
soll(seiten(P["blatt"]) == 2 and all(w in text(P["blatt"]) for w in SICHTBAR), "Handzettel", seiten(P["blatt"]))
b = P["buendel"]
soll(seiten(os.path.join(b, "s.pdf")) == 5 and all(w in text(os.path.join(b, "s.pdf")) for w in SICHTBAR)
     and all(w in text(os.path.join(b, "h.pdf")) for w in SICHTBAR), "Bündel")
with open(os.path.join(b, "a.html"), encoding="utf-8") as f:
    soll(re.findall(r"data-da-geo=\"[^\"]*\"", f.read()) == re.findall(r"data-da-geo=\"[^\"]*\"", netz),
         "seine HTML hat dieselben Maße wie die allein gebaute")

print("D6 — Maße")


def rot(ppm, spalten):
    """Je Spaltenbereich (von, bis) die Zeilen mit Rot."""
    k = re.match(rb"P6\s+(\d+)\s+(\d+)\s+255\s", ppm)
    b, h = int(k.group(1)), int(k.group(2))
    d = ppm[k.end():]
    return b, h, [[y for y in range(h) if any(d[3 * (y * b + x)] > 200 and d[3 * (y * b + x) + 1] < 60
                                               for x in range(*s))] for s in spalten]


ppm = bild(P["mass"], 2)
breit = rot(ppm, [])[0]
_, _, (a, b2) = rot(ppm, [(0, breit // 2), (breit // 2, breit)])
soll(a and b2 and abs(len(b2) - 3 * len(a)) <= 4 and abs(a[-1] - b2[-1]) <= 1,
     "30 ist dreimal so hoch wie 10, auf derselben Linie", (len(a), len(b2)))
with open(typst("mass-netz", MASS, "html")[2], encoding="utf-8") as f:
    geos = [json.loads(entities.unescape(g)) for g in re.findall(r'data-da-geo="([^"]*)"', f.read())]
g = geos[0]
soll(a and abs(len(a) - (g["y1"] - g["y0"]) / 4) <= 2, "10 auf der Achse bis 40 ist ein Viertel", (len(a), g))
ppm = bild(P["mass"], 3)
_, _, (p,) = rot(ppm, [(0, breit)])
g = geos[1]
soll(p and abs(len(p) - 0.4 * g["g"]) <= 2, "ein Punkt so groß wie vereinbart", (p, g))
if "--bilder" in sys.argv:
    ziel = sys.argv[sys.argv.index("--bilder") + 1]
    os.makedirs(ziel, exist_ok=True)
    for n in ("leer", "voll", "blatt", "rest", "mass"):
        subprocess.run(["pdftoppm", "-r", "110", "-png", P[n], os.path.join(ziel, n)])

# Der Achsentitel steht mittig unter der Achse, nicht unter der Seitenzahl.
r = subprocess.run(["pdftotext", "-f", "3", "-l", "3", "-bbox", P["mass"], "-"], capture_output=True, text=True).stdout
x = [(float(m.group(1)) + float(m.group(3))) / 2 for m in re.finditer(r'xMin="([\d.]+)" yMin="([\d.]+)" xMax="([\d.]+)" yMax="[\d.]+">x<', r)]
seite = float(re.search(r'<page width="([\d.]+)"', r).group(1))
soll(len(x) == 1 and 0.45 < x[0] / seite < 0.6, "der Titel der x-Achse steht mittig", (x, seite))
r = subprocess.run(["pdftotext", "-bbox", P["namen"], "-"], capture_output=True, text=True).stdout
h = [float(m.group(2)) - float(m.group(1)) for m in re.finditer(r'yMin="([\d.]+)" xMax="[\d.]+" yMax="([\d.]+)">trifft<', r)]
soll(len(h) == 4 and min(h) > 13, "lange Balkennamen brechen um, statt winzig zu werden", h)

print("D7 — nicht mehr im Deck")
t = text(P["rest"])
soll("Nicht zugeordnet · alt" in t and "0,40" in t, "die Werte stehen hinter den Folien", t)
soll("777" not in t and "888" not in t and "geheim" not in t, "nichts Ausgeblendetes, nichts Verdecktes", t)
soll("41" in t and "999" not in t, "nur die Gruppen, die zu sehen waren", t)
t = text(P["rest-heikel"])
soll("51" in t and "52" in t and "53" in t and "998" not in t and "997" not in t, "auch nicht die Gruppen, die heute nicht dabei waren", t)
soll("ein alter Text" in t and "ein Text ohne Feld" in t and "996" not in t, "verdrängte Werte nie, verdrängte Texte wie bisher", t)
t = text(P["rest-bis"])
soll(seiten(P["rest-bis"]) == 2 and "0,40" not in t, "auf einer Folie, die nicht dran war: nichts", t)

print("D8 — Meldungen")
FAELLE = [
    ('#collection("")', "wants a name of 1 to 180"),
    ('#collection("a")', "is a list of what is counted"),
    ('#collection("a", fields: range(13))', "at most 12 fields"),
    ('#collection("a", fields: (1, 1.5))', "takes whole numbers, strings and number-field()"),
    ('#collection("a", fields: (1, "1"))', 'names a field twice: "1"'),
    ('#collection("a", fields: (1,), total: 0)', "whole number above 0"),
    ('#collection("a", fields: (1, number-field("U")), total: 8)', '"U" is measured'),
    ('#collection("a", fields: (1,), groups: 31)', "from 1 to 30"),
    ('#collection("a", fields: (1,), groups: ("x", "x"))', "names a group twice"),
    ('#collection("a", fields: (1,), groups: "x")', "highest group number or a list"),
    ('#collection("a", fields: (1,), multiple: 1)', "multiple: …) is true or false"),
    ('#number-field("U", axis: (3, 1))', "the smaller one first"),
    ('#number-field("U", min: 3, max: 1)', "min above its max"),
    ('#number-field("U", min: "3")', "is a number or none"),
    ('#number-field(" ")', "wants a name of 1 to 60"),
    ('#data-table("a")', "data-table() shows a collection"),
    ('#data-table(a, solution: [])', "data-table(solution: …) is empty"),
    ('#data-table(a, solution: [x#footnote[y]])', "cannot stand in data-table(solution: …)"),
    ('#fit[#data-table(a)]', "data-table() cannot stand inside fit()"),
    ('#bar-chart(m)', "bar-chart() adds up counts over all entries"),
    ('#collection("b", fields: (1,))', "collection() describes values and prints nothing by itself"),
    ('#data-table(a) #textbox("a")', "names a collection (slide 1) and a textbox (slide 1)"),
    ('#data-table(a, rows: 3)', "belongs to a collection with multiple: true"),
    ('#data-table(m, sum: true)', "also measures"),
    ('#data-table(a, height: 1)', "is a length or a fraction"),
    ('#data-table(a, solution: [])', "is empty"),
    ('#data-table(a, size: 0pt)', "is a length above 0 or auto"),
    ('#bar-chart(a, size: -3pt)', "bar-chart(size: …) is a length above 0"),
    ('#bar-chart(a, width: 3)', "bar-chart(width: …) is a length or a share"),
    ('#data-table(a, enter: "quark")', "data-table(enter: \"quark\")"),
    ('#scatter-chart(m, enter: "quark")', "scatter-chart(enter: \"quark\")"),
    ('#bar-chart(a, reference: 17)', "a share from 0 to 1"),
    ('#bar-chart(a, axis: (1,))', "bar-chart(axis: …) is auto or two numbers"),
    ('#bar-chart(a, percent: 1)', "percent: …) is true or false"),
    ('#scatter-chart(e)', "needs a collection with two fields"),
    ('#scatter-chart(m, x: "Q")', 'has "I", "U"'),
    ('#scatter-chart(m, x: "I", y: "I")', "same field on both axes"),
    ('#scatter-chart(m, fit: "cubic")', 'none, "linear" or "proportional"'),
    ('#scene(data-table(a), at: 1)[x]', "scene"),
    ('#data-table(a)\n#data-table(collection("a", fields: (3,)))', 'two different collections are called "a"'),
]
VOR = KOPF + WIE + '''#let a = collection("a", fields: (1, 2))
#let e = collection("e", fields: (1,))
#let m = collection("m", multiple: true, fields: (number-field("I"), number-field("U")))
== A
'''
KAPUTT = [({"wurf": []}, "wurf"), ({"wurf": {"gezeigt": 1}}, "wurf"),
          ({"wurf": {"eintraege": {"g:1": {"roh": {"1": 12}}}}}, "wurf"),
          ({"wurf": {"ansicht": {"bis": "2"}}}, "wurf")]
with ThreadPoolExecutor(4) as pool:
    m = list(pool.map(lambda x: typst("m%d" % x[0], VOR + x[1][0] + "\n"), enumerate(FAELLE)))
    k = list(pool.map(lambda x: typst("k%d" % x[0], EINE, erg={"sammlungen": x[1][0]}), enumerate(KAPUTT)))
schlecht = [(f[0], r[1][:200]) for f, r in zip(FAELLE, m)
            if not (r[0] and f[1] in r[1] and "typstage: " in r[1])]
soll(not schlecht, "%d falsche Aufrufe, jeder mit seinem Satz" % len(FAELLE), schlecht)
schlecht = [r[1][:200] for r in k if not (r[0] and 'values of the collection \\"wurf\\" are broken' in r[1].replace('"wurf"', '\\"wurf\\"'))]
soll(not schlecht, "%d kaputte Dokumente brechen ab" % len(KAPUTT), schlecht)

print("D9 — HTML")
el = re.findall(r'<div class="ts-el ts-data"[^>]*>', netz)
soll(len(el) == 5, "fünf Elemente", len(el))
gut = True
for e in el:
    d, g, f = (json.loads(entities.unescape(re.search("data-da-%s=\"([^\"]*)\"" % a, e).group(1)))
               for a in ("def", "geo", "farben"))
    gut = (gut and d["n"] in ("wurf", "ohm", "stimmen") and d["k"] == "," and g["w"] > 100 and g["h"] > 100
           and 0.5 < g["kap"] < 0.9 and set(f) == {"ink", "leise", "linie", "fill"} and "data-da-font=" in e)
soll(gut, "Beschreibung, Maße und Farben lesbar")
soll(netz.count('<div class="ts-da"></div>') == 5, "je eine leere Schicht für die Laufzeit")
soll(re.search(r'data-at="2-?"', el[-1]), "`at: 2` kommt an", re.search(r'data-at="[^"]*"', el[-1]))
with open(P["netz-eins"], encoding="utf-8") as f:
    soll(f.read().count("ts-el ts-data") == 1, "eine Tabelle ist ein Element")

shutil.rmtree(TMP)
print("\n%d Angaben, %d Fehler" % (zahl, fehler))
sys.exit(1 if fehler else 0)
