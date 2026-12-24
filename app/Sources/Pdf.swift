// Die Stunde als PDF.
//
// Zuerst mit Typst aus der Quelle des Decks: Das Dokument der Klasse geht als Eingabe
// `typstage-annotations` mit, am Deck selbst ändert sich nichts. Fehlt Typst oder die
// Quelle oder scheitert das Setzen, druckt eine eigene, unsichtbare Ansicht dieselbe
// HTML-Datei. Die Bühne bleibt in beiden Fällen unberührt.
//
// Gefragt wird höchstens einmal je Deck, nach der Quelle, und nur, wer am Mac sitzt.

import AppKit
import PDFKit
import UniformTypeIdentifiers
import WebKit

struct PdfAuftrag {
    let deck: URL
    /// Anzeigename; leer ohne Klasse.
    let klasse: String
    let titel: String
    let dokument: String

    init(deck: URL, dokument: String) {
        let o = (try? JSONSerialization.jsonObject(with: Data(dokument.utf8))) as? [String: Any]
        let k = o?["klasse"] as? [String: Any]
        self.deck = deck
        self.dokument = dokument
        klasse = k?["name"] as? String ?? k?["id"] as? String ?? ""
        titel = o?["titel"] as? String ?? ""
    }
}

enum PdfErgebnis {
    /// `warnung` ist kurz und für alle, `lang` die Einzelheiten für den Mac.
    case fertig(URL, warnung: String?, lang: String?)
    case fehler(kurz: String, lang: String)
}

