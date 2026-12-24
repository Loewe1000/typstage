// Prüfdeck für pruefung/main.swift. `fassung=2` ist derselbe Vortrag nach einem
// neuen Export: eine Folie mehr.
#import "../../src/lib.typ": *
#set text(lang: "de") if sys.inputs.at("notiz", default: none) != none
#show: presentation.with(title: [Prüfdeck])
#let fremd = sys.inputs.at("fremd", default: none)

== Eins
Text #link("material.pdf")[PDF] #link("lauf.command")[Skript] #link("profil.mobileconfig")[Profil] #link("mailto:a@example.org")[Mail]
// Was der Server neben dem Deck herausgibt, muss hier stehen.
#link("noten.json")[Daten] #link("werte.json")[Daten] #link("neben.json")[Daten] #link("aufgabe-loesung.pdf")[Blatt] #link("übersicht 1.pdf")[Übersicht]
#if fremd != none { embed(url: fremd + "?embed", height: 40pt) }
== Zwei
b
== Drei
c
#if sys.inputs.at("fassung", default: "1") == "2" [
  == Vier
  d
]
// Für den Abschnitt „spiegel“.
#if sys.inputs.at("notiz", default: none) != none [
  == Mit Lösung
  #if sys.inputs.notiz == "1" { speaker-note[Die Notiz.] }
  #solution[Die Lösung.]
]
