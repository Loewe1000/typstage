#import "@schule/schuldocs:0.2.0": show-example, show-module, show-code, tip, info, warning

// Ein Verweis auf eine Überschrift dieses Handbuchs. Gesucht ab hier: Im
// Bündel steht jedes Kapitel mehrmals, in der eigenen Seite, in `alles.html` und
// im PDF, und die nächste ist jeweils die richtige.
#let klar(c) = if c.has("text") { c.text } else if c.has("children") { c.children.map(klar).join() } else if c == [ ] { " " } else { "" }
#let zu(titel) = context {
  let ziele = query(selector(heading).after(here())).filter(h => klar(h.body) == titel)
  assert(ziele.len() > 0, message: "kein Abschnitt „" + titel + "“ hinter diesem Verweis")
  emph(link(ziele.first().location(), titel))
}

= Über dieses Paket

Das `typstage`-Paket erzeugt aus einer einzigen Typst-Datei eine animierte
Präsentation für den Browser -- und aus derselben Quelle eine PDF. Der Satz
dahinter lautet: *Typst setzt, der Browser bewegt.* Typst setzt jede Folie als
SVG und schreibt sie so in die HTML-Datei; im Browser steht sie deshalb genau
wie auf dem Papier. Was sich bewegen soll, meldet man im Quelltext an. Eine
Folie bleibt dabei eine Folie: die PDF hat eine Seite je Folie -- oder, mit
`pages: "step"`, eine je Schritt, sodass das Papier so umblättert wie der
Vortrag.

== Fünf Wörter, die dieses Handbuch benutzt

/ Folie: Ein Bild, von Typst einmal gesetzt. Eine Seite der PDF, ein
  `.ts-slide` in der HTML.
/ Schritt: Ein Druck auf die Pfeiltaste. Eine Folie kann mehrere davon halten;
  am Ende führt der nächste Druck zur nächsten Folie. Die Adresszeile zählt
  Schritte, die Fußzeile zählt Folien.
/ Element: Ein Stück Folie, das die Laufzeit anfassen darf. `anim`, `stagger`,
  `alternatives`, `morph`, `embed`, `video` und `flipbook` erzeugen je eines.
/ Morph: Dasselbe benannte Element zweimal -- auf zwei Folien oder auf zwei
  Schritten einer Folie. Dazwischen fliegt es, Zeichen für Zeichen.
/ Sprecheransicht: Dieselbe Datei ein zweites Mal geöffnet, mit `#speaker` in
  der Adresse. Sie trägt Notiz, Lösung, Uhr und den nächsten Schritt, und nur
  du siehst sie.

== Wo es zwischen den anderen steht

`touying` und `polylux` sind ausgereift, haben weit mehr Themes und machen PDF.
Wer einen gewöhnlichen PDF-Vortrag will, nimmt eines davon. `reveal.js`,
`Slidev` und `Quarto` animieren im Browser, aber der Satz ist dort HTMLs, nicht
Typsts.

Am nächsten kommen die Typst-Pakete, die selbst HTML schreiben.
`touying-exporter` setzt je Folie ein SVG und packt die Folge mit `impress.js`
in eine Datei. `slipst` folgt slipshow und gibt die feste Folie ganz auf: dort
scrollen "slips" von oben nach unten. `animo` behält die feste Folie und bewegt und
verwandelt markierte Stücke darauf, Buchstabe für Buchstabe. Auf der PDF-Seite lohnen daneben `mosaic`,
das die Folien aus denselben Überschriften schneidet wie dieses Paket (`=` für
den Abschnitt, `==` für die Folie), und `slydekit`. Drei der
Beispieldecks sind Adaptionen von mosaic-Decks, damit dieser Vergleich auf dem
Bildschirm steht und nicht in der Prosa.

Was dieses Paket kann und keines davon: Ein benanntes Stück steht auf Folie n an
einer Stelle und auf Folie n+1 woanders. Es fliegt dorthin, im besten Fall
Zeichen für Zeichen, sodass sich eine Gleichung sichtbar selbst umschreibt.
Möglich ist das, weil hier je #emph[Zustand] ein SVG entsteht und nicht je
Folie.

#warning[
  Der Preis, damit er vor der ersten Zeile Code steht: Die Folien sind
  SVG-Umrisse. Nichts im Browser ist auswählbar oder durchsuchbar, und ein
  Bildschirmleser sieht überhaupt nichts. Das Kapitel "Weitergeben" sagt, was
  sich dagegen tun lässt.
]

Dieses Handbuch ist nach Vorhaben geordnet, nicht nach Funktionen:

+ *Die erste Präsentation* -- von der leeren Datei zur laufenden HTML
+ *Ein Deck von Anfang bis Ende* -- ein Vortrag, zu Ende gebaut
+ *Eine Folie Schritt für Schritt aufdecken* -- `pause`, `stagger`, `anim` und
  der Schrittzeiger
+ *Etwas vorführen statt behaupten* -- Applet, Video, Daumenkino, Modell
+ *GeoGebra* -- Konstruktionen, die den Schritten der Folie folgen
+ *Desmos* -- derselbe Weg, ein anderer Rechner
+ *Eine Rechnung entwickeln* -- Magic Move über mehrere Folien
+ *Den Vortrag halten* -- Tasten, Sprecheransicht, Zeichnen, die Klassenuhr
+ *Mit der Klasse arbeiten* -- Klasse wählen, schreiben, Tafel, Lücken, Werte, die
  Stunde als PDF
+ *Aus einer Quelle drei Ausgaben* -- Foliensatz, Handout, Notizen und
  Musterlösungen
+ *Das eigene Aussehen* -- Themes, Farben, Leinwand, Bausteine
+ *Weitergeben* -- was die Datei verrät und wo sie liegen kann
+ *Was es nicht kann* -- Barrierefreiheit, Reichweite, die harten Grenzen
+ *Wenn nichts passiert* -- die Stolpersteine, in der Reihenfolge, in der man
  über sie fällt
+ *API-Referenz* -- vollständige Funktionsdokumentation

Unterrichtest du, steht das meiste in einem Kapitel:
#zu("Mit der Klasse arbeiten"). Eine Tabelle an seinem Anfang führt von dem, was du
vorhast, zum Abschnitt dazu. Was dafür am Pult zu tun ist, zeigt
#zu("Die Sprecheransicht"), eigene Farben für den Stift #zu("Stiftfarben").

Welcher Baustein einen Namen braucht und was davon im PDF steht, sagt
#zu("Die Bausteine im Überblick").

#info[
  Die gesetzten Beispiele dieses Handbuchs sind Papier und zeigen deshalb den
  Endzustand -- alles auf einmal. Was im Browser nacheinander geschieht, steht
  im Text daneben.
]

= Die erste Präsentation

Ziel dieses Kapitels: eine vollständige, vorführbare Präsentation, ohne Umwege.

== Eine Datei genügt

Mehr braucht es nicht als Import, Show-Regel und Überschriften. Diese Datei ist
vollständig und lässt sich abtippen:

// Aus der Datei gelesen, nicht abgeschrieben: "lässt sich abtippen" hält nur,
// wenn hier dieselben Zeichen stehen, die auch übersetzt werden.
#show-code(raw(read("../examples/handbuch/erste-praesentation.typ").trim(),
               block: true, lang: "typ"))

Die Zeile `#set text(lang: "de")` sagt Typst und dem Paket die Sprache: Trennung,
Anführungszeichen und alle Wörter, die das Paket selbst schreibt, sind dann deutsch.

Daraus entstehen vier Folien: die Titelfolie aus `title`, eine Abschnittsfolie
aus `=`, und je eine gewöhnliche Folie aus den beiden `==`. Der Text bis zur
nächsten Überschrift ist der Rumpf einer Folie.

So sieht der Rumpf der Folie "Die Behauptung" aus, wenn alle Schritte
abgelaufen sind:

#show-example(
  rendered: {
    import "../src/lib.typ": *
    block(breakable: false, {
      stagger[
        - Ein rechtwinkliges Dreieck hat zwei Katheten und eine Hypotenuse.
        - Über jeder Seite steht ein Quadrat.
        - Die beiden kleinen sind zusammen so groß wie das große.
      ]
      v(1em)
      anim(callout[Genau das behauptet der Satz.], enter: "scale")
    })
  },
  source: ```typ
  #stagger[
    - Ein rechtwinkliges Dreieck hat zwei Katheten und eine Hypotenuse.
    - Über jeder Seite steht ein Quadrat.
    - Die beiden kleinen sind zusammen so groß wie das große.
  ]

  #v(1em)

  #anim(callout[Genau das behauptet der Satz.], enter: "scale")
  ```,
  width: 13cm,
)

Im Browser erscheinen die drei Punkte nacheinander, der Merksatz auf dem
vierten Tastendruck.

== Zweimal übersetzen

Dieselbe Datei ergibt zwei Ausgaben, ohne Nachbearbeitung dazwischen.

#show-code[```bash
typst compile vortrag.typ vortrag.html --format html --features html
typst compile vortrag.typ vortrag.pdf
```]

Die erste Zeile ergibt die animierte Präsentation als eine einzige Datei, die
ein Doppelklick öffnet -- ohne Server und ohne Netz. Die zweite ergibt den
Foliensatz zum Ausdrucken.

#info[
  Der HTML-Export ist in Typst 0.15 Vorschau und verlangt deshalb
  `--features html`. Die Warnung, die Typst dabei ausgibt, betrifft den Export
  im Allgemeinen, nicht dieses Paket.
]

#warning[
  Inhalt vor der ersten Überschrift gehört zu keiner Folie: Text bricht das
  Übersetzen ab, ein Bild verschwindet wortlos. Und ein `#set heading` nach der
  Show-Regel erreicht die Folientitel nicht mehr -- dafür gibt es `style`, siehe
  „Das eigene Aussehen".
]

== Während du schreibst

Die beiden Zeilen oben übersetzen einmal. Solange ein Deck noch entsteht,
nimmt `typst watch` das ab: Es übersetzt bei jedem Speichern neu, und beim
HTML-Export bringt es einen kleinen Server mit und hängt eine Zeile in die
ausgelieferte Seite, mit der der Browser sich selbst neu lädt.

#show-code[```bash
typst watch vortrag.typ vortrag.html --format html --features html --port 3000
```]

`http://127.0.0.1:3000` einmal öffnen und den Tab stehen lassen. Ein Deck aus
achtundzwanzig Folien -- vier Megabyte HTML -- ist rund siebzig Millisekunden
nach dem Speichern wieder da, und zwar *auf dem Schritt, auf dem es stand*:
Der Schritt steht in der Adresse, und das Deck liest ihn beim Laden.

#info[
  `--port` darf fehlen; Typst nimmt dann den ersten freien Port zwischen 3000
  und 3005 und schreibt ihn hin. Ihn zu nennen hält die Adresse jedes Mal
  gleich, und ein zweiter Lauf auf demselben Port sagt
  `port 3000 is already in use`, statt still woanders zu bedienen.
]

#warning[
  Die Seite, die der Server ausliefert, und die Datei neben der Quelle sind
  nicht dasselbe. Die Reload-Zeile sind siebenundneunzig Bytes, die nur der
  Server hinzufügt; die Datei bekommt sie nie, was du weitergibst, ist also
  unberührt. `--no-serve` und `--no-reload` schalten beides einzeln ab.
]

In VS Code ist das ein Tastendruck. Das Folgende in `.vscode/tasks.json`, und
das Kürzel für den Build-Task -- `Umschalt+Cmd+B` unter macOS, sonst
`Strg+Umschalt+B` -- startet den Lauf für die Datei, die gerade vorne liegt;
Fehler landen in der Problemliste mit einer Zeile zum Anklicken.

#show-code[```json
{
  "version": "2.0.0",
  "tasks": [{
    "label": "Deck live",
    "type": "shell",
    "command": "typst",
    "args": ["watch", "${file}",
             "${fileDirname}/${fileBasenameNoExtension}.html",
             "--format", "html", "--features", "html",
             "--root", "${workspaceFolder}", "--port", "3000"],
    "isBackground": true,
    "group": { "kind": "build", "isDefault": true },
    "problemMatcher": {
      "owner": "typst",
      "pattern": [
        { "regexp": "^(error|warning): (.*)$", "severity": 1, "message": 2 },
        { "regexp": "^\\s*┌─ (.+):(\\d+):(\\d+)\\s*$",
          "file": 1, "line": 2, "column": 3 }
      ],
      "background": {
        "activeOnStart": true,
        "beginsPattern": "compiling \\.\\.\\.",
        "endsPattern": "(compiled |is already in use)"
      }
    }
  }]
}
```]

== Mehr als zwei Ebenen

Die Vorgabe schneidet das Deck an der zweiten Ebene: `=` wird eine
Abschnittsfolie, `==` eine Folie. `slide-level` verschiebt diesen Schnitt.
Eine Überschrift *über* der Ebene wird zur Abschnittsfolie, eine Überschrift
auf ihr oder darunter wird zur Folie.

// check: dokument
#show-code[```typ
#show: presentation.with(title: [Analysis I], slide-level: 3)
= Teil I -- Grenzwerte
== Folgen
=== Was eine Folge ist
Eine Abbildung von den natürlichen in die reellen Zahlen.
=== Konvergenz
Für jedes Epsilon gibt es ein N.
== Reihen
=== Partialsummen
Die Summe der ersten n Glieder.
```]

Aus `= Teil I` und `== Folgen` werden Abschnittsfolien, aus jedem `===` eine
Folie. Die Trennfolien für *beide* Ebenen fallen von selbst an. `slide-level: 1`
macht jede Überschrift zu einer Folie; das Deck hat dann keine Struktur-Ebene
mehr.

Auch eine Überschrift als Funktionsaufruf zählt nach ihrer Ebene,
`#heading(level: 3)[…]` wie `===` und `#heading[…]` ohne Ebene wie `=`. Eine
Zwischenüberschrift, die im Rumpf bleibt und keine Folie beginnt, steht in
einem Block: `#block(heading(level: 3)[…])`.

Die mitgelieferten Themes zeichnen eine tiefere Ebene ruhiger: der Titel wird
kleiner, und bei den fünf allgemeinen steht darüber, worunter der Abschnitt
hängt. Ein eigenes
Theme liest dafür `s.depth` und `s.parents` und darf beide übergehen.

Was das Deck über seine Gliederung weiß, steht in `info()`: `section` ist die
Ebene direkt über der Folie, `levels` hat einen Eintrag je Struktur-Ebene, und
`outline` ist die ganze Gliederung.

=== Text, der zu keiner Folie gehört

Eine Abschnittsfolie ist ein ganzes Bild, das das Theme zeichnet; sie hat
keinen Rumpf. Text zwischen ihrer Überschrift und der nächsten bricht das
Übersetzen deshalb ab. Ein Satz zwischen `= Der Beweis` und `== Die Zerlegung`
meldet `content between the heading "Der Beweis" and the next one belongs to no
slide`:

// check: dokument bricht=belongs_to_no_slide
#show-code[```typ
#show: presentation.with()
= Der Beweis
Dieser Satz gehört zu keiner Folie und hält das Übersetzen an.
== Die Zerlegung
```]

Er gehört unter die Folienüberschrift:

// check: dokument
#show-code[```typ
#show: presentation.with()
= Der Beweis
== Die Zerlegung
Dieser Satz gehört zur Folie und wird gesetzt.
```]

Zweierlei schränkt die Prüfung ein: Text *vor* der ersten Überschrift wird nur
abgewiesen, wenn das Deck überhaupt eine Überschrift hat. Und geprüft wird nur
in der Überschriften-Schreibweise; wer Folien als Argumente übergibt, schreibt
jeden Rumpf ohnehin selbst hin.

== Wenn die Folien berechnet werden

Auch Überschriften, die erst beim Setzen entstehen, werden zu Folien. Eine
Schleife über eine Liste ergibt so eine Folie je Eintrag:

#show-code[```typ
#for stoff in ("Wasser", "Luft", "Erde") [
  == #stoff
  Etwas über #stoff.
]
```]

Wo die Folien vollständig aus Daten entstehen, lassen sie sich auch einzeln
übergeben. Dann ist jede Folie ein Funktionsaufruf, und eine Liste von Folien
lässt sich mit `..` weiterreichen wie jedes andere Array:

// check: dokument
#show-code[```typ
#presentation(
  title-slide(title: [Der Satz des Pythagoras], author: [A. Schulz]),
  section[Der Beweis],
  slide([Die Zerlegung], note: [Zuerst das Quadrat zeigen.])[
    Der Text der Folie.
  ],
)
```]

Beide Schreibweisen ergeben dieselbe Ausgabe; `presentation` erkennt an dem,
was es bekommt, welche gemeint ist. Die Form mit Überschriften ist der
Normalfall.

= Ein Deck von Anfang bis Ende

Die übrigen Kapitel zeigen je ein Mittel. Dieses zeigt einen ganzen Vortrag:
eine einzige Datei, von der leeren Zeile bis zum Handout, und jeder Schritt
fügt genau eine Sache hinzu.

Der Stoff ist eine Aufgabe aus der Mittelstufe: *Wie hoch ist der Turm?* Ein
Stab von 1,20 m wirft 0,90 m Schatten, der Turm wirft 21 m. Gesucht ist seine
Höhe.

== Die leere Datei

Zwei Zeilen sind ein Deck. Die erste holt das Paket, die zweite sagt, dass
dieses Dokument eine Präsentation ist.

// check: dokument
#show-code[```typ
#import "@preview/typstage:0.7.0": *
#show: presentation.with(title: [Wie hoch ist der Turm?])
```]

Übersetzt wird das zweimal, aus derselben Datei:

```bash
typst compile turm.typ turm.html --format html --features html
typst compile turm.typ turm.pdf
```

Die HTML öffnet man im Browser und blättert mit den Pfeiltasten. Bis hierhin
gibt es nur die Titelfolie -- `title:` genügt, damit sie entsteht.

== Die erste Folie

Eine Überschrift der zweiten Ebene ist eine Folie, der Text darunter ihr Rumpf.
Eine Überschrift der ersten Ebene ist eine Abschnittsfolie.

// check: folgen
#show-code[```typ
= Die Frage

== Ein Stab und ein Turm

Ein Stab von 1,20 m wirft einen Schatten von 0,90 m.
Der Turm wirft 21 m. Wie hoch ist er?
```]

Mehr Struktur braucht es nicht.

== Was nacheinander erscheinen soll

Drei Beobachtungen, eine nach der anderen. `stagger` zerlegt eine Aufzählung an
ihren Punkten und gibt jedem einen eigenen Schritt.

// check: folgen
#show-code[```typ
== Was wir sehen

#stagger[
  - Die Sonne steht für beide gleich hoch.
  - Also ist der Winkel derselbe.
  - Also sind die Dreiecke ähnlich.
]
```]

Jetzt hat die Folie drei Schritte: der erste Punkt steht mit dem Rumpf da, die
beiden anderen kommen je einen Schritt später.

== Ein Kasten, der hängen bleibt

Der Satz, auf den es ankommt, gehört nicht in die Aufzählung. `callout` setzt
ihn mit einem Balken an der linken Seite ab.

// check: folgen
#show-code[```typ
== Was wir sehen

#stagger[
  - Die Sonne steht für beide gleich hoch.
  - Also ist der Winkel derselbe.
  - Also sind die Dreiecke ähnlich.
]

#callout[
  In ähnlichen Dreiecken stehen entsprechende Seiten im selben Verhältnis.
]
```]

Die Überschrift des Kastens folgt der Sprache des Dokuments -- auf Deutsch
"Merke". `title:` ändert sie, `title: none` lässt sie weg.

== Die Formel, die sich selbst umschreibt

Dieselbe Formel steht auf zwei Folien an zwei Stellen und fliegt dazwischen,
Zeichen für Zeichen. Dafür ist nur eines zu tun: beide Folien nennen sie beim
selben Namen, und der Name ist ein Label.

// check: folgen
#show-code[```typ
== Das Verhältnis

#align(center, morph(<turm>, $ h / 21 = 1.2 / 0.9 $))

== Nach h aufgelöst

#align(center, morph(<turm>, $ h = 21 dot 1.2 / 0.9 $))
```]

Im Browser wandern `h`, der Bruchstrich und die Zahlen an ihre neue Stelle,
statt zu verschwinden und wiederzukommen. Auf dem Papier wird aus der Kette die
Rechnung.

== Eine Notiz, die nur du siehst

`speaker-note` gehört zur Folie und erscheint nirgends auf der Leinwand.

// check: folgen
#show-code[```typ
== Das Ergebnis

#statement[$ h = 28 "m" $]

#speaker-note[
  Erst rechnen lassen, dann zeigen. Wer 28 sagt, hat gerundet -- 28,0 ist
  genauer, als die Messung hergibt.
]
```]

Zu sehen ist sie in der Sprecheransicht und im Handout neben ihrer Folie. Sie
kann auch einem Schritt folgen, eine Tabelle oder eine Zeichnung tragen, und
daneben gibt es Musterlösungen, die nur du siehst; siehe „Notizen“ und
„Musterlösungen“.

== Eine Anmerkung, die der Saal liest

`#footnote` geht, und es sieht anders aus als im Buch: Die Anmerkung steht am
Fuß *ihrer Folie*, unter einem kurzen Strich, und gezählt wird je Folie neu.
Eine Fußnote auf Folie sieben trägt dort die Eins.

// check: folgen
#show-code[```typ
== Die Messung

Der Stab ist 1,20 m hoch#footnote[Am Fuß gemessen, nicht an der Spitze.] und
wirft 0,90 m Schatten.
```]

Sie erreicht alle drei Ausgaben: den Browser, die PDF und das Handout neben
seiner Folie. Steht die Fußnote *in* einer Aufdeckkette, erscheint ihre
Anmerkung mit ihrer Marke: im Browser wird sie auf demselben Schritt
eingeblendet, der Folienfuß verrät also nichts, was der Vortrag noch nicht
gezeigt hat. Und sie geht mit ihr, auch aus einer Kette in einer Kette: ein
`stagger` in einer Fassung einer `alternatives` nimmt seine Anmerkungen mit,
wenn die Fassung geht. Ihr Platz steht dabei von Anfang an; es springt nichts,
wenn sie kommt.

#info[
  Auf einer Seite je Folie und im Handout stehen die Anmerkungen der Folie --
  außer denen, deren Marke in einer Fassung, einer Stufe oder einem Halt steht,
  den das Papier dort nicht zeigt. Von einer `alternatives` steht nur die letzte
  Fassung da, also auch nur ihre Anmerkung; der Platz der anderen bleibt frei,
  und die Nummern sind die des Browsers. `pages: "step"` setzt dieselbe Folie
  einmal je Schritt, und dort zeigt das
  Papier, was der Browser einblendet: Eine Anmerkung steht auf den Seiten, auf
  denen ihre Marke aufgedeckt ist, mit derselben Nummer wie im Browser, und ihr
  Platz bleibt auf den anderen frei.
]

#warning[
  Eine Fußnote trägt Text. Blockinhalt mit eigener Ausrichtung in einer
  Anmerkung -- eine abgesetzte Formel, eine `figure`, ein `#align(center)` --
  kommt in beide Ausgaben, aber nicht an dieselbe Stelle: der Browser
  zentriert ihn, das Papier beginnt ihn am Anfang der Zeile.
]

#info[
  Typsts eigener Fußnotenapparat ist für ein Deck abgeschaltet, weil er hier
  nicht arbeiten kann: Er setzt seine Einträge an den Fuß des *Textbereichs*,
  und eine Folie ist ein Block in genau Seitenhöhe, der dort nichts übrig
  lässt. Sich selbst überlassen kostete er ein Deck aus drei Folien eine
  vierte Seite, auf der die Anmerkung allein stand -- vor der Folie, die sie
  nennt;
  im Browser erschien sie auf gar keiner Folie. Geschrieben wird unverändert
  `#footnote[…]`, nur gesetzt wird sie vom Deck.
]

#warning[
  Nicht in einer Überschrift. Ein Titel wird wiederholt -- als laufender Kopf
  über den Folien seines Abschnitts, im Verzeichnis, in der Sprecheransicht --
  und jede Wiederholung setzt die Fußnote neu: Die Folien danach trugen die
  Anmerkung ihres Abschnittstitels statt der eigenen, und ihre eigene Zählung
  rutschte von 1 auf 2. Eine Fußnote im Titel hält das Übersetzen an und sagt
  es.
]

== Eine PDF, die sich aufdeckt

`pages: "step"` setzt eine Seite je Schritt statt eine je Folie. Was noch nicht
da ist, ist noch nicht da, und was abgetreten ist, ist fort -- das Papier
blättert um wie der Vortrag.

// check: dokument
#show-code[```typ
#import "@preview/typstage:0.7.0": *
#show: presentation.with(
  title: [Wie hoch ist der Turm?],
  pages: "step",
)

== Zwei Wege
#stagger([Der Schatten], [Der Winkel])
```]

Alles, was aufdeckt, macht mit: `#pause`, `anim`, `stagger`, `tiles`,
`alternatives`, `build`, `cue` und `scene` -- eine Szene bekommt eine Seite je
Halt, nicht je Zwischenbild. Ein Stück, das noch nicht an der Reihe ist, behält
seinen Platz; von Seite zu Seite verrutscht also nichts.

Zweierlei ist zu wissen. Eine `cue`-Gruppe wird an der Tastatur gerufen, auf
Papier kann sie deshalb nur der geschriebenen Reihenfolge folgen. Und eine
Kamerafahrt bekommt keine eigene Seite: auf Papier gibt es keine Kamera, ihre
Seite stünde also zweimal gleich da.

Und zweierlei betrifft das Typst-Dokument darunter. Eine Abbildung, eine
Gleichung und eine Überschrift tragen ihr Label nur auf der ersten Seite einer
Folie, die Seiten danach setzen sie ohne. So findet `@abb` sein Ziel genau
einmal, führt dorthin, wo die Folie aufschlägt, und nennt dieselbe Nummer wie
jede ihrer Seiten, und `query(<abb>)` findet eines je Folie. Eine `show`-Regel
auf ein solches Label erreicht die späteren Seiten deshalb nicht; eine auf die
Art, etwa `show figure`, erreicht alle. In einer `card`, einem `callout`,
`statement`, `fit`, `side-by-side(equal: true)` oder `build`, in einem
Listenpunkt -- auch als Punkt einer `cue`-Gruppe -- und in einer `scene-layer`,
`cue-layer` oder `stagger-layer` bleibt das Label auf jeder Seite stehen, und
ein Verweis darauf hält das Übersetzen an: Eine Abbildung, auf die verwiesen
wird, steht dann neben der Karte oder der Liste statt darin.

Ein eigener `state` dagegen läuft über die Seiten einer Folie weiter. Jede Seite
führt sein `update` noch einmal aus: `Aufgabe #context aufgabe.get()` hinter
`aufgabe.update(n => n + 1)` zählt auf den zwei Seiten einer Folie mit `#pause`
1 und 2 statt zweimal 1, und die Folie danach sagt 3. Zurückstellen kann das
Paket ihn nicht, denn Typst verrät weder, womit ein Zustand beginnt, noch, was
ein `update` mit ihm tut. Zum Nummerieren taugt ein `counter`, den stellen die
Seiten zurück; und ein `update` mit einem Wert statt einer Funktion gibt auf
jeder Seite dasselbe.

Rechne mit zwei bis drei Seiten je Folie -- so kommen die Beispieldecks heraus.


== Das Handout

Ein Argument macht aus dem Foliensatz ein Blatt zum Mitschreiben: drei Folien
je Seite, die Notiz daneben, und wo keine steht, Linien.

// check: dokument
#show-code[```typ
#import "@preview/typstage:0.7.0": *
#show: presentation.with(
  title: [Wie hoch ist der Turm?],
  handout: 3,
)
```]

Die Folien werden dabei nicht neu gesetzt, sondern verkleinert; das Handout
kann also nicht von der Leinwand abweichen.

== Der ganze Quelltext

Fünfundvierzig Zeilen, und nichts darin, das nicht oben erklärt wurde.

// check: dokument
#show-code[```typ
#import "@preview/typstage:0.7.0": *

#show: presentation.with(
  title: [Wie hoch ist der Turm?],
  author: [Klasse 9b],
  theme: themes.lesson,
)

= Die Frage

== Ein Stab und ein Turm

Ein Stab von 1,20 m wirft einen Schatten von 0,90 m.
Der Turm wirft 21 m. Wie hoch ist er?

== Was wir sehen

#stagger[
  - Die Sonne steht für beide gleich hoch.
  - Also ist der Winkel derselbe.
  - Also sind die Dreiecke ähnlich.
]

#callout[
  In ähnlichen Dreiecken stehen entsprechende Seiten im selben Verhältnis.
]

= Die Rechnung

== Das Verhältnis

#align(center, morph(<turm>, $ h / 21 = 1.2 / 0.9 $))

== Nach h aufgelöst

#align(center, morph(<turm>, $ h = 21 dot 1.2 / 0.9 $))

== Das Ergebnis

#statement[$ h = 28 "m" $]

#speaker-note[
  Erst rechnen lassen, dann zeigen. Wer 28 sagt, hat gerundet -- 28,0 ist
  genauer, als die Messung hergibt.
]
```]

#tip[
  Als Nächstes lohnen sich `side-by-side` -- Zeichnung links, Text rechts, der
  häufigste Folienbau überhaupt -- und `theme:`, das das Aussehen ändert, ohne
  dass eine Zeile des Inhalts sich rührt.
]

= Eine Folie Schritt für Schritt aufdecken

Eine Folie, die sich vor der Klasse entfaltet, statt fertig dazustehen: Sie ist
dann kein Bild, sondern ein Ablauf aus *Schritten*. Ein Tastendruck zeigt den
nächsten Stichpunkt, der übernächste die Formel darunter; erst wenn nichts mehr
aussteht, blättert der Druck weiter.

== Welches Mittel wofür

Sechs Bausteine decken fast alles ab; sie lassen sich auf einer Folie mischen.

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Mittel*], [*Wofür*]),
  [`#pause`],
  [Die Folie entfaltet sich von oben nach unten. Der häufigste Fall.],
  [`stagger[…]`],
  [Eine Liste Punkt für Punkt -- Aufzählungszeichen und Text gemeinsam. Auch
   für mehrere Blöcke nacheinander.],
  [`anim(…)`],
  [Ein bestimmtes Stück auf einem bestimmten Schritt, mit eigener Bewegung --
   überall dort, wo `#pause` nicht hinreicht: in Rasterzellen, Tabellen,
   Kästen.],
  [`alternatives(…)`],
  [Mehrere Fassungen derselben Sache an derselben Stelle, jede die vorige
   ersetzend.],
  [`build(…)`],
  [Eine Zeichnung oder ein Diagramm, das in Stufen entsteht -- eine CeTZ-Linie,
   eine lilaq-Datenreihe, eine Beschriftung nach der anderen.],
  [`scene(…)`],
  [Eine Zeichnung, die von einem Wert abhängt, und die Werte, an denen der
   Vortrag hält. Für alles, was sich *bewegt*, statt dazuzukommen.],
)

Dazu kommt `tiles` für ein Kachelraster, das sich von selbst staffelt (Kapitel
"Das eigene Aussehen"), und `morph` für Objekte, die zwischen zwei Folien
fliegen (Kapitel "Eine Rechnung entwickeln").

== Der Schrittzeiger

Jede Folie führt einen Schrittzeiger mit. `at` ist vorgabemäßig `auto`: der
nächste freie Schritt. Aufeinanderfolgende Einblendungen nummerieren sich damit
von selbst; meist steht in einer Folie überhaupt keine Zahl.

#show-example(
  rendered: {
    import "../src/lib.typ": *
    anim[Der Zeiger fängt bei zwei an.]
    v(0.5em)
    stagger[
      - Die Liste zählt weiter,
      - wo die Folie stand,
      - Punkt für Punkt.
    ]
  },
  source: ```typ
  #anim[Der Zeiger fängt bei zwei an.]   // Schritt 2
  #stagger[
    - Die Liste zählt weiter,            // Schritt 3
    - wo die Folie stand,                // Schritt 4
    - Punkt für Punkt.                   // Schritt 5
  ]
  ```,
  width: 12cm,
)

Automatische Einblendungen beginnen frühestens auf Schritt 2. Das gilt auch
für die ersten Stücke von `stagger`, `cue`, `alternatives`, `tiles`, `build` und
`scene`: Schritt 1 bleibt dem statischen Inhalt vorbehalten. Wer ein Element
schon beim Folienwechsel sehen möchte, setzt ausdrücklich `at: 1` oder `start: 1`.

Der Zeiger beginnt auf jeder Folie neu; Schrittnummern sind folienlokal. Eine
ausgeschriebene Zahl setzt ihn neu, und von dort zählt er weiter:

#show-code[```typ
#anim[zuerst]           // 2
#anim(at: 4)[spät]      // 4
#anim[danach]           // 5
```]

Die Schreibweisen von `at`:

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Geschrieben*], [*Bedeutung*]),
  [`auto`], [der nächste freie Schritt (Vorgabe)],
  [`3`], [ab Schritt drei -- dasselbe wie `"3-"`],
  [`(2, 5)`], [auf Schritt zwei und auf Schritt fünf],
  [`"2-"`], [ab Schritt zwei],
  [`"1-2"`], [auf Schritt eins und zwei, danach nicht mehr],
  [`"2,4"`], [auf Schritt zwei und auf Schritt vier],
  [`"-2"`], [von Anfang an bis Schritt zwei],
  [`"3"`], [genau auf Schritt drei],
)

Eine bloße Zahl ist ein offenes Ende: Was einmal da ist, bleibt bis zum Ende
der Folie. Das ist der Regelfall. Eine geschlossene Angabe wie `"1-2"` oder
`"3"` lässt das Element wieder verschwinden -- dann greift `exit`. Ein Bereich
steht vom ersten Schritt zum letzten da: ein umgedrehter wie `"4-2"` hält das
Übersetzen an, statt im Browser nie und auf Papier trotzdem zu erscheinen.

== Eine Folie ohne eine einzige Zahl

Für eine Folie, die sich nur entfaltet, muss nichts umhüllt werden. `#pause`
schiebt alles Folgende einen Schritt weiter:

#show-code[```typ
== Wie eine Ableitung entsteht

Zwei Punkte auf dem Graphen, dazwischen eine Sekante.

#pause

Rückt der zweite Punkt an den ersten heran, wird aus der Sekante
eine Tangente.

#pause

Ihre Steigung ist die Ableitung an dieser Stelle.
```]

Die Läufe zwischen den Pausen werden durchnummeriert: Der erste steht von
Beginn an, der zweite kommt auf Schritt zwei, der dritte auf Schritt drei.
Danach zählt der Zeiger weiter -- ein `stagger` unter zwei Pausen beginnt bei
vier.

#warning[
  `#pause` wird nur auf der obersten Ebene des Folienrumpfs gelesen, `#set`-
  und `#show`-Regeln eingeschlossen. In einer Rasterzelle, einer Tabelle oder
  einer Abbildung wird sie *nicht* gesehen. Dort ist `anim` das Mittel der
  Wahl.
]

#show-code[```typ
#set text(size: 20pt)
Erster Lauf.
#pause                       // gesehen
Zweiter Lauf.

#grid(columns: (1fr, 1fr),
  [links #pause danach],     // ungesehen
  [rechts],
)
```]

== Eine Liste Punkt für Punkt

`stagger` staffelt die Punkte einer Liste über die Schritte. `start` ist `auto`
und schließt an den Zeiger an.

#show-example(
  rendered: {
    import "../src/lib.typ": *
    stagger[
      - Aufzählungszeichen und Text gehören zusammen
      - und erscheinen deshalb gemeinsam
      - Punkt für Punkt, einer je Schritt
    ]
  },
  source: ```typ
  #stagger[
    - Aufzählungszeichen und Text gehören zusammen
    - und erscheinen deshalb gemeinsam
    - Punkt für Punkt, einer je Schritt
  ]
  ```,
  width: 12cm,
)

Nummerierte Listen funktionieren genauso. Ohne Liste im Rumpf wird dieser als
ein Stück eingeblendet; mehrere Argumente staffeln beliebige Blöcke:

#show-example(
  rendered: {
    import "../src/lib.typ": *
    stagger(
      card(title: [Behauptung])[Die Innenwinkelsumme beträgt $180°$.],
      card(title: [Begründung])[Parallele durch einen Eckpunkt, Wechselwinkel.],
      card(title: [Beispiel])[$70° + 60° + 50° = 180°$],
    )
  },
  source: ```typ
  #stagger(
    card(title: [Behauptung])[Die Innenwinkelsumme beträgt $180°$.],
    card(title: [Begründung])[Parallele durch einen Eckpunkt, Wechselwinkel.],
    card(title: [Beispiel])[$70° + 60° + 50° = 180°$],
  )
  ```,
  width: 12cm,
)

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Argument*], [*Wirkung*]),
  [`start`], [erster Schritt; `auto` schließt an den Zeiger an],
  [`stride`], [Abstand der Schritte; `2` lässt je einen Schritt aus, `0` setzt
               alle Punkte auf denselben],
  [`stagger`], [zusätzliche Verzögerung je Position, in Millisekunden
                (Vorgabe 60)],
  [`enter`], [Bewegung der Punkte, wie bei `anim`],
  [`spacing`], [Abstand zwischen den Zeilen (Vorgabe 0.65 em)],
  [`dim`], [`true` lässt jeden Punkt gedämpft stehenbleiben, sobald der
            nächste kommt (Vorgabe `false`)],
  [`duration`], [Dauer je Eintritt in Millisekunden],
  [`easing`], [Kurve je Eintritt],
  [`morph`], [statt einzublenden, wächst jede Zeile aus der vorherigen heraus
    -- der Weg für eine Umformungskette. `enter`, `easing` und `dim` weist er
    dann zurück],
  [`name`], [Name der Gruppe, nötig nur für `stagger-layer`],
)

`dim: true` macht aus der Staffelung einen Gang: Der Punkt, über den gerade
gesprochen wird, steht da, die vorherigen bleiben lesbar, aber gedämpft.

#show-code[```typ
#stagger(dim: true)[
  - Was der Raum schon weiß
  - Was er gleich lernt
  - Was er danach kann
]
```]

Jeder Punkt hält dabei nur seinen eigenen Schritt und ruht danach gedimmt
(siehe "Der gedimmte Ruhezustand"). Auch der letzte Punkt dimmt, sobald die
Folie nach ihm noch einen Schritt hat.

`stride: 0` legt alle Punkte auf einen Schritt; zusammen mit `stagger` kommen
sie dann kurz nacheinander -- eine Welle statt einer Folge.

#show-code[```typ
#stagger(stride: 0, stagger: 60)[
  - alle drei auf Schritt zwei
  - der zweite 60 ms später
  - der dritte 120 ms später
]
```]

=== Was neben einem Stück steht

`stagger-layer` hängt etwas an den Schritt eines bestimmten Stückes -- etwa die
Umformung am Rand einer Rechnung, die zu der Zeile gehört, aus der die nächste
hervorgeht. Dafür braucht die Staffelung einen Namen: `name:` sagt ihn, ein
`morph:`-Name tut es auch.

// check: folie
#show-code[```typ
#stagger(morph: "umformung",
  $ x^2 + 6x + 2 = 0 $,
  $ x^2 + 6x = -2 $,
  $ (x + 3)^2 = 7 $,
)

#stagger-layer("umformung", 2)[$| -2$]
```]

Die Schicht bleibt von ihrem Stück an stehen. Sie trägt keinen Morph-Namen,
fliegt also nicht mit, sondern erscheint nur daneben.

Die Staffelung muss im Quelltext *vor* ihren Schichten stehen; eine Schicht
liest nach, welchen Schritt ihr Stück bekommen hat. Und auf derselben Folie: wie
bei `cue` gehört ein Name zu einer Folie, und eine Schicht, die eine Staffelung
der Folie davor nennt, bricht die Übersetzung ab.

#warning[
  `spacing:` gilt nur für den Listenzweig. Stehen die Stücke einzeln da, zählt
  der gewöhnliche Blockabstand.
]

== Aufdecken in der Reihenfolge, in der es genannt wird

Manche Stichpunkte haben keine Ordnung: Was ein Graph zeigt, was an einem
Versuch auffällt, welche Rechenwege es gibt. Die Klasse nennt das in beliebiger
Folge. Bei `cue` decken deshalb die Ziffern `1` bis `9` auf, was gerade genannt
wurde.

// check: folie
#show-code[```typ
#cue("ablesen", start: 2)[
  - positive und negative Werte
  - tiefster und höchster Wert
  - Abnahme und Zunahme
]
```]

Die Gruppe braucht einen Namen, damit `cue-layer` sie findet. Sie verbraucht so
viele Schritte, wie sie Punkte hat; die Reihenfolge ändert daran nichts. Beim
Setzen behält die Liste ihre Leserichtung -- ein noch ungenannter Punkt hält
seinen Platz frei, damit nichts springt.

Ein Name gehört zu *einer* Folie. Derselbe Name auf der nächsten Folie ist eine
neue Gruppe, die wieder bei der `1` beginnt -- man kann also auf jeder
Übungsfolie `cue("markieren", …)` schreiben, ohne die Namen durchzunummerieren.
Mehrere `cue`-Aufrufe auf derselben Folie unter demselben Namen bilden dagegen
zusammen eine Gruppe und zählen weiter.

=== Was mit dem Punkt zugleich erscheint

`cue-layer` hängt etwas an denselben Schritt -- eine Zeichenschicht, ein Bild,
einen Satz daneben:

// check: folie
#show-code[```typ
#cue("ablesen", start: 2)[
  - positive und negative Werte
  - tiefster und höchster Wert
  - Abnahme und Zunahme
]
#cue-layer("ablesen", 1, [dazu das Passende])
```]

Punkt und Schicht teilen sich einen Schritt; wer den Schritt verschiebt, bewegt
beide. An einen Punkt darf beliebig viel hängen.

Die Gruppe muss im Quelltext *vor* ihren Schichten stehen; sonst meldet das
Paket einen Fehler.

#tip[
  Für eine CeTZ-Zeichnung, die mit den Punkten wächst, ist jede Schicht eine
  eigene, vollständige Zeichnung: Alles andere bleibt über
  `cetz.draw.hide(rest, bounds: true)` unsichtbar, zählt aber für den
  Ausschnitt. So liegen alle Schichten deckungsgleich übereinander und der
  Graph steht still.

  Eine Schicht trägt dabei *nur ihren eigenen Beitrag*, kein Gitter und keine
  Grundkurve -- sonst übermalt die zuletzt gesetzte Schicht die erste. Soll die
  Zeichnung in der geschriebenen Reihenfolge wachsen, nimmt man `build`.
]

#info[
  Der Pfeil nach rechts deckt den nächsten *noch ungenannten* Punkt auf, in der
  geschriebenen Reihenfolge; wer eine Ziffer drückt, bekommt diesen Punkt.
  Beides mischt sich frei. Solange auf der Folie noch gewöhnliche Schritte vor
  der Gruppe stehen, blättert der Pfeil sie ab; er greift erst in die Gruppe,
  wenn deren nächster Punkt der nächste Halt ist. Und erst wenn die Gruppe voll
  ist, führt der Pfeil weiter. Ein Schritt zurück gibt den zuletzt genannten Punkt wieder frei.

  In der Sprecheransicht steht jeder noch offene Punkt blass da, mit seiner
  Ziffer auf dem Aufzählungspunkt; im Saal ist er unsichtbar.
]

== Ein einzelnes Stück auf einem eigenen Schritt

`anim` blendet beliebigen Inhalt auf bestimmten Schritten ein -- dort, wo
`#pause` nicht hinsieht (Rasterzellen, Tabellen, Kästen), und überall dort, wo
ein Stück eine eigene Bewegung bekommen soll.

#show-example(
  rendered: {
    import "../src/lib.typ": *
    grid(
      columns: (1fr, 1fr, 1fr),
      gutter: 10pt,
      anim(card[*von links* \ `enter: "fade-right"`], enter: "fade-right"),
      anim(card[*von unten* \ `enter: "rise"`], enter: "rise"),
      anim(card[*unscharf* \ `enter: "blur"`], enter: "blur"),
    )
  },
  source: ```typ
  #grid(
    columns: (1fr, 1fr, 1fr),
    gutter: 10pt,
    anim(card[*von links* \ `enter: "fade-right"`], enter: "fade-right"),
    anim(card[*von unten* \ `enter: "rise"`], enter: "rise"),
    anim(card[*unscharf* \ `enter: "blur"`], enter: "blur"),
  )
  ```,
  width: 14cm,
)

Im Browser kommen die drei Karten nacheinander auf den Schritten eins bis drei,
jede mit ihrer eigenen Bewegung. Auf Papier stehen sie nebeneinander; der Platz
ist in beiden Zielen derselbe.

=== Auftritt und Abgang

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Wert*], [*Bewegung*]),
  [`"fade"`], [nur Deckkraft; Vorgabe für `exit`],
  [`"fade-up"`], [aufblendend nach oben; Vorgabe für `enter`],
  [`"fade-down"`], [aufblendend nach unten],
  [`"fade-left"`], [aufblendend nach links, kommt also von rechts],
  [`"fade-right"`], [aufblendend nach rechts, kommt also von links],
  [`"scale"`], [wächst heran],
  [`"scale-down"`], [schrumpft zusammen],
  [`"blur"`], [schärft sich ein],
  [`"rise"`], [steigt von unten auf und wächst dabei ein wenig],
  [`"draw"`], [zeichnet sich selbst -- siehe "Ein Pfad, der sich selbst
               zeichnet"],
  [`"none"`], [ohne Bewegung -- der Inhalt ist schlicht da],
  [`"hold"`], [kein Abgang, sondern ein Warten: das Stück bleibt stehen, bis
               das nächste da ist. Als `enter` dasselbe wie `"none"`],
)

Die Himmelsrichtung im Namen ist die Bewegungsrichtung, nicht die Herkunft:
`"fade-right"` läuft nach rechts und kommt daher von links.

*Ein Name, den es nicht gibt, ist ein Fehler beim Übersetzen.*

// check: folie bricht=the_package_does_not_know_that_effect
#show-code[```typ
#anim(enter: "fade-upp")[Vertippt.]   // Fehler beim Übersetzen
```]

`enter` wirkt in beide Richtungen: Beim Zurückblättern läuft derselbe Effekt
rückwärts. `exit` betrifft nur den echten Abgang -- wenn ein Element beim
Vorwärtsblättern aus seinem Bereich fällt.

#show-code[```typ
#anim(at: "1-2", exit: "fade-down")[Nur für zwei Schritte da.]
#anim(duration: 900, delay: 200)[Langsam und ein wenig später.]
```]

`duration` ist `auto` und übernimmt die Vorgabe der Präsentation (520). `delay`
ist 0. Beide sind Millisekunden und gelten für den Auftritt; beim
Zurückblättern entfällt die Verzögerung.

=== Die Kurve

Alles bewegt sich vorgabemäßig auf derselben Kurve: langsam los, zügig durch,
weich aus. `easing` ändert sie für ein einzelnes Element -- ein Ergebnis darf
über sein Ziel hinausschießen, ein Stapel Stichpunkte gleichmäßig ankommen.

// check: folie pre=zeichnung
#show-code[```typ
#anim(ergebnis, enter: "rise", easing: "out-back")
#stagger(stride: 0, stagger: 60, easing: "out-quad")[
  - erst dies
  - dann das
]
```]

`easing` steht bei `anim`, `stagger`, `alternatives`, `build` und `camera`. Es gilt für
Auftritt, Abgang und Dimmen des Elements -- nicht für den Folienwechsel und
nicht für den Flug eines Magic Move.

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Name*], [*Kurve*]),
  [`"standard"`], [die Kurve dieses Pakets, ausgeschrieben -- dasselbe wie
                   keine Angabe],
  [`"linear"`], [gleichmäßig, ohne Anlauf und ohne Ausklang],
  [`"ease"`, `"ease-in"`, `"ease-out"`, `"ease-in-out"`],
  [die vier, die die Web Animations API von sich aus kennt],
  [`"in-quad"`, `"out-quad"`, `"in-out-quad"`], [sachte],
  [`"in-cubic"`, `"out-cubic"`, `"in-out-cubic"`], [deutlicher],
  [`"in-expo"`, `"out-expo"`, `"in-out-expo"`], [scharf -- fast alles geschieht
   an einem Ende],
  [`"in-back"`, `"out-back"`, `"in-out-back"`], [holt aus und schwingt über],
)

`in` heißt langsam los, `out` heißt weich aus. Für einen Auftritt ist fast
immer `out` das Richtige: Das Auge sieht dem Ende zu und nicht dem Anfang.

*Ein Name, den es nicht gibt, ist ein Fehler beim Übersetzen.* Die Meldung
zählt auf, was zur Wahl steht.

// check: folie pre=zeichnung bricht=the_package_does_not_know_that_curve
#show-code[```typ
#anim(ergebnis, easing: "out-bounce")   // Fehler beim Übersetzen
```]

*Die drei `back`-Kurven gehen über ihr Ziel hinaus.* Auf einem Weg ist das der
Rückschwung; auf der Deckkraft schneidet der Browser ab, was über 1 hinausgeht.
`easing: "out-back"` auf einem schlichten `"fade"` ist deshalb nur ein
schnelleres `"fade"` -- es lohnt sich mit Effekten, die wandern: `"rise"`,
`"scale"`, `"fade-up"`.

Federn und Sprünge -- `elastic`, `bounce` -- gibt es nicht.

=== Der gedimmte Ruhezustand

Ein Element, dessen Bereich endet, blendet danach mit `exit` aus und behält den
Platz. `after: "dimmed"` gibt den zweiten Ruhezustand: Der Punkt bleibt stehen
und wird gedämpft gezeichnet -- lesbar, aber nicht mehr das, worüber gerade
gesprochen wird.

#show-code[```typ
#anim(at: "2-3", after: "dimmed")[Eine Randbemerkung.]
#anim(at: 4)[Und weiter im Text.]
```]

Das Element sinkt auf 65 Prozent Deckkraft und kommt beim Zurückblättern wieder
herauf; bewegt oder umgefärbt wird nichts. `after` hat zwei Werte: `"hidden"`
(die Vorgabe) und `"dimmed"`.

Zwei Bedingungen prüft das Paket beim Übersetzen. Erstens braucht `after` einen
Bereich, der endet: `at: auto` und `at: 3` laufen bis zum Folienende, `at: "3"`
und `at: "2-3"` enden. Zweitens braucht die Folie nach dem Bereich noch einen
Schritt -- sonst gäbe es keinen, auf dem das Element gedämpft zu sehen wäre.
Deshalb steht oben die zweite Zeile.

*Auf dem Papier ändert `after` nichts*, ebenso wenig wie `"hidden"`: Eine Seite
zeigt alle Schritte auf einmal. Die 65 Prozent sind der kleinste Wert, bei dem
gedimmter Fließtext den Kontrast 4,5 zu 1 des Kontrastvertrags noch erreicht.

#warning[
  Die Zusage gilt für Text in `ink` über `paper` oder `surface` -- also für
  Stichpunkte. Was schon leise ist (`muted`, Akzentfarbe), wird durch Dimmen zu
  leise, und über einer eigenen `card(fill: ...)` oder über einem Bild kann der
  Kontrast deutlich darunter fallen.
]

Ein verfolgtes Element *innerhalb* eines gedimmten übernimmt das Dimmen nur,
wenn es genau denselben Bereich hat; ein `anim` mit eigenem Bereich bleibt voll
stehen. Früher als sein Wirt erscheint ein inneres Element aber nie.

#warning[
  `morph`, `video`, `embed` und `flipbook` haben `at: "1-"` als Vorgabe, einen
  offenen Bereich, und der passt zu keinem geschlossenen. In einem gedimmten
  Element bleiben sie voll stehen -- eine Formel in einer gedimmten Zeile steht
  dann schwarz in einem grauen Satz. Wer das nicht will, gibt dem inneren
  Element von Hand denselben Bereich oder dimmt die Zeile nicht.
]

== Mehrere Fassungen an derselben Stelle

`alternatives` stellt mehrere Fassungen derselben Sache an denselben Ort, jede
die vorige ersetzend -- für Zwischenstände, die sich austauschen statt zu
bewegen.

#show-example(
  rendered: {
    import "../src/lib.typ": *
    align(center, alternatives(
      $ (a + b)^2 $,
      $ (a + b)(a + b) $,
      $ a^2 + 2 a b + b^2 $,
    ))
  },
  source: ```typ
  #align(center, alternatives(
    $ (a + b)^2 $,
    $ (a + b)(a + b) $,
    $ a^2 + 2 a b + b^2 $,
  ))
  ```,
  width: 12cm,
)

Sie stehen in einem Kasten, der so groß ist wie die größte von ihnen, damit
ringsherum nichts springt. Jede Fassung nimmt einen Schritt; die letzte bleibt
bis zum Folienende. Deckt eine Fassung selbst etwas auf, bleibt sie, bis das
getan ist, und die nächste kommt danach. Dieses Warten braucht `start: auto`:
mit ausgeschriebenem `start` hält jede Fassung außer der letzten genau ihren
Schritt, und eine Kette darin kommt erst, wenn ihre Fassung gegangen ist, und
steht nie da. Auf Papier steht nur die letzte, im selben Kasten.

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Argument*], [*Wirkung*]),
  [`start`], [erster Schritt; `auto` schließt an den Zeiger an],
  [`align`], [Ausrichtung im gemeinsamen Kasten (Vorgabe `top + left`)],
  [`enter`], [Bewegung beim Wechsel (Vorgabe `"fade"`)],
  [`duration`], [Dauer des Wechsels in Millisekunden],
  [`easing`], [Kurve des Wechsels],
  [`inline`], [hält die Fassungen in der laufenden Zeile],
  [`morph`], [die Fassungen fliegen ineinander, statt sich abzulösen. Sie
    stehen an derselben Stelle, der Flug hat also keine Strecke -- zu sehen
    ist, wie die Zeichen sich an Ort und Stelle umordnen. Das ist der Weg für
    eine Formel, die umgeschrieben wird. Das Warten auf eine Kette gilt dabei
    nur auf Papier: im Browser kommt die nächste Fassung auf dem Schritt nach
    der vorigen, auch wenn diese selbst etwas aufdeckt, und das Aufgedeckte
    steht dort nie da.],
)

#tip[
  Unterschiedlich hohe Fassungen wirken im gemeinsamen Kasten oft unruhig, weil
  die kürzeren oben kleben. `align: center + horizon` setzt jede in die Mitte
  des Kastens, und der Wechsel wird ruhig.
]

== Eine Zeichnung, die wächst

Eine CeTZ-Zeichnung und ein lilaq-Diagramm sind *ein* Stück, nicht viele. Was
darin eine Linie und was eine Datenreihe war, ist von außen nicht zu greifen;
ein `anim` um eine einzelne Linie gibt es deshalb nicht.

`build` ruft die Zeichnung einmal je Schritt und legt die Fassungen
deckungsgleich übereinander: auf Stufe #box[$k$] steht sie so, wie sie nach
#box[$k$] Schritten aussieht. Zu sehen ist immer genau eine.

Welches Stück wann dazukommt, sagt die Frage, die jede Stufe gereicht bekommt.
Sie heißt `ab`, weil sie dasselbe sagt wie `at:` sonst:

#show-example(
  rendered: {
    import "../src/lib.typ": *
    build(from => box(width: 260pt, height: 58pt, {
      place(bottom + left, line(length: 100%))
      place(bottom + left, line(angle: -90deg, length: 52pt))
      place(bottom + left, dx: 22%, rect(width: 12%, height: 22pt, fill: from(2, accent)))
      place(bottom + left, dx: 44%, rect(width: 12%, height: 36pt, fill: from(3, accent)))
      place(bottom + left, dx: 66%, rect(width: 12%, height: 50pt, fill: from(4, accent)))
    }), steps: 4)
  },
  source: ```typ
  #build(from => box(width: 260pt, height: 58pt, {
    place(bottom + left, line(length: 100%))
    place(bottom + left, line(angle: -90deg, length: 52pt))
    place(bottom + left, dx: 22%, rect(width: 12%, height: 22pt, fill: from(2, accent)))
    place(bottom + left, dx: 44%, rect(width: 12%, height: 36pt, fill: from(3, accent)))
    place(bottom + left, dx: 66%, rect(width: 12%, height: 50pt, fill: from(4, accent)))
  }), steps: 4)
  ```,
  width: 13cm,
)

`from(2, accent)` gibt die Farbe zurück, sobald das zweite Stück an der Reihe
ist, und sonst dieselbe Farbe mit Alpha 0. Das Achsenkreuz trägt keine Nummer
und steht von Anfang an da. `steps: 4` sagt, wie viele Stufen es gibt.

=== Warum Alpha 0 und nicht weglassen

Weil ein Stück, das fehlt, den Platz mitnimmt, den es hatte: Die Zeichnung wird
kleiner, ein Diagramm bekommt eine andere Achsenteilung, und beim nächsten
Schritt springt alles. `stroke: none` hilft nicht -- damit fällt die Geometrie
ebenfalls weg. Alpha 0 lässt Maß und Pfad vollständig stehen und färbt nur.

`ab` macht daraus, was zu machen ist:

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Was hineingeht*], [*Was herauskommt*]),
  [eine Farbe], [dieselbe Farbe mit Alpha 0],
  [ein Strich], [derselbe Strich mit durchsichtigem Pinsel; Dicke, Strichelung
                 und Enden bleiben, denn daran hängt das Maß],
  [ein Wörterbuch], [dasselbe Wörterbuch, in dem nur die Farben und Striche zu
                     Luft geworden sind],
  [Inhalt], [`hide(…)` -- gesetzt, aber nicht gezeichnet],
  [ein Verlauf], [nichts. Ein `gradient` hat keine Deckkraft, an der sich
                  drehen ließe; das Paket sagt es, statt es zu versuchen],
)

Was `ab` nicht umfärben kann, bekommt die Frage mit einem einzigen Argument:
`from(3)` ist wahr, sobald das dritte Stück an der Reihe ist. In CeTZ gehört
dorthin `hide(…, bounds: true)`, das ein ganzes Stück verschwinden lässt und
sein Maß behält.

=== Eine CeTZ-Zeichnung

Mit `#import "@preview/cetz:0.5.2"` daneben:

// check: folie pre=cetz
#show-code[```typ
#build(from => cetz.canvas({
  import cetz.draw: *
  line((0,0), (4,0))                          // steht von Anfang an
  line((4,0), (4,3), stroke: from(2, black))    // ab Schritt 2
  line((4,3), (0,0), stroke: from(3, 1.4pt + red))
  content((2.2, 1.8), from(4, [$c$]))
  if from(4) { circle((4,0), radius: 0.18) }
  else { hide(circle((4,0), radius: 0.18), bounds: true) }
}), steps: 4)
```]

=== Ein lilaq-Diagramm

Mit `#import "@preview/lilaq:0.6.0" as lq` daneben. Eine Datenreihe wird an
zwei Stellen zu Luft: an ihrer Farbe und an ihrer Beschriftung in der Legende.
Die zweite ist leicht zu vergessen -- der Eintrag steht sonst schon in der
Legende, während seine Kurve noch fehlt:

// check: folie pre=lilaq
#show-code[```typ
#build(from => lq.diagram(
  width: 7cm, height: 4.5cm,
  legend: (position: top + left),
  lq.plot(x, messung, color: from(1, red), label: from(1, [gemessen])),
  lq.plot(x, modell, color: from(2, blue), label: from(2, [Modell])),
), steps: 2)
```]

Weil die Reihe als Luft in den Daten stehen bleibt, rechnet lilaq seine Achsen
über beide: Die Skala steht fest, und die erste Kurve springt nicht, wenn die
zweite dazukommt.

=== Stufen, die nicht Klick für Klick kommen

`steps: 4` legt die vier Stufen auf vier aufeinanderfolgende Schritte. Das
stimmt, solange die Zeichnung Klick für Klick wächst. Sobald zwischen zwei
Stufen etwas anderes auf der Folie geschieht -- eine Kamerafahrt, ein Urteil,
ein zweites Diagramm daneben --, stimmt es nicht mehr: Die Zeichnung hat zwei
Bilder, das zweite soll aber erst auf Schritt 9 kommen.

`at:` nennt je Stufe den Schritt, auf dem sie zuerst steht:

// check: folie pre=cetz
#show-code[```typ
#build(from => cetz.canvas({
  import cetz.draw: *
  line((0,0), (4,0))
  line((4,0), (4,3), stroke: from(2, black))
}), at: (1, 9))
```]

Zwei Stufen, die zweite ab Schritt 9; dazwischen steht die erste. Die Länge
der Liste ist die Zahl der Stufen, `steps` und `start` haben damit nichts mehr
zu sagen und werden zurückgewiesen, statt still übergangen zu werden.

`from` zählt weiter die *Stufen* und nicht die Schritte. `from(2, …)` heißt:
ab dem zweiten Bild. Wo dieses Bild steht, sagt allein `at:`. Anders ginge es
nicht -- bei `start: auto` weiß beim Schreiben niemand, auf welchem Schritt
die Zeichnung landet.

Was das spart, ist keine Tipparbeit, sondern Arbeit. Ohne `at:` bräuchte
dasselbe Bild `steps: 9`, und die Stufen 1 bis 8 wären pixelgleich und würden
trotzdem alle gesetzt. Gemessen an einer Folie mit drei Diagrammen, die
nacheinander besprochen werden: zehn Sprites statt 22, und die ganze Datei
2,98 MB statt 3,45 MB.

=== Die Argumente

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Argument*], [*Wirkung*]),
  [`steps`], [Zahl der Stufen und damit der Schritte (Vorgabe 2)],
  [`start`], [erster Schritt; `auto` schließt an den Zeiger an],
  [`at`], [je Stufe der Schritt, auf dem sie zuerst steht, etwa `at: (1, 9)`;
           jede Stufe hält bis zur nächsten. Damit entfallen `steps` und
           `start`],
  [`enter`], [Bewegung beim Erscheinen einer Stufe (Vorgabe `"fade"`);
              `"draw"` ist hier ein Fehler, siehe den nächsten Abschnitt],
  [`duration`], [Dauer in Millisekunden],
  [`easing`], [Kurve der Bewegung, siehe "Die Kurve"],
)

Auf Papier steht nur die letzte Stufe, im Block derselben Größe. Unter
"Bewegung reduzieren" ändert sich nichts: Die Stufen blenden, sie wandern
nicht.

#warning[
  Jede Stufe wird wirklich gesetzt. Vier Stufen heißen vier Layouts und vier
  SVG-Bäume in der Datei -- bei einer aufwendigen Zeichnung wächst beides
  ebenso schnell wie beim Daumenkino. Eine Zeichnung in zwanzig Stufen ist
  keine gute Idee.

  Deshalb `at:`, wo die Stufen weit auseinanderliegen. Was zählt, ist die Zahl
  der Bilder, nicht die Zahl der Schritte dazwischen.
]

== Ein Pfad, der sich selbst zeichnet

`enter: "draw"` lässt einen Strich *entstehen*, statt ihn einzublenden: die
Feder setzt an und fährt den Pfad ab, von seinem Anfang bis zu seinem Ende.

// check: folie pre=zeichnung
#show-code[```typ
#anim(schaltbild, enter: "draw", duration: 900)
#stagger(enter: "draw", stride: 1, achse, kurve, tangente)
```]

`duration` gilt wie überall, aber eine Zeichnung will mehr Zeit als ein
Stichpunkt. 900 ist ein brauchbarer Anfang; die Vorgabe der Präsentation (520)
ist für drei lange Linien knapp.

=== Was sich abfahren lässt und was nicht

*Text nicht.* Typst setzt Glyphen als gefüllte Umrisse ohne Kontur, und eine
Fläche hat keine Länge, an der entlang etwas zu fahren wäre. Dasselbe gilt für
alles Gefüllte: eine Pfeilspitze, ein ausgefüllter Punkt, die Fläche einer
Karte.

Deshalb ist `draw` zweierlei zugleich: *Die Striche zeichnen sich, alles übrige
blendet auf.* Die Beschriftung einer Zeichnung kommt also, während die Linien
entstehen, und steht mit ihnen zusammen fertig da.

Ein Element, an dem sich *gar nichts* abfahren lässt, blendet vollständig und
meldet das in der Konsole des Browsers.

=== Alle zugleich, und wie man sie nacheinander bekommt

Alle gestrichenen Pfade eines Elements fahren *zugleich* los, in der
Malreihenfolge von Typst. Wer eine Reihenfolge will, gibt jedem Stück seinen
eigenen Schritt:

// check: folie pre=zeichnung
#show-code[```typ
#stagger(enter: "draw", stride: 1, achse, kurve, tangente)
```]

=== Wo eine Zeichnung stehen muss

*Nicht auf dem ersten Schritt ihrer Folie.* Wer eine Folie betritt, sieht keine
Auftritte; die Laufzeit stellt beim Folienwechsel nur den Zustand her. Eine
Zeichnung auf Schritt eins stünde also einfach da. Sie braucht einen Schritt
vor sich:

// check: folie pre=zeichnung
#show-code[```typ
#anim[Erst der Satz, der die Zeichnung ankündigt.]
#anim(schaltbild, enter: "draw", duration: 900)
```]

Das gilt für jeden Effekt; bei `draw` fällt es nur besonders auf.

=== Wer Konturen liefert

Die Regel ist einfach: *Was in Typst einen `stroke` bekommt, wird zu einem Pfad
mit Kontur und lässt sich abfahren; was eine `fill` bekommt, nicht.* Ein
Zeichenpaket liefert also genau so viel, wie es strichelt.

Eine CeTZ-Zeichnung aus wenigen langen Linien ist der Fall, für den `draw`
gemacht ist: Ein Auge kann ihnen folgen. Ein lilaq-Diagramm bringt dagegen
Gitter, Teilstriche, Rahmen und Marken mit -- dutzende Pfade, die alle zugleich
loslaufen und eher hereinwischen als entstehen. Für ein Diagramm ist `build`
das bessere Mittel.

*Gestrichelte Linien bleiben bei der Blende.* Strichelung und Feder brauchen
dasselbe SVG-Attribut. Eine gestrichelte Hilfslinie blendet deshalb auf,
während ihre durchgezogenen Nachbarn sich zeichnen.

=== In beide Richtungen, und was an den Rändern gilt

Beim *Zurückblättern* fährt die Feder heraus: Was sich gezeichnet hat, zeichnet
sich zurück. Ein *Sprung* -- über die Adresse, über die Übersicht, beim
Neuladen -- stellt dagegen den Endzustand her, die fertige Zeichnung; die
*Sprecheransicht* zeigt in ihrer Vorschau ebenfalls den Ruhezustand. Auf
*Papier* steht die Zeichnung fertig da, `enter` erreicht die PDF nie.

`exit: "draw"` ist erlaubt und symmetrisch: Ein Element, das seinen Bereich
verlässt, nimmt seine Striche zurück, statt zu verblassen.

=== Unter "Bewegung reduzieren"

Die Regel des Pakets lautet: *Deckkraft bleibt, Ortsveränderung fällt weg.* Bei
`draw` ist das Zeichnen der Weg; ohne ihn bleibt die Blende stehen, und die
Zeichnung erscheint wie jedes andere Element.

Wo die Reihenfolge der Striche selbst etwas erklärt, gehört sie zusätzlich in
Worte -- die liest auch, wer sie nicht laufen sieht.

=== Zusammen mit einer Zeichnung in Stufen

Beides zugleich geht nicht, und das Paket sagt es beim Übersetzen statt es zu
versuchen:

// check: folie pre=zeichnung bricht=is_at_odds_with_what_this_function_does
#show-code[```typ
#build(zeichner, enter: "draw")   // Fehler beim Übersetzen
```]

Jede Stufe eines `build` ist die *ganze* Zeichnung. Eine Stufe, die sich selbst
zeichnete, zöge bei jedem Schritt sämtliche Striche noch einmal nach -- über
der abtretenden Stufe, die längst dieselbe Tinte trägt. Zu sehen wäre nichts.

Wer eine Zeichnung Strich für Strich entstehen lassen will, gibt die Striche
als eigene Stücke hin und lässt jedes sich selbst zeichnen.

== Eine Zeichnung, die sich bewegt

Bei `build` kommt Stück für Stück etwas hinzu. Bei `scene` ändert sich eine
*Größe*, und das Bild hängt daran.

*Das Deck schreibt eine Funktion von einem Wert auf ein Bild und sagt, an
welchen Werten der Vortrag hält. Typst rendert jeden Halt und die Bilder
dazwischen. Ein Schritt zieht das Bild von Halt zu Halt.*

// check: folie pre=szene
#show-example(
  rendered: {
    import "../src/lib.typ": *
    scene(x => box(width: 260pt, height: 64pt, {
      place(bottom + left, line(length: 100%))
      place(bottom + left, dx: 50%, line(angle: -90deg, length: 100%))
      place(horizon + left, dx: 50% + x * 8%,
            circle(radius: 7pt, fill: accent))
    }), stops: (-3, 0, 1.5, 3), tween: 8, width: 260pt, height: 64pt)
  },
  source: ```typ
  #scene(
    x => zeichnung-bei(x),
    stops: (-3, 0, 1.5, 3),   // vier Halte, drei Schritte
    tween: 8,                 // Bilder zwischen zwei Halten
  )
  ```,
  width: 13cm,
)

`stops` sind die Werte selbst, nicht `0.0` bis `1.0`: Wer die Tangente an der
Stelle $-3$, im Scheitel und bei $1.5$ zeigen will, schreibt diese drei Zahlen
hin.

Die Szene verbraucht `stops.len() - 1` Schritte. Der erste Halt steht da, sobald
die Szene erscheint; jeder weitere kostet einen Tastendruck.

=== Was zu einem Halt gehört

`scene-layer` legt einen Satz, eine Formel oder eine zweite Zeichnung auf den
Schritt eines bestimmten Halts. Dafür bekommt die Szene einen Namen.

// check: folie pre=szene
#show-code[```typ
#scene("ableitung", x => tangente-an(f, x), stops: (-3, 0, 1.5, 3))

#scene-layer("ableitung", 2)[Im Scheitel ist die Steigung null.]
#scene-layer("ableitung", 4, enter: "scale")[$f'(x) = 1/2 x$]
```]

Wer einen Halt verschiebt, verschiebt alles mit, was daran hängt. Die Szene
muss im Quelltext *vor* ihren Schichten stehen; sonst meldet das Paket einen
Fehler.

=== Mehrere Größen zugleich

Ein Halt darf ein Tupel sein. Der Zeichner bekommt dann ebenso viele
Argumente:

// check: folie pre=szene
#show-code[```typ
#scene(
  (a, b) => rechteck-mit(breite: a, hoehe: b),
  stops: ((1, 1), (1, 3), (2, 3)),
  tween: 6,
)
```]

Erst wächst die Höhe, dann die Breite. Was nicht geht: zwei Größen, die sich
*unabhängig* voneinander bewegen. Alles reist gemeinsam von Halt zu Halt.

=== Die Argumente

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Argument*], [*Wirkung*]),
  [`stops`],
  [Die Werte, an denen der Vortrag hält. Mindestens zwei. Eine Zahl, eine
   Länge, ein Winkel, ein Anteil -- oder ein Tupel davon.],
  [`tween`],
  [Bilder *zwischen* zwei Halten (Vorgabe 8). Mit `0` springt die Szene.],
  [`start`],
  [Erster Schritt; `auto` nimmt den laufenden.],
  [`width`, `height`],
  [Der Kasten, in dem die Szene steht (Vorgabe `100%` und `190pt`).],
  [`duration`],
  [Wie lange ein Zug von Halt zu Halt dauert, in Millisekunden.],
  [`enter`],
  [Bewegung, mit der die Szene selbst auftritt (Vorgabe `"fade"`).],
  [`still`],
  [Was auf Papier steht, wenn nicht der letzte Halt.],
  [`steady`],
  [Nachmessung der Bilder: `auto` meldet, `false` nimmt die Szene aus der
   Prüfung, `true` besteht darauf.],
)

`duration` ist die Dauer des *Wegs*, nicht die der Blende, mit der die Szene
auftritt.

Die Bilder einer Szene sind Zeichnungen zu verschiedenen Werten und dürfen
verschieden groß ausfallen. Deshalb steht eine Szene in einem Kasten fester
Größe, und jedes Bild wird darauf beschnitten. Wer `width` und `height` zu
klein wählt, sieht es sofort.

#warning[
  *Der Kasten steht still, die Tinte darin nicht von selbst.* Eine
  CeTZ-Leinwand wächst mit ihrem Inhalt. Reicht die Tangente bei $x = -3$
  weiter nach links als bei $x = 3$, sitzt das Achsenkreuz an einer anderen
  Stelle im Kasten -- beim Blättern wandert dann das ganze Bild, obwohl sich
  nur ein Punkt bewegen sollte.

  Geradebiegen kann das Paket das nicht, bemerken schon: Jede Szene misst ihre
  Bilder nach und meldet abweichende Maße als Fehler beim Übersetzen.

  Der Ausweg liegt in der Zeichnung: ihr eine feste Ausdehnung geben und das,
  was sich bewegt, darin halten. In CeTZ ist das ein `rect` mit durchsichtigem
  Strich, dieselbe Luft, mit der `ab` arbeitet:

  // check: folie pre=cetz
  ```typ
  #scene(x => cetz.canvas({
    import cetz.draw: *
    // Hält die Leinwand auf, egal wo der Punkt steht.
    rect((-4.4, -0.8), (4.4, 4.6), stroke: rgb(0, 0, 0, 0))
    line((-4, 0), (4, 0))
    circle((x, 0.25 * x * x), radius: 0.1)
  }), stops: (-3, 0, 3), height: 160pt)
  ```

  Damit steht die Breite fest. Was trotzdem hinausreicht -- eine Tangente etwa
  --, muss gekappt werden, sonst zieht sie die Leinwand doch wieder auf.

  *Wenn die Bilder verschieden groß sein sollen*, sagt man das: `steady:
  false`. Ein Rechteck, das wächst, eine Zahl, die hochzählt -- dort ist der
  Unterschied die Sache selbst, und die Szene wird gar nicht erst gemessen. Was
  mit den Befunden geschieht, entscheidet `drift` an der Präsentation.
]

Wer sich festlegen will, schreibt `steady: true`. Dann bricht die Szene an Ort
und Stelle ab, statt am Ende des Decks in einer Liste zu stehen:

// check: folie pre=cetz bricht=this_scene_draws_its
#show-code[```typ
#scene(x => cetz.canvas({
  import cetz.draw: *
  line((0, 0), (x, 0.25 * x * x))             // zieht die Leinwand mit
}), stops: (-3, 3), steady: true)             // Fehler beim Übersetzen
```]

Auf Papier steht der letzte Halt; `still` setzt etwas anderes an seine Stelle.
Der Schrittzeiger läuft dort trotzdem, damit `info().step.total` in beiden
Ausgaben dieselbe Zahl nennt.

Unter "Bewegung reduzieren" fallen die Zwischenbilder weg: Die Szene springt
von Halt zu Halt. Siehe "Weniger Bewegung".

=== Was eine Szene kostet

Jedes Bild ist ein echtes Typst-Layout und liegt als eigener SVG-Baum in der
Datei. Übersetzungszeit und Dateigröße wachsen also mit `tween`. Gepackt fällt
die Größe kaum ins Gewicht, weil die Bäume einander sehr ähnlich sind; auf
Papier kostet eine Szene gar nichts, dort steht ein einziges Standbild.

#warning[
  Die gepackte Zahl gilt nur, solange der Webserver auch packt. Wer die Datei
  per USB-Stick oder als Anhang weitergibt, trägt die rohe -- und die wird bei
  vielen Zwischenbildern megabytegroß. Die Übersetzungszeit ist immer die
  volle: acht Zwischenbilder je Strecke sind acht Layouts.
]

Das Nachmessen kostet ein weiteres Layout je Bild, nur im Browserzweig.
`steady: false` gibt es einer einzelnen Szene zurück, `drift: "none"` allen. Es
ist vorgabemäßig an, weil sein Befund beim Schreiben unsichtbar ist: Jedes Bild
für sich sieht richtig aus, erst das Blättern zeigt die wandernde Zeichnung.

== In ein Detail hineinfahren

Manchmal ist der nächste Schritt derselbe Satz aus der Nähe: das eine Feld der
Tabelle, der eine Term der Gleichung, das eine Bauteil im Schaltbild. `camera`
fährt darauf zu und wieder weg. Sie zielt auf ein `pin`, und auf sonst nichts.

// check: folie
#show-code[```typ
#pin(<messwerk>, card(title: [Messwerk])[Thermoelement, Brücke, Verstärker.])

#camera(<messwerk>)
#anim[Und wieder heraus, im Schritt danach.]
```]

Das Deck nennt damit einen Namen, keine Koordinate -- wer die Folie umräumt,
muss nichts nachrechnen.

=== Wie man wieder herauskommt

`at` ist ein Schrittbereich wie überall sonst: Die Folie wird genau so lange
durch die Kamera gesehen, wie er gilt.

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Geschrieben*], [*Was passiert*]),
  [`at: auto`],
  [Der nächste freie Schritt, und der danach führt wieder heraus. Die Vorgabe.],
  [`at: "3"`],
  [Hinein auf Schritt drei, heraus auf vier.],
  [`at: "3-5"`],
  [Der Ausschnitt hält über drei Schritte.],
  [`at: 3`],
  [Hinein auf Schritt drei und bleiben; der Folienwechsel führt heraus.],
)

Der Rückweg ist ein Schritt und wird als einer gezählt: Eine Folie mit nichts
als einem Pin und einer Fahrt darauf hat drei Schritte -- ganze Folie,
Ausschnitt, ganze Folie.

#info[
  `at: auto` ist hier ein *geschlossener* Bereich, bei `anim` dagegen ein
  offener: Ein Auftritt hat kein natürliches Ende, eine Kamerafahrt schon. Und
  nie auf Schritt eins -- das ist die Folie, wie man sie betritt.
]

=== Was mitfährt und was stehenbleibt

Gefahren wird die Folie: ihr Hintergrund und die Ebene der eingeblendeten Teile
darüber. Die Folienzier fährt *nicht* mit -- Fußzeile, Seitenzahl, Fortschritt
und laufender Kopf stehen still und bleiben lesbar. Der Titel der Folie fährt
dagegen mit; er steht im Rumpf, und ebenso eine Fußzeile, die man selbst in den
Rumpf baut.

Was aus dem Bild fährt, wird an der Kante der Bühne abgeschnitten. Auch die
Tinte bleibt stehen, wo sie gezogen wurde: Was jemand auf die Folie malt,
gehört nicht zur Folie.

=== Wie weit sie fährt

`margin` sagt, wie viel von der Folie um das Detail herum stehenbleibt,
gemessen an der *unverfahrenen* Folie (Vorgabe 16 pt). Die Kamera passt Detail
plus Rand ins Bild; die engere der beiden Richtungen entscheidet, damit das
Ganze zu sehen ist und nicht seine Mitte. Die Fahrt dauert `duration`
Millisekunden, vorgegeben 700.

// check: folie
#show-code[```typ
#pin(<term>, $b^2$)
#camera(<term>, margin: 4pt, duration: 900, easing: "out-quad")
#anim[Danach.]
```]

Eine Grenze nach oben gibt es nicht. Ein Pin von der Größe eines Kommas wird
wandgroß gezeigt und bleibt scharf, weil Typst ihn als Vektor setzt. Ein Video,
ein Bild oder eine Einbettung wird es nicht.

Ein Detail, das schon so groß ist wie die Folie, gibt nichts zu fahren.

=== Zwei Sonderfälle

*Zwei Pins desselben Namens auf einer Folie.* Die Kamera rahmt beide, also den
Kasten um sie herum.

*Zwei Fahrten, die sich auf einem Schritt überlappen.* Die spätere im Quelltext
gewinnt.

=== Beim Springen, beim Zurückblättern, auf Papier

Der Ausschnitt ist eine Funktion des Schritts und nichts sonst:

- *Zurückblättern* fährt den Weg rückwärts und landet sauber wieder auf der
  ganzen Folie.
- *Ein Sprung* -- über die Übersicht, über `#slide-3` in der Adresse, über einen
  Klick in der Sprecheransicht -- stellt den Ausschnitt, statt ihn zu fahren.
- *Die Sprecheransicht* zeigt die laufende Folie samt Fahrt, und die Vorschau
  daneben trägt den Ausschnitt mit.
- Unter *Bewegung reduzieren* springt die Kamera auf den Ausschnitt, statt
  dorthin zu fahren.

#warning[
  *Auf Papier gibt es keine Kamera.* Das Handout setzt jede Folie ganz, und die
  Druckansicht des Browsers ebenso.

  Daraus folgt eine Pflicht für das Deck: *Die Folie muss ohne die Fahrt
  vollständig und lesbar sein.* Wer das Detail nur im Ausschnitt beschriftet --
  eine 6-Punkt-Zeile, die man ja gleich heranholt --, hat auf Papier eine
  Zeile, die niemand liest. Die Kamera ist eine Betonung, kein Layout.
]

=== Wenn der Name nicht steht

Eine Kamera, die auf ein `pin` zielt, das es auf ihrer Folie nicht gibt, ist
ein Fehler beim Übersetzen und kein stummes Stehenbleiben:

// check: folie bricht=finds_no_pin_of_that_name
#show-code[```typ
#pin(<messwerk>, card[…])
#camera(<messerk>)          // ein Buchstabe zu wenig
```]

Eine Fahrt darf vor ihrem Ziel stehen -- oft gehört sie an den Kopf der Folie
--, deshalb wird erst am Ende des Dokuments geprüft. Ein Pin auf der Folie
*davor* zählt nicht.

Eines bleibt ungeprüft: Ein Pin, der in einem noch nicht aufgedeckten `anim`
steckt, hat ein Rechteck, aber nichts Sichtbares darin. Die Kamera fährt dann
auf eine leere Stelle. Welcher Schritt was zeigt, entscheidet sich erst im
Browser.

== Drei Stolpersteine

*Nur Einblendungen zählen.* Der Zeiger zählt `anim`, `stagger`, `alternatives`
und `#pause`. Ein Applet, ein Video oder ein `morph` verbraucht *keinen*
Schritt; solche Elemente sind von Anfang an da, auf Schritt 1. In einer
zweispaltigen Folie kommt der erste Stichpunkt neben einem Applet deshalb auf
Schritt 2, wie auf jeder anderen Folie auch -- und der Auftrag, der zu ihm
gehört, trägt dieselbe Zahl:

#show-code[```typ
#side-by-side(
  embed(url: "…", width: 100%, height: 220pt),   // kein Schritt
  stagger[
    - erster Stichpunkt                          // Schritt 2
    - zweiter Stichpunkt                         // Schritt 3
  ],
)
```]

Das gilt, solange `at` beim Vorgabewert bleibt. Wer einem Video, einer
Einbettung, einem Daumenkino oder einem `morph` ein `at` hinter Schritt eins
gibt, lässt es *erscheinen*, und dann zählt es wie ein `anim`: die Folie hat
mindestens so viele Schritte, wie das `at` nennt, und was mit `auto` folgt,
kommt danach.

#show-code[```typ
#video("versuch.mp4", at: 2)   // Schritt 2
#anim[Was wir sehen]           // Schritt 3
```]

*Das innere wartet auf das äußere.* Jedes verfolgte Element trägt seinen
eigenen Schritt. Steckt eines im anderen, müssen beide dran sein: Zu sehen ist
das innere erst, wenn auch das äußere dasteht.

#show-code(```typ
#anim(at: 3)[Ab Schritt drei -- und #anim(at: 1)[das hier ebenso.]]
```)

Ein früherer Schritt im Inneren bleibt also ohne Wirkung; ein späterer gilt.

*Ein Morph steht ab dem ersten Schritt.* Dort landet der Flug von der
Vorfolie, und weil beim Zurückblättern die Rollen tauschen, gilt das für beide
Enden einer Kette. Daraus folgt: *Das Ziel eines Fluges gehört nicht in etwas
hinein, das erst später erscheint.* Steht es in einer Kachel, die im dritten
Schritt kommt, wartet es mit ihr, und beim Folienwechsel gibt es nichts, wohin
der Flug könnte: Die Formel erscheint dann einfach mit der Kachel. Also steht
sie frei:

#show-code(```typ
== In drei Schritten
#statement[#morph(<satz>, $a^2 + b^2 = c^2$)]   // steht ab Schritt eins
#tiles(card[…], card[…], card[…])               // erscheinen nacheinander
```)

Für das *erste* Glied einer Kette gilt das nicht: Dort kommt kein Flug an, die
Vorfolie trägt ja keinen Morph dieses Namens. Es darf mit seiner Kachel
erscheinen. Ein `at:` mit dem Schritt der Kachel sagt das ausdrücklich:

#show-code(```typ
== In drei Schritten
#tiles(
  card[Benennen …],                                 // Schritt 2
  card[#morph(<satz>, $a^2 + b^2 = c^2$, at: 3)],   // Schritt 3
  card[Wurzel ziehen …],                            // Schritt 4
)
```)

Trägt die Vorfolie doch einen gleichnamigen Morph, ginge der Flug verloren --
die Formel erschiene einfach, statt zu fliegen. Steht das `at:` da, prüft das
Paket das beim Übersetzen; ohne es bleibt die Übersetzung stumm.

*Ein verschachteltes Element erbt sein Einblenden.* Erscheinen ein äußeres und
ein inneres verfolgtes Element im selben Schritt, übernimmt das innere `enter`,
`duration` und `delay` vom äußeren -- sonst liefen die beiden nicht im
Gleichschritt. Wer etwas Eigenes angibt, behält es; wer einen anderen Schritt
wählt, erbt nichts.

*Ein `fr`-Abstand gehört nicht ins verfolgte Element.* `fr` ist ein Anteil an
dem, was übrig bleibt, und das verteilt der Elternteil unter den Geschwistern;
ein verfolgtes Element wird aber allein gemessen. Ein `#v(1fr)` unmittelbar in
einem `anim` wird deshalb durchgereicht; steht es zwischen anderem Inhalt,
meldet das Paket einen Fehler:

// check: folie fehlt=1 weil=fr_spacer_inside_a_tracked_element
#show-code(```typ
#anim[Links #v(1fr) Rechts]        // Fehler -- das fr gehört nach draußen
#anim[Links] #v(1fr) #anim[Rechts] // so ist es gemeint
```)

Ein `fr` *innerhalb* eines Rasters ist davon nicht betroffen:
`anim(grid(rows: (1fr, 1fr), …))` verteilt das Raster unter sich selbst.

= Etwas vorführen statt behaupten

Ziel dieses Kapitels: eine Folie, auf der etwas geschieht, das Typst selbst
nicht bewegen kann -- eine Konstruktion, ein Video, eine gezeichnete Bewegung.

== Ein Applet neben den Stichpunkten

`geogebra()` bringt GeoGebra-Applets auf die Folie. Der übliche Aufbau: links
die Konstruktion, rechts die Stichpunkte, darunter die Befehle.

#show-code[```typ
#import "@preview/typstage:0.7.0": *

#show: presentation.with(theme: themes.lesson)

== Parametervariation

#side-by-side(
  geogebra(width: 100%, height: 330pt),
  stagger[
    - Ausgangslage: $a = 1$, die Normalparabel
    - $a = "2,5"$ -- gestreckt, schmaler und steiler
    - $a = "0,35"$ -- gestaucht, breiter und flacher
    - $a = -"1,5"$ -- gespiegelt an der $x$-Achse
  ],
)

#ggb-view(x: (-3.6, 4.6), y: (-3.4, 4.6), grid: false)
#ggb-run("a=1", "f(x)=a*x^2")
#ggb-style("f", color: accent, thickness: 6)
#ggb-tween("a", at: 3, to: 2.5, duration: 950)
#ggb-tween("a", at: 4, to: 0.35, duration: 950)
#ggb-tween("a", at: 5, to: -1.5, duration: 1300)
```]

`ggb-run` baut die Konstruktion auf, `ggb-style` gibt ihr die Farben der Folie,
und jedes `ggb-tween` lässt einen Wert auf seinem Schritt an den neuen Wert
*laufen* statt zu springen -- auf denselben Schritten wie die Stichpunkte
daneben: Der erste kommt auf Schritt 2 und nennt die Parabel, die schon
dasteht, der zweite bringt auf Schritt 3 den ersten Tween mit. Kein Befehl nennt dabei das Applet: steht nur eines auf der Folie,
finden die Befehle es von selbst. Erst zwei brauchen Namen und ein `target:`.

#tip[
  Ein Tween gehört auf Schritt 2 oder später. Beim Betreten einer Folie spielt
  die Laufzeitumgebung alle Aufträge bis zum aktuellen Schritt *sofort* nach --
  ein Tween auf Schritt 1 käme deshalb nie als Bewegung an.
]

#info[
  Das Applet lädt zur Laufzeit von `geogebra.org` nach: ohne Netz bleibt der
  Rahmen leer. Alles Weitere zu `geogebra` und den `ggb-`Befehlen steht im
  Kapitel _GeoGebra_.
]

== Was auf dem Papier an dieser Stelle steht

In der PDF bliebe an dieser Stelle ein leerer Kasten. `geogebra` und `embed`
nehmen deshalb zwei Angaben für die gedruckte Ausgabe: `fallback` tritt an die
Stelle des Rahmens -- eine CeTZ-Zeichnung, ein Bild, eine Tabelle --, `link`
setzt darunter eine im PDF anklickbare Adresse. Ohne `fallback` bleibt im
Handout ein graues Rechteck mit der Beschriftung aus `label`.

#show-example(
  rendered: {
    import "../src/lib.typ": embed
    embed(
      url: "https://www.geogebra.org/calculator",
      width: 100%, height: 70pt,
      link: "https://www.geogebra.org/calculator",
      label: [GeoGebra-Applet],
    )
  },
  source: ```typ
  #embed(
    url: "https://www.geogebra.org/calculator",
    width: 100%, height: 240pt,
    link: "https://www.geogebra.org/calculator",
    label: [GeoGebra-Applet],
  )
  ```,
  width: 12cm,
)

== Ein eigenes Dokument einbetten

#info[
  Ist das eigene Dokument selbst ein Typst-Dokument, braucht es davon nichts.
  Gib seinem Inhalt einen Namen und hol ihn dir:

  // check: aus=zeigt_zwei_Dateien
  #show-code[```typ
  // karte.typ -- übersetzt weiterhin für sich, mit eigener Seite
  #let karte = [ ... ]
  #set page(width: 16cm, height: 8.2cm)
  #karte

  // vortrag.typ
  #import "karte.typ": karte
  == Die Karte
  #karte
  ```]

  Das `set page` bleibt zurück, die Folie behält ihre Geometrie. Was ankommt,
  ist Inhalt des Decks: dieselben Schriften, in jeder Größe scharf, im PDF
  dabei, und Schritt für Schritt aufdeckbar. Unter `typst watch` (siehe
  „Während du schreibst") baut ein Speichern in `karte.typ` das Deck neu und
  bringt es auf demselben Schritt zurück. Ein Rahmen kann davon nichts.
]

YouTube-Videos lassen sich mit `embed(url: "https://www.youtube.com/embed/VIDEO_ID")`
oder der Domain `www.youtube-nocookie.com` einbinden. Play/Pause, Zeitleiste und
`j`/`k`/`l` im Presenter steuern die Bühne; die Vorschau folgt stumm. Die externe
YouTube-API lädt erst beim ersten sichtbaren YouTube-Embed. Internet und ein über
HTTP(S) geöffnetes Deck sind erforderlich; `file://` kann Fehler 153 verursachen.
Blockiert der Browser Autoplay, einmal Play auf der Bühne anklicken.

`embed` setzt beliebige Web-Inhalte in einen abgeschotteten Rahmen: `url` lädt
eine Seite, `html` bettet ein eigenes Dokument als Text ein. Der Rahmen wird in
Folieneinheiten vermessen und zeigt so in jedem Fenster denselben Ausschnitt.

#show-code[```typ
#embed(
  html: "<div style=\"height:100%;display:grid;place-items:center\">"
      + "<canvas id=\"c\" width=\"320\" height=\"200\"></canvas></div>"
      + "<script>/* zeichnet in c */</script>",
  width: 100%, height: 220pt,
  fallback: align(center + horizon, [eine laufende Zeichenfläche]),
)
```]

Ein Dokument aus `html` bekommt den Grundstil des Vortrags vorangestellt: es
füllt seinen Rahmen, ist durchsichtig und trägt die laufende Schrift. Der eigene
Stil gewinnt darüber; `style: false` schaltet den Grundstil ab.

Im gezoomten Rahmen ist ein CSS-Pixel genau ein Punkt der Folie. Wer den Inhalt
in `em` bemaßt, dessen Dokument wächst mit den Folien mit; wer `15px` schreibt,
hat fest 15 Punkte neben einer 19-Punkt-Folienschrift stehen.

#warning[
  `height: 100%` greift nur, weil der Grundstil `html` und `body` eine Höhe
  gibt. Mit `style: false` ist der Rahmen nur so hoch wie sein Inhalt, und
  `justify-content: center` zentriert im Nichts.
]

Soll das Dokument den Schritten der Folie folgen, bekommt es einen Namen.
`bridge-job` legt einen Auftrag an diesen Namen ab, den der Browser beim
Erreichen des Schritts in den Rahmen zustellt:

#show-code[```typ
#embed(html: "…", bridge: <applet>, width: 100%, height: 240pt)
#bridge-job(<applet>, (befehl: "setze", wert: 3), at: 2)
```]

`payload` ist ein Wörterbuch und wird ungelesen durchgereicht; was darin steht,
ist Sache des Dokuments auf der anderen Seite. Darauf setzen die `ggb-`Befehle
auf, und jedes Begleitpaket kann es genauso tun.

#warning[
  *Das Dokument muss sich anmelden.* An einen Rahmen, der sich nie gemeldet
  hat, wird nichts zugestellt, und zwar wortlos. Beide Felder werden gebraucht:
  alles ohne `typstage: 1` wird verworfen, bevor `ready` angesehen wird.

  #show-code(```js
  let n = 0, ruf = setInterval(() => {
    if (n++ > 100 || frameElement?.dataset.live === "1") clearInterval(ruf);
    else parent.postMessage({ typstage: 1, ready: 1 }, "*");
  }, 100);
  ```)

  Wiederholt, weil ein kleines Dokument oft fertig ist, bevor ein großes Deck
  zuhört; eine einzelne Meldung ginge dann verloren. Sobald sie angekommen ist,
  setzt die Laufzeit `data-live` am Rahmen. Ein Dokument von einer fremden
  Adresse sieht den Rahmen nicht, und in Chrome auch eines nicht, das als Datei
  neben dem Deck liegt. Dafür steht das Fragezeichen: Es meldet sich dann nach
  dem Laden zehn Sekunden lang.
]

#warning[
  Beim Zurückblättern und beim Betreten einer Folie wird der ganze Lauf von
  vorn wiederholt. Aufträge müssen deshalb wiederholbar sein: "setze $a$ auf
  2,5" ist gut, "erhöhe $a$ um 1" nicht.
]

Läuft im Rahmen etwas ab, etwa eine Simulation oder ein Programm, meldet er
sich als Medium an, mit seinem Stand und nach jeder Änderung neu:

#show-code(```js
parent.postMessage({ typstage: 1, medium: {
  titel: "Programm", laeuft: false, stelle: 3, ende: null, schritt: "ein Block"
} }, "*");
```)

Dann bedienen ihn `k`, `j` und `l`, die Knöpfe unter der Folie und das Blatt
„Medien“ wie einen Film. `stelle` und `ende` zählen Schritte; `ende: null` heißt
unbekannt, dann fehlt die Leiste. `schritt` steht am Knopf statt „10 s“.
`medium: null` meldet ihn ab. Zurück kommt eine dieser Nachrichten:

#show-code(```js
{ typstage: 1, medium: "play" }      // oder "pause", "vor", "zurueck"
{ typstage: 1, medium: "stelle", wert: 5 }
```)

Eine Pause kommt auch, wenn der Beamer schwarz wird, der Rahmen verdeckt oder die
Folie verlassen wird. Wird es wieder hell, läuft weiter, was vorher lief.

Bei offener Sprecheransicht führt der Saal, und die Vorschau am Pult
bleibt stehen. Ein Rahmen, der sich mit `spiegel: 1` neben `ready` anmeldet, wird
stattdessen am Pult geführt, sobald sich dort etwas an ihm tut. Er schickt seinen Zustand dort als
`{ typstage: 1, spiegel: "applet", stand: … }` hinaus, mit seinem `bridge`-Namen,
und bekommt ihn im Saal als `{ typstage: 1, spiegel: 1, stand: … }`. Bei einer
Änderung geht erst `medium` hinaus, dann `spiegel`.

== Audio und Medienausschnitte

`audio` nimmt eine lokale Datei neben dem HTML oder eine direkte HTTP(S)-Audio-URL.
Die Wiedergabe startet standardmäßig manuell. Audio, Video und YouTube nehmen
`start` und `end` als Sekundenpositionen in der Quelle; `loop: true` wiederholt
nur diesen Ausschnitt.

// check: folie
#show-code[```typ
#audio("musik.mp3", start: 30, end: 75, loop: true)
```]

// check: folie
#show-code[```typ
#video("film.mp4", start: 30, end: 75, loop: true)
```]

// check: folie
#show-code[```typ
#embed(url: "https://www.youtube.com/embed/M7lc1UVf-VE",
       start: 30, end: 75, loop: true)
```]

In der Sprecheransicht stehen die Knöpfe dafür unter der Folie, die ziehbare
Zeitleiste im Blatt „Medien“ („…“). `k`
startet oder pausiert, `j` und `l` springen zehn Sekunden innerhalb des Ausschnitts.
`Shift+L` wechselt Hell/Dunkel. YouTube braucht HTTP(S) und Internetzugang.
Seine Bedienleiste ist standardmäßig verborgen; `?controls=1` in der URL zeigt
sie wieder. Titel, Branding und Videoqualität bestimmt weiterhin YouTube.

Die Klassenuhr kann bei null einen optionalen Signalton auf der Bühne spielen:

#show-code[```typ
#show: presentation.with(room: (
  clock: (step: 5, sound: "gong.mp3"),
))
```]

`sound` nimmt eine Datei oder direkte URL; `none` lässt die Uhr stumm.
Die Audiofreigabe des Browsers gilt weiterhin. Alle Tasten zeigt `?` am
Pult; `speaker-view: (shortcuts: true)` lässt sie als Leiste am unteren Rand stehen.

== Video

`video` legt ein echtes HTML5-Video über die Folie: beim Betreten der Folie
läuft es an, beim Verlassen hält es an.

// check: folie dateien=welle.png
#show-code[```typ
#video("wellen.mp4", width: 100%, height: 240pt, poster: image("welle.png"))
```]

`autoplay` und `muted` sind an, `loop` und `controls` aus -- Browser lassen ein
Video von sich aus nur stumm anlaufen. `radius` rundet die Ecken, `at` und
`enter` sagen wie bei jedem Element, ab welchem Schritt es da ist. Auf Papier
steht das `poster`; ohne `poster` bleibt im Handout ein leeres Rechteck.

=== Ein Video, das zur Glocke endet

Vor der Stunde läuft ein Musikvideo, und es soll in dem Augenblick aufhören, in
dem die Stunde beginnt. `ends-at` sagt nicht, wann es anfängt, sondern wann es
zu Ende sein soll:

// check: folie
#show-code[```typ
#video("intro.mp4", width: 100%, height: 100%, muted: false, ends-at: "08:15")
```]

Beim Betreten der Folie liest die Laufzeit die Länge des Videos und setzt es so
weit hinein, dass sein letztes Bild auf diese Minute fällt. Wer den Raum um
08:11 aufschließt, bekommt die letzten vier Minuten; wer um 08:07 kommt, die
letzten acht.

- Liegt die Glocke weiter weg, als das Video lang ist, wartet es auf seinem
  ersten Bild und läuft von selbst an, wenn sein Augenblick kommt.
- Liegt sie mehr als eine Stunde entfernt oder ist die Zeit unlesbar, gibt es
  keinen Plan und das Video spielt von vorn. Das erschlägt zwei Fälle mit
  einem Satz: den Rechner, der über Nacht angeblieben ist, und die Minute nach
  der Glocke, in der „das nächste Mal 08:15" dreiundzwanzig Stunden hieße.
- Verdunkeln und zurück rechnet neu, statt fortzusetzen. Vierzig Sekunden
  Schwarz verschöben das Ende sonst um vierzig Sekunden.

Gerechnet wird mit der Uhr des Raums, nicht mit der des Vortrags. Wer die
Stunde von der ersten auf die dritte verlegt, ändert mit `room: (bell: …)` eine
Zeile statt einer je Video:

// check: dokument
#show-code[```typ
#show: presentation.with(room: (bell: "09:50"))
```]

Ein `video(ends-at: auto)` nimmt die Zeit dann von dort.

#warning[
  Ein Video mit Ton läuft ohne Zutun nicht an -- Browser lassen das nur stumm
  zu. Ein Klick oder ein Tastendruck im Fenster gibt es frei, und danach läuft
  auch das nächste.
]

== Daumenkino

Bei `flipbook` zeichnet Typst jedes Einzelbild: `render` bekommt `t` von 0.0 bis
1.0 und gibt dazu das Bild -- auch aus CeTZ, Fletcher oder einer Formel. Die
Bilder liegen als SVG in der Datei und bleiben in jeder Größe scharf.

#show-example(
  rendered: {
    import "../src/lib.typ": flipbook, accent
    flipbook(
      t => box(width: 100%, height: 100%,
        place(left + horizon, dx: t * 88%, circle(radius: 9pt, fill: accent))),
      frames: 24, fps: 20, width: 100%, height: 46pt,
    )
  },
  source: ```typ
  #flipbook(
    t => box(width: 100%, height: 100%,
      place(left + horizon, dx: t * 88%, circle(radius: 9pt, fill: accent))),
    frames: 24, fps: 20, width: 100%, height: 46pt,
  )
  ```,
  width: 12cm,
)

`frames` ist die Zahl der Einzelbilder (Vorgabe 24), `fps` das Tempo beim
Abspielen (Vorgabe 30). `loop` ist an; `pingpong` läuft statt dessen vor und
zurück und geht dem `loop` vor. Ist beides aus, bleibt das letzte Bild stehen.

Die Uhr beginnt, wenn das Daumenkino zu sehen ist, nicht wenn seine Folie kommt:
ein `flipbook(at: "3-", loop: false)` liegt auf den ersten beiden Schritten still
und fängt beim Aufdecken bei null an.

Auf Papier steht ein einziges Bild: `render(0.0)`, oder was `still` an seine
Stelle setzt; der Druck aus dem Browser kennt `still` nicht und nimmt das erste. Steht das System des Zuschauers auf "Bewegung reduzieren", läuft
das Daumenkino gar nicht erst los.

#warning[
  Jedes Einzelbild wird wirklich gesetzt: 24 Bilder heißen 24 Layouts und 24
  SVG-Bäume in der Datei. Bei aufwendigen Zeichnungen wächst beides schnell.
]

== Ein Modell, das läuft

Ein `flipbook` spielt fertige Bilder ab, `scene` bewegt eine Zeichnung von Halt
zu Halt. `model` ist für das Dritte: ein Gerät, das *von selbst weiterläuft*,
während du sprichst, und in das man hineinschauen kann. Typst setzt die Formen,
der Browser zeichnet sie auf eine Leinwand und bewegt sie.

// check: folie
#show-code[````typ
#let disc(x, y, r) = range(48).map(i => (x + r * calc.cos(i * 7.5deg), y + r * calc.sin(i * 7.5deg)))
#let pen = (paint: luma(20%), thickness: 0.05)
#let engine = {
  shape((-5.2, -0.6), (-2.2, -0.6), (-2.2, 0.6), (-5.2, 0.6),
    paint: ((view: 0, fill: gray, stroke: pen), (view: 1, stroke: pen)))
  shape((-4.2, -0.55), (-3.8, -0.55), (-3.8, 0.55), (-4.2, 0.55),
    group: "piston", view: 1, fill: accent)
  shape(disc(0, 0, 1.6), group: "wheel", fill: accent.lighten(60%), stroke: pen)
  shape((-1.6, 0), (1.6, 0), group: "wheel", closed: false, stroke: pen)
  shape((-4, 0), (1, 0), group: "rod", closed: false,
    stroke: (paint: luma(20%), thickness: 0.16))
}
#let motion = ```js
return {
  start: s => { m.run = { w: 0 }; },
  step: (dt, s) => { m.run.w += dt * 2 * s.running; },
  draw: () => {
    const w = m.run.w, x = Math.cos(w), y = Math.sin(w);
    const k = x - Math.sqrt(25 - y * y);
    m.turn("wheel", w, 0, 0);
    m.outline("rod", [k, 0, x, y]);
    m.move("piston", k + 4, 0);
    m.aim("piston", k, 0.2);
  }
};
```.text
#model("engine", engine, height: 190pt, motion: motion,
  state: (running: 0),
  labels: ((name: "piston", text: "Kolben", at: (120pt, 20pt), target: (-4, 0.2)),),
  steps: (
    (2, (running: 1)),
    (3, (view: 1, camera: (-5.6, -1, -1.4, 1), visible: ("piston",))),
  ),
)
````]

Auf Schritt zwei läuft die Maschine an. Auf Schritt drei fährt die Kamera an
den Zylinder, das Gehäuse wird durchsichtig, und das Schild folgt dem Kolben.

=== Formen

`shape` beschreibt eine Form durch ihre Punkte, in Einheiten deiner Wahl und mit
`y` *nach oben*. Wie groß eine Einheit wird, entscheidet `camera`:
`(links, unten, rechts, oben)` ist der Ausschnitt, der in den Kasten passt. Ohne
Angabe ist alles zu sehen. Kurven gibt es nicht, sie werden als Punktfolge
geschrieben.

- `group` gibt der Form einen Namen, unter dem sie sich bewegt. Mehrere Formen
  dürfen denselben tragen.
- `view` sagt, in welcher der beiden Ansichten sie steht: `0`, `1` oder `auto`
  für beide.
- `paint` streicht denselben Umriss mehrmals, etwa für jede Ansicht anders.
- Die Strichstärke ist eine Zahl in denselben Einheiten wie die Punkte und
  wächst mit der Kamera.

=== Zustand und Schritte

Drei Schlüssel versteht `model` selbst: `camera`, `view` und `visible`, die
Namen der sichtbaren Schilder oder `"all"`. Alles andere erfindest du in
`state`. `steps` nennt zu einem Schritt, was sich ändert; wohin die Kamera fährt
und wie übergeblendet wird, macht das Paket. Ein Klick auf das Modell schaltet
die Ansicht von Hand um, `toggle: false` stellt das ab.

=== Bewegung

`motion` ist JavaScript, am besten in einer eigenen Datei und mit `read`
gelesen. Es gibt bis zu vier Funktionen zurück:

#table(
  columns: (auto, 1fr),
  [`start(s)`], [Anfangswerte in `m.run` legen. `s` ist der Zustand.],
  [`step(dt, s)`], [`dt` Sekunden sind vergangen.],
  [`draw(s)`], [Formen an ihren Platz stellen.],
  [`change(s, alt)`], [Ein Schritt hat den eigenen Zustand geändert.],
)

Und es arbeitet mit `m`. Winkel stehen im Bogenmaß und laufen gegen den
Uhrzeigersinn:

#table(
  columns: (auto, 1fr),
  [`m.move(g, x, y)`], [Gruppe verschieben.],
  [`m.turn(g, w, x, y)`], [Gruppe um den Punkt drehen.],
  [`m.place(g, ..)`], [Mehrere Matrizen nacheinander, die letzte zuerst:
    `m.shift`, `m.rotate`, `m.scale`, `m.skew`.],
  [`m.fade(g, o)`], [Deckkraft von 0 bis 1. Ein drittes Argument beschränkt sie
    auf eine Ansicht.],
  [`m.outline(g, punkte)`], [Neuer Umriss, als flache Liste `[x, y, x, y, ..]`.],
  [`m.dash(g, muster, versatz)`], [Wandernde Striche, für Riemen und
    Strömungen.],
  [`m.aim(schild, x, y)`], [Wohin ein Schild zeigt.],
  [`m.run`, `m.time`, `m.data`], [Deine Laufgrößen, die Sekunden seit Beginn,
    und was du als `data:` mitgibst.],
  [`m.points(g)`, `m.length(g)`, `m.has(g)`], [Punkte und Umfang der ersten Form
    einer Gruppe, und ob es die Gruppe gibt.],
)

Wirft eine der Funktionen einen Fehler, steht er einmal in der Konsole und nur
sie fällt aus; Kamera und Ansichten laufen weiter.

=== Über mehrere Folien

Steht dasselbe Modell auf der nächsten Folie, läuft es dort weiter, wo es eben
stand, und die Kamera fährt von dort los. Dafür müssen beide denselben `key`
tragen; ohne Angabe ist das ihr Name. Am ruhigsten sieht das mit
`transition: "fade"` aus. `m.run` reist dabei als JSON mit: Zahlen, Texte und
Listen ja, Funktionen nein.

Ist der Kasten auf der zweiten Folie niedriger, würde das Bild am Rand
abgeschnitten, solange es noch groß ist. `frame` gibt ihm dafür Platz:
`height: 284pt, frame: 345pt`.

=== Auf Papier

Dort steht ein Standbild aus denselben Formen, in der Ausgangslage. Mit `still`
sagst du, was es statt dessen zeigt: `camera`, `view`, `visible` und `pose`, eine
Funktion, die die Formen bekommt und die zu zeichnenden zurückgibt. Eine Form
darf dabei `opacity` tragen. Dasselbe Bild zeigt die Übersicht. Für sich allein,
etwa auf der Titelfolie, gibt es das Standbild als `model-still`.

Unter `prefers-reduced-motion` springt die Kamera, statt zu fahren. Ob auch das
Gerät stillsteht, entscheidet dein `step` an `m.reduced`.

#warning[
  Beschriftungen im Modell setzt der Browser, nicht Typst. Sie sind reiner Text
  in der Schrift der Folie, und die muss auf dem Rechner liegen, der vorführt.
  Mit `css` gibst du eine `@font-face`-Regel mit.
]

`examples/energy-converters.typ` ist ein ganzer Vortrag damit: drei Maschinen,
vierzehn Folien.

= GeoGebra

Die Konstruktion baut GeoGebra, die Dramaturgie kommt aus den Folien. Auf jedem
Schritt können Aufträge liegen: Werte setzen, Objekte zeigen oder verbergen,
Farben ändern, den Ausschnitt verschieben, eine Bewegung anstoßen.

== Schnellstart

`geogebra()` setzt das Applet auf die Folie; die Befehle stehen im selben
Folienrumpf und geben selbst nichts aus.

#show-code[```typ
#import "@preview/typstage:0.7.0": *

#presentation(
  slide([Ferngesteuert], {
    geogebra(app: "classic", perspective: "G", height: 240pt,
             link: "https://www.geogebra.org/calculator")
    ggb-run("a=1", "f(x)=a*x^2")
    ggb-set((a: 3), at: 2)
  }),
)
```]

Die Parabel steht von Anfang an da; auf Schritt 2 wird `a` auf 3 gesetzt und
sie zieht sich zusammen.

`at` ist bei allen Befehlen ein Schrittwähler wie bei `anim`: `2`, `"1-2"`,
`"2,4"`, `"-2"`. Vorgabe ist `"1-"` -- die meisten Aufträge richten die
Konstruktion beim Betreten der Folie ein. Der Applet-Rahmen selbst verbraucht
keinen Schritt.

== Welches Applet gemeint ist

Ein einzelnes Applet finden die Befehle von selbst, gleich ob sie im Quelltext
darüber oder darunter stehen. Zwei Applets auf einer Folie brauchen Namen, die
Befehle brauchen `target`. Der Name ist eine Zeichenkette oder eine Marke:

#show-code[```typ
#geogebra(<links>, height: 200pt)
#geogebra(<rechts>, height: 200pt)
#ggb-run("A=(0,0)", target: <links>)
#ggb-run("B=(1,1)", target: "rechts")
```]

Fehlt `target` bei mehreren Applets -- oder steht gar keines auf der Folie --,
bricht der Bau ab:

#show-code[```
error: panicked with: typstage: 2 applets on this slide
(links, rechts) — say which one is meant, e.g. target: "links".
```]

== Die Konstruktion aufbauen

`ggb-run` nimmt beliebig viele GeoGebra-Befehle und gibt sie einzeln an
`evalCommand` weiter. Die Reihenfolge zählt: was gebraucht wird, muss vorher
entstanden sein.

// check: folie drin=applet
#show-code[```typ
#ggb-run(at: "1-",
         "k: x^2+y^2=4", "t=Slider(0,6.283,0.01)",
         "P=(2cos(t),2sin(t))", "s=Segment((0,0),P)")
```]

#warning[
  GeoGebras Skriptbefehle -- `SetColor`, `SetValue`, `SetVisibleInView` und
  Verwandte -- nimmt `evalCommand` *nicht* an; in `ggb-run` blieben sie
  wirkungslos. Dafür gibt es `ggb-set`, `ggb-style`, `ggb-show` und
  `ggb-hide`: sie greifen zur JavaScript-Schnittstelle, die das kann.
]

Was GeoGebra ablehnt, landet in der Konsole des Browsers.

Beim Betreten der Folie und beim Zurückblättern beginnt das Applet von vorn.
Befehle müssen deshalb wiederholbar sein, und die Farbe gehört gleich auf
`"1-"` -- sonst vergibt GeoGebra beim Neuaufbau die nächste Farbe seiner
Palette.

// check: folie drin=applet
#show-code[```typ
#ggb-run("a=1", "f(x)=a*x^2", at: "1-")
#ggb-style("f", at: "1-", color: dark, thickness: 3)
```]

#info[
  Eine `.ggb`-Datei lässt sich nicht einbetten. Die Konstruktion entsteht mit
  `ggb-run` -- oder sie kommt über `material` von GeoGebra:
  `geogebra(material: "abc123xy")`.
]

== Werte, Aussehen, Ausschnitt

`ggb-set` nimmt ein Wörterbuch aus Objektname und Wert, `ggb-show` und
`ggb-hide` beliebig viele Objektnamen. Üblich ist: alles zu Beginn aufbauen,
verbergen, und Schritt für Schritt zeigen.

// check: folie drin=applet
#show-code[```typ
#ggb-hide("P", "s", "t", at: "1-")
#ggb-show("P", "s", at: 2)
#ggb-set((a: 3), at: 2)
#ggb-set((a: -2, b: 0.5), at: 3)
```]

=== Aussehen

`ggb-style` nimmt die Objektnamen und dazu, was sich ändern soll. Was nicht
genannt wird, bleibt, wie es ist.

#table(
  columns: (auto, 1fr),
  align: (left, left),
  stroke: 0.4pt + luma(75%),
  table.header([*Angabe*], [*Wirkung*]),
  [`color`], [Farbe -- eine Typst-Farbe, keine GeoGebra-Farbe],
  [`thickness`], [Strichstärke],
  [`line-style`], [Strichart als Zahl (durchgezogen, gestrichelt, gepunktet …)],
  [`filling`], [Füllung, 0 bis 1],
  [`point-size`], [Punktgröße],
  [`trace`], [Spur an oder aus],
  [`label`], [Beschriftung sichtbar oder nicht],
  [`label-mode`], [Art der Beschriftung als Zahl (Name, Wert, Beschriftung …)],
  [`fixed`], [gegen Verschieben festhalten],
  [`caption`], [eigene Beschriftung],
  [`layer`], [Ebene, also was vor was liegt],
  [`position`], [Ort als `(x, y)`],
)

`color` nimmt eine Typst-Farbe: die Konstruktion trägt damit die Farben der
Folien statt GeoGebras Palette.

// check: folie drin=applet
#show-code[```typ
#ggb-style("P", at: 2, color: accent, point-size: 6)
#ggb-style("s", at: 2, color: dark, thickness: 3)
#ggb-style("d", at: 3, color: accent, filling: 0.18, thickness: 4)
```]

=== Ausschnitt

`ggb-view` setzt den sichtbaren Bereich sowie Gitter und Achsen. `x` und `y`
wirken nur zusammen -- beide sind Paare aus kleinstem und größtem Wert.

// check: folie drin=applet
#show-code[```typ
#ggb-view(at: 2, x: (-3, 3), y: (-3, 3), grid: false)
#ggb-view(at: 3, axes: false)
```]

Ohne `ggb-view` ergibt sich der Ausschnitt aus `width` und `height`: ein
breiter Kasten zeigt mehr x-Bereich.

== Bewegung

`ggb-animate` startet GeoGebras eigene Animation. Sie läuft ohne Ende hin und
her, bis die Folie verlassen wird -- richtig für einen umlaufenden Punkt oder
einen Schieberegler. `trace` schaltet die Spur ein, `speed` regelt das Tempo,
`playing: false` hält an.

// check: folie drin=applet
#show-code[```typ
#ggb-animate("t", at: 3, speed: 1.2, trace: ("P",))
```]

`ggb-tween` geht einmal von A nach B und bleibt dort. Der Browser zählt den
Wert Bild für Bild hoch; ein Objekt, das von ihm abhängt, wächst mit -- so
zeichnet sich die Konstruktion selbst. `from` gibt den Anfangswert, `duration`
die Dauer in Millisekunden, `easing` den Verlauf (`"ease-in-out"` oder
`"linear"`). Danach sitzt der Wert auf seinem Ziel: wer zurückblättert, sieht
die fertige Zeichnung.

// check: folie drin=applet
#show-code[```typ
#ggb-run("t_1=0", "s=Segment(A,(4*t_1,0))", at: "1-")
#ggb-tween("t_1", at: 2, to: 1, duration: 700)
```]

#warning[
  `ggb-tween` braucht eine Schrittnummer, keinen Bereich: `at: 2`, nicht
  `at: "2-"`. Sonst bricht der Bau mit „`ggb-tween() needs a step number`“ ab.
  Und auf Schritt 1 wird nichts gezeichnet: beim Betreten der Folie setzt die
  Laufzeit Tweens sofort auf ihren Zielwert. Schritt 1 ist zum Aufbauen da.
]

== Auf Papier

Im PDF gibt es kein Applet. Ohne weitere Angabe steht dort ein beschrifteter
Platzhalter in der Größe des Rahmens; `link` setzt darunter einen anklickbaren
Weg zum lebenden Applet.

#show-example(
  rendered: {
    import "../src/lib.typ": geogebra
    geogebra(height: 90pt, link: "https://www.geogebra.org/calculator")
  },
  source: ```typ
  #geogebra(height: 90pt, link: "https://www.geogebra.org/calculator")
  ```,
  width: 12cm,
)

Besser ist eine eigene Zeichnung. `fallback` nimmt beliebigen Inhalt -- ein
Bild, eine Tabelle, und vor allem eine Zeichnung mit CeTZ:

// check: folie pre=cetz
#show-example(
  rendered: {
    import "../src/lib.typ": geogebra
    import "../src/lib.typ": dark
    import "@preview/cetz:0.5.2"
    geogebra(height: 120pt, link: "https://www.geogebra.org/calculator",
      fallback: cetz.canvas(length: 0.8cm, {
        import cetz.draw: *
        line((-2.6, 0), (2.6, 0), stroke: luma(70%))
        line((0, -0.4), (0, 2.6), stroke: luma(70%))
        line(..range(0, 45).map(i => (-2.2 + i * 0.1, 0.5 * calc.pow(-2.2 + i * 0.1, 2))),
             stroke: dark + 1.6pt)
      }))
  },
  source: ```typ
  #geogebra(height: 120pt, link: "https://www.geogebra.org/calculator",
    fallback: cetz.canvas(length: 0.8cm, {
      import cetz.draw: *
      line((-2.6, 0), (2.6, 0), stroke: luma(70%))
      line((0, -0.4), (0, 2.6), stroke: luma(70%))
      line(..range(0, 45).map(i => (-2.2 + i * 0.1, 0.5 * calc.pow(-2.2 + i * 0.1, 2))),
           stroke: dark + 1.6pt)
    }))
  ```,
  width: 12cm,
)

`fallback` und `link` wirken nur im PDF; im Browser steht dort das Applet.

== Aussehen des Applets

Vorgabe ist `seamless: true`: das Applet trägt keinen eigenen Rahmen und seine
Zeichenfläche bekommt die Farbe der Folie. `background` bestimmt diese Farbe.
`auto` nimmt das Papierweiß der Präsentation -- auf einer getönten Folie ist es
zu ändern.

#show-code[```typ
#geogebra(height: 240pt, background: rgb("#f4f1ea"))
#geogebra(height: 240pt, seamless: false)   // mit GeoGebras eigenem Rahmen
```]

#warning[
  Der Ausschnitt lässt sich mit der Hand nicht verschieben. Wer im Vortrag
  danebengreift, schöbe sonst die ganze Ebene weg. `pan: true` gibt Verschieben
  und Zoomen zurück; Punkte und Schieber lassen sich in beiden Fällen ziehen.
]

`font-size` ist die Schrift des Applets, gezählt in Punkten der Folie; sie
wächst also mit der Folie mit. Vorgabe ist 17.

#warning[
  GeoGebra rastet die Schriftgröße in Stufen ein: benachbarte Werte fallen oft
  auf dieselbe Höhe zusammen. Ein Zwischenwert gibt nicht unbedingt einen
  Zwischenschritt.
]

#show-code[```typ
#geogebra(height: 240pt, font-size: 22)      // größere Achsenzahlen
#geogebra(height: 240pt, pan: true)          // Ausschnitt von Hand
```]

`grid` und `axes` lassen GeoGebras Vorgabe stehen, solange sie `auto` sind,
und erzwingen sonst das eine oder andere. `perspective: "G"` zeigt nur die
Grafik-Ansicht, `app` wählt die GeoGebra-App (Vorgabe `"classic"`), `language`
die Sprache der Oberfläche, `animation-button` blendet GeoGebras Abspielknopf
ein.

=== Größe

`width` und `height` geben die Größe in den Maßen der Folie, nicht in
Bildschirmpunkten. Welcher Ausschnitt zu sehen ist, hängt am Bereich: den setzt
das Applet einmal aus den Punktmaßen des Kastens, danach gilt `ggb-view`. Eine
Größenänderung lässt ihn stehen.

#tip[
  Zwei Applets nebeneinander stehen am besten in einem `grid`, jedes mit
  `width: 100%` und eigener Höhe.
]

== Aus der Sprecheransicht

Das Sprecherfenster führt von jedem Applet eine eigene Kopie. `m` schaltet den
Zeiger vom Stift auf die Einbettung um; von da an bedient der Vortragende das
lebende Applet, und die Kopie auf der Leinwand zieht nach.

Hinüber geht nur, was eine Hand bewegt: ein Punkt als seine Koordinaten, ein
Schieber als sein Wert -- was daraus folgt, rechnet die andere Kopie selbst
aus. Wird etwas angelegt, gelöscht oder umbenannt, geht die ganze Konstruktion
hinüber. Eine Animation läuft auf beiden Seiten und schickt nichts.

#warning[
  Ein Schrittwechsel setzt beide Kopien zurück und spielt die Aufträge der
  Folie erneut. Eine Änderung von Hand lebt also nur so lange wie der Schritt.
  Soll eine Position bleiben, gehört sie mit `ggb-set` ins Deck.
]

=== Die Tastatur

Ein Klick gibt dem Applet den Fokus: von da an landet jede Taste darin, bis auf
die Tasten des Vortrags, die aus dem Rahmen zurückgereicht werden (siehe „Ein
Rahmen, der den Fokus hat").

#tip[
  Was sich nicht bewegen soll, gehört festgehalten. `ggb-style("A", "B",
  fixed: true)` nagelt die Punkte fest, die eine Konstruktion nur aufspannen.
  Sonst greift eine Hand im Vortrag leicht den Falschen -- beim Satz des Thales
  etwa den Durchmesser statt des Punktes auf dem Halbkreis.
]

`Point(k)` ist ein Punkt auf der Bahn, den eine Hand nehmen kann; `Point(k,
0.3)` liegt fest und lässt sich nicht ziehen. Wo er starten soll, sagt
`position:`.

`examples/geogebra-sprecher.typ` zeigt beides: Thales mit einem Punkt auf dem
Halbkreis, und eine Parabel mit zwei Schiebern.

== Wessen Applet das ist

Dieses Paket schickt GeoGebra nicht mit. Es setzt einen Rahmen auf die Folie;
was darin läuft, holt der Browser von `codebase`, ab Werk
`https://www.geogebra.org/apps/`. Daraus folgen drei Dinge:

+ *Ohne Netz bleibt der Rahmen leer.* Wer offline vorführt, legt GeoGebras
  Dateien daneben und zeigt mit `codebase` darauf. In dem Ordner liegen
  `deployggb.js` und das Modul unter `HTML5/5.0/web3d/`, beides aus GeoGebras
  Paket zum Selbsthosten. `deployggb.js` allein genügt nicht: Das Modul kommt
  aus demselben Ordner und nicht aus dem Netz.
+ *Das Applet steht unter GeoGebras Bedingungen*, nicht unter der MIT-Lizenz
  dieses Pakets. Für eine kommerzielle Verwendung sind sie zu lesen.
+ *Der Browser des Zuschauers spricht mit `geogebra.org`.* Wo das nicht
  erwünscht ist -- eine Klasse ohne Netz, ein Vortrag hinter einer Firewall,
  eine Datenschutzauflage --, lässt sich das mit `codebase` umlenken.

= Desmos

Derselbe Weg wie bei GeoGebra, ein anderer Rechner. Alles, was das vorige
Kapitel über die Brücke sagt -- Schrittwähler, Zielwahl, Wiederholbarkeit --
gilt hier unverändert; dieses Kapitel nennt nur, was anders ist.

Der Unterschied im Kern ist die Sprache: GeoGebra nimmt Befehle, Desmos nimmt
*Ausdrücke*. Jeder trägt eine `id`, und dieselbe `id` noch einmal ersetzt den
Ausdruck, statt einen zweiten anzulegen. So bewegt sich eine Kurve über die
Schritte.

== Der Schlüssel

`api-key` ist Pflicht. Desmos gibt sein Skript nur gegen einen Schlüssel
heraus -- ohne einen antwortet der Server mit 403, und der Rahmen bliebe leer.

Zum Ausprobieren gibt es `demo-key`, den Desmos in seiner eigenen
Dokumentation dafür nennt. Er funktioniert, aber das geladene Skript sagt bei
jedem Aufruf in der Konsole des Browsers, woran man ist:

#show-code[```
This page is using the Desmos API with a trial key suitable for prototyping,
not for commercial use.
```]

#warning[
  Wer damit vorträgt, arbeitet außerhalb dessen, wofür der Schlüssel gedacht
  ist. Einen eigenen gibt es über #link("https://www.desmos.com/my-api"). Und
  er steht im Klartext in der HTML-Datei -- ein Deck, das man weitergibt oder
  ins Netz stellt, gibt ihn mit.
]

== Schnellstart

// check: dokument
#show-code[```typ
#import "@preview/typstage:0.7.0": *

#presentation(
  slide([Eine Parabel], {
    desmos(api-key: demo-key, height: 300pt,
           expressions: (a: "a=1", kurve: "y=a x^2"),
           bounds: (-5, 5, -2, 12))
    dsm-set(("gerade": "y=2x"), at: 2)
  }),
)
```]

`expressions` ist das Startbild, `bounds` der Ausschnitt als
`(links, rechts, unten, oben)`. Auf Schritt 2 kommt eine Gerade dazu.

Ein Ausdruck mit `=` ist ein Regler, einer ohne eine Kurve; das entscheidet
Desmos und nicht dieses Paket.

== Zeigen, verbergen, entfernen

// check: folie drin=rechner
#show-code[```typ
#dsm-hide("gerade", at: 3)
#dsm-show("gerade", at: 4)
#dsm-remove("gerade", at: 5)
```]

Der Unterschied ist wichtiger, als er aussieht: Ein verborgener Ausdruck
bleibt im Rechner und rechnet weiter mit -- was von ihm abhängt, gilt
weiterhin. Ein entfernter ist fort, und alles, was ihn nennt, geht mit ihm.

== Aussehen und Ausschnitt

`dsm-style` nimmt Desmos' eigene Schlüssel. `color` nimmt eine Typst-Farbe,
damit die Kurve die Palette der Folie tragen kann.

// check: folie drin=rechner
#show-code[```typ
#dsm-style("kurve", color: rgb("#eb5e28"), line-width: 3, at: 2)
#dsm-view(bounds: (-2, 2, -1, 4), at: 3)
```]

`dsm-view` verschiebt den Ausschnitt und schaltet Gitter, Achsen und
Achsenzahlen. Was `desmos()` beim Aufbau bekommt, gilt für den Anfang; was
`dsm-view` schickt, gilt ab seinem Schritt.

== Bewegung

Zwei Wege, und sie tun Verschiedenes.

`dsm-animate` schaltet Desmos' eigene Regleranimation an. Sie läuft mit
Desmos' Geschwindigkeit und ohne Ziel, hin und her, bis jemand sie anhält --
richtig für ein Bild, das atmen soll.

`dsm-tween` zieht einen Regler von einer Zahl zur anderen und lässt ihn dort
stehen -- richtig für einen Schritt, der etwas zeigt.

// check: folie drin=rechner
#show-code[```typ
#dsm-tween("a", to: 3.0, at: 2, duration: 900)
#dsm-animate("b", at: 4, min: -3, max: 3, step: 0.1)
```]

#warning[
  `at` ist bei `dsm-tween` eine *Schrittnummer*, kein Wähler, und das ist
  Absicht. Die Bewegung liegt auf genau diesem Schritt; ab dem nächsten setzt
  der Befehl den Endwert einfach. Stünde sie auf „ab Schritt 2", liefe sie bei
  jedem Weiterblättern der Folie neu an -- gemessen sprang der Regler von 3
  auf 0,75 zurück und wuchs erneut.
]

== Auf Papier

Wie beim Applet nebenan: Der Rechner lebt nur im HTML. Im PDF steht, was
`fallback` sagt, und ohne `fallback` bleibt der Platz leer. Ein Bild des
fertigen Graphen ist dort meist die bessere Auskunft als ein leerer Kasten.

== Wessen Rechner das ist

Der Rahmen holt Desmos von `desmos.com`, sobald die Folie gezeigt wird. Ohne
Netz bleibt er leer, der Browser des Zuschauers spricht mit diesem Rechner,
und was darin läuft, steht unter Desmos' Bedingungen und nicht unter der
MIT-Lizenz dieses Pakets. Das PDF holt nichts.

Ein Deck, das `desmos` nie ruft, trägt von alldem nichts: Bootskript und
Rahmendokument stehen hinter dem Aufruf.

= Eine Rechnung entwickeln

Bei einer Kette von Zwischenschritten ist die entscheidende Frage, *welches
Zeichen wohin gewandert ist*. Genau das leistet `morph`: dasselbe Objekt
zweimal, und es fliegt von seinem alten Platz an seinen neuen.

== Ein Name, zwei Folien

Mehr als ein gemeinsamer Name ist nicht nötig. Das Ding erscheint dann nicht
woanders neu, sondern fliegt hinüber und nimmt die neue Größe und Gestalt an:

#show-code[```typ
== Der Satz des Pythagoras

#align(center, morph(<pythagoras>, $a^2 + b^2$))

==

#place(center + horizon,
       morph(<pythagoras>, text(size: 2.6em)[$a^2 + b^2 = c^2$]))
```]

Der Name ist eine Zeichenkette oder eine Marke: `morph("pythagoras", …)` und
`morph(<pythagoras>, …)` bedeuten dasselbe. Ein Morph ohne `at` verbraucht keinen
Schritt und steht von Anfang an auf seiner Folie. Auf Papier bleibt nur sein Inhalt.

== Und auf einer Folie

Der Flug findet zwischen zwei Schritten statt -- auch zwischen zwei Schritten
derselben Folie. Zwei Aufrufe desselben Namens mit Bereichen, die sich nicht
überschneiden:

#show-code[```typ
== Quadratische Ergänzung

#statement[#morph(<sq>, $ x^2 + 6 x $, at: "1")]
#statement[#morph(<sq>, $ (x + 3)^2 - 9 $, at: "2-")]
```]

Den zweiten Schritt gibt der Folie der zweite Aufruf: mit einem `at` hinter
Schritt eins zählt ein Morph wie ein `anim`. Und der Name muss auf der Folie
davor frei sein, sonst ginge der Flug zwischen den Folien verloren; das Paket
sagt es beim Übersetzen. Eine Kette zählt dabei als eine: steht ein Morph des
Namens ab Schritt eins, landet der Flug über den Folienrand dort, und die
späteren folgen auf ihren eigenen Schritten.

#tip[
  Zwei Fassungen an derselben Stelle fliegen null Punkte weit, und man sieht
  nur die Zeichen sich umordnen. Wer die Bewegung sehen will, setzt die beiden
  Fassungen untereinander.
]

== Zwei Abkürzungen für den häufigsten Fall

`alternatives(morph: true)` lässt seine Fassungen ineinander fliegen, statt sie
zu ersetzen. Sie stehen alle an derselben Stelle: was man sieht, ist die
Umformung an Ort und Stelle.

#show-code[```typ
#alternatives(morph: true,
  $ (a + b)^2 $,
  $ (a + b)(a + b) $,
  $ a^2 + 2 a b + b^2 $,
)
```]

`stagger(morph: true)` ist der nützlichere Fall: die Kette, bei der jede Zeile
stehen bleibt. Die neue Zeile wächst aus der Zeile darüber, und die darüber
bleibt stehen. Zurückgeblättert geht derselbe Weg rückwärts: Die letzte Zeile
fliegt in die zurück, aus der sie hervorgegangen ist, statt auszublenden:

#show-code[```typ
#stagger(morph: true, spacing: 14pt,
  $ x^2 + 6 x + 2 = 0 $,
  $ (x + 3)^2 - 7 = 0 $,
  $ x = -3 plus.minus sqrt(7) $,
)
```]

Beide nehmen statt `true` auch einen Namen. Nötig ist er nur, wenn der Flug
über den Folienrand hinaus weitergehen soll.

#warning[
  Ein Morph blendet nicht ein. `enter:` und `easing:` weisen beide deshalb
  zurück, statt sie stillschweigend fallenzulassen; `stagger` zusätzlich
  `dim:`, das `alternatives` gar nicht kennt. Gelesen wird `duration:`, und
  das ist die Dauer des Fluges.
]

== Eine Umformungskette

Eine Rechnung über mehrere Folien folgt einem einfachen Muster: *eine Folie je
Zwischenschritt*, auf jeder derselbe Morph-Name, und darunter ein Satz, der
sagt, was gerade geschehen ist. Ein kleiner Helfer nimmt den immer gleichen
Aufbau auf:

#show-code[```typ
#let umform-dauer = 1500

#let umformung(gleichung, erklaerung) = {
  block(width: 100%, align(center, text(size: 1.9em, gleichung)))
  v(18pt)
  anim(block(width: 100%, align(center, text(size: 0.92em, erklaerung))),
       at: 2, enter: "fade-up")
}
```]

Damit besteht jede Folie der Kette aus zwei Zeilen:

// check: folgen davor
#show-code[```typ
== Die Regel am Term -- Schritt 1 von 3
#umformung(
  morph(<term>, $f(x) = 3 x^4$, duration: umform-dauer),
  [Ein Faktor $3$ und ein Exponent $4$ -- die Potenzregel behandelt
   die beiden verschieden.])

== Die Regel am Term -- Schritt 2 von 3
#umformung(
  morph(<term>, $f'(x) = 4 dot 3 x^(4 - 1)$, duration: umform-dauer),
  [Der Exponent tritt vorn als Faktor auf -- und bleibt zugleich oben
   stehen, wo nun eins abgezogen wird.])

== Die Regel am Term -- Schritt 3 von 3
#umformung(
  morph(<term>, $f'(x) = 12 x^3$, duration: umform-dauer),
  [Erst jetzt vorn ausgerechnet: $4 dot 3 = 12$.])
```]

Zweierlei ist Absicht. Die *Dauer* von 1500 ms ist länger als eine gewöhnliche
Einblendung: man soll dem einzelnen Zeichen folgen können. Und die *Erklärung
steht auf Schritt 2* -- erst fliegt der Term, dann kommt der Satz dazu.

Auf dem Papier setzt jede Folie ihre eigene Fassung -- die Kette wird zur
Rechnung, Zeile für Zeile:

#show-example(
  rendered: {
    import "../src/lib.typ": *
    let zeile(gleichung, erklaerung) = {
      block(width: 100%, align(center, text(size: 1.5em, gleichung)))
      v(6pt)
      block(width: 100%, align(center,
            text(size: 0.85em, fill: muted, erklaerung)))
      v(10pt)
    }
    zeile(morph(<term>, $f(x) = 3 x^4$), [Ein Faktor und ein Exponent.])
    zeile(morph(<term>, $f'(x) = 4 dot 3 x^(4 - 1)$),
          [Der Exponent tritt vorn als Faktor auf.])
    zeile(morph(<term>, $f'(x) = 12 x^3$), [Zum Schluss ausgerechnet.])
  },
  source: ```typ
  // drei aufeinanderfolgende Folien, wie sie im Foliensatz stehen
  #morph(<term>, $f(x) = 3 x^4$)
  #morph(<term>, $f'(x) = 4 dot 3 x^(4 - 1)$)
  #morph(<term>, $f'(x) = 12 x^3$)
  ```,
  width: 12cm,
)

#tip[
  Die Folientitel der Kette durchzunummerieren ("Schritt 2 von 3") kostet
  nichts und hilft im Unterricht sofort: Der Fortschrittsbalken zählt Folien,
  nicht Zwischenschritte einer Rechnung.
]

Über die Höhenlage entscheidet die Quellreihenfolge, im Stillstand wie im Flug:
Was nach dem `morph` notiert ist, liegt darüber, was davor steht, darunter.

== Wenn die Zeichen falsch fliegen: pin

Die Paarung sucht zu jedem Zeichen der alten Folie das passende der neuen --
zuerst nach der *Form*, und wo das nicht reicht, nach Nähe. Das versagt, sobald
zwei gleiche Zeichen die Plätze tauschen sollen: In $f'(x) = 12 x^3 - 10 x + 2$
kann die Form nicht wissen, welche $2$ die aus $2 x$ war.

`pin` gibt einem Stück innerhalb des Morphs einen eigenen Namen. Gleiche Namen
finden zueinander, bevor die Form befragt wird.

#show-code(```typ
== Die Regel am Term -- Schritt 1 von 2
#morph(<term>, $f(x) = #pin(<faktor>)[3] x^#pin(<hoch>)[4]$)

== Die Regel am Term -- Schritt 2 von 2
#morph(<term>, $f'(x) = #pin(<hoch>)[4] dot #pin(<faktor>)[3] x^3$)
```)

#show-example(
  rendered: {
    import "../src/lib.typ": *
    align(center, {
      block(morph(<term>, text(size: 1.5em,
        $f(x) = #pin(<faktor>)[3] x^#pin(<hoch>)[4]$)))
      v(10pt)
      block(morph(<term>, text(size: 1.5em,
        $f'(x) = #pin(<hoch>)[4] dot #pin(<faktor>)[3] x^3$)))
    })
  },
  source: ```typ
  #morph(<term>, $f(x) = #pin(<faktor>)[3] x^#pin(<hoch>)[4]$)
  #morph(<term>, $f'(x) = #pin(<hoch>)[4] dot #pin(<faktor>)[3] x^3$)
  ```,
  width: 12cm,
)

Ein Pin ohne Gegenstück fällt geräuschlos in den Formabgleich zurück und kostet
nichts, wo er nicht gebraucht wird. Nötig ist er, wenn ein Zeichen beim
Blättern stehen bleibt oder sichtbar an die falsche Stelle fliegt.

#tip[
  In langen Ketten lohnt es, jedem wandernden Zeichen von vornherein einen Pin
  zu geben und die Namen über alle Folien der Kette durchzuhalten.
]

== Wo der Magic Move aufhört

Drei Grenzen sind zu kennen.

*Es fliegt nur von einem Schritt zum nächsten* -- innerhalb einer Folie oder zur
unmittelbar nächsten oder vorigen. Sprünge (`o`, `Pos 1`, `Ende`, die
Adresszeile) setzen das Ziel ohne Bewegung. Ein Name auf Folie 3 und derselbe
auf Folie 7 tun nichts.

*Zwei gleiche Namen auf der Zielfolie teilen sich dieselbe Quelle.* Beide
starten am selben Ort, das Zeichen spaltet sich sichtbar. Auf der Quellfolie
zählt bei gleichem Namen dagegen nur der letzte.

*Nicht alles ist Schrift.* Wie gepaart wird, sagt `match`:

#table(
  columns: (auto, 1fr),
  inset: 6pt,
  stroke: (x, y) => if y == 0 { (bottom: 0.6pt) } else { (bottom: 0.3pt + luma(80%)) },
  table.header([`match`], [Bedeutung]),
  [`"auto"`],
  [Zeichenweise, sofern beide Seiten Zeichen enthalten und keine von beiden
   mehr als 120; sonst als ein Block. Die Vorgabe.],
  [`"glyph"`],
  [Immer zeichenweise, auch bei vielen Zeichen.],
  [`"block"`],
  [Immer als ein Rechteck: Das ganze Objekt wandert und wird dabei verzerrt.
   Das Richtige für Bilder, Zeichnungen und alles, was keine Schrift ist.],
)

Die Grenze von 120 Zeichen ist eine Frage des Aussehens und der Kosten: Jedes
Zeichen kostet zwei Geister, und eine sehr lange Formel, Zeichen für Zeichen
umgelegt, wirkt als Schwarm und nicht als Bewegung. Gemessen in Chrome auf
einer Bühne von 1600 px: 51 Zeichen fliegen ohne ein ausgefallenes Bild, bei
121 Zeichen fällt eines aus, bei 261 stockt der Flug um 117 ms. Ein Deck mit
langen Formeln setzt die Grenze selbst:

#show-code[```typ
#show: presentation.with(morph: (glyph-limit: 400))
```]

*Was einen Namen trägt, reist immer.* Ein `pin` ist die ausdrückliche Ansage,
dass zwei Stücke zusammengehören, und die gilt auch über der Grenze: Dort
fliegen die benannten Stücke, und der Rest wechselt an Ort und Stelle.

Ein `pin` darf dabei mehrere Zeichen fassen -- `#pin(<s>, $sum_(i=1)^n$)` --,
und sie reisen gemeinsam: Jedes Zeichen der Gruppe findet sein Gegenstück in
der Gruppe drüben, Summenzeichen zu Summenzeichen und Grenze zu Grenze.
Solange die Gruppe drüben gleich angeordnet ist, ziehen sie als ein Stück;
steht sie anders, geht jedes Zeichen an seinen eigenen neuen Platz.

`duration` gibt die Dauer des Fluges in Millisekunden an (Vorgabe 900). Der
Wert der Zielfolie gilt, sonst der der Quelle, sonst `duration` der
Präsentation.

== Wie die Folie selbst wechselt

`transition` bestimmt, wie eine Folie hereinkommt. Die Präsentation setzt die
Vorgabe für alle, eine einzelne Folie darf davon abweichen:

#show-code[```typ
#show: presentation.with(transition: "slide", transition-duration: 420)

== Diese eine anders
#transition("cover", from: "bottom")

```]

In einem Deck aus `slide()` steht dasselbe als Angabe daran:
`transition: (kind: "cover", from: "bottom")`.

#table(
  columns: (auto, auto, 1fr),
  inset: 6pt,
  stroke: (x, y) => if y == 0 { (bottom: 0.6pt) } else { (bottom: 0.3pt + luma(80%)) },
  table.header([Art], [Angaben], [Was geschieht]),
  [`"none"`], [--], [Harter Schnitt.],
  [`"fade"`], [--], [Überblendung, nichts bewegt sich.],
  [`"slide"`], [`from`],
  [Die neue Folie rückt ein kurzes Stück heran und blendet dabei auf, die alte
   weicht in die Gegenrichtung.],
  [`"push"`], [`from`], [Die neue schiebt die alte über den Rand hinaus.],
  [`"cover"`], [`from`], [Die neue legt sich über die alte, die liegen bleibt.],
  [`"uncover"`], [`from`], [Die alte zieht fort und gibt die neue frei.],
  [`"zoom"`], [`direction`],
  [`"in"` lässt die neue nach vorn wachsen, `"out"` die alte nach hinten
   treten.],
  [`"blur"`], [--], [Unscharf hinüber.],
  [`"iris"`], [`direction`],
  [Eine runde Blende: `"open"` öffnet die neue Folie auf, `"close"` schließt
   die alte über ihr zu.],
  [`"wipe"`], [`direction`, `from`],
  [Dasselbe als gerade Kante; `from` nennt die Kante, an der sie beginnt.],
  [`"flip"`], [`axis`], [Umschlagen im Raum, wie ein gewendetes Blatt.],
  [`"cube"`], [`axis`],
  [Wie `flip`, aber als zwei Seiten eines Würfels, der sich weiterdreht.],
)

`from` ist `"right"` (Vorgabe), `"left"`, `"top"` oder `"bottom"`. `direction`
ist `"in"`/`"out"` bei `"zoom"` und `"open"`/`"close"` bei `"iris"` und
`"wipe"`, jeweils der erste Wert als Vorgabe. `axis` ist `"y"` (Vorgabe,
Drehung um die Senkrechte) oder `"x"`. `transition-duration` gilt für alle
Übergänge (Vorgabe 420 ms).

Drei Dinge sind daran nicht selbstverständlich.

*Der Übergang gehört der Grenze zwischen zwei Folien, nicht der
Blätterrichtung.* Maßgeblich ist die Angabe der späteren der beiden Folien.

*Rückwärts läuft er als echte Umkehrung.* Was hinausgeschoben wurde, kommt von
derselben Seite zurück; was sich zugezogen hat, öffnet sich wieder.

*Trifft ein Morph auf die Folie, überblendet sie.* Fliegt zwischen zwei Folien
etwas, weicht der eingestellte Übergang einer schlichten Überblendung. Für eine
Umformungskette heißt das: nichts eigens abschalten.

#warning[
  `#transition("iirs")` und `presentation(transition: "iirs")` brechen ab und
  zählen die gültigen Namen auf. `slide(transition: (kind: "iirs"))` nicht --
  dort geht das Wörterbuch ungeprüft durch, und der Tippfehler fällt erst auf,
  wenn nichts geschieht.
]

== Mitten in der Bewegung

Eine Aufdeckung dauert eine halbe Sekunde, ein Flug fast eine, ein
Folienwechsel eine knappe halbe. Wer zügig vorführt, drückt in dieser Zeit
schon die nächste Taste, und das darf nichts kaputt machen.

*Weiterblättern unterbricht, ohne zu springen.* Die neue Bewegung beginnt
dort, wo das Bild gerade steht, und nicht bei dem Wert, mit dem die alte
angefangen hat. Sie bekommt dafür auch nur die Zeit, die der Rest des Weges
noch wert ist -- wer bei vier Fünfteln unterbricht, sieht das letzte Fünftel
und nicht die volle Dauer noch einmal.

*Zurückblättern kehrt um.* Eine laufende Aufdeckung, ein laufender Flug und
ein laufender Folienwechsel laufen rückwärts weiter statt neu zu beginnen: Der
Geist fährt seine Bahn zurück, die Folie schiebt sich dorthin zurück, woher
sie kam. Die Zeit, die schon verstrichen ist, ist zugleich die Zeit, die der
Rückweg noch braucht.

#info[
  Unter `prefers-reduced-motion: reduce` gibt es nichts zu unterbrechen: Dort
  wechselt das Bild ohne Bewegung.
]

== Wenn der Inhalt über die Folie hinausgeht

Eine Folie ist ein Ausschnitt. Gesetzt wird der Rumpf auf ein Blatt, und
gewöhnlich sind beide gleich groß: Was auf die Folie passt, steht darauf.

Reicht der Inhalt weiter, wächst das Blatt mit ihm -- ohne dass irgendwo ein
Maß dafür stünde. Zwei Dinge lassen es wachsen:

/ Ein Fluss, der weiterläuft: Eine Rechnung, die untereinander weitergeht,
  eine Liste, die länger ist als die Folie. Das Blatt wird nach unten größer.
/ Ein `place` auf der obersten Ebene des Rumpfs: Ein Kasten mit `dx: 780pt`
  steht rechts neben der Folie. Das Blatt wird zur Seite größer.

Im Vortrag zeigt die Bühne den Ausschnitt, und die Ansicht folgt dem, was
gerade aufgedeckt wird: Solange der neue Schritt zu sehen ist, steht das Bild
still; sobald er unten aus dem Ausschnitt liefe, schwenkt die Ansicht ihm
nach. Der Kopf der Folie -- Band oder Titelzeile -- schwenkt nicht mit. Er
liegt als eigene Schicht über dem Blatt, damit der Titel stehen bleibt, wenn
die Rechnung unter ihm durchfährt.

#show-code[```typ
== Eine Rechnung, Schritt für Schritt
#stagger(dim: true)[
  $ 3x + 5 = 20 $
][
  $ 3x = 15 $
][
  $ x = 5 $
][
  // … und so weiter, über die Folie hinaus
]
```]

Auf Papier gibt es nichts zu schwenken. Dort kommt das ganze Blatt auf die
Seite, eingepasst und mittig, und darunter steht eine Zeile, die sagt, was im
Vortrag geschieht: „Blatt 1 × 1.29 Folien, im Vortrag geschwenkt". Für den
Handzettel und für `pages: "step"` gilt dasselbe -- eine Folie, die größer ist
als ihr Ausschnitt, steht auch dort vollständig in ihrem Rahmen.

#info[
  *Nur ein `place` auf der obersten Ebene zählt.* Eines in einem `box`, einer
  Rasterzelle oder in einem `anim` rechnet seinen Versatz gegen diesen
  Behälter, und von außen ist das nicht zu unterscheiden. Wer etwas neben die
  Folie stellen will, schreibt sein `place` unmittelbar in den Folienrumpf.
  Sein Anker zählt dabei mit: `place(bottom + right, dx: 20pt)` steht 20pt
  hinter der rechten unteren Ecke des Rumpfes, nicht 20pt hinter der linken
  oberen. Ein `place` ohne Anker steht an seiner Stelle im Fluss, und die ist
  von außen nicht zu erfahren; es zählt wie `top + left`.

  *Die Überlaufprüfung meldet es weiterhin.* Sie fragt, ob der Rumpf über den
  Ausschnitt hinausgeht, und das tut er hier. Sie steht per Vorgabe auf
  `overflow: "none"`; wer sie anschaltet, will genau diese Auskunft. Ist das
  Schwenken gewollt, bleibt sie aus.
]

= Den Vortrag halten

Alles, was zwischen dem Öffnen der Datei und der letzten Folie geschieht,
das zweite Fenster eingeschlossen.

== Die Tasten

Die Laufzeitumgebung zählt in *Schritten*, nicht in Folien: Eine Folie mit drei
automatischen Einblendungen hat vier Schritte, und `→` geht zum nächsten -- gleich ob der auf
derselben oder auf der nächsten Folie liegt.

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Taste*], [*Wirkung*]),
  [`→`, `Bild ab`, Leertaste], [einen Schritt weiter],
  [`←`, `Bild auf`], [einen Schritt zurück],
  [`Pos 1`], [zum ersten Schritt, ohne Bewegung],
  [`Ende`], [zum letzten Schritt, ohne Bewegung],
  [`o`], [Übersicht aller Folien ein- und ausschalten; `Esc` schließt sie],
  [`f`], [Vollbild],
  [`b`, `.`], [das Bild schwarz schalten und wieder zeigen],
  [`n`], [die Sprecheransicht in einem zweiten Fenster öffnen],
  [`⇧B`], [eine leere Tafel über die Folie legen, siehe „Die Tafel“],
  [`⇧K`], [die Klasse wählen, solange keine Sprecheransicht offen ist],
  [`1` bis `9`, `0`], [die Klassenuhr für so viele Minuten, `0` beendet sie;
    auf einer Folie mit `cue`-Gruppe rufen die Ziffern deren Punkte],
  [die Klangtasten des Decks], [spielen ihren Klang im Saal, siehe „Ein Klang
    auf einer Taste“],
  [`?`], [eine Zeile mit den wichtigsten Tasten einblenden; die Klangtasten
    des Decks nennt `?` in der Sprecheransicht],
)

Ein Klick in das linke Viertel des Fensters blättert zurück, jeder andere
vorwärts; in einem eingebetteten Element bleibt der Klick bei diesem.

In der Übersicht ist eine Kachel zweigeteilt. Die oberen zwei Drittel gehören
der Folie: ein Klick dort führt zu ihrem *ersten* Schritt. Im unteren Drittel
liegt ein Feld je Schritt -- Überfahren zeigt den Schritt in der Kachel,
Klicken springt genau dorthin. Die Marken stehen dort immer, nicht erst beim
Überfahren: wer an den Anfang der Folie will, sieht vorher, wohin er nicht
zielen darf. Eine Folie ohne Aufdecken hat nichts zu wählen und bekommt
deshalb keine Felder.

Die Adresszeile trägt den laufenden Schritt mit, `#slide-3-2` etwa den zweiten
der dritten Folie. Ein neu geladenes Fenster steht damit wieder an derselben
Stelle, und eine von Hand geänderte Nummer springt dorthin; mehr dazu unter
„Die Adresse eines Schritts“.

=== Ein Rahmen, der den Fokus hat

Wer eine Einbettung anklickt, gibt ihr den Fokus, und von da an landet jede
Taste darin. Die Tasten des Vortrags werden ihm deshalb aus dem Rahmen
zurückgereicht -- aber nur, wenn das Dokument sie nicht schon genommen hat, wenn
der Vortrag sie überhaupt benutzt und wenn nicht in ein Textfeld getippt wird.
Alles andere, `Entf` etwa, bleibt beim Rahmen.

== Auf Telefon und Tablet

Ein Tippen blättert wie ein Klick: im linken Viertel zurück, sonst vorwärts.
Ein Wisch blättert in der natürlichen Richtung: Der Finger schiebt die Folie nach links
hinaus, also kommt die nächste. Senkrechtes Wischen und zwei Finger bleiben
beim Browser -- das eine ist Rollen, das andere Zoomen.

== Die Sprecheransicht

`n` öffnet dieselbe Datei ein zweites Mal, mit `#speaker` an der Adresse: ein
Fenster für den Beamer, eines für dich. Beide reden miteinander, auch als
lokale Dateien ohne Server. Die Klasse sieht davon nur, was zur Folie gehört:
Striche, Zeigerpunkt, geschriebenen Text und die Klassenuhr.

#show-example(rendered: image("bilder/pult-de.png", width: 100%, alt: "Die Sprecheransicht am iPad quer: links die Folie, darunter Folie 1/6, der nächste Schritt und eine Tabelle, rechts die Notiz mit hervorgehobener Zeile 2, unten die Leiste."), width: 15.2cm)

- *Oben*: die Klasse, was der Beamer zeigt, die Uhrzeit.
- *Links*: die laufende Folie, auf der du auch schreibst. Darunter „Folie 1/6 ·
  Schritt 2/3“; ein Tipp darauf zeigt alle Folien. Dann, was als Nächstes kommt,
  wie lange die Stunde schon läuft und was die Notiz an Tabellen und Abbildungen
  hat.
- *Rechts*: die Notiz.
- *Unten*: die Leiste.

In der *Leiste* hat jeder Knopf seinen festen Platz. Was auf dieser Folie nicht
geht, ist blass:

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Teil der Leiste*], [*Knöpfe*]),
  [links], [Zurück, Stift, Tafel, Schwarz, Mehr],
  [Mitte], [vier Farben, Textmarker, Radierer, Rückgängig, Zeichnen einstellen],
  [rechts], [Lücke, Werte, Ergebnis, Uhr, Weiter],
)

Was mehr Platz braucht, öffnet sich als *Blatt* an der Stelle der Notiz, zum
Beispiel „Uhr“, „Werte“ oder „Mehr“. Die Folie bleibt dabei frei. Es ist immer nur ein
Blatt offen. Das Kreuz, `Esc` oder derselbe Knopf schließt es.

Im hochkanten Fenster steht die Folie oben, darunter links die Notiz und rechts der
nächste Schritt; die Leiste hat dann zwei Reihen. In einem kleinen Fenster und auf dem
Handy fehlt die Vorschau, und eine Tabelle steht bei der Notiz.

#block(breakable: false)[#warning[
  *Den Bildschirm erweitern, nicht spiegeln.* Im Browser merkt typstage nicht, ob
  dein Bildschirm gespiegelt wird; dann liest die Klasse Notiz und Lösung mit,
  solange du sie nicht mit dem Augen-Knopf über der Notiz zudeckst. Die Apps für Mac
  und iPad (#zu("Die Mac-App")) erkennen eine Spiegelung und decken beides von selbst zu; „Trotzdem
  zeigen“ gilt nur für diese eine. Eine Bildschirmfreigabe, etwa in einer
  Videokonferenz, erkennt die Mac-App nicht.
]]

=== Die Notiz lesen

Trägt die Notiz Schrittangaben (siehe „Notizen“), steht der Teil zum laufenden
Schritt groß und hinterlegt da, der Rest kleiner. Solange alles passt, steht
alles ungekürzt da. Reicht der Platz nicht, schrumpfen die übrigen Teile auf
zwei Zeilen oder eine; erst wenn auch das nicht genügt, rollt die Notiz. Ein Tipp auf eine
Zeile vergrößert sie, `↑` und `↓` gehen Zeile für Zeile, und der nächste
Schritt holt den aktuellen Teil zurück.

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Knopf über der Notiz*], [*Wirkung*]),
  [Lösung], [öffnet die Musterlösung; blass, wenn die Folie keine hat],
  [A− und A+], [die Schrift kleiner und größer, wie `-` und `+`],
  [durchgestrichenes Auge], [deckt Notiz, Tabelle, Abbildung und Lösung mit
    einem Griff zu, etwa wenn jemand ans Pult kommt],
  [zwei Pfeile], [die Notiz groß, die Folie klein: für die Vorbereitung],
)

Eine Tabelle oder Abbildung aus der Notiz steht in einem eigenen Feld unter der
Folie. Ein Tipp darauf zeigt sie groß über der Notiz, noch einer legt sie
zurück. Ein Pfeil am Rand von Notiz, Lösung oder Tabelle heißt: Dort geht es
weiter, wenn du schiebst.

Verweise in Notiz und Lösung stehen am Pult als Text da und lassen sich nicht
antippen. Ein Fehlgriff führte sonst mitten in der Stunde aus dem Vortrag.

Im Querformat ist die Naht zwischen Folie und Notiz ein Griff: nach links
gezogen gibt er der Notiz mehr Platz, nach rechts der Folie. Hochkant ziehst du
am Wort „Notiz“ nach oben. Ein Doppelklick stellt den Griff zurück. Mit der
Tastatur erreicht ihn Tab; dann schieben ihn die Pfeiltasten, mit Umschalt in
größeren Stufen, und `Eingabe` stellt ihn zurück.

=== Die Musterlösung

Hat die Folie eine Lösung (siehe „Musterlösungen“), öffnet sie der Knopf „Lösung“
über der Notiz. Er leuchtet, solange sie offen ist, und noch ein Tipp deckt sie zu;
`⇧S` tut dasselbe. Beim Blättern auf derselben Folie bleibt sie offen und hebt
die Zeile zum Schritt hervor. Von selbst zu geht sie, sobald du die Folie, das
Fenster oder die App wechselst.

Tippst du zuerst in ein Textfeld, das eine eigene Lösung hat, steht diese
obenan. Auf dem Tablet bleiben Folie und Lösung über der Bildschirmtastatur
stehen, sodass sich vergleichen lässt, was die Klasse sagt.

Auf den Beamer kommt sie nie. Es gibt keinen Knopf dafür, und das
Vortragsfenster wirft Notizen und Lösungen weg, bevor es das erste Bild zeigt.

=== Was der Beamer zeigt

Oben in der Mitte steht, was die Klasse gerade sieht: „Beamer: diese Folie“, „Beamer:
Tafel 1“, „Beamer: QR-Code“ oder „Beamer: Ergebnis“. Stimmt etwas nicht, wird daraus
ein Knopf, und ein Tipp darauf bringt es in Ordnung:

- *schwarz*, nach „Schwarz“, `b` oder `.`: Der Beamer ist dunkel, auch die
  Folie im Pult wird es. Viele Klicker haben eine Taste dafür.
- *eingefroren*, nach „Mehr → Einfrieren“ oder `e`: Der Beamer behält sein
  Bild, während du bei dir weiterblätterst.
- *nicht verbunden*: Das Vortragsfenster ist zu oder antwortet nicht. Ein Tipp
  öffnet es.

In der iPad-App steht bei abgerissener Leitung ebenfalls „nicht verbunden“. Das ist
dort ein Hinweis und kein Knopf, denn die App verbindet sich von selbst. Schreib ruhig
weiter: Das Fehlende reicht sie nach. Beende die App nur nicht, bis die Verbindung
wieder da ist.

`b` und `.` wirken auch im Vortragsfenster selbst, ohne Sprecheransicht.

#info[
  Schwarz und Einfrieren aus der Sprecheransicht enden von selbst, sobald ihr
  Fenster geschlossen wird. Bleibt es offen und trägt nur kein Deck mehr, dauert
  das bis zu einer Minute.
]

=== Zeichnen, zeigen, schreiben

Auf der laufenden Folie lässt sich zeichnen; die Striche erscheinen auf dem
Beamer und bleiben an ihrer Folie. Der Stift ist beim Öffnen gewählt.

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Knopf*], [*Wirkung*]),
  [Stift], [schreibt. Ein zweiter Druck legt ihn weg, dann zeigt die Hand (siehe
    „Der Zeiger“)],
  [Textmarker], [malt breit und durchscheinend hinter der Schrift, in Gelb, Grün,
    Rosa oder Blau. Lücken lässt er in Ruhe],
  [Radierer], [nimmt den ganzen Strich weg, den er berührt, oder nur die Stelle],
  [Rückgängig], [nimmt den letzten Strich zurück, holt auch Radiertes wieder und
    die ganze Zeichnung nach „Zeichnung leeren“],
)

Vom Textmarker und vom Radierer führt ein zweiter Druck zurück zum Stift.

- *Mit einem Eingabestift* auf dem Tablet schreibt der Stift immer, auch wenn
  „Stift“ nicht gewählt ist. Sobald er einmal aufgesetzt hat, malt der Finger
  nicht mehr, sondern zeigt und bedient. Wählst du mit dem Finger ein Werkzeug oder eine
  Farbe, malt er damit, bis der Stift wieder aufsetzt. „Finger malt“ stellt es fest ein.
- *Auf einem Textfeld oder einer Lücke* bedient ein Tipp, ein Strich schreibt.
  Die Einzelheiten stehen unter „Stift, Finger, Maus“.

Der Knopf mit den Reglern neben „Rückgängig“ öffnet das Blatt *„Zeichnen“*:

#show-example(rendered: image("bilder/farben-de.png", width: 100%, alt: "Das Pult mit dem Blatt Zeichnen: je drei Stärken für Stift und Textmarker, Radierer Ganzer Strich oder Nur die Stelle, sechs weitere Farben, Eigene Farbe, Finger malt und Zeichnung leeren. Auf der Folie liegt ein gelber Strich hinter der x-Achse."), width: 15.2cm)

- Stift und Textmarker gibt es fein, mittel und breit.
- Der Radierer nimmt „Ganzer Strich“ oder „Nur die Stelle“.
- „Zeichnung leeren“ oder `x` räumt die Folie ab, bei offener Tafel die Tafel.

Der Druck aus dem Browser nimmt die Striche mit, jede Folie in ihrem letzten
Zustand. Das PDF aus Typst bleibt der saubere Foliensatz, solange es keine
`annotations` bekommt.

=== Stiftfarben

Vier Farben stehen in der Leiste und passen sich der Folie an: auf hellem Grund
Schwarz, Rot, Blau und Grün, auf dunklem Weiß und drei helle Töne. Fertige Striche
behalten ihre Farbe. `c` geht reihum. Ist der Textmarker gewählt, stehen dort seine
vier Farben.

*Während der Stunde* holst du eine andere im Blatt „Zeichnen“:

- Sechs weitere Farben, die auf der Folie gut zu lesen sind. Sie passen sich hellem
  und dunklem Grund an wie die festen vier.
- *„Eigene Farbe …“* öffnet den Farbwähler des Geräts. Diese Farbe bleibt genau
  so. Ist sie auf der Folie kaum zu sehen, sagt das Pult es.

Die gewählte Farbe steht dann auf dem vierten Platz der Leiste, gilt sofort und bleibt
in diesem Deck, auch am nächsten Tag. Es gibt immer nur eine; die nächste ersetzt
sie, und „Eigene Farbe entfernen“ stellt die alte vierte wieder her.

*Im Deck* bestimmt `pen`, welche Farben in der Leiste stehen:

// check: dokument
#show-code[```typ
#show: presentation.with(speaker-view: (
  pen: (colors: (black, red, rgb("#0b6bcb"), rgb("#b5179e"))),
))
```]

Es sind Typst-Farben, keine Zeichenketten, und höchstens vier; was darüber hinausgeht,
bleibt weg. Sie gelten auf jeder Folie und passen sich *nicht* an: Schwarz ist auf
einer dunklen Folie nicht zu sehen, Weiß nicht auf einer hellen.

=== Mehr

„Mehr“ oder `,` öffnet das Seltene:

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Zeile*], [*Wirkung*]),
  [Einfrieren], [der Beamer behält sein Bild],
  [iPads sammeln …], [öffnet das Werteblatt; steht nur in Decks mit einer Sammlung],
  [Lücken einzeln …], [jede Lücke der Folie für sich, dazu „Alle zeigen“ und „Alle
    zudecken“],
  [Klasse …], [die Klasse wählen oder anlegen],
  [Alle Folien], [die Übersicht],
  [Stunde als PDF …], [siehe „Die Stunde als PDF“],
  [Hell / dunkel], [nur für diese Ansicht],
  [Ansicht …], [was die Ansicht zeigt, siehe „Was davon zu sehen ist“],
  [Alle Tasten …], [die Tasten, nach Gruppen],
)

Hat die Folie Video oder Audio, stehen unter ihr die Knöpfe zum Abspielen und für
zehn Sekunden vor und zurück. „…“ daneben öffnet das Blatt „Medien“ mit dem
Zeitregler.

=== Die Tasten der Sprecheransicht

`?` zeigt sie alle, nach Gruppen; das Blatt bleibt beim Blättern stehen, bis
`?`, `Esc` oder das Kreuz es wegnimmt.

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Taste*], [*Wirkung*]),
  [`←` `→`], [ein Schritt; steht ein QR-Code zum Sammeln da, nimmt der erste Druck nur
    ihn weg; `Pos1` `Ende` zum ersten oder letzten],
  [`↑` `↓`], [die vorige oder nächste Zeile der Notiz vergrößern],
  [`+` `-`], [die Größe der Notiz],
  [`⇧S`], [die Musterlösung öffnen oder zudecken],
  [`o`], [alle Folien],
  [`b` `.`], [den Beamer schwarz schalten und wieder zeigen],
  [`⇧B`], [die Tafel öffnen oder schließen],
  [`⇧K`], [die Klasse wählen],
  [`e`], [das Bild auf dem Beamer einfrieren],
  [`n`], [das Vortragsfenster nach vorn holen],
  [`1`…`9`], [so viele Minuten als Uhr auf der Folie; `0` beendet sie. Auf einer
    Folie mit Lücken deckt die Ziffer die Lücke dieser Nummer auf oder zu],
  [`t`], [das Blatt „Uhr“, Vollbild gewählt; läuft eine Uhr, beendet `t` sie],
  [`⇧T`], [dasselbe, „Auf der Folie“ gewählt],
  [`⇧←` `⇧→`], [eine Minute weniger oder mehr, während eine Uhr läuft],
  [`d`], [das Blatt „Uhr“, gleich im Feld für die Zieldauer],
  [`r`], [den Stundenzähler auf null; ein zweites `r` holt ihn zurück],
  [`m`], [zwischen Stift und Zeiger umschalten],
  [`⇧M`], [zwischen Textmarker und Stift umschalten],
  [`c`], [die nächste Farbe],
  [`z`], [Rückgängig, auch `Cmd+Z` und `Strg+Z`],
  [`x`], [die Striche dieser Folie löschen, bei offener Tafel die der Tafel; `z` holt
    sie zurück],
  [`k`], [Video und Audio pausieren oder fortsetzen],
  [`j` `l`], [zehn Sekunden zurück oder vor],
  [`,`], [„Mehr“ öffnen oder schließen],
  [`⇧L`], [hell oder dunkel, nur für diese Ansicht],
  [`f`], [Vollbild],
  [`?`], [alle Tasten, auch die Klangtasten des Decks],
  [`Esc`], [schließt, was offen ist, eines nach dem anderen: das Blatt, die große
    Abbildung, den QR-Code, die Lösung, die Tafel, die Übersicht. Beim Werteblatt geht
    erst der QR-Code weg. Schwarz und Einfrieren bleiben; die nimmt nur die eigene Taste
    oder ein Tipp oben im Kopf weg],
)

Die Foliennummer im Pult zählt jede Folie mit, auch Titel und Kapitelanfänge. Die
gedruckte Nummer auf der Folie zählt sie nicht und kann darum kleiner sein.

Im offenen Werteblatt gehören Ziffern, Komma, `-`, Eingabe, `↑` und `↓` dem Blatt,
siehe „Werte der Klasse sammeln“.

Mit `speaker-view: (shortcuts: true)` stehen alle Tasten die ganze Zeit in einer
Leiste am unteren Rand.

=== Der Zeiger

Was der Zeiger tut, ist zeigen: die Maus über die Folienkopie in der
Sprecheransicht bewegen, und an derselben Stelle der Leinwand steht ein
Leuchtpunkt. Schweben genügt -- keine Taste, kein Knopf. Der Punkt trägt die
Akzentfarbe des Decks bei 2,2 % der Folienbreite, und er reist als Bruchteil
der Bühne: das kleine Fenster vor einem und die große Leinwand dahinter sind
sich darüber einig, wo er steht.

Er geht aus, wenn man die Folienkopie verlässt, wenn das Fenster den Fokus
verliert, wenn man zum Stift greift, und beim Folienwechsel. Einen
Schrittwechsel übersteht er: wer auf einen Begriff zeigt und dabei die nächste
Zeile aufdeckt, meint weiter denselben Begriff. Loslassen parkt ihn, wo er
steht -- ein stehengelassener Punkt ist eine Absicht und kein Versehen, und
eine Handbewegung von der Bühne herunter nimmt ihn.

#info[
  Was der Punkt nicht tut, ist eine Spur ziehen. Was auf der Folie bleiben
  soll, gehört dem Stift, und der ist genau eine Taste entfernt.
]

Derselbe Modus kann ein Zweites, und das ist das Ältere: ein Druck auf einen
eingebetteten Rahmen landet drüben im Vortragsfenster, in dessen Kopie
desselben Rahmens. Druck, Zug, Loslassen und Rad reisen in Bruchteilen der
Bühne, beide Fenster treffen also dieselbe Stelle des Dokuments. Bloßes
Schweben greift *nicht* in einen Rahmen hinein -- auf etwas zeigen ist nicht
dasselbe wie es bedienen --, und der Punkt steht dabei mit auf dem Rahmen. Das
ist gewollt: die Klasse soll sehen, wo die Hand gleich ansetzt.

Wo sich das eingebettete Dokument spiegeln kann, wie ein GeoGebra-Applet, wird
das lebende vor einem bedient und die projizierte Kopie zieht nach. Über einem
solchen Rahmen bleibt der Punkt aus: er nimmt den Zeiger für sich, und die
Bühne sieht die Bewegung dann gar nicht.

=== Was die Ansicht zeigen soll

`speaker-view` bestellt ab, was in diesem Deck nicht gebraucht wird; was dort
nicht steht, bleibt an:

// check: dokument
#show-code[```typ
#show: presentation.with(speaker-view: (
  clock: false,                             // keine Klassenuhr
  target: false,                            // keine geplante Dauer
  pen: (colors: (red, green, rgb("#FF99DD"))),   // siehe „Stiftfarben“
))
```]

`tools: false` nimmt Stift, Textmarker, Tafel, Zeiger, Radierer und Farben weg; die Wiedergabe von
Video und Audio, „Schwarz“ und „Mehr“ bleiben. Was abbestellt ist, nimmt seine
Tasten mit: mit `clock: false` tun `t` und `⇧T` nichts mehr, mit `tools: false`
weder `m`, `⇧M`, `c`, `z` und `x` noch `⇧B`.

=== Was davon zu sehen ist

Was `speaker-view` abbestellt, gibt es in diesem Deck nicht. Was davon zu
sehen ist, entscheidest du selbst, am Pult: „Mehr → Ansicht …“ öffnet ein
Blatt. Darin stehen drei Voreinstellungen, ein Häkchen je Teil der Ansicht, je
*Modul*, und die Wahl „Notiz rechts“ oder „Notiz unten“:

#table(
  columns: (auto, auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Modul*], [*Kennung*], [*was dazugehört*]),
  [nächster Schritt], [`next`], [die Vorschau],
  [Notiz], [`notes`], [die Notiz mit Tabelle und Abbildung],
  [Lösungsknopf], [`solution`], [der Knopf „Lösung“; steht nur in Decks, die
    eine haben],
  [verstrichene Zeit], [`elapsed`], [„seit 12 min“ unter der Folie],
  [Folie und Schritt], [`progress`], [der Knopf „Folie 1/6 · Schritt 2/3“],
  [Zieldauer], [`target`], [„noch 33 min“ unter der Folie, wenn ein Ziel gesetzt ist],
  [Klassenuhr], [`clock`], [der Knopf „Uhr“],
  [Zeichenwerkzeuge], [`tools`], [Stift, Tafel, Textmarker, Radierer, Farben und
    Rückgängig],
  [Mediensteuerung], [`media`], [die Wiedergabe; erscheint ohnehin nur auf
    Folien mit Video oder Audio],
  [Werte der Klasse], [`values`], [„Werte“ und „Ergebnis“; geht nur in Decks, die
    eine Sammlung haben],
)

„Notiz unten“ legt die Notiz in voller Breite unter die Folie, die Vorschau daneben.
Das geht nur quer und in einem Fenster, das hoch genug ist; sonst ist der Knopf blass.

Die laufende Folie (`slide`) ist immer da. Die drei Voreinstellungen:

- *Voll* (`full`): alles, die Vorgabe.
- *Unterricht* (`lesson`): nächster Schritt, Notiz, Lösung, Klassenuhr, Zeichnen,
  Medien und Werte.
- *Schlank* (`minimal`): nächster Schritt, Notiz, Lösung und Werte.

Wer davon abweicht, hat eine eigene Ansicht. Jede Änderung wirkt sofort. Was
ausgeblendet ist, lässt seinen Platz leer, die übrigen Knöpfe rücken nicht nach.
Zurück, Schwarz, Mehr und Weiter bleiben immer. „Alles zurücksetzen“ vergisst, was
sich der Browser für das Pult gemerkt hat.

Ausblenden ist nicht Abbestellen: die Tasten bleiben. `r`, `d`, die Ziffern,
`m`, `c`, `z`, `x` und `⇧S` wirken auch, wenn ihr Teil nicht zu sehen ist. Der
Knopf „Uhr“ zeigt sich von selbst, solange eine Klassenuhr läuft.

Das Deck kann den Startwert geben -- für Browser, die sich noch nichts gemerkt
haben, etwa am Rechner im Klassenzimmer:

// check: dokument
#show-code[```typ
#show: presentation.with(speaker-view: (
  preset: "lesson",                     // "full", "lesson" oder "minimal"
  // modules: ("next", "notes", "clock"),  // oder die Module selbst nennen
))
```]

`modules` nennt die sichtbaren Module und geht `preset` vor. Ein Modul, das
dasselbe `speaker-view` abbestellt (`modules: ("clock",)` neben `clock: false`),
ist ein Fehler, ebenso ein unbekannter Name. Ein einzelnes Modul braucht das
Komma der Typst-Liste: `("notes",)`.

=== Was sich der Browser merkt

Die Wahl der Module, Notiz rechts oder unten, die Teilung zwischen Folie und
Notiz, die Größe der Notiz, „Finger malt“, die Stärken, die Art des Radierers und
hell oder dunkel merkt sich der Browser im `localStorage` -- nicht je Deck,
sondern für alle: wer sein Pult einmal eingerichtet hat, findet es im nächsten
Deck wieder. Gelesen wird
nur beim Öffnen der Ansicht; eine Änderung in einem anderen Deck baut eine
offene Ansicht nicht mitten im Vortrag um. Ob eine Lösung offen war, merkt er
sich nicht: Nach einem Neuladen ist sie zu.


Wie weit „alle“ reicht, entscheidet der Browser:

- *Safari, Chrome und die Typstage-App* teilen den Speicher über alle lokalen
  Dateien, in jedem Ordner.
- *Firefox* hält ihn je Datei: jedes Deck richtet sich einzeln ein.
- *Safari und die App* teilen nicht untereinander, obwohl beide auf demselben
  Mac laufen.
- Von einem Server geladen gilt er für alle Decks dieses Servers.

Die Typst-Option `preset`/`modules` ist deshalb der browserunabhängige
Startwert: sie gilt überall, wo der Browser sich noch nichts gemerkt hat. Die
Rangfolge, von unten nach oben: die Vorgabe `full`, dann das Deck, dann der
Browser -- und zwar Feld für Feld. Wer nur die Teilung gezogen hat, bekommt die
Module weiter aus dem Deck. Was das Deck abbestellt, bleibt abbestellt, ganz
gleich, was gespeichert ist.

Je Deck merkt sich der Browser nur die Zieldauer (`d`) und die eigene
Stiftfarbe; beide bleiben, auch wenn
das Deck neu übersetzt wird und eine Folie dazubekommt. Der Stundenzähler gilt
für den Tab: er übersteht ein Neuladen, und er übersteht auch, dass die
Sprecheransicht geschlossen und mit `n` neu geöffnet wird -- das
Vortragsfenster hebt ihn so lange auf.

Wer mit Vorgaben neu anfangen will, hängt `&reset` an die Adresse:
`vortrag.html#speaker&reset` vergisst den gemerkten Pultstand, nicht die
Zieldauern, und nimmt das `&reset` gleich wieder aus der Adresse, damit ein
Neuladen nicht noch einmal zurücksetzt.

=== Hell oder dunkel

Die Ansicht folgt der Systemeinstellung des Rechners, an dem sie steht
(`prefers-color-scheme`); `⇧L` oder „Mehr → Hell / dunkel“ widerspricht ihr,
und der Browser merkt sich die Wahl für alle Decks. An der Palette des Decks hängt sie *nicht*: die sagt, wie die Wand
aussieht, nicht das Pult vor dem Vortragenden.

=== Eine Uhr, die die Klasse sieht

„Uhr“ in der Leiste öffnet das Blatt dazu:

+ Mit „−“ und „+“ die Minuten wählen, oder in die Zahl tippen.
+ „Vollbild“ oder „Auf der Folie“ wählen. Das geht auch noch, während sie läuft.
+ „Starten“.

Läuft die Uhr, steht der Rest in der Leiste über dem Wort „Uhr“, und im Blatt gehen „+1
min“ und „Beenden“. Hat die Folie eine Zeit eingeplant (`class-clock`, siehe „Zwei
Uhren für die Klasse“), sind die Minuten schon eingestellt und „Auf der Folie“ ist
gewählt.

Im *Vollbild* steht auf der Leinwand nichts als die Uhr: weiße `mm:ss`-Ziffern auf
Schwarz, aus der letzten Reihe zu lesen. Das ist für die Minuten gedacht, in denen die
Klasse etwas tut und nicht zuhört. Mit der Tastatur:

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Taste*], [*Wirkung*]),
  [`t`], [das Blatt „Uhr“ öffnen; Minuten tippen, `Eingabe` startet],
  [`t` (während sie läuft)], [Uhr beenden, Folie wieder da],
  [`⇧→`, `⇧←`], [eine Minute mehr oder weniger, auch während sie läuft],
  [`→` (oder jede andere Blättertaste)], [beendet sie und deckt die Folie auf],
)

Im selben Blatt steht „Stunde läuft seit“, und unter „Ziel“ trägst du ein, wie lange
sie dauern soll. Unter der Folie steht dann, wie viele Minuten noch bleiben;
„Vortragszeiten anzeigen“ blendet das aus und wieder ein. Der Pfeil setzt den
Stundenzähler auf null, ein zweiter Druck holt ihn zurück.

Bei null hört sie nicht auf, sondern geht auf `+00:01` weiter; die Ziffern
nehmen die Signalfarbe an, und über ihnen erscheint das Wort „Überzeit“.

#warning[
  `t`, wenn sonst nichts an der Wand steht. Keine Uhr, solange du redest -- eine
  Uhr neben einem Satz zieht den Blick den ganzen Vortrag lang.
]

#info[
  Fällt das Sprecherfenster weg, hebt der Vortrag die Uhr von selbst auf. Ein
  Neuladen des Vortragsfensters bringt sie zurück -- weiter, nicht von vorn.
]


== Weniger Bewegung

Wer im Betriebssystem "Bewegung reduzieren" eingeschaltet hat, bekommt ein
ruhigeres Deck. Die Laufzeit fragt `prefers-reduced-motion: reduce` bei jedem
Schritt neu ab; einzustellen gibt es dafür nichts. Die Regel lautet:
*Deckkraft bleibt, Ortsveränderung fällt weg.*

#table(
  columns: (auto, 1fr),
  inset: 6pt,
  stroke: (x, y) => if y == 0 { (bottom: 0.6pt) } else { (bottom: 0.3pt + luma(80%)) },
  table.header([Was], [Was daraus wird]),
  [Einblendungen],
  [`fade-up`, `fade-down`, `fade-left`, `fade-right`, `scale`, `scale-down`,
   `rise` und `blur` werden zur schlichten Überblendung. `fade` und `none`
   bleiben, wie sie sind. `duration` und `delay` ändern sich nicht.],
  [`enter: "draw"`],
  [Die Feder hält still, die Blende bleibt.],
  [Folienübergänge],
  [Jede Art außer `none` wird zur Überblendung, in derselben
   `transition-duration`. `none` bleibt der harte Schnitt.],
  [Magic Move],
  [Fällt aus. Es fliegt nichts, und die Folie wechselt so, wie sie es ohne
   Morph täte.],
  [Daumenkino],
  [Steht auf einem Bild still: ohne `loop` und ohne `pingpong` auf dem letzten,
   mit `loop` oder `pingpong` auf dem ersten. `still` gilt dabei nicht -- das
   Bild fürs Papier steht gar nicht in der HTML.],
  [`scene`],
  [Springt von Halt zu Halt. Die Zwischenbilder liegen weiter in der Datei,
   werden aber nicht gezeigt.],
  [`after: "dimmed"`],
  [Bleibt. Ein Punkt, der zurücktritt, ändert seine Deckkraft und rührt sich
   nicht von der Stelle.],
  [Fortschrittsbalken der Sprecheransicht],
  [Springt auf seine neue Breite, statt hinzugleiten.],
)

Zwei Dinge bleiben unangetastet. *Video* ist Inhalt, keine Verzierung; wer
nicht will, dass es von selbst anläuft, schreibt `autoplay: false`. Und in
*eingebettete Dokumente* greift die Laufzeit nicht hinein. Die Einstellung
erreicht sie trotzdem: Auch dort ist
`matchMedia("(prefers-reduced-motion: reduce)").matches` wahr. Wer dort etwas
animiert, schreibt seine eigene `@media`-Regel.

#info[
  Es gibt keinen Schalter, mit dem ein Deck die Einstellung überstimmt. Wo eine
  Bewegung wirklich das Argument trägt, gehört sie zusätzlich in Worte -- die
  liest auch, wer sie nicht laufen sieht.
]


= Mit der Klasse arbeiten

Was in der Stunde dazukommt: Handschrift, Antworten, Ergebnisse. Du bedienst alles am
Pult, also in der Sprecheransicht im Browser oder, mit der App (#zu("Die Mac-App")),
auch auf dem iPad. Was entsteht, gehört der
Klasse, die du zu Beginn wählst, ist nächste Stunde wieder da und kommt in das PDF der
Stunde.

#table(
  columns: (1.5fr, 1.1fr, 1.5fr),
  stroke: 0.5pt + luma(180),
  table.header([*Das willst du*], [*Im Deck steht*], [*Mehr dazu*]),
  [jeder Klasse ihre eigenen Aufzeichnungen], [nichts], [#zu("Eine Klasse wählen")],
  [auf die Folie schreiben], [nichts], [#zu("Auf die Folie schreiben")],
  [auf Karo oder in Achsen zeichnen], [`ink-area`], [#zu("Die Schreibfläche")],
  [Text mitschreiben], [`textbox`], [#zu("Mitschreiben: das Textfeld")],
  [eine leere Fläche zwischendurch], [nichts], [#zu("Die Tafel")],
  [etwas aufdecken, das die Klasse zuerst selbst sagt], [`gap`], [#zu("Die Lücke")],
  [Ergebnisse der Gruppen als Tabelle und Diagramm], [`collection`], [#zu("Werte der Klasse sammeln")],
  [dasselbe, von den Schul-iPads abgegeben (Mac-App)], [ebenso],
    [#zu("Werte von Schülergeräten")],
  [der Klasse mitgeben, was an der Wand stand], [nichts],
    [#zu("Die Stunde als PDF")],
)

== Eine Klasse wählen

Hältst du dieselbe Präsentation in mehreren Klassen, bekommt jede ihren eigenen
Stand: Striche, Texte, Lücken, Tafeln und gesammelte Werte der 7a sieht die 7b nie.
Auf dem Beamer erscheint kein Klassenname.

Ganz links oben am Pult steht „Klasse“. Ein Tipp darauf, `⇧K` oder „Mehr →
Klasse …“ öffnet das Blatt:

#show-example(rendered: image("bilder/klasse-de.png", width: 100%, alt: "Das Blatt Klasse rechts neben der Folie: 7a ist gewählt und gesichert, daneben 7b, 9c und Ohne Klasse, darunter Neue Klasse mit Anlegen, Datei im Finder zeigen, Datei laden und 7a leeren."), width: 15.2cm)

Trage beim ersten Mal unter „Neue Klasse“ einen Namen ein und tippe auf
„Anlegen“. Ab dann steht der Name oben links, und gesichert wird von selbst.
Steht schon etwas auf den Folien, fragt das Blatt, ob es zur neuen Klasse gehört
(„Mit dem, was dasteht“) oder ob du leer beginnst.

Sobald es eine Klasse gibt, fragt jede Präsentation zu Beginn einmal „Welche
Klasse?“. Die Karte dazu steht neben der Folie, die letzte Klasse trägt das Wort
„zuletzt“. Du musst nicht sofort antworten: Blättern und Schreiben gehen weiter,
und was du bis dahin schreibst, kommt mit in die Klasse, die du dann wählst. Nach
dem Blättern steht oben nur noch „Klasse?“.

Gefragt wird auch am nächsten Tag und wenn der Mac dazwischen länger geschlafen
hat, denn dann sitzt vielleicht jemand anderes davor. Nach einer halben Stunde
ohne Blättern steht oben „noch 7a?“. Ein Tipp öffnet das Blatt: 7a bestätigen
oder die Klasse wechseln.

Wer keine Klasse anlegt, wird nie gefragt.

=== Falsche Klasse gewählt

Tippe einfach auf die richtige. Hast du seit der Wahl schon etwas geschrieben,
fragt das Pult in der ersten halben Stunde nach:

- *„Neues nach 7b mitnehmen“* verschiebt, was seit der Wahl dazukam. In der 7a
  steht danach wieder ihr alter Stand.
- *„Nur wechseln“* lässt es in der 7a.

=== Wenn oben etwas anderes steht

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*oben beim Klassennamen*], [*was zu tun ist*]),
  [nicht gesichert], [Der Speicher ist voll oder gesperrt. Alles ist noch zu
    sehen. Das Blatt nennt den Grund und bietet im Browser „Datei sichern“ an.],
  [zwei Stände], [Die Klasse wurde auch auf einem anderen Gerät geändert, und
    beides ließ sich nicht zusammenführen. Beide Stände sind gesichert;
    „Verstanden“ nimmt den Hinweis weg.],
  [PDF fehlt], [Das PDF ist nicht entstanden. Warum, steht im Blatt.],
)

=== Weiter unten im Blatt

- *Zwei Antworten auf eine Lücke*: Hast du ohne Klasse etwas in eine Lücke
  getippt, in der die Klasse schon etwas stehen hat, gilt das der Klasse. Deines
  steht hier.
- *Nicht zugeordnet*: Striche oder Texte, deren Folie oder Feld es nach einer
  Änderung am Deck nicht mehr gibt. „Zur aktuellen Folie“ holt sie dorthin, wo
  du gerade stehst. Lässt du sie liegen, stehen sie im PDF am Ende.
- *„7a leeren“* räumt diese Präsentation für diese Klasse ab, nach der
  Rückfrage „7a wirklich leeren?“. „Zurückholen“ geht bis zum nächsten Leeren oder Klassenwechsel.

Schreibst du ohne Klasse, steht das am nächsten Tag nicht mehr auf der Folie.
Verloren ist es nicht: Das Blatt bietet es als „Zuletzt ohne Klasse“ an, mit
„Zu 7a“ und „Verwerfen“. Getippter Text in Textfeldern bleibt ohne Klasse
stehen.

#info[
  *Ohne Sprecheransicht* fragt das Vortragsfenster mit einem kurzen Hinweis, und
  `⇧K` öffnet dort allein die Wahl der Klasse.
]

== Auf die Folie schreiben

Mit dem Stift am Pult schreibst du überall auf die Folie, dafür muss im Deck nichts
stehen. Wie du ihn wählst und zurücknimmst, steht unter „Zeichnen, zeigen, schreiben“,
eigene Farben unter „Stiftfarben“. Brauchst du Karo oder Achsen, setzt du eine
Schreibfläche in das Deck.

=== Stift, Finger, Maus

#table(
  columns: (1fr, 1fr, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Am Pult*], [*Eingabestift*], [*Finger oder Maus*]),
  [ziehen], [schreibt], [schreibt mit gewähltem „Stift“; nach dem ersten
    Strich eines Eingabestifts zeigt der Finger],
  [Tipp auf eine leere Lücke], [deckt auf oder zu], [deckt auf oder zu],
  [Tipp auf eine Lücke, in der schon etwas steht], [setzt einen Punkt, die
    Lösung bleibt verdeckt], [deckt auf oder zu],
  [Tipp auf ein Textfeld], [öffnet es, wenn es leer ist, sonst ein Punkt],
    [öffnet es],
  [Tipp daneben], [setzt einen Punkt], [nichts],
)

Der Unterschied in der dritten Zeile hat einen Grund: Wer „0,5“ in die Lücke
schreibt, soll mit dem Komma nicht die Lösung aufdecken. Merke dir einfach: *Der
Stift schreibt, der Finger deckt auf.* An einer Tafel mit Touch lassen sich
Lücken auch direkt antippen; geschrieben wird immer am Pult.

`z` und „Rückgängig“ nehmen den letzten Strich zurück, gleich ob er auf der
Folie, einer Fläche oder in einer Lücke liegt. `x` leert sie alle.
Aufgedecktes und Getipptes bleibt dabei stehen. Ist die Tafel offen, gilt beides
nur für sie.

=== Die Schreibfläche

// check: folie
#show-code[```typ
#side-by-side(
  ink-area("graph", grid: (x: (-5, 5), y: (-3, 3)), height: 200pt),
  ink-area("rechnung", grid: "squares", height: 200pt),
)
```]

Was auf der Fläche steht, gehört zu ihr und nicht zur Folie: Es fährt mit der
Kamera mit und erscheint mit der Fläche. Setzt du dieselbe Fläche mit demselben
Namen auf eine zweite Folie, steht dort dieselbe Zeichnung und wächst weiter.
Beide sollten gleich groß sein, denn die Zeichnung wird nicht umgerechnet.

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*`grid`*], [*was darauf steht*]),
  [`none`], [nichts, die Vorgabe],
  [`"squares"`], [Karo; `cell: 22pt` ist die Breite eines Kästchens],
  [`"lines"`], [Linien, anderthalb `cell` auseinander],
  [`"dots"`], [Punkte],
  [`(x: (-5, 5), y: (-3, 3))`], [ein Koordinatensystem],
)

Zum Koordinatensystem gehören noch `step` (Abstand der Zahlen, auch je Achse:
`step: (1, 10)`), `labels: ($t$, $s$)` oder `none` und `equal`. Mit
`equal: true`, der Vorgabe, sind beide Einheiten gleich lang; dafür zeigt das
Bild notfalls etwas mehr als verlangt. Für ein Zeit-Weg-Diagramm ist `false`
meist richtig:

// check: folie
#show-code[```typ
#ink-area(grid: (x: (0, 12), y: (0, 60), step: (1, 10), equal: false,
                 labels: ($t$, $s$)), height: 1fr)
```]

`height: 1fr` nimmt den Rest der Folie, auch nach einem `#pause` und in `anim`.
Mehrere Bausteine mit `1fr` teilen ihn sich.

== Mitschreiben: das Textfeld

`textbox` ist ein Kasten auf der Folie, in den während des Vortrags
geschrieben wird: für das Brainstorming, die offene Frage am Ende, die
Ergebnisse einer Gruppenarbeit. Typst setzt den Kasten, Maß, Grund und Rand
kommen wie bei jedem Inhalt aus dem Quelltext; geschrieben wird im Browser.

// check: folie
#show-code[```typ
#textbox("ideen", height: 1fr, size: 22pt, alt-font: "Courier New")
#v(14pt) // Platz für die Foliennummer
```]

Das erste Argument ist der *Name* des Textes. Unter ihm wird er gespeichert,
und zwei Felder gleichen Namens zeigen denselben Text: wer am Ende noch einmal
auf die Sammlung vom Anfang schauen will, setzt das Feld ein zweites Mal.

=== Schreiben und verlassen

Ein Klick in das Feld öffnet es. Wer ohne Maus arbeitet, holt es mit der
Tabulatortaste heran und drückt die Eingabetaste. Solange es offen ist, geht
keine Taste an die Präsentation: `o`, `f`, `n`, die Leertaste und die Pfeile
sind Buchstaben und Schreibmarke. Verlassen wird es auf jedem dieser Wege:

#table(
  columns: (auto, 1fr),
  [`Esc`], [Im Vollbild verlässt der Browser mit derselben Taste auch das
    Vollbild. Wer das nicht will, nimmt einen der anderen Wege.],
  [`Cmd+Enter` oder `Strg+Enter`], [Verlässt nur das Feld.],
  [Klick daneben], [Schließt das Feld und blättert nicht. Erst der nächste
    Klick blättert.],
  [Knopf „Fertig“], [In der Leiste über dem Feld, in der Sprecheransicht unter der
    Folie.],
)

Ein Presenter, der Bild auf und Bild ab sendet, blättert erst wieder, wenn das
Feld verlassen ist.

=== Was an Markdown gilt

Offen steht der Text, wie er getippt ist; beim Verlassen steht er gesetzt da.

#table(
  columns: (auto, 1fr),
  [`# `, `## `, `### `], [Drei Stufen von Überschriften.],
  [`**fett**`, `*kursiv*`], [Auch `__fett__` und `_kursiv_`; Unterstriche
    mitten im Wort bleiben stehen.],
  [`- ` oder `1. `], [Listen. Zwei Leerzeichen davor rücken eine Ebene ein.
    Die Eingabetaste führt die Liste weiter, auf einem leeren Punkt beendet
    sie sie; Tab und Umschalt+Tab rücken ein und aus.],
  [`\*`], [Der Stern selbst.],
)

Jede Zeile bleibt eine Zeile. Alles andere ist Text, auch HTML: nichts
Getipptes wird als Markup oder Skript gelesen.

=== Größe, Schrift, Vorgabetext

`size` ist die Schriftgröße (Vorgabe: die der Folie), `font` die Schrift
(Vorgabe: die der Folie), `alt-font` eine zweite. Über dem offenen Feld steht
eine Leiste: kleiner, größer, bei zwei Schriften „Aa“ zum Wechseln, „Leeren“
(fragt einmal nach und stellt den Vorgabetext wieder her) und „Fertig“. In der
Sprecheransicht stehen diese Knöpfe unter der Folie, damit sie sie nicht verdecken.
`default` ist der Text, mit dem das Feld beginnt:

// check: folie
#show-code[````typ
#textbox("plan", height: 200pt, default: ```md
## Bis Freitag
- Plakat
- Vortrag
```)
````]

Der Browser setzt mit den Schriften, die auf dem Rechner *installiert* sind,
der den Vortrag zeigt. Eine Schrift, die nur Typst kennt, etwa aus
`--font-path`, ersetzt er.

`at` und `enter` wirken wie bei jedem Element. `fill`, `stroke`, `radius`,
`inset` und `color` gestalten den Kasten, `show <ts-textbox>: set block(..)`
erreicht seine Fläche. Läuft der Text über das Feld hinaus, rollt er.

=== Wo der Text bleibt

Er übersteht Folienwechsel und Neuladen: gespeichert wird er im Browser
(`localStorage`) unter dem Pfad der HTML-Datei und dem Namen des Feldes. Die
Datei selbst ändert sich nicht. Daraus folgt:

- Auf einem anderen Rechner, in einem anderen Browser oder nach dem
  Umbenennen oder Verschieben der Datei ist das Feld leer.
- Ohne gewählte Klasse bleibt der Text für alle stehen, die dieselbe Datei
  sehen. „Leeren“ setzt ihn zurück.
- Ein privates Fenster oder gesperrter Speicher behält ihn nur, bis das
  Fenster schließt.

Ist am Pult eine Klasse gewählt, gehört der Text ihr und liegt bei ihren
Strichen, siehe „Eine Klasse wählen“.

In der Sprecheransicht lässt sich genauso schreiben, und der Saal zeigt den
Text dabei schon gesetzt. Beide Fenster gleichen sich ab; ist der Saal
eingefroren, erscheint das Geschriebene beim Auftauen. Ein Tipp auf ein Feld
öffnet es, ein Strich schreibt darüber. Steht schon etwas darin, setzt ein
Tipp mit dem Eingabestift nur einen Punkt; der Finger öffnet es immer.

== Die Tafel

„Tafel“ in der Leiste oder `⇧B` legt eine leere Tafel über die Folie. Im Deck
steht dafür nichts, sie ist immer da.

#show-example(rendered: image("bilder/tafel-de.png", width: 100%, alt: "Das Pult mit offener Tafel auf Karo. Unter der Tafel stehen Tafel 1 von 1, zu Folie 1, Papier und Neu. Rechts ist das Blatt Tafeln offen: Karo, Linien, Punkte, Achsen, Leer, ein kleines Bild der Tafel und Tafel löschen."), width: 15.2cm)

- *„Papier“* unter der Tafel öffnet das Blatt „Tafeln“. Dort wählst du *Karo, Linien,
  Punkte, Achsen* oder *Leer*, auch wenn schon etwas darauf steht. Ein Tipp auf ein
  Bild holt diese Tafel, „Tafel löschen“ fragt vorher nach.
- *„Weiter“ und „Zurück“ schließen nur die Tafel.* Du stehst danach auf
  derselben Folie und demselben Schritt wie vorher.
- *„Neu“* legt eine weitere an. Mit `‹` und `›` gehst du durch alle Tafeln der
  Klasse. „zu Folie 4“ sagt, bei welcher Folie sie entstanden ist.
- Beim ersten Öffnen nach der Klassenwahl ist die Tafel immer leer. Die von
  letzter Stunde holst du mit `‹`.
- In der Übersicht steht an der Folie „+ 1 Tafel“. Am Pult öffnet ein Tipp
  darauf die Tafel.

Eine Tafel, auf der nichts steht, verschwindet beim Schließen von selbst.

== Die Lücke

`gap` lässt im Text, in einer Formel, einer Liste oder einer Tabelle etwas frei.
In den eckigen Klammern steht die Lösung:

// check: folie
#show-code[```typ
Die Steigung ist #gap[2].

$x^2 + 6x + #gap[$9$] = (x + #gap[$3$])^2$

Eigenes Beispiel: #gap("beispiel", width: 12em)
```]

Ein Tipp deckt die Lösung auf, noch einer verdeckt sie wieder; geblättert wird
dabei nicht. Mit dem Stift schreibst du hinein, was die Klasse sagt. Deckst du
danach auf, steht die Lösung da und das Geschriebene ist nur verdeckt, nicht
weg.

#show-example(rendered: image("bilder/luecken-de.png", width: 100%, alt: "Das Pult mit Lücken: Die erste ist aufgedeckt, 2 und 3 tragen ihre Nummer, in die vierte ist mit dem Stift geschrieben. In der Leiste steht 1/3 über dem Wort Lücke."), width: 15.2cm)

Am Pult trägt jede leere Lücke eine kleine Nummer, auf dem Beamer nicht. Ist sie
offen oder beschrieben, verschwindet die Nummer. „Lücke“ in der Leiste deckt die nächste
verdeckte auf; „1/3“ darüber sagt, wie viele schon offen sind. Eine bestimmte, die zu
klein zum Treffen ist, oder alle auf einmal gibt es unter „Mehr → Lücken einzeln …“.
Mit der Tastatur schaltet auf so einer Folie die Ziffer ihre Lücke auf und zu.

- *Ohne Lösung* braucht die Lücke einen Namen und eine Breite. Ein Tipp öffnet
  dann eine Zeile zum Tippen, höchstens 200 Zeichen. `tap: "type"` macht das
  auch bei einer Lücke mit Lösung; aufgedeckt wird sie über ihre Nummer.
- *`reveal: auto`* gibt der Lösung einen eigenen Schritt, dann deckt „Weiter“
  sie auf. Eine Zahl nennt den Schritt. Antippen geht trotzdem.
- *Die Breite* richtet sich nach der Lösung und lässt Platz für Handschrift.
  `width` und `height` legen sie fest, `color` ist die Farbe der Lösung. Was
  breiter ist als die Spalte, die Tabellenzelle oder `width`, bricht um.
- *In einer Tabelle* steht der Text neben einer Lücke meist oben und die Lücke
  höher als er. `table(align: horizon, …)` bringt beide auf eine Höhe.
- *In einer Hochzahl oder einem Zähler* sähe die Linie wie ein Bruchstrich aus.
  `frame: "box"` setzt einen kleinen Kasten: `$x^#gap(frame: "box")[2]$`.
- *In einer `scene`* geht weder eine Lücke noch eine Schreibfläche, weil sie dort
  in jedem Zwischenbild noch einmal stünde. Setze sie daneben; der Bau sagt es.
  In einer Fußnote, einer Notiz und einer Musterlösung geht beides auch nicht.
- Soll eine Zeile einer Liste samt Lücke erst später kommen, wird die ganze
  Zeile animiert, nicht nur die Lücke.

`gap("9")` in runden Klammern ist ein Name und keine Lösung; der Bau bricht dann
ab und sagt, wie es heißen muss.

== Werte der Klasse sammeln

Sieben Gruppen würfeln, jede ruft ihre Ergebnisse herein, und auf der Folie
entsteht daraus das Diagramm. Du tippst die Zahlen am Pult ein, oder die Gruppen
geben sie selbst ab, siehe #zu("Werte von Schülergeräten"). Auch eine CSV-Datei
kann sie liefern, siehe „Aus einer CSV-Datei“. *Die Klasse sieht
sie erst, wenn du „Ergebnis“ drückst*, vorher nur, wer schon fertig ist.
So bleibt Zeit für eine Vermutung.

Im Deck stehen dafür zwei Dinge: eine *Sammlung*, die sagt, was gezählt oder
gemessen wird, und darunter so viele Tabellen und Diagramme dazu, wie du willst,
auch auf mehreren Folien.

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Baustein*], [*wofür*]),
  [`collection`], [die Sammlung; sie zeigt selbst nichts und steht deshalb immer in einem
    `#let`],
  [`number-field`], [eine gemessene Größe darin, mit Einheit und Grenzen],
  [`data-table`], [die Tabelle],
  [`bar-chart`], [Balken, einer je Feld, über alle Gruppen zusammengezählt; nur
    für Anzahlen, nicht für Messwerte],
  [`scatter-chart`], [eine Punktwolke aus zwei Feldern, auf Wunsch mit
    Ausgleichsgerade],
)

=== Beispiel 1: Ist der Würfel fair?

Jede Gruppe wirft 80-mal und zählt, wie oft welche Zahl kommt.

// check: folgen
#show-code[```typ
#let wurf = collection("Würfe", fields: range(1, 7), groups: 7, total: 80)

== Ist der Würfel fair?
80 Würfe je Gruppe. Wie oft fällt welche Zahl?
#side-by-side(
  data-table(wurf),
  bar-chart(wurf, percent: true, reference: 1/6, height: 250pt),
)
```]

#show-example(rendered: image("bilder/werte-wuerfel-de.png", width: 100%, alt: "Die Folie im Klassenraum: links die Tabelle mit sechs Gruppen und der Summe, rechts sechs Balken in Prozent mit gestrichelter Linie bei einem Sechstel."), width: 11cm)

- `fields` nennt, was gezählt wird, hier die Zahlen 1 bis 6. Bloße Zahlen und
  Wörter sind Zählfelder und nehmen ganze Zahlen ab 0.
- `groups: 7` ist die *höchste* Gruppennummer. Sind heute nur sechs Gruppen da,
  stellst du das am Pult ein. Eine Liste wie `("rot", "blau")` gibt den Gruppen
  Namen.
- `total: 80` ist die Summe, die herauskommen soll. Am Pult steht dann
  „38 von 80, es fehlen 42“. Das ist ein Hinweis, gesperrt wird nichts.
- `reference: 1/6` zeichnet die gestrichelte Linie, `percent: true` beginnt mit
  Prozent. Umschalten geht am Pult.

=== Beispiel 2: Eine Messreihe

Strom und Spannung an einem Widerstand, so viele Messungen, wie die Zeit
hergibt:

// check: folgen
#show-code[```typ
#let ohm = collection("Kennlinie", multiple: true, fields: (
  number-field("I", label: [$I$], unit: [A], min: 0, axis: (0, 0.6)),
  number-field("U", label: [$U$], unit: [V], min: 0, axis: (0, 12)),
))

== Kennlinie eines Widerstands
#side-by-side(
  data-table(ohm, rows: 8, height: 280pt),
  scatter-chart(ohm, fit: "proportional", height: 280pt),
)
```]

#show-example(rendered: image("bilder/werte-kennlinie-de.png", width: 100%, alt: "Die Folie im Klassenraum: links sechs Messungen, die vierte ausgeblendet, rechts fünf Punkte auf einer Geraden durch den Ursprung mit der Gleichung U = 22,2 · I."), width: 11cm)

- `multiple: true` nimmt beliebig viele Einträge statt einen je Gruppe. Mit
  `groups` dazu lässt sich angeben, von welcher Gruppe eine Messung stammt.
- `number-field` ist eine Messgröße. `min` und `max` weist das Pult zurück,
  `integer: true` lässt nur ganze Zahlen zu.
- `axis: (0, 12)` hält die Achse fest. Das lohnt sich, wenn die Klasse vorher
  eine Vermutung in das leere Diagramm zeichnet: Sie passt dann noch, wenn die
  Punkte kommen. Ein Wert außerhalb wird zu einem Pfeil am Rand.
- Der Name in Anführungszeichen, hier `"U"`, steht in der Gleichung, wenn `label`
  länger als drei Zeichen ist. Nimm dafür das Formelzeichen.
- `fit: "proportional"` legt die Gerade durch den Ursprung, `"linear"` lässt den
  Achsenabschnitt frei. Zu sehen ist sie erst, wenn du am Pult „Details → Gerade“
  drückst.

=== Beispiel 3: Abstimmen mit Handzeichen

Ohne `groups` und `multiple` gibt es genau eine Zeile, zum Hochzählen:

// check: folgen
#show-code[```typ
#let stimmen = collection("Abstimmung", fields: ("steigt", "bleibt gleich", "fällt"))

== Was passiert mit der Stromstärke?
Der Draht wird doppelt so lang, die Spannung bleibt.
#bar-chart(stimmen, height: 1fr)
#v(14pt) // Platz für die Foliennummer
```]

#show-example(rendered: image("bilder/werte-abstimmung-de.png", width: 100%, alt: "Die Folie im Klassenraum: drei Balken, steigt 3, bleibt gleich 8, fällt 16."), width: 11cm)

Im Werteblatt stehen dafür *+1* und *−1*. Der Balken wächst auf dem Beamer mit, sobald
das Ergebnis gezeigt ist; für eine ehrliche Abstimmung zählst du verdeckt und
zeigst am Ende.

=== Eingeben

Auf einer Folie mit Tabelle oder Diagramm gehen in der Leiste „Werte“ und „Ergebnis“.
„5/7“ über „Werte“ heißt: Fünf von sieben Gruppen sind eingetragen. „Werte“ öffnet das
Blatt dazu an der Stelle der Notiz. Dort steht je Gruppe eine Zeile:

#show-example(rendered: image("bilder/werte-eingabe-de.png", width: 100%, alt: "Das Pult mit geöffnetem Werteblatt: oben der Satz Es fehlen die Gruppen 6, 7, darunter eine Tabelle mit einer Zeile je Gruppe, bei Gruppe 4 steht 83 mit Ausrufezeichen, unten das Zahlenfeld. Auf der Folie stehen nur Haken."), width: 15.2cm)

+ Ein Feld antippen oder *„Eintippen“* drücken; das wählt die erste fehlende Gruppe.
+ Zahl tippen, *OK*, nächste Zahl. Nach dem letzten Feld geht es von selbst zur
  nächsten Gruppe, die noch fehlt.
+ Verbessern: das Feld antippen und die neue Zahl tippen. Es geht auch, wenn du *mit
  dem Finger auf die Zelle der Tabelle auf der Folie* tippst. Der Stift schreibt dort
  weiter auf die Folie.
+ Bei einer Messreihe legt *„+ Neu“* eine weitere Zeile an.

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*rechts in der Zeile*], [*was es heißt*]),
  [Haken], [vollständig],
  [83 !], [die Summe ist 83 und stimmt nicht; ein „!“ steht auch bei anderem, das du
    prüfen solltest],
  [kleines iPad], [ein iPad ist da und hat noch nichts abgegeben],
  [Strich, Zahlen durchgestrichen], [zählt nicht mit],
)

Nimmt das Blatt eine Zahl nicht an, bleibt es beim ersten Tipp auf das Kreuz
oben offen und sagt, warum. Der zweite schließt es ohne die Zahl.

Auf dem iPad klappt keine Tastatur auf. Am Mac gehen auch die Tasten:

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Taste bei offenem Blatt*], [*Wirkung*]),
  [`0` bis `9`, `,`, `-`, Rücktaste], [tippen; die Ziffern stellen dann keine
    Uhr],
  [`Eingabe`, `⇧Eingabe`], [OK, oder ein Feld zurück],
  [`↑` `↓`], [die vorige oder nächste Gruppe],
  [`←` `→`], [blättern wie immer],
  [`Esc`], [das Blatt schließen],
)

=== Aus einer CSV-Datei

*„Werte“ → „Details“ → „CSV-Datei lesen …“*, Datei wählen, fertig. Das Pult liest sie
sofort und sieht dann alle 5 Sekunden nach, ob neue Werte darin stehen. Das passt, wenn
ein Messprogramm laufend in eine Datei schreibt. Nötig ist die *Typstage-App auf dem Mac*,
siehe #zu("Die Mac-App")\; nur im Browser ist der Knopf blass.

Oben in der Datei stehen die Überschriften, darunter die Zahlen, zum Beispiel in
`messung.csv`:

#show-code[```
I in A;U in V
0,1;2,2
0,2;4,5
0,3;6,6
```]

Die Felder der Sammlung heißen wie die Überschriften:

#show-code[```typ
#let ohm = collection("Kennlinie", multiple: true, fields: (
  number-field("I", unit: [A]),
  number-field("U", unit: [V]),
))
#side-by-side(data-table(ohm), scatter-chart(ohm))
```]

Im Werteblatt steht dann „messung.csv: 3 Zeilen, zuletzt 14:03:20“. Die Klasse sieht
die Werte wie sonst erst nach *„Ergebnis“*. Gelesen wird danach weiter: Tabelle und
Diagramm wachsen vor der Klasse mit.

- *„alle 5 s“* und *„alle 10 s“* stellen ein, wie oft das Pult nachsieht.
- *„Beenden“* hört auf zu lesen, die Werte bleiben. Auch ein Klassenwechsel, „Alle Werte
  leeren …“ und das Schließen oder Neuladen des Vortrags beenden das Lesen.
- Der Knopf *„Werte“* zeigt auch bei geschlossenem Blatt, dass gelesen wird, und
  trägt ein Warndreieck, wenn die Datei fehlt oder nicht passt.
- „zuletzt“ nennt die Zeit, zu der die Datei geschrieben wurde. War das nicht heute,
  steht dort das Datum.
- *„Weiter lesen: messung.csv“* nimmt dieselbe Datei wieder auf, auch in der nächsten
  Stunde. Von selbst beginnt nichts.
- Am iPad und am Handy geht alles außer der Auswahl einer neuen Datei.

*So muss die Datei aussehen:*

- *Überschriften:* der Name oder das `label` des Feldes, auch mit Einheit, etwa „U“,
  „U (V)“, „U [V]“, „U/V“ oder „U in V“. Die Reihenfolge ist egal, fremde Spalten stören
  nicht. Gibt es „t“ und „T“, hält das Pult sie auseinander. Titelzeilen davor und eine
  Zeile mit Einheiten darunter überliest es.
- *Passt keine Überschrift*, aber die Zahl der Spalten, ordnet das Pult nach der Einheit,
  sonst der Reihe nach, und sagt es. Heißen die Felder selbst „1“, „2“, „3“, schreibe immer
  eine Überschrift: Sonst kann es die erste Datenzeile dafür halten.
- *Zahlen:* mit Komma oder Punkt, auch „1.2E-3“. Tausenderpunkte wie in „1.234,5“ und
  Einheiten hinter der Zahl gehen nicht. Stelle sie im Programm ab: Steht in der Datei nur
  „1.234“, liest das Pult 1,234.
- *Trennzeichen:* Semikolon, Tab oder Komma. *Trennt das Komma die Spalten, schreibe die
  Zahlen mit Punkt* (`0.1,2.2`) oder in Anführungszeichen (`"0,1","2,2"`). Einfacher ist
  das Semikolon.
- *Gruppen:* Bei einer Sammlung mit `groups` sagt eine Spalte „Gruppe“, zu wem die Zeile
  gehört, ersatzweise eine Spalte „Nr“. Stehen in einer anderen lauter Gruppen, nimmt das
  Pult diese und sagt es. Fehlt das alles und hat jede Gruppe nur eine Zeile, gilt die erste Zeile für
  die erste Gruppe und so weiter. Für eine Gruppe ohne Messung lässt du die Zeile leer.
- *Handzeichen:* Es gilt die letzte vollständige Zeile.
- *Größe:* höchstens 2 MB. Eine Messreihe behält höchstens die letzten 500 Zeilen. Bei
  einem Wert je Sekunde fehlt also nach gut acht Minuten der Anfang der Kurve; miss dann
  seltener.

Ändert sich eine Zeile in der Datei, ändert sich der Wert; verschwindet sie, geht er mit.
*Was du von Hand eintippst oder änderst und was von iPads kam, bleibt immer stehen.*
Beginnt das Messprogramm dieselbe Datei neu, ersetzt die neue Messung die alte.
Wählst du eine andere Datei, während noch Werte aus der vorigen dastehen, fragt das Pult:
*„Behalten“* lässt sie neben den neuen stehen, *„Ersetzen“* nimmt sie heraus.

iPads und eine Datei füllen dieselbe Sammlung nicht zugleich: Das Pult fragt, bevor es
wechselt. Gelesen wird immer nur eine Datei je Vortrag.

*Stimmt etwas nicht,* steht es im Satz oben im Blatt. Die Werte, die schon da sind,
bleiben, und das Pult sieht weiter nach:

#table(
  columns: (2fr, 3fr),
  stroke: 0.5pt + luma(180),
  table.header([*Das Blatt sagt*], [*was zu tun ist*]),
  [Die Datei ist gerade nicht da.], [Sie ist verschoben, umbenannt oder das Laufwerk
    ist weg. Liegt sie wieder dort, geht es von selbst weiter.],
  [Zu viele Spalten. Bei Dezimalkomma mit Semikolon trennen.], [Das Komma trennt hier
    Spalten und steht zugleich in den Zahlen.],
  [Keine Spalte passt. Gesucht: I (A), U (V).], [Die Überschriften müssen über den Zahlen
    stehen und zu den Feldern passen.],
  [Nicht lesbar: 1, zuerst in Zeile 7.], [Dort steht keine Zahl, oder ein Tausenderzeichen.
    Das Feld bleibt leer.],
  [Passt nicht: 1, zuerst in Zeile 7: I höchstens 1.], [Die Zahl liegt außerhalb von `min`
    und `max`, oder es sind nur ganze Zahlen erlaubt. Das Feld bleibt leer.],
  [Achtung: „I in mA“, nicht in A.], [Die Zahlen sind übernommen, *aber nicht
    umgerechnet*. Ändere die Einheit im Deck oder die Zahlen in der Datei.],
  [„t“ gilt als „T“.], [Groß und klein stimmen nicht. Prüfe, ob es die richtige Spalte ist.],
  [Von Hand, bleibt: 1.], [Ein Wert aus der Datei gilt nicht, weil dort schon deiner oder
    der von einem iPad steht.],
)

=== Zeigen und besprechen

*„Ergebnis“* in der Leiste deckt Tabelle und Diagramme dieser Sammlung auf und
leuchtet, solange die Klasse sie sieht. Noch ein Druck verdeckt sie wieder. Fehlt beim
Sammeln mit iPads noch eine Gruppe, fragt das Pult vorher.

#show-example(rendered: image("bilder/werte-uebersicht-de.png", width: 100%, alt: "Das Pult mit einer Messreihe: Auf der Folie Tabelle und Punktwolke mit Gerade, im Werteblatt sechs Messungen. Messung 4 ist durchgestrichen und zählt nicht mit."), width: 15.2cm)

*Ein Ausreißer:* Tippe die Zeile an, dann „zählt mit“. Der Wert fällt aus Diagramm,
Summe und Gerade heraus, bleibt aber gespeichert; noch ein Tipp holt ihn zurück. Unter
dem Diagramm steht „n = 5“, bei Punktwolken oben rechts „1 ausgeblendet“.

Alles Weitere steht im Blatt unter *„Details“*. Dort siehst du auch das Diagramm schon
vorher, nur bei dir:

- *„Prozent“* oder *„Anzahl“* bei Balken, *„Gerade“* bei einer Punktwolke.
- *„Zeige bis Gruppe 3“*: Mit − und + wächst die Stichprobe vor der Klasse, erst
  80 Würfe, dann 240, dann alle.
- *„Gruppen heute“*: Stelle hier 6 ein, wenn die siebte fehlt. Gilt für diese
  Klasse.
- *„Alle Werte leeren …“* fragt nach. „Zurückholen“ geht danach, bis du die Klasse
  wechselst oder das Vortragsfenster neu lädst.

=== Was verdeckt bleibt

Solange das Ergebnis nicht gezeigt ist, stehen auf dem Beamer nur Haken, einer je
ausgefüllter Zelle, und „5 von 7“. Ein Diagramm mit einer einzigen Zeile sagt
„eingetragen“. Die Zahlen sind im Vortragsfenster auch nicht versteckt vorhanden. Bei „Zeige
bis Gruppe 3“ gilt dasselbe für die übrigen Gruppen.

Die Werte gehören zur gewählten Klasse wie Striche und Texte: 7b fängt leer an, und
nächste Stunde ist alles wieder da.
Solange „Welche Klasse?“ offen ist, wartet das Blatt auf die Antwort, damit keine
Zahl in der falschen Klasse landet. Eintippen lässt sich nur am Pult, nicht im
Vortragsfenster.

=== Größe und Aussehen

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Angabe*], [*Wirkung*]),
  [`height`], [Höhe, auch `1fr` für den Rest der Folie. In
    `side-by-side(equal: true)` braucht es eine feste Höhe],
  [`size`, `width`], [Schriftgröße (Vorgabe: 0,8 der Folie) und Breite],
  [`fill`], [Farbe der Balken und Punkte],
  [`rows`], [Zeilen einer Messreihe, Vorgabe 8. Kommen mehr dazu, werden sie
    kleiner. Auch viele Spalten verkleinern die Zahlen: Mehr als acht brauchen die
    ganze Breite der Folie],
  [`sum`], [`false` nimmt die Summenzeile weg, die bei Zählfeldern von selbst
    kommt],
  [`x`, `y`], [welche Felder eine Punktwolke zeigt, Vorgabe die ersten zwei],
  [`at`, `enter`], [wann und wie es erscheint, wie bei jedem Element],
)

Der Name in Anführungszeichen steht oben im Blatt, und unter ihm liegen die Werte.
Ändere ihn nicht zwischen zwei Stunden. Heißt ein Feld später anders, bleibt der
alte Wert erhalten und steht im Werteblatt und in der CSV. Zwei verschiedene Sammlungen dürfen nicht
gleich heißen; schreibe sie einmal mit `#let` und benutze den Namen überall.

Lange Balkennamen brechen auf zwei Zeilen um. Tabellen und Diagramme gehen nicht
in eine `scene`. Setze sie daneben.

=== Auf Papier und als CSV

Vor der Stunde ist das PDF ein Arbeitsblatt: eine leere Tabelle und leere Achsen
zum Selberzeichnen. Das PDF der Stunde zeigt genau das, was die Klasse gesehen
hat. *Was du nie gezeigt hast, bleibt auch im PDF leer.* Willst du die Werte darin
haben, drücke vorher „Ergebnis“.

Für Excel, Numbers oder GeoGebra steht am Mac unter „Details“ der Knopf „Als CSV
sichern“. Die Typstage-App legt die Datei neben die Präsentation, etwa „7a – Würfe
– 2026-12-23.csv“, der Browser in „Downloads“. Sie enthält alle Einträge, auch
verdeckte und solche, die nicht mitzählen, mit einer Spalte „Status“. Auf dem iPad
geht das nicht. „CSV-Datei lesen …“ nimmt diese Datei auch wieder an.

== Werte von Schülergeräten

*Werte → iPads sammeln.* Der QR-Code steht vorn, die Klasse scannt und tippt.

#show-example(rendered: image("bilder/ipads-karte-de.png", width: 100%, alt: "Der Beamer im Klassenraum: ein großer QR-Code, daneben die Frage der Folie, Scannen und Zahlen eintragen, die Adresse für den Browser, der Code K7M 4QX und 0 von 7 Gruppen da."), width: 11cm)

Im Browser des Schul-iPads öffnet sich eine Seite mit Zahlenfeld, und die Werte stehen
in derselben Sammlung wie die, die du eintippst. Eine App oder ein Konto brauchen
die Schülerinnen und Schüler nicht, und am Deck änderst du nichts. Nötig sind die
*Typstage-App auf dem Mac* (siehe #zu("Die Mac-App")\; nur im Browser ist der Knopf blass) und ein WLAN, in dem die
iPads den Mac erreichen.

#block(breakable: false)[#warning[
  *In einem Schul-WLAN ist dieser Weg noch nicht erprobt*, mit echten
  Schul-iPads auch nicht. Geprüft ist er bisher nur an einem einzelnen Rechner.
  Probiere ihn vor der ersten Stunde aus, siehe #zu("Vorher ausprobieren"). Von Hand
  eintippen kannst du jederzeit, auch während gesammelt wird.
]]

=== So läuft es

+ „Werte“, dann *„iPads sammeln“*. Fehlt heute eine Gruppe, stelle vorher unter
  „Details“ „Gruppen heute“ ein.
+ Jede Gruppe scannt mit der Kamera, tippt auf ihre Nummer, trägt die Zahlen ein und
  drückt *„Abgeben“*. *„Angekommen“* heißt: Der Wert steht bei dir.
+ *„Weiter“* nimmt nur den QR-Code weg, gesammelt wird weiter. „QR-Code“ im Blatt holt
  ihn zurück und nimmt ihn auch wieder weg.
+ Das Blatt sagt, wer fehlt: „5 iPads da. Es fehlen die Gruppen 2, 6, 7.“ Wer kein iPad
  hat, ruft die Zahlen herein, und du tippst sie ein. Solange gesammelt wird, trägt der
  Knopf „Werte“ ein kleines iPad.
+ *„Ergebnis“* deckt auf und beendet zugleich das Sammeln. Danach ändert kein
  iPad mehr etwas an dem, was die Klasse sieht.

#show-example(rendered: image("bilder/ipads-seite-de.png", width: 100%, alt: "Die Seite auf dem Schul-iPad: oben Angekommen, Gruppe 3, darunter sechs ausgefüllte Felder und der Knopf Änderung abgeben, rechts das Zahlenfeld."), width: 11cm)

#show-example(rendered: image("bilder/ipads-pult-de.png", width: 100%, alt: "Das Pult während des Sammelns: im Werteblatt oben der Code K7M 4QX, 5 iPads da, es fehlen die Gruppen 2, 6, 7, darunter die Gruppen mit ihren Zahlen, die nur du siehst. Auf der Folie stehen nur Haken."), width: 15.2cm)

- *Nachzügler:* Noch ein Druck auf „iPads sammeln“ verdeckt das Ergebnis wieder und
  zeigt einen neuen QR-Code; angenommen werden nur Gruppen, die noch keinen Wert haben.
  Sind alle da, fragt das Pult, ob es alles leeren und neu sammeln soll.
- *Weniger iPads als Gruppen:* Nach dem Abgeben steht auf dem iPad „iPad
  weitergeben: andere Gruppe“. Das geht für zwei Gruppen je iPad, für mehr mit
  „Details → Mehr als zwei Gruppen je iPad“.
- *Eine Messreihe* (`multiple: true`) nimmt von jedem iPad mehrere Werte,
  „Nächster Wert“ steht darunter.
- *Aufhören, ohne zu zeigen:* „iPads sammeln“ noch einmal drücken, dann „Beenden“.
- *Es endet* auch mit einem Klassenwechsel, dem Schließen des Vortrags und spätestens
  nach zwei Stunden. Es sammelt immer nur ein Vortrag: Beginnt ein zweiter offener
  damit, endet es beim ersten.

Das geht bei jeder Sammlung mit `groups` oder `multiple: true` und
höchstens 12 Feldern; mehr als 30 Gruppen gehen nicht. Handzeichen zählst du
weiter selbst.

=== Wessen Wert gilt

Deine Eingabe geht immer vor.

- *Was eine Gruppe abgibt*, kann sie verbessern, bis du das Ergebnis zeigst.
- *Was du einträgst oder änderst*, überschreibt kein iPad. Dort steht dann „Die Lehrkraft
  hat euren Wert übernommen“.
- *Gibt die Gruppe danach etwas anderes ab*, trägt ihre Zeile ein „!“. Tippe auf
  das Zeichen, dann liest du „iPad meldet“ und die Zahlen. „Übernehmen“ trägt sie ein,
  „Abbrechen“ lässt deine stehen.
- *Zählt ein Wert nicht mit* und die Gruppe verbessert ihn, zählt auch der neue nicht. Die
  Zeile trägt dann ein „!“. Trägst du selbst neue Zahlen ein, zählt sie wieder.
- *„iPad freigeben“* macht die Nummer frei, etwa nach einem Vertippen oder bei leerem
  Akku: Zeile antippen, dann der Knopf über dem Zahlenfeld. Der Wert bleibt, und das
  bisherige iPad bekommt diese Nummer nicht wieder.

=== Vorher ausprobieren

Ob es bei euch geht, entscheidet das WLAN. Du brauchst dafür fünf Minuten, den Raum,
den Mac und ein *Schul-iPad mit Schülerprofil*; dein eigenes darf oft mehr.

+ Den Mac ins Schul-WLAN bringen und ein Deck mit einer Sammlung in der Typstage-App
  öffnen. Lege dafür eine Klasse „Test“ an, dann bleibt bei der 7a nichts davon.
+ „Werte“, dann „iPads sammeln“ tippen. Fragt macOS, ob Typstage eingehende Verbindungen annehmen
  darf, erlaube es.
+ Den Code mit der Kamera des Schul-iPads scannen und den Link öffnen.
+ Eine Gruppe wählen, Zahlen eintragen, „Abgeben“.

Steht dort „Angekommen“, geht es mit diesem iPad. Scanne den Code danach möglichst mit
so vielen iPads zugleich, wie du in der Stunde brauchst. Sonst:

#table(
  columns: (1fr, 1.7fr),
  stroke: 0.5pt + luma(180),
  table.header([*auf dem Schul-iPad*], [*was es heißt*]),
  [Die Seite lädt und lädt], [Das WLAN trennt die Geräte voneinander, oder die
    Firewall des Macs lässt sie nicht herein. Die Firewall prüfst du unter
    _Systemeinstellungen → Netzwerk → Firewall → Optionen_: Für Typstage müssen
    eingehende Verbindungen erlaubt sein. Am WLAN ändert nur etwas, wer es betreut.],
  [Eine Warnseite], [Das Schülerprofil oder ein Filter sperrt die Adresse. Freigeben
    muss sie, wer die iPads verwaltet; der Mac benutzt Port 8139, notfalls einen bis
    8149.],
  [Die Kamera öffnet keinen Link], [Die Adresse vom Beamer in Safari eintippen, danach
    den Code.],
)

Geht es nicht, sammelst du auf Zuruf. Das ist kein Umweg: dieselbe Folie, dasselbe
Blatt, dasselbe Ergebnis. Was du herausfindest, gilt für dieses WLAN; in einem anderen Gebäude
probierst du es noch einmal. Hängt viel an einer Stunde, scanne kurz vorher mit einem
iPad.

=== Wenn es in der Stunde hakt

#table(
  columns: (1fr, 1.7fr),
  stroke: 0.5pt + luma(180),
  table.header([*was du siehst*], [*was hilft*]),
  [„Noch kein iPad da. Werte auf Zuruf eintippen?“], [So steht es nach einer Minute ohne
    iPad. Lädt die Seite nirgends, lass dir die Zahlen zurufen. Geht unter „Details“ der
    Knopf „Andere Adresse“, hat der Mac zwei Netze; ein Versuch damit lohnt sich.],
  [„Kein Netz. Werte von Hand eintippen.“], [Der Mac hat gerade keine Verbindung, auf der er
    die iPads erreicht. Eintippen geht weiter.],
  [„Die Adresse ist neu. QR-Code noch einmal zeigen.“], [„QR-Code“ drücken, und alle
    scannen neu. Noch nicht abgegebene Zahlen stehen auf der alten Seite zum
    Abtippen.],
  [Eine Gruppe liest „ist schon vergeben“], [Jemand hat die falsche Nummer genommen und
    schon abgegeben: die Zeile dieser Gruppe antippen, „iPad freigeben“, dann neu wählen.],
  [Jemand gibt Unsinn ab], [Die Zeile antippen, dann „zählt mit“ ausschalten. Hört es nicht
    auf: „Details → Neuer Code …“. Die Werte bleiben, alle scannen neu.],
  [Jemand besetzt mit einem Gerät alle Nummern], [Verhindern lässt sich das nicht, denn die
    Seite fragt nach keinem Namen. „Neuer Code …“ gibt alle Nummern wieder frei; hört es
    nicht auf, beende das Sammeln und lass dir die Zahlen zurufen.],
  [Auf dem iPad „Keine Verbindung – eure Werte sind gemerkt“], [Nichts. Das iPad sendet
    von selbst, sobald es wieder Netz hat.],
  [Auf dem iPad „Bitte noch einmal abgeben“], [Du hast diesen Wert geleert. Die Gruppe
    drückt noch einmal auf „Abgeben“.],
)

Lädst du den Vortrag neu oder stürzt die App ab, geht das Sammeln mit demselben Code
weiter, sobald Deck und Klasse wieder offen sind. Was beim Absturz noch nicht gesichert
war, senden die iPads von selbst noch einmal, solange die Seite dort offen ist. Nur der
QR-Code bleibt weg, bis du „QR-Code“ drückst.

=== Welche Daten dabei entstehen

- *Auf dem iPad* stehen der Titel der Folie, die Namen und Grenzen der Felder, die
  erwartete Summe und die Nummern oder Namen der Gruppen. Notizen, Lösungen, der Name
  der Klasse und die Werte anderer Gruppen kommen dort nicht an.
- *Niemand gibt einen Namen ein*, und Text nimmt die Seite nicht an, nur Zahlen. Sie
  setzt keine Cookies und ruft keine fremde Adresse auf.
- *Die Werte liegen auf dem Mac* in der Datei der Klasse, mit CSV und PDF auch dort,
  bis du sie löschst. Liegt der Ordner in einer Cloud, dann auch dort.
- *Jedes iPad bekommt für die Dauer des Sammelns eine zufällige Kennung.* Am Ende
  wird sie auf dem Mac gelöscht und mit den Zahlen auch auf jedem iPad, auf dem die Seite
  dann noch offen ist. Ist sie dort schon zu, bleiben beide in Safari liegen, bis dieses
  iPad wieder einen Code mit derselben Adresse scannt oder jemand die Websitedaten
  löscht. Die Adresse des Macs kann in der nächsten Stunde eine andere sein.
- *Das ist pseudonym, nicht anonym.* Wer weiß, wer in Gruppe 3 saß, weiß auch, von wem
  ihre Werte sind.
- *Die Übertragung ist nicht verschlüsselt.* Sammle so nur Mess- und Zählwerte, keine
  Körpermaße, Noten oder Meinungen.
- *Wer im WLAN ist und den Code kennt, kann Zahlen abgeben*, mehr nicht: Folien,
  Notizen und das Pult erreicht er darüber nicht.

Sprich vor dem ersten Einsatz mit der oder dem Datenschutzbeauftragten deiner Schule.
Ob und wofür du es einsetzen darfst, kann dieses Handbuch nicht sagen.

== Die Stunde als PDF

„Mehr → Stunde als PDF …“ öffnet das Blatt dazu. Das PDF enthält die Folien, die die
Klasse gesehen hat, mit allem, was dazukam. Oben wählst du, wie weit es reicht: „Alle
Folien“ oder „Bis Folie 12“, die Folie, auf der du gerade stehst. Gehst du danach
zurück, kommt „Nur bis hier (8)“ dazu. Musterlösungen und Notizen stehen nie darin.

*In der Typstage-App* (siehe #zu("Die Mac-App")) genügt dann „PDF erstellen“, auch vom iPad aus. Das PDF liegt
danach auf dem Mac neben der Präsentation und heißt etwa „7a – Steigung –
2026-12-22.pdf“. Am Mac stehen dort dann „Im Finder zeigen“ und „Teilen …“.
Findet die App Typst oder die `.typ`-Datei nicht, macht sie das PDF aus dem Bild
des Browsers und sagt es dazu.

*Im Browser* gibt es zwei Wege:

- *„Drucken / als PDF sichern“* öffnet den Druckdialog. Dort als Ziel „Als PDF
  sichern“ wählen.
- *„Datei sichern und Befehl kopieren“* legt den Stand der Klasse in „Downloads“
  und den passenden Befehl in die Zwischenablage. Im Terminal eingefügt, setzt
  Typst daraus das PDF. Die Datei heißt nach Deck, Klasse, Tag und Uhrzeit, jedes
  Sichern gibt also eine neue. Das geht unter macOS und Linux, wenn der Browser wirklich
  in „Downloads“ sichert.

Ist noch keine Klasse gewählt, fragt der Knopf zuerst, für welche.

=== Wo es liegt, und was ohne App anders ist

#table(
  columns: (auto, 1fr, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([], [*Typstage-App*], [*nur Browser*]),
  [Ort], [ein Ordner neben der Präsentation, je Klasse eine Datei:
    `vortrag.klassen/7a.json`], [im Speicher dieses Browsers auf diesem Rechner],
  [Umziehen], [den Ordner mitnehmen; er heißt wie die HTML-Datei], [„Datei
    sichern“, auf dem anderen Rechner „Datei laden“],
  [Umbenennen der HTML], [den Ordner genauso umbenennen], [vorher sichern,
    danach laden],
  [Dauerhaft], [ja], [nur mit „Datei sichern“: Browserdaten löschen löscht auch
    die Klassen],
  [Stunde als PDF], [„PDF erstellen“], [drucken oder ein Befehl im Terminal],
  [nach „7a leeren“], [liegt der alte Stand auch im Papierkorb], [hilft nur
    „Zurückholen“],
)

Darf die App neben die Präsentation nicht schreiben, nimmt sie einen eigenen
Ordner und nennt ihn im Blatt. „Datei sichern“ und „Datei laden“ stehen im Blatt
„Klasse“, aber nur am Mac, nicht am iPad.

== Die Mac-App

Weder das Paket noch ein Deck braucht sie. Die App öffnet dieselbe HTML-Datei, zeigt das
Pult auf dem Mac und den Vortrag auf dem zweiten Bildschirm und kann dazu, was ein Browser
nicht kann:

- #emph[Werte von Schülergeräten] und #emph[Aus einer CSV-Datei], wie oben beschrieben.
- Die Stunde als PDF mit einem Druck, und je Klasse eine Datei neben der Präsentation.
- Das Pult auf dem iPad: Der iPad-Knopf im Fenster des Pults zeigt einen QR-Code, ein iPad
  im selben Netz scannt ihn und öffnet das Pult in Safari.
- Notiz und Lösung sind zugedeckt, solange der Bildschirm gespiegelt wird.

*Woher du sie bekommst.* Zum Herunterladen gibt es sie noch nicht. Sie läuft ab macOS 14,
und du baust sie selbst aus dem Ordner `app` im
#link("https://github.com/Loewe1000/typstage")[Repository]\; wie, steht dort in der
`README.md`. Die erste fertige Fassung wird unter
#link("https://github.com/Loewe1000/typstage/releases")[Releases] stehen. Die Menüs der App
sind deutsch, das Pult folgt der Sprache des Decks.

Eine App für das iPad gibt es auch, bisher aber nur für eingeladene Tester. Safari auf dem
iPad kommt ohne sie aus, oder du spielst sie mit Xcode selbst auf.

== Was für alle Bausteine gilt

=== Die Bausteine im Überblick

#table(
  columns: (1.2fr, 1.2fr, 1fr, 1.6fr, 1.6fr),
  stroke: 0.5pt + luma(180),
  table.header([*Baustein*], [*Name*], [*Höhe*], [*im PDF vor der Stunde*],
    [*in der HTML für die Klasse*]),
  [`textbox`], [nötig], [160 pt], [der Kasten mit dem Vorgabetext],
    [ein Feld zum Schreiben],
  [`gap`], [nur ohne Lösung], [nach der Lösung], [eine leere Linie],
    [die Lücke; die Lösung ist im Quelltext lesbar],
  [`ink-area`], [nicht nötig], [160 pt], [die leere Fläche mit Raster],
    [dasselbe],
  [`data-table`], [über die Sammlung], [nach den Zeilen], [die leere Tabelle],
    [dasselbe, ohne Zahlen],
  [`bar-chart`, `scatter-chart`], [über die Sammlung], [240 pt], [die leeren
    Achsen], [dasselbe, ohne Zahlen],
)

Allen gemeinsam ist: `at` nennt den Schritt, auf dem sie erscheinen, `height` nimmt
auch `1fr`, und `solution` ist die Lösung nur für dich am Pult. Mit
`typstage-audience=students` fehlt `solution` in der Datei; die Antwort in den
eckigen Klammern einer Lücke bleibt darin.

=== Namen

Flächen und Lücken brauchen keinen Namen. Ohne ihn heißen sie nach ihrer Folie
und ihrer Reihenfolge. Änderst du die Folie zwischen zwei Stunden und schiebst
eine Lücke davor, rückt das Geschriebene deshalb in die falsche. *Gib einen
Namen, wenn du an der Folie noch arbeiten willst:*

// check: folie
#show-code[```typ
#gap("mitte", [Doppelte]) #ink-area("skizze", height: 120pt)
```]

Zwei Lücken mit demselben Namen zeigen dasselbe. Verschiedene Bausteine dürfen
nicht gleich heißen, also etwa keine Lücke wie ein Textfeld oder eine Sammlung.

=== Eine Lösung nur für dich

Textfeld, Schreibfläche, Lücke, Tabelle und Diagramm nehmen `solution`: was darin
stehen könnte, oder welchen Wert du erwartest. Zu sehen ist es allein am Pult, hinter
dem Knopf „Lösung“:

// check: folie
#show-code[```typ
#textbox("ideen", height: 160pt, solution: [
  - Scheitelpunkt $S(-3|-4)$
  - Nullstellen $x_1 = -1$ und $x_2 = -5$
])
```]

Bei einer Lücke ist das ohne Angabe ihre eigene Lösung: Du siehst sie, bevor du sie der
Klasse zeigst. Hat das Deck keine Notizen, steht „Lösung“ über der Vorschau. Wie sie
bedient wird und was die HTML-Datei davon verrät, steht unter #zu("Musterlösungen").

#warning[
  Die Lösungen der Lücken stehen lesbar in der HTML-Datei, auch in der Fassung
  mit `typstage-audience=students`. Sonst könnte ein Tipp sie nicht aufdecken.
  Wer sie der Klasse nicht mitgeben will, gibt das PDF weiter.
]

=== Auf Papier

Vor der Stunde ist das PDF ein Arbeitsblatt: Flächen, Lücken, Tabellen und Achsen sind
leer, ein Textfeld zeigt seinen Vorgabetext. Nur mit `pages: "step"` steht die Lösung
einer Lücke mit `reveal` ab ihrem Schritt da, wie im Vortrag; mit
`typstage-audience=students` bleibt auch sie weg. Im Handout für dich
(`typstage-audience=teacher`) stehen die Lösungen in den Lücken.

Das PDF einer Stunde zeigt, was die Klasse daraus gemacht hat. In einer aufgedeckten
Lücke steht die Lösung, sonst das Geschriebene. Jede Tafel bekommt eine eigene Seite
hinter ihrer Folie, unten steht „4 + Tafel 1“; die Zählung der Folien ändert sie nicht.
Wie du es ohne App im Terminal baust, steht unter
#zu("Was eine Klasse geschrieben hat, auf Papier"). Ausfüllbare PDF-Formularfelder kann
Typst noch nicht erzeugen.

= Aus einer Quelle drei Ausgaben

Aus derselben Datei entstehen die Präsentation für die Leinwand, der
Foliensatz zum Nachlesen und das Handout zum Mitschreiben.

== Der Foliensatz

Der PDF-Lauf ergibt ohne weitere Angabe eine Seite je Folie, in der Größe der
Leinwand. Jedes Element steht in seinem Endzustand: Was eingeblendet wird, ist
da; von mehreren Fassungen an derselben Stelle steht die letzte. Was allein zur
Bewegung gehört -- Notizen, Übergänge, Aufträge an eingebettete Elemente --,
fällt weg.

== Das Handout

Ein einziges Argument macht aus dem Foliensatz ein Handout auf A4:

#show-code[```typ
#show: presentation.with(handout: 3)   // drei Folien je Seite
```]

`handout` nimmt `true` (zwei je Seite) oder eine Zahl von 1 bis 6 und wirkt nur
auf die PDF. Die Folien werden nur verkleinert, nicht neu gesetzt: Ein Handout
kann nicht von dem abweichen, was auf der Leinwand stand.

=== Alle drei Ausgaben in einem Lauf

`bundle` schreibt alle drei auf einmal:

// check: dokument ziel=bundle
#show-code[```typ
#bundle(
  theme: themes.lesson,
  title: [Completing the Square],
  handout: "handout.pdf",
)[
  = Ein Abschnitt
  == Eine Folie
  Text.
]
```]

#show-code[```sh
typst compile --features bundle,html --format bundle vortrag.typ ausgabe
```]

`html`, `slides` und `handout` sind Dateinamen, `none` lässt die jeweilige
Ausgabe weg, `per-sheet` sind die Folien je Handout-Blatt. Alles Übrige geht
unverändert an `presentation`.

Was das Paket nachschlägt, bleibt in der eigenen Ausgabe. Die Zähler fangen je
Ausgabe neu an, auch die der Abbildungen, der Gleichungen und die eigenen eines
Decks, und ein Verweis wie ein Eintrag von `contents()` führt in die eigene
Datei. Zweierlei führt Typst dagegen über das ganze Bündel, und daran reicht das
Paket nicht heran. Ein eigener `state` läuft von einer Ausgabe in die nächste
weiter, weil es keinen Wert gibt, auf den er zurückfallen könnte; eine laufende
Nummer gehört deshalb in einen `counter`. Und eine Marke steht in jeder Ausgabe
einmal: Ein Verweis wie `@abb` bricht das Bündel mit "label occurs multiple
times in the document" ab, auch wenn das Deck allein übersetzt, und ein eigenes
`outline(target: figure)` führt die Abbildungen aller Ausgaben auf. Setze in einem
Bündel außerdem kein `#set repeat(gap: ..)`: Daran erkennt das Paket, ob es gerade
Vortrag oder Papier setzt.

#warning[
  Das Bündel ist bei Typst ausdrücklich experimentell und ohne die Schalter
  `--features bundle,html` nicht zu haben. Und eine Datei, die `bundle`
  benutzt, lässt sich *nur* mit `--format bundle` übersetzen; ein gewöhnliches
  `typst compile vortrag.typ vortrag.pdf` bricht mit "constructing a document
  is only supported in the bundle target" ab. Wer beide Wege offenhalten will,
  legt den Rumpf in ein `#let` und ruft `presentation` von Hand.
]

Neben oder unter jeder Folie steht ihre Notiz; wo eine Folie keine hat, treten
Schreiblinien an ihre Stelle. Bis zwei Folien je Seite stehen sie *darunter*,
ab drei *daneben*. Unter einer Folie bleiben mindestens vier Linien: Eine
4:3-Folie, die bei zwei je Seite sonst die ganze Höhe nähme, wird dafür
schmaler.

// Im HTML-Export wird `align` verworfen; als `rendered:` steht die Skizze
// in einem Rahmen und behält ihre Anordnung in beiden Ausgaben.
#show-example(rendered: align(center, {
  // Maßstäblich: Folie, Notizspalte und Abstände stehen im Verhältnis des
  // gesetzten Handouts, nur auf Daumennagelgröße gerechnet.
  let folie(w, h) = rect(width: w, height: h, fill: luma(93%), radius: 1pt,
                         stroke: 0.4pt + luma(65%))
  let linien(w, h, n) = block(width: w, height: h, stack(dir: ttb, spacing: h / n,
    ..range(n).map(_ => line(length: w, stroke: 0.4pt + luma(78%)))))
  let blatt(..teile) = block(width: 4cm, height: 5.7cm, inset: 3mm, radius: 2pt,
    fill: white, stroke: 0.5pt + luma(72%),
    stack(dir: ttb, spacing: 0.12cm, ..teile.pos()))
  grid(
    columns: (auto, auto), column-gutter: 1.4cm, row-gutter: 0.7em,
    align: center + top,
    blatt(..range(2).map(_ => stack(dir: ttb, spacing: 0.1cm,
      folie(3.4cm, 1.88cm), linien(3.4cm, 0.5cm, 3)))),
    blatt(..range(3).map(_ => grid(
      columns: (2.45cm, 0.89cm), column-gutter: 0.07cm, align: top,
      folie(2.45cm, 1.38cm), linien(0.89cm, 1.38cm, 6)))),
    raw("handout: true"), raw("handout: 3"),
  )
}), width: 11cm)

#tip[
  Titel- und Abschnittsfolien belegen auf dem Handout einen eigenen Platz. Wer
  viele Abschnitte führt, rechnet sie beim Blattverbrauch mit.
]

== Notizen

`speaker-note` legt eine Notiz zur Folie ab, im Folienrumpf oder als Angabe
`note` an `slide`. Sie erscheint in der Sprecheransicht und im Handout bei ihrer
Folie, sonst nirgends. In den Foliensatz kommt sie nicht.

=== Zeilen, die dem Schritt folgen

Acht Stichpunkte auf einmal sind im Stehen schwer zu erfassen. Deshalb lässt
sich sagen, was wann dran ist: `/ 3:` am Zeilenanfang gehört zu Schritt 3 der Folie.
Die Sprecheransicht stellt den Teil zum laufenden Schritt groß heraus.

// check: folgen
#show-code[```typ
== Quadratische Ergänzung

#stagger[
  - $x^2 + 6x + 5$
  - $= x^2 + 6x + 9 - 9 + 5$
  - $= (x + 3)^2 - 4$
]

#speaker-note[
  / 1: Buch S. 42 aufschlagen lassen.
  / 2: Frage: „Welche Zahl fehlt zum Binom?“
  / 3:
    - Zeigen: $+9$ und $-9$ in derselben Farbe einkreisen.
    - Fehler: $6$ wird quadriert statt $3$.
  / Schnelle: Aufgabe 4 b und c.
  #table(columns: 6,
    [$x$], [$-5$], [$-4$], [$-3$], [$-2$], [$-1$],
    [$y$], [$0$], [$-3$], [$-4$], [$-3$], [$0$])
]
```]

- *Gezählt wird wie mit der Pfeiltaste.* Schritt 1 ist die Folie, wie sie
  erscheint, das erste Aufdecken ist Schritt 2. Welcher gerade läuft, steht in der
  Sprecheransicht unter der Folie. Unter einer Nummer kann eine ganze Liste stehen.
- *Eine Nummer, die es nicht gibt*, bricht den Bau der HTML mit einer Meldung
  ab. Schiebst du später ein `#pause` davor, zählst du neu: Dass eine Zeile nun
  einen Schritt zu früh kommt, merkt das Paket nicht.
- *Ein Wort statt der Zahl* (`/ Schnelle:`) steht fett voran, ebenso ein
  Anfangswort mit Doppelpunkt wie „Frage:“ oder „Fehler:“. So findet das Auge
  die Zeile. Das Wichtige gehört an ihren Anfang, denn gekürzt wird hinten.
- *Ohne Schrittangaben* stehen alle Zeilen gleich groß da. Eine Notiz aus
  Fließtext wird an den Satzenden in Zeilen geteilt; alte Decks brauchen keine
  Änderung.
- *Die zweite Notiz* einer Folie ersetzt die erste.

=== Tabelle, Formel, Zeichnung

Formeln, Listen, Fettes und Tabellen bleiben Text und wachsen mit `A+` mit. Ein
Bild, eine CeTZ-Zeichnung, ein `grid` oder ein gefüllter `block` kommt als
Abbildung auf weißem Grund an. Tabelle und Abbildung stehen nicht im Text,
sondern in einem eigenen Feld daneben; nur was in einer `box` steckt, bleibt in
seiner Zeile.

Mit einer Meldung abgelehnt wird, was einen Platz auf der Folie braucht:
Fußnoten, `bleed`, `fit`, `textbox` und alles, was auf einem Schritt erscheint
(`#pause`, `anim`, `cue`, `scene` und die übrigen).

Eine Notiz verrät sich auch auf Umwegen nicht: Eine Quelle, die nur in ihr steht,
kommt nicht ins Literaturverzeichnis und erscheint am Pult als `[schlüssel]`, und
wer in ihr einen Zähler weiterstellt, ändert keine Nummer auf den Folien. Dasselbe
gilt für Musterlösungen. Nur ein eigener `state`, den eine Notiz ändert, bleibt
geändert; das kann das Paket nicht zurückdrehen.

== Musterlösungen

Was du zu einer Aufgabe vor dir haben willst, aber die Klasse nicht, gehört
nicht in die Notiz, sondern in `solution`. Dort liegt es zugedeckt, bis du es
öffnest.

#warning[
  *Die HTML-Datei enthält Notizen und Lösungen lesbar im Quelltext.* Auf dem
  Beamer sieht sie niemand, aber wer die Datei bekommt, kann sie dort lesen.
  Gib deshalb nie die Datei weiter, mit der du vorträgst, sondern eine Fassung
  mit `--input typstage-audience=students`, siehe „Eine Fassung für die
  Klasse“. Dasselbe gilt für eine Webseite, auf die du das Deck legst.
]

// check: folgen
#show-code[```typ
== Scheitelpunkt

Bestimmt den Scheitelpunkt von $f(x) = x^2 + 6x + 5$.

#textbox("weg", height: 120pt, solution: [
  - quadratisch ergänzen
  - oder: Mitte zwischen den Nullstellen
])

#solution[
  $f(x) = (x + 3)^2 - 4$, also $S(-3|-4)$
]
```]

`#solution[…]` gehört zur ganzen Folie, `solution:` an `textbox`, `ink-area`,
`gap`, `data-table`, `bar-chart` und `scatter-chart` zu diesem Stück.
Beide nehmen, was eine Notiz nimmt, auch `/ 3:` für die Zeile zu Schritt 3.
Mehrere auf einer Folie stehen untereinander, das zuletzt angetippte Feld
zuerst.

Eine Lösung erscheint weder im Vortragsfenster noch in der Übersicht, der
Vorschau, dem Foliensatz oder dem gewöhnlichen Handout. Auch das PDF einer
Stunde mit `annotations` trägt sie nicht, und das Handout dazu nimmt auch die
Notizen heraus, weil es an die Klasse geht. Mit `typstage-audience=teacher`
bleiben die Notizen stehen.

== Zwei Uhren für die Klasse

Gestellt werden beide im Blatt „Uhr“, siehe „Eine Uhr, die die Klasse sieht“.

`t` ist die *Vollbilduhr*. Sie deckt die Folie zu, von Rand zu Rand, mit
Ziffern für die letzte Reihe: Der Saal macht Pause. Blättern beendet sie.

`⇧T` ist die *angeheftete Uhr*, im Blatt „Auf der Folie“. Sie steht #emph[auf] der Folie und lässt
die Aufgabe darunter stehen; Blättern beendet sie nicht. In der
Sprecheransicht lässt sie sich mit der Maus anfassen: ein Zug in der Mitte
verschiebt sie, ein Zug am Rand zieht sie größer oder kleiner. Der Zeiger sagt
vorher, welches von beidem. Ort und Größe wandern im Vortragsfenster mit, als
Bruchteile der Bühne -- die Uhr steht dort an derselben Stelle der Folie und
gleich groß, obwohl das Fenster ein anderes ist.

Beide fragen zuerst nach den Minuten und laufen erst danach. `⇧←` und
`⇧→` geben eine Minute mehr oder weniger; derselbe Tastendruck noch
einmal beendet die Uhr.

`class-clock` schreibt ins Deck, wie lange die Aufgabe gedacht war:

#show-example(
  rendered: [],
  source: ```typ
  == Gruppenarbeit
  #class-clock(12)
  Sammelt zu zweit drei Beispiele.
  ```,
  width: 12cm,
)

Gestartet wird dadurch nichts. Öffnest du auf dieser Folie „Uhr“, stehen dort schon
zwölf Minuten und „Auf der Folie“; ein Druck auf „Starten“ genügt. Ändern lässt sich
beides vorher.

=== Die Ziffern stellen die Uhr

Eine Frage am Stundenanfang, ein Gespräch zu zweit: die Hand liegt ohnehin auf
der Tastatur, und eine Zahl ist kürzer als `t`, Feld, Zahl, `Eingabe`. `3`
startet drei Minuten, `7` sieben, `0` beendet sie wieder.

Gestartet wird die angeheftete Uhr. Die Frage bleibt damit stehen, während die
Zeit läuft, und Blättern beendet sie nicht. Und sie geht ohne zweites Fenster:
ein Rechner am Beamer genügt. Die Uhr war bisher nur am Pult erreichbar, und
das ist nicht die Anordnung, in der man unterrichtet.

Auf einer Folie mit `cue()`-Gruppe gehören die Ziffern der Gruppe. Das gilt für
die ganze Folie und nicht für den einzelnen Anschlag: auch eine Ziffer, die die
Gruppe nicht hat, und der zweite Druck auf denselben Punkt starten dort keine
Uhr. Eine Folie gehört entweder den Punkten oder der Uhr, und welche von beiden
sagt die Folie selbst.

`b` verdunkelt den Saal und lässt die angeheftete Uhr stehen: wer während einer
Gruppenarbeit verdunkelt, nimmt der Klasse die Ablenkung und nicht ihre Zeit.
Die Vollbilduhr weicht weiterhin -- sie deckt den Saal ohnehin zu.

=== Wie ruhig die Uhr liest

Eine Uhr, die im Sekundentakt springt, zieht den Blick jedes Mal von der
Aufgabe weg. `room` setzt den Schritt für das ganze Deck:

// check: dokument
#show-code[```typ
#show: presentation.with(
  room: (clock: (step: 5)),     // die Zahl springt nur alle fünf Sekunden
)
```]

Die letzte Stufe zählt trotzdem einzeln herunter -- 00:15, 00:10, 00:05,
00:04, 00:03, 00:02, 00:01, 00:00. Eine Uhr, die volle fünf Sekunden lang 00:00
zeigt, während noch Zeit übrig ist, schickt die Klasse zu früh nach Hause.

Der Schritt muss 60 teilen: 1, 2, 3, 4, 5, 6, 10, 12, 15, 20, 30 oder 60
Sekunden. Statt der Zahl geht auch `duration(seconds: 5)`. Was nicht aufgeht,
wird schon beim Übersetzen abgelehnt:

// check: dokument bricht=has_to_divide_60_evenly
#show-code[```typ
#show: presentation.with(room: (clock: (step: 7)))
```]

Sonst stimmte die Zahl schon im Augenblick des Starts nicht: eine
`class-clock(1)` stünde bei sieben Sekunden Schritt sofort auf 00:56, und das
liest sich wie ein Fehler der Uhr und nicht wie einer der Einstellung.

Am Deck und nicht an der Folie, und das ist Absicht. Wie grob die Uhr liest,
ist eine Eigenschaft des Auges und nicht der Aufgabe; eine laufende Uhr, die
beim Blättern ihren Rhythmus wechselte, sähe aus wie ein Fehler. Wie lange eine
Aufgabe dauern soll, ist dagegen tatsächlich je Folie verschieden -- dafür gibt
es `class-clock`.

`room: (clock: (digits: false))` gibt die Ziffern wieder frei; wer die Uhr ganz
abbestellt, nimmt `speaker-view: (clock: false)` und verliert die Ziffern mit.

=== Ein Klang auf einer Taste

Ein Signal, das die Klasse kennt: „Schluss, aufräumen." `room` bindet eine
Taste an eine Tondatei.

// check: dokument
#show-code[```typ
#show: presentation.with(
  room: (sounds: (a: "airhorn.mp3", g: "gong.mp3")),
)
```]

Die Datei reist neben der HTML-Datei, wie jede andere Mediendatei auch; das
Paket bringt keinen Klang mit. Die Beispieldecks `tour` und `unterrichten`
tragen ein Horn, das eigens für sie gerechnet ist, keine Aufnahme:
`examples/medien/airhorn.mp3`, und daneben in `PROVENANCE.md` der Befehl, der
es baut. Gehört wird der Klang im Saal und nur dort: am Pult
sitzt die Lehrkraft vor dem Gerät, im Raum steht die Anlage, und zweimal ist
der Ton nie zu hören. Gedrückt werden darf die Taste in beiden Fenstern.

Frei sind die Buchstaben #raw("a g i p q s u v w y") -- die übrigen
gehören der Laufzeit oder sind reserviert (`h`), und ein belegter wird schon beim Übersetzen abgelehnt,
mit der Liste der freien dabei:

// check: dokument bricht=the_runtime_already_has_that_key
#show-code[```typ
#show: presentation.with(room: (sounds: (b: "gong.mp3")))
```] Die gewählten Tasten stehen in der Sprecheransicht
unter `?` als letzte Gruppe.

Fehlt die Datei, meldet die Laufzeit das beim Laden und nicht erst, wenn jemand
drückt: bei einem fehlenden Bild sieht man ein leeres Rechteck, bei einem
fehlenden Ton nichts.

=== Der Punkt im Saal

Der Leuchtpunkt des Zeigers, aus „Der Zeiger" weiter oben, ist von selbst an
und braucht keine Angabe. `room` stellt ihn für den Fall, dass die Vorgabe zum
Deck nicht passt:

// check: dokument
#show-code[```typ
#show: presentation.with(
  room: (pointer: (color: rgb("#00c853"), size: 4%)),
)
```]

`size` ist ein Anteil der *Folienbreite* und keine Länge, denn die Folienkopie
in der Sprecheransicht und die Leinwand im Saal messen sich in verschieden
vielen Bildpunkten -- auf diesem Rechner gemessen 622 gegen 1600 --, und der
Punkt soll auf der Folie in beiden gleich groß sein. Er muss zwischen 0,8 %
und 6 % liegen: darunter sind im Saal die beiden Ringe dünner als ein
Bildpunkt, und sie sind es, die den Kontrast tragen -- bei 0,8 % einer Bühne
von 1600 Bildpunkten misst jeder von ihnen nur noch 0,9 Bildpunkte. Darüber
verdeckt der Punkt eine Zeile.

// check: dokument bricht=a_ratio_of_the_slide_width
#show-code[```typ
#show: presentation.with(room: (pointer: (size: 12%)))
```]

Die Farbe ist frei, und freier, als sie aussieht: um den Kern liegen ein heller
und ein dunkler Ring, und welchen Grund der Punkt auch trifft -- einer der
beiden trennt ihn davon ab. Gemessen kommt auf heller Folie der dunkle Ring auf
11,20 und auf `themes.night` der helle auf 14,94 -- gleich, welche Farbe der
Kern hat. Ein Verfahren für beide Zahlen, damit zwei Messungen derselben Sache
nicht wie ein Widerspruch aussehen: der Punkt steht in einem Saalfenster von
1600 × 900 auf der Mitte der Bühne und in der Vorgabegröße, das
Bildschirmfoto wird unskaliert gelesen, der Grund ist die häufigste Farbe auf
dem Kreis mit zweieinhalb Radien um die Mitte, die beiden Ringe sind die
häufigsten Farben auf 0,57 und 0,71 Radien, gerechnet nach WCAG 2.1. Die helle
Folie ist dabei das weiße Vorgabepapier. Ein eigenes Grün liest mit
demselben Verfahren 2,14 im Kern und bekommt seine 11,20 trotzdem vom dunklen
Ring. Eine schlecht gewählte Farbe kostet also Auffälligkeit, nicht
Lesbarkeit. Ohne eigene Farbe nimmt der Punkt den Akzent des Decks.

`pointer: false` nimmt ihn ganz weg:

// check: dokument
#show-code[```typ
#show: presentation.with(room: (pointer: false))
```]

Eingebettete Rahmen bleiben bedienbar: sie sind die andere Hälfte des
Zeigermodus und hängen nicht am Punkt. Was mit `false` zurückkommt, ist der
alte Hinweis -- auf einer Folie ohne Einbettung sagt die Sprecheransicht dann
wieder, dass es nichts zu zeigen gibt, denn dann stimmt es wieder.

#info[
  In einem kleinen Sprecherfenster ist die Folienkopie klein und der Punkt
  darin mit ihr: gemessen 2,7 Bildpunkte bei einem Fenster von 800 × 533,
  während im Saal gleichzeitig 42,2 standen -- das bei einem Saalfenster von
  1920 × 1080; bei den 1600 von weiter oben sind es 35,2. Gezeigt wird
  richtig, nur die eigene Rückmeldung ist dann kaum zu sehen. Das ist die
  Kachelgröße und nicht der Punkt -- ein größeres Sprecherfenster behebt es.
]

== Lesezeichen

Das PDF trägt ein Verzeichnis, wie jedes andere Typst-Dokument auch: ein
Eintrag je Folie, Abschnitte darüber, die Titelfolie ganz oben. Im Reader ist
das die Leiste, mit der man springt, statt zu blättern.

Sichtbar ist davon nichts. Jede Folie legt dafür eine Überschrift, der `hide`
die Tinte und `place` den Platz nimmt; sie steht nur da, um ein Lesezeichen zu
tragen. Nötig ist der Umweg, weil die Überschriften, die das Deck in Folien
schneiden, dabei zu Wörterbüchern werden und das Dokument nie erreichen --
ohne die stille Überschrift gäbe es nichts, woraus Typst ein Verzeichnis bauen
könnte.

Eine Überschrift, die ein Deck in einen Folienrumpf schreibt, bekommt *kein*
eigenes Lesezeichen. Sie bekäme sonst eines neben dem der Folie, und unter
`pages: "step"` je Schrittseite noch eines -- derselbe Name mehrfach, auf
Seiten, auf denen er nicht steht. Eine Folie ohne Titel bleibt aus dem
Verzeichnis heraus; ein leerer Eintrag ist schlechter als keiner.

== Was eine Klasse geschrieben hat, auf Papier

Was im Vortrag gezeichnet und getippt wird, kann in das PDF dieser Stunde.
`annotations` nimmt es als das Dokument, das die Laufzeit für eine Klasse
führt. Meist kommt es von außen, und das Deck bleibt, wie es ist:

#show-code(```sh
typst compile vortrag.typ "7a.pdf" \
  --input typstage-annotations="$(cat vortrag.klassen/7a.json)"
```)

Die Typstage-App tut genau das mit „Stunde als PDF“, siehe „Die Stunde als
PDF“. Striche stehen dort, wo sie gezeichnet wurden, `textbox` und
`gap` tragen, was die Klasse hineingeschrieben hat, Tabellen und Diagramme die
gezeigten Werte, und jede Tafel bekommt eine Seite hinter ihrer Folie.

- Das PDF endet mit der letzten Folie, die die Klasse gesehen hat. Was in der
  nächsten Stunde kommt, steht nicht darin.
  `--input typstage-annotations-until=all` setzt alle Folien. Zahlen,
  Verzeichnis und Verweise bleiben in beiden Fällen die des ganzen Decks.
- Nichts fällt weg. Zu langer Text wird kleiner gesetzt; was dann noch nicht
  passt oder zu keiner Folie und keinem Feld mehr gehört, steht am Ende auf
  eigenen Seiten. Eine Ausnahme: Ein Feld in einer früheren Fassung von
  `alternatives` fehlt wie diese Fassung selbst; mit `pages: "step"` steht es da.
- Die HTML-Ausgabe übergeht die Angabe, und ohne sie ist jede Ausgabe, was sie
  immer war.

Im Deck nimmt `annotations` ein Dictionary, Bytes, `path("7a.json")` oder eine
Funktion. Mit der Funktion darf hinter der Eingabe statt des Inhalts ein
Dateiname stehen, falls die Kommandozeile für den Inhalt zu kurz ist: ein Paket
kann keine Datei beim Namen öffnen, das Deck schon.

#show-code[```typ
#show: presentation.with(annotations: p => json(p))
```]

#show-code(```sh
typst compile vortrag.typ "7a.pdf" \
  --input typstage-annotations=vortrag.klassen/7a.json
```)

=== key: ein Name, der den Titel überlebt

Striche finden ihre Folie auch nach einem neuen Export wieder, selbst wenn
Folien dazukamen oder umzogen: sie suchen den Titel. Zwei Folien mit demselben
Titel werden gezählt. Ein Titel, der sich noch ändert oder auf mehreren Folien
steht, braucht einen eigenen Namen. In der Überschriftenschreibweise ist das ein
Label:

#show-code[```typ
== Aufgabe <dritte>
```]

Im Aufruf heißt er `key`, bei `slide` und `section` gleich:

// check: dokument
#show-code[```typ
#presentation(
  section([Üben], key: "ueben"),
  slide(title: [Aufgabe], key: "dritte")[Text.],
)
```]

Ein `key` ist eine Zeichenkette von 1 bis 90 Zeichen oder ein Label und nennt
genau eine Folie. Bekommt eine Folie ihn erst, nachdem auf ihr gezeichnet wurde,
verliert sie ihren alten Namen und damit die Striche; sie stehen dann als nicht
zugeordnet am Ende.

== Was auf dem Papier fehlt -- und was man dafür vorsieht

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Auf der Folie*], [*Auf dem Papier*]),
  [`anim`, `stagger`, `#pause`],
  [alles sichtbar, an derselben Stelle und im selben Platz],
  [`alternatives`],
  [nur die letzte Fassung, im gemeinsamen Kasten],
  [`morph`],
  [der Inhalt der jeweiligen Folie -- die Kette wird zur Rechnung],
  [`embed`, `geogebra`],
  [`fallback`, sonst ein Platzhalter mit `label`; darunter `link`],
  [`video`],
  [das `poster`, sonst eine graue Fläche],
  [`flipbook`],
  [ein einziges Bild: `still` oder `render(0.0)`],
  [`scene`],
  [ein einziges Bild: `still` oder der letzte Halt],
  [`speaker-note`],
  [im Handout bei der Folie, im gewöhnlichen Foliensatz nichts],
  [`ink-area`],
  [die Fläche mit ihrem Raster, leer],
  [`gap`],
  [die leere Lücke; die Lösung nur im Handout für die Lehrkraft],
  [`data-table`, `bar-chart`, `scatter-chart`],
  [leere Zeilen und leere Achsen zum Ausfüllen],
  [`solution`, auch als Angabe an einem Feld],
  [nichts; allein im Handout für die Lehrkraft bei der Folie],
  [`transition`, `bridge-job`],
  [nichts -- sie gehören allein zur Bewegung],
)

#tip[
  Wer weiß, dass ein Handout entstehen wird, setzt `fallback` und `link` gleich
  beim Schreiben der Folie. Nachträglich muss jede eingebettete Stelle noch
  einmal aufgesucht werden.
]

== Die Adresse eines Schritts

Im Adressfeld steht, wo der Vortrag gerade ist -- nicht nur, welche Folie,
sondern welcher Schritt darauf:

#show-code[```typ
// vortrag.html#slide-3      Folie 3, ihr erster Schritt
// vortrag.html#slide-3-2    Folie 3, zweiter Schritt
// vortrag.html#speaker      die Sprecheransicht
```]

Der Link lässt sich kopieren und weitergeben; wer ihn öffnet, steht genau
dort. Die Zahlen sind die der Folien, von eins an gezählt, und ein Schritt,
den es nicht (mehr) gibt, führt auf den letzten seiner Folie statt ins Leere.

#info[
  *Bis 0.1.2 stand dort der laufende Schritt über das ganze Deck* (`#7`). So
  ein Link hielt nur bis zur nächsten eingefügten Folie: Alles dahinter rückte
  weiter. Er wird weiter gelesen, damit alte Lesezeichen gelten, aber nicht
  mehr geschrieben.
]

== Die HTML weitergeben

Zur HTML-Ausgabe gehören zwei Dateien: eine Stilvorlage und die
Laufzeitumgebung, die die Bewegung ausführt. Wo sie herkommen, sagt `assets`:

#show-code[```typ
#show: presentation.with(assets: "inline")                          // Vorgabe
#show: presentation.with(assets: "split")
#show: presentation.with(assets: (cdn: "https://cdn.example.org/ts/"))
```]

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Wert*], [*Wirkung und Anlass*]),
  [`"inline"`], [Beide Dateien stehen im HTML. Eine einzige Datei, die sich
    verschicken, auf einen Stick legen und ohne Netz öffnen lässt. Vorgabe --
    und für den Unterricht meist die richtige Wahl.],
  [`"split"`], [Das HTML verweist auf `typstage-0.7.0.css` und
    `typstage-0.7.0.js` daneben. Angebracht, wo mehrere Vorträge in einem
    Ordner liegen: Der Browser lädt die Laufzeit einmal für alle.],
  [`(cdn: …)`], [Dieselben Namen unter der angegebenen Adresse. Für eine
    Website, die viele Vorträge trägt.],
)

Bei kleinen Decks macht die Laufzeit den größten Teil der Datei aus. Wer viele
kurze Vorträge nebeneinander veröffentlicht, spart mit `"split"` deshalb
spürbar: Das erste Deck zahlt sie, jedes weitere im selben Ordner nichts mehr.
Die Dateinamen führen die Version mit sich, damit kein Browser einen neuen
Vortrag aus einem alten Zwischenspeicher bedient.

Typst legt keine Dateien an: Bei `"split"` und beim CDN müssen die beiden
einmal geschrieben werden. Ihr Inhalt steht in `runtime-files`, und der
Bündel-Export gibt sie im selben Lauf aus:

// check: ganz ziel=bundle
#show-code[```typ
#import "@preview/typstage:0.7.0": *

#document("vortrag.html", title: "Der Satz des Pythagoras")[
  #show: presentation.with(title: [Der Satz des Pythagoras], assets: "split")
  == Eine Folie
  Text auf der Folie.
]

#for datei in runtime-files {
  asset(datei.name, bytes(datei.content))
}
```]

#show-code[```bash
typst compile vortrag.typ ausgabe --format bundle --features bundle,html
```]

Im Ordner `ausgabe` liegen danach `vortrag.html` und die beiden Dateien, auf
die es verweist.

= Das eigene Aussehen

Ziel dieses Kapitels: eine Präsentation, die nach dem eigenen Fach und dem
eigenen Geschmack aussieht -- ohne dass die Bewegung darunter leidet.

== Ein fertiges Theme wählen

Das Aussehen steckt in einem *Theme*: Farben, Schriften, die Form des
Folientitels, der Fortschritt am Rand sowie Titel- und Abschnittsfolie.
Mitgeliefert sind fünf allgemeine und neun für den Unterricht (siehe „Themes
für den Unterricht“). `theme:` wählt eines aus, als Eintrag von `themes` oder
beim Namen:

#show-code[```typ
#show: presentation.with(theme: themes.lesson)
#show: presentation.with(theme: "lesson")      // dasselbe
```]

Die fünf allgemeinen sind für verschiedene Anlässe gemacht und nicht eine Folie
in fünf Farben: Der Titel steht mal frei, mal neben einem Feld, mal in einer
Spalte. `night` und `stage` teilen sich einen Entwurf.

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Theme*], [*Anlass*]),
  [`themes.default`], [Der Vortrag im hellen Saal: großer Titel auf Weiß,
    unten eine Linie mit kräftigem Anfang. Die Vorgabe.],
  [`themes.lesson`], [Der Unterricht: getönte Kästen, deren Überschrift auf
    einer Marke steht, wie im Schulbuch; die Nummer in einem Feld in der Ecke.],
  [`themes.night`], [Der abgedunkelte Raum: tiefer Grund, heller Satz, große
    Schrift. Für wenig Text je Folie.],
  [`themes.editorial`], [Zum Lesen: Antiqua in den Titeln, feine Linien, der
    Titel in einer Spalte links vom Inhalt.],
  [`themes.stage`], [Der große Raum: die helle Schwester von `themes.night`,
    ebenso groß gesetzt und für ebenso wenig Text.],
)

`themes.stage` und `themes.night` setzen den Fließtext in 27 pt, damit man ihn
aus der letzten Reihe liest. Darum passt weniger auf die Folie als unter
`themes.default` mit 22 pt: ein Kasten und zwei, drei Zeilen sind genug.

`themes.editorial` stellt den Titel in die Spalte links, wo der Inhalt daneben
Platz hat, und sonst über den Inhalt: bei einem Bild oder Raster, das die ganze
Breite braucht, und bei einem Wort, das für die Spalte zu lang ist. Sollen die
Titel eines Abschnitts alle gleich stehen, setzt `#title-above` ihn auf einer
Folie von Hand darüber:

#show-code[```typ
== Der Titel über dem Inhalt
#title-above
Der Inhalt hat jetzt die ganze Breite.
```]

Seit 0.7.0 sehen die mitgelieferten Themes anders aus. Wie sie bis 0.6.0 waren,
steht unter `themes.legacy`: `themes.legacy.default`, `themes.legacy.klar` und so
fort, beim Namen `theme: "legacy.klar"`. Dort gibt es auch `themes.legacy.plain`
noch, das als aktuelles Theme entfallen ist: `themes.plain` bricht den Bau ab,
`theme: "plain"` ebenso. Am nächsten kommt ihm heute `themes.default` mit
`palette: palettes.mono`. Diese vierzehn sind veraltet und
werden nicht mehr weiterentwickelt; sie sind für Decks da, die ihr Bild behalten
sollen.

== Themes für den Unterricht

Neun weitere sind für das Klassenzimmer gemacht. Sie teilen dieselben
Bausteine und zeichnen sie jedes auf seine Art: eine Fachfarbe, die Zeile
„Mathematik · Klasse 7“ über dem Titel der Titelfolie, das Kürzel der Klasse
als Marke und die Foliennummer in der Fachfarbe.

#show-code[```typ
#show: presentation.with(theme: "labor", class: "MA-07")
#show: presentation.with(theme: "riso", class: "PH-9")
#show: presentation.with(theme: themes.atlas, accent: rgb("#13866f"))
```]

#table(
  columns: (auto, 1fr, auto),
  stroke: 0.5pt + luma(180),
  table.header([*Theme*], [*Aussehen*], [*Schriften*]),
  [`klar`], [Haarlinien statt Flächen, quadratische Marken], [Avenir Next],
  [`atlas`], [Titelkarte in der Fachfarbe, runde Ecken], [Myriad Pro],
  [`skizze`], [Handschrift, Titel auf Klebeband, Kürzel auf schrägem Zettel],
    [Playpen Sans, \ SF Pro Rounded \ oder Fira Sans],
  [`labor`], [gerahmte Leiste mit Messskala, Marken in Festbreite],
    [Fira Sans, Fira Code],
  [`kontur`], [dicke Rahmen, harte versetzte Schatten, fette Versalien],
    [Futura, \ Helvetica Neue],
  [`leiste`], [ein Band an der Außenkante trägt Kürzel und Nummer],
    [Montserrat, Lato],
  [`riso`], [Zweifarbdruck: Fachfarbe und Pink, Rasterpunkte],
    [Rockwell, PT Sans],
  [`bauhaus`], [Kreis, Quadrat und Dreieck als Signet und als Nummern],
    [Gill Sans, Futura],
  [`siegel`], [Pergament und Siegelrot, Chiffrierscheibe, Wachssiegel als
    Nummern, der Titel noch einmal in Caesar-Schrift],
    [Big Caslon, \ Iowan Old Style, \ American Typewriter],
)

Formeln stehen in allen neun in Fira Math. Die Schriften liefert das Paket
nicht mit: Fehlt eine, meldet Typst das als Warnung (`unknown font family`) und
nimmt seine eigene. Nur `skizze` nennt selbst einen Ersatz: ohne SF Pro Rounded
steht der Text in Fira Sans, die Warnung kommt trotzdem. `examples/schul-themes.typ` zeigt ein Deck in jedem der
neun, `--input theme=labor --input class=MA-07` wählt aus.

=== `class:` und die Fachfarben

`class:` nimmt ein Klassenkürzel wie `MA-07`, `PH-9` oder `IF-11`. Die
Buchstaben geben die Farbe, die Zahl den Jahrgang: bis 10 steht „Klasse 7“ über
dem Titel, ab 11 „Jahrgang 11“.

#show-example(
  rendered: {
    import "../src/lib.typ": subject-accents, subject-names
    table(
      columns: (auto, auto, auto),
      stroke: none, align: horizon, inset: 4pt,
      ..subject-accents.pairs().map(((k, c)) => (
        raw(k),
        block(width: 1.5cm, height: 0.5cm, fill: c, radius: 2pt),
        subject-names.at(k),
      )).flatten(),
    )
  },
  source: ```typ
  #import "@preview/typstage:0.7.0": *
  #subject-accents.MA       // die Fachfarbe, als Farbe
  #subject-names.MA         // "Mathematik"
  #subject-line("MA-07")    // "Mathematik · Klasse 7"
  #class-accent("MA-07")    // die Fachfarbe zum Kürzel
  ```,
  width: 12cm,
)

Ein unbekanntes Fach bekommt das Blau der Mathematik und keine Zeile über dem
Titel. `accent:` geht vor der Fachfarbe, eine Palette vor beiden. `siegel`
behält sein Rot auch mit `class:`, denn es gehört zum Bild; `accent:` färbt
auch dort um. Die fünf allgemeinen Themes nehmen `accent:` ebenso, aus `class:`
nehmen sie keine Farbe.

== Ein Theme abwandeln

Ein Theme ist ein Wörterbuch. `+` schreibt einzelne Einträge um -- der
kürzeste Weg zur eigenen Schulfarbe:

#show-code[```typ
#show: presentation.with(theme: themes.lesson + (accent: rgb("#2f7d32")))
```]

Wer alles selbst bestimmen will, baut mit `theme()` eines von Grund auf. Ohne
Argument kommt die Vorgabe heraus; jedes gesetzte Argument ändert eine Sache:

#show-code[```typ
#let schule = theme(
  paper: rgb("#fbfaf6"),
  ink: rgb("#1c2126"),
  strong: rgb("#2b4c7e"),     // Titel, Kartenkopf, Abschnittsfläche
  accent: rgb("#e0762a"),     // Striche, Fortschritt, Merkkasten
  muted: rgb("#6b7280"),      // Fußzeile, Untertitel
  font: ("Source Sans 3", "DejaVu Sans"),
  size: 20pt,                 // Fließtext auf der Folie
  title-size: 26pt,
  header: "plain",
  rule-size: 3pt,
  footer: "fraction",
  progress: "tick",
)

#show: presentation.with(theme: schule)
```]

Die drei Bauformen der gewöhnlichen Folie -- für `header` und `footer` nur die
fertigen, beide nehmen auch eine Funktion:

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Eintrag*], [*Werte*]),
  [`header`], [`"band"` -- farbiger Balken über die ganze Breite;
    `"plain"` -- Titel auf dem Papier, mit `rule-size` eine Linie darunter;
    `"run"` -- Kopfzeile wie im Schulbuch: Nummer links, Abschnitt rechts,
    Haarlinie darunter. Sie liegt in der Ebene der Fußzeile und wandert beim
    Blättern nicht mit.],
  [`footer`], [`"fraction"` (3 / 12), `"number"` (3), `"center"` (mittig)
    oder `"none"`; `footer-rule` legt eine Haarlinie darüber.],
  [`progress`], [`"bar"` (wachsender Balken unten), `"top"` (dasselbe oben),
    `"tick"` (wandernde Marke auf einer Schiene) oder `"none"`.],
)

`box` sagt, wie eine `card` gebaut ist. `"bar"` ist die Vorgabe: weiße Fläche,
dünner Rahmen, farbiger Streifen mit versalem Etikett darüber. `"label"` kommt
aus dem Schulbuch: keine Kante, keine Rundung, getönte Fläche, Beschriftung in
der Farbe im Kasten. Die Tönung folgt der mitgegebenen Farbe; ohne eigene Farbe
gilt `surface`. `box` wirkt nur in einem Theme, das seine Kästen nicht selbst
zeichnet. Die mitgelieferten bringen mit `card` und `callout` eigene Zeichner mit
und lassen `box` liegen; `themes.default + (card: none, callout: none, box:
"label")` holt die fertigen Bauformen zurück.

Wem die fertigen Bauformen nicht reichen, der zeichnet selbst. So sind auch die
neun Unterrichts-Themes gebaut:

- `header: (t, titel, geo, folie) => content` -- der ganze Kopf der
  gewöhnlichen Folie; `band-height` sagt dann, wo der Rumpf beginnt. Bricht ein
  Titel um, wächst die Höhe hier nicht mit wie bei `"band"` und `"plain"`:
  `band-height` muss für zwei Zeilen reichen, oder der Titel bleibt kurz.
- `footer: (t, info, geo) => content` -- die Nummer und was sonst beim Blättern
  stehen bleibt.
- `derive: p => (strong: p.accent)` -- Farben, aus den gerade geltenden
  abgeleitet, sodass sie `accent:`, `class:` und einer Palette folgen.
- `math-font:` -- die Formelschrift, im Rumpf wie in den Titeln.

Braucht die Zeichnung auf einer Seite mehr Platz, bringt das Theme mit `margin:`
eigene Ränder mit, als Länge oder je Seite: `margin: (right: 44pt)`. Was es
nicht nennt, bleibt bei 32pt. `leiste` hält so ihre Randleiste frei. Ein
`margin:` an `presentation` ersetzt den Rand des Themes ganz.

Weitere Einträge steuern die Karten (`surface`, `border`), hell auf dunkel
(`inverted`), die Luft um den Rumpf (`head-gap`, `foot-gap`, `band-height`)
sowie `title-slide` und `section` -- zwei ganze Bilder als Funktionen
`(t, s, geo) => content`. Die vollständige Liste steht in der API-Referenz.

== Eine Palette wählen

Ein Theme sagt, wie eine Folie *gebaut* ist; eine *Palette* sagt, welche Farbe
sie hat. `presentation` nimmt die Palette getrennt entgegen, und sie
überschreibt nur die Einträge, die dastehen:

#show-code[```typ
#show: presentation.with(theme: themes.lesson, palette: (accent: blue))
#show: presentation.with(theme: themes.lesson, palette: palettes.dark)
```]

Eine Palette trägt acht Einträge, genau die Farbeinträge eines Themes: `paper`
der Grund der Folie, `ink` der Fließtext, `strong` die tragende dunkle Farbe für Flächen,
`accent` die Signalfarbe, `muted` das Nebensächliche, `surface` der Grund einer
Karte, `border` deren Kante und `inverted`, ob heller Satz auf dunklem Grund
steht. `strong` ist eine Farbe für Flächen, keine Schriftfarbe: In `themes.night` ist
sie dunkel und auf dem dunklen Grund nicht zu lesen. Für ein farbiges Wort nimm
`accent`. Einen Eintrag, den es nicht gibt, weist das Paket ab:
`palette: (acent: blue)` bricht mit einer Meldung ab.

Fünf Paletten sind mitgeliefert. Jede läuft mit jedem Theme:

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Palette*], [*Woher*]),
  [`palettes.light`], [Schwarz auf fast weißem Grund mit warmem Akzent, die
    Farben der Vorgabe bis 0.6.0.],
  [`palettes.mono`], [Das Grau von `themes.legacy.plain`, zwei Töne verschoben.],
  [`palettes.textbook`], [Zinnober und Blau auf Weiß, die Schulbuchfarben von
    `themes.legacy.lesson`, ein Grau verschoben.],
  [`palettes.parchment`], [Das Werkdruckpapier von `themes.legacy.editorial`,
    zwei Töne verschoben.],
  [`palettes.dark`], [Ein dunkler Grund mit hellem Satz, nach
    `themes.legacy.night`, mit tieferem Akzent.],
)

Daraus folgt: *ein weiteres dunkles Theme braucht es nicht, weil Dunkelheit
eine Palette ist und keine Gestaltung.* `themes.lesson` mit `palettes.dark`
ist weiterhin der Unterrichtsentwurf, nur dunkel. `themes.night` bleibt
trotzdem ein Theme: Es ist auch anders gebaut, mit größerer Schrift und einer
Fußleiste.

#warning[
  `title-fill` und `rule-fill` sind keine Paletteneinträge. Ob sie einer
  Palette folgen, entscheidet das Theme; alle mitgelieferten lassen sie
  folgen, entweder als Funktion der Palette (`title-fill: p => p.strong`) oder
  als `none`, was den Akzent meint. `themes.X.title-fill` *auszulesen* liefert
  deshalb eine Funktion, `rule-fill` liefert `none`. Wer dort eine feste Farbe
  *hinschreibt*, behält sie unter jeder Palette.
]

== Die Farben eines Themes

Dieselben acht Einträge, die eine Palette trägt, belegen die fünf allgemeinen
Themes verschieden:

#show-example(
  rendered: {
    import "../src/lib.typ": themes
    let feld(c) = block(width: 1.5cm, height: 0.8cm, fill: c,
                        stroke: 0.4pt + luma(70%), radius: 2pt)
    table(
      columns: (auto, auto, auto, auto, auto),
      stroke: none,
      align: (left + horizon, center, center, center, center),
      inset: 5pt,
      table.header([], raw("paper"), raw("strong"), raw("accent"), raw("muted")),
      ..("default", "lesson", "night", "editorial", "stage").map(n => {
        let t = themes.at(n)
        (raw(n), feld(t.paper), feld(t.strong), feld(t.accent), feld(t.muted))
      }).flatten(),
    )
  },
  source: ```typ
  #import "@preview/typstage:0.7.0": themes
  #themes.night.accent      // die Signalfarbe des Themes, als Farbe
  ```,
  width: 12cm,
)

`card` und `callout` holen sich ihre Farben selbst aus dem laufenden Theme; ein
Themewechsel färbt sie mit um. Eine einzelne Karte nimmt `color:` und `fill:`
entgegen.

#tip[
  Eine eigene Bedeutungsfarbe -- blau für die Funktion, orange für ihre
  Steigung -- legt man einmal oben in der Datei fest und gibt sie überall mit:
  `card(color: …)`, `callout(color: …)`, `ggb-style(color: …)`.
]

Unabhängig vom Theme gibt das Paket vier Farbkonstanten heraus -- `dark`,
`accent`, `paper` und `muted`, die Farben des Vorgabe-Aussehens. Wer das Theme
wechselt, greift besser auf dessen Einträge zu.

== Eine Folie umdrehen

Für die eine Folie, die nur eine große Zahl trägt, gibt es `invert`. Der Grund
wird zur Schriftfarbe der Palette, der Satz zu ihrem Grund; `muted`, `border`
und `surface` mischen sich aus beiden, `strong` und `accent` gehen unverändert
mit. Kopf, Fuß, Foliennummer, Fortschritt, Karte und Merkkasten ziehen mit.

In der Überschriftenschreibweise steht `#invert` im Rumpf der Folie, so wie
`#pause`:

#show-code[```typ
== Erreicht bis 2026
#invert
#statement[74 %]
```]

In der Argumentschreibweise ist es ein Argument von `slide`:

// check: argument
#show-code[```typ
#slide([Erreicht bis 2026], invert: true)[#statement[74 %]]
```]

#warning[
  Nur eine gewöhnliche Folie dreht sich um. Titel- und Abschnittsfolie sind
  ganze Bilder, die das Theme selbst malt; sie nehmen das Argument nicht an.

  Die Marke `#invert` wird überall gefunden, wo der Rumpf begehbar ist -- auch
  in Blöcken, Tabellenzellen, Rastern, in der Folienüberschrift und hinter
  `#set`- und `#show`-Regeln. *Nicht* gefunden wird sie, wo der Inhalt an eine
  Closure geht. Nachgemessen sind das neun: `context`, `fit`, `anim`, `card`,
  `callout`, `tiles`, `cue`, `stagger` und `alternatives`. Die Folie bleibt
  dann ohne Meldung stehen; wer eine davon braucht, schreibt
  `slide(invert: true)`.
]

== Der Kontrastvertrag

Die mitgelieferten Paletten werden gemessen, bevor sie ausgeliefert werden.
Gerechnet wird der WCAG-2-Kontrast, geprüft werden sieben Paarungen:

#table(
  columns: (auto, auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Paarung*], [*Mindestens*], [*Wofür*]),
  [`ink` auf `paper`], [4,5], [Fließtext auf der Folie],
  [`ink` auf `surface`], [4,5], [Fließtext in einer Karte],
  [`muted` auf `paper`], [4,5], [Fußzeile, Untertitel, Kopfzeile],
  [`accent` auf `paper`], [3,0], [Striche, Fortschritt, Marke],
  [`accent` auf `ink`], [3,0], [dasselbe auf einer umgedrehten Folie],
  [`accent` auf Schwarz], [3,0], [die Überzeit der Vollbilduhr],
  [`border` auf `paper`], [1,2], [Haarlinien],
)

Die vorletzte fällt aus der Reihe: ihr Grund ist keine Rolle der Palette,
sondern Schwarz selbst -- die Vollbilduhr ist schwarz von Rand zu Rand, was
immer die Palette sagt. Geprüft wird jede der fünf Paletten *und* ihre
umgedrehte Form, als `assert` beim Laden des Pakets; eine Farbe, die den
Vertrag verletzt, bricht den Bau mit der Zahl, die sie verfehlt hat.

#warning[
  *Der Vertrag gilt nur für die mitgelieferten Paletten.* Eine eigene Palette
  wird nicht geprüft -- weder gewarnt noch umgefärbt. `palette-report(…)` gibt
  dieselbe Messung als Liste zurück:

  #show-code[```typ
  #for f in palette-report((paper: white, ink: black, surface: white,
                            muted: luma(55%), accent: blue, border: luma(86%))) [
    #f.pair: #calc.round(f.ratio, digits: 2) (will #f.min) #f.ok \
  ]
  ```]

  `contrast(a, b)` ist die Rechnung selbst und nimmt zwei beliebige Farben.
]

*Und nicht jedes Theme besteht ihn:*

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Theme*], [*Was durchfällt*]),
  [`themes.default`], [`accent` auf `ink` misst 2,64 statt 3,0],
  [`themes.lesson`], [`accent` auf `ink` misst 2,98 statt 3,0],
  [`themes.night`], [`accent` auf `ink` misst 2,04 statt 3,0],
  [`themes.legacy.plain`], [`muted` auf `paper` misst 3,35 statt 4,5;
    `accent` auf `ink` misst 1,27 statt 3,0],
  [`themes.editorial`], [`accent` auf `ink` misst 2,45 statt 3,0, auf Schwarz
    2,92],
  [`themes.stage`], [`accent` auf `ink` misst 1,62 statt 3,0, auf Schwarz
    1,86],
  [`themes.siegel`], [`accent` auf `ink` misst 1,79 statt 3,0, auf Schwarz
    2,36],
  [die übrigen Unterrichts-Themes], [nichts, gemessen mit dem Blau der
    Mathematik],
)

Auf dem Papier halten alle aktuellen Themes. `accent` auf `ink` betrifft die
umgedrehte Folie; dort hellen `default`, `night`, `editorial` und `stage` den Akzent selbst auf
(`derive-inverted`). Wer die Zahlen einhalten will, legt eine Palette darüber:

#show-code[```typ
#show: presentation.with(theme: themes.editorial, palette: palettes.parchment)
```]

#warning[
  *Aus der Füllfarbe wird nicht auf die Schriftfarbe geschlossen.* Ein mattes
  Salbeigrün wie `#aebdb3` sieht für eine Helligkeitsregel "hell" aus, aber
  Weiß darauf misst 1,96 zu 1 -- weit unter den 4,5, die Fließtext will.
  Deshalb färbt das Paket nirgends automatisch um.

  Die eine Ausnahme steht im Theme: Wo ein Theme `strong` als *Schrift* setzt
  -- die Überschrift in `themes.legacy.lesson`, der Abschnittstitel in
  `themes.legacy.plain` --, wählt es zwischen `strong` und `ink` nach dem gemessenen
  Kontrast gegen den Grund.
]

== Die Leinwand

`presentation` bestimmt das Format der Folie:

#show-code[```typ
#show: presentation.with()                              // 16:9, die Vorgabe
#show: presentation.with(width: 800pt, height: 600pt)   // 4:3
#show: presentation.with(margin: 48pt)                  // mehr Luft
```]

Ohne Angabe ist die Folie 16:9 auf A4-Breite. So trägt sie den Text in
derselben körperlichen Größe wie eine Handout-Seite. `height` ergibt jedes
andere Verhältnis, `margin` den Abstand zum Rand: eine Länge oder je Seite,
`(x: 48pt, y: 32pt)`; eine Seite, die dort fehlt, hat keinen Rand. Vorgabe sind
32pt, bei `leiste` rechts 44pt.

Alles, was das Theme zeichnet, skaliert mit der Breite mit: eine halb so breite
Präsentation sieht gleich aus, nur kleiner. Anders wird das Layout nur durch
das *Verhältnis*, und der Browser passt Bühne, Übersichtsbildchen und gedruckte
Seiten darauf ein.

== Typografie

Schrift und Schriftgröße kommen aus dem Theme (`font`, `size`, `title-font`,
`title-size`). Für alles Weitere -- Absätze, eigene Show-Regeln -- gibt es den
Haken `style`: eine Funktion, die um jeden Folienrumpf gelegt wird.

#show-code[```typ
#show: presentation.with(
  style: it => {
    set par(leading: 0.68em, spacing: 0.85em)
    show math.equation: set text(size: 1.05em)
    it
  },
)
```]

#warning[
  Alles, was über Größe, Farbe, Schrift, Schnitt, Lage, Sprache und
  Schreibrichtung des Textes hinausgeht, gehört in `style` und nicht in eine
  `#set`-Regel im Dokument. Im
  Browser wird jedes bewegte Element ein zweites Mal gesetzt, in einem eigenen
  Rahmen, der die `#show`-Regeln der Folie nicht kennt. `style` liegt auf
  beidem. Eine Ausnahme reicht typstage selbst hinüber, die Nummerierung von
  `figure`, `math.equation` und `heading`: ein
  `#set math.equation(numbering: "(1)")` im Dokument nummeriert eine Gleichung
  im bewegten Element wie auf Papier. Eine `#show`-Regel dagegen, die
  nummeriert oder zählt, erreicht es nicht, und dann stimmen im Browser auch
  die Nummern der Folien danach nicht mehr: mit
  `#show math.equation.where(block: true): set math.equation(numbering: "(1)")`
  im Dokument stand eine Gleichung zwei Folien hinter einem `anim` und einem
  `alternatives` im Browser bei (2), auf Papier bei (5). In `style` stimmt sie.

  Für die Formen, die typstage selbst zeichnet, gibt es einen zweiten Weg:
  Label-Regeln vor `#show: presentation`. Sie erreichen auch Kopf, Fuß und
  Titelfolie. Siehe /Labels: jede gebaute Form ansprechen/ weiter unten.
]

#tip[
  Ein Folienrumpf ist ein Kasten fester Höhe. Ein `style`, der ihn zwischen
  zwei Bruchteilsabstände setzt, rückt auch eine kurze Folie in die senkrechte
  Mitte:

  ```typ
  style: it => { v(1fr); it; v(1fr) }
  ```

  Zentriert wird mit Abständen, nicht mit `align`: Als Stilregel schlüge
  `align` bis in jede Rasterzelle durch, und das Aufzählungszeichen eines
  zweizeiligen Punktes rutschte neben dessen zweite Zeile.
]

== Von rechts nach links

Ein Deck auf Arabisch, Hebräisch, Persisch oder Urdu braucht eine Zeile, und
die ist Typsts eigene:

#show-code[```typ
#set text(lang: "fa")
#show: presentation.with(title: [چهار مثلث در یک مربع])
```]

`lang` genügt für eine Sprache, die Typst von rechts liest; `#set text(dir:
rtl)` sagt es für jede andere ausdrücklich. Absätze, Listen und Spalten dreht
Typst selbst um. typstage dreht um, was es von Hand zeichnet: den Titel im
Band, die Marken und Linien von `card` und `callout`, die Nummer im Fuß, die
Fortschrittsleiste, Titel- und Abschnittsfolien. `alternatives`, `build` und
`tiles` setzen an `start` an, und das ist in so einem Deck die rechte Kante;
ein `callout` ohne `title:` trägt seine Beschriftung auf Arabisch, Persisch
oder Hebräisch.

Die Regel steht *vor* der Show-Regel. Dahinter erreicht sie noch jeden
Folienrumpf und jedes bewegte Element, aber nicht Titelfolie,
Abschnittsfolien und Fuß: die werden außerhalb des Rumpfes gezeichnet und
läsen weiter von links.

Nicht gespiegelt werden die Übergänge. Ein `"slide"` kommt weiter von rechts
herein; `from: "left"` dreht ihn um, wo das besser liest.

== Bausteine für den Folienrumpf

Sechs Bausteine für den Rumpf. Es sind Inhaltsfunktionen, keine eigenen
Folienarten: sie lassen sich schachteln, in eine Rasterzelle setzen und mit
`anim` einblenden.

=== card -- der benannte Kasten

#show-example(
  rendered: {
    import "../src/lib.typ": card
    card(title: [Potenzfunktion])[$f(x) = x^n$ mit $n in NN$.]
  },
  source: ```typ
  #card(title: [Potenzfunktion])[$f(x) = x^n$ mit $n in NN$.]
  ```,
  width: 11cm,
)

`number:` setzt eine Nummer davor -- für Ablaufpläne, bei denen die
Nummer zur Sache gehört. `color:` färbt den Streifen, `fill:` die Fläche.

#show-example(
  rendered: {
    import "../src/lib.typ": card
    card(number: 2, title: [Zweiter Schritt])[Ableiten, dann einsetzen.]
  },
  source: ```typ
  #card(number: 2, title: [Zweiter Schritt])[Ableiten, dann einsetzen.]
  ```,
  width: 11cm,
)

=== callout -- der Merksatz

#show-example(
  rendered: {
    import "../src/lib.typ": callout
    callout[Der Exponent entscheidet über die Symmetrie.]
  },
  source: ```typ
  #callout[Der Exponent entscheidet über die Symmetrie.]
  ```,
  width: 11cm,
)

`title:` ändert die Überschrift (Vorgabe "Merke"), `color:` die Farbe;
`title: none` lässt sie weg.

Was ein Kasten bedeutet, sagt `kind:`. Er bekommt damit Farbe, Symbol und
Überschrift seiner Art, in jedem Theme auf dessen Weise:

#show-example(
  rendered: {
    import "../src/lib.typ": callout
    callout(kind: "warning")[Erst kürzen, dann multiplizieren.]
    callout(title: [Beispiel 2])[Aus $6/8$ wird $3/4$.]
  },
  source: ```typ
  #callout(kind: "warning")[Erst kürzen, dann multiplizieren.]
  #callout(title: [Beispiel 2])[Aus $6/8$ wird $3/4$.]
  ```,
  width: 11cm,
)

Es genügt auch der Titel, wenn er mit einem bekannten Wort beginnt:
`title: [Achtung]` sieht aus wie `kind: "warning"`, `title: [Beispiel 2]` wie
`kind: "example"`. Gelesen werden Wörter wie Merke, Regel, Satz, Beispiel,
Achtung, Vorsicht, Tipp und Hinweis, dazu die englischen. Soll ein solcher
Titel nichts bedeuten, nennt `kind: "memo"` die Art. Die Überschrift einer Art
folgt der Sprache des Decks:

#table(
  columns: (auto, auto, auto),
  stroke: 0.5pt + luma(180),
  table.header([*`kind:`*], [*Deutsch*], [*Englisch*]),
  [`"memo"`], [Merke], [Remember],
  [`"example"`], [Beispiel], [Example],
  [`"tip"`], [Tipp], [Tip],
  [`"warning"`], [Achtung], [Caution],
  [`"danger"`], [Gefahr], [Danger],
  [`"error"`], [Fehler], [Mistake],
  [`"question"`], [Frage], [Question],
  [`"idea"`], [Idee], [Idea],
  [`"success"`], [Erledigt], [Done],
  [`"experiment"`], [Experiment], [Experiment],
  [`"goal"`], [Ziel], [Goal],
  [`"info"`], [Info], [Info],
  [`"abstract"`], [Einführung], [Introduction],
  [`"conclusion"`], [Zusammenfassung], [Summary],
  [`"notify"`], [Mitteilung], [Notice],
)

Achtung, Gefahr und Fehler sind sonst orange oder rot. Neben einer Fachfarbe,
die selbst rot oder orange ist, etwa in Physik oder Deutsch, höben sie sich nicht
ab; dort sind sie warngelb mit dunkler Schrift. In `editorial`
und `skizze` bleiben sie rot; ihr Rand hebt sie ab. `color:` geht vor. Unter
`themes.legacy` liest niemand den Titel; `kind:` gibt dort Farbe und Überschrift,
aber kein Symbol.

=== side-by-side -- zwei Spalten

Links die Zeichnung oder das Applet, rechts der Text:

#show-example(
  rendered: {
    import "../src/lib.typ": *
    side-by-side(
      card(title: [Gerader Exponent])[Achsensymmetrisch zur $y$-Achse.],
      stagger[
        - $f(-x) = f(x)$
        - Wertemenge $W = [0; oo[$
      ],
    )
  },
  source: ```typ
  #side-by-side(
    card(title: [Gerader Exponent])[Achsensymmetrisch zur $y$-Achse.],
    stagger[
      - $f(-x) = f(x)$
      - Wertemenge $W = [0; oo[$
    ],
  )
  ```,
  width: 13cm,
)

`split:` nimmt die Spaltenbreiten; die Vorgabe gibt der ersten etwas mehr. Mehr
als zwei Spalten sind erlaubt -- dann bekommen alle dieselbe Breite, sofern
`split:` nicht ebenso viele Werte nennt.

`equal: true` macht alle Spalten gleich hoch; ohne das steht jeder Kasten so
hoch wie sein eigener Text. Ein `height: 100%` im Kasten täte es nicht, weil
ein Prozentmaß gegen die *Region* auflöst und nicht gegen die Rasterzeile;
deshalb wirkt `equal` nur auf `card` und `callout`. Soll einer davon
aufgedeckt werden, gehört das `anim` in den Kasten, `card[#anim[…]]`, und nicht
der Kasten in ein `anim`: im Browser steht ein aufgedeckter Kasten nur so hoch
wie sein eigener Text.

=== tiles -- das Kachelraster

Jede Kachel erscheint einen Schritt nach der vorigen.

#show-example(
  rendered: {
    import "../src/lib.typ": *
    tiles(
      card(title: [eins])[Beobachten],
      card(title: [zwei])[Vermuten],
      card(title: [drei])[Begründen],
    )
  },
  source: ```typ
  #tiles(
    card(title: [eins])[Beobachten],
    card(title: [zwei])[Vermuten],
    card(title: [drei])[Begründen],
  )
  ```,
  width: 13cm,
)

`columns:` legt die Spaltenzahl fest (Vorgabe: bis zu drei). `stride: 0` lässt
alle im selben Schritt erscheinen und staffelt nur über `stagger` in
Millisekunden -- dann läuft eine Welle durch das Raster. Deckt eine Kachel
selbst etwas auf, rücken die Kacheln dahinter nach, wie die Stücke eines
`stagger`:

In einem Theme, das seine Kästen selbst zeichnet, werden die Kästen einer Zeile
gleich hoch, wenn alle Kacheln `card` oder `callout` sind.

#show-code(```typ
#tiles(stride: 0, stagger: 90, [A], [B], [C], [D])
```)

`duration:` und `easing:` sind die von `anim` und gelten für jede Kachel
gleich. Ohne Angabe gilt die Dauer der Präsentation.

#show-code(```typ
#tiles(duration: 500, easing: "out-back", [A], [B], [C])
```)

=== statement -- die große Aussage

#show-example(
  rendered: {
    import "../src/lib.typ": statement
    statement[$ a^2 + b^2 = c^2 $]
  },
  source: ```typ
  #statement[$ a^2 + b^2 = c^2 $]
  ```,
  width: 11cm,
)

`statement` fordert die volle Breite an und zentriert darin -- genau das, woran
ein blankes `align(center, …)` in einem verfolgten Element scheitert.

=== fit -- den Inhalt auf seinen Platz rechnen

Für das eine Stück, dessen Größe nicht im Deck steht: die breite Tabelle aus
der Auswertung, das erzeugte Diagramm, die Liste aus einer Datendatei. Ohne
`fit` läuft so ein Block über den Rand, und im Browser wird abgeschnitten, was
übersteht.

// check: folgen pre=tabelle
#show-code(```typ
== Ergebnisse der Regression
#fit(wrap: false, meine-tabelle)
```)

`fit` misst den Block gegen den Platz, an dem er steht, und skaliert ihn
geometrisch. Gerechnet wird beim Übersetzen, das Ergebnis steht in HTML und PDF
gleich.

*Erst die Breite anbieten, dann verkleinern.* Der Block bekommt die volle
Breite angeboten, bevor gemessen wird; ein Absatz bricht dann um, statt zu
schrumpfen. Eine Tabelle oder Zeichnung ordnet sich dabei selbst um, und das
ändert das Bild statt seiner Größe -- `wrap: false` misst sie so, wie sie
steht. Das ist die eine Angabe, die man vor dem ersten Gebrauch kennen sollte.

*Es verkleinert nur.* `grow: true` bläst auch auf, was kleiner ist als sein
Platz; `shrink: false` lässt nur das Vergrößern übrig.

#show-code(```typ
#fit(grow: true)[42%]
```)

`width` und `height` nehmen `auto`, eine Länge oder einen Anteil. Bei
`height: auto` nimmt sich der Block, was unter dem übrigen Inhalt der Folie
übrig bleibt. In einem `card` wird der Kasten damit folienhoch, unten
abgeschnitten, und *was nach dem `card` steht, fällt von der Folie* -- dort
gibt man `height:` deshalb ausdrücklich an.

#warning[
  *Keine Einblendung im `fit`.* Ein `pause` findet sich nur, indem der
  Folienrumpf abläuft, und ein gemessener Block ist eine Closure, die dieser
  Lauf nicht erreicht -- die Schritte fielen ohne Meldung weg. Ein gemessener
  Block hat außerdem keine feste Höhe, an der ein verfolgtes Element seine
  Größe festmacht.

  `fit` bricht deshalb ab, mit Namen und Rat, für `pause`, `anim`, `stagger`,
  `alternatives`, `morph`, `tiles`, `video`, `embed`, `flipbook`, `build`,
  `scene`, `camera` und `cue` -- auch dann, wenn das `fit` in einem anderen
  `fit` steckt. Der
  Ausweg: das `fit` *innerhalb* der Einblendung setzen, nicht darum herum:

  // check: folie pre=tabelle fehlt=2 weil=cannot_stand_inside_fit
  ```typ
  #anim(fit(wrap: false, meine-tabelle))   // so
  #fit(anim(meine-tabelle))                // nicht so
  ```
]

`speaker-note` und `bridge-job` dürfen im `fit` stehen. Umgekehrt nicht: Ein
`fit` in einer Notiz oder Lösung bricht mit einer Meldung ab; das Pult passt
ihre Größe selbst an.

Die Rechnung dahinter ist von mosaic übernommen, das sie aus Touying 0.7.4 hat;
Touying schreibt die Arbeit daran Andreas Kröpelin (Polylux PR #91) und ntjess
zu.

=== overflow -- der Prüflauf vor dem Vortrag

`fit` richtet den einen Block, dessen Größe man ahnt. `overflow` beantwortet
die Frage, die man nicht Folie für Folie stellen kann: läuft irgendwo in diesem
Deck etwas über seinen Platz?

#show-code(```typ
#show: presentation.with(overflow: "error")
```)

Standardmäßig aus, gedacht für einen Lauf vor dem Vortrag. Ein Bauskript muss
dafür kein Deck anfassen, sondern hebt die Einstellung von der Kommandozeile
an:

#show-code(```sh
typst compile --features html --format html \
  --input typstage-overflow=error deck.typ deck.html
```)

Die Eingabe hebt an, sie senkt nie ab: es gilt die strengere der beiden
Angaben, `"none"` < `"record"` < `"error"`.

/ `"none"`: es wird nichts gemessen. Der Vorgabewert.
/ `"error"`: das ganze Deck wird gebaut, und dann bricht es mit *allen* Stellen
  auf einmal ab statt mit der ersten.
/ `"record"`: es baut durch und legt je Fund einen abfragbaren Datensatz ab.
  Typst gibt einem Paket keinen Warnkanal, `"record"` gibt also nichts aus.

Die Meldung nennt Folie, Schritt und das Maß (hier gekürzt):

#show-code(```
error: assertion failed: typstage: 2 slides run over the room the body has. …
  slide 2, from step 1 at the earliest: 311.14pt too tall, 675.76pt of content in 364.61pt of room
  slide 3, from step 2 at the earliest: 296.49pt too tall, 661.1pt of content in 364.61pt of room
Shorten the slide, split it, or put the block that does not fit into fit(). …
```)

"at the earliest" steht da, weil eine Folie auf Schritt eins genauso hoch ist
wie auf Schritt fünf: jedes verfolgte Element hält von Anfang an seinen vollen
Platz. Der Schritt ist eine untere Schranke, die *Folie* stimmt immer. Auf
Papier gibt es keinen Schritt, dort steht `step: 0`.

Die Datensätze holt man mit `typst eval`, und dafür muss das Deck auf
`overflow: "record"` stehen -- auf `"error"` bricht auch dieser Befehl ab:

#show-code(```sh
typst eval --target html --features html --in deck.typ \
  'query(<typstage-overflow>).map(e => e.value)'
```)

#show-code(```json
[{"slide":2,"step":1,"height":675.76,"room":364.61,"over":311.14},
 {"slide":3,"step":2,"height":661.1,"room":364.61,"over":296.49}]
```)

#info[
  *Was die Prüfung nicht sieht.* Gemessen wird nur die Höhe: `measure` deckelt
  die Breite, die es meldet, bei der Breite, die es bekommt. Für zu breite
  Blöcke ist `fit` die Antwort.

  Übersehen werden ein `height: 100%` im Rumpf (es misst 0), ein `1fr` (es
  fällt zusammen) und alles, was außerhalb seines Layoutkastens zeichnet:
  `scale`, `move`, `place` mit Versatz. Titel- und Abschnittsfolien haben
  keinen Rumpfblock und werden nie gemessen. Umgekehrt wird ein `v()` am Ende
  eines Rumpfes gemeldet, obwohl es nichts zeichnet.
]

In der HTML kostet der Lauf merklich Zeit, auf Papier fast keine.

Mit `pages: "step"` misst die PDF nicht: jede Schrittseite setzt denselben
Rumpf wie die eine Seite je Folie, und die Messung dort kostete Decks, die im
Rumpf etwas nachschlagen, ihre Konvergenz. Ebenso ein Handzettel, der
`pages: "step"` bekommt, wie ihn `bundle()` weiterreicht. Die HTML misst weiter
und nennt dazu den Schritt.

=== drift -- der Melder für wandernde Szenen

`drift` fragt, ob eine Szene beim Blättern stillsteht. Eine Zeichnung ist so
groß wie ihr Inhalt; ändert sich der Inhalt über die Halte einer `scene`, ist
jedes Bild anders groß und sitzt in seinem Kasten woanders -- beim Blättern
wandert das ganze Bild, obwohl sich nur ein Punkt bewegen sollte. Jede Szene
misst deshalb ihre Bilder nach, und `drift` sagt, was mit den Funden geschieht.

/ `"error"`: das ganze Deck wird gebaut, und dann bricht es mit *allen* Szenen
  auf einmal ab. Der Vorgabewert.
/ `"record"`: es baut durch und legt je Fund einen abfragbaren Datensatz ab.
/ `"none"`: es wird gar nicht erst gemessen.

#show-code(```typ
#show: presentation.with(drift: "record")
```)

Die Meldung nennt Folie, Schritt und die Zahlen (hier gekürzt):

#show-code(```
error: assertion failed: typstage: 1 scene draws frames of different sizes. …
  slide 4, from step 1: 28 frames in 19 different sizes, up to 28.35pt apart across and 53.86pt down
```)

Die Datensätze holt man wie beim Überlauf, mit `<typstage-drift>` statt
`<typstage-overflow>`; auch dafür muss das Deck auf `"record"` stehen.

Dieser Melder ist an und `overflow` nicht: er kostet nur, wer `scene` benutzt,
und was er findet, ist beim Schreiben unsichtbar. Gemessen wird nur im
Browserzweig -- auf Papier steht ein Standbild, und das wandert nicht.

#info[
  *Was er nicht kann.* Er sieht den Fall, er behebt ihn nicht: `measure`
  antwortet mit einer Größe und nie damit, *wo* die Tinte darin liegt.

  *Was er übersieht.* Gemessen wird die Zeichnung selbst, ohne Breitenbezug.
  Was sich auf `100%` setzt, misst für jedes Bild dasselbe und fällt aus der
  Prüfung -- zu Recht, denn so ein Bild hat seinen festen Rahmen schon.

  *Was er meldet, wo nichts wandert.* Eine Zeichnung, die nur nach rechts und
  unten wächst, bewegt ihre Tinte nicht, misst sich aber verschieden. Dafür
  steht `steady: false` an der Szene.
]

=== Folien ohne Titel

Ein nacktes `==` lässt den Titelbalken weg; der Rumpf rückt an den oberen Rand
und bekommt die Höhe, die sonst der Balken belegt hätte. Eine Laufzeile wie die
von `themes.lesson` -- Foliennummer, Abschnitt, Haarlinie -- entfällt auf einer
solchen Folie mit, und ihre Höhe bleibt nicht frei. Fußzeile und Fortschritt
stehen wie auf jeder Folie. Das ist die Folienart für die eine
große Formel -- und das Ziel eines Morphs, der in die Mitte fliegen soll:

#show-code(```typ
==
#place(center + horizon, morph(<ableitung>, text(size: 2.4em)[
  $f'(x) = lim_(h -> 0) (f(x+h) - f(x)) / h$
]))
```)

In der Argumentform sind alle drei Schreibweisen erlaubt: `slide[Rumpf]` ohne
Titel, `slide(none)[Rumpf]` ausdrücklich ohne, `slide([Titel])[Rumpf]` mit.
Ohne Titel ist eine Folie, deren Überschrift nichts zeichnet: `==`,
`slide(none)`, auch `== #h(0pt)`. Eine Überschrift, die nur eine Formel oder
ein Bild trägt, ist ein Titel und bekommt Band und Laufzeile.

=== bleed -- bis an die Kante

`bleed` legt seinen Inhalt über die ganze Leinwand: Ursprung ist die linke
obere Ecke der Folie, der Raum ihre volle Breite und Höhe, gleich was Ränder,
Titel und Laufzeile belegen. Es liegt direkt über dem Grund der Folie und unter
allem anderen; Titel und Rumpf stehen obenauf.

// check: folgen dateien=hafen.png
#show-code[```typ
==
#bleed[
  #image("hafen.png", width: 100%, height: 100%, fit: "cover")
  #place(dx: 480pt, dy: 300pt, morph(<schild>, card[Wie weit ist es?]))
]
```]

Ein `place` in `bleed` rechnet von der Ecke der Leinwand, auch ohne Anker und
auch hinter einem Bild in voller Höhe. Es ist die Ecke, an der die Schrift
beginnt: in einem Deck, das von rechts liest, die rechte obere, und ein
positives `dx` führt von dort nach rechts aus der Folie hinaus. So rechnet
Typsts `place` überall, auch im Rumpf und ohne dieses Paket. Wer von links
zählen will, schreibt den Anker aus -- `#place(top + left, dx: 40pt, dy: 300pt,
…)` landet auch in einem persischen Deck genau bei (40, 300) --, und ein
Absatz in einem so gesetzten Block richtet sich dann nach links aus, bis
`align(start)` um den Inhalt ihn zurückstellt.

`anim`, `cue` und `morph` darin arbeiten wie überall: das Schild fliegt von der
Folie davor auf das Bild und von dort auf die nächste. Der Haken `style` legt
sich um den Inhalt von `bleed` wie um den Rumpf; ein `style`, der den Rumpf mit
`pad` einrückt, rückt auch das Bild ein. Und er läuft auf einer randlosen Folie
zweimal, weil Bild und Rumpf getrennt gesetzt werden: ein Haken, der nebenbei
zählt oder einen Zustand schreibt, tut das dort doppelt.

Eine Folie mit `bleed` zeichnet kein Chrome: keine Laufzeile, keine
Foliennummer, keine Fußlinie, keinen Fortschritt -- auf Papier, im Browser und
in dessen Druckansicht. Mitgezählt wird sie trotzdem, und auf der nächsten Folie
steht die Leiste mit deren Stand wieder da. Auch der Handzettel ist ein PDF:
dort steht die randlose Folie als einzige ohne ihre Nummer. Wer sie im Gespräch
benennen können will, setzt die Nummer selbst in das `bleed` -- dort liegt sie
auf der Leinwand und kommt mit. Die Überlaufprüfung misst nur den
Rumpf; was in `bleed` steht, läuft nie über.

#warning[
  `bleed` steht oben im Rumpf einer gewöhnlichen Folie, vor anderem Inhalt und
  vor dem ersten `#pause`, einmal je Folie. Davor dürfen `#set`- und
  `#show`-Regeln stehen, `#invert`, `#transition`, `#speaker-note` und
  `#class-clock`. Es wird vor dem Rumpf gesetzt; weiter unten geschrieben,
  folgten Schritte, Fußnotenzahlen und Stapelung einer anderen Reihenfolge als
  der Quelle. Deshalb bricht die Übersetzung ab, statt still umzusortieren:

  // check: folgen bricht=comes_after_other_content
  #show-code[```typ
  ==
  Wie weit ist es?
  #bleed(rect(width: 100%, height: 100%, fill: blue))
  ```]

  Ebenso bei `bleed` in einem Titel, in einer Notiz, außerhalb des Decks und in
  einem Block, einem Raster, einer Liste, `align`, `context`, `anim`, `fit`,
  `card` oder `alternatives` -- auch unter einer Regel `#show: it => block(it)`,
  die den Rest der Folie in einen Block legt. Was erst später erscheinen soll,
  steht in `bleed` in einem `anim`.
]

#info[
  *Was im Browser obenauf liegt.* Verfolgte Elemente -- `anim`, `cue`, `morph`
  -- zeichnet der Browser in einer eigenen Ebene über der Folie. Ein Bild in
  `bleed` bleibt deshalb besser unverfolgt; stünde es selbst in einem `anim`,
  läge es im Browser über dem Text des Rumpfs, auf Papier darunter.

  *Was ein Bild kostet.* Im HTML trägt jede Folie ihr Bild eigens eingebettet.
  Zwei Folien mit demselben Foto tragen es zweimal; ein Foto für den Beamer
  braucht selten mehr als 1920 Bildpunkte in der Breite.
]

== Labels: jede gebaute Form ansprechen

Jede Form, die typstage selbst zeichnet -- Grundfläche, Kopfband, Folientitel,
Fußzeile, Fortschritt, Kasten, Merksatz, große Aussage, Titel- und
Abschnittsfolie, Ersatzfläche eines Videos --, trägt ein festes Typst-Label.
Eine gewöhnliche `show`-Regel genügt dann, kein Theme-Schlüssel, kein Fork.

#show-code[```typ
#import "@preview/typstage:0.7.0": *

#show label("ts-slide-header-band"): set rect(fill: rgb("#4c1d95"))
#show label("ts-slide-title"): set text(fill: rgb("#fde047"), style: "italic")
#show label("ts-card"): set block(fill: rgb("#eef2ff"))
#show label("ts-statement"): set text(fill: rgb("#be123c"), weight: "bold")

#show: presentation.with(theme: themes.default)
```]

Die *Flächen* nehmen `set rect(..)`, `set block(..)`, `set circle(..)` oder
`set line(..)`; die *Schriften* nehmen `set text(..)`. Beides wirkt zur
Übersetzungszeit und steht deshalb gleich in HTML und PDF -- ausgenommen die
sechs Labels unter /Medien und Handout/, die im Browser dem echten `<video>`
oder `<iframe>` weichen, und `ts-slide-progress` bei `progress: "bar"` und
`"top"`: diesen Balken zieht im Browser die Laufzeit selbst, damit er beim
Folienwechsel wachsen kann, in Farbe und Höhe des Themes, und dort erreicht
ihn keine Regel auf das Label oder auf `rect`. Bei `progress: "tick"` erreicht
eine solche Regel beide Ausgaben.

#warning[
  *Bei den Flächen* wirkt die Kurzform, die Langform nicht:

  ```typ
  #show label("ts-slide-progress"): set rect(fill: green)          // ja
  #show label("ts-slide-progress"): it => { set rect(fill: green); it }   // nein
  ```

  Die Kurzform legt die Stilregel *um* das gefundene Element, die Langform
  *hinein* -- und im Rechteck steckt kein zweites Rechteck. Bei den 20
  Schrift-Labels sind beide Schreibweisen gleichwertig.
]

=== Wo die Regel stehen muss

*Vor* `#show: presentation`. Diese eine Stelle erreicht alles: den
Folienhintergrund, Kopf, Fuß und Fortschritt, die Titelfolie und jedes bewegte
Element.

`style` erreicht das nicht: der Haken liegt um den *Folienrumpf*, und Kopf,
Fuß, Fortschritt sowie Titel- und Abschnittsfolie entstehen daneben. Gemessen,
jede der 49 Regeln einzeln: aus `style` heraus wirken genau die 19, die im
Folienrumpf stehen -- `ts-card…`, `ts-callout…`, `ts-side-by-side`, `ts-statement`, `ts-textbox`,
`ts-ink-area`, `ts-data-table`, `ts-chart`, `ts-model-still` und die drei `ts-media-…`. Die übrigen 30 bleiben dort stumm, ohne Warnung.

#warning[
  Eine `show`-Regel *hinter* `#show: presentation` erreicht ein getracktes
  Element (`anim`, `morph`) nicht:

  ```typ
  #show: presentation.with(theme: themes.default)
  #show label("ts-statement"): set text(fill: green)   // zu spät
  == Eine Folie
  #statement[fest]
  #anim(statement[bewegt])
  ```

  Hier ist `fest` grün und `bewegt` schwarz; eine Zeile weiter oben sehen beide
  gleich aus. Im PDF fällt es nicht auf, weil dort nichts zweimal gesetzt wird.
  Das gilt für jede `#show`-Regel, nicht nur für Label-Regeln.
]

=== Was eine Label-Regel ändert und was nicht

Erreichbar ist, was das Paket *nicht* als ausdrückliches Argument schreibt.
Für die Schrift ist das alles; für die Flächen sind es `fill` und `stroke`
überall und `radius` dort, wo die Form eine Rundung hat.

`width` steht überall als Argument und ist deshalb nirgends erreichbar. Bei
`height` gibt es drei Ausnahmen: `ts-card`, `ts-card-bar` und `ts-callout`
bekommen ihre Höhe als `auto`, und `auto` schlägt keine Regel.

#show-code[```typ
#show label("ts-card"): set block(height: 150pt)   // wirkt
#show label("ts-card"): set block(width: 30%)      // wirkt nicht
```]

Bei den Chrome-Flächen, den Grundflächen und dem Handout-Rahmen wirkt weder
das eine noch das andere. Nicht erreichbar ist auch die *Anordnung* der Folie:
Kopfhöhe, Abstand der Titellinie, Sitz des Balkens entstehen in `place` und
`layout`. Dafür sind die Theme-Schlüssel da. Was eine Regel kann, ist ein
fertiges Stück als Ganzes verschieben: `move` auf `ts-slide-footer` rückt die
Nummer, siehe „Die eingebaute Nummer verschieben“.

#warning[
  Eine Regel auf `block` oder `rect` reicht nach *innen*: Sie gilt für die
  gelabelte Fläche und für jeden Block darin. Bei `fill`, `stroke` und `radius`
  ist das abgefangen, bei den Abständen nicht -- dann verschiebt eine
  Label-Regel die Folie:

  ```typ
  #show label("ts-card"): set block(below: 60pt)
  == Eine Folie
  #card(title: [Kasten])[Rumpf]
  #callout(title: [Merke])[Merksatz]
  ```

  Der Merksatz rückt nach unten und alles unter ihm mit, um `60pt` minus dem
  Blockabstand, *je Kante*. Labels sind für Schrift und Fläche gedacht; wer
  Abstände will, nimmt die Argumente der Bausteine oder die Theme-Schlüssel.
]

=== Das vollständige Verzeichnis

Die Namen folgen einem Schema: `ts-`, dann der *Ort*, dann der *Teil*. Steht
`slide` *vorn*, geht es um die gewöhnliche Folie; steht es hinter `title` oder
`section`, um jene Folienart -- `ts-slide-title` und `ts-title-slide-title`
sind zwei verschiedene Dinge, und ein Fehlgriff bleibt stumm.

Ein Label, das dieses Theme gerade nicht zeichnet -- ein Kopfband bei
`header: "run"` etwa --, gibt es auf dieser Folie nicht, und eine Regel darauf
tut nichts.

*Die gewöhnliche Folie*

#table(
  columns: (auto, 1fr, auto),
  stroke: none,
  table.header([*Label*], [*Was es ist*], [*Regel*]),
  [`ts-slide-ground`], [die Grundfläche], [`rect`],
  [`ts-slide-header-band`], [das Kopfband bei `header: "band"`; in
    `themes.lesson` das Feld neben dem Titel], [`rect`],
  [`ts-slide-header-text`], [die laufende Kopfzeile, nur bei `header: "run"`],
    [`text`],
  [`ts-slide-header-rule`], [die Haarlinie darunter, nur bei `header: "run"`],
    [`rect`],
  [`ts-slide-title`], [der Folientitel, bei allen drei Kopfarten], [`text`],
  [`ts-slide-title-rule`], [die Linie darunter, nur bei `rule-size > 0pt`;
    in `themes.editorial` die zwei Linien über dem Titel],
    [`rect`],
  [`ts-slide-notes`], [die Anmerkungen der Folie, nur wenn sie welche hat],
    [`text`],
  [`ts-slide-notes-rule`], [der kurze Strich darüber], [`rect`],
  [`ts-slide-footer`], [die Fußzeile], [`text`],
  [`ts-slide-number`], [die Foliennummer darin], [`text`],
  [`ts-slide-footer-rule`], [die Haarlinie darüber, nur bei
    `footer-rule > 0pt`; in `themes.default` beide Teile der Fußlinie], [`rect`],
  [`ts-slide-progress`], [der Fortschrittsbalken, bei `progress: "tick"` der
    wandernde Reiter], [`rect`],
  [`ts-slide-progress-track`], [seine Bahn, nur bei `progress: "tick"`],
    [`rect`],
)

*Die Titelfolie*

#table(
  columns: (auto, 1fr, auto),
  stroke: none,
  table.header([*Label*], [*Was es ist*], [*Regel*]),
  [`ts-title-slide-ground`], [ihre Grundfläche], [`rect`],
  [`ts-title-slide-band`], [das Farbfeld, in `themes.lesson` oben, in
    `themes.stage` und `themes.night` unten], [`rect`],
  [`ts-title-slide-title`], [ihr Titel], [`text`],
  [`ts-title-slide-subtitle`], [ihr Untertitel], [`text`],
  [`ts-title-slide-rule`], [die Zierlinie in `themes.default` und
    `themes.editorial`, dort je zwei], [`rect`],
  [`ts-title-slide-byline`], [die Zeile aus Verfasser und Datum], [`text`],
)

*Die Abschnittsfolie* (einen Untertitel hat sie nicht)

#table(
  columns: (auto, 1fr, auto),
  stroke: none,
  table.header([*Label*], [*Was es ist*], [*Regel*]),
  [`ts-section-slide-ground`], [ihre Grundfläche], [`rect`],
  [`ts-section-slide-bar`], [das Feld mit der Nummer, nur in
    `themes.lesson`],
    [`rect`],
  [`ts-section-slide-title`], [ihr Titel], [`text`],
  [`ts-section-slide-rule`], [die Zierlinie in `themes.default` (zwei) und
    `themes.editorial` (eine)], [`rect`],
  [`ts-section-slide-parent`], [die Zeile darüber mit den übergeordneten
    Abschnitten. Erst ab der zweiten Gliederungsebene], [`text`],
  [`ts-section-slide-back`], [der Verweis zurück auf das Verzeichnis, am
    Leseende unten -- rechts in einem Deck, das von links liest, links in
    einem, das von rechts liest. Sein Wort kommt von `section-back` bei
    `presentation` und folgt in der Vorgabe `text.lang`. Er steht nur, wenn
    das Deck ein `contents()` hat und dieses nicht auf der Abschnittsfolie
    selbst liegt -- und als einziges dieser Label zeichnet ihn das Thema auch
    dann, wenn es eine eigene `section`-Funktion mitbringt], [`text`],
)

*Die Bausteine im Folienrumpf*

#table(
  columns: (auto, 1fr, auto),
  stroke: none,
  table.header([*Label*], [*Was es ist*], [*Regel*]),
  [`ts-card`], [der Kasten: Fläche, Rand, Rundung und alles darin], [`block`],
  [`ts-card-bar`], [der farbige Reiter darüber, nur bei `box: "bar"`],
    [`block`],
  [`ts-card-title`], [seine Überschrift], [`text`],
  [`ts-card-disc`], [die Scheibe der Nummer, nur bei `number:` und nur
    in den Themes unter `legacy`; `themes.default` setzt das Label an die Nummer
    selbst], [`circle`],
  [`ts-card-number`], [die Nummer der Karte], [`text`],
  [`ts-card-body`], [sein Rumpf], [`text`],
  [`ts-callout`], [der Merksatz: Fläche, Rand und alles darin. In den
    Themes unter `legacy` ist der Balken links sein linker `stroke`], [`block`],
  [`ts-callout-title`], [seine Überschrift], [`text`],
  [`ts-callout-body`], [sein Rumpf], [`text`],
  [`ts-statement`], [die große Aussage. `size` wirkt als Faktor darauf, weil
    `statement` in `em` misst], [`text`],
  [`ts-side-by-side`], [das Raster von `side-by-side`, wenn das Deck kein
    `align` nennt. Alle Maße stehen als Argument daran; es hilft nur eine
    Regel, die das Raster neu baut], [`grid`],
)

*Medien und Handout*

#table(
  columns: (auto, 1fr, auto),
  stroke: none,
  table.header([*Label*], [*Was es ist*], [*Regel*]),
  [`ts-media-fallback`], [die Ersatzfläche, die im PDF für ein bewegtes
    Element steht. Nur eine Hülle: `radius` sieht man nicht, `fill` schon],
    [`block`],
  [`ts-media-fallback-empty`], [der graue Kasten darin, wenn kein `fallback:`
    angegeben ist], [`block`],
  [`ts-media-poster`], [die graue Fläche eines `video` ohne `poster:`],
    [`rect`],
  [`ts-textbox`], [die Fläche eines `textbox`], [`block`],
  [`ts-ink-area`], [die Fläche eines `ink-area`], [`block`],
  [`ts-data-table`], [die Fläche einer `data-table`], [`block`],
  [`ts-chart`], [die Fläche von `bar-chart` und `scatter-chart`], [`block`],
  [`ts-model-still`], [das Standbild eines `model`, auf Papier und in der
    Übersicht], [`block`],
  [`ts-handout-frame`], [der gerahmte Kasten einer Folie auf der
    Handout-Seite], [`block`],
  [`ts-handout-lines`], [die Schreiblinien daneben oder darunter], [`line`],
  [`ts-handout-note`], [die Sprechernotiz, wo es eine gibt], [`text`],
  [`ts-handout-solution`], [eine Musterlösung, nur im Lehrkraft-Handout], [`text`],
  [`ts-canvas-note`], [die Randnotiz unter einer Folie, deren Leinwand größer
    ist als sie selbst -- nur auf Papier], [`text`],
)

#info[
  *Ein Theme mit eigener Titelfolie zeichnet keins dieser Labels.*
  `title-slide` und `section` sind Funktionen und malen ihr Bild selbst; wer
  eine eigene mitbringt, verliert die sechs beziehungsweise vier Labels dieser
  Folienart, und nichts warnt davor.

  *Typst-Labels und die CSS-Klassen der Laufzeit sind zwei Namensräume.*
  `.ts-slide` im Stylesheet ist der `<section>` einer Folie im Browser,
  `ts-slide-title` ein Typst-Label. Typsts HTML-Ausgabe legt an manche Formen
  ein `data-typst-label`-Attribut; das ist Beiwerk von Typst, kein Versprechen
  dieses Pakets.
]


== `info()`: was das Deck über sich selbst weiß

Labels sagen, wie eine gebaute Form aussieht, nicht was in ihr steht. Die
Foliennummer, der Bruch, der Kapitelname in der Kopfzeile: `info()` gibt sie
heraus.

#show-code[```typ
#context {
  let deck = info()
  [#deck.section.title #h(1fr) #deck.slide.number / #deck.slide.total]
}
```]

Es ist dieselbe Lesung, die die eingebaute Fußzeile macht; beide können
deshalb keine verschiedenen Zahlen drucken.

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Feld*], [*Was darin steht*]),
  [`title`, `subtitle`], [Titel und Untertitel des Decks],
  [`author`, `date`], [Ebendaher. `date` ist ein `datetime` oder Inhalt],
  [`slide.number`], [Diese Folie. Gezählt wie die Fußzeile zählt, Titel- und
    Abschnittsfolien also nicht mit],
  [`slide.total`], [So viele Folien werden gezählt],
  [`slide.numbered`], [Ob diese Folie mitgezählt wird. Auf einer Titel- oder
    Abschnittsfolie `false`],
  [`step.number`], [Der Schritt, auf dem der aufrufende Inhalt selbst steht],
  [`step.total`], [So viele Schritte hat diese Folie],
  [`section.number`], [Der wievielte Abschnitt gerade läuft, `0` vor dem
    ersten],
  [`section.total`], [So viele Abschnitte hat das Deck],
  [`section.title`], [Sein Titel, oder `none` vor dem ersten],
  [`levels`], [Ein Eintrag je Struktur-Ebene, von außen nach innen. Leer bei
    `slide-level: 1`],
  [`outline`], [Die ganze Gliederung, ein Eintrag je Abschnittsfolie],
)

`section` meint immer die Ebene direkt über der Folie; bei der Vorgabe
`slide-level: 2` ist das die einzige. Wer mehr Ebenen hat, findet sie in
`levels` und `outline`. Ein Eintrag beider trägt `depth`, `title` und `number`;
`number` zählt die Abschnitte dieser Ebene im *ganzen* Deck durch und geht nie
zurück. Der Vergleich von `outline.at(j).number` mit `levels.at(..).number`
sagt damit, ob ein Eintrag vorbei ist, läuft oder noch kommt. Bei gleicher
Nummer läuft er nur, solange `index` dieser Ebene nicht `0` ist: nach einem
neuen Teil behält das letzte Kapitel des vorigen seine Nummer in `levels` und
ist vorbei. Die weiteren Felder stehen in der API-Referenz.

#show-code[```typ
#context {
  let d = info()
  stack(spacing: 0.6em, ..d.outline.map(e => {
    let ebene = d.levels.at(e.depth - 1)
    let lauf = e.number == ebene.number and ebene.index > 0
    text(
      weight: if lauf { "bold" } else { "regular" },
      fill: if e.number <= ebene.number { black } else { luma(60%) },
      [#h((e.depth - 1) * 1.4em)#e.title],
    )
  }))
}
```]

Eine Zahl steht bewusst daneben: Sprecheransicht und Übersicht zählen *alle*
Folien, `info().slide.total` zählt wie die Fußzeile und lässt Titel- und
Abschnittsfolien aus.

=== Zwei Zählungen, nicht eine

Das Paket zählt in Folien *und* in Schritten: eine Folie ist ein Bild, ein
Schritt ist ein Tastendruck.

`step.number` ist der Schritt, auf dem der aufrufende Inhalt selbst steht: im
Rumpf einer Folie `1`, innerhalb eines `anim`, `stagger` oder `alternatives`
der Schritt jener Einblendung. Eine Anzeige, die den laufenden Schritt nennt,
muss deshalb *in* den Einblendungen sitzen, denn der Browser setzt nichts neu:

#show-code[```typ
#let stand = context {
  let d = info()
  [Schritt #d.step.number von #d.step.total]
}

== Vier Fassungen
#alternatives(stand, stand, stand, stand)
```]

Auf dem Papier gibt es keinen laufenden Schritt: die Seite zeigt die Folie im
Endzustand, und `step.number` ist dort gleich `step.total`.

=== Die eingebaute Nummer verschieben

Die Fußzeile setzt das Theme, und an ihren Platz kommt keine Regel heran. Was
dort steht, lässt sich aber als Ganzes verschieben: mit einer Regel auf
`ts-slide-footer`, die es in `move` legt. `move` verschiebt die Zeichnung und
lässt alles darum stehen, wo es war -- die Nummer rückt also auf Papier und im
Browser um dasselbe Stück:

#show-code[```typ
#show <ts-slide-footer>: move.with(dx: 14pt, dy: 8pt)
#show: presentation
```]

Positive Werte gehen nach rechts und nach unten. Wie jede Label-Regel steht sie
*vor* `#show: presentation`. Die Laufzeile von `header: "run"`, in der
`themes.lesson` seine Nummer trägt, rückt ebenso mit einer Regel auf
`ts-slide-header-text` -- als ganze Zeile samt Abschnittstitel, während die
Haarlinie darunter stehenbleibt. Auch `presentation(margin: …)` verschiebt die
Nummer, und den Rumpf mit ihr: sie hält den Abstand des seitlichen Randes zur
Kante. Ein Rand in `em` zählt gegen die Schriftgröße des Themes, im PDF und im
Browser gleich.

#warning[
  *Nicht über die Seite.* Der Browser hat keine Seite. `page.width`,
  `page.height` und `page.margin` nennen dort die Seite des Dokuments (ohne
  eigene Seitenregel Typsts Blatt A4) statt der Folie, und `here().position()`
  nennt (0, 0) -- ein `move` oder `place`, das daraus rechnet, landet im HTML
  woanders als im PDF.
  `counter(page)` zählt Seiten, und das HTML hat keine, also bleibt er bei 1;
  die Foliennummer ist `info().slide.number`. Und `#set page(footer: …)`,
  `numbering:` oder `foreground:` zeichnen in den Seitenrand oder über die
  Seite: eine Folie hat keinen Rand, und Typsts HTML-Ausgabe verwirft
  Seitenregeln ganz. Eine so gezeichnete Nummer steht höchstens im PDF und nie
  im HTML.
]

=== Wohin die eigene Fußzeile gehört

Auf einer Titel- oder Abschnittsfolie zeichnet typstage keine Fußzeile, und in
den Zahlenplatz gehört dort nichts. `slide.numbered` sagt, wann das der Fall
ist:

#show-code[```typ
#let fusszeile = context {
  let d = info()
  let zahl = if d.slide.numbered [#d.slide.number / #d.slide.total] else []
  place(bottom + right, text(size: 12pt, fill: muted, zahl))
}
```]

Auf einer gewöhnlichen Folie steht sie im Rumpf:

// check: folgen davor
#show-code[```typ
== Eine Folie
#fusszeile
Der Text der Folie.
```]

Oben im Rumpf also: vor der ersten `#pause` und nicht in `anim`, `stagger`,
`alternatives` oder einem anderen Baustein, der aufdeckt. Hinter einer `#pause`
gehört die Fußzeile zu ihrem Lauf und steht auf der Höhe seiner letzten Zeile
statt am Fuß der Folie, in beiden Ausgaben -- solange sie ein `place` ist. Mit
`#v(1fr)` nach unten geschoben steht sie dagegen im PDF am Fuß der Folie und im
Browser unter der Bühne. In einer Einblendung setzt der Browser das Stück in
einen eigenen Rahmen, der dort beginnt, wo das Stück beginnt, und ein
`place(bottom + …)` darin landet im HTML tiefer als im PDF, bis unter die
Bühne. Oben richtet sie sich am Rumpf aus, und das in beiden.

Auf Titel- und Abschnittsfolien muss sie ins Theme: beide Bilder sind
Funktionen, und eine Funktion, die eine andere umschließt, ergänzt sie.

#show-code[```typ
#let basis = themes.default
#let mit(f) = (t, s, geo) => { f(t, s, geo); fusszeile }

#show: presentation.with(
  theme: basis + (title-slide: mit(basis.title-slide), section: mit(basis.section)),
)
```]

#warning[
  *Nicht über `style:`.* `style: it => { fusszeile; it }` sieht nach der
  bequemen Abkürzung aus. Der Haken ist aber zugleich die Vorlage, mit der
  jedes bewegte Element ein zweites Mal gesetzt wird: alles, was dort
  *zeichnet*, wird in jedem Sprite mitgezeichnet, und die Fußzeile steht dann
  mehrfach auf der Folie. Im Rumpf steht sie einmal.

  Eine im Rumpf platzierte Fußzeile sitzt am unteren Rand des *Rumpfes*, nicht
  der Folie; dazwischen liegt der `foot-gap` des Themes. Ein `dy:` am `place`
  schiebt sie dorthin, wo sie hin soll.

  Als Teil des Rumpfes ist sie Teil der Folie: eine `camera` nimmt sie mit, und
  sie kann aus dem Bild fahren, während die eingebaute Nummer stehenbleibt
  (siehe „Was mitfährt und was stehenbleibt“).
]

#warning[
  `info()` liest den Stand der Folie, die gerade gesetzt wird, und braucht
  deshalb ein `context` um sich. *Vor* der Präsentation bricht es mit einer
  Meldung ab, statt Nullen zu liefern. *Danach* nicht: wer die Folien als
  Argumente übergibt und unter den Aufruf noch ein `info()` schreibt, bekommt
  weiter die Zahlen der letzten Folie.
]


=== `deck-outline()`: wie das Deck geschnitten ist

`info()` sagt, *wo* man steht, nicht wie das Ganze gegliedert ist. Wer sich
eine Navigationsleiste baut, braucht genau das. `deck-outline()` gibt einen
Eintrag je Abschnitt heraus, in ihrer Reihenfolge:

// check: folie
#show-code[```typ
#context for a in deck-outline() [
  - #a.number. #a.title -- Folien #a.first bis #a.last (#a.count)
]
```]

`target` nennt die Folie des Abschnitts selbst -- das braucht, wer wie
`contents()` einen Verweis darauf setzen will.

`first`, `last` und `count` zählen *transitiv*: unter einen Abschnitt der
Tiefe 1 fallen auch die Folien seiner Unterabschnitte. Ein Abschnitt ohne
Folien hat `none` bei `first` und `last` und `0` bei `count`.

Gezählt werden nur Überschriften auf Dokumentebene, also die *zwischen* den
Folien. Eine Überschrift *in* einer Folie --
`slide(none)[= Jede Karte lügt]` -- ist ein Folientitel und eröffnet keinen
Abschnitt. Wer eine Navigationsleiste will, setzt die `=` also zwischen die
Folien; `examples/gliedern.typ` macht das vor.

#warning[
  Ein fremdes Paket, das die Gliederung über `query(heading)` sucht, findet
  nichts: die Überschriftennotation zerlegt den Rumpf an seinen Überschriften
  und kopiert `depth` und `body` heraus, das Element selbst fällt weg. Das gilt
  in *beiden* Ausgaben. `deck-outline()` ist die Antwort darauf.

  Einen Schritt weiter warten zwei weitere Fallstricke, beide von einem
  Begleitpaket auf die harte Tour gefunden. Jede Folie wird in einem
  `html.frame` gesetzt, und darin fällt ein `location` auf Seite 1 bei (0, 0)
  zusammen -- wer nach Seiten gruppiert, sieht also eine einzige Gruppe für das
  ganze Deck, auch im PDF. Und `target()` meldet in diesem Rahmen `"paged"`,
  während eine HTML-Datei geschrieben wird; auch damit lassen sich die beiden
  Ausgaben nicht unterscheiden. `info()` und `deck-outline()` umgehen beides:
  sie tragen die Gliederung selbst, statt sie aus dem Dokument zurückzulesen.
  `info().levels` beantwortet insbesondere „in welchem Abschnitt steht diese
  Folie" ohne eine einzige Abfrage.
]

=== `contents()`: eine verknüpfte Agenda

`contents()` macht aus der Gliederung Links, die in HTML und PDF funktionieren.
Setze sie auf eine normale Folie, denn eine Abschnittsfolie hat keinen Rumpf:

// check: folie
#show-code[```typ
== Inhalt
#contents(layout: "1x2-fill")
```]

Sie nennt die Abschnitte, also die Überschriften oberhalb von `slide-level`
zwischen den Folien oder, wo die Folien als Argumente übergeben werden, die
Aufrufe von `section`. Ein Deck ohne solche -- in der Überschriftenschreibweise
bei der Vorgabe `slide-level: 2` eines ohne `=` -- bekommt eine leere Liste,
und keine Meldung weist darauf hin.

`layout: "1x1"` ist die standardmäßige einspaltige Liste. `layout: "1x2"`
verteilt gleichmäßig auf zwei Spalten, während `layout: "1x2-fill"` die erste
Spalte nach verfügbarer Höhe füllt und danach in die zweite fließt. Für eine
lange Agenda kann mit dem inklusiven, bei eins beginnenden Bereich `from:` und
`to:` auf mehrere Folien aufgeteilt werden:

// check: folie
#show-code[```typ
== Inhalt 1
#contents(layout: "1x2-fill", from: 1, to: 8)

== Inhalt 2
#contents(layout: "1x2-fill", from: 9, to: 16)
```]

Hat ein Deck mehr als eine Gliederungsebene, rücken die tieferen ein.
`indent:` nimmt ein eigenes Maß oder `none`, dann steht alles bündig:

// check: folie
#show-code[```typ
== Inhalt
#contents(indent: none)
```]

`highlight: true` sagt, wo der Vortrag steht: der laufende Teil und das
laufende Kapitel behalten die volle Tinte, alles davor und danach tritt zurück.
Das ist die Agenda zwischen zwei Teilen -- die, die der Klasse zeigt, wie weit
sie gekommen ist.

// check: folie
#show-code[```typ
== Wo wir stehen
#contents(highlight: true)
```]

`number:` ersetzt die komplette Nummernzelle und erhält einen
Gliederungseintrag. `title:` ersetzt die komplette verknüpfte Titelzelle und
erhält den Eintrag sowie sein Ziel. Beide Renderer können ihre Typografie
vollständig selbst bestimmen. Jeder Eintrag trägt dabei `when` -- `"past"`,
`"running"` oder `"coming"` --, sodass eine eigene Hervorhebung ohne eigene
Rechnerei auskommt:

// check: folie
#show-code[```typ
== Inhalt
#contents(title: (eintrag, ziel) => link(ziel, text(
  fill: if eintrag.when == "running" { blue } else { gray },
  eintrag.title,
)))
```] Abschnittsfolien tragen von sich aus keine
Nummer. `section-numbering:` bei `presentation` setzt eine davor -- ein
Nummerierungsmuster wie `"1."` oder eine eigene Funktion, die die
Abschnittsnummer bekommt.
Mit `number: none` lässt sich die Nummernzelle vollständig entfernen, sodass
der Titel die gesamte Breite des Eintrags nutzt.

*Der Rückverweis am Fuß der Abschnittsfolie*

Jede Abschnittsfolie trägt unten einen Verweis zurück auf das Verzeichnis.
`section-back:` bei `presentation` sagt, was dort steht:

#show-code[```typ
#show: presentation.with(section-back: [Zur Agenda])
```]

Vier Werte. `auto` ist die Vorgabe und nimmt das Wort aus der Sprache des
Decks. `none` lässt den Verweis auf jeder Abschnittsfolie weg. Inhalt oder eine
Zeichenkette setzen ein eigenes Wort. Und eine Funktion bekommt *ein*
Wörterbuch und gibt Inhalt zurück -- oder `none`, und dann bleibt genau diese
eine Folie ohne Verweis:

#table(
  columns: (auto, 1fr),
  stroke: none,
  inset: (x: 0pt, y: 4pt),
  column-gutter: 1em,
  table.header([*Feld*], [*Was darin steht*]),
  [`back.location`], [die `location` der Verzeichnisfolie, fertig für `link()`],
  [`back.word`], [das Vorgabewort in der Sprache des Decks],
  [`back.contents.number`], [die gedruckte Foliennummer des Verzeichnisses],
  [`back.section.number`], [die Nummer des Abschnitts, auf dem der Verweis steht],
  [`back.section.title`], [sein Titel, mit dem Präfix aus `section-numbering`],
  [`back.section.depth`], [seine Gliederungsebene],
  [`back.section.parents`], [die Titel darüber, von außen nach innen],
)

#show-code[```typ
#show: presentation.with(
  section-back: back => [#back.word (Folie #back.contents.number)],
)
```]

Die Stelle bleibt beim Thema, der Körper kommt vom Deck. Weil der Körper
*innerhalb* des `text` des Themas steht, sticht ein eigenes `text` darin die
Vorgabe aus -- so bekommt der Verweis eine andere Farbe oder Größe, etwa auf
einem Grund, auf dem die Akzentfarbe zu leise ist:

#show-code[```typ
#show: presentation.with(
  theme: themes.editorial,
  section-back: back => text(fill: white)[#back.word],
)
```]

Drei Dinge, die sich damit nicht machen lassen, und eines, das man versehentlich
macht. Ein eigenes `link()` im Körper sticht das äußere aus -- der Verweis führt
dann dorthin und *nicht mehr* zum Verzeichnis; das ist der Weg zu einem anderen
Ziel und zugleich die Falle. `info()` innerhalb der Funktion nennt die Folie
*vor* der Abschnittsfolie, so wie in einer `show`-Regel; wer die Nummer des
Verzeichnisses will, nimmt `back.contents.number`, das ist genau dafür da. Hat
das Deck kein `contents()`, erscheint gar nichts, und die Funktion wird nicht
einmal gerufen. Und einen anderen *Ort* gibt der Parameter nicht her: dafür
bleibt `section-back: none` und eine eigene `section`-Funktion im Thema.

Das letzte Wort behält eine `show`-Regel auf `ts-section-slide-back`, die über
dem Parameter steht.

= Weitergeben

Das Ziel dieses Kapitels: den Vortrag dorthin bringen, wo er gehalten wird.

== Eine Fassung für die Klasse

Die HTML, mit der du vorträgst, trägt deine Notizen und Musterlösungen im
Quelltext. Zum Austeilen und Hochladen baust du aus demselben Deck eine zweite
Datei, in der beides fehlt:

#show-code[```bash
typst compile vortrag.typ vortrag-klasse.html \
  --format html --features html --input typstage-audience=students
```]

`typstage-audience` sagt, für wen gebaut wird. Am Deck ändert sich nichts:

#table(
  columns: (auto, 1fr, 1fr),
  stroke: 0.5pt + luma(180),
  table.header([*Angabe*], [*HTML*], [*Handout*]),
  [keine], [mit Notizen und Lösungen, lesbar im Quelltext], [mit Notizen],
  [`students`], [ohne beides], [Schreiblinien statt der Notizen],
  [`teacher`], [wie ohne Angabe], [mit Notizen und Lösungen, „Lehrkraft“ steht
    im Kopf],
)

Das Handout für dich, wenn das Deck `handout:` setzt:

#show-code[```bash
typst compile vortrag.typ lehrkraft.pdf --input typstage-audience=teacher
```]

#warning[
  `students` nimmt nur Notizen und Lösungen heraus. Was auf der Folie selbst
  steht, bleibt in der Datei, auch wenn es erst auf dem letzten Schritt
  erscheint. Eine Lösung, die du auf der Folie aufdeckst, kann die Klasse in der
  Datei also schon vorher nachsehen, auch die in einer Lücke (`gap`). Im PDF
  stehen Lücken leer.
]

Ein vertippter Wert bricht mit einer Meldung ab, damit nicht aus Versehen alles
in der Datei bleibt.

== Wo die Datei liegen kann

Die HTML-Datei ist statisch. Was Dateien ausliefert, liefert auch sie aus:
GitHub Pages, ein Webplatz der Hochschule, ein S3-Eimer. Aus `file://` geöffnet
verhält sie sich wie eine vom Server, samt Sprecheransicht.

Medien liegen aber neben der Datei, nicht darin. Fehlt die `clip.mp4` nach dem
Hochladen, bleibt das Videofenster leer -- auch wenn das Deck lokal noch lief.

= Was es nicht kann

Die Grenzen, gesammelt an einer Stelle statt verstreut über die Kapitel.

== Barrierefreiheit

Das ist die härteste Grenze des Pakets. Die Folien sind SVG-Umrisse, Text darin
ist als Pfad gezeichnet. Nichts im Browser ist auswählbar, durchsuchbar oder von
einem Bildschirmleser lesbar; es gibt keine Textalternative und keine
Lesereihenfolge.

Was hingegen geht: Das Dokument trägt aus `text.lang` ein `lang`-Attribut. Die
Navigation ist vollständig über die Tastatur bedienbar, und `?` blendet die
wichtigsten Tasten ein, in der Sprecheransicht die Tasten der Ansicht. Farbe
und Kontrast gehören dem Theme und damit dir; `themes.legacy.plain` ist das dunkelste
der fünf allgemeinen Themes auf Weiß. Wer sein System auf weniger Bewegung
eingestellt hat, bekommt ein Deck, das darauf reagiert
(`prefers-reduced-motion`); `transition: "none"` und `enter: "none"` setzen
dasselbe für alle durch.

#warning[
  Sitzt jemand im Raum, der einen Bildschirmleser nutzt: Die ehrliche Lösung
  ist, zusätzlich die PDF auszugeben und auf jeder Folie vorzulesen, was dort
  steht. Die PDF aus derselben Quelle trägt echten Text.
]


== Eine Grenze bei verfolgten Elementen

*Sehr dicke Striche.* Eine Linie misst 0pt hoch; ihre Farbe liegt außerhalb des
Kastens. Damit ein flächenloses Element überhaupt erscheint, bekommt es eine
Schrifthöhe Luft nach jeder Seite. Was dicker aufträgt, wird beschnitten.
Solche Striche gehören in einen `block` oder `rect` mit eigener Höhe, dann gilt
dessen Maß.

#info[
  Sonst braucht die Breite eines verfolgten Elements keine Aufmerksamkeit: Das
  Paket sieht dem Inhalt an, ob er den angebotenen Platz ausfüllen will. Ein
  `align(center, …)` in einem `anim` zentriert wie im PDF, und ein verfolgtes
  Element in einer `auto`-Rasterspalte lässt die `1fr`-Nachbarspalte stehen.
]

*Was gar keine Fläche hat.* Ein senkrechter Strich misst null breit, ein
`place` null in beiden Richtungen. Beide sind versorgt: Der Strich bekommt
seine Luft wie jedes flächenlose Element, und beim `place` tauschen Marke und
Inhalt die Reihenfolge, damit im Fluss kein Platz belegt wird:

// check: folie
#show-code(```typ
#anim(at: 2, place(top + left, dx: 20pt, dy: 50pt,
                   rect(width: 20pt, height: 20pt)))
```)

*Und wenn doch keines von beidem greift*, sagt es die Laufzeit, statt das
Element zu verlieren. Zwei Fälle bleiben: eine Marke, die null breit oder null
hoch misst, und eine, die tiefer als vier verfolgte Elemente ineinander liegt.
Beide gehen einmal je Element in die Konsole des Browsers, mit dem Ausweg
dazu -- das Element in einen Kasten mit Größe setzen oder ihm eine Breite
geben.

Gemeldet wird das erst im Browser: Beim Übersetzen weiß Typst nicht, ob ein
Inhalt eine Fläche hat, erst dort liegt das Rechteck da und lässt sich messen.


== Reichweite

Geprüft in Chrome, Firefox und Safari auf macOS und auf einem iPhone. Nicht
geprüft: ältere Browser, Windows, Android. Die Laufzeit benutzt die Web
Animations API, `ResizeObserver`, `PointerEvent` und CSS `zoom`; ein Browser
von vor etwa 2023 wird also irgendwo zu kurz greifen.

== Größe und Tempo

Eine Folie wird so oft gesetzt, wie sie Zustände hat, und jedes verfolgte
Element noch einmal in einem eigenen Rahmen. Die Übersetzungszeit wächst also
mit den Schritten, nicht mit den Folien, und `flipbook` wächst mit den Bildern.
Für ein gewöhnliches Deck bleibt das im Sekundenbereich; wer hundert Folien mit
je einem Daumenkino plant, misst besser, statt zu schätzen.


= Wenn nichts passiert

Die Stolpersteine, ungefähr in der Reihenfolge, in der man über sie fällt.

/ Keine HTML-Ausgabe: `--features html` fehlt.
/ Das Deck besteht nur aus der Titelfolie: die beiden Schreibweisen sind
  vermischt. Ein `slide(...)` im Rumpf einer Show-Regel ergibt keine Folie und
  auch keinen Fehler. Entweder `= …` und `== …` schreiben, oder `slide(...)` an
  `presentation` übergeben.
/ Der erste Absatz fehlt: Inhalt vor der ersten Überschrift gehört zu keiner
  Folie. Text bricht die Übersetzung ab, ein Bild geht wortlos verloren.
/ Die Folientitel übergehen ein `#set heading`: es steht nach der Show-Regel und
  damit außerhalb von deren Geltungsbereich. `style:` erreicht sie trotzdem.
/ `#pause` tut nichts: es steht in einer Rasterzelle oder Tabelle, und dort ist
  nichts zu zerlegen. `anim` geht überall dorthin, wo Inhalt hingeht.
/ Ein Übergang oder eine Wirkung wird beim Namen abgewiesen: den Namen gibt es
  nicht. Die Meldung nennt alle, die es gibt.
/ Die Stichpunkte neben einem Applet fangen bei Schritt drei an: ein `embed`
  verbraucht keinen Schritt, etwas davor aber schon. Gezählt werden die
  Aufdeckungen, nicht die Elemente.
/ Die Übersetzung warnt „document did not converge": nach einem `context`
  suchen, der um eine Aufdeckung herum steht und ihr reicht, was er gelesen hat,
  etwa `#context anim[#bridge-targets().len()]`. Die Aufdeckung hält dann eine
  Antwort, die sich von einem Layoutlauf zum nächsten noch ändern kann, statt
  einer Frage, die das nie tut. Der `context` gehört hinein: `#anim(context
  bridge-targets().len())`. Im Rundgang-Deck wurden so aus zwei Warnungen
  keine.
/ Eine fliegende Formel hat die falsche Schrift: ein verfolgtes Element wird in
  einem eigenen Rahmen gesetzt, den ein `#set` nicht erreicht. `style:` an
  `presentation` erreicht beides.
/ In der PDF der Stunde fehlen die Werte: sie waren nie gezeigt. Am Pult
  „Ergebnis“ drücken und die PDF noch einmal machen.
/ Im Werteblatt ist „iPads sammeln“ blass: das geht nur in der Mac-App
  (siehe „Die Mac-App“) und nur bei
  einer Sammlung mit `groups` oder `multiple: true` und höchstens zwölf Feldern.
/ Im Werteblatt ist „CSV-Datei lesen …“ blass: das geht nur mit der Typstage-App
  (siehe „Die Mac-App“), und die
  Datei wählst du am Mac. Bei einer älteren App hilft die neue.
/ Aus der CSV-Datei kommen keine Werte: der Satz oben im Werteblatt nennt den Grund, siehe
  „Aus einer CSV-Datei“.
/ Die Seite auf dem Schul-iPad lädt nicht: meist trennt das WLAN die Geräte, siehe
  „Vorher ausprobieren“. Die Werte lassen sich weiter von Hand eintippen.
/ Ein eingebetteter Rahmen bleibt leer und bekommt keine Aufträge: das Dokument
  darin hat sich nicht mit `postMessage({typstage: 1, ready: 1})` gemeldet.
/ Ein Applet-Rahmen bleibt leer: das Applet wird von `geogebra.org` geladen,
  ohne Netz gibt es nichts zu laden. `codebase` zeigt auf eine örtliche Kopie.
/ Ein `ggb-run`-Befehl bleibt wirkungslos: er ist einer von GeoGebras
  Skriptbefehlen, die `evalCommand` nicht annimmt. `ggb-set`, `ggb-style`,
  `ggb-show` und `ggb-hide` nutzen die Schnittstelle, die das kann.
/ Der Bau bricht ab und nennt zwei Applets: zwei Rahmen auf einer Folie und
  kein `target`. Hier wird mit Absicht nichts geraten.
/ Die Farben des Applets ändern sich nach dem Zurückblättern: GeoGebra vergibt
  beim Neuaufbau die nächste Farbe seiner Palette. Die Farbe lässt sich auf
  `"1-"` festlegen.
/ Ein Kreis im Applet ist eine Ellipse: x-Bereich und y-Bereich von `ggb-view`
  passen nicht zur Form des Kastens.
/ Ein Tween läuft nicht: er steht auf Schritt 1, wo die Laufzeit ihn auf seinen
  Zielwert setzt statt ihn zu fahren. Oder er hat einen Bereich statt einer
  Schrittnummer bekommen.
/ Zwei Schieber liegen übereinander: `position` zählt bei einem mit `Slider`
  gebauten Schieber in Pixeln, nicht in Koordinaten.
/ Ein Punkt lässt sich in der Sprecheransicht nicht ziehen: er ist mit
  `Point(k, 0.3)` gebaut und an diesen Parameter geheftet.
/ Ein Rahmen ist auf dem Projektor winzig, auf dem Laptop richtig: sein Inhalt
  ist in Pixeln bemessen statt in `em`.
/ "constructing a document is only supported in the bundle target": die Datei
  benutzt `bundle` und braucht deshalb `--format bundle`.
/ Die Sprecheransicht öffnet nicht: `window.open` braucht einen echten
  Tastendruck.

= API-Referenz

Erzeugt aus den Kommentaren der Quelldateien. Die Reihenfolge folgt dem Aufbau
des Pakets: erst die Präsentation und ihre Folien, dann die Bausteine, dann
Medien und Brücke, zuletzt die Maße und Farben.

== Die Präsentation

// `split-body`, `pause-tokens` und `apply-pauses` zerlegen den Rumpf und
// gehören nicht zur öffentlichen Fläche, `ueberschrift-tiefe` ebenso wenig:
// ohne diesen Eintrag stand der Handlanger von `split-body` als 15.1.3 mit
// seinem deutschen Innenkommentar in beiden Handbüchern. Dasselbe für
// `zaehler-je-dokument`, den Handlanger von `bundle`.
#show-module(read("../src/present.typ"), name: "typstage",
             exclude: ("split-body", "pause-tokens", "apply-pauses",
                       "slides-from-body", "stiller-lauf",
                       "ueberschrift-tiefe", "zaehler-je-dokument"))

== Folien

#show-module(read("../src/slides.typ"), name: "typstage")

== Einblenden, Bewegen, Staffeln

// `anim-kern` ist das geprüfte Innere von `anim`. `stagger` benutzt es von
// innen, `lib.typ` reicht es nicht hinaus. Dasselbe gilt für die zwei
// Handlanger von `scene`.
#show-module(read("../src/elements.typ"), name: "typstage",
             exclude: ("anim-kern", "szene-drift", "szene-messbar",
                       "szene-zwischen"))

== Layouts

#show-module(read("../src/layout.typ"), name: "typstage")

== Themes

// Nur der Bauplan und die fertigen; die einzelnen Titel- und Abschnittsbilder
// sind Bausteine daraus und stehen nicht für sich. Die neun für den Unterricht
// liegen in `looks.typ` und hängen dort an `themes`; hinausgereicht werden von
// dort nur die Fachfarben.
#show-module(read("../src/themes.typ"), name: "typstage",
             only: ("theme",))

=== Fachfarben

`themes` enthält außer den fünf hier genannten auch `klar`, `atlas`, `skizze`,
`labor`, `kontur`, `leiste`, `riso`, `bauhaus` und `siegel`, siehe „Themes für
den Unterricht“.

#show-module(read("../src/looks.typ"), name: "typstage",
             only: ("themes", "subject-accents", "subject-names", "subject-line",
                    "class-accent"))

== Paletten

// Nur, was `lib.typ` hinausreicht. `kanal`, `leuchtdichte`, `lesbar` und die
// Prüfung selbst sind Innenleben.
#show-module(read("../src/palettes.typ"), name: "typstage",
             only: ("palettes", "contrast", "palette-report"))

== Medien und Einbettungen

// `fallback-box` ist nicht mehr öffentlich; `embed` und `geogebra` benutzen es
// von innen, wenn im Seitensatz kein Applet steht.
#show-module(read("../src/media.typ"), name: "typstage",
             exclude: ("fallback-box",))

== Textfeld

#show-module(read("../src/textbox.typ"), name: "typstage",
             only: ("textbox",))

== Schreibfläche und Lücke

#show-module(read("../src/surface.typ"), name: "typstage",
             only: ("ink-area",))

#show-module(read("../src/gap.typ"), name: "typstage",
             only: ("gap",))

== Sammlung und Tabelle

// „- `sum: auto` adds …“ hielte das Handbuchpaket für die Beschreibung des
// Parameters `sum` und risse den Code auseinander. Ein unsichtbares Zeichen davor
// lässt den Punkt einen Punkt sein.
#let als-punkt(quelle) = quelle.replace(regex("(?m)^/// - `([a-z-]+): "),
  m => "/// - \u{2060}`" + m.captures.at(0) + ": ")

#show-module(als-punkt(read("../src/collect.typ")), name: "typstage",
             only: ("collection", "number-field", "data-table"))

== Diagramme

#show-module(als-punkt(read("../src/chart.typ")), name: "typstage",
             only: ("bar-chart", "scatter-chart"))

== Modelle

#show-module(read("../src/model.typ"), name: "typstage",
             only: ("model", "shape", "model-still"))

== Die Brücke

#show-module(read("../src/bridge.typ"), name: "typstage")

== GeoGebra

// `resolve-target` und `no-stray-target` gehören zum Innenleben; das
// Applet-Dokument in `applet.typ` erst recht.
#show-module(read("../src/geogebra.typ"), name: "typstage",
             exclude: ("resolve-target", "no-stray-target"))

// Dieselbe Brücke, ein anderer Rechner. `boot` und `resolve-target` gehören
// zum Innenleben.
#show-module(read("../src/desmos.typ"), name: "typstage",
             exclude: ("resolve-target", "boot"))

== Maße, Farben, Laufzeitdateien

// Nur, was `lib.typ` auch hinausreicht.
#show-module(read("../src/config.typ"), name: "typstage",
             only: ("slide-width", "slide-height", "slide-margin",
                    "dark", "accent", "paper", "muted",
                    "runtime-version", "runtime-files"))