final class PdfBauer {
    /// Eine App aus dem Finder kennt den PATH des Terminals nicht.
    static var suchorte = ["/opt/homebrew/bin", "/usr/local/bin", "~/.cargo/bin", "~/.local/bin"]
    static var downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0]
    /// So lange darf Typst brauchen, in Sekunden.
    static var frist = 60.0
    /// Darüber passt das Dokument nicht mehr in ein Argument.
    static var argumentGrenze = 700_000
    /// Eine Übersetzung zur Zeit, über alle Decks.
    private static var laeuft = false
    private static weak var prozess: Process?
    /// Das Dokument, solange es als Datei neben der Quelle liegt.
    private static var beilage: URL?

    private let fm = FileManager.default
    private var druck: DruckAnsicht?

    // MARK: Suchen

    static func typst() -> URL? {
        suchorte.map { URL(fileURLWithPath: ($0 as NSString).expandingTildeInPath).appendingPathComponent("typst") }
            .first { FileManager.default.isExecutableFile(atPath: $0.path) }
    }

    private static func gemerkt(_ was: String, _ u: URL) -> String? {
        (UserDefaults.standard.dictionary(forKey: was) as? [String: String])?[u.path]
    }

    private static func merke(_ was: String, _ u: URL, _ wert: String) {
        var d = UserDefaults.standard.dictionary(forKey: was) as? [String: String] ?? [:]
        d[u.path] = wert
        UserDefaults.standard.set(d, forKey: was)
    }

    /// Die Typst-Datei zum Deck: gemerkt, daneben oder im Ordner darüber (`out/deck.html`).
    static func quelle(zu deck: URL) -> URL? {
        let name = deck.deletingPathExtension().lastPathComponent + ".typ"
        let ordner = deck.deletingLastPathComponent()
        let hier = [ordner, ordner.deletingLastPathComponent()].map { $0.appendingPathComponent(name) }
        let wahl = gemerkt("pdfQuelle", deck).map { [URL(fileURLWithPath: $0)] } ?? []
        return (wahl + hier).first {
            $0.pathExtension == "typ" && FileManager.default.isReadableFile(atPath: $0.path)
        }
    }

    /// Projektwurzeln in der Reihenfolge des Versuchens. Zuerst der Ordner der Quelle, wie
    /// `typst compile` ohne Angabe: eine höhere Wurzel ändert, worauf `/bild.png` zeigt.
    static func wurzeln(fuer quelle: URL) -> [URL] { orte(fuer: quelle).alle }

    /// Dieselben, und getrennt davon die mit `typst.toml` oder `.git`.
    private static func orte(fuer quelle: URL) -> (alle: [URL], projekt: URL?) {
        let fm = FileManager.default
        let erste = quelle.deletingLastPathComponent()
        let heim = fm.homeDirectoryForCurrentUser.path
        var hoeher: [URL] = [], u = erste
        while u.path != heim, u.path != "/" {
            u.deleteLastPathComponent()
            if u.path == "/" { break }
            hoeher.append(u)
        }
        let projekt = hoeher.first { o in
            ["typst.toml", ".git"].contains { fm.fileExists(atPath: o.appendingPathComponent($0).path) }
        }
        let treffer = gemerkt("pdfWurzel", quelle).map { URL(fileURLWithPath: $0, isDirectory: true) }
        var schon = Set<String>()
        return (([treffer, erste, projekt].compactMap { $0 } + hoeher.prefix(5)).filter {
            fm.fileExists(atPath: $0.path) && schon.insert($0.path).inserted
        }, projekt)
    }

    /// Schriftordner neben Quelle und Wurzel.
    private static func schriften(_ orte: [URL]) -> [String] {
        var schon = Set<String>()
        return orte.flatMap { o in
            ((try? FileManager.default.contentsOfDirectory(at: o, includingPropertiesForKeys: nil)) ?? [])
                .filter { ["fonts", "schriften"].contains($0.lastPathComponent.lowercased()) && $0.hasDirectoryPath }
        }.map(\.path).filter { schon.insert($0).inserted }
    }

    /// `7a – Ableitungen – 2026-12-22.pdf`; gibt es das schon, mit ` (2)`.
    static func name(_ a: PdfAuftrag, in ordner: URL) -> URL {
        frei([a.klasse, rein(a.titel).isEmpty ? a.deck.deletingPathExtension().lastPathComponent : a.titel], "pdf", in: ordner)
    }

    private static func rein(_ s: String) -> String {
        let boese = CharacterSet(charactersIn: "/:\\").union(.controlCharacters).union(.newlines)
        let t = s.components(separatedBy: boese).joined(separator: " ")
            .split(separator: " ").joined(separator: " ")
        return String(t.drop { $0 == "." }.prefix(60))
    }

    /// Die Teile und das Datum als Name, den es im Ordner noch nicht gibt.
    private static func frei(_ teile: [String], _ endung: String, in ordner: URL) -> URL {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
        let stamm = (teile.map(rein) + [f.string(from: Date())]).filter { !$0.isEmpty }.joined(separator: " – ")
        for n in 1... {
            let u = ordner.appendingPathComponent(stamm + (n > 1 ? " (\(n))" : "") + "." + endung)
            if !FileManager.default.fileExists(atPath: u.path) { return u }
        }
        fatalError()
    }

    /// Werte als CSV neben das Deck, sonst nach „Downloads“; zurück kommt der Dateiname.
    static func sichere(_ text: String, name teile: [String], neben deck: URL) -> String? {
        for ordner in [deck.deletingLastPathComponent(), downloads] {
            let u = frei(teile, "csv", in: ordner)
            if (try? Data(text.utf8).write(to: u, options: .atomic)) != nil { return u.lastPathComponent }
        }
        return nil
    }

    /// `Process` zerlegt Umlaute in seinen Argumenten: Aus „Würfe“ würde „Wu¨rfe“, und Typst
    /// fände weder die Sammlung noch die Folie dieses Namens. JSON kennt dafür `\u00fc`.
    static func nurAscii(_ json: String) -> String {
        json.utf16.reduce(into: "") { $0 += $1 < 128 ? String(UnicodeScalar(UInt8($1))) : String(format: "\\u%04x", $1) }
    }

    /// Was fürs Papier nicht gebraucht wird, bleibt weg. Nur an seinem Platz: ein Textfeld
    /// darf „von“ heißen. Wie eine Zahl geschrieben wurde (`roh`), bleibt.
    static func gekuerzt(_ dokument: String) -> String {
        guard var o = (try? JSONSerialization.jsonObject(with: Data(dokument.utf8))) as? [String: Any]
        else { return dokument }
        let geloescht = Set(o["geloescht"] as? [String] ?? [])
        if !geloescht.isEmpty, let alle = o["striche"] as? [[String: Any]] {
            o["striche"] = alle.filter { !geloescht.contains($0["i"] as? String ?? "") }
        }
        ["stand", "von", "ep", "geloescht"].forEach { o[$0] = nil }
        func ohne(_ x: Any?, _ weg: [String]) -> [String: Any]? {
            (x as? [String: Any])?.mapValues { e in
                guard var e = e as? [String: Any] else { return e }
                weg.forEach { e[$0] = nil }
                if let t = ohne(e["eintraege"], ["von", "ger", "ab", "zl"]) { e["eintraege"] = t }
                return e
            }
        }
        for art in ["texte", "luecken", "tafeln", "sammlungen"] { o[art] = ohne(o[art], ["von"]) ?? o[art] }
        guard let d = try? JSONSerialization.data(withJSONObject: o, options: [.withoutEscapingSlashes, .sortedKeys])
        else { return dokument }
        return String(decoding: d, as: UTF8.self)
    }

    // MARK: Ablauf

    /// `fenster`: Dort darf nach der Quelle gefragt werden; nil, wenn der Wunsch vom iPad kommt.
    func baue(_ a: PdfAuftrag, fenster: NSWindow? = nil, _ fertig: @escaping (PdfErgebnis) -> Void) {
        guard !Self.laeuft else {
            return fertig(.fehler(kurz: "Ein PDF wird gerade gesetzt", lang: "Ein PDF wird gerade gesetzt."))
        }
        Self.laeuft = true
        let ordner = a.deck.deletingLastPathComponent()
        // Auf demselben Datenträger wie das Ziel: Das Verschieben ist dann ein Umbenennen.
        guard let zwischen = (try? fm.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: ordner, create: true))
                ?? (try? fm.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: fm.temporaryDirectory, create: true))
        else {
            Self.laeuft = false
            return fertig(.fehler(kurz: "Kein Platz für das PDF", lang: "Es ließ sich kein Zwischenordner anlegen."))
        }
        let roh = zwischen.appendingPathComponent("x.pdf")
        let ende = { [self] (e: PdfErgebnis) in
            // Läuft der Druck nach der Frist noch, braucht er den Ordner: Fehlt sein Ziel,
            // sichert AppKit nicht, sondern schickt den Auftrag an den Standarddrucker.
            let weg = { _ = try? FileManager.default.removeItem(at: zwischen) }
            if let druck, druck.druckt { druck.danach = weg } else { weg() }
            druck = nil
            Self.laeuft = false
            fertig(e)
        }
        let drucken = { [self] (kurz: String, lang: String?) in
            let d = DruckAnsicht(a, nach: roh)
            druck = d
            d.los { [self] fehler in
                if let fehler {
                    ende(.fehler(kurz: "Kein PDF: " + kurz, lang: [lang, fehler].compactMap { $0 }.joined(separator: "\n\n")))
                } else { ende(ablegen(roh, a, [kurz], lang)) }
            }
        }
        frageQuelle(a.deck, fenster) { [self] quelle in
            guard let quelle else { return drucken("Typst-Datei nicht gefunden, deshalb aus dem Browserbild", nil) }
            guard let typst = Self.typst() else { return drucken("Typst nicht gefunden, deshalb aus dem Browserbild", nil) }
            setze(a, typst, quelle, roh) { [self] r in
                switch r {
                case .success(let warnungen): ende(ablegen(roh, a, warnungen, nil))
                case .failure(let f): drucken(f.kurz, f.lang)
                }
            }
        }
    }

    private func frageQuelle(_ deck: URL, _ fenster: NSWindow?, _ dann: @escaping (URL?) -> Void) {
        if let q = Self.quelle(zu: deck) { return dann(q) }
        guard let fenster, Self.gemerkt("pdfQuelle", deck) != "" else { return dann(nil) }
        let a = NSAlert()
        a.messageText = "Zu welcher Typst-Datei gehört diese Präsentation?"
        a.informativeText = "Mit ihr wird das PDF gesetzt. Ohne sie entsteht es aus dem Browserbild. "
            + "Die Antwort gilt künftig für dieses Deck."
        a.addButton(withTitle: "Typst-Datei wählen …"); a.addButton(withTitle: "Ohne Typst weiter")
        a.beginSheetModal(for: fenster) { r in
            guard r == .alertFirstButtonReturn else {
                Self.merke("pdfQuelle", deck, "")
                return dann(nil)
            }
            let p = NSOpenPanel()
            p.allowedContentTypes = [UTType(filenameExtension: "typ") ?? .plainText]
            p.directoryURL = deck.deletingLastPathComponent()
            p.beginSheetModal(for: fenster) { r in
                guard r == .OK, let u = p.url else { return dann(nil) }
                Self.merke("pdfQuelle", deck, u.path)
                dann(u)
            }
        }
    }

    /// Legt das fertige PDF neben das Deck, sonst nach „Downloads“. Unter seinem Namen steht
    /// es dort erst, wenn es ganz da ist.
    private func ablegen(_ roh: URL, _ a: PdfAuftrag, _ warnungen: [String], _ lang: String?) -> PdfErgebnis {
        var warnungen = warnungen, letzter = ""
        for (n, ordner) in [a.deck.deletingLastPathComponent(), Self.downloads].enumerated() {
            let halb = ordner.appendingPathComponent(".typstage-\(UUID().uuidString).pdf")
            do {
                try fm.moveItem(at: roh, to: halb)
                let ziel = Self.name(a, in: ordner)
                do { try fm.moveItem(at: halb, to: ziel) } catch {
                    try? fm.moveItem(at: halb, to: roh)
                    throw error
                }
                if n > 0 { warnungen.append("Liegt in „Downloads“: \(ziel.lastPathComponent)") }
                return .fertig(ziel, warnung: warnungen.isEmpty ? nil : warnungen.joined(separator: " · "), lang: lang)
            } catch { letzter = error.localizedDescription }
        }
        return .fehler(kurz: "Das PDF ließ sich nicht ablegen", lang: letzter)
    }

    // MARK: Typst

    struct Satzfehler: Error { let kurz, lang: String }

    private func setze(_ a: PdfAuftrag, _ typst: URL, _ quelle: URL, _ ziel: URL,
                       _ dann: @escaping (Result<[String], Satzfehler>) -> Void) {
        let ordner = quelle.deletingLastPathComponent()
        var eingabe = Self.nurAscii(Self.gekuerzt(a.dokument)), beilage: URL?
        Self.raeume(ordner)
        if eingabe.utf8.count > Self.argumentGrenze {
            // Als Datei muss das Dokument unter der Projektwurzel liegen; das Deck liest es
            // mit `annotations: p => json(p)`. Hat es das nicht, sagt es Typst.
            let u = ordner.appendingPathComponent(".typstage-\(UUID().uuidString).json")
            guard (try? Data(eingabe.utf8).write(to: u)) != nil else {
                return dann(.failure(Satzfehler(kurz: "Zu viel für Typst, deshalb aus dem Browserbild",
                                                lang: "Neben der Typst-Datei ließ sich nichts ablegen.")))
            }
            beilage = u
            Self.beilage = u
            eingabe = u.lastPathComponent
        }
        let (wurzeln, projekt) = Self.orte(fuer: quelle), schluss = Date() + Self.frist
        // `statt`: die Meldung vom ersten Versuch, wenn dieser nur eine Vermutung ist.
        func versuch(_ n: Int, statt: String? = nil) {
            let w = wurzeln[n]
            var args = ["compile", "--root", w.path, "--input", "typstage-annotations=" + eingabe,
                        "--diagnostic-format", "short"]
            for s in Self.schriften([ordner, w]) { args += ["--font-path", s] }
            starte(typst, args + [quelle.path, ziel.path], in: ordner, bis: schluss) { [self] status, meldung in
                if status != 0, statt == nil, meldung.contains("project root"), n + 1 < wurzeln.count { return versuch(n + 1) }
                // `/bild.png` in einem Projekt mit höherer Wurzel: Typst sagt dazu nur, dass
                // die Datei fehlt. Geht es auch dort nicht, gilt die erste Meldung.
                if status != 0, statt == nil, meldung.contains("file not found (searched at"),
                   let m = wurzeln.firstIndex(where: { $0.path == projekt?.path }), m != n {
                    return versuch(m, statt: meldung)
                }
                let meldung = status == 0 ? meldung : statt ?? meldung
                if let beilage { try? fm.removeItem(at: beilage) }
                Self.beilage = nil
                if status == 0, fm.fileExists(atPath: ziel.path) {
                    Self.merke("pdfWurzel", quelle, w.path)
                    dann(.success(Self.warnungen(meldung)))
                } else {
                    dann(.failure(Satzfehler(kurz: Self.kurz(status, meldung, beilage != nil), lang: Self.ohneHeim(meldung))))
                }
            }
        }
        versuch(0)
    }

    /// Beim Beenden der App: Typst liefe sonst allein weiter, und das Dokument der Klasse
    /// bliebe unsichtbar neben der Quelle liegen.
    static func halt() {
        if let p = prozess, p.isRunning { p.terminate() }
        if let b = beilage { try? FileManager.default.removeItem(at: b) }
        beilage = nil
    }

    /// Was nach einem Absturz liegen blieb. Eine Stunde alt: Im geteilten Ordner setzt
    /// vielleicht gerade ein anderer Mac.
    private static func raeume(_ ordner: URL) {
        let fm = FileManager.default
        for n in (try? fm.contentsOfDirectory(atPath: ordner.path)) ?? []
        where n.wholeMatch(of: #/\.typstage-[0-9A-F-]{36}\.(json|pdf)/#) != nil {
            let u = ordner.appendingPathComponent(n)
            let vom = (try? fm.attributesOfItem(atPath: u.path))?[.modificationDate] as? Date
            if let vom, vom < Date() - 3600 { try? fm.removeItem(at: u) }
        }
    }

    /// Startet Typst ohne Shell. `status` ist nil, wenn die Zeit um war.
    private func starte(_ typst: URL, _ args: [String], in ordner: URL, bis schluss: Date,
                        _ dann: @escaping (Int32?, String) -> Void) {
        let p = Process(), r = Pipe()
        p.executableURL = typst
        p.arguments = args
        p.currentDirectoryURL = ordner
        var umgebung = ProcessInfo.processInfo.environment
        let orte = Self.suchorte.map { ($0 as NSString).expandingTildeInPath }
        umgebung["PATH"] = ([umgebung["PATH"] ?? "/usr/bin:/bin"] + orte).joined(separator: ":")
        p.environment = umgebung
        p.standardInput = FileHandle.nullDevice
        p.standardOutput = FileHandle.nullDevice
        p.standardError = r
        do { try p.run() } catch { return dann(1, "error: " + error.localizedDescription) }
        Self.prozess = p
        var zuLang = false
        let uhr = DispatchWorkItem {
            guard p.isRunning else { return }
            zuLang = true
            p.terminate()
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                if p.isRunning { kill(p.processIdentifier, SIGKILL) }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0, schluss.timeIntervalSinceNow), execute: uhr)
        DispatchQueue.global(qos: .userInitiated).async {
            // Laufend lesen: Bei vollem Puffer bliebe Typst stehen.
            let d = r.fileHandleForReading.readDataToEndOfFile()
            p.waitUntilExit()
            DispatchQueue.main.async {
                uhr.cancel()
                dann(zuLang ? nil : p.terminationStatus, String(decoding: d, as: UTF8.self))
            }
        }
    }

    private static func warnungen(_ meldung: String) -> [String] {
        var schon = Set<String>()
        return meldung.components(separatedBy: "\n").compactMap { z in
            z.range(of: "unknown font family: ").map { String(z[$0.upperBound...]) }
        }.filter { schon.insert($0).inserted }.map { "Schrift „\($0)“ nicht gefunden" }
    }

    /// Was die Lehrkraft liest, wenn Typst nicht wollte.
    static func kurz(_ status: Int32?, _ meldung: String, _ alsDatei: Bool) -> String {
        guard status != nil else { return "Typst braucht zu lange, deshalb aus dem Browserbild" }
        if meldung.contains("only supported in the bundle target") {
            return "Deck nutzt bundle(), deshalb aus dem Browserbild"
        }
        if meldung.contains("unexpected argument: annotations") { return "Deck braucht typstage 0.6.0" }
        let zeile = meldung.components(separatedBy: "\n").first { $0.contains("error: ") } ?? ""
        if alsDatei, zeile.contains("annotations: p => json(p)") { return "Zu viel für Typst, deshalb aus dem Browserbild" }
        if let m = zeile.firstMatch(of: #/^(.+?):([0-9]+):[0-9]+: error: (.*)$/#) {
            return "\((String(m.1) as NSString).lastPathComponent), Zeile \(m.2): \(ohnePfade(String(m.3)).prefix(160))"
        }
        return "Typst: " + (zeile.isEmpty ? "unbekannter Fehler" : ohnePfade(zeile.replacingOccurrences(of: "error: ", with: "")).prefix(160))
    }

    /// Die kurze Meldung geht auch ans Deck und an jedes iPad. Von einem Pfad bleibt darum
    /// nur der Name der Datei; eine Adresse im Netz und `@preview/…` bleiben ganz.
    static func ohnePfade(_ s: String) -> String {
        s.replacingOccurrences(of: #"(?<![\w.:/@~])(~|/(?! ))([^/\n]*/)*"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: "(searched at ", with: "(")
    }

    private static func ohneHeim(_ s: String) -> String {
        String(s.prefix(8000)).replacingOccurrences(of: FileManager.default.homeDirectoryForCurrentUser.path, with: "~")
    }
}

