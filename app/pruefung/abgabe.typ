// Eine Stunde mit Schul-iPads, für abgabe.swift: sieben Gruppen auf der ersten Folie, dreißig
// auf der zweiten. `fassung=dunkel` und `fassung=43` sind dieselbe Stunde in anderem Kleid.
// WORT kommt nur in Notiz und Lösung vor und darf Saal und Schülergeräte nie erreichen.
#import "../../src/lib.typ": *
#let fassung = sys.inputs.at("fassung", default: "hell")
#set text(lang: "de")
#let wurf = collection("wurf", fields: range(1, 7), groups: 7, total: 80)
#let alle = collection("alle", fields: (1, 2), groups: 30)
#show: presentation.with(
  title: [Der Quader], theme: if fassung == "dunkel" { "night" } else { "klar" },
  ..if fassung == "43" { (width: 720pt, height: 540pt) })

== Der Quader wird geworfen
#side-by-side(data-table(wurf, solution: [TABELLENWORT]), bar-chart(wurf, percent: true))
#speaker-note[NOTIZWORT]
#solution[LOESUNGSWORT]
== Alle zusammen
#bar-chart(alle)
