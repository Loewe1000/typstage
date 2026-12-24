// Werte von Schülergeräten: ein eigener kleiner Server, getrennt von der Fernbedienung.
//
// Er kennt weder Deck noch Dateien noch den Schlüssel des Pults. Im Speicher steht nur, was
// die laufende Sammlung braucht; Werte reicht er an die Bühne weiter und behält sie nicht.
// „Angekommen“ sagt er erst, wenn die Bühne den Wert quittiert hat. Kein Protokoll.

import AppKit
import CoreImage
import Network
import SystemConfiguration

/// Was der Server höchstens zulässt. Zeiten in Sekunden.
struct Grenzen {
    var kopf = 4096, koerper = 1024
    var verbindungen = 60, jeAdresse = 8
    /// Bis dahin muss eine Anfrage vollständig und eine Antwort abgeholt sein.
    var frist = 5.0
    /// 40 je Adresse: Eine ganze Klasse kann hinter einer einzigen stehen.
    var geraete = 80, geraeteJeAdresse = 40, neueGeraete = 10, neueIn = 10.0
    var gruppenJeGeraet = 2, eintraegeJeGeraet = 40, eintraege = 500
    /// So oft darf eine Adresse in dieser Zeit einem anderen Gerät die Nummer nehmen („Ja, hier weitermachen“).
    var jaJeAdresse = 3, jaIn = 60.0
    /// Zwischen zwei neuen Abgaben eines Geräts.
    var abstand = 1.0
    /// So lange wartet eine Abgabe auf die Bühne, dann heißt die Antwort 202.
    var warten = 3.0
    /// Ein Gerät ohne Gruppe und ohne Wert wird danach vergessen.
    var vergessen = 60.0
    var dauer = 7200.0
    /// So lange sagt der Server nach dem Ende noch „geschlossen“, statt nicht zu antworten.
    var nachlauf = 20.0
    /// Ruhe nach einem Netzwechsel; Abstand zweier Meldungen; neuer Versuch ohne Port.
    var ruhe = 1.0, takt = 1.0, nochmal = 5.0
}

/// Gibt eine Antwort höchstens einmal weiter, auf dem Hauptthread. Eine zweite an die
/// Brücke wäre ein Absturz.
private final class Einmal {
    private var f: (([String: Any]) -> Void)?
    init(_ f: @escaping ([String: Any]) -> Void) { self.f = f }
    func gib(_ o: [String: Any]) {
        guard let g = f else { return }
        f = nil
        DispatchQueue.main.async { g(o) }
    }
}

/// Eine ganze Zahl aus JSON; `true` und `3.5` sind keine.
private func ganzzahl(_ x: Any?) -> Int? {
    guard let z = x as? NSNumber, CFGetTypeID(z) != CFBooleanGetTypeID() else { return nil }
    return z as? Int
}
private func zahl(_ x: Any?) -> Double? {
    guard let z = x as? NSNumber, CFGetTypeID(z) != CFBooleanGetTypeID(), z.doubleValue.isFinite else { return nil }
    return z.doubleValue
}

/// Was die Schülergeräte vom Deck erfahren. Übernommen wird nur, was hier genannt ist.
struct Sammelplan {
    struct Feld {
        let n: String, l: String, e: String, min: Double?, max: Double?, ganz: Bool, achse: [Double]?

        // `[0-9]`, nicht `\d`: das nähme auch arabische Ziffern an, der Browser nicht.
        private static let muster = try! NSRegularExpression(pattern: "\\A[+\\-\u{2212}]?[0-9]{1,9}([.,][0-9]{1,6})?\\z")

        /// `nil` heißt gut, sonst der Grund.
        func pruefe(_ s: String) -> String? {
            guard s.utf16.count <= 18,
                  Self.muster.firstMatch(in: s, range: NSRange(location: 0, length: s.utf16.count)) != nil else { return "zahl" }
            let t = s.replacingOccurrences(of: "\u{2212}", with: "-").replacingOccurrences(of: ",", with: ".")
            guard let w = Double(t) else { return "zahl" }
            if ganz, t.contains(".") { return "ganz" }
            if let min, w < min { return "klein" }
            if let max, w > max { return "gross" }
            return nil
        }
        var schau: [String: Any] {
            ["n": n, "l": l, "e": e, "min": min ?? NSNull(), "max": max ?? NSNull(), "ganz": ganz, "achse": achse ?? NSNull()]
        }
    }
    static let felderHoechstens = 12, gruppenHoechstens = 30, zeichenHoechstens = 60

    let titel: String, sprache: String, komma: String, felder: [Feld], mehrfach: Bool, gesamt: Double?
    /// Namen; die Nummer einer Gruppe ist ihr Platz ab 1.
    private(set) var gruppen: [String]?

    /// `nil`, wenn etwas fehlt oder zu groß ist.
    init?(_ x: Any?) {
        func text(_ x: Any?) -> String? {
            guard let s = x as? String, s.count <= Self.zeichenHoechstens, s.utf16.count <= 4 * Self.zeichenHoechstens else { return nil }
            return s
        }
        func leer(_ x: Any?) -> Bool { x == nil || x is NSNull }
        guard let o = x as? [String: Any], let titel = text(o["titel"]),
              let liste = o["felder"] as? [[String: Any]], (1...Self.felderHoechstens).contains(liste.count) else { return nil }
        var felder: [Feld] = []
        for f in liste {
            guard let n = text(f["n"]), !n.isEmpty, !felder.contains(where: { $0.n == n }), let l = text(f["l"]),
                  leer(f["e"]) || text(f["e"]) != nil, leer(f["min"]) || zahl(f["min"]) != nil, leer(f["max"]) || zahl(f["max"]) != nil
            else { return nil }
            var achse: [Double]?
            if !leer(f["achse"]) {
                guard let a = f["achse"] as? [Any], a.count == 2, let von = zahl(a[0]), let bis = zahl(a[1]) else { return nil }
                achse = [von, bis]
            }
            felder.append(Feld(n: n, l: l, e: text(f["e"]) ?? "", min: zahl(f["min"]), max: zahl(f["max"]),
                               ganz: f["ganz"] as? Bool ?? false, achse: achse))
        }
        self.titel = titel
        self.felder = felder
        sprache = (o["sprache"] as? String).flatMap { ["de", "en", "fr"].contains($0) ? $0 : nil } ?? "de"
        komma = o["komma"] as? String == "." ? "." : ","
        mehrfach = o["mehrfach"] as? Bool ?? false
        guard leer(o["gesamt"]) || zahl(o["gesamt"]) != nil else { return nil }
        gesamt = zahl(o["gesamt"])
        if !leer(o["gruppen"]) {
            guard let g = o["gruppen"] as? [Any], let namen = Self.namen(g) else { return nil }
            gruppen = namen
        } else if !mehrfach { return nil }
    }
    private static func namen(_ g: [Any]) -> [String]? {
        let n = g.compactMap { $0 as? String }
        guard n.count == g.count, (1...gruppenHoechstens).contains(n.count), n.allSatisfy({ $0.count <= zeichenHoechstens }) else { return nil }
        return n
    }