// MARK: - Druckweg

/// Druckt das Deck in einer eigenen Ansicht: ohne Brücke, ohne Weiche und mit flüchtigem
/// Speicher, sie kann also weder mitreden noch etwas verändern. Zu sehen ist sie nie.
final class DruckAnsicht: NSObject, WKNavigationDelegate {
    private let auftrag: PdfAuftrag
    private let ziel: URL
    private var ansicht: WKWebView?
    private var fenster: NSWindow?
    private var dann: ((String?) -> Void)?
    private var seiten = 0
    /// So lange darf das Laden dauern und danach noch einmal das Drucken, in Sekunden.
    static var frist = 60.0, druckfrist = 60.0
    /// AppKit hält den Empfänger seiner Rückmeldung nicht fest. Wer druckt, bleibt darum
    /// hier, bis der Druck zu Ende ist, auch wenn die Zeit längst um war.
    private(set) static var imDruck: [ObjectIdentifier: DruckAnsicht] = [:]
    var druckt: Bool { Self.imDruck[ObjectIdentifier(self)] != nil }
    /// Was erst nach dem Ende des Drucks geschehen darf: den Zwischenordner löschen.
    var danach: (() -> Void)?
    /// Womit der letzte Druck geendet hat. Alles außer `.save` hieße: Es kam Papier.
    private(set) static var letzteArt: NSPrintInfo.JobDisposition?

