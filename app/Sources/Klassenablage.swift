// Was eine Klasse in einem Deck geschrieben hat: eine Datei je Klasse neben dem Deck.
//
//   vortrag.html
//   vortrag.klassen/7a.json
//
// Geht das dort nicht (gesperrter Ordner), liegt sie in Application Support. Dort liegt
// auch immer der Entwurf, damit niemand ohne Klasse einen Ordner neben dem Deck bekommt.
//
// Die Ablage deutet den Inhalt nicht. Sie liest nur so viel, wie nötig ist, um nichts zu
// verlieren: ob er lesbar ist, aus welcher Epoche er stammt und von wann. Zusammengeführt
// wird im Deck. Was sie nicht versteht oder nicht selbst zuletzt gelesen hat, überschreibt
// sie nicht.

import CryptoKit
import Foundation

enum AblageFehler: Error {
    /// Die Datei hat inzwischen jemand anderes geschrieben; ihr Inhalt.
    case konflikt(fremd: String)
    case voll, rechte, kaputt, neuer

    var kennung: String {
        switch self {
        case .konflikt: return "konflikt"
        case .voll: return "voll"
        case .rechte: return "rechte"
        case .kaputt: return "kaputt"
        case .neuer: return "neuer"
        }
    }
}

/// `text == nil` heißt: Es gibt keine Datei. Nie: Sie ließ sich nicht lesen.
struct Gelesen {
    var text: String?
    /// Derselbe Stand am anderen Ort, gleiche Epoche: Das Deck führt beide zusammen.
    var zweit: String?
    /// So heißt jetzt die Datei, die dabei beiseitegelegt wurde.
    var beiseite: String?
}

final class Klassenablage {
    /// Kennung des Entwurfs (Vertrag: `k` = "?").
    static let entwurf = "?"
    /// Der Ausweichort; die Prüfung setzt einen eigenen.
    static var ausweichBasis = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Typstage/Klassen", isDirectory: true)

    /// In den Papierkorb, zurück kommt der Platz dort; nil, wenn es keinen gibt (Netzlaufwerk).
    static var papierkorb: (URL) -> URL? = { u in
        var z: NSURL?
        return (try? FileManager.default.trashItem(at: u, resultingItemURL: &z)) != nil ? z as URL? : nil
    }

    private let deck: URL
    private let neben: URL
    private let ausweich: URL
    /// Prüfsumme des Stands, den das Deck zuletzt gelesen oder geschrieben hat, je Datei.
    private var bekannt: [String: String] = [:]
    /// Neben dem Deck ließ sich zuletzt nicht schreiben.
    private var ausgewichen = false
    private let fm = FileManager.default

    /// Eine Warteschlange je Deck, auch über Schließen und Wiederöffnen hinweg.
    let reihe: DispatchQueue
    private static var reihen: [String: DispatchQueue] = [:]
    private static let riegel = NSLock()

    init(deck: URL) {
        let d = deck.resolvingSymlinksInPath()
        let name = d.deletingPathExtension().lastPathComponent
        self.deck = d
        neben = d.deletingLastPathComponent().appendingPathComponent(name + ".klassen", isDirectory: true)
        ausweich = Self.ausweichBasis.appendingPathComponent(
            name + "-" + Self.summe(Data(d.path.utf8)).prefix(10), isDirectory: true)
        Self.riegel.lock(); defer { Self.riegel.unlock() }
        reihe = Self.reihen[d.path] ?? DispatchQueue(label: "typstage.klassen", qos: .userInitiated)
        Self.reihen[d.path] = reihe
    }

    /// Arbeitet in der Warteschlange des Decks und antwortet auf dem Hauptthread.
    func auf<T>(_ arbeit: @escaping () -> T, _ dann: @escaping (T) -> Void) {
        reihe.async { let r = arbeit(); DispatchQueue.main.async { dann(r) } }
    }

    private static func summe(_ d: Data) -> String {
        SHA256.hash(data: d).map { String(format: "%02x", $0) }.joined()
    }

    // MARK: Orte

    /// Wo Klassen dieses Decks liegen. Entschieden wird das beim Schreiben; vorher ist es
    /// eine Vermutung.
    var ort: URL {
        if ausgewichen { return ausweich }
        let da = fm.fileExists(atPath: neben.path) ? neben : deck.deletingLastPathComponent()
        return fm.isWritableFile(atPath: da.path) ? neben : ausweich
    }

    /// Der Ort zum Vorlesen, ohne den Weg dorthin: Er geht an das Deck.
    var ortName: String { ort == neben ? neben.lastPathComponent : "Library/Application Support/Typstage/Klassen" }

