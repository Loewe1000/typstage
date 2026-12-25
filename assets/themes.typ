// Das Themenbild der README, von Typst gesetzt — so wie das Zeichen daneben.
//
//   python3 .github/scripts/bau-themenbild.py
//
// Zwei Durchgänge, und deshalb zwei Modi in einer Datei. Erst wird dieselbe
// Folie einmal je Theme gesetzt; dann werden die Bilder auf zwei Blätter
// gelegt: die fünf allgemeinen Themes und die neun für den Unterricht. Das Skript daneben tut nichts weiter, als beides in der
// richtigen Reihenfolge aufzurufen.
//
//   typst compile --input modus=folie --input thema=lesson assets/themes.typ …
//   typst compile --input modus=blatt assets/themes.typ assets/themes.png
//   typst compile --input modus=klassen assets/themes.typ assets/themes-classroom.png
//
// Warum das Theme von außen kommt und nicht vierzehnmal im Quelltext steht: sonst
// vergleicht das Bild nicht die Themes, sondern meine Tippfehler. Ein Rumpf,
// ein Durchgang je Theme, kein Unterschied außer dem einen, um den es geht.
//
// Warum die Beschriftungen im zweiten Durchgang und nicht in einem Bildwerk-
// zeug entstehen: es ist ein Bild über Typografie. Es in einer Schrift zu
// beschriften, die das Paket nirgends benutzt, wäre ein seltsamer Anfang.
//
// Das Bild veraltet, sobald sich ein Theme ändert, und es hat genau das
// getan: die alte Fassung zeigte `themes.lesson` mit blauer Überschrift und
// oranger Linie, Monate nachdem daraus rot auf blauer Linie geworden war. Wer
// ein Theme anfasst, lässt danach das Skript laufen.
#import "@preview/typstage:0.7.0": *
#import "../src/zustand.typ": theme-state

#let modus = sys.inputs.at("modus", default: "folie")

// =============================================================================
// Durchgang 1 — eine Folie, ein Theme
// =============================================================================
#let namen = ("default", "lesson", "night", "editorial", "stage")
#let klassen = ("klar", "atlas", "skizze", "labor", "kontur", "leiste", "riso",
                "bauhaus", "siegel")
#let klasse = (klar: "MA-07", atlas: "NW-07", skizze: "BI-07", labor: "PH-07",
               kontur: "DE-07", leiste: "CH-07", riso: "EN-07",
               bauhaus: "MA-07", siegel: "MA-07")

#if modus == "folie" {
  let name = sys.inputs.at("thema", default: "default")
  assert(name in namen + klassen, message: "themes.typ: --input thema= ist eines "
    + "von " + (namen + klassen).map(repr).join(", ") + ", nicht " + repr(name))

  show: presentation.with(theme: name, title: [Four triangles in a square],
                          class: klasse.at(name, default: none))

  // Die Farben der Zeichnung kommen aus dem Theme, damit das Bild auch zeigt,
  // wie sich eine eigene Zeichnung einfügt.
  let zeichnung = context {
    let t = theme-state.get()
    let (a, b) = (105pt, 180pt)
    let dreieck(x, y, ..ecken) = place(dx: x, dy: y,
      polygon(fill: t.accent, stroke: 1pt + t.paper, ..ecken))
    block(width: a + b, height: a + b, fill: t.accent.mix((t.paper, 75%)), {
      dreieck(0pt, 0pt, (0pt, 0pt), (b, 0pt), (0pt, a))
      dreieck(b, 0pt, (0pt, 0pt), (a, 0pt), (a, b))
      dreieck(a, b, (b, 0pt), (b, a), (0pt, a))
      dreieck(0pt, a, (0pt, 0pt), (a, b), (0pt, b))
      place(center + horizon, text(1.9em, $c^2$))
    })
  }

  [
    == Four triangles in a square

    #side-by-side(
      split: (auto, 1fr), gutter: 30pt,
      zeichnung,
      [
        - The inner square has side $c$
        - Moved around, the same four leave $a^2 + b^2$

        #callout(title: [Remember])[
          The area left over cannot change. Only its shape does.
        ]
      ],
    )
  ]
}

// =============================================================================
// Durchgang 2 — die Bilder auf ein Blatt
// =============================================================================
// Zwei Spalten, drei Zeilen. Die sechste Zelle bleibt frei und trägt den Satz,
// der das Bild erklärt — so braucht die README keine Bildunterschrift dafür.
#if modus == "blatt" {
  let breit = 470pt
  let luft = 18pt

  set page(width: breit * 2 + luft * 3, height: auto, margin: luft,
           fill: rgb("#ffffff"))
  set text(font: ("Helvetica Neue", "Helvetica", "Arial"), size: 10pt,
           fill: rgb("#5a5f66"))

  let zelle(name) = {
    block(
      stroke: 0.5pt + rgb("#d6d8dc"),
      image("themes-" + name + ".png", width: breit),
    )
    v(5pt)
    text(font: ("SF Mono", "Menlo", "DejaVu Sans Mono"), size: 9.5pt,
         "themes." + name)
  }

  grid(
    columns: (breit, breit), rows: auto, column-gutter: luft, row-gutter: luft,
    ..namen.map(zelle),
    // Die freie Zelle. Vertikal auf die Mitte der Nachbarfolie gebracht, damit
    // der Satz nicht oben klebt.
    block(width: breit, inset: (top: breit * 9 / 16 * 0.34))[
      #set text(size: 13pt, fill: rgb("#23303f"))
      The same slide, five built-in themes.
      #v(6pt)
      A theme is a plain dictionary, so
      #v(4pt)
      #text(font: ("SF Mono", "Menlo", "DejaVu Sans Mono"), size: 12pt,
            fill: rgb("#c0491f"))[themes.lesson + (accent: blue)]
      #v(4pt)
      is already a valid one.
    ],
  )
}

// Die neun für den Unterricht: drei mal drei, ohne freie Zelle.
#if modus == "klassen" {
  let breit = 312pt
  let luft = 16pt
  set page(width: breit * 3 + luft * 4, height: auto, margin: luft,
           fill: rgb("#ffffff"))
  grid(
    columns: (breit,) * 3, column-gutter: luft, row-gutter: luft,
    ..klassen.map(name => {
      block(stroke: 0.5pt + rgb("#d6d8dc"),
            image("themes-" + name + ".png", width: breit))
      v(4pt)
      text(font: ("SF Mono", "Menlo", "DejaVu Sans Mono"), size: 9.5pt,
           fill: rgb("#5a5f66"), "theme: \"" + name + "\"")
    }),
  )
}