    init(_ a: PdfAuftrag, nach ziel: URL) { auftrag = a; self.ziel = ziel }

    /// Antwortet mit nil oder dem Grund, warum es kein PDF gibt.
    func los(_ dann: @escaping (String?) -> Void) {
        self.dann = dann
        let c = WKWebViewConfiguration()
        c.websiteDataStore = .nonPersistent()
        c.mediaTypesRequiringUserActionForPlayback = .all
        c.preferences.javaScriptCanOpenWindowsAutomatically = false
        c.preferences.inactiveSchedulingPolicy = .none
        c.preferences.shouldPrintBackgrounds = true
        // Wie in der Bühne: Modelle und Daten neben dem Deck.
        c.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")
        c.setValue(true, forKey: "allowUniversalAccessFromFileURLs")
        let v = WKWebView(frame: NSRect(x: 0, y: 0, width: 1280, height: 720), configuration: c)
        let w = NSWindow(contentRect: v.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false
        w.contentView = v
        v.navigationDelegate = self
        ansicht = v; fenster = w
        guard let u = URL(string: auftrag.deck.absoluteString + "#druck") else { return ende("Die Datei ließ sich nicht laden.") }
        v.loadFileURL(u, allowingReadAccessTo: auftrag.deck.deletingLastPathComponent())
        warte(Self.frist) { [weak self] in self?.seiten == 0 }
    }

    private func warte(_ s: Double, _ noch: @escaping () -> Bool) {
        DispatchQueue.main.asyncAfter(deadline: .now() + s) { [weak self] in
            if noch() { self?.ende("Der Druck aus dem Browserbild hat zu lange gedauert.") }
        }
    }

    private func ende(_ fehler: String?) {
        guard let d = dann else { return }
        dann = nil
        ansicht?.navigationDelegate = nil
        ansicht?.stopLoading()
        if Self.imDruck[ObjectIdentifier(self)] == nil { abraeumen() }
        d(fehler)
    }

    private func abraeumen() {
        // Nicht mitten aus der Rückmeldung von WebKit heraus.
        let w = fenster
        DispatchQueue.main.async { w?.contentView = nil; w?.close() }
        ansicht = nil; fenster = nil
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { ende(error.localizedDescription) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        ende(error.localizedDescription)
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { ende("Die Druckansicht ist abgestürzt.") }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        let haupt = navigationAction.targetFrame?.isMainFrame ?? true
        decisionHandler(!haupt || navigationAction.request.url?.path == auftrag.deck.path ? .allow : .cancel)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        // `nimm("druck", {doc})` stellt das Deck auf Papier um und nennt Seitenzahl und Maß.
        webView.callAsyncJavaScript("""
            const t = window.typstage;
            if (!t || !t.slides) throw new Error("kein typstage-Deck");
            if (document.fonts) await document.fonts.ready;
            let r = null;
            if (t.app && t.app.nimm) r = await t.app.nimm("druck", { doc: doc });
            else if (t.pruef && t.pruef.druck) r = t.pruef.druck(true);
            await new Promise(function (f) { setTimeout(f, 100); });
            return { seiten: r && r.seiten || t.slides.length, format: r && r.format || null };
            """, arguments: ["doc": auftrag.dokument], in: nil, in: .page) { [weak self] r in
            guard let self, self.dann != nil else { return }
            switch r {
            case .failure(let e):
                self.ende(((e as NSError).userInfo["WKJavaScriptExceptionMessage"] as? String) ?? e.localizedDescription)
            case .success(let x):
                let o = x as? [String: Any]
                self.seiten = max(1, (o?["seiten"] as? NSNumber)?.intValue ?? 0)
                self.drucke(o?["format"] as? [NSNumber])
            }
        }
    }

    private func drucke(_ format: [NSNumber]?) {
        guard let v = ansicht, let w = fenster else { return }
        guard FileManager.default.fileExists(atPath: ziel.deletingLastPathComponent().path) else {
            return ende("Der Zwischenordner für das PDF ist verschwunden.")
        }
        let eigen = ((try? JSONSerialization.jsonObject(with: Data(auftrag.dokument.utf8))) as? [String: Any])?["format"] as? [NSNumber]
        let m = [format, eigen].compactMap { $0 }.first { $0.count == 2 && $0.allSatisfy { (50...10_000).contains($0.doubleValue) } }
            ?? [841.89, 473.56]
        let blatt = NSSize(width: m[0].doubleValue, height: m[1].doubleValue)
        let pi = NSPrintInfo()
        pi.paperSize = blatt
        pi.topMargin = 0; pi.bottomMargin = 0; pi.leftMargin = 0; pi.rightMargin = 0
        pi.jobDisposition = .save
        pi.dictionary()[NSPrintInfo.AttributeKey.jobSavingURL] = ziel
        let op = v.printOperation(with: pi)
        op.showsPrintPanel = false
        op.showsProgressPanel = false
        op.view?.frame = NSRect(origin: .zero, size: blatt)
        Self.imDruck[ObjectIdentifier(self)] = self
        warte(Self.druckfrist) { true }
        op.runModal(for: w, delegate: self, didRun: #selector(gedruckt(_:ok:ctx:)), contextInfo: nil)
    }

    @objc private func gedruckt(_ op: NSPrintOperation, ok: Bool, ctx: UnsafeMutableRawPointer?) {
        // AppKit druckt in einem eigenen Thread und meldet sich auch von dort.
        DispatchQueue.main.async { [self] in
            Self.imDruck[ObjectIdentifier(self)] = nil
            Self.letzteArt = op.printInfo.jobDisposition
            danach?(); danach = nil
            guard dann != nil else { return abraeumen() }
            let n = PDFDocument(url: ziel)?.pageCount ?? 0
            ende(!ok || n == 0 ? "Der Druck aus dem Browserbild ist gescheitert."
                 : n != seiten ? "Der Druck ergab \(n) statt \(seiten) Seiten." : nil)
        }
    }
}
