// Fortsetzung von main.swift: Pultserver, Nachreichen, Klassenablage, Brücke, PDF.
// Eigene Datei, damit QUELLEN=<älterer Stand> weiter baut; der kennt diese Teile nicht.

import AppKit
import Network
import PDFKit
import WebKit

let neueAbschnitte: [(String, @MainActor () async -> Void)] = [
    ("server", server), ("nachreichen", nachreichen), ("klasse", klasse), ("pdf", pdf), ("weg", weg),
]
let tmp = URL(fileURLWithPath: umgebung["PRUEF_TMP"]!, isDirectory: true)

/// Nichts landet im echten Papierkorb, in „Downloads“ oder in Application Support.
func umlenken() {
    let fm = FileManager.default, korb = tmp.appendingPathComponent("korb")
    Klassenablage.ausweichBasis = tmp.appendingPathComponent("ausweich")
    Klassenablage.papierkorb = { u in
        try? fm.createDirectory(at: korb, withIntermediateDirectories: true)
        let z = korb.appendingPathComponent(UUID().uuidString + " " + u.lastPathComponent)
        return (try? fm.moveItem(at: u, to: z)) != nil ? z : nil
    }
    PdfBauer.downloads = tmp.appendingPathComponent("downloads")
    try? fm.createDirectory(at: PdfBauer.downloads, withIntermediateDirectories: true)
}
func inhalt(_ u: URL) -> String { (try? String(contentsOf: u, encoding: .utf8)) ?? "-" }
func namen(_ u: URL) -> [String] { ((try? FileManager.default.contentsOfDirectory(atPath: u.path)) ?? []).sorted() }
func doc(_ t: String, ep: String = "aaaaaa", stand: String = "2026-12-22T09:41:00+01:00", mehr: String = "") -> String {
    "{\"v\":1,\"art\":\"typstage-klasse\",\"ep\":\"\(ep)\",\"stand\":\"\(stand)\",\"klasse\":{\"id\":\"7a\",\"name\":\"7A\"},\"titel\":\"\(t)\"\(mehr)}"
}
func kurz(_ r: Result<Void, AblageFehler>) -> String {
    switch r { case .success: return "ok"; case .failure(let f): return f.kennung }
}
func gelesen(_ r: Result<Gelesen, AblageFehler>) -> String {
    switch r {
    case .failure(let f): return f.kennung
    case .success(let g): return [g.text ?? "nil", g.zweit.map { "zweit " + $0 }, g.beiseite.map { _ in "beiseite" }].compactMap { $0 }.joined(separator: " | ")
    }
}

// MARK: Pultserver

/// Eine nackte Verbindung; `zu` ist die Zeit bis zum Ende, solange offen nil.
final class Draht {
    let c: NWConnection
    let ab = Date()
    var zu: Double?, kam = Data()
    init(_ port: UInt16, ws: Bool = false, sende: Data? = nil) {
        let p = NWParameters.tcp
        if ws { p.defaultProtocolStack.applicationProtocols.insert(NWProtocolWebSocket.Options(), at: 0) }
        c = ws ? NWConnection(to: .url(URL(string: "ws://127.0.0.1:\(port)/")!), using: p)
            : NWConnection(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port)!, using: p)
        c.stateUpdateHandler = { [weak self] st in
            guard let self else { return }
            switch st {
            case .ready: if let sende { self.schick(sende, ws) }
            case .failed, .cancelled: self.ende()
            default: break
            }
        }
        c.start(queue: .main)
        ws ? liesWS() : lies()
    }
    func liesWS() {
        c.receiveMessage { [weak self] d, _, _, e in
            guard let self else { return }
            if e != nil || d == nil { self.ende() } else { self.liesWS() }
        }
    }
    func ende() { if zu == nil { zu = Date().timeIntervalSince(ab) } }
    func schick(_ d: Data, _ ws: Bool) {
        let ctx = ws ? NWConnection.ContentContext(identifier: "x", metadata: [NWProtocolWebSocket.Metadata(opcode: .text)]) : .defaultMessage
        c.send(content: d, contentContext: ctx, isComplete: ws, completion: .contentProcessed { _ in })
    }
    func lies() {
        c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 20) { [weak self] d, _, fertig, e in
            guard let self else { return }
            if let d { self.kam += d }
            if e != nil || (fertig && d == nil) || d == nil { self.ende() } else { self.lies() }
        }
    }
}

