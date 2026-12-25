// Kopplung mit dem Mac und das Wiederfinden.
//
// Gekoppelt wird einmal über den QR-Code (oder die eingefügte Adresse), der den
// geheimen Schlüssel trägt. Danach reicht die gespeicherte Adresse; hat der Mac
// eine neue IP, findet ihn Bonjour über seine öffentliche Kennung wieder. Der
// Schlüssel steht nie im Bonjour-Eintrag.

import Foundation
import Network
import Observation

struct Pairing: Codable, Equatable, Identifiable, Sendable {
    var id: String
    var token: String
    var host: String
    var port: Int
    var name: String

    /// Der Einstieg; der Mac leitet weiter auf das gerade geöffnete Deck.
    var entryURL: URL? { URL(string: "http://\(hostForURL):\(port)/\(token)/") }
    var hubURL: URL? { URL(string: "http://\(hostForURL):\(port)/\(token)/hub.json") }
    private var hostForURL: String { host.contains(":") ? "[\(host)]" : host }
}

struct HubInfo: Decodable, Sendable {
    let id: String
    let name: String
    let deck: String?
    /// Der Port der Leitung; er wechselt, wenn der übliche am Mac belegt ist.
    let ws: Int?
}

enum PairingError: LocalizedError {
    case badAddress, unreachable, notTypstage
    var errorDescription: String? {
        switch self {
        case .badAddress: "Das ist keine Typstage-Adresse. Sie sieht so aus: http://192.168.1.20:8137/abc…/"
        case .unreachable: "Der Mac antwortet nicht. Sind iPad und Mac im selben WLAN, und ist am Mac die Fernbedienung eingeschaltet?"
        case .notTypstage: "Unter dieser Adresse antwortet keine Typstage-App."
        }
    }
}

@MainActor @Observable
final class PairingStore {
    private static let key = "pairings"
    private static let alterKey = "pairing"
    private static let aktivKey = "aktiverMac"

    /// Alle gekoppelten Macs, der zuletzt gekoppelte hinten.
    private(set) var macs: [Pairing] = [] {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(macs), forKey: Self.key) }
    }
    /// Der Mac, dessen Pult gezeigt wird (oder zuletzt gezeigt wurde).
    private(set) var aktivID: String? {
        didSet { UserDefaults.standard.set(aktivID, forKey: Self.aktivKey) }
    }
    var aktiv: Pairing? { macs.first { $0.id == aktivID } ?? macs.first }

    init() {
        let d = UserDefaults.standard
        if let data = d.data(forKey: Self.key), let l = try? JSONDecoder().decode([Pairing].self, from: data) {
            macs = l
        } else if let data = d.data(forKey: Self.alterKey), let p = try? JSONDecoder().decode(Pairing.self, from: data) {
            // Aus der Zeit, als es nur einen Mac gab. In `init` läuft kein didSet: selbst sichern.
            macs = [p]
            d.set(try? JSONEncoder().encode([p]), forKey: Self.key)
            d.removeObject(forKey: Self.alterKey)
        }
        aktivID = d.string(forKey: Self.aktivKey)
    }

    func waehle(_ id: String) { if macs.contains(where: { $0.id == id }) { aktivID = id } }

    func entferne(_ id: String) {
        macs.removeAll { $0.id == id }
        if aktivID == id { aktivID = macs.first?.id }
    }

    private func merke(_ p: Pairing) {
        if let i = macs.firstIndex(where: { $0.id == p.id }) {
            if macs[i] != p { macs[i] = p }
        } else { macs.append(p) }
    }

    /// Zerlegt `http://host:port/token/…` (so steht es im QR-Code).
    nonisolated static func parse(_ text: String) -> (host: String, port: Int, token: String)? {
        var t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.lowercased().hasPrefix("http") { t = "http://" + t }
        guard let c = URLComponents(string: t), let host = c.host, !host.isEmpty else { return nil }
        let token = c.path.split(separator: "/").first.map(String.init) ?? ""
        guard token.count >= 6, token.allSatisfy({ $0.isLetter || $0.isNumber }) else { return nil }
        return (host.trimmingCharacters(in: CharacterSet(charactersIn: "[]")), c.port ?? 8137, token)
    }

    /// Koppelt mit der Adresse aus QR-Code oder Zwischenablage.
    func pair(with text: String) async throws {
        guard let a = Self.parse(text) else { throw PairingError.badAddress }
        let probe = Pairing(id: "", token: a.token, host: a.host, port: a.port, name: "")
        // Beim allerersten Mal fragt iOS nach dem lokalen Netz; bis „Erlauben“ getippt
        // ist, scheitern die Anfragen. Darum einige Male versuchen (rund 25 s).
        var info: HubInfo?
        var letzter: Error = PairingError.unreachable
        for versuch in 0..<6 {
            do { info = try await Self.fetchHub(probe, timeout: 4); break }
            catch PairingError.unreachable { letzter = PairingError.unreachable }
            catch { throw error }
            if versuch < 5 { try? await Task.sleep(for: .seconds(1)) }
        }
        guard let info else { throw letzter }
        merke(Pairing(id: info.id, token: a.token, host: a.host, port: a.port, name: info.name))
        aktivID = info.id
    }

    nonisolated static func fetchHub(_ p: Pairing, timeout: TimeInterval) async throws -> HubInfo {
        guard let url = p.hubURL else { throw PairingError.badAddress }
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: timeout)
        req.setValue("TypstageRemote/1", forHTTPHeaderField: "User-Agent")
        let data: Data, resp: URLResponse
        do { (data, resp) = try await URLSession.shared.data(for: req) }
        catch { throw PairingError.unreachable }
        guard (resp as? HTTPURLResponse)?.statusCode == 200,
              let info = try? JSONDecoder().decode(HubInfo.self, from: data) else { throw PairingError.notTypstage }
        return info
    }

    /// Sucht unter allen gekoppelten Macs den, mit dem jetzt gearbeitet wird: einen mit
    /// offener Präsentation (haben mehrere eine, den gewählten), sonst irgendeinen
    /// erreichbaren. Er wird der aktive. Erst unter den gespeicherten Adressen; `bonjour`
    /// sucht auch die nicht erreichten noch im Netz (dauert bis zu 6 s).
    func locate(bonjour: Bool) async -> HubInfo? {
        let gewaehlt = aktivID
        var da = await Self.frage(macs)
        if bonjour || da.isEmpty, !da.contains(where: { $0.info.deck != nil }) {
            let fehlt = macs.filter { m in !da.contains { $0.mac.id == m.id } }
            da += await Self.sucheImNetz(fehlt)
        }
        guard !Task.isCancelled else { return nil }
        for t in da where macs.contains(where: { $0.id == t.mac.id }) { merke(t.mac) }
        // Inzwischen kann jemand einen Mac entfernt oder einen anderen gewählt haben.
        da.removeAll { t in !macs.contains { $0.id == t.mac.id } }
        let wunsch = aktivID ?? gewaehlt
        let offen = da.filter { $0.info.deck != nil }
        let wahl = offen.isEmpty ? da : offen
        guard let t = wahl.first(where: { $0.mac.id == wunsch }) ?? wahl.first else { return nil }
        if aktivID != t.mac.id { aktivID = t.mac.id }
        return t.info
    }

    private struct Treffer: Sendable { var mac: Pairing; var info: HubInfo }

    private nonisolated static func pruefe(_ mac: Pairing, timeout: TimeInterval) async -> Treffer? {
        guard let info = try? await fetchHub(mac, timeout: timeout), info.id == mac.id else { return nil }
        var m = mac
        m.name = info.name
        return Treffer(mac: m, info: info)
    }

    private nonisolated static func frage(_ macs: [Pairing]) async -> [Treffer] {
        await withTaskGroup(of: Treffer?.self) { g in
            for m in macs { g.addTask { await pruefe(m, timeout: 2.5) } }
            var l: [Treffer] = []
            for await t in g { if let t { l.append(t) } }
            return l
        }
    }

    private nonisolated static func sucheImNetz(_ macs: [Pairing]) async -> [Treffer] {
        await withTaskGroup(of: Treffer?.self) { g in
            for m in macs {
                g.addTask {
                    guard let f = await BonjourFinder.find(id: m.id, timeout: 6) else { return nil }
                    var n = m
                    n.host = f.host
                    n.port = f.port
                    return await pruefe(n, timeout: 3)
                }
            }
            var l: [Treffer] = []
            for await t in g { if let t { l.append(t) } }
            return l
        }
    }
}

