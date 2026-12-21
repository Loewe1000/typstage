// Ein Textfeld, in das während des Vortrags geschrieben wird.
//
// Typst setzt den Kasten: Maß, Grund, Rand und den Vorgabetext. In der HTML-
// Ausgabe liegt darüber eine Schreibfläche, die die Laufzeit bedient; auf
// Papier steht der Vorgabetext im Kasten. Der Aufruf trägt alles, was ein
// PDF-Formularfeld später bräuchte (Name, Vorgabe, Maß, Schrift): kann Typst
// einmal Formulare, wandert das Feld in den Papierzweig, und kein Deck ändert
// sich.
//
// Das Markdown ist absichtlich winzig und steht zweimal: hier für Papier, in
// der Laufzeit (`tbMarkdown`) für den Browser. Wer eine Regel ändert, ändert
// beide. Nichts davon geht durch `eval`.

#import "internal.typ": html-output, name-of, nackt, track, umgebungs-block
#import "themes.typ": theme-state

// ── Markdown für Papier ─────────────────────────────────────────────────────

// Fett und kursiv, einzeln oder zusammen. Sterne gelten überall, Unterstriche
// nur an Wortgrenzen: `dateiname_mit_strich` bleibt, wie er dasteht.
#let md-muster = regex(
  "\\*\\*\\*(\\S|\\S.*?\\S)\\*\\*\\*"
  + "|\\*\\*(\\S|\\S.*?\\S)\\*\\*"
  + "|\\*(\\S|\\S.*?\\S)\\*"
  + "|\\b__(\\S|\\S.*?\\S)__\\b"
  + "|\\b_(\\S|\\S.*?\\S)_\\b")

// Ein `\*` meint den Stern selbst. Vor der Suche gegen ein Zeichen aus dem
// privaten Bereich getauscht, danach zurück.
#let md-flucht = (("\\*", "\u{E000}", "*"), ("\\_", "\u{E001}", "_"))

#let md-zeile(s) = {
  let m = s.match(md-muster)
  if m == none {
    for (_, platz, zeichen) in md-flucht { s = s.replace(platz, zeichen) }
    return text(s)
  }
  let i = m.captures.position(c => c != none)
  let innen = md-zeile(m.captures.at(i))
  let gesetzt = if i == 0 { strong(emph(innen)) }
    else if i == 1 or i == 3 { strong(innen) }
    else { emph(innen) }
  md-zeile(s.slice(0, m.start)) + gesetzt + md-zeile(s.slice(m.end))
}

#let md-inline(s) = {
  for (folge, platz, _) in md-flucht { s = s.replace(folge, platz) }
  md-zeile(s)
}

/// Überschriften, Listen, Absätze. Jede Zeile bleibt eine Zeile: wer
/// mitschreibt, meint mit der Eingabetaste einen Umbruch.
///
/// Keine `heading`-Elemente: die landeten im Verzeichnis des Decks und
/// bekämen die Überschriftenregeln der Vorlage.
#let md-satz(quelle) = {
  let zeilen = quelle.replace("\r", "").replace("\t", "    ").split("\n")
  set par(leading: 0.5em, spacing: 0.5em, justify: false)
  set block(spacing: 0.6em)
  for zeile in zeilen {
    let kopf = zeile.match(regex("^(#{1,3})\\s+(.*)$"))
    let punkt = zeile.match(regex("^( *)([-*+]|[0-9]{1,3}[.)])\\s+(.*)$"))
    if zeile.trim() == "" {
      block(..nackt, height: 0.45em)
    } else if kopf != none {
      let stufe = kopf.captures.at(0).len()
      block(..nackt, above: 0.85em, below: 0.6em,
        text(size: (1.4em, 1.2em, 1.05em).at(stufe - 1), weight: "bold",
             md-inline(kopf.captures.at(1))))
    } else if punkt != none {
      let tiefe = calc.min(3, calc.quo(punkt.captures.at(0).len(), 2))
      let marke = punkt.captures.at(1)
      block(..nackt, width: 100%, inset: (left: tiefe * 1.2em),
        grid(columns: (1.3em, 1fr), column-gutter: 0pt, inset: 0pt, stroke: none,
          if marke.len() > 1 { marke } else { "•" },
          md-inline(punkt.captures.at(2))))
    } else {
      block(..nackt, width: 100%, md-inline(zeile.trim(at: start)))
    }
  }
}

// ── Schrift und Farbe für den Browser ───────────────────────────────────────

// `text.font` ist mal eine Zeichenkette, mal eine Liste, und ein Eintrag der
// Liste mal ein Wörterbuch (`(name: .., covers: ..)`). Der Browser bekommt die
// Namen als Stapel; gemalt wird mit dem, was auf dem Rechner installiert ist.
#let schriftstapel(f) = {
  let namen = (if type(f) == array { f } else { (f,) })
    .map(e => if type(e) == dictionary { e.name } else { e })
  // Typsts eingebaute Schriften sind selten installiert. Dann soll wenigstens
  // die Art stimmen.
  let erste = lower(namen.first(default: ""))
  let art = if "mono" in erste or "courier" in erste { "monospace" }
    else if (("serif" in erste and "sans" not in erste)
             or "computer modern" in erste) { "serif" }
    else { "sans-serif" }
  (namen.map(n => "\"" + n.replace("\"", "") + "\"") + (art,)).join(",")
}