@MainActor func server() async {
    let p = await oeffne("deck.html")
    let s = delegate.remote.entryURL(host: "127.0.0.1") ?? ""
    func code(_ n: String) async -> Int { await hol(s + n).0 }
    for n in ["bild.png", "noten.json", "material.pdf", "aufgabe-loesung.pdf", "%C3%BCbersicht%201.pdf", "werte.json"] {
        let r = await code(n)
        pruefe(r == 200, "\(n): das Deck nennt es, also 200", "\(r)")
    }
    for (n, was) in [("loesung.pdf", "nur als Ende eines anderen Namens genannt"), ("loesung.json", "nicht genannt"),
                     ("deck.klassen/7a.json", "Klassendatei"), ("deck.klassen/bild.png", "im Klassenordner"),
                     ("deck%2Eklassen%2Fbild.png", "… prozentkodiert"), ("DECK.KLASSEN/bild.png", "… groß geschrieben"),
                     ("getarnt/bild.png", "… über eine Verknüpfung"), ("bild-getarnt.png", "eine Verknüpfung in den Klassenordner")] {
        let r = await code(n)
        pruefe(r == 404, "\(n): \(was), also 404", "\(r)")
    }
    let bitte = #"{"typstage":1,"kanal":"klassentun","tu":"pdf","mac":true}"#
    pruefe(HubNachricht(bitte, ausDemNetz: true)?.json.contains("mac") == false && HubNachricht(bitte)?.json.contains("mac") == true,
           "aus dem Netz sitzt niemand am Mac, auch am Laptop ohne Touch nicht")
    // Wer trödelt oder Plätze belegt, fliegt hinaus; ein gewöhnlicher Aufruf geht weiter.
    let h = delegate.remote.httpPort, w = delegate.remote.wsPort
    let lahm = Draht(h, sende: Data("GET / HTTP/1.1\r\nX: ".utf8))
    let stumm = Draht(w, ws: true)
    let laut = Draht(w, ws: true, sende: Data("{\"hub\":\"auth\",\"token\":\"\(delegate.remote.token)\",\"x\":\"\(String(repeating: "x", count: 5000))\"}".utf8))
    let falsch = Draht(w, ws: true, sende: Data("{\"hub\":\"auth\",\"token\":\"nein\"}".utf8))
    let echt = Draht(w, ws: true, sende: Data("{\"hub\":\"auth\",\"token\":\"\(delegate.remote.token)\"}".utf8))
    await warte(1.5)
    pruefe(laut.zu != nil, "WebSocket: 5 KB vor der Anmeldung, zu")
    pruefe(falsch.zu != nil, "WebSocket: falscher Schlüssel, zu")
    pruefe(lahm.zu == nil && stumm.zu == nil, "unvollständig: noch wird gewartet")
    await warte(5)
    pruefe((4...6.3).contains(lahm.zu ?? 99), "HTTP: unvollständige Anfrage nach 5 s zu", lahm.zu.map { String(format: "%.1f s", $0) } ?? "offen")
    pruefe((4...6.3).contains(stumm.zu ?? 99), "WebSocket: ohne Anmeldung nach 5 s zu", stumm.zu.map { String(format: "%.1f s", $0) } ?? "offen")
    pruefe(echt.zu == nil, "… mit Anmeldung bleibt er offen")
    let viele = (0..<70).map { _ in Draht(h, sende: Data("GET".utf8)) }
    let fremde = (0..<12).map { _ in Draht(w, ws: true) }
    await warte(2)
    pruefe(viele.filter { $0.zu == nil }.count == 64, "HTTP: höchstens 64 zugleich", "\(viele.filter { $0.zu == nil }.count) offen")
    pruefe(fremde.filter { $0.zu == nil }.count == 8, "WebSocket: höchstens 8 vor der Anmeldung", "\(fremde.filter { $0.zu == nil }.count) offen")
    pruefe(echt.zu == nil, "… das angemeldete Pult stört das nicht")
    await warte(4.5)
    pruefe(await code("bild.png") == 200, "danach ist wieder Platz")

    // Neuer Schlüssel
    let menu = (p.speakerWindow?.toolbar?.items.first { $0.itemIdentifier.rawValue == "ipad" } as? NSMenuToolbarItem)?.menu ?? NSMenu()
    p.menuNeedsUpdate(menu)
    let it = menu.items.first { $0.title == "Neuen Schlüssel erzeugen …" }
    pruefe(it?.action != nil && it?.target === p, "iPad-Menü: „Neuen Schlüssel erzeugen …“")
    let alt = delegate.remote.token
    fragen = 0; antwort = .alertSecondButtonReturn
    p.neuerSchluessel()
    pruefe(fragen == 1 && delegate.remote.token == alt, "… fragt nach, „Abbrechen“ ändert nichts")
    antwort = .alertFirstButtonReturn
    p.neuerSchluessel()
    await warte(0.5)
    pruefe(delegate.remote.token != alt && delegate.remote.token.count == 10, "… und erzeugt einen neuen")
    pruefe(UserDefaults.standard.string(forKey: "remoteToken") == delegate.remote.token, "… der auch nach einem Neustart gilt")
    pruefe(echt.zu != nil, "… ein verbundenes iPad ist getrennt")
    pruefe(await code("bild.png") == 404, "… der alte gilt nicht mehr")
    pruefe(await hol((delegate.remote.entryURL(host: "127.0.0.1") ?? "") + "bild.png").0 == 200, "… der neue schon")
    antwort = .alertSecondButtonReturn
    (viele + fremde + [lahm, stumm, laut, falsch, echt]).forEach { $0.c.cancel() }
    await zu(p)
}

/// Eine Bühne nur für die Leitung: Sie antwortet auf den Gruß und schreibt auf, was kommt.
/// Mit einem ganzen Deck prüfte man dessen Klassenlogik mit.
final class Leitungsprobe: RemoteHost {
    var remoteFileURL: URL { arbeit.appendingPathComponent("deck.html") }
    let remoteHTML: Data? = Data("<!DOCTYPE html><html><head></head><body><script>window.typstage={slides:[1],steps:[1]};setInterval(function(){opener.postMessage({typstage:1,kanal:'hallo',deck:'x|1.1'})},300)</script></body></html>".utf8)
    var klasse = "7a", sitzung = "s1", ep = "aaaaaa", kam: [String] = []
    func remoteIncoming(_ n: HubNachricht) {
        if n.kanal == "hallo" {
            delegate.remote.broadcast("{\"typstage\":1,\"kanal\":\"schritt\",\"deck\":\"y|1.1\",\"sitzung\":\"\(sitzung)\",\"kl\":{\"k\":\"\(klasse)\",\"ep\":\"\(ep)\"}}")
        } else if let o = try? JSONSerialization.jsonObject(with: Data(n.json.utf8)) as? [String: Any] { kam.append((o["probe"] as? String ?? n.kanal) + (o["nach"] == nil ? "" : "/nach")) }
    }
}

