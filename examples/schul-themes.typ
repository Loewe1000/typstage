// Die neun Unterrichts-Themes an einem Deck.
//
//   typst compile --input theme=labor --input class=MA-07 schul-themes.typ labor.pdf
//   typst compile --input theme=labor schul-themes.typ labor.html --format html --features html
//
// Ohne Eingabe gilt `klar` und die Klasse MA-07. Dieselben Namen wie beim
// Arbeitsblatt: klar, atlas, skizze, labor, kontur, leiste, riso, bauhaus,
// siegel.

#import "@preview/typstage:0.7.0": *

#let name = sys.inputs.at("theme", default: "klar")
#let klasse = sys.inputs.at("class", default: "MA-07")

#set text(lang: "de")

#show: presentation.with(
  theme: name,
  class: klasse,
  title: [Wohin mit Omas Geld?],
  subtitle: [Prozente und Zinsen],
  author: [Frau Berger],
  date: datetime(year: 2026, month: 11, day: 23),
  // Formeln nach ihren Umrissen messen, damit ein Flug genau dort landet,
  // wo die Formel steht.
  style: it => {
    show math.equation: set text(top-edge: "bounds", bottom-edge: "bounds")
    it
  },
)

// Farben und Schrift des Themes, damit die Zeichnungen in jedem der neun passen.
// `siegel` behält sein Rot, auch wenn eine Klasse genannt ist.
#let t = themes.at(name)
#let fach = if name == "siegel" { t.accent } else { class-accent(klasse) }

// Ein Kontostand als Balken: das Geld von Oma hell, jeder Zins darauf voll. Der
// Maßstab ist auf allen Folien derselbe und beginnt bei null, damit 3 % auch wie
// 3 % aussehen.
#let stand(jahr, summe, ..zinsen) = grid(
  columns: (78pt, 1fr, 118pt), column-gutter: 14pt, align: (left + horizon, left + horizon, right + horizon),
  jahr,
  layout(platz => {
    let je = platz.width / 2560
    stack(dir: ltr, spacing: 0pt,
      rect(width: 2400 * je, height: 38pt, fill: fach.lighten(65%), stroke: none),
      ..zinsen.pos().enumerate().map(((i, z)) => rect(width: z * je, height: 38pt,
        fill: if calc.even(i) { fach } else { fach.darken(45%) }, stroke: none)))
  }),
  text(weight: 700, summe),
)

= Der Grundwert

== Oma schenkt uns 2400 €

#speaker-note[
  / 1: Schätzen lassen: „Reicht der Zins für ein Fahrrad?“
  / 2: Den Merksatz an 2400 € und 3 % zeigen.
]

#side-by-side(
  split: (1fr, 200pt),
  gutter: 28pt,
  [
    - Das Geld kommt auf ein Sparkonto.
    - Die Bank zahlt *3 %* Zinsen im Jahr.
    - Wie viel ist das nach einem Jahr?
  ],
  // Hundert Felder für hundert Prozent, drei davon sind der Zins.
  align(center, stack(
    spacing: 10pt,
    grid(columns: 10, gutter: 3pt, ..range(100).map(i => square(size: 14.5pt, stroke: none,
      fill: if i < 3 { fach } else { fach.lighten(75%) }))),
    text(0.85em)[3 von 100 Feldern],
  )),
)

#pause

#callout(title: [Merke])[
  Der Prozentwert ist ein Teil des Grundwerts: #h(0.4em) $W = G dot display(p/100)$
]

== Drei Größen, eine Gleichung

#let gross(wert) = align(center, text(2em, weight: 700, fill: fach, wert))

#side-by-side(
  split: (1fr, 1fr, 1fr),
  card(title: [Grundwert])[#gross[2400 €] #align(center)[das Ganze, $G$]],
  card(title: [Prozentsatz])[#gross[3 %] #align(center)[der Anteil, $p %$]],
  card(title: [Prozentwert])[#gross[?] #align(center)[der Teil, $W$]],
)

#v(0.6em)

#anim(align(center, text(1.7em)[$W = 2400 thin "€" dot 3/100 = 72 thin "€"$]), enter: "fade-up")

= Zinsen über Jahre

== Ein Jahr

#align(center, morph(<zins>, text(1.7em)[$ K_1 = #pin("k", $2400 thin "€"$) dot #pin("q", $1","03$) $]))

#v(0.5em)

#stand([Start], [2400 €])
#stand([1 Jahr], [2472 €], 72)

#v(0.4em)

Zu den 2400 € kommen *72 €* Zinsen: #h(0.3em) $100 % + 3 % = 103 % = 1","03$

== Zwei Jahre

#align(center, morph(<zins>, text(1.7em)[$ K_2 = #pin("k", $2400 thin "€"$) dot #pin("q", $1","03$)^2 $]))

#v(0.5em)

#stand([1 Jahr], [2472 €], 72)
#stand([2 Jahre], [2546,16 €], 72, 74.16)

#v(0.3em)

#callout(title: [Achtung])[
  Im zweiten Jahr sind es *74,16 €*: Auch die Zinsen bringen Zinsen.
]

== Jahr für Jahr

#speaker-note[
  Die Spalte „Zinsen“ von oben nach unten lesen lassen: Sie wächst, obwohl der
  Zinssatz gleich bleibt.
]

#table(
  columns: (0.7fr, 1fr, 1fr, 1fr),
  align: (left, right, right, right),
  inset: (x: 14pt, y: 13pt),
  table.header([Jahr], [am Anfang], [Zinsen], [am Ende]),
  [1], [2400,00 €], [*72,00 €*], [2472,00 €],
  [2], [2472,00 €], [*74,16 €*], [2546,16 €],
  [3], [2546,16 €], [*76,38 €*], [2622,54 €],
)

#v(0.5em)

#callout(kind: "question")[
  Warum wachsen die Zinsen, obwohl der Zinssatz gleich bleibt?
]

== Was wir mitnehmen

#stagger[
  - *Prozentwert*: Grundwert mal Prozentsatz.
  - *Zinsen* sind ein Prozentwert.
  - *Jedes Jahr* kommt ein Faktor dazu, hier 1,03.
]

#v(0.5em)

#anim(callout(title: [Aufgabe])[
  Deine Tante legt 600 € für zwei Jahre an, zu 2 % im Jahr. Wie viel Geld ist
  es am Ende?
])

#solution[$600 thin "€" dot 1","02^2 = 624","24 thin "€"$]
