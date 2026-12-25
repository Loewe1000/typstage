#!/usr/bin/env python3
"""Übersetzt ein Deck fünfmal konvergiert -- oder gar nicht?

    python3 .github/scripts/pruefe-konvergenz.py

Typst läuft die Auszeichnung bis zu fünfmal und gibt dann auf. Ein Deck, das
nicht konvergiert, übersetzt trotzdem: es meldet nur eine Warnung und liefert
irgendeinen der Zwischenstände. Im Bau der Beispiele fällt das auf, weil dort
auf Warnungen geachtet wird -- aber nur für Decks, die es gibt.

Diese Probe hält die Aufbauten fest, die es einmal zerrissen hat. Alle haben
dieselbe Gestalt: ein aufdeckender Befehl, dessen Schritt aus dem gelesenen
Schrittzeiger *berechnet* und an `track` hereingereicht wird, dazu ein Körper
mit etwas außerhalb des Flusses (`place` mit Verschiebung) und ein Kasten
fester Größe. Gemessen an einem echten Deck der Klasse 5: fünf Warnungen bei
`cue`, neun bei `stagger`.

Behoben ist es, indem die Kette ihre Schritte von `track` vergeben lässt
(`at: auto`) statt sie selbst zu rechnen. Diese Probe misst das Ergebnis, nicht
den Weg dorthin: sie fragt nur, ob das Deck konvergiert.
"""
import os, re, shutil, subprocess, sys, tempfile

WURZEL = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

RUMPF = """#import "@preview/typstage:0.7.0": *
#show: presentation.with(title: [Konvergenz])

== Folie
#box(width: 600pt, height: 216pt, {{
  anim[Davor]
  for w in (0, 1, 2) {{
    {aufruf}
  }}
}})
"""

STUECK = 'box(width: 80pt, height: 62pt, place(top + left, dx: 35pt, [x]))'

FAELLE = {
    "cue, drei Aufrufe":      'cue("g", %s)' % STUECK,
    "stagger, drei Aufrufe":  'stagger(%s)' % STUECK,
    "anim, drei Aufrufe":     'anim(%s)' % STUECK,
    "cue im place":           'place(top + left, dx: w * 100pt, cue("g", %s))' % STUECK,
    "alternatives":           'alternatives(%s, %s)' % (STUECK, STUECK),
    "tiles":                  'tiles(%s, %s)' % (STUECK, STUECK),
    # Jedes `stride` außer 1 las den Zeiger; gemessen acht Meldungen, bei
    # `stride: 2` wie bei `stride: 0`.
    "tiles mit stride":       'tiles(stride: 2, %s, %s)' % (STUECK, STUECK),
    "build":                  'build(k => %s, steps: 2)' % STUECK,
    "scene":                  'scene("s" + str(w), t => %s, stops: (0, 1), tween: 4)' % STUECK,
    # Im Browser reicht `alternatives(morph: …)` jeder Fassung ihr `at` aus dem
    # gelesenen Zeiger herein. Seit `track` einen Morph hinter Schritt eins
    # nachzieht, darf daran kein Update hängen: die Kette rückt den Zeiger
    # selbst vor, ohne Gelesenes. Die drei Aufrufe liegen damit auf 3/4, 5/6
    # und 7/8 statt alle drei auf 3/4.
    "alternatives mit morph": 'alternatives(morph: true, %s, %s)' % (STUECK, STUECK),
    # Dasselbe in einer Kachel, und erst dort riss es: mit dem Nachziehen am
    # gelesenen `at` gemessen dreizehn Meldungen, ohne keine.
    "alternatives mit morph in einer Kachel":
        'tiles([K], alternatives(morph: true, [R], [T]))',
}

# Eine `cue`-Gruppe in einem Wirt, und dahinter eine weitere Folie. Der Wirt
# setzt seinen Rumpf in der Überlagerung ein zweites Mal, hinter der Folie, wo
# die Gruppe schon alle Punkte hat. Gemessen, bevor `ad-nr` in `track` gelesen
# wurde: bei beiden Wirten zwei Meldungen "a measured element did not
# stabilize" und "document did not converge", gezeigt auf den Listenpunkt.
# Nur mit einer Liste, und nur mit der Folie danach. Und fünf Punkte in einem
# `anim` brachen ab: die Kopie legte ihre Punkte als 6 bis 10 noch einmal ab,
# und die Prüfung am Deckende meldete "would get a point 10". Ebenso ein
# einziger Punkt mit `nr: 1` in einem `anim`, auch ohne Folie danach: die
# Kopie legte die 1 ein zweites Mal ab, "gives a digit to two points".
WIRT = """#import "@preview/typstage:0.7.0": *
#show: presentation.with(title: [Konvergenz])

== Folie
#{aufruf}

== Danach
Text
"""