/// Die Leitung ist kurz weg, am iPad wird weitergeschrieben.
@MainActor func nachreichen() async {
    let b = Leitungsprobe()
    delegate.remote.host = b
    let (v, w) = ipad(delegate.remote.entryURL(host: "127.0.0.1") ?? "")
    let da = "window.NEU === undefined && !!window.__tsHub && !!window.typstage"
    func sag(_ x: String) async { _ = await js(v, "(opener.postMessage(Object.assign({typstage:1,deck:'x|1.1'},\(x))),1)") }
    func bereit() async {
        _ = await bis(12, v, da, "true")
        _ = await bis(5) { delegate.remote.connectedCount == 1 }
        await warte(0.8)
    }
    /// Die Leitung reißt ab und kommt nicht wieder, bis `was` geschehen ist.
    func weg(_ was: () async -> Void) async {
        _ = await js(v, "(function(){window.NEU=1;var W=window.W=WebSocket,s=W.prototype.send;W.prototype.send=function(){window.WS=this;return s.apply(this,arguments)};return 1})()")
        await warte(0.5)
        _ = await js(v, "(window.WebSocket=function(){return new W('ws://127.0.0.1:1/')},WS.close(),1)")
        await warte(0.3)
        await was()
        _ = await js(v, "(window.WebSocket=W,1)")
        await bereit()
    }
    func kam() -> String { defer { b.kam = [] }; return b.kam.joined(separator: ",") }
    await bereit()
    pruefe(delegate.remote.connectedCount == 1, "die Leitung steht")
    await weg {
        await sag("{kanal:'tinte',punkte:[{x:.1},{b:'ende'}],k:'7a',probe:'strich'}")
        await sag("{kanal:'tinte',punkte:[{x:.5,y:.5}],k:'7a',probe:'punkt'}")
        await sag("{kanal:'textbox',name:'a',t:'H',k:'7a',probe:'H'}")
        await sag("{kanal:'textbox',name:'a',t:'Hallo',k:'7a',probe:'Hallo'}")
        // Auch ein Eintrag kommt mit `nach`, und von derselben Angabe nur das Letzte.
        await sag("{kanal:'eintrag',b:'luecken',id:'l1',w:{t:'1'},k:'7a',probe:'t1'}")
        await sag("{kanal:'eintrag',b:'luecken',id:'l1',w:{auf:true},k:'7a',probe:'auf'}")
        await sag("{kanal:'eintrag',b:'luecken',id:'l1',w:{t:'12'},k:'7a',probe:'t12'}")
        await sag("{kanal:'textbox',name:'alt',t:'x',probe:'ohneKlasse'}")
        pruefe(await js(v, "String(__tsHub.haelt && __tsHub.haelt(77))") == "true", "ohne Leitung ist keine Bitte verloren")
    }
    var k = kam()
    pruefe(k == "strich,Hallo/nach,auf/nach,t12/nach", "ohne Leitung Geschriebenes kommt nach, in Reihenfolge und einmal", k)
    k = await js(v, "window.NEU + '|' + (\(banner))")
    pruefe(k == "undefined|", "… danach hat das iPad neu geladen, ohne Hinweis", k)

    // Werte der Klasse: jedes Feld und jede Gruppe für sich, und kein „+1“ frisst ein anderes.
    await weg {
        func wert(_ e: String, _ w: String, _ n: Int, _ p: String) async {
            await sag("{kanal:'eintrag',b:'sammlungen',id:'wurf',e:'\(e)',w:\(w),n:\(n),k:'7a',probe:'\(p)'}")
        }
        await wert("g:1", "{roh:{1:'3'}}", 1, "g1f1alt")
        await wert("g:1", "{roh:{2:'4'}}", 2, "g1f2")
        await wert("g:2", "{roh:{1:'5'}}", 3, "g2f1")
        await wert("g:1", "{roh:{1:'33'}}", 4, "g1f1")
        for n in 5...7 { await wert("e", "{plus:{1:1}}", n, "plus\(n)") }
        await wert("", "{ansicht:{prozent:true}}", 8, "prozent")
        await wert("", "{ansicht:{gerade:true}}", 9, "gerade")
    }
    k = kam()
    pruefe(k == ["g1f2", "g2f1", "g1f1", "plus5", "plus6", "plus7", "prozent", "gerade"].map { $0 + "/nach" }.joined(separator: ","),
           "Werte: je Gruppe und Feld das Letzte, jedes +1 einzeln", k)

    // Eben noch gesendet und schon tot: Der Server hat es nie bekommen.
    _ = await js(v, "(function(){var s=WebSocket.prototype.send;WebSocket.prototype.send=function(x){if(String(x).indexOf('letzter')<0||window.WEG)return s.call(this,x)};return 1})()")
    await sag("{kanal:'tinte',punkte:[{b:'ende'}],k:'7a',probe:'letzter'}")
    pruefe(b.kam.isEmpty, "im Abriss untergegangen …")
    await weg { _ = await js(v, "(window.WEG=1)") }
    k = kam()
    pruefe(k == "letzter", "… und doch nachgereicht", k)
    await sag("{kanal:'tinte',punkte:[{b:'ende'}],k:'7a',probe:'laengst'}")
    await warte(4)
    pruefe(b.kam == ["laengst"], "mit Leitung kommt es gleich an", b.kam.joined(separator: ","))
    await weg {}
    k = kam()
    pruefe(k == "laengst", "… und nicht noch einmal", k)

    await weg { await sag("{kanal:'tinte',punkte:[{b:'ende'}],k:'7a',probe:'fremd'}"); b.klasse = "7b" }
    k = kam()
    pruefe(k == "", "andere Klasse: nichts kommt an", k)
    k = await js(v, banner)
    pruefe(k.contains("anderen Klasse"), "… und das Pult sagt es", k)
    b.klasse = "7a"
    // „Leeren“: dieselbe Klasse, ein neues Dokument.
    await sag("{kanal:'tinte',punkte:[{b:'ende'}],k:'7a',probe:'vorLeeren'}")
    await warte(0.3)
    b.kam = []
    await weg { b.ep = "bbbbbb" }
    k = kam() + "|" + (await js(v, banner))
    pruefe(k == "|", "geleert, während das iPad weg war: der Strich von vorher kommt nicht zurück, ohne Hinweis", k)
    await weg { await sag("{kanal:'tinte',punkte:[{b:'ende'}],k:'7a',probe:'imAbriss'}"); b.ep = "cccccc" }
    k = kam() + "|" + (await js(v, banner))
    pruefe(k.hasPrefix("|") && k.contains("geleert"), "… auch der aus dem Abriss nicht, aber das Pult sagt es", k)
    await weg {
        await sag("{kanal:'tinte',punkte:[{b:'ende'}],k:'7a',probe:'gross',strich:new Array(1100000).join('x')}")
        await sag("{kanal:'tinte',punkte:[{b:'ende'}],k:'7a',probe:'klein'}")
    }
    k = kam()
    pruefe(k == "klein", "über 1 MB: was hineinpasst", k)
    k = await js(v, banner)
    pruefe(k.hasPrefix("Zu viel"), "… und das Pult sagt es", k)
    // Eine neue Bühne: Das Pult lädt nicht neu, sondern bietet ihr seinen Stand an.
    _ = await js(v, "(window.NEU=1)")
    _ = await js(v, "(function(){var W=window.W=WebSocket,s=W.prototype.send;W.prototype.send=function(){window.WS=this;return s.apply(this,arguments)};return 1})()")
    await warte(0.5)
    _ = await js(v, "(window.WebSocket=function(){return new W('ws://127.0.0.1:1/')},WS.close(),1)")
    await warte(0.3)
    await sag("{kanal:'tinte',punkte:[{b:'ende'}],k:'7a',probe:'neueBuehne'}")
    b.sitzung = "s2"
    _ = await js(v, "(window.WebSocket=W,1)")
    await warte(3)
    k = kam() + "|" + (await js(v, "window.NEU"))
    pruefe(k == "|1", "neue Bühne: nichts nachgereicht, nicht neu geladen", k)
    // Neuer Schlüssel: Der Server nimmt die Leitung an und trennt sie gleich wieder.
    _ = await js(v, "(window.STAND='',addEventListener('tshub',function(e){STAND+=e.detail.verbunden?1:0}),1)")
    delegate.remote.neuerSchluessel()
    pruefe(await bis(4, v, "(\(banner)) !== ''", "true"), "neuer Schlüssel: das iPad merkt, dass die Leitung weg ist", await js(v, banner))
    pruefe(await bis(5, v, "(\(banner)).indexOf('neuer Schlüssel') > 0", "true"), "… und sagt, woran es liegt", await js(v, banner))
    pruefe(await js(v, "STAND.indexOf('1')") == "-1", "… der Punkt der iPad-App bleibt aus", await js(v, "STAND"))
    w.contentView = nil; w.close()
    delegate.remote.host = nil
}

// MARK: Klasse

