#!/usr/bin/env python3
"""
pruefe-lange-titel.py — hält ein Titel, was er braucht, auch über zwei Zeilen?

Die Maße der Themes rechneten mit einer Titelzeile. Bei zweien lag die zweite
unter dem Rumpf oder außerhalb des Bandes, in allen vierzehn Themes und ohne
eine Meldung: `overflow` misst den Rumpf, nicht den Kopf.

Gelesen wird die Lage der Wörter im PDF (`pdftotext -bbox`), in 16:9 und 4:3:

 1  Ein Folientitel über mehrere Zeilen endet über dem Rumpf und beginnt nicht
    höher als ein einzeiliger.
 2  Titel- und Abschnittsfolie bleiben in der Folie, auch mit langem Titel.
 3  In `kontur` steht im Titel, was im Titel steht: Formel, Anführungszeichen,
    ß -- und kein Umbruch klebt zwei Wörter zusammen.
 4  In `skizze` reicht das Klebeband unter die letzte Titelzeile und nicht über
    den Rand (Farbe der Bildpunkte).
 5  Ein sehr langer Vortragstitel (sieben bis neun Zeilen in voller Größe) wird
    so weit verkleinert, dass er samt Untertitel zwischen der Zeile mit dem
    Fach und der mit dem Autor steht. Ein Titel über zwei Zeilen behält seine
    Größe.

    python3 .github/scripts/pruefe-lange-titel.py [--paketpfad PFAD]

Rückgabewert 0, wenn alles stimmt, sonst 1. Braucht poppler-utils.
"""
import html, os, re, shutil, subprocess, sys, tempfile, unicodedata

WURZEL = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
THEMES = ("default lesson night editorial stage klar atlas skizze labor kontur "
          "leiste riso bauhaus siegel").split()
VERSION = re.search(r'^version\s*=\s*"([^"]+)"',
                    open(os.path.join(WURZEL, "typst.toml"), encoding="utf-8").read(),
                    re.M).group(1)

LANG = "Wie wirkt sich die Länge des Hebelarms auf die benötigte Kraft beim Heben aus, wenn man es misst?"
WEIT = "Von der Wippe zum Hebelgesetz, warum ein Arm im Alltag so viel ausmacht"

DECK = f'''#import "@preview/typstage:{VERSION}": *
#show: presentation.with(theme: sys.inputs.th, class: "MA-07", title: [{WEIT}],
  ..if sys.inputs.f == "4:3" {{ (height: slide-height * 4 / 3) }})
= {WEIT}
== Kurz
RUMPF
== {LANG}
RUMPF
== Eins \\ Zwei
RUMPF
'''

SEHR = ("Von der Wippe zum Hebelgesetz: warum ein Arm im Alltag so viel ausmacht und wie wir "
        "die Drehwirkung einer Kraft im Unterricht messen, vergleichen und berechnen können")

VORTRAG = f'''#import "@preview/typstage:{VERSION}": *
#show: presentation.with(theme: sys.inputs.th, class: "MA-07", title: [#sys.inputs.tt],
  subtitle: [UNTERTITEL], author: [AUTOR],
  ..if sys.inputs.f == "4:3" {{ (height: slide-height * 4 / 3) }})
== Eins
RUMPF
'''

KONTUR = f'''#import "@preview/typstage:{VERSION}": *
#show: presentation.with(theme: "kontur", title: [Weg $v/t$ und "Zitat" \\ Straße])
= Weg $v/t$ und "Zitat" \\ Straße
== Eins
RUMPF
'''

klagen = []


def soll(gut, was):
    if not gut:
        klagen.append(was)


def paketpfad_bauen():
    pfad = tempfile.mkdtemp(prefix="typstage-titel-")
    for raum in ("schule", "preview"):
        ziel = os.path.join(pfad, raum, "typstage")
        os.makedirs(ziel)
        os.symlink(WURZEL, os.path.join(ziel, VERSION))
    return pfad


def setzen(quelle, tmp, paketpfad, **eingaben):
    datei, pdf = os.path.join(tmp, "deck.typ"), os.path.join(tmp, "deck.pdf")
    with open(datei, "w", encoding="utf-8") as f:
        f.write(quelle)
    mehr = [t for k, v in eingaben.items() for t in ("--input", f"{k}={v}")]
    r = subprocess.run(["typst", "compile", "--package-path", paketpfad, *mehr, datei, pdf],
                       capture_output=True, text=True)
    if r.returncode or "did not converge" in r.stderr:
        sys.exit("Lange Titel: das Probedeck baut nicht:\n" + r.stderr[:1500])
    return pdf