/// Sucht `_typstage._tcp` mit passender Kennung und löst Host und Port auf.
enum BonjourFinder {
    static func find(id: String, timeout: TimeInterval) async -> (host: String, port: Int)? {
        await withCheckedContinuation { (cont: CheckedContinuation<(host: String, port: Int)?, Never>) in
            let q = DispatchQueue(label: "bonjour")
            var done = false
            var conn: NWConnection?
            let browser = NWBrowser(for: .bonjourWithTXTRecord(type: "_typstage._tcp", domain: nil),
                                    using: .tcp)
            func finish(_ r: (host: String, port: Int)?) {
                guard !done else { return }
                done = true
                browser.cancel()
                conn?.cancel()
                cont.resume(returning: r)
            }
            browser.browseResultsChangedHandler = { results, _ in
                guard conn == nil else { return }
                for r in results {
                    guard case .bonjour(let txt) = r.metadata, txt["id"] == id else { continue }
                    // Auflösen über eine kurze Verbindung, nur IPv4: die Adresse geht in eine URL.
                    let params = NWParameters.tcp
                    if let ip = params.defaultProtocolStack.internetProtocol as? NWProtocolIP.Options {
                        ip.version = .v4
                    }
                    let c = NWConnection(to: r.endpoint, using: params)
                    conn = c
                    c.stateUpdateHandler = { st in
                        switch st {
                        case .ready:
                            if case .hostPort(let h, let port) = c.currentPath?.remoteEndpoint {
                                var s: String
                                switch h {
                                case .ipv4(let a): s = "\(a)"
                                case .ipv6(let a): s = "\(a)"
                                case .name(let n, _): s = n
                                @unknown default: s = ""
                                }
                                if let pct = s.firstIndex(of: "%") { s = String(s[..<pct]) }
                                finish(s.isEmpty ? nil : (s, Int(port.rawValue)))
                            } else { finish(nil) }
                        case .failed, .cancelled: finish(nil)
                        default: break
                        }
                    }
                    c.start(queue: q)
                    return
                }
            }
            browser.start(queue: q)
            q.asyncAfter(deadline: .now() + timeout) { finish(nil) }
        }
    }
}
