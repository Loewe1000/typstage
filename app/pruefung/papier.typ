// Probe für den Weg von der App zu Typst: setzt, was als Eingabe ankam.
#let annotations = none
#set page(width: 400pt, height: 225pt)
#let roh = sys.inputs.typstage-annotations
#let d = if roh.starts-with("{") { json(bytes(roh)) } else {
  assert(annotations != none, message: "Give presentation() the line annotations: p => json(p)")
  annotations(roh)
}
Klasse #d.klasse.name, Felder #d.keys().sorted().join("+") \
#d.texte.pairs().map(((n, e)) => n + "=" + e.t.slice(0, calc.min(20, e.t.len())) + "/" + e.keys().sorted().join("+")).join("; ")
#if d.texte.values().any(e => e.t == "Gr\u{f6}\u{df}e") [Umlaut heil]
#pagebreak()
#let e = d.sammlungen.w.eintraege.at("g:1")
Striche #d.striche.map(s => s.i).join("+") \
Roh #e.roh.x \/ #e.keys().sorted().join("+")