    /// „Gruppen heute“: eine Zahl oder die Namen selbst.
    mutating func heute(_ x: Any?) {
        guard let alt = gruppen else { return }
        if let g = x as? [Any] { gruppen = Self.namen(g) ?? alt; return }
        guard let n = ganzzahl(x), (1...Self.gruppenHoechstens).contains(n) else { return }
        if n <= alt.count { gruppen = Array(alt.prefix(n)) }
        else if alt == (1...alt.count).map(String.init) { gruppen = (1...n).map(String.init) }
    }

    var schau: [String: Any] {
        ["titel": titel, "sprache": sprache, "komma": komma, "felder": felder.map(\.schau),
         "gruppen": gruppen ?? NSNull(), "mehrfach": mehrfach, "gesamt": gesamt ?? NSNull()]
    }
}

/// Ein Server für die ganze App, höchstens eine offene Sammlung. Alles, was sich ändert, gehört
/// der Warteschlange `q`; hinein führen nur `sammeln` und `beende`.
final class Schuelerserver {
    typealias Melder = (_ art: String, _ daten: [String: Any]) -> Void

    private struct Geraet { var gesehen: Date, seit: Date, adresse: String, letzte = Date.distantPast }
    /// `n` ist die zuletzt gesehene Fassung, `da` die zuletzt von der Bühne bestätigte (0: keine).
    private struct Abgabe { var n: Int, da: Int, ger: String, g: Int?, gereicht = Date.distantPast
        /// Streuwert der Rohwerte von `n`; `nil`, wenn nur die Fassung bekannt ist (nach einem Neustart).
        var probe: Int?
    }
    private struct Lauf {
        var lauf: String, code: String
        let deck: String, k: String, id: String, seit: String, beginn: Date
        var plan: Sammelplan
        var voll: Set<Int>
        var weitergeben = false
        /// Von der Lehrkraft gelöst: „<Gerät>/<Gruppe>“.
        var geloest: Set<String> = []
        /// Geräte von vor „Neuer Code“; nur damit `bekannt` sie nach einem Absturz nicht wiederbringt.
        var alte: Set<String> = []
        var an: Melder
    }
    /// `fertig`: Die Anfrage ist vollständig. Nur unfertige dürfen einer neuen Verbindung weichen.
    private struct Verbindung { let c: NWConnection, adresse: String, nr: Int; var fertig = false }
    private struct Wartender { let c: NWConnection, ende: DispatchWorkItem, daten: [String: Any] }

    static let merker = "sammlungOffen"
    /// Beginn der zuletzt beendeten Sammlungen: Die Bühne erfährt das Ende nicht, wenn sie gerade lädt.
    static let beendet = "sammlungBeendet"

    // Vor dem ersten `oeffne` zu setzen, sonst nie; Prüfungen stellen hier Uhr, Netz und Port.
    var grenzen = Grenzen()
    var uhr: () -> Date = { Date() }
    var adressen: () -> [String] = { RemoteServer.lanAdressen() }
    var ports: [UInt16] = Array(8139...8149)
    var nurHier = false
    /// Von welcher Adresse eine Verbindung kommt.
    var herkunft: (NWEndpoint) -> String = { if case .hostPort(let h, _) = $0 { return "\(h)" }; return "?" }
    var ablage = UserDefaults.standard

    let q = DispatchQueue(label: "typstage.schueler", qos: .userInitiated)
    private let seite: Data
    private var s: Lauf?
    private var offeneAntwort: Einmal?

    private(set) var l: NWListener?
    private var port: UInt16 = 0
    private var schluss: DispatchWorkItem?
    private var monitor: NWPathMonitor?
    private var netzruhe: DispatchWorkItem?
    private var takt: DispatchSourceTimer?

    private var netz: [String] = [], wahl = "", warnung = ""
    /// Seit dem letzten Wechsel von Adresse oder Port: Wer sich danach nicht meldet, verliert seine Gruppe.
    private var wechsel = Date.distantPast
    private var qrFertig: (String, [String: Any])?
    private var letzteLage: NSDictionary?

    private var offen: [ObjectIdentifier: Verbindung] = [:], verbindungsnr = 0
    private var geraete: [String: Geraet] = [:], besitzer: [Int: String] = [:]
    private var abgaben: [String: Abgabe] = [:], geleert: [String: Int] = [:]
    private var wartend: [String: [Wartender]] = [:], genommen: [String: [Date]] = [:]

    init(seite: String = schuelerSeite) { self.seite = Data(seite.utf8) }

    // MARK: Bühne → Server