    /// Zugleich Dateiname, deshalb streng: klein, NFC, ohne Punkt oder Leerzeichen am Ende.
    static func gueltig(_ k: String) -> Bool {
        if k == entwurf { return true }
        let gleich = { (a: String) in Array(a.unicodeScalars) == Array(k.unicodeScalars) }
        return k.range(of: #"\A[\p{L}\p{N}][\p{L}\p{N} ._-]{0,23}\z"#, options: .regularExpression) != nil
            && !k.hasSuffix(".") && !k.hasSuffix(" ")
            && gleich(k.lowercased()) && gleich(k.precomposedStringWithCanonicalMapping)
    }

    private func datei(_ k: String, in ordner: URL) -> URL {
        // Der Unterstrich steht in keiner Klassenkennung vorn.
        ordner.appendingPathComponent((k == Self.entwurf ? "_entwurf" : k) + ".json")
    }

    /// Die Datei einer Klasse, wenn es sie gibt.
    func dateiDa(_ k: String) -> URL? {
        guard Self.gueltig(k), k != Self.entwurf else { return nil }
        return [neben, ausweich].map { datei(k, in: $0) }.first { fm.fileExists(atPath: $0.path) }
    }

    // MARK: Lesen

    private enum Roh { case keine, fehler(AblageFehler), da(text: String, daten: Data, ep: String, stand: Date) }

    private func roh(_ u: URL, entwurf: Bool) -> Roh {
        let d: Data
        do { d = try Data(contentsOf: u) } catch {
            // Das System selbst fragen: Verweigert macOS den Ordner, sagt der Lesefehler nicht,
            // ob es die Datei gibt.
            var st = stat()
            return stat(u.path, &st) != 0 && [ENOENT, ENOTDIR].contains(errno) ? .keine : .fehler(.rechte)
        }
        guard let text = String(data: d, encoding: .utf8),
              let j = try? JSONSerialization.jsonObject(with: d) else { return .fehler(.kaputt) }
        let o = j as? [String: Any]
        if let v = (o?["v"] as? NSNumber)?.intValue, v > 1 { return .fehler(.neuer) }
        // Der Entwurf ist eine Liste von Dokumenten; seine Form ist Sache des Decks.
        guard entwurf || o?["art"] as? String == "typstage-klasse" else { return .fehler(.kaputt) }
        let geaendert = (try? fm.attributesOfItem(atPath: u.path))?[.modificationDate] as? Date
        let stand = (o?["stand"] as? String).flatMap { s -> Date? in
            let f = ISO8601DateFormatter()
            if let d = f.date(from: s) { return d }
            f.formatOptions.insert(.withFractionalSeconds)
            return f.date(from: s)
        }
        return .da(text: text, daten: d, ep: o?["ep"] as? String ?? "", stand: stand ?? geaendert ?? .distantPast)
    }

    func lies(_ k: String) -> Result<Gelesen, AblageFehler> {
        guard Self.gueltig(k) else { return .failure(.kaputt) }
        let e = k == Self.entwurf, a = datei(k, in: neben), b = datei(k, in: ausweich)
        let erste: Roh = e ? .keine : roh(a, entwurf: false), zweite = roh(b, entwurf: e)
        func merke(_ u: URL, _ d: Data) { bekannt[u.path] = Self.summe(d) }
        switch (erste, zweite) {
        case (.fehler(let f), _), (.keine, .fehler(let f)): return .failure(f)
        case (.keine, .keine):
            bekannt[a.path] = nil; bekannt[b.path] = nil
            return .success(Gelesen())
        case (.da(let t, let d, _, _), .keine):
            merke(a, d)
            return .success(Gelesen(text: t))
        case (.keine, .da(let t, let d, _, _)):
            merke(b, d)
            return .success(Gelesen(text: t))
        case (.da(let t, let d, _, _), .fehler):
            merke(a, d)
            return .success(Gelesen(text: t, beiseite: beiseite(b)))
        case (.da(let t1, let d1, let e1, let s1), .da(let t2, let d2, let e2, let s2)):
            merke(a, d1); merke(b, d2)
            if e1 == e2 { return .success(Gelesen(text: t1, zweit: t1 == t2 ? nil : t2)) }
            let jung = s2 > s1
            return .success(Gelesen(text: jung ? t2 : t1, beiseite: beiseite(jung ? a : b)))
        }
    }

    /// Id, Name, Stand und Größe jeder Klasse dieses Decks. Unlesbare stehen mit
    /// `fehler` dabei: Sie dürfen nicht aussehen, als gäbe es sie nicht.
    func klassen() -> [[String: Any]] {
        var ids: [String: URL] = [:]
        for o in [ausweich, neben] {
            for u in (try? fm.contentsOfDirectory(at: o, includingPropertiesForKeys: nil)) ?? [] {
                let k = u.deletingPathExtension().lastPathComponent.precomposedStringWithCanonicalMapping
                if u.pathExtension == "json", Self.gueltig(k) { ids[k] = u }
            }
        }
        return ids.keys.sorted { $0.localizedStandardCompare($1) == .orderedAscending }.compactMap { k in
            switch roh(ids[k]!, entwurf: false) {
            case .keine: return nil
            case .fehler(let f): return ["id": k, "name": k, "fehler": f.kennung]
            case .da(_, let d, _, _):
                let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any]
                return ["id": k, "name": (o?["klasse"] as? [String: Any])?["name"] as? String ?? k,
                        "stand": o?["stand"] as? String ?? "", "bytes": d.count]
            }
        }
    }