@MainActor func klasse() async {
    umlenken()
    let fm = FileManager.default
    let gut = ["7a", "q1 mathe", "10.b", "klasse-ü_3", "é"], schlecht = ["", "../x", "7a.", "7A", "a/b", "7a ", " 7a", ".7a", "_entwurf", "7a\n", "e\u{301}",
                                                                       "a:b", String(repeating: "a", count: 25), "7a (konflikt)", "\u{0}"]
    pruefe(gut.allSatisfy(Klassenablage.gueltig), "gültige Kennungen", gut.filter { !Klassenablage.gueltig($0) }.joined(separator: ","))
    pruefe(!schlecht.contains(where: Klassenablage.gueltig), "ungültige Kennungen", schlecht.filter(Klassenablage.gueltig).joined(separator: ","))

    let o = tmp.appendingPathComponent("ablage/Mathe Größe"); try! fm.createDirectory(at: o, withIntermediateDirectories: true)
    let deck = o.appendingPathComponent("vortrag.html"), neben = o.appendingPathComponent("vortrag.klassen")
    let a = Klassenablage(deck: deck), f = neben.appendingPathComponent("7a.json")
    var dort: URL { Klassenablage.ausweichBasis.appendingPathComponent(namen(Klassenablage.ausweichBasis).first { $0.hasPrefix("vortrag-") } ?? "?") }
    func lege(_ t: String, _ u: URL) { try? fm.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true); try! Data(t.utf8).write(to: u) }
    func frisch() { try? fm.removeItem(at: neben); try? fm.removeItem(at: Klassenablage.ausweichBasis); try? fm.removeItem(at: tmp.appendingPathComponent("korb")) }

    pruefe(gelesen(a.lies("7a")) == "nil", "keine Datei: doc null")
    pruefe(kurz(a.schreib("?", "[1]")) == "ok" && !fm.fileExists(atPath: neben.path), "der Entwurf legt keinen Ordner neben das Deck")
    pruefe(gelesen(a.lies("?")) == "[1]", "… und ist wieder da")
    pruefe(kurz(a.schreib("7a", doc("eins"))) == "ok" && inhalt(f) == doc("eins"), "geschrieben wird neben das Deck")
    pruefe(kurz(a.schreib("../x", doc("böse"))) == "kaputt" && namen(o) == ["vortrag.klassen"], "eine fremde Kennung schreibt nirgends")
    pruefe(kurz(a.schreib("7a", "{\"v\":1")) == "kaputt" && inhalt(f) == doc("eins"), "Unfertiges wird nicht geschrieben")

    let b = Klassenablage(deck: deck)
    pruefe(kurz(b.schreib("7a", doc("blind"))) == "konflikt" && inhalt(f) == doc("eins"), "wer nicht gelesen hat, überschreibt nicht")
    lege(doc("fremd"), f)
    if case .failure(.konflikt(let x)) = a.schreib("7a", doc("zwei")) { pruefe(x == doc("fremd"), "fremde Änderung: Konflikt mit ihrem Inhalt") }
    else { pruefe(false, "fremde Änderung: Konflikt") }
    pruefe(inhalt(f) == doc("fremd"), "… nichts überschrieben")
    pruefe(kurz(a.schreib("7a", doc("vereinigt"))) == "ok", "… nach dem Vereinigen geht es")
    lege(doc("andere Epoche", ep: "bbbbbb"), f)
    _ = a.schreib("7a", doc("meins"))
    pruefe(kurz(a.schreib("7a", doc("meins"), beiseite: true)) == "ok" && inhalt(f) == doc("meins"), "beiseite: meins gilt")
    let konflikt = namen(neben).first { $0.range(of: #"^7a \(Konflikt [0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}\.[0-9]{2}\)\.json$"#, options: .regularExpression) != nil }
    pruefe(konflikt.map { inhalt(neben.appendingPathComponent($0)) } == doc("andere Epoche", ep: "bbbbbb"), "… das andere liegt daneben", namen(neben).joined(separator: ", "))
    pruefe(a.klassen().map { $0["id"] as! String } == ["7a"] && a.klassen()[0]["name"] as? String == "7A", "… und zählt nicht als Klasse")

    for (text, soll, was) in [("{\"v\":1,", "kaputt", "abgeschnitten"), ("{\"v\":2,\"art\":\"typstage-klasse\"}", "neuer", "neueres Format"), ("{\"v\":1}", "kaputt", "etwas anderes")] {
        frisch(); lege(text, f)
        let r = gelesen(a.lies("7a"))
        pruefe(r == soll, "\(was): „\(soll)“ und nicht eine neue Klasse", r)
        pruefe(kurz(a.schreib("7a", doc("neu"))) == soll && inhalt(f) == text, "… und bleibt unangetastet")
        pruefe(a.klassen().first?["fehler"] as? String == soll, "… in der Liste gekennzeichnet")
        pruefe(kurz(a.schreib("7a", doc("neu"), beiseite: true)) == "ok" && namen(neben).count == 2, "… „Neu beginnen“ legt sie beiseite")
    }

    // Beide Orte
    frisch(); _ = a.schreib("?", "[]"); let g = dort.appendingPathComponent("7a.json")
    lege(doc("hier"), f); lege(doc("dort"), g)
    pruefe(gelesen(a.lies("7a")) == doc("hier") + " | zweit " + doc("dort"), "beide Orte, gleiche Epoche: beide gehen ans Deck", gelesen(a.lies("7a")))
    pruefe(kurz(a.schreib("7a", doc("beide"))) == "ok" && gelesen(a.lies("7a")) == doc("beide"), "… danach gibt es nur noch einen")
    pruefe(namen(tmp.appendingPathComponent("korb")).count == 1, "… der andere liegt im Papierkorb")
    lege(doc("jünger", ep: "bbbbbb", stand: "2026-12-23T08:00:00.000Z"), g)
    pruefe(gelesen(a.lies("7a")) == doc("jünger", ep: "bbbbbb", stand: "2026-12-23T08:00:00.000Z") + " | beiseite", "verschiedene Epochen: der jüngere gilt", gelesen(a.lies("7a")))
    pruefe(namen(neben).count == 1 && inhalt(neben.appendingPathComponent(namen(neben)[0])) == doc("beide"), "… der ältere liegt beiseite", namen(neben).joined(separator: ", "))

    // Rechte
    frisch(); try! fm.setAttributes([.posixPermissions: 0o555], ofItemAtPath: o.path)
    pruefe(a.ort.path.hasPrefix(Klassenablage.ausweichBasis.path), "gesperrter Ordner: vorher bekannt")
    pruefe(kurz(a.schreib("7a", doc("weg"))) == "ok" && inhalt(dort.appendingPathComponent("7a.json")) == doc("weg"), "gesperrter Ordner: Ausweichort")
    pruefe(gelesen(a.lies("7a")) == doc("weg") && a.ortName.contains("Application Support"), "… von dort gelesen und genannt", a.ortName)
    try! fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: o.path)
    lege(doc("zu"), f); try! fm.setAttributes([.posixPermissions: 0], ofItemAtPath: neben.path)
    pruefe(gelesen(Klassenablage(deck: deck).lies("7a")) == "rechte", "unlesbarer Ordner: „rechte“ und nicht leer", gelesen(a.lies("7a")))
    try! fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: neben.path)

    // Leeren
    frisch(); _ = a.schreib("7a", doc("voll"))
    pruefe(kurz(a.leere("7a", doc("", ep: "cccccc"))) == "ok" && inhalt(f) == doc("", ep: "cccccc"), "Leeren schreibt das leere Dokument")
    let korb = tmp.appendingPathComponent("korb")
    pruefe(namen(korb).map { inhalt(korb.appendingPathComponent($0)) } == [doc("voll")], "… das alte liegt im Papierkorb")
    pruefe(kurz(a.schreib("7a", doc("weiter", ep: "cccccc"))) == "ok", "… und es geht weiter")

    // Voller Datenträger
    let voll = tmp.appendingPathComponent("voll")
    if (try? fm.attributesOfFileSystem(forPath: voll.path))?[.systemSize] as? Int ?? .max < 5_000_000 {
        let c = Klassenablage(deck: voll.appendingPathComponent("v.html")), gross = String(repeating: "x", count: 1_200_000)
        pruefe(kurz(c.schreib("7a", doc("klein"))) == "ok", "kleiner Datenträger: das erste passt")
        var r = "ok"
        for i in 0..<4 where r == "ok" { r = kurz(c.schreib("8\(i)", doc(gross))) }
        pruefe(r == "voll", "voller Datenträger: „voll“ und kein Ausweichen", r)
        pruefe(gelesen(c.lies("7a")) == doc("klein"), "… das Vorhandene bleibt heil")
    } else { pruefe(false, "der kleine Datenträger fehlt") }

    await bruecke()
}