WIRTE = {
    "cue in anim, Folie danach":         'anim(cue("g")[\n- a\n- b\n])',
    "cue in einer Fassung, Folie danach": 'alternatives([a], cue("g")[\n- a\n- b\n])',
    "fünf cue-Punkte in anim":           'anim(cue("g", [a], [b], [c], [d], [e]))',
    "cue mit nr: in anim":               'anim(cue("g", nr: 1)[\n- a\n])',
}

# Ein Morph ohne eigenen Namen in einem Wirt, und dieselbe Folie noch einmal
# dahinter. Der Wirt setzt seinen Rumpf für den Sprite ein zweites Mal, und
# solange die Nummer hinter dem Namen ein `state` war, zählte die Kopie mit:
# diese Probe zählte elf Meldungen bei der Kachel und neun beim `anim`, und
# die zweite Folie legte R und T im Browser beide auf Schritt 6. Mit einem
# eigenen Namen war es still, und mit einer bloßen Textfolie dahinter auch.
FOLGE = """#import "@preview/typstage:0.7.0": *
#show: presentation.with(title: [Konvergenz])

== Folie
#{aufruf}

== Noch einmal
#{aufruf}
"""

FOLGEN = {
    "stagger mit morph in einer Kachel, zwei Folien":
        'tiles([K], stagger(morph: true)[R][T])',
    "alternatives mit morph in anim, zwei Folien":
        'anim(alternatives(morph: true, [R], [T]))',
}

# Nichts mehr offen. Bleibt als Fach stehen, damit ein neuer Fund hier landen
# kann, statt den Lauf rot zu färben, bevor jemand ihn ansehen konnte.
OFFEN = {}

# `camera` zielt auf ein `pin` und braucht deshalb einen eigenen Rumpf.
KAMERA = """#import "@preview/typstage:0.7.0": *
#show: presentation.with(title: [Konvergenz])

== Folie
#box(width: 600pt, height: 216pt, {{
  anim[Davor]
  place(top + left, pin(<ziel>, {stueck}))
  for w in (0, 1, 2) {{ camera(<ziel>) }}
}})
""".format(stueck=STUECK)


# Ein eigener Zähler in vielen Notizen und Lösungen: Sein Stand wird danach
# zurückgestellt. Auf den alten Wert gestellt hing jede Folie an der davor, und
# ab der vierten reichten fünf Läufe nicht. Und `tour`, das von seinen fünf
# keinen übrig hat, mit einem `context` in der Notiz, wie ihn jede Zeichnung hat.
ZAEHLER = """#import "@preview/typstage:0.7.0": *
#let auf = { counter("a").step(); context counter("a").display() }
#show: presentation.with(title: [Konvergenz])
#for i in range(12) [
  == Folie #i
  Aufgabe #auf
  #speaker-note[Extra #auf #auf]
  #solution[Noch #auf]
]
"""

# Eine Notiz zu Schritt 3 neben einer Lücke, und irgendwo `#invert`: Die Prüfung der
# Schrittzahl schlägt im ersten Lauf an. Als sie im `context` der Folie stand, fehlte dort
# die ganze Folie, und fünf Läufe reichten nicht.
NOTIZ = """#import "@preview/typstage:0.7.0": *
#show: presentation.with(title: [Konvergenz])

== Folie
#build(from => { box(width: 60pt, height: 20pt)[#gap("b1", [7])] }, steps: 3)
#speaker-note[
  / 3: drei
]
== Danach
#invert
"""


def tour():
    with open(os.path.join(WURZEL, "examples", "tour.typ"), encoding="utf-8") as f:
        return f.read().replace("speaker-note[", "speaker-note[#context [x] ", 1)


# Lücken und Flächen ohne Namen heißen nach ihrer Nummer auf der Folie. Als die
# Lücke diese Nummer im Browser selbst las, lief ein `#pause` mit Tabelle nicht
# mehr zusammen, und `tour` erst recht nicht. Gelesen wird sie nur auf Papier,
# deshalb hier alle drei Ausgaben.
LUECKEN = """#import "@preview/typstage:0.7.0": *
#show: presentation.with(title: [Konvergenz],
  pages: sys.inputs.at("seiten", default: "slide"))

== Folie
A
#pause
#table(columns: 2, gap[1], gap(reveal: auto)[2])
#anim[B #gap[3]]

== Danach
#anim[x] #gap[z]
#side-by-side[#ink-area(grid: "dots", height: 1fr)][#ink-area(height: 1fr, solution: [y])]
"""


