// Werte aus einer CSV-Datei, laufend nachgelesen: „CSV-Datei lesen …“ im Werteblatt.
//
// Die Datei wählt immer ein Mensch im Dateidialog. Gemerkt wird ihr Ort je Deck und Sammlung
// in den Einstellungen der App; das Deck erfährt nur ihren Namen und ihren Text. Hier wird
// nachgesehen, gelesen und in Text verwandelt. Was darin eine Zahl ist und zu welchem Feld
// sie gehört, entscheidet die Bühne.
//
// Gelesen wird nie auf dem Hauptthread: Ein Netzlaufwerk, das hängt, hält nur seinen eigenen
// Blick auf. Der nächste folgt erst, wenn der vorige zurück ist.

import AppKit
import UniformTypeIdentifiers

final class Dateileser {
    static let hoechstens = 2_000_000
    /// Sekunden, nach denen ein Blick als hängend gilt, und die Dehnung des Takts. Die Prüfung setzt eigene.
    static var frist = 10.0, dehnung = 1.0
    /// `stat`; die Prüfung lässt es hängen.
    static var blick: (String, inout stat) -> Int32 = { stat($0, &$1) }
    /// Der Dateidialog; die Prüfung antwortet selbst.
    static var frage: (URL, NSWindow, @escaping (URL?) -> Void) -> Void = { ordner, fenster, dann in
        let p = NSOpenPanel()
        p.allowedContentTypes = [.commaSeparatedText, .tabSeparatedText, .plainText]
        p.directoryURL = ordner
        p.beginSheetModal(for: fenster) { r in dann(r == .OK ? p.url : nil) }
    }

    private let deck: URL
    /// Reicht der Bühne, was es Neues gibt.
    private let an: ([String: Any]) -> Void
    private var lauf: Lauf?
    /// Zählt, wie oft die Bühne neu begann: Ein Dialog, der noch von vorher offen ist, gilt nicht mehr.
    private var runde = 0

    init(deck: URL, an: @escaping ([String: Any]) -> Void) { self.deck = deck; self.an = an }

    // MARK: Gemerkt

    private static let merker = "csvDateien"
    private func orte() -> [String: String] {
        (UserDefaults.standard.dictionary(forKey: Self.merker)?[deck.path] as? [String: String]) ?? [:]
    }
    private func merke(_ id: String, _ u: URL) {
        var alle = UserDefaults.standard.dictionary(forKey: Self.merker) ?? [:], hier = orte()
        hier[id] = u.path
        alle[deck.path] = hier
        UserDefaults.standard.set(alle, forKey: Self.merker)
    }
    /// Die Namen der gemerkten Dateien je Sammlung.
    var gemerkt: [String: String] { orte().mapValues { ($0 as NSString).lastPathComponent } }

    // MARK: Was die Bühne will

    func tu(_ o: [String: Any], fenster: NSWindow?, _ antwort: @escaping ([String: Any]) -> Void) {
        let id = o["id"] as? String ?? "", takt = o["takt"] as? Int == 10 ? 10.0 : 5.0
        switch o["was"] as? String ?? "" {
        case "waehle":
            guard !id.isEmpty, let fenster, fenster.attachedSheet == nil else { return antwort(["fehler": "offen"]) }
            let ordner = orte()[id].map { URL(fileURLWithPath: $0) } ?? deck
            let n = runde
            Self.frage(ordner.deletingLastPathComponent(), fenster) { [weak self] u in
                guard let self, let u, n == self.runde else { return antwort(["ab": true]) }
                self.merke(id, u)
                self.beginne(u, takt, antwort)
            }
        case "weiter":
            guard let ort = orte()[id] else { return antwort(["fehler": "nichts"]) }
            beginne(URL(fileURLWithPath: ort), takt, antwort)
        case "takt":
            guard let l = lauf, l.id == o["lauf"] as? String else { return antwort(["fehler": "zu"]) }
            l.takt = takt
            if l.fertig == l.blick { sieh(l) }
            antwort(["ok": true])
        case "beende":
            if lauf?.id == o["lauf"] as? String { halt() }
            antwort(["ok": true])
        default: antwort(["fehler": "unbekannt"])
        }
    }

    /// Schluss, ohne die Datei zu vergessen: Die Bühne lädt neu, oder der Vortrag schließt.
    func beende() { runde += 1; halt() }
    private func halt() { lauf?.aus = true; lauf = nil }

    private func beginne(_ u: URL, _ takt: Double, _ antwort: @escaping ([String: Any]) -> Void) {
        halt()
        let l = Lauf(u, takt)
        lauf = l
        // Erst die Antwort: Mit ihr lernt die Bühne den Lauf kennen, zu dem der erste Text gehört.
        antwort(["ok": true, "lauf": l.id, "name": u.lastPathComponent, "ort": Self.kennung(u)])
        sieh(l)
    }
    /// Unterscheidet zwei Dateien gleichen Namens, ohne ihren Ort zu verraten: sechs Zeichen aus dem Pfad gerechnet.
    static func kennung(_ u: URL) -> String {
        let h = u.path.utf8.reduce(UInt64(7)) { ($0 &* 1_099_511_628_211) ^ UInt64($1) }
        return String(("00000" + String(h, radix: 36)).suffix(6))
    }