    // MARK: Schreiben

    /// Benennt die Datei um; nil, wenn das nicht ging.
    @discardableResult private func beiseite(_ u: URL) -> String? {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd HH.mm"
        let stamm = u.deletingPathExtension().lastPathComponent + " (Konflikt " + f.string(from: Date())
        for n in 1..<100 {
            let z = u.deletingLastPathComponent().appendingPathComponent(stamm + (n > 1 ? " \(n)" : "") + ").json")
            if fm.fileExists(atPath: z.path) { continue }
            guard (try? fm.moveItem(at: u, to: z)) != nil else { return nil }
            bekannt[u.path] = nil
            return z.lastPathComponent
        }
        return nil
    }

    private static func deute(_ e: Error) -> AblageFehler {
        var x: NSError? = e as NSError
        while let n = x {
            if n.domain == NSCocoaErrorDomain, n.code == NSFileWriteOutOfSpaceError { return .voll }
            if n.domain == NSPOSIXErrorDomain, [ENOSPC, EDQUOT].contains(Int32(n.code)) { return .voll }
            x = n.userInfo[NSUnderlyingErrorKey] as? NSError
        }
        return .rechte
    }

    /// Führt `tun` neben dem Deck aus und weicht aus, wenn das nicht erlaubt ist.
    private func amOrt(_ k: String, _ tun: (URL) -> AblageFehler?) -> Result<Void, AblageFehler> {
        if k != Self.entwurf {
            switch tun(datei(k, in: neben)) {
            case nil:
                ausgewichen = false
                return .success(())
            case .rechte?: ausgewichen = true
            case let f?: return .failure(f)
            }
        }
        return tun(datei(k, in: ausweich)).map { .failure($0) } ?? .success(())
    }

    private func lege(_ d: Data, _ u: URL) -> AblageFehler? {
        do {
            try fm.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
            try d.write(to: u, options: .atomic)
        } catch { return Self.deute(error) }
        bekannt[u.path] = Self.summe(d)
        return nil
    }

    func schreib(_ k: String, _ text: String, beiseite weg: Bool = false) -> Result<Void, AblageFehler> {
        let d = Data(text.utf8), e = k == Self.entwurf
        guard Self.gueltig(k), brauchbar(d, entwurf: e) else { return .failure(.kaputt) }
        var hier: URL?
        let r = amOrt(k) { u in
            hier = u
            switch roh(u, entwurf: e) {
            case .keine: break
            case .fehler(.rechte): return .rechte
            case .fehler(let f):
                guard weg else { return f }
                if self.beiseite(u) == nil { return .rechte }
            case .da(let da, let daten, _, _):
                if weg { if self.beiseite(u) == nil { return .rechte }; break }
                if da == text { break }
                let s = Self.summe(daten)
                if s != bekannt[u.path] {
                    // Das Deck bekommt ihn jetzt zu sehen, damit gilt er als gelesen.
                    bekannt[u.path] = s
                    return .konflikt(fremd: da)
                }
            }
            return lege(d, u)
        }
        if case .success = r, !e, let hier { raeume(k, ausser: hier) }
        return r
    }

    /// Den gleichen Stand am anderen Ort hat das Deck mitgelesen und zusammengeführt.
    private func raeume(_ k: String, ausser hier: URL) {
        for u in [datei(k, in: neben), datei(k, in: ausweich)] where u != hier {
            guard let s = bekannt[u.path], let d = try? Data(contentsOf: u), Self.summe(d) == s else { continue }
            if Self.papierkorb(u) != nil { bekannt[u.path] = nil }
        }
    }

    private func brauchbar(_ d: Data, entwurf: Bool) -> Bool {
        guard let j = try? JSONSerialization.jsonObject(with: d) else { return false }
        return entwurf || (j as? [String: Any])?["art"] as? String == "typstage-klasse"
    }

    /// Alter Stand in den Papierkorb, `leer` an seine Stelle.
    func leere(_ k: String, _ leer: String) -> Result<Void, AblageFehler> {
        let d = Data(leer.utf8)
        guard Self.gueltig(k), brauchbar(d, entwurf: k == Self.entwurf) else { return .failure(.kaputt) }
        var hier: URL?
        let r = amOrt(k) { u in
            hier = u
            var korb: URL?
            if fm.fileExists(atPath: u.path) {
                korb = Self.papierkorb(u)
                if korb == nil, self.beiseite(u) == nil { return .rechte }
            }
            guard let f = lege(d, u) else { return nil }
            if let korb { try? fm.moveItem(at: korb, to: u) }
            return f
        }
        if case .success = r, k != Self.entwurf, let hier {
            for u in [datei(k, in: neben), datei(k, in: ausweich)] where u != hier && fm.fileExists(atPath: u.path) {
                _ = Self.papierkorb(u)
            }
        }
        return r
    }
}
