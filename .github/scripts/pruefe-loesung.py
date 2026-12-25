#!/usr/bin/env python3
"""pruefe-loesung.py -- die Musterlösung kommt nur ans Pult und ins Lehrkraft-Handout

    python3 .github/scripts/pruefe-loesung.py

Ein Prüfwort zu suchen genügt nicht: Eine Zeichnung trägt ihren Text als Umrisse.
Verglichen wird darum dasselbe Deck mit und ohne Lösungen. Was nicht ans Pult
gehört, muss gleich sein: die HTML ohne ihre Vorlagen Byte für Byte, jedes PDF
Pixel für Pixel. Gegenprobe ist das Handout mit `typstage-audience=teacher`, das
abweichen und das Prüfwort tragen muss.

Was im Browser damit geschieht, misst `pruefe-loesung.js`.

Gebraucht: typst, poppler (pdftotext, pdftoppm). Rückgabewert 0, wenn alles hält.
"""
import glob, hashlib, json, os, re, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

WURZEL = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
fehler, zahl = [], 0


def soll(gut, was, dazu=""):
    global zahl
    zahl += 1
    if not gut:
        fehler.append(was + (": " + str(dazu)[:400] if dazu != "" else ""))


tmp = tempfile.mkdtemp(prefix="typstage-loesung-")
pk = os.path.join(tmp, "pk")
for raum in ("schule", "preview"):
    os.makedirs(os.path.join(pk, raum, "typstage"))
    os.symlink(WURZEL, os.path.join(pk, raum, "typstage", "0.7.0"))

# Mit `ohne=1` fallen allein die Lösungen weg, sonst ist es dasselbe Deck.
DECK = r'''#import "@preview/typstage:0.7.0": *
#set text(lang: "de")
#set math.equation(numbering: "(1)")
#show: presentation.with(title: [Leck],
  pages: sys.inputs.at("seiten", default: "slide"),
  handout: if "handzettel" in sys.inputs { int(sys.inputs.handzettel) } else { false })
#let mit(c) = if "ohne" not in sys.inputs { c }
#let bild = rect(width: 60pt, height: 40pt, fill: rgb("#7b1fa2"))[PRUEFWORT]

== Eins
#speaker-note[/ 1: NOTIZWORT]
$ a $
#textbox("ideen", height: 2cm, default: "Vorgabe", solution: mit[- PRUEFWORT: $m = 2$ #bild])
#pause
Zwei
#if "ohne" not in sys.inputs { solution[
  / 1: PRUEFWORT $ b $
  / 2: #table(columns: 2, [PRUEFWORT], [x])
  #figure(bild, caption: [PRUEFWORT])
  = PRUEFWORT
] }

== Zwei
#anim[#textbox("innen", height: 2cm, solution: mit[INNEN #context [PRUEFWORT] #bild])]
#alternatives[#textbox("eins", height: 1cm, solution: mit[PRUEFWORT 1])][#textbox("zwei", height: 1cm, solution: mit[PRUEFWORT 2])]
#build(k => { [#k]; if "ohne" not in sys.inputs { solution[PRUEFWORT gebaut] } }, steps: 2)
#fit[#if "ohne" not in sys.inputs { solution[PRUEFWORT im fit] } Text]

== Drei
#grid(columns: (1fr, 1fr), rows: 6cm, textbox("raster", height: 1fr, solution: mit[PRUEFWORT]), [rechts])
$ c $

== Vier
Ohne.
'''
open(os.path.join(tmp, "deck.typ"), "w").write(DECK)


def baue(name, art, *eingaben, quelle="deck.typ"):
    ziel = os.path.join(tmp, name + "." + art)
    a = ["typst", "compile", "--package-path", pk, "--root", tmp]
    if art == "html":
        a += ["--features", "html", "--format", "html"]
    for e in eingaben:
        a += ["--input", e]
    r = subprocess.run(a + [os.path.join(tmp, quelle), ziel], capture_output=True, text=True)
    soll("did not converge" not in r.stderr, name + ": konvergiert nicht", r.stderr[:300])
    return (ziel if r.returncode == 0 else None), r.stderr


def bilder(pdf):
    """Ein Fingerabdruck je Seite, dazu ob die Farbe der Zeichnung vorkommt."""
    basis = pdf[:-4] + "-s"
    subprocess.run(["pdftoppm", "-r", "50", pdf, basis], check=True)
    seiten = [open(f, "rb").read() for f in sorted(glob.glob(basis + "-*.ppm"))]
    farbe = any(bytes((0x7b, 0x1f, 0xa2)) in s for s in seiten)
    return [hashlib.sha256(s).hexdigest()[:12] for s in seiten], farbe


