#!/usr/bin/env python3
"""pruefe-notiz.py -- die Notiz als Inhalt: was ankommt, was abbricht, was Papier trägt

    python3 .github/scripts/pruefe-notiz.py

Fünf Teile:

format     `<template class="ts-note">` trägt, was `pruefe-notiz.js` und das Pult
           erwarten: Zeilen mit `data-at`, Anfangswörter, Formeln und Tabellen
           als Text, Zeichnungen als Bild. Nichts wird mit „was ignored during
           HTML export“ weggelassen.
folie      Dieselbe Folie mit und ohne Notiz ist Byte für Byte dieselbe, auch ihre
           Gleichungsnummern. Damit ist jeder Weg erfasst, auf dem etwas aus der
           Notiz auf die Bühne käme, nicht nur die bekannten.
quellen    Eine Quelle in Notiz oder Lösung kommt nicht ins Literaturverzeichnis,
           ein eigener Zähler zählt auf der Folie nicht weiter, `@fn` auf eine
           Fußnote der Folie nennt deren Nummer.
verboten   Je Baustein eine Übersetzung, die mit seiner Meldung abbricht, offen
           hingeschrieben und in einem `context` versteckt.
papier     Der Handzettel mit Notizen, die keinen gewöhnlichen Text tragen, und
           die Fassungen von `--input typstage-audience`.

Gebraucht: typst, poppler (pdftotext). Rückgabewert 0, wenn alles hält, sonst 1.
"""
import os, re, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

WURZEL = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
KOPF = '#import "@preview/typstage:0.7.0": *\n'
SHOW = '#show: presentation.with(handout: "handzettel" in sys.inputs)\n'
fehler, zahl = [], 0


def soll(gut, was, dazu=""):
    global zahl
    zahl += 1
    if not gut:
        fehler.append(was + (": " + str(dazu)[:400] if dazu != "" else ""))


tmp = tempfile.mkdtemp(prefix="typstage-notiz-")
pk = os.path.join(tmp, "pk")
for raum in ("schule", "preview"):
    os.makedirs(os.path.join(pk, raum, "typstage"))
    os.symlink(WURZEL, os.path.join(pk, raum, "typstage", "0.7.0"))
laufnr = 0


def baue(quelle, *extra, art="html"):
    """(Inhalt oder None, Meldungen). Bei PDF ist der Inhalt der Text, Seiten durch \\f."""
    global laufnr
    laufnr += 1
    basis = os.path.join(tmp, "d%d" % laufnr)
    open(basis + ".typ", "w").write(quelle)
    a = ["typst", "compile", "--package-path", pk, "--root", tmp]
    if art == "html":
        a += ["--features", "html", "--format", "html"]
    r = subprocess.run(a + list(extra) + [basis + ".typ", basis + "." + art],
                       capture_output=True, text=True)
    if r.returncode:
        return None, r.stderr
    if art == "pdf":
        t = subprocess.run(["pdftotext", "-layout", basis + ".pdf", "-"], capture_output=True, text=True)
        return t.stdout, r.stderr
    html = open(basis + ".html").read()
    # Ohne die Laufzeit: Die nennt `ts-note` in ihrem Quelltext.
    return re.sub(r"<script>/\*!.*?</script>|<style>/\*!.*?</style>", "", html, flags=re.S), r.stderr


def vorlagen(html, klasse="ts-note"):
    return re.findall(r'<template class="%s"[^>]*>(.*?)</template>' % klasse, html, re.S)


def ohne_vorlagen(html):
    html = re.sub(r'<template class="ts-(?:note|solution)".*?</template>', "", html, flags=re.S)
    html = re.sub(r' data-note="[^"]*"', "", html)
    # Typst schreibt sein Stilblatt für Formeln in den Kopf, sobald eine da ist.
    return re.sub(r"<style>/\* Alignment.*?</style>", "", html, flags=re.S)


def braucht(html, *stuecke):
    for s in stuecke:
        soll(s in html, "in der Vorlage fehlt %r" % s, html)


ALLES = r'''
#speaker-note[
  Vorweg #strong[fett].

  / 1: Frage: Was fällt auf?
  / 2:
    - Zeigen: $x^2 + 6x$
    - Fehler: $frac(1, 2)$
  / Schnelle: Aufgabe 5
  #table(columns: 2, table.header([$x$], [1]), [$y$], [2])
  #figure(circle(), caption: [Kreis])
  #grid(columns: (1fr, 1fr), [links], [rechts])
  #stack([a], [b])
  #align(center, polygon((0pt, 0pt), (9pt, 9pt), (9pt, 0pt)))
  #block(width: 2cm, height: 1cm, place(center, line(length: 1cm)))
  #callout[Achtung]
  #columns(2)[zwei Spalten #colbreak() daneben]
  #rotate(10deg)[schief] #pad(3pt)[Rand] #move(dx: 1pt)[weg] #hide[nie] #repeat[.]
  #layout(r => [gemessen])
  Rot #box(fill: red)[k] #h(1cm) weiter #v(1cm)
  $ integral x dif x $
  = Kopf
]
'''