// ── Das Feld ────────────────────────────────────────────────────────────────

/// A text box to write into during the talk, with simple Markdown.
///
/// In the browser a click on the box (or Enter once it has the focus) opens it
/// for writing; Esc, Cmd/Ctrl+Enter, the "done" button or a click outside leave
/// it again and show the text set. While it is open, no key reaches the
/// presentation. The text is kept in the browser's `localStorage` under the
/// file's path and `name`, travels to the speaker view and back, and survives
/// slide changes and reloads.
///
/// The Markdown understood: `#`, `##`, `###` headings, `**bold**`,
/// `*italic*`, `-` and `1.` lists (two spaces per level). Everything else stays
/// the text it is; nothing typed is ever read as HTML.
///
/// On paper the box carries `default`, set with the same rules.
///
/// - `name` identifies the text. Two boxes with the same name show the same
///   text. A string or a label.
/// - `default` is the text to start from: a string, or a raw block for several
///   lines. "Clear" in the box returns to it.
/// - `height` may also be a fraction such as `1fr`, for the rest of the slide.
/// - `size` is the text size, `auto` the running one.
/// - `font` is the face, `auto` the running one. `alt-font` names a second
///   one; the box then offers a button to switch between the two. The browser
///   uses the fonts installed on the computer that shows the talk.
///
/// Labelled `<ts-textbox>`; `show <ts-textbox>: set block(..)` reaches the
/// surface.
#let textbox(
  name,
  default: "",
  width: 100%,
  height: 160pt,
  size: auto,
  font: auto,
  alt-font: none,
  color: auto,
  fill: auto,
  stroke: auto,
  radius: 6pt,
  inset: 10pt,
  at: "1-",
  enter: "fade",
) = {
  let name = name-of(name)
  assert(name != "", message: "typstage: textbox() needs a name that is not empty.")
  let default = if type(default) == content and default.func() == raw {
    default.text
  } else { default }
  assert(type(default) == str, message:
    "typstage: textbox(default: …) is a string or a raw block, not "
    + str(type(default)) + ". Markdown is text: write \"- one\\n- two\" or "
    + "```md …```.")
  assert(size == auto or type(size) == length, message:
    "typstage: textbox(size: …) is a length or auto.")
  assert(type(inset) == length, message:
    "typstage: textbox(inset: …) is one length for all four sides.")
  assert(alt-font == none or type(alt-font) in (str, array, dictionary), message:
    "typstage: textbox(alt-font: …) is a font name or none.")

  let feld(hoehe) = context {
    let t = theme-state.get()
    let groesse = (if size == auto { text.size } else { size }).to-absolute()
    let rand = inset.to-absolute()
    let schrift = if font == auto { text.font } else { font }
    let farbe = if color == auto { text.fill } else { color }
    let grund = if fill == auto { t.surface } else { fill }
    let linie = if stroke == auto { 0.7pt + t.border } else { stroke }
    // Wie bei `card`: Grund, Rand und Rundung reisen durch eine `set`-Regel,
    // damit `show <ts-textbox>: set block(..)` sie erreicht, und innen steht
    // wieder, was das Dokument gesetzt hatte -- sonst zöge sich der Rand des
    // Kastens um jede Zeile darin.
    let aussen = umgebungs-block()
    let kasten(innen) = {
      set block(fill: grund, stroke: linie, radius: radius)
      [#block(width: width, height: hoehe, inset: 0pt, clip: true, {
        set block(fill: aussen.fill, stroke: aussen.stroke,
                  radius: aussen.radius)
        innen
      }) <ts-textbox>]
    }
    let rumpf = context if html-output.get() {
      kasten([])
    } else {
      kasten(block(..nackt, width: 100%, height: 100%, inset: rand, {
        set align(top + start)
        set text(size: groesse, font: schrift)
        set text(fill: farbe)
        md-satz(default)
      }))
    }
    let hex = if type(farbe) == std.color { farbe.to-hex() } else { none }
    track("textbox", rumpf, at: at, extra: (
      "tb-name": name,
      "tb-default": default,
      "tb-size": calc.round(groesse.pt(), digits: 2),
      "tb-inset": calc.round(rand.pt(), digits: 2),
      "tb-font": schriftstapel(schrift),
      "tb-alt": if alt-font == none { none } else { schriftstapel(alt-font) },
      "tb-color": hex,
      "tb-radius": calc.round(radius.to-absolute().pt(), digits: 2),
      enter: enter,
    ))
  }

  if type(height) == fraction {
    // Der Anteil wird erst vom Elternblock verteilt; `layout` darin liest ab,
    // was daraus geworden ist, und der Kasten bekommt eine feste Höhe.
    block(width: width, height: height, layout(r => feld(r.height)))
  } else {
    feld(height)
  }
}