def text(pdf):
    return subprocess.run(["pdftotext", "-layout", pdf, "-"], capture_output=True, text=True).stdout


def lies(html):
    return re.sub(r"<script>/\*!.*?</script>|<style>/\*!.*?</style>", "", open(html).read(), flags=re.S)


def loesungen(html):
    return re.findall(r'<template class="ts-solution" data-for="([^"]*)">(.*?)</template>', html, re.S)


def nackt(html):
    html = re.sub(r'<template class="ts-solution".*?</template>', "", html, flags=re.S)
    return re.sub(r"<style>/\* Alignment.*?</style>", "", html, flags=re.S)


def teil_html():
    mit, m = baue("mit", "html")
    ohne, m2 = baue("ohne", "html", "ohne=1")
    soll(mit and ohne, "das Deck übersetzt nicht", m + m2)
    if not (mit and ohne):
        return
    soll("was ignored" not in m, "Typst lässt etwas weg", m[:300])
    mit, ohne = lies(mit), lies(ohne)
    # Ein `build` setzt seinen Inhalt je Stufe, die Lösung darin steht einmal da.
    soll([z for z, _ in loesungen(mit)] == ["ideen", "slide", "innen", "eins", "zwei", "slide", "slide", "raster"],
         "Zuordnung und Reihenfolge", [z for z, _ in loesungen(mit)])
    soll(all("PRUEFWORT" in i for _, i in loesungen(mit)), "der Inhalt fehlt in einer Vorlage")
    soll('data-at="2"><table>' in mit, "`/ 2:` in der Lösung")
    soll(loesungen(ohne) == [] and "PRUEFWORT" not in ohne, "die Gegenprobe trägt eine Lösung")
    soll(nackt(mit) == nackt(ohne), "eine Lösung ändert etwas neben ihren Vorlagen")
    soll("PRUEFWORT" not in nackt(mit) and "7b1fa2" not in nackt(mit), "die Lösung steht außerhalb der Vorlagen")
    # Kein Attribut, auch kein Vorgabetext, trägt sie.
    soll("PRUEFWORT" not in " ".join(re.findall(r'data-[\w-]+="[^"]*"', mit)), "die Lösung steht in einem Attribut")
    z, m = baue("klasse", "html", "typstage-audience=students")
    soll(z and not re.search('<template(?! class="ts-tafel-grund")', lies(z)) and "PRUEFWORT" not in lies(z) and "7b1fa2" not in lies(z)
         and "NOTIZWORT" not in lies(z), "students: die HTML trägt etwas Privates", m)


STRICH = {"art": "typstage-klasse", "v": 1, "bis": "f:Vier", "texte": {"ideen": {"t": "KLASSENTEXT"}}}


def teil_papier():
    faelle = {"folien": [], "schritte": ["seiten=step"], "zettel": ["handzettel=1"], "zettel3": ["handzettel=3"],
              "klasse": ["typstage-annotations=" + json.dumps(STRICH)],
              "klasse-zettel": ["handzettel=2", "typstage-annotations=" + json.dumps(STRICH)]}
    proben = []
    for f, e in faelle.items():
        for wer in (None, "students", "teacher"):
            proben.append((f, wer, e + (["typstage-audience=" + wer] if wer else [])))

    def probe(p):
        f, wer, e = p
        paar = [baue("%s-%s-%d" % (f, wer, i), "pdf", *e, *x) for i, x in enumerate(([], ["ohne=1"]))]
        return f, wer, paar, [bilder(z) if z else None for z, _ in paar], [text(z) if z else "" for z, _ in paar]
    with ThreadPoolExecutor(6) as p:
        for f, wer, paar, bild, txt in p.map(probe, proben):
            was = f + (", " + wer if wer else "")
            soll(bild[0] and bild[1], was + ": übersetzt nicht", paar[0][1] + paar[1][1])
            if not (bild[0] and bild[1]):
                continue
            if wer == "teacher" and f in ("zettel", "zettel3"):
                soll("PRUEFWORT" in txt[0] and bild[0][1] and "Lösung · ideen" in txt[0] and "Lehrkraft" in txt[0]
                     and "NOTIZWORT" in txt[0], was + ": das Lehrkraft-Handout trägt die Lösung nicht", txt[0])
                soll(txt[0].count("INNEN") == 1, was + ": eine Lösung steht doppelt")
            else:
                soll("PRUEFWORT" not in txt[0] and not bild[0][1], was + ": eine Lösung auf Papier")
                soll(bild[0][0] == bild[1][0], was + ": das PDF ist nicht dasselbe wie ohne Lösungen", bild)
                soll(not (wer == "students" and "NOTIZWORT" in txt[0]), was + ": eine Notiz auf Papier")
                # Was die Klasse geschrieben hat, geht an sie zurück.
                if f == "klasse-zettel":
                    soll(("NOTIZWORT" in txt[0]) == (wer == "teacher"), was + ": die Notiz neben Einträgen der Klasse")
            if f.startswith("klasse"):
                soll("KLASSENTEXT" in txt[0], was + ": die Probe trägt keinen Text der Klasse")