    /// Ein Auftrag der Bühne (`tu: "sammeln"`). `antwort` kommt genau einmal, auf dem Hauptthread;
    /// `an` reicht Abgaben und Lage an die Bühne, die geöffnet hat, ebenfalls dort.
    func sammeln(_ o: [String: Any], deck: String, an: @escaping Melder, antwort: @escaping ([String: Any]) -> Void) {
        let e = Einmal(antwort)
        q.async { [self] in
            guard let was = o["was"] as? String else { return e.gib(["fehler": "form"]) }
            if was == "oeffne" { return oeffne(o, deck, an, e) }
            guard let r = s, r.deck == deck, o["lauf"] as? String == r.lauf else { return e.gib(["ok": false]) }
            switch was {
            case "beende": ende(nil)
            case "quittung":
                guard let id = o["id"] as? String, let n = ganzzahl(o["n"]) else { return e.gib(["ok": false]) }
                quittung(id, n, o["grund"] as? String)
            case "loese":
                guard let g = ganzzahl(o["g"]) else { return e.gib(["ok": false]) }
                loese(g)
            case "adresse":
                guard let i = ganzzahl(o["i"]), netz.indices.contains(i) else { return e.gib(["ok": false]) }
                wahl = netz[i]
                if warnung == "umzug" { warnung = "" }
                melde()
                return e.gib(["ok": true, "qr": qr() ?? NSNull(), "i": i])
            case "neuercode": neuerCode(e); return
            case "plan":
                s!.plan.heute(o["heute"])
                if let w = o["weitergeben"] as? NSNumber { s!.weitergeben = w.boolValue }
                if let v = o["voll"] as? [Any] { s!.voll = Set(v.compactMap(ganzzahl)) }
                if let b = o["bekannt"] as? [Any] { gleicheAb(b, o["geleert"]) }
                melde()
            default: return e.gib(["fehler": "form"])
            }
            e.gib(["ok": true])
        }
    }

    /// Fenster zu, App zu: wirkt, bevor der Aufruf zurückkommt. Ohne `deck` in jedem Fall.
    /// Zurück kommt die letzte `lage` für die Bühne, `nil`, wenn nichts offen war.
    @discardableResult func beende(deck: String? = nil) -> [String: Any]? {
        q.sync {
            guard let r = s, deck == nil || deck == r.deck else { return nil }
            ende(nil)
            return Self.schluss(r.lauf, "app")
        }
    }
    private static func schluss(_ lauf: String, _ grund: String) -> [String: Any] {
        ["lauf": lauf, "adressen": [String](), "da": 0, "belegt": [Int](), "warnung": "", "zu": grund]
    }

    private func oeffne(_ o: [String: Any], _ deck: String, _ an: @escaping Melder, _ e: Einmal) {
        guard let plan = Sammelplan(o["plan"]), let id = o["id"] as? String, let k = o["k"] as? String, let seit = o["seit"] as? String
        else { return e.gib(["fehler": "plan"]) }
        let voll = Set((o["voll"] as? [Any] ?? []).compactMap(ganzzahl)), bekannt = o["bekannt"] as? [Any] ?? []
        // Die Bühne ist neu geladen: Es geht weiter, als wäre nichts gewesen.
        if let r = s, r.deck == deck, r.k == k, r.id == id, r.seit == seit {
            s!.plan = plan; s!.voll = voll; s!.an = an
            gleicheAb(bekannt, o["geleert"])
            if offeneAntwort != nil { offeneAntwort?.gib(["fehler": "port"]); offeneAntwort = e; return }   // der Port kommt noch
            e.gib(stand())
            letzteLage = nil
            melde()
            // Was beim Neuladen verloren ging, noch einmal: So warten die Geräte nicht bis zum 202.
            // Je Eintrag nur die neueste Fassung: Eine ältere hinterher überschriebe sie.
            var neueste: [String: [String: Any]] = [:]
            for d in wartend.values.compactMap(\.first?.daten) {
                guard let id = d["id"] as? String, let n = d["n"] as? Int else { continue }
                if let m = neueste[id]?["n"] as? Int, m > n { continue }
                neueste[id] = d
            }
            let nochmal = Array(neueste.values)
            DispatchQueue.main.async { nochmal.forEach { an("abgabe", $0) } }
            return
        }
        if s != nil { ende("ersetzt") }
        // Hier ist sie mit Absicht beendet worden, nur stand das noch nicht in der Datei.
        let zu = ablage.stringArray(forKey: Self.beendet) ?? []
        if o["wieder"] as? Bool == true, zu.contains(seit) { return e.gib(["fehler": "zu"]) }
        if zu.contains(seit) { ablage.set(zu.filter { $0 != seit }, forKey: Self.beendet) }
        let jetzt = uhr()
        let beginn = min(jetzt, Self.zeit(seit) ?? jetzt)
        guard jetzt.timeIntervalSince(beginn) < grenzen.dauer else { return e.gib(["fehler": "zeit"]) }
        netz = adressen()
        guard let erste = netz.first else { return e.gib(["fehler": "netz"]) }
        wahl = erste; warnung = ""; wechsel = .distantPast; letzteLage = nil
        geraete = [:]; besitzer = [:]; abgaben = [:]; geleert = [:]; genommen = [:]

        var r = Lauf(lauf: Self.zufall(12), code: Self.zufall(6), deck: deck, k: k, id: id, seit: seit, beginn: beginn,
                     plan: plan, voll: voll, an: an)
        var zuerst: [UInt16] = []
        // Nach einem Absturz: derselbe Code am selben Port, damit die offenen Seiten weitermachen.
        if let m = ablage.dictionary(forKey: Self.merker), m["deck"] as? String == deck, m["k"] as? String == k,
           m["id"] as? String == id, m["seit"] as? String == seit, let lauf = m["lauf"] as? String, let code = m["code"] as? String {
            r.lauf = lauf; r.code = code
            r.geloest = Set(m["geloest"] as? [String] ?? []); r.alte = Set(m["alte"] as? [String] ?? [])
            zuerst = ganzzahl(m["port"]).flatMap { UInt16(exactly: $0) }.map { [$0] } ?? []
            s = r
            stelleHer(bekannt)
            merkeGeleert(o["geleert"])
        }
        s = r
        schluss?.cancel(); schluss = nil
        ticke(); beobachte()
        if l != nil, port != 0 { merke(); return bereit(e) }   // der Port lief noch nach
        offeneAntwort = e
        lausche(zuerst + ports.filter { !zuerst.contains($0) }) { [weak self] p in
            guard let self, self.s != nil else { return }
            let wer = self.offeneAntwort; self.offeneAntwort = nil
            guard p != 0 else {
                self.raeumeAuf()
                wer?.gib(["fehler": "port"])
                return
            }
            if let alt = zuerst.first, alt != p { self.warnung = "umzug" }
            self.merke()
            if let wer { self.bereit(wer) }
        }
    }
    private func bereit(_ e: Einmal) { e.gib(stand()); melde() }

    private func stand() -> [String: Any] {
        ["ok": true, "lauf": s!.lauf, "code": s!.code, "adressen": anschriften(), "qr": qr() ?? NSNull(), "i": netz.firstIndex(of: wahl) ?? 0,
         "warnung": port == 0 ? "port" : warnung]
    }