def teil_format():
    html, m = baue(KOPF + SHOW + "== A\nText\n#pause\nmehr\n" + ALLES)
    soll(html is not None, "die große Notiz übersetzt nicht", m)
    if html is None:
        return
    soll("was ignored" not in m, "Typst lässt etwas weg", m)
    v = vorlagen(html)
    soll(len(v) == 1, "eine Vorlage je Folie", len(v))
    v = v[0]
    braucht(v, "<p>Vorweg <strong>fett</strong>.</p>",
            '<div class="ts-nz" data-at="1">Frage: Was fällt auf?</div>',
            '<div class="ts-nz" data-at="2"><ul><li>Zeigen: <math>', "<mfrac>",
            '<div class="ts-nz" data-wort="Schnelle"><strong class="ts-nw">Schnelle:</strong> Aufgabe 5</div>',
            "<table><thead><tr><th>", "<figcaption>", '<div class="ts-bild"><svg',
            '<span class="ts-zeichen"><svg', '<math display="block">', "<p><strong>Kopf</strong></p>",
            "Rand", "zwei Spalten", "daneben")
    # Kreis, Raster, Stapel, Dreieck, Zeichenblock, Kasten, Drehung, Messung.
    soll(v.count('class="ts-bild"') == 8, "acht Bilder", v.count('class="ts-bild"'))
    soll("<dl" not in v and "<h2" not in v, "Begriffsliste oder Überschrift blieb stehen")
    soll("nie" not in v, "was `hide` verbirgt, steht da")
    # Ein Bild ist so breit wie sein Inhalt, nicht wie sein Platz.
    b = sorted(float(x) for x in re.findall(r'class="ts-bild"><svg[^>]*? width="([\d.]+)pt"', v))
    soll(b and b[0] < 40 and b[-1] <= 270.5, "Breiten der Bilder", b)
    # `.ts-bild` ist ein `div`; in einem Absatz höbe der Browser ihn auf.
    soll(not re.search(r"<p>(?:(?!</p>).)*<div", v, re.S), "ein div in einem p")
    # Hinter der Überlagerung, als Geschwister.
    soll(re.search(r'</div><template class="ts-note"', html), "die Vorlage steht nicht hinter .ts-ov")
    klar = re.search(r'data-note="([^"]*)"', html)
    soll(klar and "\n1: Frage: Was fällt auf?" in klar[1] and "x²" in klar[1]
         and "\n\n\n" not in klar[1], "der Klartext in data-note", klar and klar[1])

    # Die vier Wege, eine Notiz loszuwerden, und die Regel „die letzte gilt“.
    html, m = baue(KOPF + '#presentation(slide([A], note: [ARGUMENT])[x], slide([B])[#speaker-note[EINS]'
                   '#speaker-note[ZWEI] y], slide([C])[z])')
    v = vorlagen(html or "")
    soll(v == ["ARGUMENT", "ZWEI"], "note: und die zweite Notiz", v or m)
    # Nur ein Bild: keine Zeichenkette, aber eine Vorlage.
    html, m = baue(KOPF + SHOW + "== A\n#speaker-note[#circle()]\nx")
    soll(html and "data-note" not in html and len(vorlagen(html)) == 1, "eine Notiz nur aus einem Bild", m)


def teil_folie():
    folie = ('#set math.equation(numbering: "(1)")\n' + SHOW + "== A\n%s$ a $\nText#footnote[Anmerkung]\n"
             "#anim[b]\n#side-by-side[#figure([x], caption: [c])][d]\n#pause\nmehr\n"
             "== B\n$ b $\n#context textbox(\"z\", default: str(counter(math.equation).get().first()))\n")
    notiz = ALLES.replace("#speaker-note[", "#speaker-note[ $ c $ #figure([q], caption: [r]) ", 1)
    ohne, m1 = baue(KOPF + folie % "")
    mit, m2 = baue(KOPF + folie % notiz)
    soll(ohne and mit, "Folie mit und ohne Notiz", m1 + m2)
    if not (ohne and mit):
        return
    soll('data-tb-default="2"' in ohne, "die Probe zählt Gleichungen", re.findall(r'data-tb-default="[^"]*"', ohne))
    # Die Nummern der SVG-Teile hängen am Inhalt, nicht an der Reihenfolge.
    soll(ohne_vorlagen(mit) == ohne_vorlagen(ohne), "die Notiz ändert etwas an der Folie",
         re.findall(r'data-tb-default="[^"]*"', mit))
    # Und im Foliensatz auf Papier ebenso.
    a, _ = baue(KOPF + folie % "", art="pdf")
    b, _ = baue(KOPF + folie % notiz, art="pdf")
    soll(a and a == b, "die Notiz ändert den Foliensatz auf Papier")