def teil_meldungen():
    kopf = '#import "@preview/typstage:0.7.0": *\n#show: presentation.with()\n== A\n'
    faelle = {
        "Fußnote": ("#solution[x#footnote[y]]", "a footnote cannot stand in solution()"),
        "Fußnote im Feld": ('#textbox("a", solution: [x#footnote[y]])', "a footnote cannot stand in textbox(solution: …)"),
        "Fußnote im context": ("#solution[#context [x#footnote[y]]]", "a footnote cannot stand in a solution"),
        "anim": ("#solution[#anim[y]]", "anim cannot stand in a speaker note or a solution"),
        "bleed": ("#solution[#bleed[y]]", "bleed() cannot stand in"),
        "fit": ("#solution[#fit[y]]", "fit() cannot stand in"),
        "Feld im Feld": ('#textbox("a", solution: textbox("b"))', "textbox cannot stand in"),
        "leer": ("#solution[]", "solution() is empty"),
        "falscher Typ": ('#textbox("a", solution: 3)', "textbox(solution: …) takes content, not"),
        "Name slide": ('#textbox("slide", solution: [y])', 'needs another name than "slide"'),
        "Schritt": ("#solution[/ 2: y]", "a solution names step 2"),
    }

    def probe(p):
        i, (name, (hinein, erwartet)) = p
        open(os.path.join(tmp, "m%d.typ" % i), "w").write(kopf + hinein)
        return name, erwartet, baue("m%d" % i, "html", quelle="m%d.typ" % i)
    with ThreadPoolExecutor(6) as p:
        for name, erwartet, (z, m) in p.map(probe, enumerate(faelle.items())):
            soll(z is None and erwartet in m, name + ": keine oder eine andere Meldung", m[:300])
    open(os.path.join(tmp, "n.typ"), "w").write(kopf + '#textbox("slide")')
    soll(baue("n", "html", quelle="n.typ")[0], "ein Feld „slide“ ohne Lösung wird abgelehnt")


def teil_buendel():
    """Mehrere Ausgaben aus einer Übersetzung: Zustände reisen von einer zur nächsten."""
    quelle = DECK.replace('#show: presentation.with(title: [Leck],\n', '#show: bundle.with(html: "b.html", '
                          'slides: "b.pdf", handout: "h.pdf", title: [Leck],\n')
    quelle = re.sub(r"\n  handout: if .*?\n", ")\n", quelle)
    open(os.path.join(tmp, "b.typ"), "w").write(quelle)
    ziel, m = baue("allein", "html")
    if not ziel:
        return soll(False, "das Deck übersetzt nicht", m)
    allein = [z for z, _ in loesungen(lies(ziel))]
    for wer in (None, "teacher"):
        ziel = os.path.join(tmp, "b-" + str(wer))
        r = subprocess.run(["typst", "compile", "--package-path", pk, "--root", tmp, "--features", "html,bundle",
                            "--format", "bundle", *(["--input", "typstage-audience=" + wer] if wer else []),
                            os.path.join(tmp, "b.typ"), ziel], capture_output=True, text=True)
        was = "Bündel" + (", " + wer if wer else "")
        soll(r.returncode == 0 and "did not converge" not in r.stderr, was + ": übersetzt nicht", r.stderr[:400])
        if r.returncode:
            continue
        soll([z for z, _ in loesungen(lies(ziel + "/b.html"))] == allein, was + ": andere Lösungen als allein")
        soll("PRUEFWORT" not in text(ziel + "/b.pdf"), was + ": eine Lösung im Foliensatz")
        soll(("PRUEFWORT" in text(ziel + "/h.pdf")) == (wer == "teacher"), was + ": das Handout")


try:
    for teil in (teil_buendel, teil_html, teil_papier, teil_meldungen):
        teil()
finally:
    shutil.rmtree(tmp, ignore_errors=True)
print("%d Angaben, %d Fehler" % (zahl, len(fehler)))
for f in fehler:
    print("  FEHLER " + f)
sys.exit(1 if fehler else 0)