    /// Geräte und Fassungen, die die Bühne aus dieser Sammlung schon hat und der Server nicht (mehr).
    private func stelleHer(_ bekannt: [Any]) {
        let jetzt = uhr()
        for (id, n, ger, g) in bekannt.compactMap(Self.eintrag) where abgaben[id] == nil {
            guard let r = s, !r.alte.contains(ger), abgaben.count < grenzen.eintraege else { continue }
            if let g { guard !r.geloest.contains("\(ger)/\(g)"), besitzer[g] == nil || besitzer[g] == ger else { continue }; besitzer[g] = ger }
            if geraete[ger] == nil { geraete[ger] = Geraet(gesehen: jetzt, seit: jetzt, adresse: "") }
            abgaben[id] = Abgabe(n: n, da: n, ger: ger, g: g)
            geleert[id] = nil
        }
    }
    /// `bekannt` ist alles, was die Bühne hat, `leer` nennt, was die Lehrkraft geleert hat. Fehlt etwas in
    /// beidem, ging es ihr verloren, bevor es gesichert war: Dann heißt es nicht mehr „angekommen“, und das
    /// Gerät sendet es noch einmal. Bindungen bleiben.
    private func gleicheAb(_ bekannt: [Any], _ leer: Any?) {
        let hat = Dictionary(bekannt.compactMap(Self.eintrag).map { ($0.0, $0.1) }, uniquingKeysWith: max)
        merkeGeleert(leer)
        for (id, a) in abgaben {
            if let n = hat[id] {
                // Die Bühne gilt, auch wenn sie nach einem Absturz nur eine ältere Fassung hat: Sonst
                // hieße die neuere weiter „angekommen“, und ihre Wiederholung käme nie zur Bühne.
                abgaben[id]!.da = n
                if n != a.n, a.n == a.da || n > a.n { abgaben[id]!.n = n; abgaben[id]!.probe = nil }
            } else if a.da > 0 {
                if let m = geleert[id], a.n <= m { abgaben[id] = nil } else { abgaben[id]!.da = 0 }
            }
        }
        stelleHer(bekannt)
    }
    /// Eine Wiederholung derselben Sendung darf Geleertes nicht zurückbringen.
    private func merkeGeleert(_ leer: Any?) {
        for x in leer as? [Any] ?? [] {
            guard let o = x as? [String: Any], let id = o["id"] as? String, let n = ganzzahl(o["n"]), n > 0 else { continue }
            geleert[id] = max(n, geleert[id] ?? 0)
        }
    }
    private static func eintrag(_ x: Any) -> (String, Int, String, Int?)? {
        guard let o = x as? [String: Any], let id = o["id"] as? String, let n = ganzzahl(o["n"]), n > 0,
              let ger = o["ger"] as? String, kennung(ger), id.hasPrefix(ger + "-") else { return nil }
        return (id, n, ger, ganzzahl(o["g"]))
    }

    /// Antwort der Bühne. Erst sie macht aus „unterwegs“ ein „angekommen“.
    private func quittung(_ id: String, _ n: Int, _ grund: String?) {
        if let a = abgaben[id] {
            if grund == nil, n <= a.n, n > a.da {
                abgaben[id]!.da = n
                // Eine Gruppe hat einen Wert: Der neue löst den eines früheren Geräts ab.
                if let g = a.g, !s!.plan.mehrfach {
                    for (x, b) in abgaben where x != id && b.g == g { abgaben[x] = nil }
                }
            } else if grund != nil, n == a.n {
                if a.da == 0 { abgaben[id] = nil } else { abgaben[id]!.n = a.da; abgaben[id]!.probe = nil }   // die vorige gilt weiter
            }
        }
        for w in wartend.removeValue(forKey: "\(id)/\(n)") ?? [] {
            w.ende.cancel()
            switch grund {
            case nil: json(w.c, 200, ["da": true, "id": id, "n": n])
            case "zu": json(w.c, 410, ["grund": "zu"])
            case "voll": json(w.c, 429, ["grund": "voll"])
            case "gesperrt", "belegt", "vergeben": json(w.c, 409, ["grund": grund!])
            case "zahl", "ganz", "klein", "gross": json(w.c, 422, ["grund": grund!])
            default: json(w.c, 400, ["grund": "form"])
            }
        }
        melde()
    }

    /// „iPad lösen“: Die Nummer wird frei, ihr Wert bleibt bei der Bühne.
    private func loese(_ g: Int) {
        guard let ger = besitzer.removeValue(forKey: g) else { return }
        s!.geloest.insert("\(ger)/\(g)")
        abgaben = abgaben.filter { $0.value.g != g }
        merke(); melde()
    }

    private func neuerCode(_ e: Einmal) {
        guard port != 0 else { return e.gib(["fehler": "port"]) }
        weiseAb()
        s!.alte.formUnion(geraete.keys); s!.alte.formUnion(abgaben.values.map(\.ger))
        s!.lauf = Self.zufall(12); s!.code = Self.zufall(6); s!.geloest = []
        geraete = [:]; besitzer = [:]; abgaben = [:]; geleert = [:]
        if warnung == "umzug" { warnung = "" }
        letzteLage = nil
        merke(); bereit(e)
    }

    /// Schließt die Sammlung. `grund` erfährt die Bühne; `nil`, wenn sie selbst darum bat.
    private func ende(_ grund: String?) {
        guard let r = s else { return }
        weiseAb()
        ablage.set(Array(((ablage.stringArray(forKey: Self.beendet) ?? []) + [r.seit]).suffix(8)), forKey: Self.beendet)
        offeneAntwort?.gib(["fehler": "port"]); offeneAntwort = nil
        if let grund {
            let o = Self.schluss(r.lauf, grund)
            DispatchQueue.main.async { r.an("lage", o) }
        }
        raeumeAuf()
        // Die Geräte sollen „geschlossen“ lesen und nicht „keine Verbindung“.
        guard port != 0 else { l?.cancel(); l = nil; return }
        let w = DispatchWorkItem { [weak self] in
            guard let self, self.s == nil else { return }
            self.l?.cancel(); self.l = nil; self.port = 0
            self.offen.values.forEach { $0.c.cancel() }
        }
        schluss = w
        q.asyncAfter(deadline: .now() + grenzen.nachlauf, execute: w)
    }
    private func raeumeAuf() {
        s = nil
        ablage.removeObject(forKey: Self.merker)
        takt?.cancel(); takt = nil
        monitor?.cancel(); monitor = nil
        netzruhe?.cancel(); netzruhe = nil
        geraete = [:]; besitzer = [:]; abgaben = [:]; geleert = [:]
        netz = []; wahl = ""; qrFertig = nil; letzteLage = nil
    }
    /// Was noch auf die Bühne wartet, ist zu.
    private func weiseAb() {
        for w in wartend.values.joined() { w.ende.cancel(); json(w.c, 410, ["grund": "zu"]) }
        wartend = [:]
    }