@MainActor func bruecke() async {
    let fm = FileManager.default, ordner = arbeit.appendingPathComponent("klasse.klassen"), f = ordner.appendingPathComponent("7a.json")
    let p = await oeffne("klasse.html")
    @MainActor func frag(_ v: WKWebView?, _ o: String) async -> String {
        _ = await js(v, "frag('R', \(o))")
        _ = await bis(10, v, "R !== '…'", "true")
        return await js(v, "R")
    }
    let start = await frag(p.stageView, "{tu:'start'}")
    pruefe(start.contains("\"fassung\":1") && start.contains("\"klassen\":[]") && start.contains("\"ort\":\"klasse.klassen\""), "Brücke: start", start)
    pruefe(await frag(p.stageView, "{tu:'lies',k:'7a'}") == "{\"doc\":null}", "Brücke: keine Datei, doc null", await js(p.stageView, "R"))
    let r = await frag(p.speakerView, "{tu:'schreib',k:'7a',doc:'{}'}")
    pruefe(r.hasPrefix("abgelehnt") && !fm.fileExists(atPath: ordner.path), "das Pult darf nicht schreiben", r)
    // Ein Rahmen derselben Herkunft hat denselben Handler.
    _ = await js(p.stageView, "(function(){window.R='…';var f=document.createElement('iframe');f.srcdoc='<script>webkit.messageHandlers.typstageApp.postMessage({tu:\"lies\",k:\"7a\"}).then(function(r){parent.R=JSON.stringify(r)},function(e){parent.R=\"abgelehnt: \"+e})<\\/script>';document.body.appendChild(f);return 1})()")
    _ = await bis(5, p.stageView, "R !== '…'", "true")
    pruefe(await js(p.stageView, "R").hasPrefix("abgelehnt"), "ein Rahmen der Seite auch nicht", await js(p.stageView, "R"))
    // Werte als CSV: neben dem Deck, unter Klasse, Sammlung und Datum, Zeichen für Zeichen.
    let csv = await frag(p.stageView, "{tu:'csv',k:'7a',klasse:'7a',id:'Wü/rfe',text:'\\ufeffNr;1\\r\\n1;0,5\\r\\n'}")
    let csvName = PdfBauer.name(PdfAuftrag(deck: p.fileURL, dokument: "{\"titel\":\"Wü rfe\",\"klasse\":{\"name\":\"7a\"}}"), in: tmp)
        .deletingPathExtension().lastPathComponent + ".csv"
    let csvDatei = p.fileURL.deletingLastPathComponent().appendingPathComponent(csvName)
    pruefe(csv.contains(csvName) && !csv.contains("/"), "CSV: heißt wie Klasse, Sammlung und Datum, ohne Pfad", csv)
    pruefe((try? Data(contentsOf: csvDatei)) == Data("\u{FEFF}Nr;1\r\n1;0,5\r\n".utf8), "CSV: liegt neben dem Deck, Byte für Byte")
    pruefe((await frag(p.stageView, "{tu:'csv',k:'7a',klasse:'7a',id:'Wü/rfe',text:'x'}")).contains(" (2).csv"), "CSV: ein zweites überschreibt nichts")
    pruefe(await frag(p.stageView, "{tu:'csv',k:'7a',id:'x',text:'x'.repeat(1000001)}") == "{\"fehler\":\"rechte\"}", "CSV: über 1 MB nicht")
    pruefe(await frag(p.stageView, "{tu:'loesche'}").hasPrefix("abgelehnt"), "Unbekanntes wird abgelehnt")
    let gross = "'\(doc("DREI").replacingOccurrences(of: "DREI", with: "'+new Array(3000001).join('ä')+'"))'"
    pruefe(await frag(p.stageView, "{tu:'schreib',k:'7a',doc:\(gross)}") == "{\"ok\":true}", "drei Millionen Zeichen: geschrieben", await js(p.stageView, "R"))
    _ = await js(p.stageView, "(window.G=0,ruf({tu:'lies',k:'7a'}).then(function(r){G=r.doc===\(gross)?1:2}),1)")
    pruefe(await bis(10, p.stageView, "G", "1"), "… und Zeichen für Zeichen gelesen")

    // Strich und sofort ⌘R
    _ = await js(p.stageView, "(window.ALT=1,OFFEN={k:'7a',doc:'\(doc("sofort"))'},1)")
    delegate.menuReload(nil)
    _ = await bis(8, p.stageView, "window.ALT === undefined && !!(window.typstage && typstage.steps)", "true")
    pruefe(inhalt(f) == doc("sofort"), "Strich und sofort ⌘R: gesichert", String(inhalt(f).prefix(80)))
    _ = await bis(8, p.speakerView, "typstage.rolle", "speaker")
    await warte(1)

    // Dieselbe Datei noch einmal
    let n = delegate.presentations.count, alias = arbeit.appendingPathComponent("alias.html")
    try? fm.createSymbolicLink(at: alias, withDestinationURL: arbeit.appendingPathComponent("klasse.html"))
    delegate.open(arbeit.appendingPathComponent("klasse.html")); delegate.open(alias)
    pruefe(delegate.presentations.count == n && delegate.presentations.last === p, "dieselbe Datei noch einmal öffnen: dasselbe Fenster", "\(delegate.presentations.count - n) neue")

    // Menü
    let it = NSApp.mainMenu?.items.compactMap { $0.submenu?.items.first { $0.title == "Stunde als PDF" } }.first
    pruefe(it.map { delegate.validateMenuItem($0) } == true && it?.keyEquivalent == "", "Ablage: „Stunde als PDF“")
    delegate.menuPdf(nil)
    pruefe(await bis(3, p.stageView, "window.PDFRUF", "1"), "… ruft das Deck")

    // Schließen und Beenden
    _ = await js(p.stageView, "(OFFEN={k:'7a',doc:'\(doc("zuletzt"))'},1)")
    p.close()
    pruefe(!p.stageWindow.isVisible && p.speakerWindow?.isVisible != true, "Schließen: sofort verschwunden")
    _ = await bis(4) { !delegate.presentations.contains { $0 === p } }
    pruefe(inhalt(f) == doc("zuletzt"), "Schließen: vorher gesichert", String(inhalt(f).prefix(80)))
    let q = await oeffne("klasse.html")
    pruefe(await frag(q.stageView, "{tu:'start'}").contains("\"id\":\"7a\""), "wieder geöffnet: 7a steht in der Liste", await js(q.stageView, "R"))
    _ = await js(q.stageView, "(window.HAENGT=1)")
    let ab = Date()
    q.close()
    _ = await bis(5) { delegate.presentations.isEmpty }
    let t = Date().timeIntervalSince(ab)
    pruefe((1.5...2.8).contains(t), "ein hängendes Deck hält das Schließen höchstens zwei Sekunden auf", String(format: "%.1f s", t))
    let alt = await oeffne("alt.html")
    pruefe(it.map { delegate.validateMenuItem($0) } == false, "älteres Deck: „Stunde als PDF“ ausgegraut")
    await zu(alt)
}

