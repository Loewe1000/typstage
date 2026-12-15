// Ein Textfeld, in das während des Vortrags geschrieben wird.
//
//   typst compile --root . examples/textfeld.typ textfeld.pdf
//   typst compile --root . --format html --features html examples/textfeld.typ textfeld.html

#import "@preview/typstage:0.5.0": *

#set text(lang: "de")

#show: presentation.with(
  theme: "klar",
  title: [Mitschreiben],
  subtitle: [Textfelder im Vortrag],
)

== Zwei offene Fragen

#side-by-side[
  *Was nehmen wir mit?*
  #textbox("mitnehmen", height: 250pt)
][
  *Was ist noch unklar?*
  #textbox("unklar", height: 250pt)
]

== Ideen sammeln

#textbox(
  "ideen",
  height: 1fr,
  size: 22pt,
  alt-font: "Courier New",
  default: ```md
  # Unsere Ideen
  - **Erste** Idee
  - *Zweite* Idee
    - mit einem Unterpunkt
  ```,
)
// Platz für die Foliennummer unter dem Feld.
#v(14pt)

== Erst beim zweiten Klick

Was meint ihr?

#textbox("meinung", at: 2, height: 180pt)

== Dasselbe Feld noch einmal

Gleicher Name, gleicher Text.

#textbox("ideen", height: 240pt)