    /// Keine Werte: nur, was nach einem Absturz denselben Code wiederbringt.
    private func merke() {
        guard let r = s, port != 0 else { return }
        ablage.set(["lauf": r.lauf, "code": r.code, "port": Int(port), "deck": r.deck, "k": r.k, "id": r.id, "seit": r.seit,
                    "geloest": Array(r.geloest), "alte": Array(r.alte)] as [String: Any], forKey: Self.merker)
    }

    // MARK: Port

    private func lausche(_ liste: [UInt16], _ fertig: @escaping (UInt16) -> Void) {
        guard let p = liste.first else { return fertig(0) }
        let rest = Array(liste.dropFirst())
        let par = NWParameters.tcp   // ohne `allowLocalEndpointReuse`: Ein belegter Port soll auffallen
        // Die Adresse auf der Folie ist IPv4. Nur so fällt auch ein Belegter auf, der bloß IPv4 benutzt.
        (par.defaultProtocolStack.internetProtocol as? NWProtocolIP.Options)?.version = .v4
        if nurHier { par.requiredInterfaceType = .loopback }
        guard let np = NWEndpoint.Port(rawValue: p), let n = try? NWListener(using: par, on: np) else { return lausche(rest, fertig) }
        l = n; port = 0
        n.newConnectionLimit = NWListener.InfiniteConnectionLimit
        n.newConnectionHandler = { [weak self] c in self?.annehmen(c) }
        var gemeldet = false
        n.stateUpdateHandler = { [weak self, weak n] st in
            guard let self, let n, self.l === n else { return }
            switch st {
            case .ready:
                self.port = p
                if !gemeldet { gemeldet = true; fertig(p) }
            case .failed, .waiting:
                n.cancel(); self.l = nil; self.port = 0
                if gemeldet { self.ausgefallen(p) } else { self.lausche(rest, fertig) }
            default: break
            }
        }
        n.start(queue: q)
    }