# `bundle(pages: "step")`: die HTML steht vor den Schrittseiten, und Typst sucht
# zu einer Messung auch dort. Solange die HTML erst im zweiten Lauf wusste, dass
# sie eine ist, reichten fünf Läufe nicht: elf bis zwanzig Meldungen, das `x`
# erschien nie, und eine Lücke mit `reveal: auto` stand auf einem falschen
# Schritt -- die Klasse sah ihre Lösung von Anfang an. Gefragt sind darum beide:
# keine Meldung, und die HTML Byte für Byte wie allein gebaut.
BUENDEL = {
    "Lücken in alternatives": """== Zwei
#alternatives([Eins #gap(reveal: auto)[9]], [Zwei #gap(reveal: auto)[8]])
== Drei
#anim[eins]
#alternatives([Eins #gap(reveal: auto)[7]], [Zwei #gap(reveal: auto)[6]])
Text #gap(reveal: auto)[5]
""",
    "Auftritt in alternatives": """== Zwei
#alternatives([A], [#anim[x]])
== Drei
Text
""",
    "Auftritt in build": """== Zwei
#build(k => if k == 2 [#anim[x]] else [y], steps: 2)
== Drei
Text
""",
}


def buendel(name, rumpf, ordner, paketpfad):
    """Meldungen des Bündels, und ob seine HTML die allein gebaute ist."""
    kopf = '#import "@preview/typstage:0.7.0": *\n#show: %s\n\n== Eins\nA #pause B\n'
    ort = os.path.join(ordner, "buendel")
    os.makedirs(ort, exist_ok=True)
    html = []
    for art, zeile, mehr, ziel in (
            ("html", 'presentation.with(pages: "step")', ["--features", "html"], "a.html"),
            ("bundle", 'bundle.with(html: "b.html", slides: "s.pdf", handout: "h.pdf", pages: "step")',
             ["--features", "bundle,html"], "")):
        datei = os.path.join(ort, art + ".typ")
        with open(datei, "w", encoding="utf-8") as f:
            f.write(kopf % zeile + rumpf)
        lauf = subprocess.run(["typst", "compile", "--format", art, *mehr, "--package-path",
                               paketpfad, "--root", ordner, datei,
                               os.path.join(ort, "aus", ziel) if ziel else os.path.join(ort, "aus")],
                              capture_output=True, text=True)
        if lauf.returncode:
            return "übersetzt nicht -- " + lauf.stderr[:200]
        n = len(re.findall(r"did not converge|did not stabilize", lauf.stderr))
        if n:
            return "%d Konvergenzmeldung(en) (%s)" % (n, art)
        with open(os.path.join(ort, "aus", ziel or "b.html"), encoding="utf-8") as f:
            html.append(f.read())
    if html[0] != html[1]:
        spannen = [re.findall(r'data-(?:at|gap-auf)="([^"]*)"', h) for h in html]
        return "die HTML weicht von der allein gebauten ab, Schritte %s statt %s" % (
            spannen[1], spannen[0])


