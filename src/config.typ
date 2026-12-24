// Sizes, colours and the runtime files.
//
// Everything here is data: nothing in this file produces output.

/// Version of the runtime. It goes into the asset file names so a CDN can hold
/// several releases side by side and no browser serves a stale one from cache.
#let runtime-version = "0.6.0"

/// Default slide geometry. 16:9 on an A4-width canvas, so a slide and a
/// handout page carry text at the same physical size. `presentation` takes
/// `width`, `height` and `margin` to override them.
#let slide-width = 841.89pt
#let slide-height = slide-width * 9 / 16
#let slide-margin = 32pt

/// Work out the canvas from what the deck asked for.
///
/// `scale` is the heart of it: everything the theme draws, header height,
/// type sizes and rules, is given in points of the default canvas and multiplied
/// by this. A deck at half the width then looks the same, only smaller,
/// instead of carrying a header built for a canvas twice its size.
///
/// Only the *ratio* really changes the layout, and that is the point: 4:3 is
/// `height: width * 3 / 4`.
#let canvas(width: auto, height: auto, margin: auto) = {
  let w = if width == auto { slide-width } else { width }
  let k = w / slide-width
  (
    width: w,
    height: if height == auto { w * 9 / 16 } else { height },
    margin: if margin == auto { slide-margin * k } else { margin },
    scale: k,
  )
}

/// The four margins of the canvas, individually.
///
/// `margin` may be a length or a dictionary; a theme wants the four values
/// individually and should not have to take it apart every time. The keys are
/// those of `page`: a side, else its axis `x` or `y`, else `rest`.
#let margins(geo) = {
  let m = geo.margin
  if type(m) != dictionary { return (left: m, right: m, top: m, bottom: m) }
  for k in m.keys() {
    assert(k in ("left", "right", "top", "bottom", "x", "y", "rest"), message:
      "typstage: margin has no side \"" + k + "\". It takes left, right, top, "
      + "bottom, x, y and rest.")
  }
  let seite(name, achse) = m.at(name, default: m.at(achse, default: m.at("rest", default: 0pt)))
  (
    left: seite("left", "x"), right: seite("right", "x"),
    top: seite("top", "y"), bottom: seite("bottom", "y"),
  )
}

/// The default palette. Override it by wrapping the presentation in your own
/// document template. See `style` on `presentation`.
#let dark = rgb("#23303f")
#let accent = rgb("#eb5e28")
#let paper = rgb("#fafafa")
#let muted = luma(45%)

/// The two runtime files, read at compile time so there is a single source of
/// truth: whether they are inlined, linked next to the HTML or fetched from a
/// CDN, it is always this text.
///
/// Without its comments and its indentation. Together they make up half of the
/// source, and every deck carries the whole file; the readable version stays in
/// `assets/`.
//
// Nur ganze Kommentarzeilen: `// …` und, im Stilblatt, `/* … */`, das am
// Zeilenanfang beginnt und am Zeilenende aufhört. Was hinter Code steht, bleibt,
// denn ob dort ein Kommentar steht oder ein Stück einer Zeichenkette, sagt erst
// ein Parser. Ein regulärer Ausdruck kennt auch keine Template-Literale: Eine
// Zeile darin, die mit `//` beginnt, fiele mit heraus. `pruefe-kommentare.js`
// zerlegt Quelle und Ausgabe mit einem Parser und wird dann rot.
//
// Mit den Kommentaren geht die Einrückung (rund 60 KB). Für sie gilt dasselbe:
// In einer Zeichenkette oder Vorlage über mehrere Zeilen gehörte sie zum Inhalt.
// Solche gibt es in den Laufzeitdateien nicht, und dieselbe Prüfung hält das fest.
//
// Der Ausdruck für das Stilblatt endet am *ersten* `*/`. Mit `.*?` liefe er
// hinter `/* a */ p{}` bis zum nächsten Kommentarende und nähme die Regel mit.
//
// Die Zeile geht mitsamt ihrem Umbruch, der davor bleibt stehen. Am Einsetzen
// der Semikola ändert das nichts.
#let ohne-kommentare(quelle) = quelle.replace(regex("(?m)^(?:[ \t]*//.*\n|[ \t]+)"), "")
#let ohne-kommentare-css(quelle) = quelle.replace(
  regex("(?m)^(?:[ \t]*/\*[^*]*\*+(?:[^/*][^*]*\*+)*/[ \t]*\n|[ \t]+)"), "")
#let laufzeit-kopf = ("/*! typstage " + runtime-version
  + ", MIT. Commented source: https://github.com/Loewe1000/typstage */")
#let runtime-css = laufzeit-kopf + ohne-kommentare-css(
  read("../assets/typstage-" + runtime-version + ".css"))
#let runtime-js = laufzeit-kopf + ohne-kommentare(
  read("../assets/typstage-" + runtime-version + ".js"))

