// Ein echtes Deck mit einer Sammlung, für den Abschnitt `sammeln` (schueler-app.swift).
// `fassung=2` ist ein neuer Export mit einer Folie mehr.
#import "../../src/lib.typ": *
#let wurf = collection("wurf", fields: (1, 2), groups: 7, total: 80)
#show: presentation.with(title: [Würfeln])

== Zwei Zahlen
#data-table(wurf)
#speaker-note[NOTIZWORT]
#solution[LOESUNGSWORT]
== Danach
Text
#if sys.inputs.at("fassung", default: "1") == "2" [
  == Neu
  Text
]