def tour_mit_luecken():
    # Mitten ins Deck, damit Folien davor und dahinter stehen.
    folie = LUECKEN[LUECKEN.index("== Folie"):] + "\n"
    with open(os.path.join(WURZEL, "examples", "tour.typ"), encoding="utf-8") as f:
        q = f.read()
    stellen = [m.start() for m in re.finditer(r"^== ", q, re.M)]
    i = stellen[len(stellen) // 2]
    return q[:i] + folie + q[i:]


def messen(quelle, ordner, paketpfad, *mehr, art="html"):
    datei = os.path.join(ordner, "examples", "deck.typ")
    with open(datei, "w", encoding="utf-8") as f:
        f.write(quelle)
    lauf = subprocess.run(
        ["typst", "compile", "--format", art, "--features", "html", *mehr,
         "--package-path", paketpfad, "--root", ordner,
         datei, os.path.join(ordner, "deck." + art)],
        capture_output=True, text=True)
    fehler = [z for z in lauf.stderr.split("\n") if z.startswith("error:")]
    if fehler:
        return None, fehler[0]
    n = len(re.findall(r"did not converge|did not stabilize", lauf.stderr))
    return n, None


def main():
    with tempfile.TemporaryDirectory() as tmp, tempfile.TemporaryDirectory() as paket:
        for raum in ("schule", "preview"):
            ziel = os.path.join(paket, raum, "typstage")
            os.makedirs(ziel, exist_ok=True)
            os.symlink(WURZEL, os.path.join(ziel, "0.7.0"))
        for f in ("examples", "assets"):  # `tour` holt sich Bilder aus beiden
            shutil.copytree(os.path.join(WURZEL, f), os.path.join(tmp, f))
        klagen = []
        pflicht = [(name, RUMPF.format(aufruf=a)) for name, a in FAELLE.items()]
        pflicht += [(name, WIRT.format(aufruf=a)) for name, a in WIRTE.items()]
        pflicht += [(name, FOLGE.format(aufruf=a)) for name, a in FOLGEN.items()]
        pflicht.append(("camera", KAMERA))
        pflicht.append(("Zähler in Notizen und Lösungen", ZAEHLER))
        pflicht.append(("Notiz mit Schrittzahl, Lücke und invert", NOTIZ))
        pflicht.append(("tour mit einem context in der Notiz", tour()))
        pflicht = [(name, quelle, "html", ()) for name, quelle in pflicht]
        pflicht += [("Lücken ohne Namen nach #pause, " + wie, LUECKEN, art, mehr)
                    for wie, art, mehr in (
                        ("Browser", "html", ()), ("PDF", "pdf", ()),
                        ("Schrittseiten", "pdf", ("--input", "seiten=step")))]
        pflicht += [("tour mit Lücken und Flächen, " + art, tour_mit_luecken(), art, ())
                    for art in ("html", "pdf")]
        for name, quelle, art, mehr in pflicht:
            n, fehler = messen(quelle, tmp, paket, *mehr, art=art)
            if fehler is not None:
                klagen.append("%s: übersetzt nicht -- %s" % (name, fehler))
            elif n and name in WIRTE:
                klagen.append(
                    "%s: %d Konvergenzmeldung(en). Ein Wert, den `cue` liest, "
                    "reist als fertige Zahl in den `context` von track; der "
                    "Sprite des Wirts liest ihn anders, und die Messung des "
                    "Wirts findet ihr Element nicht wieder." % (name, n))
            elif n and name in FOLGEN:
                klagen.append(
                    "%s: %d Konvergenzmeldung(en). Die Nummer hinter einem "
                    "Morph ohne Namen zählt die Kopie des Wirts im Sprite mit; "
                    "als `counter` setzt `sprite-klammer` sie zurück." % (name, n))
            elif n and "Lücken" in name:
                klagen.append(
                    "%s: %d Konvergenzmeldung(en). Die Nummer einer Lücke oder "
                    "Fläche wird auf Papier gelesen und sonst nirgends; ein "
                    "`context` darum kostet einen Lauf." % (name, n))
            elif n:
                klagen.append(
                    "%s: %d Konvergenzmeldung(en). Der Schritt wird aus dem "
                    "gelesenen Schrittzeiger berechnet und an track "
                    "hereingereicht; mit `at: auto` vergibt track ihn selbst, "
                    "und die Messung bleibt stabil." % (name, n))

        os.makedirs(os.path.join(tmp, "buendel", "aus"))
        for name, rumpf in BUENDEL.items():
            fehler = buendel(name, rumpf, tmp, paket)
            if fehler:
                klagen.append("Bündel mit Schrittseiten, %s: %s" % (name, fehler))

        for name, quelle in [
                (name, RUMPF.format(aufruf=a)) for name, a in OFFEN.items()]:
            n, fehler = messen(quelle, tmp, paket)
            if fehler is not None:
                klagen.append("%s (bekannt offen): übersetzt nicht -- %s"
                              % (name, fehler))
            elif not n:
                klagen.append(
                    "%s steht als bekannt offen in dieser Probe, meldet aber "
                    "nichts mehr. Entweder ist es behoben -- dann gehört es "
                    "nach oben zu den Fällen, die sauber sein müssen -- oder "
                    "der Aufbau trifft es nicht mehr." % name)
            else:
                print("  bekannt offen: %s (%d Meldungen)" % (name, n))
        if klagen:
            print("Konvergenz: %d Beanstandung(en)" % len(klagen))
            for k in klagen:
                print("  - " + k)
            return 1
    if OFFEN:
        print("Konvergenz: %d Aufbauten stabil, %d bekannt offen"
              % (len(pflicht) + len(BUENDEL), len(OFFEN)))
    else:
        print("Konvergenz: %d Aufbauten, alle stabil"
              % (len(pflicht) + len(BUENDEL)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