def woerter(pdf):
    """Je Seite (Breite, Höhe, [(Wort, x0, y0, x1, y1)])."""
    roh = subprocess.run(["pdftotext", "-bbox", pdf, "-"], capture_output=True, text=True).stdout
    seiten = []
    for m in re.finditer(r'<page width="([\d.]+)" height="([\d.]+)">(.*?)</page>', roh, re.S):
        ws = [(html.unescape(w[4]), *map(float, w[:4])) for w in re.findall(
            r'<word xMin="([-\d.]+)" yMin="([-\d.]+)" xMax="([-\d.]+)" yMax="([-\d.]+)">(.*?)</word>',
            m.group(3))]
        seiten.append((float(m.group(1)), float(m.group(2)), ws))
    return seiten


def titel_von(seite, titel):
    """Die Wörter eines Titels, groß oder klein geschrieben; Kürzel und Zeile
    darüber bleiben draußen."""
    gesucht = {w.lower() for w in titel.split()}
    return [w for w in seite[2] if w[0].lower() in gesucht]


def band(pdf, seite, dpi=72):
    """Die Spanne der hellblauen Bildpunkte: (rechts, unten) in Punkten."""
    roh = subprocess.run(["pdftoppm", "-r", str(dpi), "-f", str(seite), "-l", str(seite), pdf],
                         capture_output=True).stdout
    kopf = re.match(rb"P6\s+(\d+)\s+(\d+)\s+255\s", roh)
    b, h = int(kopf[1]), int(kopf[2])
    px = roh[kopf.end():]
    treffer = [(i % b, i // b) for i in range(b * h)
               if abs(px[3 * i] - 0xd5) < 6 and abs(px[3 * i + 1] - 0xe2) < 6
               and abs(px[3 * i + 2] - 0xf0) < 6]
    return (max(x for x, _ in treffer), max(y for _, y in treffer)) if treffer else (0, 0)


def main():
    if shutil.which("pdftotext") is None:
        sys.exit("Lange Titel: pdftotext fehlt (poppler-utils)")
    eigener = "--paketpfad" not in sys.argv
    paketpfad = paketpfad_bauen() if eigener else sys.argv[sys.argv.index("--paketpfad") + 1]
    tmp = tempfile.mkdtemp(prefix="typstage-titel-aus-")
    try:
        for th in THEMES:
            for f in ("16:9", "4:3"):
                wo = f"{th} {f}"
                pdf = setzen(DECK, tmp, paketpfad, th=th, f=f)
                s = woerter(pdf)
                soll(len(s) == 5, f"{wo}: {len(s)} Seiten statt 5")
                for nr, name in ((0, "Titelfolie"), (1, "Abschnittsfolie")):
                    ws = titel_von(s[nr], WEIT)
                    soll(len(ws) >= len(WEIT.split()) - 1, f"{wo}: {name}, Titel unvollständig")
                    rechts = max(w[3] for w in ws)
                    soll(rechts <= s[nr][0] - 12,
                         f"{wo}: {name}, Titel bis {rechts:.0f} von {s[nr][0]:.0f}")
                oben = min(w[2] for w in titel_von(s[2], "Kurz"))
                for nr, titel in ((3, LANG), (4, "Eins Zwei")):
                    ws = titel_von(s[nr], titel)
                    rumpf = next(w for w in s[nr][2] if w[0] == "RUMPF")
                    # Die Kästen der Wörter tragen Luft über und unter der
                    # Tinte; ein Fünftel der Zeile darf sich überschneiden.
                    luft = 0.2 * (rumpf[4] - rumpf[2])
                    tief = max(w[4] for w in ws)
                    # `editorial` stellt kurze Titel in eine Spalte links
                    # vom Rumpf: Dann zählt der Abstand zur Seite.
                    daneben = max(w[3] for w in ws) <= rumpf[1] - 6
                    soll(daneben or tief <= rumpf[2] + luft,
                         f"{wo}: „{titel[:20]}“ endet bei {tief:.0f}, der Rumpf beginnt bei {rumpf[2]:.0f}")
                    # `bauhaus` setzt den Titel unten bündig neben ein Signet,
                    # das höher ist als eine Zeile: zwei Zeilen dürfen bis an
                    # dessen Oberkante hinauf. Das sind 28 pt weniger die
                    # Versalhöhe, je nach Schrift 8 (Gill Sans) bis 9 pt (die
                    # mitgelieferte, wo keine Systemschrift da ist).
                    hub = 12 if th == "bauhaus" else 1.5
                    soll(min(w[2] for w in ws) >= oben - hub,
                         f"{wo}: „{titel[:20]}“ beginnt bei {min(w[2] for w in ws):.0f}, "
                         f"ein einzeiliger bei {oben:.0f}")
                if th == "skizze":
                    for nr, titel in ((0, WEIT), (3, LANG)):
                        rechts, unten = band(pdf, nr + 1)
                        ws = titel_von(s[nr], titel)
                        soll(rechts < s[nr][0] - 6, f"{wo}: Klebeband bis {rechts} von {s[nr][0]:.0f}")
                        letzte = max((w[2] + w[4]) / 2 for w in ws)
                        soll(unten > letzte, f"{wo}: Klebeband endet bei {unten}, letzte Zeile bei {letzte:.0f}")
                v = woerter(setzen(VORTRAG, tmp, paketpfad, th=th, f=f, tt=SEHR))[0]
                # `siegel` setzt den Titel darunter noch einmal in Geheimschrift;
                # dort zählen die Wörter, nicht die Geheimschrift.
                ws = titel_von(v, SEHR)
                # Eines weniger: pdftotext liest im schrägen Titel von `skizze`
                # „köönnen“. Am Bild steht es richtig.
                soll(len(ws) >= len(SEHR.split()) - 1,
                     f"{wo}: sehr langer Titel, {len(ws)} von {len(SEHR.split())} Wörtern")
                lage = {w[0].upper(): w for w in v[2]}
                unter = lage.get("UNTERTITEL")
                # Die Autorenzeile ist die unterste, wenn sie nicht als Wort zu
                # finden ist: gesperrt gesetzt, liest pdftotext Buchstaben.
                autor = lage.get("AUTOR") or max(v[2], key=lambda w: w[4], default=None)
                autor = None if autor is unter else autor
                soll(unter and autor, f"{wo}: Untertitel oder Autor fehlt")
                if ws and unter and autor:
                    mitte = lambda w: (w[2] + w[4]) / 2
                    soll(min(w[2] for w in ws) >= 0, f"{wo}: sehr langer Titel beginnt über der Folie")
                    soll(max(map(mitte, ws)) < mitte(unter), f"{wo}: Titel liegt auf dem Untertitel")
                    # In `editorial` steht der Autor links neben dem Untertitel.
                    soll(autor[3] <= unter[1] - 6 or unter[4] <= autor[2] + 3, f"{wo}: Untertitel bis {unter[4]:.0f}, Autor ab {autor[2]:.0f}")
                    fach = lage.get("MATHEMATIK")
                    if fach:
                        soll(mitte(fach) < min(map(mitte, ws)), f"{wo}: Titel liegt auf der Zeile mit dem Fach")
                # Zwei Zeilen haben Platz: die Größe der Titelschrift bleibt.
                gross = [max(w[4] - w[2] for w in titel_von(woerter(
                    setzen(VORTRAG, tmp, paketpfad, th=th, f=f, tt=tt))[0], tt))
                    for tt in ("Hebelgesetz", "Hebelgesetz im Alltag entdecken")]
                soll(abs(gross[0] - gross[1]) < 1.5 or th in ("skizze",),
                     f"{wo}: zweizeiliger Titel wird verkleinert ({gross[0]:.1f} -> {gross[1]:.1f})")
        for nr, seite in enumerate(woerter(setzen(KONTUR, tmp, paketpfad))[:2]):
            text = " ".join(unicodedata.normalize("NFKC", w[0]) for w in seite[2])
            for stueck in ("v", "t", "ZITAT", "STRAẞE"):
                soll(re.search(rf"(^|\W){stueck}($|\W)", text),
                     f"kontur, Seite {nr + 1}: „{stueck}“ fehlt im Titel ({text})")
            soll(re.search(r"[“”„\"«»]", text), f"kontur, Seite {nr + 1}: Anführungszeichen fehlen")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
        if eigener:
            shutil.rmtree(paketpfad, ignore_errors=True)
    for k in klagen:
        print("  FEHLT " + k)
    print(f"\nLange Titel: {len(klagen)} Fund(e)" if klagen
          else f"\nLange Titel: {len(THEMES)} Themes in zwei Formaten, alle Titel haben Platz")
    return 1 if klagen else 0


if __name__ == "__main__":
    sys.exit(main())