    /// Der Listener war bereit und fiel aus: erst derselbe Port, dann die übrigen, dann nach einer Pause wieder.
    private func ausgefallen(_ p: UInt16) {
        guard s != nil else { return }
        // Der alte gibt den Port erst einen Augenblick später frei.
        q.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self, self.s != nil, self.l == nil else { return }
            self.lausche([p] + self.ports.filter { $0 != p }) { [weak self] neu in
                guard let self, self.s != nil else { return }
                if neu == 0 {
                    self.warnung = "port"; self.melde()
                    self.q.asyncAfter(deadline: .now() + self.grenzen.nochmal) { [weak self] in
                        if self?.l == nil { self?.ausgefallen(p) }
                    }
                    return
                }
                if neu != p { self.umgezogen() } else if self.warnung == "port" { self.warnung = "" }
                self.merke(); self.melde()
            }
        }
    }
    /// Nur für Prüfungen: So fällt ein Listener aus, der schon bereit war.
    func pruefAusfall() { q.async { self.l?.stateUpdateHandler?(.failed(.posix(.ENETDOWN))) } }

    // MARK: Netz

    private func beobachte() {
        monitor?.cancel()
        let m = NWPathMonitor()
        m.pathUpdateHandler = { [weak self] _ in self?.netzGeaendert() }
        monitor = m
        m.start(queue: q)
    }
    /// Auf `q`. Ein Wechsel meldet sich mehrmals; gerechnet wird nach der Ruhe.
    func netzGeaendert() {
        netzruhe?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.pruefeNetz() }
        netzruhe = w
        q.asyncAfter(deadline: .now() + grenzen.ruhe, execute: w)
    }
    private func pruefeNetz() {
        guard s != nil else { return }
        let neu = adressen()
        guard neu != netz || warnung == "netz" else { return }
        netz = neu
        if neu.isEmpty { warnung = "netz" }
        else if !neu.contains(wahl) { wahl = neu[0]; umgezogen() }
        else if warnung == "netz" { warnung = "" }   // dieselbe Adresse ist wieder da
        melde()
    }
    private func umgezogen() { wechsel = uhr(); warnung = "umzug" }

    private func anschriften() -> [String] { port == 0 ? [] : netz.map { "\($0):\(port)" } }
    private func qr() -> [String: Any]? {
        guard let r = s, port != 0, netz.contains(wahl) else { return nil }
        let t = "http://\(wahl):\(port)/\(r.code)"
        if qrFertig?.0 != t { qrFertig = qrBits(t).map { (t, ["n": $0.0, "bits": $0.1]) } }
        return qrFertig?.1
    }

    // MARK: Lage

    private func ticke() {
        takt?.cancel()
        let t = DispatchSource.makeTimerSource(queue: q)
        t.schedule(deadline: .now() + grenzen.takt, repeating: grenzen.takt, leeway: .milliseconds(50))
        t.setEventHandler { [weak self] in
            guard let self, let r = self.s else { return }
            if self.uhr().timeIntervalSince(r.beginn) >= self.grenzen.dauer { return self.ende("zeit") }
            self.raeume()
            self.gemeldet = false
            if self.nachholen { self.melde() }
        }
        takt = t
        gemeldet = false; nachholen = false
        t.resume()
    }
    private var gemeldet = false, nachholen = false

    /// Sagt der Bühne, was sich geändert hat, höchstens einmal je Takt.
    private func melde() {
        guard let r = s, port != 0 || warnung == "port" else { return }
        if gemeldet { nachholen = true; return }
        nachholen = false
        let gebunden = (r.plan.gruppen ?? []).indices.map { $0 + 1 }.filter { halter($0) != nil }
        let da = r.plan.gruppen == nil ? Set(abgaben.values.filter { $0.da > 0 }.map(\.ger)).count : Set(gebunden.compactMap(halter)).count
        let o: [String: Any] = ["lauf": r.lauf, "adressen": anschriften(), "qr": qr() ?? NSNull(),
                                "i": netz.firstIndex(of: wahl) ?? 0, "da": da, "belegt": gebunden, "warnung": warnung]
        guard letzteLage != o as NSDictionary else { return }
        letzteLage = o as NSDictionary
        gemeldet = true
        DispatchQueue.main.async { r.an("lage", o) }
    }

    // MARK: Geräte und Gruppen

    private static func kennung(_ s: String) -> Bool {
        s.utf8.count == 8 && s.utf8.allSatisfy { (48...57).contains($0) || (97...122).contains($0) }
    }
    /// Wer eine Gruppe hat. Nach einem Umzug nur, wer sich seitdem gemeldet hat.
    private func halter(_ g: Int) -> String? {
        guard let b = besitzer[g], let d = geraete[b], d.gesehen >= wechsel else { return nil }
        return b
    }
    /// Auch was noch unterwegs ist, zählt: Es kann auf der Bühne schon stehen.
    private func hatWert(_ g: Int) -> Bool { abgaben.values.contains { $0.g == g } }

    private func raeume() {
        let jetzt = uhr(), halten = Set(besitzer.keys.compactMap(halter)), mitWert = Set(abgaben.values.map(\.ger))
        for (x, d) in geraete where jetzt.timeIntervalSince(d.gesehen) > grenzen.vergessen && !halten.contains(x) {
            if mitWert.contains(x), d.gesehen >= wechsel { continue }
            geraete[x] = nil
            besitzer = besitzer.filter { $0.value != x }
        }
    }

    /// Trägt ein neues Gerät ein. Liefert sonst Status und Grund.
    private func melde(an ger: String, _ adresse: String) -> (Int, String)? {
        let jetzt = uhr()
        if geraete[ger] != nil { geraete[ger]!.gesehen = jetzt; return nil }
        raeume()
        let hier = geraete.values.filter { $0.adresse == adresse }
        guard geraete.count < grenzen.geraete, hier.count < grenzen.geraeteJeAdresse else { return (429, "voll") }
        guard hier.filter({ jetzt.timeIntervalSince($0.seit) < grenzen.neueIn }).count < grenzen.neueGeraete else { return (429, "rasch") }
        geraete[ger] = Geraet(gesehen: jetzt, seit: jetzt, adresse: adresse)
        if warnung == "umzug" { warnung = "" }
        return nil
    }

    /// Bindet das Gerät an die Gruppe oder sagt, warum nicht.
    private func waehle(_ g: Int, _ ger: String, _ adresse: String, ja: Bool) -> (Int, String)? {
        let r = s!
        if r.geloest.contains("\(ger)/\(g)") { return (409, "vergeben") }
        if r.voll.contains(g), !r.plan.mehrfach { return (409, "belegt") }
        let bisher = halter(g)
        if let bisher, bisher != ger {
            if hatWert(g) { return (409, "vergeben") }
            if !ja { return (409, "gefragt") }
        }
        let eigene = besitzer.filter { $0.value == ger && $0.key != g }.keys
        if bisher != ger, !r.weitergeben, eigene.filter(hatWert).count >= grenzen.gruppenJeGeraet { return (409, "zuviele") }
        let nimmt = bisher != nil && bisher != ger, jetzt = uhr()
        var zuletzt = (genommen[adresse] ?? []).filter { abs(jetzt.timeIntervalSince($0)) < grenzen.jaIn }
        if nimmt, zuletzt.count >= grenzen.jaJeAdresse { return (429, "rasch") }
        if let nein = melde(an: ger, adresse) { return nein }
        if nimmt { zuletzt.append(jetzt); genommen[adresse] = zuletzt }
        for x in eigene where !hatWert(x) { besitzer[x] = nil }   // nur eine ohne Wert
        besitzer[g] = ger
        return nil
    }

    // MARK: Anfragen

    private func annehmen(_ c: NWConnection) {
        let a = herkunft(c.endpoint)
        guard offen.values.filter({ $0.adresse == a }).count < grenzen.jeAdresse,
              offen.count < grenzen.verbindungen || machePlatz() else { return c.cancel() }
        let id = ObjectIdentifier(c)
        verbindungsnr += 1
        offen[id] = Verbindung(c: c, adresse: a, nr: verbindungsnr)
        c.stateUpdateHandler = { [weak self] st in
            switch st {
            case .failed: c.cancel(); self?.offen[id] = nil
            case .cancelled: self?.offen[id] = nil
            default: break
            }
        }
        c.start(queue: q)
        let frist = DispatchWorkItem { c.cancel() }
        q.asyncAfter(deadline: .now() + grenzen.frist, execute: frist)
        lies(c, a, Data(), frist)
    }

    /// Alles belegt: Es weicht die älteste Verbindung ohne vollständige Anfrage, und zwar von der Adresse
    /// mit den meisten davon. Wer schon etwas abgegeben hat, weicht nie.
    private func machePlatz() -> Bool {
        let stumm = offen.filter { !$0.value.fertig }
        var je: [String: Int] = [:]
        for v in stumm.values { je[v.adresse, default: 0] += 1 }
        guard let weg = stumm.min(by: { a, b in
            let x = je[a.value.adresse]!, y = je[b.value.adresse]!
            return x != y ? x > y : a.value.nr < b.value.nr
        }) else { return false }
        offen[weg.key] = nil
        weg.value.c.cancel()
        return true
    }

    private func lies(_ c: NWConnection, _ a: String, _ bisher: Data, _ frist: DispatchWorkItem) {
        c.receive(minimumIncompleteLength: 1, maximumLength: 4096) { [weak self] d, _, zuende, fehler in
            guard let self else { return c.cancel() }
            let b = bisher + (d ?? Data())
            func nein(_ st: Int, _ g: String) { frist.cancel(); self.json(c, st, ["grund": g]) }
            func weiter() {
                if fehler != nil || zuende { frist.cancel(); return c.cancel() }
                self.lies(c, a, b, frist)
            }
            guard let r = b.range(of: Data("\r\n\r\n".utf8)) else { return b.count > self.grenzen.kopf ? nein(431, "lang") : weiter() }
            guard r.lowerBound <= self.grenzen.kopf else { return nein(431, "lang") }
            let zeilen = String(decoding: b[..<r.lowerBound], as: UTF8.self).components(separatedBy: "\r\n")
            var kopf: [String: String] = [:]
            for z in zeilen.dropFirst() {
                guard let i = z.firstIndex(of: ":") else { return nein(400, "form") }
                let name = z[..<i].lowercased()
                if name == "content-length", kopf[name] != nil { return nein(400, "form") }
                kopf[name] = z[z.index(after: i)...].trimmingCharacters(in: .whitespaces)
            }
            var soll = 0
            if let t = kopf["content-length"] {
                guard !t.isEmpty, t.utf8.allSatisfy({ (48...57).contains($0) }) else { return nein(400, "form") }
                guard let n = Int(t), n <= self.grenzen.koerper else { return nein(413, "lang") }
                soll = n
            }
            guard kopf["transfer-encoding"] == nil else { return nein(400, "form") }
            let rest = b[r.upperBound...]
            guard rest.count >= soll else { return weiter() }
            frist.cancel()
            self.offen[ObjectIdentifier(c)]?.fertig = true
            self.beantworte(c, a, zeilen[0].components(separatedBy: " "), kopf, Data(rest.prefix(soll)))
        }
    }

    private func beantworte(_ c: NWConnection, _ a: String, _ z: [String], _ kopf: [String: String], _ k: Data) {
        guard z.count == 3, z[1].hasPrefix("/"), z[2].hasPrefix("HTTP/1.") else { return json(c, 400, ["grund": "form"]) }
        let weg = z[1].prefix { $0 != "?" && $0 != "#" }.split(separator: "/", omittingEmptySubsequences: true).map(String.init)
        if weg.count < 2 {
            if weg.first?.contains(".") == true { return json(c, 404, ["grund": "form"]) }
            guard z[0] == "GET" else { return json(c, 405, ["grund": "form"]) }
            return sende(c, 200, "text/html; charset=utf-8", seite)
        }
        guard weg.count == 2, ["stand", "abgabe"].contains(weg[1]) else { return json(c, 404, ["grund": "form"]) }
        // Falsch und abgelaufen sehen gleich aus.
        guard let r = s, weg[0].uppercased() == r.code else { return json(c, 410, ["grund": "zu"]) }
        guard z[0] == (weg[1] == "stand" ? "GET" : "POST") else { return json(c, 405, ["grund": "form"]) }
        guard let ger = kopf["x-geraet"], Self.kennung(ger) else { return json(c, 400, ["grund": "form"]) }
        if geraete[ger] != nil { geraete[ger]!.gesehen = uhr() }
        if weg[1] == "abgabe" { return abgabe(c, a, r, ger, kopf, k) }
        // Nur nachsehen: Hier entsteht nie ein Gerät, sonst füllten erfundene Kennungen die Liste.
        var o = r.plan.schau
        let alle = (r.plan.gruppen ?? []).indices.map { $0 + 1 }
        // Gelöst heißt nicht, dass ein anderes iPad weitermacht: Das muss die Seite unterscheiden können.
        o["geloest"] = alle.filter { r.geloest.contains("\(ger)/\($0)") }
        o["meine"] = alle.filter { halter($0) == ger }
        o["vergeben"] = alle.filter { g in halter(g).map { $0 != ger } ?? r.geloest.contains("\(ger)/\(g)") }
        o["geleert"] = geleert.filter { $0.key.hasPrefix(ger + "-") }
        o["da"] = Dictionary(uniqueKeysWithValues: abgaben.filter { $0.value.ger == ger && $0.value.da > 0 }.map { ($0.key, $0.value.da) })
        json(c, 200, o)
    }

    private func abgabe(_ c: NWConnection, _ a: String, _ r: Lauf, _ ger: String, _ kopf: [String: String], _ k: Data) {
        func nein(_ st: Int, _ g: String) { json(c, st, ["grund": g]) }
        guard kopf["content-type"]?.lowercased().hasPrefix("application/json") == true,
              let o = (try? JSONSerialization.jsonObject(with: k)) as? [String: Any] else { return nein(400, "form") }
        var g: Int?
        if let namen = r.plan.gruppen {
            guard let x = ganzzahl(o["g"]), (1...namen.count).contains(x) else { return nein(400, "gruppe") }
            g = x
        } else if o["g"] != nil { return nein(400, "gruppe") }

        if o["roh"] == nil {   // nur die Gruppe
            guard let g, Set(o.keys).isSubset(of: ["g", "ja"]) else { return nein(400, "form") }
            if let (st, grund) = waehle(g, ger, a, ja: o["ja"] as? Bool ?? false) { return nein(st, grund) }
            melde()
            return json(c, 200, ["g": g])
        }

        // Erst alles prüfen, dann binden: Unbrauchbares belegt keine Nummer.
        guard Set(o.keys).isSubset(of: ["id", "n", "g", "roh"]), let roh = o["roh"] as? [String: String],
              Set(roh.keys) == Set(r.plan.felder.map(\.n)), let id = o["id"] as? String, let n = ganzzahl(o["n"]), (1...999).contains(n),
              id.hasPrefix(ger + "-"), let nr = Int(id.dropFirst(9)), String(nr) == id.dropFirst(9),
              (1...grenzen.eintraegeJeGeraet).contains(nr) else { return nein(400, "form") }
        for f in r.plan.felder { if let grund = f.pruefe(roh[f.n]!) { return json(c, 422, ["grund": grund, "feld": f.n]) } }

        var streu = Hasher()
        for f in r.plan.felder { streu.combine(roh[f.n]!) }
        let alt = abgaben[id], probe = streu.finalize()
        if let alt {
            guard alt.g == g else { return nein(400, "form") }
            // Gleiche Fassung, andere Werte: zwei Tabs mit demselben Speicher. Keine Wiederholung.
            if n == alt.n, let p = alt.probe, p != probe { return json(c, 409, ["grund": "alt", "n": alt.n]) }
            if n == alt.da { return json(c, 200, ["da": true, "id": id, "n": n]) }   // Wiederholung
            if n < alt.n { return nein(409, "alt") }
        } else {
            if let m = geleert[id], n <= m { return json(c, 200, ["da": true, "id": id, "n": n]) }
            guard abgaben.count < grenzen.eintraege else { return nein(429, "voll") }
        }
        let jetzt = uhr(), wieder = alt?.n == n
        if !wieder, let d = geraete[ger], abs(jetzt.timeIntervalSince(d.letzte)) < grenzen.abstand { return nein(429, "rasch") }
        if let (st, grund) = g.map({ waehle($0, ger, a, ja: false) }) ?? melde(an: ger, a) { return nein(st, grund) }
        if !wieder { geraete[ger]!.letzte = jetzt }

        // Der Bühne noch einmal sagen, was sie nicht quittiert hat, aber nicht öfter als nötig.
        let reichen = !wieder || jetzt.timeIntervalSince(alt!.gereicht) >= grenzen.abstand || jetzt < alt!.gereicht
        abgaben[id] = Abgabe(n: n, da: alt?.da ?? 0, ger: ger, g: g, gereicht: reichen ? jetzt : alt!.gereicht, probe: probe)
        let schluessel = "\(id)/\(n)"
        let w = DispatchWorkItem { [weak self] in
            self?.wartend[schluessel]?.removeAll { $0.c === c }
            if self?.wartend[schluessel]?.isEmpty == true { self?.wartend[schluessel] = nil }
            self?.json(c, 202, ["da": false])
        }
        var aus: [String: Any] = ["lauf": r.lauf, "id": id, "n": n, "ger": ger, "roh": roh]
        if let g { aus["g"] = g }
        wartend[schluessel, default: []].append(Wartender(c: c, ende: w, daten: aus))
        q.asyncAfter(deadline: .now() + grenzen.warten, execute: w)
        if reichen { DispatchQueue.main.async { r.an("abgabe", aus) } }
        melde()
    }

    // MARK: Antwort

    private func json(_ c: NWConnection, _ st: Int, _ o: [String: Any]) {
        sende(c, st, "application/json", (try? JSONSerialization.data(withJSONObject: o, options: .sortedKeys)) ?? Data("{}".utf8))
    }
    private func sende(_ c: NWConnection, _ st: Int, _ typ: String, _ b: Data) {
        let h = "HTTP/1.1 \(st) \(st < 300 ? "OK" : "Nein")\r\nContent-Type: \(typ)\r\nContent-Length: \(b.count)\r\nConnection: close\r\n"
            + "Cache-Control: no-store\r\nX-Content-Type-Options: nosniff\r\nReferrer-Policy: no-referrer\r\n"
            + "Content-Security-Policy: default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; "
            + "connect-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'\r\n\r\n"
        c.send(content: Data(h.utf8) + b, isComplete: true, completion: .contentProcessed { _ in c.cancel() })
        q.asyncAfter(deadline: .now() + grenzen.frist) { c.forceCancel() }   // wer nicht abholt, hält keinen Platz
    }

    // MARK: Kleines

    /// Ohne Zeichen, die sich verwechseln lassen.
    private static func zufall(_ n: Int) -> String {
        let z = Array("ABCDEFGHJKMNPQRSTUVWXYZ23456789")
        return String((0..<n).map { _ in z.randomElement()! })
    }
    private static func zeit(_ t: String) -> Date? {
        let f = ISO8601DateFormatter()
        if let d = f.date(from: t) { return d }
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f.date(from: t)
    }
}

