// Eine Stunde für pruefung/weg.swift: ein echtes Deck, so wie es in einem Projektordner
// liegt. `fassung=2` ist ein neuer Export mit einer Folie mehr.
#import "../src/lib.typ": *
// Rot, weil die Probe die Striche im PDF an ihrer Farbe erkennt; ohne Angabe wären sie schwarz.
#show: presentation.with(title: [Steigung & Höhe], speaker-view: (pen: (colors: (rgb("#e63312"),))))

== Eins
Hier wird gezeichnet.

// Rechts unten: Die Striche der Probe beginnen links und gehören der Folie.
#place(bottom + right, gap("blau")[#rect(width: 200pt, height: 60pt, fill: rgb("#0000ff"))])
#if sys.inputs.at("fassung", default: "1") == "2" [
  == Neu dazu
  Text
]
== Zwei
#textbox("ideen", width: 60%, height: 40%)
== Nächste Stunde
Das zeigt das PDF nicht.