/// Läuft allein und endet wie die App: über `terminate`.
@MainActor func beenden() async {
    umlenken()
    let p = await oeffne("klasse.html"), q = await oeffne("ende.html")
    PdfBauer.suchorte = [tmp.appendingPathComponent("langsam").path]
    PdfBauer().baue(PdfAuftrag(deck: arbeit.appendingPathComponent("Größen & Maße/stunde.html"), dokument: doc("Beenden"))) { _ in }
    let pid = tmp.appendingPathComponent("langsam/pid")
    if !(await bis(10) { inhalt(pid).hasSuffix("\n") }) { print("  ROT  das langsame Typst startet nicht") }
    _ = await rufe(q.speakerView, "typstage.klasse.neu('8b')")
    _ = await js(q.speakerView, zug(0.3))
    _ = await bis(5, q.stageView, punkte, "9")
    _ = await js(p.stageView, "(OFFEN={k:'ende',doc:'\(doc("beim Beenden"))'},1)")
    await sammelnBeimBeenden(p)
    DispatchQueue.global().asyncAfter(deadline: .now() + 6) { print("  ROT  das Beenden hängt"); exit(1) }
    // Wie aus dem Menü und nicht aus der Hauptwarteschlange heraus: Die stünde sonst still.
    RunLoop.main.perform { NSApp.terminate(nil) }
    await warte(20)
}

// MARK: PDF

