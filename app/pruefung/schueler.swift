// Prüft den Schülerserver (Schueler.swift), Nummern nach dem Plan zu Schritt 4, Abschnitt 8 A.
//
// Allein: ./pruefe-schueler.sh, sonst im Abschnitt `schueler` von app/pruefe.sh; den Anschluss an
// Brücke, Fenster und Beenden prüft schueler-app.swift.
// Nur 127.0.0.1, eigene Ports, eigene Einstellungen; Uhr, Netz und Fristen sind gestellt.
// Die Bühne ist eine Attrappe: für 1, 2 und 4 eine WebView mit buehne.html, sonst ein Swift-Objekt.

import AppKit
import CoreImage
import Network
import WebKit

// MARK: Werkzeug

final class Pruefuhr {
    private let schloss = NSLock()
    private var vor = 0.0
    func stelle(_ s: Double) { schloss.lock(); vor += s; schloss.unlock() }
    func jetzt() -> Date { schloss.lock(); defer { schloss.unlock() }; return Date().addingTimeInterval(vor) }
}

/// Ein Block freier Ports auf 127.0.0.1.
func freierBlock(_ n: Int = 11) -> [UInt16] {
    while true {
        let ab = UInt16.random(in: 20000...48000), block = (0..<n).map { ab + UInt16($0) }
        let s = block.map { besetze($0) }
        s.forEach { if $0 >= 0 { close($0) } }
        if s.allSatisfy({ $0 >= 0 }) { return block }
    }
}
/// Hört selbst auf dem Port, wie ein fremdes Programm. −1, wenn er schon belegt ist.
func besetze(_ p: UInt16, ueberall: Bool = false, daneben: Bool = false) -> Int32 {
    let s = socket(AF_INET, SOCK_STREAM, 0)
    var an: Int32 = daneben ? 1 : 0   // `daneben`: auch wenn der Server ihn gerade noch hat
    setsockopt(s, SOL_SOCKET, SO_REUSEADDR, &an, 4)
    var a = adresse(p, ueberall ? INADDR_ANY : INADDR_LOOPBACK)
    let r = withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(s, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
    guard r == 0, listen(s, 5) == 0 else { close(s); return -1 }
    return s
}
func adresse(_ p: UInt16, _ ip: UInt32) -> sockaddr_in {
    var a = sockaddr_in()
    a.sin_len = UInt8(MemoryLayout<sockaddr_in>.size); a.sin_family = sa_family_t(AF_INET)
    a.sin_port = p.bigEndian; a.sin_addr.s_addr = ip.bigEndian
    return a
}
/// Eine Verbindung ohne jede Hilfe. −1: niemand hört.
func verbinde(_ p: UInt16, von: UInt16? = nil) -> Int32 {
    let s = socket(AF_INET, SOCK_STREAM, 0)
    var an: Int32 = 1
    if let von {
        setsockopt(s, SOL_SOCKET, SO_REUSEADDR, &an, 4)
        var b = adresse(von, INADDR_LOOPBACK)
        _ = withUnsafePointer(to: &b) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(s, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
    }
    setsockopt(s, SOL_SOCKET, SO_NOSIGPIPE, &an, 4)
    var a = adresse(p, INADDR_LOOPBACK)
    let r = withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(s, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
    if r != 0 { close(s); return -1 }
    return s
}
func istZu(_ s: Int32) -> Bool {
    var b: UInt8 = 0
    let r = recv(s, &b, 1, MSG_DONTWAIT | MSG_PEEK)
    return r == 0 || (r < 0 && errno != EAGAIN)
}

struct Antwort { var st = 0, o: [String: Any] = [:], text = "", kopf = "", ms = 0.0
    var grund: String { o["grund"] as? String ?? "" }
    var kurz: String { "\(st)" + (grund.isEmpty ? "" : " " + grund) }
}
let netzfaeden = DispatchQueue(label: "pruef.netz", attributes: .concurrent)
/// Schickt `t` wörtlich. Status 0: keine Verbindung, −1: ohne Antwort getrennt, −2: nach `frist` noch offen.
func roh(_ p: UInt16, _ t: String, frist: Double = 8) async -> Antwort {
    await withCheckedContinuation { k in netzfaeden.async {
        let ab = Date(), s = verbinde(p)
        var a = Antwort()
        guard s >= 0 else { return k.resume(returning: a) }
        var tv = timeval(tv_sec: Int(frist), tv_usec: Int32((frist - floor(frist)) * 1e6))
        setsockopt(s, SOL_SOCKET, SO_RCVTIMEO, &tv, socklen_t(MemoryLayout<timeval>.size))
        _ = t.withCString { send(s, $0, strlen($0), 0) }
        var d = Data(), b = [UInt8](repeating: 0, count: 65536), r = 0
        repeat { r = recv(s, &b, b.count, 0); if r > 0 { d.append(contentsOf: b[0..<r]) } } while r > 0
        let offen = r < 0 && errno == EAGAIN
        close(s)
        a.ms = Date().timeIntervalSince(ab) * 1000
        let teile = String(decoding: d, as: UTF8.self).components(separatedBy: "\r\n\r\n")
        a.kopf = teile[0]; a.text = teile.dropFirst().joined(separator: "\r\n\r\n")
        a.st = offen ? -2 : a.kopf.split(separator: " ").dropFirst().first.flatMap { Int($0) } ?? -1
        a.o = (try? JSONSerialization.jsonObject(with: Data(a.text.utf8))) as? [String: Any] ?? [:]
        k.resume(returning: a)
    } }
}

/// Ein Schülergerät ohne Seite.
struct Ger {
    let ger: String, p: UInt16, code: String
    init(_ ger: String, _ p: UInt16, _ code: String) { self.ger = ger; self.p = p; self.code = code }
    @MainActor init(_ b: PruefBuehne) { self.init(Self.kennung(), b.port, b.code) }
    static func kennung() -> String { String((0..<8).map { _ in "abcdefghijklmnopqrstuvwxyz0123456789".randomElement()! }) }
    func post(_ o: Any, typ: String = "application/json", frist: Double = 8) async -> Antwort {
        let k = o as? String ?? String(decoding: try! JSONSerialization.data(withJSONObject: o), as: UTF8.self)
        return await roh(p, "POST /\(code)/abgabe HTTP/1.1\r\nHost: x\r\nContent-Type: \(typ)\r\nX-Geraet: \(ger)\r\nContent-Length: \(k.utf8.count)\r\n\r\n\(k)", frist: frist)
    }
    func waehle(_ g: Int, ja: Bool = false) async -> Antwort { 
        var o: [String: Any] = ["g": g]
        if ja { o["ja"] = true }
        return await post(o)
    }
    func gib(_ nr: Int, _ n: Int, _ g: Int?, _ w: String = "12") async -> Antwort {
        var o: [String: Any] = ["id": "\(ger)-\(nr)", "n": n, "roh": ["1": w, "2": w]]
        if let g { o["g"] = g }
        return await post(o)
    }
    func stand() async -> Antwort { await roh(p, "GET /\(code)/stand HTTP/1.1\r\nHost: x\r\nX-Geraet: \(ger)\r\n\r\n") }
    func zahlen(_ k: String) async -> [Int] { await stand().o[k] as? [Int] ?? [-1] }
}

func pruefplan(gruppen: Int? = 30, mehrfach: Bool = false) -> [String: Any] {
    ["titel": "Würfeln", "sprache": "de", "komma": ",", "gesamt": 80, "mehrfach": mehrfach, "geheim": "PRUEFWORT",
     "gruppen": gruppen.map { (1...$0).map(String.init) } ?? NSNull(),
     "felder": ["1", "2"].map { ["n": $0, "l": "Augenzahl \($0)", "e": "", "min": 0, "max": 80, "ganz": true, "achse": NSNull(), "loesung": "PRUEFWORT"] as [String: Any] }]
}

/// Bühne ohne WebView: quittiert, solange `antwortet`, und schreibt mit.
@MainActor final class PruefBuehne {
    let srv: Schuelerserver, uhr = Pruefuhr(), deck: String
    var antwortet = true, grund: String?
    var kam: [[String: Any]] = [], lagen: [[String: Any]] = [], r: [String: Any] = [:]
    var port: UInt16 { (r["adressen"] as? [String])?.first.flatMap { UInt16($0.split(separator: ":").last!) } ?? 0 }
    var code: String { r["code"] as? String ?? "" }
    var warnung: String { lagen.last?["warnung"] as? String ?? "" }

    init(_ srv: Schuelerserver? = nil, deck: String = "/a/deck.html", _ stelle: (inout Grenzen) -> Void = { _ in }) {
        self.deck = deck
        if let srv { self.srv = srv; return }
        self.srv = pruefserver()
        self.srv.uhr = uhr.jetzt
        self.srv.grenzen.neueGeraete = 100   // alle kommen hier von 127.0.0.1
        stelle(&self.srv.grenzen)
    }
    func sammeln(_ o: [String: Any]) async -> [String: Any] {
        await withCheckedContinuation { k in
            srv.sammeln(o, deck: deck, an: { [weak self] art, d in MainActor.assumeIsolated { self?.nimm(art, d) } }) { k.resume(returning: $0) }
        }
    }
    @discardableResult func oeffne(_ k: String = "7a", seit: String? = nil, plan: [String: Any] = pruefplan(), bekannt: [[String: Any]] = [], geleert: [[String: Any]] = [], voll: [Int] = [], wieder: Bool = false) async -> [String: Any] {
        r = await sammeln(["was": "oeffne", "id": "wurf", "k": k, "seit": seit ?? ISO8601DateFormatter().string(from: uhr.jetzt()),
                           "plan": plan, "bekannt": bekannt, "geleert": geleert, "voll": voll, "wieder": wieder])
        return r
    }
    @discardableResult func tu(_ was: String, _ o: [String: Any] = [:]) async -> [String: Any] {
        await sammeln(o.merging(["was": was, "lauf": r["lauf"] ?? ""]) { $1 })
    }
    private func nimm(_ art: String, _ d: [String: Any]) {
        if art == "lage" { lagen.append(d); return }
        kam.append(d)
        guard antwortet else { return }
        var o: [String: Any] = ["was": "quittung", "lauf": d["lauf"]!, "id": d["id"]!, "n": d["n"]!]
        if let grund { o["grund"] = grund }
        srv.sammeln(o, deck: deck, an: { _, _ in }) { _ in }
    }
}
@MainActor func pruefserver(seite: String = "<!doctype html><title>Seite</title>") -> Schuelerserver {
    let s = Schuelerserver(seite: seite)
    s.nurHier = true
    s.ports = freierBlock()
    s.adressen = { ["127.0.0.1"] }
    s.ablage = pruefablage
    s.grenzen.abstand = 0; s.grenzen.warten = 0.5; s.grenzen.frist = 1; s.grenzen.nachlauf = 0.5
    s.grenzen.takt = 0.1; s.grenzen.ruhe = 0.05; s.grenzen.nochmal = 0.3
    return s
}
/// In app/pruefe.sh die Einstellungen des Prüfprogramms; pruefe-schueler.sh gibt jedem Teil eigene.
let pruefablage = ProcessInfo.processInfo.environment["PRUEF_ABLAGE"].flatMap { UserDefaults(suiteName: $0) } ?? .standard

@MainActor func spaetestens(_ s: Double, _ f: () -> Bool) async -> Bool {
    let ab = Date()
    while !f() { if Date().timeIntervalSince(ab) > s { return false }; await warte(0.02) }
    return true
}

/// Eine WebView, die nie gezeigt wird, mit der Brücke zum Server.
@MainActor final class WebBuehne: NSObject, WKScriptMessageHandlerWithReply {
    let srv: Schuelerserver, v: WKWebView, w: NSWindow
    init(_ srv: Schuelerserver, _ datei: URL) {
        self.srv = srv
        let c = WKWebViewConfiguration()
        c.websiteDataStore = .nonPersistent()
        c.preferences.inactiveSchedulingPolicy = .none
        v = WKWebView(frame: NSRect(x: 0, y: 0, width: 640, height: 360), configuration: c)
        w = NSWindow(contentRect: v.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false
        w.contentView = v
        super.init()
        c.userContentController.addScriptMessageHandler(self, contentWorld: .page, name: "typstageApp")
        v.loadFileURL(datei, allowingReadAccessTo: datei.deletingLastPathComponent())
    }
    func userContentController(_ u: WKUserContentController, didReceive m: WKScriptMessage, replyHandler antwort: @escaping (Any?, String?) -> Void) {
        guard let o = m.body as? [String: Any], o["tu"] as? String == "sammeln" else { return antwort(nil, "form") }
        srv.sammeln(o, deck: "/a/web.html", an: { [weak v] art, d in
            v?.callAsyncJavaScript("return typstage.app.nimm(art, d)", arguments: ["art": art, "d": d], in: nil, in: .page) { _ in }
        }) { antwort($0, nil) }
    }
    func ruf(_ t: String, _ a: [String: Any] = [:]) async -> String {
        await withCheckedContinuation { k in
            v.callAsyncJavaScript("return String(await (\(t)))", arguments: a, in: nil, in: .page) { k.resume(returning: (try? $0.get()) as? String ?? "FEHLER") }
        }
    }
    func beginne() async -> (UInt16, String) {
        for _ in 0..<200 { if await ruf("typeof beginne") == "function" { break }; await warte(0.05) }
        let t = await ruf("beginne(plan, seit)", ["plan": pruefplan(), "seit": ISO8601DateFormatter().string(from: Date())])
        let o = (try? JSONSerialization.jsonObject(with: Data(t.utf8))) as? [String: Any] ?? [:]
        return ((o["adressen"] as? [String])?.first.flatMap { UInt16($0.split(separator: ":").last!) } ?? 0, o["code"] as? String ?? "")
    }
}
let pruefbuehne = URL(fileURLWithPath: ProcessInfo.processInfo.environment["PRUEF_BUEHNE"] ?? "/buehne.html")

// MARK: 1 und 2, mit WebView

@MainActor func schueler1() async {
    let srv = pruefserver()
    srv.grenzen.neueGeraete = 100; srv.grenzen.jeAdresse = 60   // 30 iPads hinter 127.0.0.1
    srv.grenzen.abstand = 0.2; srv.grenzen.warten = 3
    let b = WebBuehne(srv, pruefbuehne)
    let (p, code) = await b.beginne()
    pruefe(p != 0 && code.count == 6, "1 geöffnet über die Brücke", "\(p)")
    let c = URLSessionConfiguration.ephemeral
    c.httpMaximumConnectionsPerHost = 60; c.timeoutIntervalForRequest = 6
    let netz = URLSession(configuration: c)
    @Sendable func schick(_ ger: String, _ weg: String, _ o: [String: Any]?) async -> (Int, String) {
        var r = URLRequest(url: URL(string: "http://127.0.0.1:\(p)/\(code)/\(weg)")!, cachePolicy: .reloadIgnoringLocalCacheData)
        r.setValue(ger, forHTTPHeaderField: "X-Geraet")
        if let o { r.httpMethod = "POST"; r.httpBody = try! JSONSerialization.data(withJSONObject: o); r.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        guard let (d, a) = try? await netz.data(for: r) else { return (0, "") }
        return ((a as! HTTPURLResponse).statusCode, String(decoding: d, as: UTF8.self))
    }
    var ms: [Double] = [], nochmal = 0
    let neu = Task { await warte(0.9); b.v.reload(); return true }
    await withTaskGroup(of: ([Double], Int).self) { t in
        for i in 1...30 { t.addTask {
            let ger = Ger.kennung(); var ms: [Double] = [], nochmal = 0
            await warte(.random(in: 0...0.3))
            for n in 1...5 {
                _ = await schick(ger, "stand", nil)
                let ab = Date()
                while true {
                    let r = await schick(ger, "abgabe", ["id": ger + "-1", "n": n, "g": i, "roh": ["1": "\(i)", "2": "\(n)"]])
                    if r.0 == 200 { break }
                    nochmal += 1
                    if nochmal > 60 { return (ms, nochmal) }
                    await warte(0.15)
                }
                ms.append(Date().timeIntervalSince(ab) * 1000)
                await warte(.random(in: 0.22...0.4))
            }
            return (ms, nochmal)
        } }
        for await (m, w) in t { ms += m; nochmal += w }
    }
    pruefe(await neu.value, "1 dabei die Bühne neu geladen")
    ms.sort()
    pruefe(ms.count == 150, "1 alle 150 Abgaben angekommen", "\(ms.count), wiederholt \(nochmal)")
    let p95 = ms.isEmpty ? 9999 : ms[Int(Double(ms.count) * 0.95)]
    pruefe(p95 < 1000, "1 p95 unter 1 s", String(format: "Median %.0f, p95 %.0f, längste %.0f ms", ms.isEmpty ? 0 : ms[ms.count / 2], p95, ms.last ?? 0))
    pruefe(await b.ruf("Object.keys(A.e).length") == "30", "1 genau 30 Einträge")
    pruefe(await b.ruf("Object.keys(A.e).every(function(e){return A.e[e].roh['2']==='5'&&A.e[e].ab[1]===5&&A.e[e].roh['1']===e.slice(2)})") == "true", "1 überall die letzte Fassung")
    pruefe(await b.ruf("new Set(Object.keys(A.e).map(function(e){return A.e[e].nr})).size") == "30", "1 keine laufende Nummer doppelt")
    srv.beende()
}

@MainActor func schueler2() async {
    let srv = pruefserver()
    let b = WebBuehne(srv, pruefbuehne)
    let (p, code) = await b.beginne()
    let g = Ger(Ger.kennung(), p, code)
    let erste = Task.detached { await warte(0.2); return await g.gib(1, 1, 3) }
    await Task.yield()
    // Ein Stück warten, das den Hauptthread nicht hergibt, wie ein offener Dialog.
    DispatchQueue.main.async { Thread.sleep(forTimeInterval: 1.6) }
    let a = await erste.value
    pruefe(a.st == 202, "2 Bühne blockiert: 202", "\(a.kurz) nach \(Int(a.ms)) ms")
    await warte(1)
    let z = await g.gib(1, 1, 3)
    pruefe(z.st == 200 && z.o["da"] as? Bool == true, "2 Wiederholung: angekommen", z.kurz)
    let e = await b.ruf("Object.keys(A.e).length + ',' + A.nr")
    pruefe(e == "1,1", "2 ein Eintrag", e)
    srv.beende()
}

// MARK: 3 und 5, was nicht hineindarf

@MainActor func schueler3() async {
    let b = PruefBuehne()
    await b.oeffne()
    let g = Ger(b), id = g.ger + "-1"
    let gut: [String: Any] = ["id": id, "n": 1, "g": 3, "roh": ["1": "12", "2": "3"]]
    func mit(_ k: String, _ w: Any?) -> [String: Any] { var o = gut; o[k] = w; return o }
    func wert(_ w: Any) -> [String: Any] { mit("roh", ["1": w, "2": "3"]) }
    let faelle: [(String, Any, Int, String)] = [
        ("Text", wert("<b>"), 422, "zahl"), ("arabische Ziffer", wert("٣"), 422, "zahl"), ("Formel", wert("=1"), 422, "zahl"),
        ("Exponent", wert("1e3"), 422, "zahl"), ("Leerzeichen", wert(" 1"), 422, "zahl"), ("Zeilenende", wert("1\n"), 422, "zahl"),
        ("leer", wert(""), 422, "zahl"), ("inf", wert("inf"), 422, "zahl"), ("sehr lang", wert(String(repeating: "1", count: 40)), 422, "zahl"),
        ("Komma bei Ganzzahl", wert("1,5"), 422, "ganz"), ("zu klein", wert("-1"), 422, "klein"), ("zu groß", wert("81"), 422, "gross"),
        ("Zahl statt Text", wert(12), 400, "form"), ("unbekanntes Feld", mit("roh", ["1": "1", "2": "1", "3": "1"]), 400, "form"),
        ("fehlendes Feld", mit("roh", ["1": "1"]), 400, "form"), ("unbekannter Schlüssel", mit("name", "Anna"), 400, "form"),
        ("fremde id", mit("id", "aaaaaaaa-1"), 400, "form"), ("id 41", mit("id", g.ger + "-41"), 400, "form"),
        ("id 01", mit("id", g.ger + "-01"), 400, "form"), ("n = 0", mit("n", 0), 400, "form"), ("n = 1000", mit("n", 1000), 400, "form"),
        ("n = wahr", mit("n", true), 400, "form"), ("Gruppe 31", mit("g", 31), 400, "gruppe"), ("Gruppe 0", mit("g", 0), 400, "gruppe"),
        ("Gruppe wahr", mit("g", true), 400, "gruppe"), ("ohne Gruppe", mit("g", nil), 400, "gruppe"), ("kein JSON", "{", 400, "form"),
        ("Liste", "[1]", 400, "form"), ("2 KB", String(repeating: "x", count: 2048), 413, "lang"),
    ]
    for (name, o, st, grund) in faelle {
        let a = await g.post(o)
        pruefe(a.st == st && a.grund == grund, "3 \(name): \(st) \(grund)", a.kurz)
    }
    let tp = await g.post(gut, typ: "text/plain")
    pruefe(tp.st == 400, "3 text/plain: 400", tp.kurz)
    let k = "POST /\(b.code)/abgabe HTTP/1.1\r\nContent-Type: application/json\r\nX-Geraet: \(g.ger)\r\n"
    for (name, t, st) in [
        ("chunked", k + "Transfer-Encoding: chunked\r\n\r\n", 400), ("negative Länge", k + "Content-Length: -5\r\n\r\n", 400),
        ("Länge mit Plus", k + "Content-Length: +5\r\n\r\n12345", 400), ("riesige Länge", k + "Content-Length: 99999999999999999999\r\n\r\n", 413),
        ("zwei Längen", k + "Content-Length: 1\r\nContent-Length: 2\r\n\r\n12", 400), ("Kopf 9 KB", "GET / HTTP/1.1\r\nX: " + String(repeating: "y", count: 9000) + "\r\n\r\n", 431),
        ("Weg nur ?", "GET ? HTTP/1.1\r\n\r\n", 400), ("kein HTTP", "hallo\r\n\r\n", 400), ("PUT", "PUT /\(b.code)/stand HTTP/1.1\r\nX-Geraet: \(g.ger)\r\n\r\n", 405),
        ("stand ohne Kennung", "GET /\(b.code)/stand HTTP/1.1\r\n\r\n", 400), ("falscher Code", "GET /AAAAAA/stand HTTP/1.1\r\nX-Geraet: \(g.ger)\r\n\r\n", 410),
    ] {
        let a = await roh(b.port, t)
        pruefe(a.st == st, "3 \(name): \(st)", a.kurz)
    }
    let s = await g.stand()
    pruefe(b.kam.isEmpty && s.o["meine"] as? [Int] == [] && s.o["vergeben"] as? [Int] == [], "3 die Bühne erfährt nichts, keine Nummer belegt", "\(b.kam.count)")
    pruefe(s.st == 200 && !s.text.contains("PRUEFWORT"), "3 stand enthält nur Vorgesehenes")
    pruefe(Set(s.o.keys) == ["titel", "sprache", "komma", "felder", "gruppen", "mehrfach", "gesamt", "vergeben", "meine", "geloest", "geleert", "da"], "3 stand hat genau die Schlüssel aus dem Plan, geloest und geleert")
    var gleich = true
    for _ in 0..<20 { gleich = await g.stand().text == s.text && gleich }
    pruefe(gleich, "3 stand sieht jedes Mal gleich aus, auch in der Reihenfolge")
    let kopf = s.kopf.lowercased()
    pruefe(["cache-control: no-store", "nosniff", "referrer-policy: no-referrer", "default-src 'none'", "frame-ancestors 'none'", "connection: close"].allSatisfy(kopf.contains)
        && !["access-control", "set-cookie", "\r\nserver:"].contains(where: kopf.contains), "3 Kopfzeilen")
    let a = await g.post(gut)
    pruefe(a.st == 200 && b.kam.count == 1, "3 danach geht das Richtige", a.kurz)
    let f = await g.post(mit("g", 4))
    pruefe(f.st == 400, "3 gleiche id, andere Gruppe: 400", f.kurz)
    let v = Sammelplan(pruefplan(gruppen: 31)) == nil && Sammelplan(pruefplan(gruppen: nil)) == nil && Sammelplan(pruefplan(gruppen: nil, mehrfach: true)) != nil
    pruefe(v, "3 der Plan selbst wird geprüft")
    b.srv.beende()
}

@MainActor func schueler5() async {
    let b = PruefBuehne()
    await b.oeffne()
    for w in ["/abcdefghjk/", "/abcdefghjk/hub.json", "/abcdefghjk/deck.html", "/hub.json", "/deck.html", "/../deck.html", "/\(b.code)/../../etc/hosts",
              "/\(b.code)/%2e%2e/%2e%2e/etc/hosts", "/\(b.code)/deck.html", "//etc/hosts", "/etc/hosts", "http://127.0.0.1/etc/hosts"] {
        let a = await roh(b.port, "GET \(w) HTTP/1.1\r\nHost: x\r\n\r\n")
        pruefe((400...499).contains(a.st) || (a.st == 200 && a.text == "<!doctype html><title>Seite</title>"), "5 \(w.replacingOccurrences(of: b.code, with: "CODE"))", a.kurz)
    }
    let ws = await roh(b.port, "GET /\(b.code)/stand HTTP/1.1\r\nHost: x\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Version: 13\r\nSec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==\r\n\r\n")
    pruefe((400...499).contains(ws.st) && !ws.kopf.contains("Upgrade"), "5 kein WebSocket", ws.kurz)
    b.srv.beende()
}

// MARK: 4, Störer und Zuordnung

@MainActor func schueler4() async {
    // a: erfundene Kennungen
    do {
        let b = PruefBuehne { $0.neueGeraete = 10 }
        await b.oeffne()
        for _ in 0..<200 { _ = await Ger(b).stand() }
        let g = Ger(b), a = await g.waehle(1), z = await g.gib(1, 1, 1)
        pruefe(a.st == 200 && z.st == 200, "4a nach 200 erfundenen Kennungen kommt ein ehrliches Gerät hinein", "\(a.kurz), \(z.kurz)")
        var st: [String] = []
        for i in 2...12 { st.append(await Ger(b).waehle(i).kurz) }
        pruefe(st.filter { $0 == "200" }.count == 9 && st.last == "429 rasch", "4a höchstens 10 neue in 10 s", st.last ?? "")
        b.uhr.stelle(11)
        pruefe(await Ger(b).waehle(12).st == 200, "4a danach wieder")
        for i in 13...30 { b.uhr.stelle(2); _ = await Ger(b).waehle(i) }
        b.srv.beende()
    }
    do {
        let b = PruefBuehne()
        await b.oeffne(plan: pruefplan(gruppen: nil, mehrfach: true))
        var st: [String] = []
        for _ in 1...41 { st.append(await Ger(b).gib(1, 1, nil).kurz) }
        pruefe(st.prefix(40).allSatisfy { $0 == "200" } && st[40] == "429 voll", "4a höchstens 40 Geräte je Adresse", st[40])
        b.srv.beende()
    }
    // b: eines will alle
    do {
        let b = PruefBuehne()
        await b.oeffne()
        let g = Ger(b), h = Ger(b)
        var gruende = Set<String>()
        for i in 1...30 { let a = await g.gib(i, 1, i); if a.st != 200 { gruende.insert(a.kurz) } }
        let hat = await g.zahlen("meine")
        pruefe(hat == [1, 2] && gruende == ["409 zuviele"], "4b ein Gerät hält höchstens zwei Gruppen", "\(hat) \(gruende)")
        await b.tu("loese", ["g": 1])
        let w = await g.waehle(1), n = await g.gib(1, 2, 1)
        pruefe(w.kurz == "409 vergeben" && n.kurz == "409 vergeben", "4b die gelöste Nummer bekommt es nicht wieder", "\(w.kurz), \(n.kurz)")
        let (gv, gl, hl) = (await g.zahlen("vergeben"), await g.zahlen("geloest"), await h.zahlen("geloest"))
        pruefe(gv == [1] && gl == [1] && hl == [], "4b und sieht sie als vergeben und gelöst, andere nicht", "\(gv) \(gl) \(hl)")
        pruefe(await h.waehle(1).st == 200, "4b ein anderes bekommt sie ohne Frage")
        // Nur eine ohne Wert
        let k = Ger(b)
        _ = await k.waehle(5); _ = await k.waehle(6)
        pruefe(await k.zahlen("meine") == [6], "4b beim Wechseln wird die leere frei")
        await b.tu("plan", ["weitergeben": true])
        var alle = true
        for i in 10...14 { alle = await k.gib(i, 1, i).st == 200 && alle }
        pruefe(alle, "4b mit „Weitergeben erlauben“ gehen mehr")
        await b.tu("plan", ["heute": 12])
        let s = await k.stand()
        pruefe((s.o["gruppen"] as? [String])?.count == 12 && s.o["meine"] as? [Int] == [10, 11, 12], "4b „Gruppen heute“ gilt sofort", "\(s.o["meine"] as? [Int] ?? [])")
        pruefe(await k.waehle(13).kurz == "400 gruppe", "4b eine Nummer darüber gibt es nicht")
        b.srv.beende()
    }
    // c: Nummer wählen, lange still, dann abgeben
    do {
        let b = PruefBuehne()
        await b.oeffne(voll: [9])
        let g = Ger(b), h = Ger(b)
        _ = await g.waehle(3)
        b.uhr.stelle(300); await warte(0.3)
        pruefe(await h.zahlen("vergeben") == [3], "4c nach 5 min Stille bleibt die Nummer vergeben")
        let a = await h.waehle(3)
        pruefe(a.kurz == "409 gefragt", "4c ein zweites Gerät wird gefragt", a.kurz)
        pruefe(await g.gib(1, 1, 3).st == 200, "4c die späte Abgabe klappt")
        let v = await h.waehle(3, ja: true), n = await h.gib(1, 1, 3)
        pruefe(v.kurz == "409 vergeben" && n.kurz == "409 vergeben" && b.kam.count == 1, "4c mit Wert wechselt die Nummer nicht", "\(v.kurz), \(n.kurz)")
        _ = await g.waehle(4)
        pruefe(await h.waehle(4, ja: true).st == 200, "4c ohne Wert geht sie nach „Ja“ über")
        let (gm, hm, gv) = (await g.zahlen("meine"), await h.zahlen("meine"), await g.zahlen("vergeben"))
        pruefe(gm == [3] && hm == [4] && gv == [4], "4c und das erste erfährt es", "\(gm) \(hm)")
        pruefe(await h.waehle(9).kurz == "409 belegt", "4c Gruppe mit Werten von früher: belegt")
        await b.tu("plan", ["voll": [Int]()])
        pruefe(await h.waehle(9).st == 200, "4c nach dem Leeren frei")
        // Fassungen und Ablehnung
        b.grund = "gesperrt"
        pruefe(await g.gib(1, 2, 3).kurz == "409 gesperrt", "4c die Bühne lehnt ab: gesperrt")
        b.grund = nil
        let da = await g.stand().o["da"] as? [String: Int]
        pruefe(da == [g.ger + "-1": 1], "4c die vorige Fassung gilt weiter")
        _ = await g.gib(1, 3, 3)
        pruefe(await g.gib(1, 2, 3).kurz == "409 alt", "4c ältere Fassung: alt")
        // Geleert
        let vorher = b.kam.count
        await b.tu("plan", ["bekannt": [[String: Any]](), "geleert": [["id": g.ger + "-1", "n": 3]]])
        pruefe(await g.stand().o["geleert"] as? [String: Int] == [g.ger + "-1": 3], "4c stand nennt das Geleerte")
        let (dd, m) = (await g.stand().o["da"] as? [String: Int], await g.zahlen("meine"))
        pruefe(dd == [:] && m == [3], "4c alle Werte geleert: Fassung weg, Nummer bleibt")
        _ = await g.gib(1, 3, 3)
        pruefe(b.kam.count == vorher, "4c eine Wiederholung bringt Geleertes nicht zurück")
        pruefe(await g.gib(1, 4, 3).st == 200 && b.kam.count == vorher + 1, "4c eine neue Abgabe schon")
        // Die Bühne fällt auf eine ältere Fassung zurück, weil sie vor dem Sichern abstürzte.
        _ = await g.gib(1, 5, 3, "22")
        await b.tu("plan", ["bekannt": [["id": g.ger + "-1", "n": 4, "ger": g.ger, "g": 3]]])
        let zurueck = await g.stand().o["da"] as? [String: Int], davor = b.kam.count
        pruefe(zurueck == [g.ger + "-1": 4], "4c ältere Fassung auf der Bühne: stand sagt es", "\(zurueck ?? [:])")
        let nochmal = await g.gib(1, 5, 3, "22")
        pruefe(nochmal.st == 200 && b.kam.count == davor + 1, "4c und dieselbe Sendung kommt noch einmal zur Bühne", "\(nochmal.kurz), \(b.kam.count - davor)")
        // Sie verlor sie ganz: keine Rede von „angekommen“, und dieselbe Sendung kommt durch.
        await b.tu("plan", ["bekannt": [[String: Any]](), "geleert": [[String: Any]]()])
        let ohne = await g.stand().o["da"] as? [String: Int], v0 = b.kam.count, fremd = await h.waehle(3, ja: true)
        pruefe(ohne == [:] && fremd.st == 409, "4c verloren, nicht geleert: nicht mehr „da“, die Gruppe bleibt geschützt", "\(ohne ?? [:]) \(fremd.kurz)")
        let wieder = await g.gib(1, 5, 3, "22")
        pruefe(wieder.st == 200 && b.kam.count == v0 + 1, "4c und dieselbe Fassung kommt wieder an", wieder.kurz)
        // Zwei Tabs zählen beide auf dieselbe Fassung.
        let anders = await g.gib(1, 5, 3, "33"), selbe = await g.gib(1, 5, 3, "22")
        pruefe(anders.kurz == "409 alt" && anders.o["n"] as? Int == 5 && selbe.st == 200, "4c gleiche Fassung mit anderen Werten: alt", "\(anders.kurz), \(selbe.kurz)")
        b.srv.grenzen.abstand = 1
        _ = await g.gib(1, 6, 3)
        pruefe(await g.gib(1, 7, 3).kurz == "429 rasch", "4c eine neue je Sekunde")
        b.srv.beende()
    }
    // c: eine Adresse nimmt anderen reihenweise die Nummern
    do {
        let b = PruefBuehne()
        await b.oeffne()
        for i in 1...7 { _ = await Ger(b).waehle(i) }
        var st: [String] = []
        for i in 1...7 { st.append(await Ger(b).waehle(i, ja: true).kurz) }
        pruefe(st.filter { $0 == "200" }.count == 3 && st.last == "429 rasch", "4c höchstens 3 Übernahmen je Minute und Adresse", st.joined(separator: ", "))
        b.uhr.stelle(61)
        pruefe(await Ger(b).waehle(7, ja: true).st == 200, "4c danach wieder")
        b.srv.beende()
    }
    // c: beendet, während die Bühne lud; sie will von selbst weitermachen
    do {
        let b = PruefBuehne(), seit = ISO8601DateFormatter().string(from: Date())
        await b.oeffne(seit: seit)
        b.srv.beende(deck: b.deck)
        let r = await b.oeffne(seit: seit, wieder: true)
        pruefe(r["fehler"] as? String == "zu", "4c Beendetes geht nicht von selbst wieder auf", "\(r)")
        let q = await b.oeffne(seit: seit)
        pruefe(q["ok"] as? Bool == true, "4c auf Knopfdruck schon")
        b.srv.beende()
    }
    // d: neuer Code
    do {
        let b = PruefBuehne()
        await b.oeffne()
        let g = Ger(b), (alt, lauf) = (b.code, b.r["lauf"] as? String)
        _ = await g.gib(1, 1, 3)
        b.r = await b.tu("neuercode")
        pruefe(b.code != alt && b.code.count == 6 && b.r["lauf"] as? String != lauf, "4d neuer Code und neuer Lauf")
        pruefe(await g.stand().kurz == "410 zu", "4d der alte gilt nicht mehr")
        let h = Ger(b)
        pruefe(await h.waehle(3).st == 200, "4d Gruppe mit Wert ist wieder wählbar")
        pruefe(b.kam.count == 1 && b.r["ok"] as? Bool == true, "4d die Bühne behält ihren Wert")
        b.srv.beende()
    }
    // e: Listener fällt aus; Fenster zu, während eine Abgabe wartet
    do {
        let b = PruefBuehne { $0.warten = 3 }
        var antworten = 0
        let o: [String: Any] = ["was": "oeffne", "id": "wurf", "k": "7a", "seit": ISO8601DateFormatter().string(from: Date()), "plan": pruefplan()]
        b.srv.sammeln(o, deck: b.deck, an: { _, _ in }) { b.r = $0; antworten += 1 }
        _ = await spaetestens(3) { antworten > 0 }
        let g = Ger(b)
        pruefe(await g.waehle(3).st == 200, "4e offen")
        b.srv.pruefAusfall(); b.srv.pruefAusfall()
        var weg = false, wieder = false
        for _ in 0..<60 {
            let st = await g.stand().st
            if st == 0 { weg = true } else if weg { wieder = st == 200; break }
            await warte(0.05)
        }
        pruefe(weg && wieder && antworten == 1, "4e nach einem Ausfall wieder da, eine Antwort", "\(antworten)")
        pruefe(await g.zahlen("meine") == [3], "4e die Zuordnung bleibt")
        b.antwortet = false
        let wartet = Task { await g.gib(1, 1, 3) }
        await warte(0.3)
        b.srv.beende(deck: b.deck)
        let a = await wartet.value
        pruefe(a.kurz == "410 zu" && a.ms < 1500, "4e Fenster zu: die wartende Abgabe hört es sofort", "\(a.kurz) nach \(Int(a.ms)) ms")
    }
    // e: die Bühne lädt neu, während der Listener weg ist und kein Port frei wird
    do {
        let b = PruefBuehne(), seit = ISO8601DateFormatter().string(from: Date())
        await b.oeffne(seit: seit)
        let ports = b.srv.ports
        b.srv.q.sync { b.srv.ports = [] }
        b.srv.pruefAusfall()
        let fremd = besetze(ports[0], daneben: true)
        let r = await b.oeffne(seit: seit)
        pruefe(r["ok"] as? Bool == true && r["adressen"] as? [String] == [] && r["qr"] is NSNull && r["warnung"] as? String == "port",
               "4e Neuladen ohne Port: keine Adresse „:0“, Warnung", "\(r["adressen"] ?? "-") \(r["warnung"] ?? "-")")
        close(fremd)
        _ = await spaetestens(3) { b.lagen.last?["adressen"] as? [String] == ["127.0.0.1:\(ports[0])"] }
        pruefe(b.lagen.last?["adressen"] as? [String] == ["127.0.0.1:\(ports[0])"], "4e danach nennt die Lage ihn wieder")
        b.srv.beende()
    }
    // e: zwei Fassungen warten, die Bühne lädt neu
    do {
        let b = PruefBuehne { $0.warten = 3 }, seit = ISO8601DateFormatter().string(from: Date())
        await b.oeffne(seit: seit)
        let g = Ger(b)
        b.antwortet = false
        let eins = Task { await g.gib(1, 1, 3, "11") }
        _ = await spaetestens(2) { b.kam.count == 1 }
        let zwei = Task { await g.gib(1, 2, 3, "22") }
        _ = await spaetestens(2) { b.kam.count == 2 }
        b.kam = []; b.antwortet = true
        await b.oeffne(seit: seit)
        let z = await zwei.value
        pruefe(z.st == 200 && b.kam.compactMap { $0["n"] as? Int } == [2], "4e nachgereicht wird nur die neueste Fassung", "\(b.kam.compactMap { $0["n"] as? Int })")
        _ = await eins.value
        b.srv.beende()
    }
    // 4: acht Adressen mit je acht stummen Verbindungen
    do {
        let b = PruefBuehne { $0.frist = 6; $0.warten = 5 }, ab = freierBlock(72)
        b.srv.herkunft = { e in
            guard case .hostPort(_, let p) = e, p.rawValue >= ab[0], p.rawValue <= ab[71] else { return "ehrlich" }
            return "stumm\((p.rawValue - ab[0]) / 8)"
        }
        await b.oeffne()
        // Sieben von einer Adresse: mehr, als den Störern je Adresse bleibt. Nur „fertig“ schützt sie.
        let g = (1...7).map { _ in Ger(b) }, p = b.port
        b.antwortet = false
        let warten = g.enumerated().map { i, g in Task { await g.gib(1, 1, i + 1) } }
        _ = await spaetestens(2) { b.kam.count == 7 }
        let s = await withCheckedContinuation { k in netzfaeden.async { k.resume(returning: ab.map { let s = verbinde(p, von: $0); _ = send(s, "GET", 3, 0); return s }) } }
        await warte(0.3)
        var st: [String] = []
        for _ in 0..<10 { st.append(await Ger(b).stand().kurz) }
        pruefe(st.allSatisfy { $0 == "200" }, "4 neun Adressen mit je acht stummen Verbindungen sperren niemanden aus", "\(st.filter { $0 == "200" }.count) von 10")
        let offen = s.filter { $0 >= 0 && !istZu($0) }.count
        pruefe(offen <= 53 && offen > 35, "4 dabei bleibt es bei der Gesamtgrenze", "\(offen)")
        for g in g { await b.tu("quittung", ["id": g.ger + "-1", "n": 1]) }
        var an: [String] = []
        for w in warten { an.append(await w.value.kurz) }
        pruefe(an.allSatisfy { $0 == "200" }, "4 wartende Abgaben werden nicht verdrängt", an.joined(separator: " "))
        s.forEach { if $0 >= 0 { close($0) } }
        b.srv.beende()
    }
    // 4: stumme Verbindungen
    do {
        let b = PruefBuehne()
        await b.oeffne()
        let web = WebBuehne(b.srv, pruefbuehne)
        for _ in 0..<100 { if await web.ruf("typstage.current") == "3" { break }; await warte(0.05) }
        let p = b.port
        let s = await withCheckedContinuation { k in netzfaeden.async { k.resume(returning: (0..<200).map { _ in verbinde(p) }) } }
        // Gleich gezählt, nicht erst nach den Rufen an die Bühne: Auf einem langsamen
        // Rechner ist die Frist der stummen dann schon um.
        var offen = 200
        for _ in 0..<40 { offen = s.filter { $0 >= 0 && !istZu($0) }.count; if offen <= 8 { break }; await warte(0.02) }
        var laengste = 0.0
        for _ in 0..<10 { let ab = Date(); _ = await web.ruf("typstage.current"); laengste = max(laengste, Date().timeIntervalSince(ab)); await warte(0.03) }
        pruefe(offen <= 8 && offen > 0, "4 von 200 stummen Verbindungen bleiben höchstens 8", "\(offen)")
        pruefe(laengste < 0.2, "4 die Bühne antwortet dabei", String(format: "%.0f ms", laengste * 1000))
        await warte(1.2)
        let a = await roh(p, "GET / HTTP/1.1\r\n\r\n")
        pruefe(a.st == 200, "4 nach der Frist kommt die Seite wieder", a.kurz)
        s.forEach { if $0 >= 0 { close($0) } }
        let l = await roh(p, "GET / HT", frist: 4)
        pruefe(l.st == -1 && l.ms < 2500, "4 ein halber Kopf wird getrennt", "\(Int(l.ms)) ms")
        b.srv.beende()
    }
}

// MARK: 6, 7, 8

func liesQR(_ o: [String: Any]) -> String {
    guard let q = o["qr"] as? [String: Any], let n = q["n"] as? Int, let bits = q["bits"] as? String, bits.count == n * n else { return "-" }
    let rand = 3, m = (n + 2 * rand) * 4, z = Array(bits)
    var px = [UInt8](repeating: 255, count: m * m)
    for y in 0..<n { for x in 0..<n where z[y * n + x] == "1" { for j in 0..<4 { for i in 0..<4 { px[((y + rand) * 4 + j) * m + (x + rand) * 4 + i] = 0 } } } }
    let c = CGImage(width: m, height: m, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: m, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: [],
                    provider: CGDataProvider(data: Data(px) as CFData)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
    let d = CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh])
    return (d?.features(in: CIImage(cgImage: c)).first as? CIQRCodeFeature)?.messageString ?? "-"
}

@MainActor func schueler6() async {
    for (name, ueberall) in [("nur 127.0.0.1", false), ("überall", true)] {
        let b = PruefBuehne(), soll = b.srv.ports[1]
        let s = besetze(b.srv.ports[0], ueberall: ueberall)
        await b.oeffne()
        pruefe(b.port == soll, "6 Port von fremdem Programm belegt (\(name)): der nächste", "\(Int(b.port) - Int(soll) + 1)")
        let q = liesQR(b.r)
        pruefe(q == "http://127.0.0.1:\(soll)/\(b.code)", "6 der QR-Code nennt genau ihn")
        pruefe(await Ger(b).stand().st == 200, "6 und dort antwortet der Server")
        close(s); b.srv.beende()
    }
    let b = PruefBuehne()
    let s = b.srv.ports.map { besetze($0) }
    pruefe(await b.oeffne()["fehler"] as? String == "port", "6 alle belegt: port")
    s.forEach { close($0) }
    b.srv.adressen = { [] }
    pruefe(await b.oeffne()["fehler"] as? String == "netz", "6 keine Adresse: netz")
    b.srv.adressen = { ["127.0.0.1", "127.0.0.2"] }
    await b.oeffne()
    let i = await b.tu("adresse", ["i": 1])
    pruefe(liesQR(i) == "http://127.0.0.2:\(b.port)/\(b.code)", "6 „andere Adresse“: der QR-Code folgt")
    let o = RemoteServer.ordne([("en5", "10.0.0.5"), ("bridge100", "192.168.2.1"), ("en0", "10.0.0.9"), ("en7", "169.254.1.1"), ("utun3", "10.9.9.9")], haupt: "en0")
    pruefe(o == ["10.0.0.9", "10.0.0.5", "192.168.2.1"], "6 Reihenfolge der Adressen", o.joined(separator: " "))
    let echt = RemoteServer.lanAdressen()
    pruefe(!echt.contains { $0.hasPrefix("169.254") || $0.hasPrefix("127.") }, "6 echte Adressen dieses Rechners", "\(echt.count)")
    b.srv.beende()
}

/// Läuft in einem eigenen Prozess, den `schueler7` hart beendet.
@MainActor func schuelerOpfer() async {
    let u = ProcessInfo.processInfo.environment
    let srv = pruefserver(seite: schuelerSeite)
    srv.ports = u["PRUEF_PORTS"]!.split(separator: ",").map { UInt16($0)! }
    let b = PruefBuehne(srv)
    await b.oeffne(seit: u["PRUEF_SEIT"]!)
    print("OPFER \(b.port) \(b.code) \(b.r["lauf"] as? String ?? "-")")
    await warte(60)
    exit(3)
}

/// Die echte Eingabeseite in einer WebView, die nur den Schülerserver kennt.
@MainActor final class Pruefseite {
    let v: WKWebView, w: NSWindow
    init(_ p: UInt16, _ code: String) {
        let c = WKWebViewConfiguration()
        c.websiteDataStore = .nonPersistent()
        c.preferences.inactiveSchedulingPolicy = .none
        v = WKWebView(frame: NSRect(x: 0, y: 0, width: 820, height: 1000), configuration: c)
        w = NSWindow(contentRect: v.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false
        w.contentView = v
        // Nie gezeigt gilt als verborgen, und dann fragt die Seite mit Absicht nicht nach.
        c.userContentController.addUserScript(WKUserScript(source: "Object.defineProperty(document,'hidden',{get:function(){return false}})", injectionTime: .atDocumentStart, forMainFrameOnly: true))
        v.load(URLRequest(url: URL(string: "http://127.0.0.1:\(p)/\(code)")!))
    }
    func js(_ t: String) async -> String {
        await withCheckedContinuation { k in v.evaluateJavaScript("String(\(t))") { r, _ in k.resume(returning: r as? String ?? "FEHLER") } }
    }
    func bis(_ s: Double, _ t: String) async -> Bool {
        let ab = Date()
        while await js(t) != "true" { if Date().timeIntervalSince(ab) > s { return false }; await warte(0.05) }
        return true
    }
    func lage() async -> String { await js("document.getElementById('lage').textContent") }
    func gib(_ a: String, _ b: String) async {
        _ = await js("(function(){var i=document.querySelectorAll('.feld input'),w=['\(a)','\(b)'];for(var k=0;k<2;k++){i[k].value=w[k];i[k].dispatchEvent(new Event('input',{bubbles:true}))}"
            + "document.querySelector('.fuss .haupt').click();return 1})()")
    }
}

@MainActor func schueler7() async {
    // Absturz: ein eigener Prozess, SIGKILL, dann derselbe Aufruf hier.
    do {
        let b = PruefBuehne(), seit = ISO8601DateFormatter().string(from: Date())
        let p = Process(), rohr = Pipe()
        p.executableURL = Bundle.main.executableURL
        p.environment = ProcessInfo.processInfo.environment.merging(["PRUEF_NUR": "opfer", "PRUEF_SEIT": seit,
            "PRUEF_PORTS": b.srv.ports.map(String.init).joined(separator: ",")]) { $1 }
        p.standardOutput = rohr
        try! p.run()
        var zeile = ""
        for await t in AsyncStream(String.self, { k in rohr.fileHandleForReading.readabilityHandler = { h in
            let d = h.availableData; if d.isEmpty { k.finish() } else { k.yield(String(decoding: d, as: UTF8.self)) } } }) {
            zeile += t; if zeile.contains("OPFER"), zeile.hasSuffix("\n") { break }
        }
        rohr.fileHandleForReading.readabilityHandler = nil
        let w = zeile.split(whereSeparator: \.isWhitespace).map(String.init)
        guard w.count == 4, let port = UInt16(w[1]) else { pruefe(false, "7 der andere Prozess öffnet", zeile); return }
        let g = Ger(Ger.kennung(), port, w[2]), h = Ger(Ger.kennung(), port, w[2])
        pruefe(await g.gib(1, 1, 3).st == 200, "7 eine Abgabe vor dem Absturz")
        let echt = !schuelerSeite.isEmpty, s = echt ? Pruefseite(port, w[2]) : nil
        if let s {
            pruefe(await s.bis(10, "document.querySelectorAll('.kacheln button').length===30"), "7 die echte Seite zeigt 30 Gruppen", await s.lage())
            _ = await s.js("document.querySelectorAll('.kacheln button')[4].click()")
            _ = await s.bis(5, "document.querySelectorAll('.feld input').length===2")
            await s.gib("40", "40")
            pruefe(await s.bis(5, "document.getElementById('lage').textContent.indexOf('Angekommen')>=0"), "7 ihre Abgabe kommt an", await s.lage())
        }
        kill(p.processIdentifier, SIGKILL); p.waitUntilExit()
        if let s {
            await s.gib("30", "50")
            pruefe(await s.bis(5, "document.getElementById('lage').textContent.indexOf('gemerkt')>=0"), "7 ohne Server: Werte gemerkt", await s.lage())
        }
        // Das Gerät versucht es weiter, wie die Seite.
        let zweite = Task { () -> (Bool, Bool) in
            var ohne = false
            for _ in 0..<100 { let a = await g.gib(1, 2, 3, "13"); if a.st == 200 { return (ohne, true) }; ohne = ohne || a.st == 0; await warte(0.1) }
            return (ohne, false)
        }
        await warte(0.4)
        let m = b.srv.ablage.dictionary(forKey: Schuelerserver.merker) ?? [:]
        pruefe(Set(m.keys) == ["lauf", "code", "port", "deck", "k", "id", "seit", "geloest", "alte"], "7 im Merker stehen keine Werte", m.keys.sorted().joined(separator: " "))
        let stumm = Ger.kennung(), sger = await s?.js("JSON.parse(localStorage.getItem('ts-s:\(w[2])')).ger") ?? Ger.kennung()
        await b.oeffne(seit: seit, bekannt: [(g.ger, 3), (stumm, 6), (sger, 5)].map { ["id": $0.0 + "-1", "n": 1, "ger": $0.0, "g": $0.1] })
        pruefe(b.code == w[2] && b.port == port && b.r["lauf"] as? String == w[3], "7 nach dem Absturz derselbe Code am selben Port")
        let (ohne, an) = await zweite.value
        pruefe(ohne && an, "7 das Gerät kommt von selbst wieder an")
        pruefe(await h.waehle(6, ja: true).kurz == "409 vergeben", "7 die Zuordnung ist wieder da, auch für ein stilles Gerät")
        if let s {
            pruefe(await s.bis(12, "document.getElementById('lage').textContent.indexOf('Angekommen')>=0"), "7 die Seite kommt von selbst auf Angekommen", await s.lage())
            pruefe(b.kam.contains { $0["g"] as? Int == 5 && $0["n"] as? Int == 2 && ($0["roh"] as? [String: String]) == ["1": "30", "2": "50"] }, "7 mit den neuen Werten")
        }
        await b.tu("loese", ["g": 3])
        let m2 = b.srv.ablage.dictionary(forKey: Schuelerserver.merker)?["geloest"] as? [String]
        pruefe(m2 == [g.ger + "/3"], "7 ein Lösen übersteht den nächsten Absturz")
        b.srv.grenzen.nachlauf = s == nil ? 0.5 : 8
        await b.tu("beende")
        if let s {
            pruefe(await s.bis(7, "document.getElementById('lage').textContent.toLowerCase().indexOf('geschlossen')>=0 && localStorage.length===0"), "7 nach dem Beenden liest sie „geschlossen“ und hat nichts behalten", await s.lage())
        }
        pruefe(b.srv.ablage.object(forKey: Schuelerserver.merker) == nil, "7 nach dem Beenden ist der Merker weg")
        // Passt etwas nicht, gibt es einen neuen Code.
        b.srv.ablage.set(m, forKey: Schuelerserver.merker)
        await b.oeffne("7b", seit: seit)
        pruefe(b.code.count == 6 && b.code != w[2], "7 andere Klasse: anderer Code")
        await b.tu("beende")
        b.srv.ablage.set(m, forKey: Schuelerserver.merker); b.uhr.stelle(7300)
        pruefe(await b.oeffne(seit: seit)["fehler"] as? String == "zeit", "7 nach 2 h nicht mehr")
    }
    // Bühne neu geladen
    do {
        let b = PruefBuehne(), seit = ISO8601DateFormatter().string(from: Date())
        await b.oeffne(seit: seit)
        let g = Ger(b), vor = b.r
        _ = await g.gib(1, 1, 3)
        _ = await spaetestens(1) { b.lagen.last?["da"] as? Int == 1 }
        await warte(0.3); b.lagen = []
        await b.oeffne(seit: seit, bekannt: [["id": g.ger + "-1", "n": 1, "ger": g.ger, "g": 3]])
        pruefe(b.code == vor["code"] as? String && b.r["lauf"] as? String == vor["lauf"] as? String, "7 Bühne neu geladen: derselbe Lauf")
        pruefe(await spaetestens(1) { b.lagen.last?["belegt"] as? [Int] == [3] && b.lagen.last?["da"] as? Int == 1 }, "7 und die Lage kommt noch einmal")
        b.srv.beende()
    }
    // Andere Adresse
    do {
        let b = PruefBuehne()
        await b.oeffne()
        let g = Ger(b), h = Ger(b)
        _ = await g.gib(1, 1, 3); _ = await h.waehle(4)
        func netz(_ a: [String]) { b.srv.q.async { b.srv.adressen = { a }; b.srv.netzGeaendert() } }
        netz([])
        pruefe(await spaetestens(2) { b.warnung == "netz" }, "7 WLAN weg: netz")
        netz(["127.0.0.1"])
        pruefe(await spaetestens(2) { b.warnung == "" }, "7 dieselbe Adresse zurück: kein Umzug")
        let k = Ger(b)
        pruefe(await k.waehle(4).kurz == "409 gefragt", "7 und die Nummern gelten weiter")
        netz(["127.0.0.2"])
        pruefe(await spaetestens(2) { b.warnung == "umzug" }, "7 neue Adresse: umzug", b.warnung)
        pruefe(liesQR(b.lagen.last!) == "http://127.0.0.2:\(b.port)/\(b.code)", "7 der QR-Code nennt sie")
        pruefe(b.lagen.last?["da"] as? Int == 0, "7 wer sich nicht mehr meldet, zählt nicht")
        let w = await k.waehle(3)
        pruefe(w.st == 200, "7 seine Nummer ist frei, auch mit Wert", w.kurz)
        pruefe(await spaetestens(1) { b.warnung == "" }, "7 mit dem ersten neuen Gerät endet der Hinweis")
        _ = await k.gib(1, 1, 3)
        let v = await g.zahlen("vergeben"), d = await g.stand().o["da"] as? [String: Int]
        pruefe(v == [3] && d == [:], "7 der neue Wert löst den alten ab", "\(v)")
        // Der Port wechselt
        let p = b.port, fremd = b.srv.ports[0]
        let s = besetze(fremd, daneben: true)
        b.srv.pruefAusfall()
        pruefe(await spaetestens(3) { (b.lagen.last?["adressen"] as? [String])?.first == "127.0.0.2:\(p + 1)" && b.warnung == "umzug" }, "7 Listener weg, Port vergeben: der nächste, umzug", s < 0 ? "nicht belegt" : "")
        close(s); b.srv.beende()
    }
    // Zwei Stunden
    do {
        let b = PruefBuehne()
        await b.oeffne()
        b.uhr.stelle(7100); await warte(0.3)
        let g = Ger(b)
        pruefe(await g.stand().st == 200, "7 kurz vor 2 h offen")
        b.uhr.stelle(101)
        pruefe(await spaetestens(2) { b.lagen.last?["zu"] as? String == "zeit" }, "7 nach 2 h beendet, und die Bühne erfährt es")
        pruefe(await g.stand().kurz == "410 zu", "7 die Geräte auch")
    }
    // Lage höchstens einmal je Takt
    do {
        let b = PruefBuehne { $0.takt = 0.5 }
        await b.oeffne(); b.lagen = []
        let ab = Date()
        for i in 1...20 { _ = await Ger(b).waehle(i) }
        _ = await spaetestens(2) { b.lagen.last?["da"] as? Int == 20 }
        let hoch = Int(Date().timeIntervalSince(ab) / 0.5) + 2
        pruefe(b.lagen.last?["da"] as? Int == 20 && b.lagen.count <= hoch, "7 die Lage kommt gebündelt", "\(b.lagen.count) für 20 Änderungen")
        b.srv.beende()
    }
}

@MainActor func schueler8() async {
    let srv = pruefserver()
    srv.grenzen.neueGeraete = 100
    let a = PruefBuehne(srv), seit = ISO8601DateFormatter().string(from: Date())
    await a.oeffne("7a", seit: seit)
    let g = Ger(a), port = a.port
    _ = await g.gib(1, 1, 3)
    // Beenden, während eine Abgabe wartet
    a.antwortet = false
    let wartet = Task { await g.gib(1, 2, 3) }
    await warte(0.2)
    await a.tu("beende")
    let w = await wartet.value
    pruefe(w.kurz == "410 zu", "8 beendet: was unterwegs war, ist zu", w.kurz)
    let (s, n) = (await g.stand(), await g.gib(1, 3, 3))
    pruefe(s.kurz == "410 zu" && n.kurz == "410 zu" && a.kam.count == 2, "8 danach nimmt er nichts mehr an", "\(s.kurz), \(n.kurz)")
    // Eine späte Quittung aus der Bühne bringt nichts mehr durcheinander.
    pruefe(await a.tu("quittung", ["id": g.ger + "-1", "n": 2])["ok"] as? Bool == false, "8 alte Quittung ohne Wirkung")
    await warte(1)
    pruefe(verbinde(port) == -1, "8 nach dem Nachlauf ist der Port zu")
    // Klassenwechsel: 7b öffnet, solange der Port noch nachläuft
    a.antwortet = true
    await a.oeffne("7a", seit: seit)
    let alt = Ger(g.ger, a.port, a.code), p7a = a.port
    await a.tu("beende"); a.kam = []
    await a.oeffne("7b", seit: seit)
    pruefe(a.port == p7a && a.code != alt.code, "8 Klassenwechsel: derselbe Port, neuer Code")
    let x = await alt.gib(1, 4, 3)
    pruefe(x.kurz == "410 zu" && a.kam.isEmpty, "8 nichts aus 7a landet in 7b", x.kurz)
    // Zweite Präsentation
    let b = PruefBuehne(srv, deck: "/b/anderes.html")
    await b.oeffne("8c", seit: seit)
    pruefe(await spaetestens(1) { a.lagen.last?["zu"] as? String == "ersetzt" }, "8 eine zweite Präsentation löst ab, die erste erfährt es")
    srv.beende(deck: a.deck)
    pruefe(await Ger(b).stand().st == 200, "8 Schließen der ersten stört die zweite nicht")
    srv.beende(deck: b.deck)
    pruefe(await Ger(b).stand().kurz == "410 zu", "8 Fenster zu: beendet")
    await warte(1)
    pruefe(verbinde(b.port) == -1, "8 und der Port ist zu")
}

let schuelerTeile: [(String, @MainActor () async -> Void)] = [
    ("1", schueler1), ("2", schueler2), ("3", schueler3), ("4", schueler4), ("5", schueler5), ("6", schueler6), ("7", schueler7), ("8", schueler8),
]
/// Für app/pruefe.sh: alles nacheinander.
@MainActor func schueler() async {
    for (_, f) in schuelerTeile { await f() }
}