# Ein eigener Zähler, eine Quelle und ein Verweis auf eine Fußnote der Folie.
QUELLEN = r"""#let nr = counter("aufgabe")
#let aufgabe(b) = block[#nr.step() Aufgabe #context nr.display(): #b]
#show: presentation.with(%s)
== A
#aufgabe[Erste] Text @offen #footnote[Fuß]<fn>
%s
== B
#aufgabe[Zweite] $ x $
== Literatur
#bibliography(bytes("@book{offen, title={OFFEN}, author={Offen, B}, year={2000}, publisher={V}}
@book{geheim, title={LEHRERBAND}, author={Geheim, A}, year={2000}, publisher={V}}"))
"""


PRIVAT = {
    "Quelle": ("NOTIZ @geheim, #cite(<geheim>)", "NOTIZ [geheim], [geheim]"),
    "Zähler": ("#aufgabe[Dritte] #context nr.step()", "Aufgabe 2: Dritte"),
    "Fußnote der Folie": ("NOTIZ @fn", "NOTIZ <sup>1</sup>"),
}


def teil_quellen():
    # Drei Ausgaben: Browser, Foliensatz und der Handzettel, der seine Notiz selbst trägt.
    def probe(p):
        (was, (hinein, erwartet)), ruf, (art, kopf) = p
        zu = ("--input", "typstage-audience=teacher")
        return ("%s in %s, %s%s" % (was, ruf[1:9], art, " Handzettel" if kopf else ""), erwartet, art, kopf,
                baue(KOPF + QUELLEN % (kopf, ruf % hinein), *zu, art=art), baue(KOPF + QUELLEN % (kopf, ""), *zu, art=art))
    proben = [(a, r, o) for a in PRIVAT.items() for r in ("#speaker-note[%s]", "#solution[%s]")
              for o in (("html", ""), ("pdf", ""), ("pdf", "handout: 1"))]
    for was, erwartet, art, kopf, (mit, m), (ohne, m2) in map(probe, proben):
        soll(mit and ohne, was + ": übersetzt nicht", m + m2)
        if not (mit and ohne):
            continue
        soll("converge" not in m, was + ": konvergiert nicht", m)
        if art == "html":
            v = vorlagen(mit) + vorlagen(mit, 'ts-solution" data-for="slide')
            soll(len(v) == 1 and erwartet in v[0], was + ": steht anders in der Vorlage", v)
        if not kopf:
            soll(ohne_vorlagen(mit) == ohne_vorlagen(ohne), was + ": ändert etwas an den Folien",
                 re.findall(r"LEHRERBAND|Aufgabe \d: Zweite", mit))
        else:
            soll("LEHRERBAND" not in mit and "Aufgabe 2: Zweite" in mit, was + ": wirkt auf die Folien", mit)


# Je Baustein, was hineingeschrieben wird, und woran es scheitern muss.
VERBOTEN = {
    "footnote": ("x#footnote[LECK]", "a footnote cannot stand in"),
    "bleed": ("x #bleed(rect())", "bleed() cannot stand in a speaker note"),
    "fit": ("x #fit(rect())", "fit() cannot stand in a speaker note"),
    "pause": ("x #pause y", "pause cannot stand in a speaker note"),
    "anim": ("x #anim[a]", "anim cannot stand in a speaker note"),
    "morph": ('x #morph("m")[a]', "morph cannot stand in a speaker note"),
    "stagger": ("x #stagger[a][b]", "stagger cannot stand in a speaker note"),
    "alternatives": ("x #alternatives[a][b]", "alternatives cannot stand in a speaker note"),
    "cue": ('x #cue("c", [a])', "cue cannot stand in a speaker note"),
    "tiles": ("x #tiles[a][b]", "tiles cannot stand in a speaker note"),
    "build": ("x #build(k => rect(), steps: 2)", "build cannot stand in a speaker note"),
    "scene": ("x #scene(v => rect(), stops: (1, 2))", "scene cannot stand in a speaker note"),
    "camera": ('x #camera("p")', "camera cannot stand in a speaker note"),
    "video": ('x #video("v.mp4")', "video cannot stand in a speaker note"),
    "embed": ('x #embed(html: "<p>a</p>")', "embed cannot stand in a speaker note"),
    "textbox": ('x #textbox("t")', "textbox cannot stand in a speaker note"),
    "bridge-job": ('x #bridge-job("a", (s: 1))', "bridge-job() cannot stand in a speaker note"),
    "solution": ("x #solution[y]", "solution() cannot stand in a speaker note"),
    "leer": ("", "a speaker note is empty"),
    "Schritt zu hoch": ("/ 1: a\n/ 3: b", "a speaker note names step 3 (`/ 3: …`), but the slide \"A\" has 2 steps"),
    "Schritt null": ("/ 0: a", "names step 0"),
}
# Im `context` sieht die Prüfung beim Aufruf nichts; dann muss der Satz selbst
# abbrechen. `pause` und `solution` tun dort nichts, ein Schritt wird nicht gelesen.
VERSTECKT = [k for k in VERBOTEN if k not in ("pause", "solution", "leer", "Schritt zu hoch", "Schritt null")]