@MainActor func pdf() async {
    umlenken()
    if PdfBauer.typst() == nil { PdfBauer.suchorte = [umgebung["PRUEF_TYPST"]!] }
    pruefe(umgebung["PATH"] == "/usr/bin:/bin" && PdfBauer.typst() != nil, "Typst gefunden, obwohl der PATH es nicht kennt", PdfBauer.typst()?.path ?? "-")
    let suchorte = PdfBauer.suchorte
    let P = arbeit.appendingPathComponent("Größen & Maße"), fm = FileManager.default
    let tag: String = { let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX"); return f.string(from: Date()) }()
    func D(_ titel: String, klasse: String = "7a", text: String = "Größe") -> String {
        "{\"v\":1,\"art\":\"typstage-klasse\",\"ep\":\"aaaaaa\",\"von\":\"xxxxxx\",\"stand\":\"x\",\"format\":[841.89,473.56],\"titel\":\"\(titel)\",\"klasse\":{\"id\":\"\(klasse)\",\"name\":\"\(klasse)\"},"
            + "\"texte\":{\"von\":{\"t\":\"\(text)\",\"r\":1,\"von\":\"xxxxxx\"}},\"striche\":[{\"i\":\"a-1\"},{\"i\":\"a-2\"}],\"geloescht\":[\"a-1\"],"
            + "\"sammlungen\":{\"w\":{\"r\":1,\"von\":\"x\",\"eintraege\":{\"g:1\":{\"r\":1,\"von\":\"x\",\"ger\":\"geheim\",\"ab\":[\"a\",1],\"roh\":{\"x\":\"0,40\"}}}}}}"
    }
    let bauer = PdfBauer()
    var daneben = 0   // Antworten, die nicht auf dem Hauptthread kamen
    func baue(_ n: String, _ d: String, fenster: NSWindow? = nil) async -> (URL?, String, String) {
        await withCheckedContinuation { k in
            bauer.baue(PdfAuftrag(deck: P.appendingPathComponent(n), dokument: d), fenster: fenster) { e in
                if !Thread.isMainThread { daneben += 1 }
                switch e {
                case .fertig(let u, let w, let l): k.resume(returning: (u, w ?? "", l ?? ""))
                case .fehler(let a, let b): k.resume(returning: (nil, "FEHLER " + a, b))
                }
            }
        }
    }
    func text(_ u: URL?) -> String { (u.flatMap { PDFDocument(url: $0)?.string } ?? "").split(whereSeparator: \.isNewline).joined(separator: " ") }
    func seiten(_ u: URL?) -> Int { u.flatMap { PDFDocument(url: $0)?.pageCount } ?? 0 }
    let bild = "aus dem Browserbild"

    // Mit Typst
    var (u, w, l) = await baue("stunde.html", D("Größen: 1/2"))
    pruefe(u?.lastPathComponent == "7a – Größen 1 2 – \(tag).pdf" && w == "", "gesetzt, mit Leerzeichen und Umlauten im Weg", (u?.lastPathComponent ?? "-") + " " + w + l)
    pruefe(u.map { $0.deletingLastPathComponent().path == P.path } == true, "… neben dem Deck")
    let t = text(u)
    pruefe(t.contains("Klasse 7a") && t.contains("von=Größe/r+t"), "… das Dokument ist angekommen, ein Feld namens „von“ auch", t)
    // Swift hielte „ü“ und „u¨“ für gleich, darum vergleicht Typst.
    pruefe(t.contains("Umlaut heil"), "… und „Größe“ heißt noch so, wie das Deck es schreibt", t)
    pruefe(t.contains("Striche a-2") && t.contains("Roh 0,40 / r+roh"), "… ohne Gelöschtes und Gerätespuren, „0,40“ bleibt", t)
    (u, w, _) = await baue("stunde.html", D("Größen: 1/2"))
    pruefe(u?.lastPathComponent == "7a – Größen 1 2 – \(tag) (2).pdf", "ein zweites heißt (2)", u?.lastPathComponent ?? w)
    (u, w, _) = await baue("stunde.html", D("", klasse: ""))
    pruefe(u?.lastPathComponent == "stunde – \(tag).pdf", "ohne Klasse und Titel: der Name des Decks", u?.lastPathComponent ?? w)
    pruefe(PdfBauer.name(PdfAuftrag(deck: P, dokument: D(String(repeating: "ü", count: 400))), in: P).lastPathComponent.utf8.count < 255, "ein langer Titel wird gekürzt")
    (u, w, l) = await baue("projekt/kapitel/tief/höher.html", D("Wurzel"))
    pruefe(seiten(u) == 1 && w == "", "Projektwurzel weiter oben gefunden", w + " " + l)
    let quelle = P.appendingPathComponent("projekt/kapitel/tief/höher.typ")
    pruefe(PdfBauer.wurzeln(fuer: quelle).first?.lastPathComponent == "projekt", "… und gemerkt", PdfBauer.wurzeln(fuer: quelle).map(\.lastPathComponent).joined(separator: ","))
    pruefe(PdfBauer.wurzeln(fuer: P.appendingPathComponent("stunde.typ")).first?.path == P.path, "sonst zuerst der Ordner der Quelle")
    (u, w, l) = await baue("projekt/kapitel/tief/nur.html", D("Nur Wurzel"))
    pruefe(seiten(u) == 1 && w == "", "… auch wenn nur `/bild.png` sie verrät", w + " " + l)
    (u, w, l) = await baue("projekt/kapitel/tief/fehlt.html", D("Fehlt"))
    pruefe(w == "fehlt.typ, Zeile 1: file not found (gibt es nicht.png)" && seiten(u) == 4 && l.contains("/kapitel/tief/gibt es nicht.png"),
           "eine fehlende Datei: kurz nur ihr Name, der Weg in der langen Fassung", w + " / " + l)
    for (roh, soll) in [("x (searched at /Users/x y/b, c/d e.png)", "x (d e.png)"), ("in ~/z/e.typ", "in e.typ"),
                        ("@preview/typstage:0.6.0/src/a.typ", "="), ("https://x.org/a/b", "="), ("3/4 a / b", "=")] {
        pruefe(PdfBauer.ohnePfade(roh) == (soll == "=" ? roh : soll), "Meldung ohne Pfad: \(roh)", PdfBauer.ohnePfade(roh))
    }
    let heim = fm.homeDirectoryForCurrentUser
    pruefe(PdfBauer.wurzeln(fuer: heim.appendingPathComponent("Library/x.typ")).map(\.path) == [heim.appendingPathComponent("Library").path, heim.path], "nie über den Benutzerordner")
    (u, w, _) = await baue("schrift.html", D("Schrift"))
    pruefe(u != nil && w == "Schrift „gibt es nicht“ nicht gefunden", "fehlende Schrift: PDF und Hinweis", w)
    let viel = String(repeating: "Wort ", count: 160_000)
    (u, w, l) = await baue("gross.html", D("Viel", text: viel))
    pruefe(w == "" && text(u).contains("von=Wort Wort"), "über 700 KB: als Datei, wenn das Deck sie liest", w + " " + l.prefix(300))
    pruefe(!namen(P).contains { $0.hasPrefix(".typstage") }, "… nichts bleibt liegen", namen(P).filter { $0.hasPrefix(".") }.joined(separator: ","))

    (u, w, l) = await baue("echt/vortrag/echt.html", """
        {"v":1,"art":"typstage-klasse","titel":"Prüfdeck","klasse":{"id":"7a","name":"7a"},"format":[841.89,473.56],"bis":"f:Zwei",
         "striche":[{"i":"aaaaaa-1","an":"folie:f:Eins","f":"#eb5e28","w":3.2,"p":[1000,2000,100,100]}],
         "texte":{"von":{"t":"Verwaister Text","r":1,"von":"aaaaaa"}}}
        """)
    // Die Schriften der Themes liegen dem Paket nicht bei: Auf einem Rechner ohne sie darf genau das dastehen.
    let nurSchriften = w.components(separatedBy: " · ").allSatisfy { $0.isEmpty || $0.hasPrefix("Schrift „") && $0.hasSuffix("“ nicht gefunden") }
    pruefe(nurSchriften && text(u).contains("Verwaister Text") && text(u).contains("Zwei") && !text(u).contains("Drei"),
           "ein echtes Deck: Ergänzungen gesetzt, bis zur letzten gezeigten Folie", "\(seiten(u)) Seiten " + w + " " + l.prefix(400) + text(u).prefix(200))

    // Druckweg
    (u, w, _) = await baue("ohne.html", D("Größe Druck"))
    pruefe(w == "Typst-Datei nicht gefunden, deshalb " + bild && u != nil, "ohne Quelle: gedruckt", w)
    pruefe(seiten(u) == 4, "… eine Seite je Folie", "\(seiten(u))")
    pruefe((1...4).allSatisfy { text(u).contains("Blatt \($0) Größe Druck allein") }, "… mit dem Dokument, ohne Brücke und Weiche", text(u))
    let m = u.flatMap { PDFDocument(url: $0)?.page(at: 0)?.bounds(for: .mediaBox) } ?? .zero
    pruefe(abs(m.width - 841.89) < 1 && abs(m.height - 473.56) < 1, "… im Maß der Folie", "\(m.size)")
    for (n, soll) in [("fehler", "fehler.typ, Zeile 3: unknown variable: gibtesnicht"), ("buendel", "Deck nutzt bundle(), deshalb " + bild)] {
        (u, w, l) = await baue(n + ".html", D(n))
        pruefe(w == soll && seiten(u) == 4 && !l.isEmpty, "\(n): Grund genannt und gedruckt", w)
    }
    (u, w, _) = await baue("grossalt.html", D("Viel", text: viel))
    pruefe(w == "Zu viel für Typst, deshalb " + bild && seiten(u) == 4, "über 700 KB ohne `annotations:`: gedruckt", w)
    (u, w, l) = await baue("seiten.html", D("falsch"))
    pruefe(u == nil && l.contains("4 statt 99"), "falsche Seitenzahl: kein PDF, sondern eine Meldung", w + " / " + l)
    // Der Druck dauert länger als erlaubt. AppKit meldet sich trotzdem noch, und dann
    // muss jemand da sein: Sonst endete hier die ganze App.
    DruckAnsicht.druckfrist = 0
    (u, w, l) = await baue("ohne.html", D("Zu lang"))
    pruefe(u == nil && l.contains("zu lange gedauert") && DruckAnsicht.imDruck.count == 1, "Druck über der Frist: gemeldet, und er läuft noch", w + " / " + l)
    DruckAnsicht.druckfrist = 60
    pruefe(await bis(30) { DruckAnsicht.imDruck.isEmpty }, "… er endet, und die App lebt")
    // War der Zwischenordner schon weg, wurde aus dem Sichern ein echter Druckauftrag.
    pruefe(DruckAnsicht.letzteArt == .save, "… und nichts ging an einen Drucker", DruckAnsicht.letzteArt?.rawValue ?? "-")
    await warte(0.5)
    PdfBauer.suchorte = []
    (u, w, _) = await baue("stunde.html", D("Kein Typst"))
    pruefe(w == "Typst nicht gefunden, deshalb " + bild && seiten(u) == 4, "ohne Typst: gedruckt", w)
    PdfBauer.suchorte = [tmp.appendingPathComponent("laut").path]
    (u, w, _) = await baue("stunde.html", D("Laut"))
    pruefe(w.hasPrefix("Typst: ") && seiten(u) == 4, "drei Megabyte Meldungen: nichts bleibt stehen", w)
    PdfBauer.suchorte = [tmp.appendingPathComponent("langsam").path]
    PdfBauer.frist = 6
    let ab = Date()
    var lang: String?, langU: URL?
    Task { @MainActor in let r = await baue("stunde.html", D("Langsam")); langU = r.0; lang = r.1 }
    await warte(1)
    (u, w, _) = await baue("stunde.html", D("Zweiter"))
    pruefe(w == "FEHLER Ein PDF wird gerade gesetzt", "ein zweites zur gleichen Zeit wird übergangen", w)
    _ = await bis(70) { lang != nil }
    (u, w) = (langU, lang ?? "-")
    pruefe(w == "Typst braucht zu lange, deshalb " + bild && seiten(u) == 4 && !w.contains("FEHLER"), "nach der Frist: gedruckt", w + String(format: " %.0f s", Date().timeIntervalSince(ab)))
    let ps = Process(), aus = Pipe()
    ps.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep"); ps.arguments = ["-P", "\(getpid())", "sleep"]; ps.standardOutput = aus
    try! ps.run(); ps.waitUntilExit()
    pruefe(ps.terminationStatus == 1, "… und der Prozess ist weg")
    // Beenden mitten im Setzen eines großen Dokuments
    let alt = P.appendingPathComponent(".typstage-\(UUID().uuidString).json"), jung = P.appendingPathComponent(".typstage-\(UUID().uuidString).json")
    for (d, vor) in [(alt, 7200.0), (jung, 60)] {
        try! Data("{}".utf8).write(to: d)
        try! fm.setAttributes([.modificationDate: Date() - vor], ofItemAtPath: d.path)
    }
    lang = nil
    Task { @MainActor in lang = await baue("gross.html", D("Viel", text: viel)).1 }
    pruefe(await bis(5) { !fm.fileExists(atPath: alt.path) && namen(P).filter { $0.hasPrefix(".typstage") }.count == 2 }, "ein vergessenes Dokument wird aufgeräumt, ein junges nicht",
           namen(P).filter { $0.hasPrefix(".") }.joined(separator: ","))
    await warte(0.5)
    PdfBauer.halt()
    pruefe(namen(P).filter { $0.hasPrefix(".typstage") } == [jung.lastPathComponent], "Beenden: das Dokument bleibt nicht neben der Quelle liegen",
           namen(P).filter { $0.hasPrefix(".") }.joined(separator: ","))
    try? fm.removeItem(at: jung)
    _ = await bis(40) { lang != nil }
    PdfBauer.frist = 60; PdfBauer.suchorte = suchorte

    // Gesperrter Ordner
    try! fm.setAttributes([.posixPermissions: 0o555], ofItemAtPath: P.path)
    (u, w, _) = await baue("stunde.html", D("Gesperrt"))
    try! fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: P.path)
    pruefe(u?.deletingLastPathComponent().path == PdfBauer.downloads.path && w.contains("Downloads"), "gesperrter Ordner: nach „Downloads“", w)

    // Nach der Quelle fragen: nur am Mac und nur einmal
    var blaetter = 0
    let sel = "beginSheetModalForWindow:completionHandler:"
    let vorher = class_getMethodImplementation(NSAlert.self, NSSelectorFromString(sel))!
    tausche(NSAlert.self, sel, { _, _, dann in blaetter += 1; dann(.alertSecondButtonReturn) } as @convention(block) (NSAlert, NSWindow, @escaping (NSApplication.ModalResponse) -> Void) -> Void)
    _ = await baue("ohne.html", D("iPad"))
    pruefe(blaetter == 0, "vom iPad aus keine Frage am Mac")
    let fenster = NSWindow(contentRect: .init(x: 0, y: 0, width: 200, height: 200), styleMask: [.borderless], backing: .buffered, defer: false)
    fenster.isReleasedWhenClosed = false
    (u, w, _) = await baue("ohne.html", D("Mac"), fenster: fenster)
    _ = await baue("ohne.html", D("Mac"), fenster: fenster)
    pruefe(blaetter == 1 && seiten(u) == 4, "vom Mac aus eine Frage, „Ohne Typst weiter“ gilt künftig", "\(blaetter) Mal")
    method_setImplementation(class_getInstanceMethod(NSAlert.self, NSSelectorFromString(sel))!, vorher)

    pruefe(daneben == 0, "jede Antwort kommt auf dem Hauptthread", "\(daneben) nicht")

    // Der ganze Weg über die Brücke; die Bühne merkt nichts davon.
    let p = await oeffne("Größen & Maße/ohne.html")
    geoeffnet = []
    let ort = await js(p.stageView, schritt)
    _ = await js(p.stageView, "frag('R',{tu:'zeige',k:'7a'})")
    _ = await bis(3, p.stageView, "R !== '…'", "true")
    pruefe(await js(p.stageView, "R") == "{\"fehler\":\"nichts\"}", "Brücke: noch nichts zu zeigen", await js(p.stageView, "R"))
    _ = await js(p.stageView, "frag('R',{tu:'pdf',k:'7a',doc:JSON.stringify(\(D("Brücke")))})")
    _ = await bis(40, p.stageView, "R !== '…'", "true")
    let r = await js(p.stageView, "R")
    pruefe(r.contains("\"ok\":true") && r.contains("\"pfad\":\"7a – Brücke – \(tag).pdf\""), "Brücke: pdf, genannt wird nur der Name", r)
    pruefe(await js(p.stageView, "DRUCKT + '|' + document.body.innerText.indexOf('Blatt 1') + '|' + (localStorage.getItem('typstage:druckprobe')||'')") == "0|-1|", "… die Bühne wurde nicht gedruckt, und nichts ist gespeichert")
    pruefe(await js(p.stageView, schritt) == ort, "… und steht, wo sie stand")
    _ = await js(p.stageView, "frag('R',{tu:'zeige',k:'7a'})")
    _ = await bis(3, p.stageView, "R !== '…'", "true")
    pruefe(geoeffnet == ["finder:7a – Brücke – \(tag).pdf"], "Brücke: zeige", geoeffnet.joined(separator: " "))
    geoeffnet = []
    await zu(p)
}