    private func sieh(_ l: Lauf) {
        guard !l.aus else { return }
        l.blick += 1
        let n = l.blick
        l.reihe.async { [weak self] in
            let r = l.lies(), f = l.fehler
            DispatchQueue.main.async {
                guard let self, !l.aus else { return }
                l.fertig = n
                let hing = l.haengt
                l.haengt = false
                if let r = r ?? (!hing ? nil : f.isEmpty ? ["wieder": true] : ["fehler": f]) { self.sag(l, r) }
                DispatchQueue.main.asyncAfter(deadline: .now() + l.takt * Self.dehnung) { [weak self] in
                    if l.blick == n { self?.sieh(l) }
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.frist) { [weak self] in
            guard !l.aus, l.fertig < n, !l.haengt else { return }
            l.haengt = true
            self?.sag(l, ["fehler": "weg"])
        }
    }

    private func sag(_ l: Lauf, _ d: [String: Any]) { an(d.merging(["lauf": l.id]) { a, _ in a }) }

    // MARK: Der Text

    /// UTF-8, UTF-16 mit Marke, sonst Windows-1252. Solange noch geschrieben wird
    /// (`!fest`), darf am Ende ein Zeichen halb dastehen.
    static func text(_ d: Data, fest: Bool) -> String {
        if d.starts(with: [0xFF, 0xFE]) || d.starts(with: [0xFE, 0xFF]) {
            return String(data: d.prefix(d.count & ~1), encoding: .utf16) ?? ""
        }
        let d = d.starts(with: [0xEF, 0xBB, 0xBF]) ? d.dropFirst(3) : d[...]
        for n in 0...(fest ? 0 : min(3, d.count)) {
            if let t = String(data: d.dropLast(n), encoding: .utf8) { return t }
        }
        return String(data: d, encoding: .windowsCP1252) ?? String(data: d, encoding: .isoLatin1) ?? ""
    }
}

/// Eine Datei unter Beobachtung. `lies` läuft in der Reihe der Datei, alles andere auf dem Hauptthread.
private final class Lauf {
    let id = UUID().uuidString, url: URL, reihe: DispatchQueue
    var takt: Double, aus = false, blick = 0, fertig = 0, haengt = false

    private struct Stand: Equatable { let nummer: UInt64, groesse: Int64, sek: Int, nano: Int }
    private var stand: Stand?, daten: Data?, fest = false
    private(set) var fehler = ""

    /// Je Datei eine Reihe: Hängt ein Laufwerk, stauen sich dort keine Threads.
    private static var reihen: [String: DispatchQueue] = [:]

    init(_ u: URL, _ takt: Double) {
        url = u
        self.takt = takt
        reihe = Self.reihen[u.path] ?? DispatchQueue(label: "typstage.csv", qos: .utility)
        Self.reihen[u.path] = reihe
    }

    /// Was es Neues gibt, sonst nil. `fest`: Seit dem vorigen Blick hat sich nichts geändert.
    /// Nach jeder Änderung kommt der Text deshalb zweimal; so gilt auch eine letzte Zeile ohne
    /// Zeilenende. Beim ersten Blick auf eine Datei, die länger ruht, genügt einer.
    func lies() -> [String: Any]? {
        var s = stat()
        guard Dateileser.blick(url.path, &s) == 0 else { return schade([ENOENT, ENOTDIR].contains(errno) ? "weg" : "rechte") }
        guard s.st_mode & S_IFMT == S_IFREG else { return schade("rechte") }
        // Messprogramme ersetzen oft die Datei, statt anzuhängen: Dann ist nur die Nummer neu.
        let neu = Stand(nummer: UInt64(s.st_ino), groesse: s.st_size, sek: s.st_mtimespec.tv_sec, nano: s.st_mtimespec.tv_nsec)
        if neu == stand, fest { return nil }
        if s.st_size == 0 { return schade("leer") }
        if s.st_size > Dateileser.hoechstens { return schade("gross") }
        guard let f = try? FileHandle(forReadingFrom: url) else { return schade("rechte") }
        defer { try? f.close() }
        guard let d = try? f.read(upToCount: Dateileser.hoechstens + 1) else { return schade("leer") }
        if d.count > Dateileser.hoechstens { return schade("gross") }
        fest = d == daten || daten == nil && time(nil) - s.st_mtimespec.tv_sec > 10
        daten = d; stand = neu; fehler = ""
        return ["text": Dateileser.text(d, fest: fest), "fest": fest, "zeit": s.st_mtimespec.tv_sec]
    }

    private func schade(_ f: String) -> [String: Any]? {
        stand = nil
        if f == fehler { return nil }
        fehler = f
        return ["fehler": f]
    }
}
