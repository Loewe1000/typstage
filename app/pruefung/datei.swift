// Werte aus einer CSV-Datei: ein echtes Deck, eine echte Datei, nur der Dialog ist nachgestellt.
// Was darin eine Zahl ist und wohin sie gehört, prüft .github/scripts/pruefe-csv.js.

import AppKit
import WebKit

let dateiAbschnitte: [(String, @MainActor () async -> Void)] = [("datei", datei)]

private let werte = """
(typstage.sammlung.stand('wurf').eintraege.filter(function(e){return e.roh.some(function(r){return r!==null})})\
.map(function(e){return e.g+'='+e.roh.join('|')}).join(' '))
"""
private let satz = "((typstage.sammlung.lage().csv||{}).satz||'').replace(/\\d\\d:\\d\\d:\\d\\d/,'UHR')"
private let lauf = "((typstage.sammlung.lage().csv||{}).lauf||'')"
private func griff(_ t: String) -> String {
    "(function(){var b=document.querySelector('#ts-sp-blatt [data-t=\"\(t)\"]');if(!b||b.disabled)return 'blass';b.click();return 'ja'})()"
}

@MainActor private func datei() async {
    let fm = FileManager.default, ordner = tmp.appendingPathComponent("messung ä")
    try? fm.createDirectory(at: ordner, withIntermediateDirectories: true)
    let u = ordner.appendingPathComponent("Messung Größe.csv")
    func schreib(_ t: String, atomar: Bool = true) { try? Data(t.utf8).write(to: u, options: atomar ? .atomic : []) }
    func haeng(_ t: String) {
        guard let h = try? FileHandle(forWritingTo: u) else { return }
        _ = try? h.seekToEnd(); try? h.write(contentsOf: Data(t.utf8)); try? h.close()
    }
    let echt = Dateileser.frage, blickEcht = Dateileser.blick
    var gefragt: [URL] = [], wahl: URL?
    Dateileser.frage = { o, _, dann in gefragt.append(o); dann(wahl) }
    Dateileser.dehnung = 0.06
    defer { Dateileser.frage = echt; Dateileser.blick = blickEcht; Dateileser.dehnung = 1; Dateileser.frist = 10 }

    let p = await oeffne("sammeln.html")
    let s = p.stageView, v = p.speakerView
    func soll(_ was: String, _ w: String, _ frist: Double = 4) async {
        let gut = await bis(frist, s, werte, w)
        pruefe(gut, was, gut ? "" : await js(s, werte))
    }
    func sagt(_ was: String, _ t: String, _ frist: Double = 4) async {
        let gut = await bis(frist, s, satz, "Messung Größe.csv: " + t)
        pruefe(gut, was, gut ? "" : await js(s, satz))
    }
    // Liegen von anderen Abschnitten Klassen da, fragt das Deck erst nach der Klasse.
    _ = await rufe(s, "typstage.klasse.waehle('')"); await warte(0.4)
    _ = await js(v, "typstage.goto(1)"); await warte(0.6)
    _ = await js(v, "document.querySelector('[data-k=werte]').click()"); await warte(0.6)
    _ = await js(v, "document.querySelector('#ts-sp-blatt [data-k=w-details]').click()"); await warte(0.6)
    let abgebrochen = await js(v, griff("csv:waehle"))
    _ = await bis(3) { gefragt.count == 1 }
    await warte(0.6)
    let ohne = await js(s, lauf)
    pruefe(abgebrochen == "ja" && gefragt.map { $0.resolvingSymlinksInPath().path } == [arbeit.resolvingSymlinksInPath().path] && ohne.isEmpty, "Dialog beim Deck, abgebrochen: nichts", "\(abgebrochen) \(gefragt.map(\.path)) \(ohne)")

    wahl = u
    schreib("1;2\r\n1,5;2\r\n10;20\r\n")
    _ = await js(v, griff("csv:waehle"))
    await soll("gewählt und gelesen; 1,5 ist keine ganze Zahl", "1=|2 2=10|20")
    await sagt("Name mit Umlaut, ohne Pfad", "2 rows, last UHR. Does not fit: 1, first in row 2: 1 whole numbers only.")
    let ganz = await js(s, "JSON.stringify(typstage.sammlung.lage()) + JSON.stringify(typstage.app.start)")
    pruefe(!ganz.contains("/messung") && !ganz.contains(ordner.lastPathComponent), "das Deck erfährt keinen Ort")
    haeng("3;4\r\n")
    await soll("angehängt", "1=|2 2=10|20 3=3|4")
    haeng("5;6\r\n7;")
    await soll("letzte Zeile halb: gilt erst, wenn sie ruht", "1=|2 2=10|20 3=3|4 4=5|6")
    haeng("8\r\n")
    await soll("dann ganz", "1=|2 2=10|20 3=3|4 4=5|6 5=7|8")
    haeng("9;9")
    await soll("ruht ohne Zeilenende", "1=|2 2=10|20 3=3|4 4=5|6 5=7|8 6=9|9")

    // Dieselbe Größe und dieselbe Zeit, aber eine andere Datei: nur an der Nummer zu sehen.
    schreib("1;2\n11;12\n")
    await soll("atomar ersetzt", "1=11|12")
    var alt = stat(); _ = stat(u.path, &alt)
    await warte(1)
    let neu = ordner.appendingPathComponent("neu")
    try? Data("1;2\n13;14\n".utf8).write(to: neu)
    utimensat(AT_FDCWD, neu.path, [alt.st_atimespec, alt.st_mtimespec], 0)
    _ = rename(neu.path, u.path)
    await soll("ersetzt bei gleicher Größe und Zeit", "1=13|14")

    // In Ruhe gelassen wird nichts gelesen und nichts geschrieben.
    await warte(1)
    let rev = await js(s, "typstage.pruef.klasse().dok.rev")
    try? fm.setAttributes([.modificationDate: Date()], ofItemAtPath: u.path)
    await warte(1.2)
    let danach = await js(s, "typstage.pruef.klasse().dok.rev")
    pruefe(rev == danach, "nur die Zeit neu: nichts geschrieben", "\(rev) \(danach)")

    try? fm.moveItem(at: u, to: neu)
    await sagt("Datei weg", "The file is not there right now. The values stay.")
    await soll("Werte bleiben", "1=13|14", 0)
    try? fm.moveItem(at: neu, to: u)
    await sagt("wieder da", "1 row, last UHR.")
    chmod(u.path, 0)
    schreibZeit(u)
    await sagt("gesperrt", "The file cannot be read. The values stay.")
    chmod(u.path, 0o644)
    await sagt("wieder frei", "1 row, last UHR.")
    schreib("", atomar: false)
    await sagt("leer", "The file is empty. The values stay.")
    let zeile = "1;2\n", viel = String(repeating: "\n", count: 2_000_000 - 8)
    schreib(zeile + "1;1\n" + viel)
    await soll("genau 2 MB", "1=1|1", 8)
    schreib(zeile + "2;2\n" + viel + "\n")
    await sagt("ein Byte mehr", "Over 2 MB, nothing new read.")
    await soll("Werte bleiben", "1=1|1", 0)

    // Zeichensätze, bis in den Satz am Pult.
    let kopf = "Gruppe;1;2\nGrün;1;1\n2;3;3\n"
    for (n, d) in [("Windows-1252", kopf.data(using: .windowsCP1252)), ("UTF-8 mit Marke", Data([0xEF, 0xBB, 0xBF]) + Data(kopf.utf8)),
                   ("UTF-16", kopf.data(using: .utf16)), ("Mac: UTF-16 BE", Data([0xFE, 0xFF]) + (kopf.data(using: .utf16BigEndian) ?? Data()))] {
        schreib("1;2\n"); await soll(n + ", vorher leer", "")
        try? d?.write(to: u, options: .atomic)
        await soll(n, "2=3|3")
        await sagt(n + ", Umlaut", "2 rows, last UHR. Row 2: there is no group “Grün”.")
    }
    pruefe(Dateileser.text(Data([0x80, 0xE4]), fest: true) == "€ä", "Windows-1252, nicht Latin-1")
    pruefe(Dateileser.text(Data("aä".utf8).dropLast(), fest: false) == "a" && Dateileser.text(Data("aä".utf8).dropLast(), fest: true) == "aÃ",
           "ein halbes Zeichen am Ende ist noch kein Windows-1252")

    // Ein Laufwerk, das hängt: Der Hauptthread läuft, Blicke stapeln sich nicht, das Pult sagt es.
    let sperre = DispatchSemaphore(value: 0), zahl = Zaehler()
    Dateileser.frist = 0.5
    Dateileser.blick = { a, b in zahl.dazu(); sperre.wait(); return blickEcht(a, &b) }
    await sagt("Laufwerk hängt", "The file is not there right now. The values stay.")
    let ab = Date(); await warte(1)
    pruefe(zahl.n == 1 && Date().timeIntervalSince(ab) < 1.5, "ein Blick, kein Stau, die App läuft weiter", "\(zahl.n)")
    Dateileser.blick = blickEcht; Dateileser.frist = 10
    sperre.signal()
    await sagt("geht wieder", "2 rows, last UHR. Row 2: there is no group “Grün”.")

    // Takt: Mit 10 s dauert es doppelt so lang, und beim Umstellen sieht sie gleich nach.
    let zehn = await js(v, griff("csv:10"))
    let gilt = await bis(3, s, "typstage.sammlung.lage().csv.takt", "10")
    pruefe(zehn == "ja" && gilt, "alle 10 s")

    // Die Bühne lädt neu: kein zweiter Lauf, „Weiter lesen“ steht da.
    let vorher = await js(s, lauf)
    s?.reload()
    _ = await bis(10, s, "!!(window.typstage && typstage.app && typstage.app.start && typstage.app.start.dateien)", "true")
    await warte(2.5)
    let nachgesehen = Zaehler()
    Dateileser.blick = { a, b in nachgesehen.dazu(); return blickEcht(a, &b) }
    schreib("1;2\n7;7\n"); await warte(1.5)
    pruefe(nachgesehen.n == 0, "und niemand sieht mehr nach", "\(nachgesehen.n)")
    Dateileser.blick = blickEcht
    let still = await js(s, lauf), bot = await js(s, "typstage.app.start.dateien.wurf")
    pruefe(!vorher.isEmpty && still.isEmpty && bot == u.lastPathComponent, "nach ⌘R beginnt nichts von selbst, angeboten wird es", "\(still) \(bot)")
    _ = await js(v, "(function(){typstage.goto(1);if(!document.querySelector('#ts-sp-blatt:not([hidden]) .ts-sp-werte'))document.querySelector('[data-k=werte]').click();var k=document.querySelector('.ts-sp-werte');if(!k.hasAttribute('data-det'))k.querySelector('[data-k=w-details]').click()})()")
    await warte(0.8)
    let weiter = await js(v, griff("csv:weiter"))
    await soll("Weiter lesen, ohne Dialog", "1=7|7")
    pruefe(weiter == "ja" && gefragt.count == 2, "nur zweimal gefragt", "\(weiter) \(gefragt.count)")

    // Gemeldet wird nur Neues: der Text, bis er fest ist, und jede Störung einmal.
    var kam: [String] = []
    let l = Dateileser(deck: ordner.appendingPathComponent("anderes.html")) { d in
        kam.append(d["fehler"] as? String ?? ((d["fest"] as? Bool) == true ? "fest" : "Text"))
    }
    if let fenster = p.stageWindow { l.tu(["was": "waehle", "id": "x"], fenster: fenster) { _ in } }
    await warte(1.5)
    try? fm.moveItem(at: u, to: neu); await warte(1.2)
    try? fm.moveItem(at: neu, to: u); await warte(1.2)
    l.beende()
    pruefe(kam == ["Text", "fest", "weg", "fest"], "gemeldet wird nur, was neu ist", kam.joined(separator: " "))

    // Nur, was im Dialog gewählt wurde: Ein Pfad aus dem Deck zählt nicht.
    let fremd = await js(s, "(webkit.messageHandlers.typstageApp.postMessage({tu:'datei',was:'weiter',id:'andere',pfad:'/etc/hosts',name:'/etc/hosts'}).then(function(a){window.FREMD=JSON.stringify(a)}),1)")
    let nein = await bis(3, s, "window.FREMD||''", "{\"fehler\":\"nichts\"}")
    pruefe(fremd == "1" && nein, "einen Ort nimmt die Brücke nicht an")

    // Die Bühne lädt neu oder schließt, während der Dialog offen ist: Die Wahl gilt nicht mehr.
    var offen: ((URL?) -> Void)?, sagte: [String: Any] = [:], spaet = 0
    Dateileser.frage = { _, _, dann in offen = dann }
    let l2 = Dateileser(deck: ordner.appendingPathComponent("drittes.html")) { _ in spaet += 1 }
    if let fenster = p.stageWindow { l2.tu(["was": "waehle", "id": "x"], fenster: fenster) { sagte = $0 } }
    l2.beende()
    offen?(u); await warte(1)
    pruefe(offen != nil && sagte["ab"] as? Bool == true && spaet == 0 && l2.gemerkt.isEmpty, "Dialog von vorher zählt nicht", "\(sagte) \(spaet)")

    // Gleicher Name, anderer Ordner: eine andere Datei, und der Ort bleibt geheim.
    let eins = Dateileser.kennung(u), zwei = Dateileser.kennung(tmp.appendingPathComponent(u.lastPathComponent))
    pruefe(eins != zwei && [eins, zwei].allSatisfy { $0.range(of: "^[a-z0-9]{6}$", options: .regularExpression) != nil }, "Kennung je Ort", "\(eins) \(zwei)")

    // Schluss mit dem Fenster.
    let z2 = Zaehler()
    Dateileser.blick = { a, b in z2.dazu(); return blickEcht(a, &b) }
    await warte(1)
    let lebte = z2.n
    await zu(p)
    await warte(0.6); let beim = z2.n; await warte(1.2)
    pruefe(lebte > 0 && z2.n == beim, "Vortrag zu: niemand sieht mehr nach", "\(lebte) \(beim) \(z2.n)")
}
private func schreibZeit(_ u: URL) { utimes(u.path, nil) }
/// Zählt aus jeder Reihe.
private final class Zaehler {
    private let s = NSLock(); private var z = 0
    var n: Int { s.lock(); defer { s.unlock() }; return z }
    func dazu() { s.lock(); z += 1; s.unlock() }
}