/// Ein QR-Code als Bitfolge, zeilenweise, mit einem Modul Rand: Das Deck zeichnet daraus ein SVG.
func qrBits(_ s: String) -> (Int, String)? {
    guard let f = CIFilter(name: "CIQRCodeGenerator") else { return nil }
    f.setValue(Data(s.utf8), forKey: "inputMessage")
    f.setValue("M", forKey: "inputCorrectionLevel")
    guard let o = f.outputImage else { return nil }
    let n = Int(o.extent.width)
    var px = [UInt8](repeating: 0, count: n * n * 4)
    CIContext(options: [.workingColorSpace: NSNull()])
        .render(o, toBitmap: &px, rowBytes: n * 4, bounds: o.extent, format: .RGBA8, colorSpace: nil)
    return (n, String((0..<n * n).map { px[$0 * 4] < 128 ? "1" : "0" }))
}

extension RemoteServer {
    /// Alle IPv4-Adressen, unter denen Geräte im Netz diesen Mac erreichen, die wahrscheinlichste zuerst.
    static func lanAdressen() -> [String] {
        var liste: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&liste) == 0, let erste = liste else { return [] }
        defer { freeifaddrs(liste) }
        var da: [(name: String, ip: String)] = []
        for p in sequence(first: erste, next: { $0.pointee.ifa_next }) {
            let a = p.pointee, zeigt = Int32(bitPattern: a.ifa_flags)
            // Eine Direktverbindung ist ein VPN: Dort ist kein Schülergerät.
            guard let sa = a.ifa_addr, sa.pointee.sa_family == UInt8(AF_INET), zeigt & IFF_UP != 0,
                  zeigt & (IFF_LOOPBACK | IFF_POINTOPOINT) == 0 else { continue }
            var b = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            guard getnameinfo(sa, socklen_t(sa.pointee.sa_len), &b, socklen_t(b.count), nil, 0, NI_NUMERICHOST) == 0 else { continue }
            da.append((String(cString: a.ifa_name), String(cString: b)))
        }
        let global = SCDynamicStoreCopyValue(nil, "State:/Network/Global/IPv4" as CFString) as? [String: Any]
        return ordne(da, haupt: global?["PrimaryInterface"] as? String)
    }
    /// Erst die Hauptverbindung, dann weitere `en*`, zuletzt Brücken: So heißt die Internetfreigabe des Macs.
    static func ordne(_ da: [(name: String, ip: String)], haupt: String?) -> [String] {
        let gut = da.filter { !$0.ip.hasPrefix("169.254.") && ($0.name.hasPrefix("en") || $0.name.hasPrefix("bridge")) }
        let rang = { (n: String) in n == haupt ? 0 : n.hasPrefix("en") ? 1 : 2 }
        var aus: [String] = []
        for r in 0...2 { for x in gut where rang(x.name) == r && !aus.contains(x.ip) { aus.append(x.ip) } }
        return aus
    }
}