/// The words that the runtime itself displays: the hint at `s` without
/// a note, the key help at `?`, and the labels of the speaker view.
///
/// They follow `text.lang`, so a German deck shows German words and an
/// English deck shows English ones. Anyone missing a language passes it
/// in via `words:` to `presentation`; English is the fallback.
///
/// `sp` stands for the speaker view. The keys inside it go unchanged
/// into the JSON and are read that way in the runtime code, so they carry
/// no hyphens there.
/// Defaults that become visible on the slide, in the language of the document.
///
/// The runtime has `runtime-words` for that; this here is the counterpart
/// for the Typst side, where `callout` and `embed` each carry a label. They
/// used to be fixed in English, while everything next to them followed
/// `text.lang`.
///
/// `canvas-note` ist die einzige, die etwas mitbekommt: die zwei Maße des
/// Blatts, in Folien gerechnet. Deshalb steht dort eine Funktion und kein
/// fertiger Satz -- die Zahlen stehen in jeder Sprache woanders. Für die drei
/// Sprachen, die von rechts lesen, gibt es sie nicht; dort greift der
/// englische Rückfall, wie bei jedem fehlenden Schlüssel.
#let doc-words = (
  de: (note: [Merke], solution: [Lösung], teacher-copy: [Lehrkraft], embedded: [Eingebetteter Inhalt],
       back-to-contents: [Zurück zum Verzeichnis],
       canvas-note: (b, h) => [Blatt #b × #h Folien, im Vortrag geschwenkt],
       annotations-orphans: [Nicht zugeordnet],
       annotations-was: nr => [war Folie #nr],
       annotations-full: [vollständiger Text],
       annotations-replaced: [ältere Fassung],
       board: [Tafel], gap: [Lücke], ink-area: [Schreibfläche],
       group-n: "Gruppe {}", older-n: "+ {} ältere", n-of: "{} von {}", value-one: "1 Wert", entered: "eingetragen",
       values-n: "{} Werte", hidden-n: "{} ausgeblendet", sum: [Summe], axis-in: [in]),
  en: (note: [Note], solution: [Solution], teacher-copy: [Teacher], embedded: [Embedded content],
       back-to-contents: [Back to contents],
       canvas-note: (b, h) => [canvas #b × #h slides, panned in the talk],
       annotations-orphans: [Unassigned],
       annotations-was: nr => [was slide #nr],
       annotations-full: [full text],
       annotations-replaced: [earlier version],
       board: [Board], gap: [Gap], ink-area: [Drawing area],
       group-n: "Group {}", older-n: "+ {} earlier", n-of: "{} of {}", value-one: "1 value", entered: "entered",
       values-n: "{} values", hidden-n: "{} left out", sum: [Sum], axis-in: [in]),
  fr: (note: [À retenir], solution: [Solution], teacher-copy: [Enseignant], embedded: [Contenu intégré],
       back-to-contents: [Retour au sommaire],
       canvas-note: (b, h) => [toile #b × #h diapositives, parcourue pendant l'exposé],
       annotations-orphans: [Non attribué],
       annotations-was: nr => [était la diapo #nr],
       annotations-full: [texte intégral],
       annotations-replaced: [version antérieure],
       board: [Tableau], gap: [Trou], ink-area: [Zone de dessin],
       group-n: "Groupe {}", older-n: "+ {} plus anciennes", n-of: "{} sur {}", value-one: "1 valeur", entered: "saisi",
       values-n: "{} valeurs", hidden-n: "{} écarté(s)", sum: [Somme], axis-in: [en]),
  // Three languages that read from the right, so a deck in one of them does
  // not carry an English tab on its callout while everything else mirrors.
  ar: (note: [ملاحظة], embedded: [محتوى مضمّن],
       back-to-contents: [العودة إلى المحتويات]),
  fa: (note: [توجه], embedded: [محتوای جاسازی‌شده],
       back-to-contents: [بازگشت به فهرست]),
  he: (note: [הערה], embedded: [תוכן מוטבע],
       back-to-contents: [חזרה לתוכן העניינים]),
)

/// Fetch one such default. Only callable in context, because `text.lang` is
/// only settled there.
#let doc-word(key) = {
  let l = doc-words.at(text.lang, default: doc-words.en)
  l.at(key, default: doc-words.en.at(key))
}

#let runtime-words(lang) = {
  let listen = (
    de: (no-note: "keine Notiz",
         help: "← → blättern · 1–9 Uhr · 0 Uhr aus · o Übersicht · f Vollbild · n Sprecheransicht",
         help-speaker-short: "← → blättern · b schwarz · e einfrieren · t Klassenuhr · m Stift/Zeiger · ⇧L hell/dunkel · ? alle Tasten",
         help-speaker: "Blättern: ← →|Folie · ↑ ↓|Notizzeile · Pos1|zum Anfang · Ende|zum Schluss · o|Übersicht § Beamer: b .|schwarz · ⇧B|Tafel · e|einfrieren · n|Vortrag nach vorn § Zeit: 1–9|Minuten als Uhr (oder Lücke) · 0|Uhr aus · t|Klassenuhr · ⇧T|Uhr auf der Folie · ⇧← ⇧→|eine Minute · d|Vortragszeiten · r|Stundenzähler zurück § Zeichnen: m|Stift/Zeiger · c|Farbe · z|Letzten Strich weg · x|Zeichnung leeren § Ansicht: ,|Mehr · ⇧L|hell/dunkel · k|Medienpause · j/l|−/+ 10 s · + −|Notizgröße · ⇧S|Lösung · f|Vollbild · ?|alle Tasten · Esc|schließt",
         textbox: (label: "Textfeld", hint: "Zum Schreiben anklicken", smaller: "Schrift kleiner", bigger: "Schrift größer", font: "Schriftart wechseln", clear: "Leeren", confirm: "Wirklich leeren?", done: "Fertig"),
         sp: (// Das Werteblatt zu Tabelle und Diagramm. `{}` füllt die Laufzeit.
              values: (title: "Werte", reveal: "Ergebnis zeigen", hide: "Ergebnis verbergen", entry: "Eingabe",
                       overview: "Übersicht", ok: "OK", group: "Gruppe", groupsToday: "Gruppen heute",
                       upTo: "zeige Gruppen 1–{}", all: "alle", exclude: "ausblenden", readmit: "wieder einblenden",
                       percent: "Prozent", count: "Anzahl", line: "Gerade", covered: "verdeckt", more: "Mehr", del: "Löschen", lost: "keine Verbindung", refused: "{} nicht übernommen: {}", notToday: "heute nicht dabei: {}",
                       csv: "CSV sichern", clear: "Alle Werte leeren", clearSure: "Wirklich leeren?",
                       bringBack: "Zurückholen", of: "{} von {}", sum: "Summe", missing: "es fehlen {}",
                       tooMany: "{} zu viel", incomplete: "unvollständig", outside: "außerhalb der Achse",
                       notInDeck: "nicht im Deck", atLeast: "mindestens {}", atMost: "höchstens {}",
                       whole: "nur ganze Zahlen", notNumber: "keine Zahl", saved: "Gesichert: {}",
                       full: "höchstens {} Einträge", nr: "Nr", state: "Status", valid: "gültig",
                       excluded: "ausgeblendet", modValues: "Werte der Klasse",
                       // Werte von Schülergeräten.
                       collect: "iPads sammeln", collectOn: "Weiter sammeln", restart: "Neu beginnen", collectEnd: "Sammeln beenden",
                       collectOver: "Sammlung beendet", qrOn: "QR-Code an", qrOff: "QR-Code aus", newCode: "Neuer Code",
                       passOn: "Weitergeben erlauben", otherAddress: "andere Adresse", ipads: "iPads", ipad: "iPad",
                       ipadOne: "1 iPad", ipadMany: "{} iPads", byHand: "Hand", nValues: "{} Werte", absent: "fehlt: {}", hidden: "ausgeblendet: {}",
                       absentMany: "fehlen: {}", release: "iPad lösen", newExcluded: "neu, ausgeblendet", wanted: "wollte ändern",
                       nobody: "Noch kein iPad da. Werte auf Zuruf?", noNet: "Kein Netz: Werte von Hand eintragen",
                       moved: "Adresse hat sich geändert: Code noch einmal zeigen", black: "Beamer ist schwarz",
                       frozen: "eingefroren: Code erscheint beim Auftauen", scan: "Scannen", browser: "oder im Browser:", code: "Code"),
              klasse: (group: "Zeichnung und Klasse",
                       label: "Klasse", ask: "Welche Klasse?", ask-short: "Klasse?", goon: "Blättern geht auch ohne",
                       last: "zuletzt", no-class: "Ohne Klasse", other: "Andere …", change: "Klasse wechseln",
                       new: "Neue Klasse", create: "Anlegen", still: "noch #?", saved: "gesichert",
                       unsaved: "nicht gesichert", conflict: "zwei Stände", noted: "Verstanden",
                       draft: "Zuletzt ohne Klasse", stroke: "1 Strich", strokes: "# Striche", text: "1 Text",
                       texts: "# Texte", to-class: "Zu #", drop: "Verwerfen", confirm: "Wirklich?",
                       new-work: "Seit der Wahl von # kam etwas dazu.", there: "Hier steht schon etwas ohne Klasse.",
                       take: "Neues nach # mitnehmen", take-along: "Neues mitnehmen", only-switch: "Nur wechseln",
                       keep: "Mit dem, was dasteht", empty: "Leer beginnen", cancel: "Abbrechen",
                       aside: "Beim Neubeginn bleibt sie daneben liegen.", fresh: "Neu beginnen",
                       lasting: "Dauerhaft nur mit „Datei sichern“ (unter „Mehr“).",
                       elsewhere: "Gesichert in #, weil der Ordner des Decks gesperrt ist.",
                       late: "Etwas gehörte zu einer anderen Klasse und wurde nicht übernommen.",
                       gone: "#: das Vorige ist weggelegt.", undo: "Zurückholen", pdf: "Stunde als PDF",
                       pdf-for: "Stunde als PDF: für welche Klasse?", all: "alle Folien", until: "bis Folie #",
                       until-here: "nur bis hier (#)", working: "PDF …", ready: "PDF fertig", failed: "PDF fehlt",
                       setting: "PDF wird gesetzt …", done: "Fertig: #", details: "Einzelheiten",
                       print: "Drucken / als PDF sichern", command: "Datei sichern und Befehl kopieren",
                       copied: "Gesichert und kopiert. Im Terminal einfügen.", onmac: "Bitte am Mac drücken.",
                       reveal: "Im Finder zeigen", reveal-file: "Datei im Finder zeigen", share: "Teilen …",
                       save: "Datei sichern", load: "Datei laden", files-mac: "Sichern und Laden am Mac.",
                       written: "Gesichert: #", loaded: "Geladen.",
                       loaded-draft: "Geladen, ohne Klasse. Es steht oben bereit.", foreign: "Diese Datei gehört zu „#“.",
                       anyway: "Trotzdem laden", has: "# hat hier schon etwas:", replace: "Ersetzen", more: "Mehr",
                       orphans: "Nicht zugeordnet", was: "Folie „#“", earlier: "Ältere Fassung",
                       assign: "Zur aktuellen Folie", count: "Folie „#“ gibt es jetzt #-mal.",
                       recount: "Liegt das Geschriebene richtig?", look: "Ansehen", yes: "Ja", clear: "# leeren", clear-sure: "# wirklich leeren?",
                       clear-all: "Alles leeren", f-voll: "Speicher voll. Neues ist noch zu sehen, aber nicht gesichert.",
                       f-voll-app: "Kein Platz auf dem Mac. Neues ist noch zu sehen, aber nicht gesichert. Sobald Platz ist, wird gesichert.",
                       f-gesperrt: "Der Browser speichert hier nichts.",
                       f-rechte: "Auf dem Mac lässt sich hier nichts sichern. Neues ist noch zu sehen.",
                       f-konflikt: "Auf einem anderen Gerät geändert. Beide Stände sind gesichert.",
                       f-kaputt: "Die Datei von # lässt sich nicht lesen.",
                       f-neuer: "Die Datei von # stammt aus einer neueren Fassung.",
                       f-name: "Nur Buchstaben, Ziffern, Leerzeichen, . _ -",
                       f-allein: "Keine Verbindung zum Vortragsfenster.", f-zeit: "Das Vortragsfenster antwortet nicht.",
                       f-veraltet: "Inzwischen wurde anderswo gewechselt. Bitte noch einmal.",
                       f-laedt: "Einen Moment, die Klasse wird geladen.",
                       f-druck: "Dieses Fenster kann nicht drucken. Bitte am Mac drücken.",
                       f-gross: "Die Datei ist zu groß.", f-feld: "Auf dieser Folie ist kein Textfeld.",
                       f-pdf: "Das PDF ist nicht entstanden.", f-befehl: "Zu viel für einen Befehl. Bitte drucken.",
                       f-kopie: "Gesichert, aber der Browser lässt nicht kopieren.", f-sonst: "Das ging nicht."),
              clock: "Uhrzeit",
              youtubeLoading: "YouTube wird geladen…",
              youtubeLoad: "YouTube konnte nicht geladen werden (Netzwerk / Einbettungsrechte).",
              youtubeOrigin: "Deck über HTTP(S) öffnen; YouTube benötigt einen Referer.",
              youtubeUnavailable: "Video nicht verfügbar oder Einbettung nicht erlaubt.",
              youtubeBlocked: "Play auf der Bühne anklicken, um die Wiedergabe zu erlauben.", elapsed: "verstrichen", target: "Ziel (min)",
              left: "Rest", pace: "Plan",
              note: "Notiz", next: "als Nächstes", current: "laufende Folie",
              nextStep: "nächster Klick", nextSlide: "nächste Folie",
              end: "Ende des Vortrags", slide: "Folie", step: "Schritt",
              ahead: "vor Plan", behind: "hinter Plan", onplan: "im Plan",
              black: "schwarz", pen: "Stift",
              pointer: "Zeiger", erase: "Radierer",
              // Die Farbauswahl hinter „+“.
              penMore: "Weitere Stiftfarben", penOwn: "Eigene Farbe …",
              penRemove: "Eigene Farbe entfernen", penFaint: "auf dieser Folie kaum zu sehen",
              cOrange: "Orange", cBrown: "Braun", cYellow: "Gelb", cTeal: "Türkis",
              cViolet: "Violett", cPink: "Pink", cGrey: "Grau",
              full: "Vollbild", pinned: "auf der Folie",
              timer: "Klassenuhr", over: "Überzeit",
              // Die Gruppe der Klangtasten in der Tastenleiste. Welche es sind,
              // wählt das Deck; der Hilfetext kann sie nicht kennen.
              sound: "Klang",
              light: "hell", dark: "dunkel",
              // Der Griff zwischen Folie und Notiz. Was er tut, steht im
              // Namen; wie man ihn zurücksetzt, im Hinweis -- ein Doppelklick
              // ist der billigste Ausweg, aber niemand errät ihn von selbst.
              split: "Aufteilung Folie und Notiz",
              splitTip: "nach oben ziehen: mehr Notiz · Doppelklick setzt zurück",
              // Die zwei Zahlen, die zugleich Knöpfe sind: was sie tun,
              // und was sie getan haben.
              resetTip: "Stundenzähler zurücksetzen",
              resetDone: "Zurückgesetzt",
              clockTip: "Klassenuhr stellen oder beenden",
              clockDone: "Klassenuhr beendet",
              inkCleared: "Geleert",
              pointerNone: "auf dieser Folie gibt es nichts zu zeigen",
              // Das Blatt „Ansicht anpassen“ (hinter „Mehr“, Taste `,`, im
              // Folienkopf): Voreinstellungen, je Modul ein Häkchen.
              viewCustomize: "Ansicht anpassen", viewTitle: "Ansicht",
              viewClose: "schließen", viewPresets: "Voreinstellungen",
              presetFull: "Voll", presetLesson: "Unterricht",
              presetMinimal: "Schlank", presetCustom: "angepasst",
              viewModules: "zeigen", modNext: "nächster Schritt",
              modNotes: "Notiz", modElapsed: "verstrichene Zeit",
              modProgress: "Folie und Schritt", modTarget: "Zieldauer",
              modClock: "Klassenuhr", modTools: "Zeichenwerkzeuge",
              modMedia: "Mediensteuerung",
              viewMediaHint: "nur bei Medien",
              viewOff: "im Deck abgeschaltet", viewNoNotes: "Deck ohne Notizen",
              viewNotStored: "Einstellungen werden nicht gespeichert",
              viewReset: "Alles zurücksetzen",
              viewResetDone: "Ansicht zurückgesetzt",
              // Die Notiz neben der Folie und die Karte der Musterlösung.
              solution: "Lösung",
              cover: "Zudecken",
              onlyHere: "nur hier sichtbar",
              coverAll: "Notiz und Lösung zudecken",
              covered: "Zugedeckt",
              showAgain: "Wieder zeigen",
              noteLarge: "Notiz vergrößern",
              noteSmall: "Notiz in normaler Größe",
              matOpen: "Tabelle und Abbildung vergrößern",
              matClose: "Tippen schließt",
              sideSplitTip: "nach links ziehen: mehr Notiz · Doppelklick setzt zurück",
              sideHint: "Die Notiz steht jetzt rechts.",
              sideBack: "Wieder nach unten",
              sideKeep: "Rechts lassen",
              modSolution: "Lösungsknopf",
              viewNotesAt: "Notiz",
              notesSide: "rechts",
              notesBelow: "unten",
              // Tafel, Lücken und Schreibflächen. `{}` füllt die Laufzeit.
              board: "Tafel", boardNew: "Neu", boardClose: "Schließen",
              boardCount: "Tafel {} von {}", boardOf: "zu Folie {}",
              boardsMore: "+ {} Tafeln", boardMore: "+ 1 Tafel",
              squares: "Karo", lines: "Linien", dots: "Punkte",
              axes: "Achsen", blank: "Leer", area: "Schreibfläche",
              gap: "Lücke", gapNext: "Lücke {} auf", gapOf: "{} von {} offen",
              gapAllOpen: "Lücken auf", gapAllClose: "Lücken zu",
              gapCovered: "verdeckt", gapOpen: "aufgedeckt",
              backToSlide: "Weiter: zurück zur Folie",
              // Kopf, Leiste und „Mehr“.
              back: "Zurück", forward: "Weiter",
              more: "Mehr", undoStroke: "Letzten Strich weg",
              bringBack: "Zurückholen", beamerOn: "Beamer zeigt diese Folie",
              beamerShort: "Beamer an", beamerLost: "Kein Vortragsfenster · tippen zum Öffnen",
              beamerCut: "Keine Verbindung zum Beamer",
              beamerBlack: "Beamer ist schwarz · tippen zum Zeigen", beamerFrozen: "Beamer eingefroren · tippen zum Lösen",
              clockStart: "# min starten", clockGo: "Uhr starten",
              clockMore: "+1 min", clockEnd: "Beenden",
              moreRoom: "Beamer", moreInk: "Zeichnung",
              moreView: "Dieses Pult", mFreeze: "Einfrieren",
              mOverview: "Übersicht", mClock: "Klassenuhr stellen",
              mMedia: "Medien", mClear: "Zeichnung leeren",
              mFinger: "Finger malt", mLight: "Hell / dunkel",
              mBelow: "Notiz unter Folie", mTimes: "Vortragszeiten",
              mKeys: "Alle Tasten")),
    en: (no-note: "no note",
         help: "← → page · 1–9 clock · 0 clock off · o overview · f full screen · n speaker view",
         help-speaker-short: "← → page · b black · e freeze · t class clock · m pen/pointer · ⇧L light/dark · ? all keys",
         help-speaker: "Paging: ← →|slide · ↑ ↓|note line · Home|to start · End|to finish · o|overview § Projector: b .|black · ⇧B|board · e|freeze · n|raise talk § Time: 1–9|minutes as a clock (or gap) · 0|clock off · t|class clock · ⇧T|clock on the slide · ⇧← ⇧→|one minute · d|talk times · r|reset elapsed § Drawing: m|pen/pointer · c|colour · z|Undo last stroke · x|Clear drawing § View: ,|More · ⇧L|light/dark · k|pause media · j/l|−/+ 10 s · + −|note size · ⇧S|solution · f|full screen · ?|all keys · Esc|closes",
         textbox: (label: "Text box", hint: "Click to write", smaller: "smaller text", bigger: "larger text", font: "change font", clear: "Clear", confirm: "Really clear?", done: "Done"),
         sp: (values: (title: "Values", reveal: "Show result", hide: "Hide result", entry: "Entry", overview: "Overview",
                       ok: "OK", group: "Group", groupsToday: "Groups today", upTo: "show groups 1–{}", all: "all",
                       exclude: "leave out", readmit: "bring back in", percent: "Percent", count: "Count", line: "Line",
                       covered: "covered", more: "More", del: "Delete", lost: "no connection", refused: "{} not taken: {}", notToday: "not here today: {}", csv: "Save CSV", clear: "Clear all values",
                       clearSure: "Really clear?", bringBack: "Bring back", of: "{} of {}", sum: "Sum",
                       missing: "{} missing", tooMany: "{} too many", incomplete: "incomplete",
                       outside: "outside the axis", notInDeck: "not in the deck", atLeast: "at least {}",
                       atMost: "at most {}", whole: "whole numbers only", notNumber: "not a number", saved: "Saved: {}",
                       full: "at most {} entries", nr: "No.", state: "Status", valid: "valid", excluded: "left out",
                       modValues: "values of the class",
                       // Werte von Schülergeräten.
                       collect: "Collect from iPads", collectOn: "Collect more", restart: "Start over", collectEnd: "Stop collecting",
                       collectOver: "Collecting has ended", qrOn: "Show QR code", qrOff: "Hide QR code", newCode: "New code",
                       passOn: "Allow passing on", otherAddress: "other address", ipads: "iPads", ipad: "iPad",
                       ipadOne: "1 iPad", ipadMany: "{} iPads", byHand: "by hand", nValues: "{} values", absent: "missing: {}", hidden: "left out: {}",
                       absentMany: "missing: {} groups", release: "Release iPad", newExcluded: "new, left out", wanted: "wanted to change",
                       nobody: "No iPad here yet. Call out the values?", noNet: "No network: enter the values by hand",
                       moved: "The address has changed: show the code again", black: "The projector is black",
                       frozen: "frozen: the code appears on unfreezing", scan: "Scan", browser: "or in the browser:", code: "Code"),
              klasse: (group: "Drawing and class",
                       label: "Class", ask: "Which class?", ask-short: "Class?", goon: "Paging works without",
                       last: "last", no-class: "No class", other: "Other …", change: "Change class", new: "New class",
                       create: "Create", still: "still #?", saved: "saved", unsaved: "not saved", conflict: "two versions",
                       noted: "Understood", draft: "Last time without a class", stroke: "1 stroke", strokes: "# strokes",
                       text: "1 text", texts: "# texts", to-class: "To #", drop: "Discard", confirm: "Really?",
                       new-work: "Something was added since you chose #.", there: "There is already work without a class.",
                       take: "Take new work to #", take-along: "Take new work along", only-switch: "Just switch",
                       keep: "Keep what is there", empty: "Start empty", cancel: "Cancel",
                       aside: "Starting anew keeps it alongside.", fresh: "Start anew",
                       lasting: "Permanent only with “Save file” (under “More”).",
                       elsewhere: "Saved in # because the deck's folder is locked.",
                       late: "Something belonged to another class and was not taken over.",
                       gone: "#: the previous work is set aside.", undo: "Bring back", pdf: "Lesson as PDF",
                       pdf-for: "Lesson as PDF: for which class?", all: "all slides", until: "up to slide #",
                       until-here: "only up to here (#)", working: "PDF …", ready: "PDF ready", failed: "no PDF",
                       setting: "Setting the PDF …", done: "Done: #", details: "Details", print: "Print / save as PDF",
                       command: "Save file and copy command", copied: "Saved and copied. Paste it into the terminal.",
                       onmac: "Please press on the Mac.", reveal: "Show in Finder", reveal-file: "Show file in Finder",
                       share: "Share …", save: "Save file", load: "Load file", files-mac: "Save and load on the Mac.",
                       written: "Saved: #", loaded: "Loaded.",
                       loaded-draft: "Loaded, without a class. It is waiting above.", foreign: "This file belongs to “#”.",
                       anyway: "Load anyway", has: "# already has something here:", replace: "Replace", more: "More",
                       orphans: "Unassigned", was: "Slide “#”", earlier: "Earlier version", assign: "To current slide",
                       count: "Slide “#” now exists # times.", recount: "Is what was written in the right place?", look: "Look",
                       yes: "Yes", clear: "Clear #", clear-sure: "Really clear #?", clear-all: "Clear everything",
                       f-voll: "Storage full. New work is still visible but not saved.",
                       f-voll-app: "The Mac is full. New work is still visible but not saved. It is saved once there is room.",
                       f-gesperrt: "The browser stores nothing here.",
                       f-rechte: "The Mac cannot save here. New work is still visible.",
                       f-konflikt: "Changed on another device. Both versions are saved.",
                       f-kaputt: "The file of # cannot be read.", f-neuer: "The file of # comes from a newer version.",
                       f-name: "Letters, digits, spaces, . _ - only", f-allein: "No connection to the talk window.",
                       f-zeit: "The talk window does not answer.",
                       f-veraltet: "The class was changed elsewhere. Please try again.",
                       f-laedt: "One moment, the class is loading.",
                       f-druck: "This window cannot print. Please press on the Mac.", f-gross: "The file is too large.",
                       f-feld: "There is no text box on this slide.", f-pdf: "The PDF was not made.",
                       f-befehl: "Too much for a command. Please print.",
                       f-kopie: "Saved, but the browser does not allow copying.", f-sonst: "That did not work."),
              clock: "clock",
              youtubeLoading: "Loading YouTube…",
              youtubeLoad: "YouTube could not load (network / embedding permissions).",
              youtubeOrigin: "Open the deck over HTTP(S); YouTube requires a Referer.",
              youtubeUnavailable: "Video unavailable or embedding not allowed.",
              youtubeBlocked: "Click Play on the stage to allow playback.", elapsed: "elapsed", target: "target (min)",
              left: "remaining", pace: "pace",
              note: "note", next: "up next", current: "current slide",
              nextStep: "next click", nextSlide: "next slide",
              end: "end of talk", slide: "slide", step: "step",
              ahead: "ahead", behind: "behind", onplan: "on plan",
              black: "black", pen: "pen",
              pointer: "pointer", erase: "eraser",
              penMore: "More pen colours", penOwn: "Own colour …",
              penRemove: "Remove own colour", penFaint: "hard to see on this slide",
              cOrange: "orange", cBrown: "brown", cYellow: "yellow", cTeal: "turquoise",
              cViolet: "violet", cPink: "pink", cGrey: "grey",
              full: "full", pinned: "pinned",
              timer: "class clock", over: "over",
              sound: "sound",
              light: "light", dark: "dark",
              split: "slide / note split",
              splitTip: "drag up for more note · double-click resets",
              resetTip: "reset elapsed",
              resetDone: "Reset",
              clockTip: "set or stop the class clock",
              clockDone: "class clock stopped",
              inkCleared: "Cleared",
              pointerNone: "nothing to point at on this slide",
              viewCustomize: "customize view", viewTitle: "View",
              viewClose: "close", viewPresets: "presets",
              presetFull: "Full", presetLesson: "Lesson",
              presetMinimal: "Minimal", presetCustom: "custom",
              viewModules: "show", modNext: "next step",
              modNotes: "note", modElapsed: "elapsed time",
              modProgress: "slide and step", modTarget: "target duration",
              modClock: "class clock", modTools: "drawing tools",
              modMedia: "media controls",
              viewMediaHint: "only with media",
              viewOff: "switched off in this deck", viewNoNotes: "deck has no notes",
              viewNotStored: "settings are not saved",
              viewReset: "Reset everything",
              viewResetDone: "view reset",
              solution: "Solution",
              cover: "Cover",
              onlyHere: "visible only here",
              coverAll: "cover note and solution",
              covered: "Covered",
              showAgain: "Show again",
              noteLarge: "enlarge note",
              noteSmall: "note at normal size",
              matOpen: "enlarge table and figure",
              matClose: "tap to close",
              sideSplitTip: "drag left for more note · double-click resets",
              sideHint: "The note is on the right now.",
              sideBack: "Put it back below",
              sideKeep: "Keep right",
              modSolution: "solution button",
              viewNotesAt: "note",
              notesSide: "right",
              notesBelow: "below",
              board: "Board", boardNew: "New", boardClose: "Close",
              boardCount: "Board {} of {}", boardOf: "for slide {}",
              boardsMore: "+ {} boards", boardMore: "+ 1 board",
              squares: "Squares", lines: "Lines", dots: "Dots",
              axes: "Axes", blank: "Blank", area: "Drawing area",
              gap: "Gap", gapNext: "Reveal gap {}", gapOf: "{} of {} open",
              gapAllOpen: "Reveal gaps", gapAllClose: "Cover gaps",
              gapCovered: "covered", gapOpen: "revealed",
              backToSlide: "Next: back to the slide",
              back: "Back", forward: "Next",
              more: "More", undoStroke: "Undo last stroke",
              bringBack: "Bring back", beamerOn: "Projector shows this slide",
              beamerShort: "Projector on", beamerLost: "No talk window · tap to open",
              beamerCut: "No connection to the projector",
              beamerBlack: "Projector is black · tap to show", beamerFrozen: "Projector frozen · tap to release",
              clockStart: "Start # min", clockGo: "Start clock",
              clockMore: "+1 min", clockEnd: "Stop",
              moreRoom: "Projector", moreInk: "Drawing",
              moreView: "This view", mFreeze: "Freeze",
              mOverview: "Overview", mClock: "Set class clock",
              mMedia: "Media", mClear: "Clear drawing",
              mFinger: "Finger draws", mLight: "Light / dark",
              mBelow: "Note below slide", mTimes: "Talk times",
              mKeys: "All keys")),
    fr: (no-note: "aucune note",
         help: "← → naviguer · 1–9 minuterie · 0 arrêter · o aperçu · f plein écran · n vue présentateur",
         help-speaker-short: "← → naviguer · b noir · e figer · t minuterie · m stylo/pointeur · ⇧L clair/sombre · ? toutes les touches",
         help-speaker: "Naviguer: ← →|diapo · ↑ ↓|ligne de note · Origine|au début · Fin|à la fin · o|aperçu § Projecteur: b .|noir · ⇧B|tableau · e|figer · n|ramener l'exposé § Temps: 1–9|minutes en minuterie (ou trou) · 0|arrêter · t|minuterie · ⇧T|minuterie sur la diapo · ⇧← ⇧→|une minute · d|temps de l'exposé · r|remettre à zéro § Dessin: m|stylo/pointeur · c|couleur · z|Annuler le dernier trait · x|Effacer le dessin § Vue: ,|Plus · ⇧L|clair/sombre · k|pause média · j/l|−/+ 10 s · + −|taille de la note · ⇧S|corrigé · f|plein écran · ?|toutes les touches · Échap|ferme",
         textbox: (label: "Zone de texte", hint: "Cliquer pour écrire", smaller: "texte plus petit", bigger: "texte plus grand", font: "changer de police", clear: "Effacer", confirm: "Vraiment effacer ?", done: "Terminé"),
         sp: (values: (title: "Valeurs", reveal: "Montrer le résultat", hide: "Masquer le résultat", entry: "Saisie",
                       overview: "Aperçu", ok: "OK", group: "Groupe", groupsToday: "Groupes aujourd'hui",
                       upTo: "montrer les groupes 1–{}", all: "tous", exclude: "écarter", readmit: "reprendre",
                       percent: "Pourcentage", count: "Effectif", line: "Droite", covered: "masqué", more: "Plus", del: "Effacer", lost: "pas de connexion", refused: "{} non repris : {}", notToday: "absent aujourd'hui : {}",
                       csv: "Enregistrer en CSV", clear: "Effacer toutes les valeurs", clearSure: "Vraiment effacer ?",
                       bringBack: "Récupérer", of: "{} sur {}", sum: "Somme", missing: "il manque {}",
                       tooMany: "{} de trop", incomplete: "incomplet", outside: "hors de l'axe",
                       notInDeck: "absent de la présentation", atLeast: "au moins {}", atMost: "au plus {}",
                       whole: "nombres entiers seulement", notNumber: "pas un nombre", saved: "Enregistré : {}",
                       full: "au plus {} entrées", nr: "N°", state: "État", valid: "valide", excluded: "écarté",
                       modValues: "valeurs de la classe",
                       // Werte von Schülergeräten.
                       collect: "Collecter par iPad", collectOn: "Continuer la collecte", restart: "Recommencer", collectEnd: "Terminer la collecte",
                       collectOver: "Collecte terminée", qrOn: "Afficher le code QR", qrOff: "Masquer le code QR", newCode: "Nouveau code",
                       passOn: "Autoriser le partage", otherAddress: "autre adresse", ipads: "iPads", ipad: "iPad",
                       ipadOne: "1 iPad", ipadMany: "{} iPads", byHand: "à la main", nValues: "{} valeurs", absent: "manque : {}", hidden: "écarté : {}",
                       absentMany: "manquent : {}", release: "Libérer l’iPad", newExcluded: "nouveau, écarté", wanted: "voulait modifier",
                       nobody: "Aucun iPad pour l’instant. Valeurs à voix haute ?", noNet: "Pas de réseau : saisir les valeurs à la main",
                       moved: "L’adresse a changé : afficher le code à nouveau", black: "Le projecteur est noir",
                       frozen: "figé : le code apparaîtra au dégel", scan: "Scanner", browser: "ou dans le navigateur :", code: "Code"),
              klasse: (group: "Dessin et classe",
                       label: "Classe", ask: "Quelle classe ?", ask-short: "Classe ?", goon: "On peut avancer sans",
                       last: "dernière", no-class: "Sans classe", other: "Autre …", change: "Changer de classe",
                       new: "Nouvelle classe", create: "Créer", still: "toujours # ?", saved: "enregistré",
                       unsaved: "non enregistré", conflict: "deux versions", noted: "Compris",
                       draft: "Dernière fois sans classe", stroke: "1 tracé", strokes: "# tracés", text: "1 texte",
                       texts: "# textes", to-class: "Vers #", drop: "Supprimer", confirm: "Vraiment ?",
                       new-work: "Du nouveau s'est ajouté depuis le choix de #.",
                       there: "Il y a déjà du contenu sans classe.", take: "Emporter le nouveau vers #",
                       take-along: "Emporter le nouveau", only-switch: "Changer seulement", keep: "Garder le contenu",
                       empty: "Commencer à vide", cancel: "Annuler", aside: "Un nouveau départ la conserve à côté.",
                       fresh: "Recommencer", lasting: "Durable seulement avec « Enregistrer le fichier » (sous « Plus »).",
                       elsewhere: "Enregistré dans #, car le dossier du deck est verrouillé.",
                       late: "Quelque chose appartenait à une autre classe et n'a pas été repris.",
                       gone: "# : le contenu précédent est mis de côté.", undo: "Rétablir", pdf: "Séance en PDF",
                       pdf-for: "Séance en PDF : pour quelle classe ?", all: "toutes les diapos",
                       until: "jusqu'à la diapo #", until-here: "seulement jusqu'ici (#)", working: "PDF …",
                       ready: "PDF prêt", failed: "pas de PDF", setting: "Le PDF se compose …", done: "Terminé : #",
                       details: "Détails", print: "Imprimer / enregistrer en PDF",
                       command: "Enregistrer et copier la commande",
                       copied: "Enregistré et copié. À coller dans le terminal.", onmac: "À faire sur le Mac.",
                       reveal: "Afficher dans le Finder", reveal-file: "Afficher le fichier dans le Finder",
                       share: "Partager …", save: "Enregistrer le fichier", load: "Charger un fichier",
                       files-mac: "Enregistrer et charger sur le Mac.", written: "Enregistré : #", loaded: "Chargé.",
                       loaded-draft: "Chargé, sans classe. C'est prêt ci-dessus.",
                       foreign: "Ce fichier appartient à « # ».", anyway: "Charger quand même", has: "# contient déjà :",
                       replace: "Remplacer", more: "Plus", orphans: "Non attribué", was: "Diapo « # »",
                       earlier: "Version antérieure", assign: "Vers cette diapo",
                       count: "La diapo « # » existe maintenant # fois.", recount: "Ce qui est écrit est-il au bon endroit ?",
                       look: "Voir", yes: "Oui", clear: "Effacer #", clear-sure: "Vraiment effacer # ?", clear-all: "Tout effacer",
                       f-voll: "Mémoire pleine. Le nouveau reste visible, mais n'est pas enregistré.",
                       f-voll-app: "Le Mac est plein. Le nouveau reste visible, mais n'est pas enregistré. Il le sera dès qu'il y aura de la place.",
                       f-gesperrt: "Le navigateur n'enregistre rien ici.",
                       f-rechte: "Le Mac ne peut rien enregistrer ici. Le nouveau reste visible.",
                       f-konflikt: "Modifié sur un autre appareil. Les deux versions sont enregistrées.",
                       f-kaputt: "Le fichier de # est illisible.",
                       f-neuer: "Le fichier de # vient d'une version plus récente.",
                       f-name: "Lettres, chiffres, espaces, . _ - seulement",
                       f-allein: "Pas de liaison avec la fenêtre de l'exposé.",
                       f-zeit: "La fenêtre de l'exposé ne répond pas.",
                       f-veraltet: "La classe a changé entre-temps. Veuillez réessayer.",
                       f-laedt: "Un instant, la classe se charge.",
                       f-druck: "Cette fenêtre ne peut pas imprimer. À faire sur le Mac.",
                       f-gross: "Le fichier est trop volumineux.",
                       f-feld: "Il n'y a pas de zone de texte sur cette diapo.", f-pdf: "Le PDF n'a pas été créé.",
                       f-befehl: "Trop pour une commande. Veuillez imprimer.",
                       f-kopie: "Enregistré, mais le navigateur refuse la copie.", f-sonst: "Cela n'a pas marché."),
              clock: "heure",
              youtubeLoading: "Chargement de YouTube…",
              youtubeLoad: "Impossible de charger YouTube (réseau / autorisation).",
              youtubeOrigin: "Ouvrir le diaporama en HTTP(S) ; YouTube exige un Referer.",
              youtubeUnavailable: "Vidéo indisponible ou intégration interdite.",
              youtubeBlocked: "Cliquer sur Play sur la scène pour autoriser la lecture.", elapsed: "écoulé", target: "durée (min)",
              left: "restant", pace: "rythme",
              note: "note", next: "ensuite", current: "diapo en cours",
              nextStep: "prochain clic", nextSlide: "diapo suivante",
              end: "fin de l'exposé", slide: "diapo", step: "étape",
              ahead: "en avance", behind: "en retard", onplan: "dans les temps",
              black: "noir", pen: "stylo",
              pointer: "pointeur", erase: "gomme",
              penMore: "Autres couleurs du stylo", penOwn: "Autre couleur …",
              penRemove: "Retirer cette couleur", penFaint: "à peine visible sur cette diapositive",
              cOrange: "orange", cBrown: "brun", cYellow: "jaune", cTeal: "turquoise",
              cViolet: "violet", cPink: "rose", cGrey: "gris",
              full: "plein écran", pinned: "sur la diapo",
              timer: "minuterie", over: "dépassé",
              sound: "son",
              light: "clair", dark: "sombre",
              split: "partage diapo / note",
              splitTip: "tirer vers le haut : plus de note · double-clic pour rétablir",
              resetTip: "remettre l'écoulé à zéro",
              resetDone: "Remis à zéro",
              clockTip: "régler ou arrêter la minuterie",
              clockDone: "minuterie arrêtée",
              inkCleared: "Effacé",
              pointerNone: "rien à pointer sur cette diapo",
              viewCustomize: "personnaliser la vue", viewTitle: "Vue",
              viewClose: "fermer", viewPresets: "préréglages",
              presetFull: "Complète", presetLesson: "Cours",
              presetMinimal: "Épurée", presetCustom: "personnalisée",
              viewModules: "afficher", modNext: "étape suivante",
              modNotes: "note", modElapsed: "temps écoulé",
              modProgress: "diapo et étape", modTarget: "durée visée",
              modClock: "minuterie", modTools: "outils de dessin",
              modMedia: "commandes média",
              viewMediaHint: "seulement avec médias",
              viewOff: "désactivé dans ce deck", viewNoNotes: "deck sans notes",
              viewNotStored: "les réglages ne sont pas enregistrés",
              viewReset: "Tout réinitialiser",
              viewResetDone: "vue réinitialisée",
              solution: "Corrigé",
              cover: "Masquer",
              onlyHere: "visible ici seulement",
              coverAll: "masquer note et corrigé",
              covered: "Masqué",
              showAgain: "Réafficher",
              noteLarge: "agrandir la note",
              noteSmall: "note en taille normale",
              matOpen: "agrandir tableau et figure",
              matClose: "toucher pour fermer",
              sideSplitTip: "tirer vers la gauche : plus de note · double-clic pour rétablir",
              sideHint: "La note est maintenant à droite.",
              sideBack: "Remettre en dessous",
              sideKeep: "Garder à droite",
              modSolution: "bouton corrigé",
              viewNotesAt: "note",
              notesSide: "à droite",
              notesBelow: "en dessous",
              board: "Tableau", boardNew: "Nouveau", boardClose: "Fermer",
              boardCount: "Tableau {} sur {}", boardOf: "pour la diapo {}",
              boardsMore: "+ {} tableaux", boardMore: "+ 1 tableau",
              squares: "Carreaux", lines: "Lignes", dots: "Points",
              axes: "Axes", blank: "Vide", area: "Zone de dessin",
              gap: "Trou", gapNext: "Dévoiler le trou {}", gapOf: "{} sur {} dévoilés",
              gapAllOpen: "Tout dévoiler", gapAllClose: "Tout masquer",
              gapCovered: "masqué", gapOpen: "dévoilé",
              backToSlide: "Suite : retour à la diapo",
              back: "Retour", forward: "Suivant",
              more: "Plus", undoStroke: "Annuler le dernier trait",
              bringBack: "Rétablir", beamerOn: "Le projecteur montre cette diapo",
              beamerShort: "Projecteur actif", beamerLost: "Pas de fenêtre d'exposé · toucher pour ouvrir",
              beamerCut: "Pas de liaison avec le projecteur",
              beamerBlack: "Projecteur noir · toucher pour afficher", beamerFrozen: "Projecteur figé · toucher pour libérer",
              clockStart: "Lancer # min", clockGo: "Lancer la minuterie",
              clockMore: "+1 min", clockEnd: "Arrêter",
              moreRoom: "Projecteur", moreInk: "Dessin",
              moreView: "Cette vue", mFreeze: "Figer",
              mOverview: "Aperçu", mClock: "Régler la minuterie",
              mMedia: "Médias", mClear: "Effacer le dessin",
              mFinger: "Le doigt dessine", mLight: "Clair / sombre",
              mBelow: "Note sous la diapo", mTimes: "Temps de l'exposé",
              mKeys: "Toutes les touches")),
  )
  listen.at(lang, default: listen.en)
}

/// File name of an asset, carrying the version.
#let asset-name(extension) = "typstage-" + runtime-version + "." + extension

/// The runtime files, ready to be written next to the HTML.
///
/// Typst cannot create files. Whoever uses `assets: "split"` or a CDN writes
/// them out once. The content comes from here so the copies cannot drift.
#let runtime-files = (
  (name: asset-name("css"), content: runtime-css),
  (name: asset-name("js"), content: runtime-js),
)