def teil_verboten():
    def probe(p):
        name, hinein, erwartet = p
        html, m = baue(KOPF + SHOW + "== A\nText\n#pause\nmehr\n#speaker-note[" + hinein + "]\n")
        return name, html, m, erwartet
    proben = [(k, *v) for k, v in VERBOTEN.items()]
    proben += [(k + " im context", "x #context [" + VERBOTEN[k][0] + "]",
                "bleed() was laid out" if k == "bleed" else VERBOTEN[k][1]) for k in VERSTECKT]
    with ThreadPoolExecutor(6) as p:
        for name, html, m, erwartet in p.map(probe, proben):
            soll(html is None, name + ": übersetzt, statt abzubrechen")
            soll(erwartet in m, name + ": andere Meldung", m[:300])
    # Und was darf, darf: `anim(at: 4)` macht vier Schritte.
    html, m = baue(KOPF + SHOW + "== A\n#anim(at: 4)[x]\n#speaker-note[/ 4: ja]\n")
    soll(html is not None, "Schritt 4 gibt es, wenn ein anim dort steht", m)


def teil_papier():
    hz = ("--input", "handzettel=1")
    deck = (KOPF + SHOW + "== A\n#speaker-note[/ 1: NUREINS]\nx\n== B\n#speaker-note[#circle()]\ny\n"
            "== C\n#speaker-note[OBEN #rect(height: 9cm) UNTEN]\nz\n== D\nLETZTE\n")
    t, m = baue(deck, *hz, art="pdf")
    soll(t and "NUREINS" in t, "eine Notiz nur aus `/ 1:` fehlt im Handzettel", m or t)
    # Zu lang für ihren Platz: Das Blatt bricht um, nichts liegt übereinander.
    s = (t or "").split("\f")
    soll(len(s) > 2 and "UNTEN" in s[1] and "LETZTE" not in s[1] and "LETZTE" in s[2],
         "eine lange Notiz läuft in die nächste Folie", [x.split() for x in s])
    linien = lambda f: baue(KOPF + "#show <ts-handout-lines>: [LINIEN]\n" + SHOW + "== A\n" + f + "\nx",
                            *hz, art="pdf")[0] or ""
    soll("LINIEN" in linien(""), "ohne Notiz fehlen die Schreiblinien")
    soll("LINIEN" not in linien("#speaker-note[#circle()]"), "neben einer Notiz aus einem Bild stehen Schreiblinien")

    # Für die Klasse: keine Spur, weder im HTML noch im Handzettel.
    for wert in ("students", "true"):
        zu = ("--input", "typstage-audience=" + wert)
        html, m = baue(deck, *zu)
        soll(html and not re.search('<template(?! class="ts-tafel-grund")', html) and "data-note" not in html and "NUREINS" not in html,
             wert + ": die HTML trägt noch eine Notiz", m)
        t, m = baue(deck, *hz, *zu, art="pdf")
        soll(t and "NUREINS" not in t and "OBEN" not in t and "LETZTE" in t, wert + ": Notiz im Handzettel", m or t)
    html, m = baue(deck)
    lehr, m2 = baue(deck, "--input", "typstage-audience=teacher")
    soll(html and html == lehr, "teacher: die HTML ist nicht dieselbe wie ohne Angabe", m2)
    for wert in ("Students", "false", ""):
        html, m = baue(deck, "--input", "typstage-audience=" + wert)
        soll(html is None and '--input typstage-audience= is "students"' in m,
             "typstage-audience=%r wird nicht abgelehnt" % wert, m[:200])


try:
    for teil in (teil_format, teil_folie, teil_quellen, teil_verboten, teil_papier):
        teil()
finally:
    shutil.rmtree(tmp, ignore_errors=True)
print("%d Angaben, %d Fehler" % (zahl, len(fehler)))
for f in fehler:
    print("  FEHLER " + f)
sys.exit(1 if fehler else 0)
