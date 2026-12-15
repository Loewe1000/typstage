// iPad als Fernbedienung.
//
// Das iPad bekommt keine eigene App, sondern die Sprecheransicht des Decks selbst:
// Safari lädt die .html über einen kleinen Server dieser App mit `#speaker`, also
// mit Notizen, nächster Folie, Uhr und Stift. Dafür muss nur der Kanal anders
// laufen. typstage koppelt Bühne und Pult über `window.opener` und `postMessage`;
// eine Weiche (`hubShim`) gibt jeder Ansicht statt des echten Gegenfensters einen
// MessagePort, dessen `postMessage` die Nachricht an die App schickt – aus den
// WebViews über einen Script-Message-Handler, vom iPad über einen WebSocket. Die
// App verteilt: was die Bühne sagt, geht an alle Pulte; was ein Pult sagt, an die
// Bühne (und Seitenwechsel und Tinte auch an die anderen Pulte).
//
// Zwei Pulte an einer Bühne sieht typstage nicht vor. Dass es trotzdem geht, liegt
// daran, dass die Bühne jede Begrüßung beantwortet und die App die Antwort an alle
// verteilt; `gehe` muss die App selbst weitergeben, weil die Bühne einen fremden
// Seitenwechsel nicht zurückmeldet.

import AppKit
import Network
import CoreImage
import SystemConfiguration

// MARK: - Die Weiche im Deck

/// Kanäle, die ein Pult auch an die anderen Pulte weitergibt: alles, was die
/// Bühne nicht von sich aus an alle zurückmeldet. Schwarz, Einfrieren und Uhr
/// (`sicht`) brauchen das nicht – die Bühne schickt ihren Stand jede Sekunde mit
/// der Begrüßung, und jedes Pult gleicht sich daran an. Nicht dabei: `hallo`
/// (nur die Bühne antwortet), `medien*`, `uhrziffer`, `klang` (Befehle an die Bühne,
/// die ein zweites Pult falsch ausführen würde).
let speakerRelayKinds: Set<String> = ["gehe", "tinte", "tintestand", "textbox", "adaptiv"]

/// `transport` setzt `hub.send` (ausgehend) und ruft `hub.recv` (eingehend).
func hubShim(transport: String) -> String {
    """
    (function(){
      if (window.__tsHub) return;
      var ch = new MessageChannel(), port = ch.port1, hub = {};
      window.__tsHub = hub;
      // typstage prüft `deck` = Pfad + Folien- und Schrittzahl. Der Pfad ist auf
      // Mac und iPad verschieden; die Zahlen müssen stimmen.
      function eigenesDeck() {
        var t = window.typstage;
        return t && t.slides && t.steps
          ? location.pathname + "|" + t.slides.length + "." + t.steps.length : null;
      }
      function zahlen(d) { d = String(d); var i = d.lastIndexOf("|"); return i < 0 ? "" : d.slice(i); }
      port.postMessage = function (m) { try { hub.send(JSON.stringify(m)); } catch (e) {} };
      port.focus = function () {};
      try { window.opener = port; } catch (e) {}
      if (window.opener !== port) {
        try { Object.defineProperty(window, "opener", { value: port, configurable: true, writable: true }); } catch (e) {}
      }
      hub.recv = function (d) {
        if (typeof d === "string") { try { d = JSON.parse(d); } catch (e) { return; } }
        if (!d || d.typstage !== 1) return;
        var mein = eigenesDeck();
        if (!mein || zahlen(d.deck) !== zahlen(mein)) return;
        d.deck = mein;
        window.dispatchEvent(new MessageEvent("message", { data: d, source: port }));
      };
      \(transport)
    })();
    """
}

let nativeTransport = """
hub.send = function (s) { window.webkit.messageHandlers.typstageHub.postMessage(s); };
"""

/// Zwei große Blätterknöpfe fürs iPad: ohne Tastatur gibt es sonst keinen Weg
/// weiter, denn ein Tipp auf die Folie gehört dem Stift. Sie lösen dieselben
/// Pfeiltasten aus wie eine Tastatur, also auch die Sonderfälle (cue-Folien).
let remoteControls = """
(function(){
  function taste(k) { window.dispatchEvent(new KeyboardEvent("keydown", { key: k, bubbles: true })); }
  function knopf(text, k, titel) {
    var b = document.createElement("button");
    b.textContent = text; b.title = titel; b.setAttribute("aria-label", titel);
    b.style.cssText = "width:76px;height:60px;border:0;border-radius:16px;font:600 30px -apple-system,sans-serif;" +
      "color:#fff;background:rgba(235,94,40,.92);box-shadow:0 4px 14px rgba(0,0,0,.35);" +
      "touch-action:manipulation;-webkit-tap-highlight-color:transparent";
    b.addEventListener("pointerdown", function (e) { e.preventDefault(); e.stopPropagation(); taste(k);
      b.style.transform = "scale(.94)"; setTimeout(function(){ b.style.transform = ""; }, 120); });
    b.addEventListener("click", function (e) { e.preventDefault(); e.stopPropagation(); });
    return b;
  }
  function bau() {
    var leiste = document.createElement("div");
    leiste.style.cssText = "position:fixed;right:14px;bottom:calc(14px + env(safe-area-inset-bottom));" +
      "z-index:2147483646;display:flex;gap:10px";
    leiste.appendChild(knopf("‹", "ArrowLeft", "Zurück"));
    leiste.appendChild(knopf("›", "ArrowRight", "Weiter"));
    document.body.appendChild(leiste);
  }
  if (document.body) bau(); else addEventListener("DOMContentLoaded", bau);
})();
"""

func webSocketTransport(port: UInt16, token: String) -> String {
    """
    var ws = null, weg = 0, marke = null, schonDa = false, zuletzt = 0, sitzung = null, pruefen = false;
    hub.send = function (s) { if (ws && ws.readyState === 1) ws.send(s); };
    function melde(an) {
      // Für die iPad-App: sie zeigt den Stand der Verbindung in ihrer Leiste.
      try { window.dispatchEvent(new CustomEvent("tshub", { detail: { verbunden: an } })); } catch (e) {}
    }
    function zeige(an) {
      if (!marke && document.body) {
        marke = document.createElement("div");
        marke.textContent = "Keine Verbindung zum Mac";
        marke.style.cssText = "position:fixed;top:10px;left:50%;transform:translateX(-50%);z-index:2147483647;" +
          "background:#c0392b;color:#fff;font:600 14px -apple-system,sans-serif;padding:6px 14px;" +
          "border-radius:999px;pointer-events:none;display:none";
        document.body.appendChild(marke);
      }
      if (marke) marke.style.display = an ? "block" : "none";
    }
    function weg_() { melde(false); if (++weg > 2) zeige(true); setTimeout(verbinde, 1000); }
    function verbinde() {
      ws = new WebSocket("ws://" + location.hostname + ":\(port)/");
      ws.onopen = function () {
        // War die Leitung schon einmal offen, hat dieses Pult vielleicht etwas verpasst
        // (Folie, Tinte, Textfelder). Das entscheidet die erste Begrüßung der Bühne.
        pruefen = schonDa;
        schonDa = true;
        weg = 0; zuletzt = Date.now(); zeige(false); melde(true);
        ws.send(JSON.stringify({ hub: "auth", token: "\(token)" }));
      };
      ws.onmessage = function (e) {
        zuletzt = Date.now();
        var d; try { d = JSON.parse(e.data); } catch (x) { return; }
        if (d && d.hub === "navigate") { location.replace(d.url); return; }
        if (d && d.sitzung != null) {
          // Dieselbe Bühne wie vorher: frisch laden, damit das Pult ihren Stand übernimmt;
          // sonst schickte der nächste Tipp den Beamer auf die alte Folie zurück.
          // Eine neue Bühne (Mac-App neu gestartet) bekommt dagegen den Stand dieses Pults.
          if (pruefen && d.sitzung === sitzung) { location.reload(); return; }
          pruefen = false;
          sitzung = d.sitzung;
        }
        hub.recv(d);
      };
      ws.onclose = function () { ws = null; weg_(); };
    }
    // Eine tote Leitung (Mac schläft, WLAN gewechselt) meldet sich nicht von selbst.
    // Die Bühne antwortet jede Sekunde auf das `hallo` des Pults; bleibt das aus, zu.
    setInterval(function () {
      if (ws && ws.readyState === 1 && Date.now() - zuletzt > 4000) {
        // Der Abbau einer toten Leitung dauert; nicht darauf warten.
        var alt = ws; ws = null;
        alt.onclose = null; alt.onmessage = null;
        try { alt.close(); } catch (x) {}
        weg_();
      }
    }, 1000);
    verbinde();
    """
}

// MARK: - Server

/// Wer die Nachrichten der iPads bekommt: die gerade laufende Präsentation.
protocol RemoteHost: AnyObject {
    var remoteFileURL: URL { get }
    func remoteIncoming(_ json: String)
}

final class RemoteServer {
    static let preferredPort: UInt16 = 8137
    /// Was neben dem Deck ausgeliefert wird: Bilder, Video, Ton, Schriften, Skripte, Daten.
    static let erlaubt: Set<String> = ["png", "jpg", "jpeg", "gif", "webp", "avif", "svg", "ico",
        "mp4", "m4v", "mov", "webm", "mp3", "m4a", "aac", "wav", "ogg", "oga", "opus", "vtt",
        "woff", "woff2", "ttf", "otf", "css", "js", "mjs", "json", "wasm", "ggb", "glb", "gltf", "pdf"]

    let token: String
    /// Öffentliche Kennung für Bonjour: damit findet die iPad-App diesen Mac wieder,
    /// wenn sich seine IP geändert hat. Kein Geheimnis – das ist der Token.
    let instanceID: String
    private var http: NWListener?
    private var ws: NWListener?
    private(set) var httpPort: UInt16 = 0
    private(set) var wsPort: UInt16 = 0
    private var clients: [ObjectIdentifier: (conn: NWConnection, authed: Bool)] = [:]
    weak var host: RemoteHost? { didSet { if oldValue !== host { navigateAll() } } }
    var onChange: (() -> Void)?
    var running: Bool { http != nil }

    var connectedCount: Int { clients.values.filter { $0.authed }.count }

    init() {
        let d = UserDefaults.standard
        if let t = d.string(forKey: "remoteToken"), !t.isEmpty { token = t } else {
            let chars = Array("abcdefghjkmnpqrstuvwxyz23456789")
            token = String((0..<10).map { _ in chars.randomElement()! })
            d.set(token, forKey: "remoteToken")
        }
        if let i = d.string(forKey: "remoteID"), !i.isEmpty { instanceID = i } else {
            instanceID = UUID().uuidString.prefix(8).lowercased()
            d.set(instanceID, forKey: "remoteID")
        }
    }

    static var macName: String { Host.current().localizedName ?? "Mac" }

    /// Eingeschaltet bleibt eingeschaltet, auch über einen Neustart: dann findet
    /// ein Lesezeichen auf dem iPad den Mac, ohne dass jemand erst das Menü öffnet.
    static var wasOn: Bool { UserDefaults.standard.bool(forKey: "remoteOn") }

    func start() {
        UserDefaults.standard.set(true, forKey: "remoteOn")
        guard http == nil else { return }
        listen(port: Self.preferredPort, websocket: false)
        listen(port: Self.preferredPort + 1, websocket: true)
    }

    func stop() {
        UserDefaults.standard.set(false, forKey: "remoteOn")
        http?.cancel(); ws?.cancel(); http = nil; ws = nil
        clients.values.forEach { $0.conn.cancel() }
        clients.removeAll()
        httpPort = 0; wsPort = 0
        onChange?()
    }

    /// Startet einen Listener. Erst auf dem festen Port (dann bleibt die Adresse
    /// auf dem iPad gleich); ist der belegt, scheitert erst `start` – dann noch
    /// einmal auf irgendeinem freien.
    private func listen(port: UInt16?, websocket: Bool) {
        let params = NWParameters.tcp
        params.allowLocalEndpointReuse = true
        if websocket {
            let o = NWProtocolWebSocket.Options()
            o.autoReplyPing = true
            params.defaultProtocolStack.applicationProtocols.insert(o, at: 0)
        }
        let fest = port.flatMap { NWEndpoint.Port(rawValue: $0) }
        let made = fest.map { try? NWListener(using: params, on: $0) } ?? (try? NWListener(using: params))
        guard let l = made ?? (try? NWListener(using: params)) else { return }
        if websocket { ws = l } else {
            http = l
            // Bonjour: nur die Kennung und der Name, nie der Token.
            l.service = NWListener.Service(name: Self.macName, type: "_typstage._tcp", domain: nil,
                                           txtRecord: NWTXTRecord(["id": instanceID]))
        }
        l.stateUpdateHandler = { [weak self, weak l] st in
            guard let self, let l else { return }
            switch st {
            case .ready:
                let p = l.port?.rawValue ?? 0
                if websocket { self.wsPort = p } else { self.httpPort = p }
                self.onChange?()
            case .failed:
                l.cancel()
                // Nur wenn dieser Listener noch der aktuelle ist (nicht nach stop()).
                let aktuell = websocket ? self.ws === l : self.http === l
                guard aktuell else { return }
                if websocket { self.ws = nil } else { self.http = nil }
                if port != nil { self.listen(port: nil, websocket: websocket) }
                else { self.onChange?() }
            default: break
            }
        }
        l.newConnectionHandler = { [weak self] c in
            guard let self else { return }
            if websocket { self.acceptWS(c) } else { self.acceptHTTP(c) }
        }
        l.start(queue: .main)
    }

    // MARK: Adresse

    /// Die IPv4-Adresse im WLAN/LAN (en*), ohne Link-Local.
    static func lanAddress() -> String? {
        var list: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&list) == 0, let first = list else { return nil }
        defer { freeifaddrs(list) }
        var found: [(String, String)] = []
        for p in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let a = p.pointee
            guard let sa = a.ifa_addr, sa.pointee.sa_family == UInt8(AF_INET),
                  (a.ifa_flags & UInt32(IFF_UP)) != 0, (a.ifa_flags & UInt32(IFF_LOOPBACK)) == 0
            else { continue }
            var buf = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            getnameinfo(sa, socklen_t(sa.pointee.sa_len), &buf, socklen_t(buf.count), nil, 0, NI_NUMERICHOST)
            let ip = String(cString: buf), name = String(cString: a.ifa_name)
            if ip.hasPrefix("169.254.") { continue }
            found.append((name, ip))
        }
        return (found.first { $0.0.hasPrefix("en") } ?? found.first)?.1
    }

    static func bonjourName() -> String? {
        guard let n = SCDynamicStoreCopyLocalHostName(nil) as String? else { return nil }
        return n + ".local"
    }

    func entryURL(host h: String? = RemoteServer.lanAddress()) -> String? {
        guard let h, httpPort != 0 else { return nil }
        return "http://\(h):\(httpPort)/\(token)/"
    }

    // MARK: WebSocket

    private func acceptWS(_ c: NWConnection) {
        let id = ObjectIdentifier(c)
        clients[id] = (c, false)
        c.stateUpdateHandler = { [weak self] st in
            switch st {
            case .failed, .cancelled:
                self?.clients[id] = nil
                self?.onChange?()
            default: break
            }
        }
        c.start(queue: .main)
        receiveWS(c)
    }

    private func receiveWS(_ c: NWConnection) {
        c.receiveMessage { [weak self] data, _, _, err in
            guard let self else { return }
            if err != nil { c.cancel(); return }
            if let data, let s = String(data: data, encoding: .utf8) { self.handleWS(s, from: c) }
            self.receiveWS(c)
        }
    }

    private func handleWS(_ s: String, from c: NWConnection) {
        let id = ObjectIdentifier(c)
        guard let entry = clients[id] else { return }
        if !entry.authed {
            if let d = s.data(using: .utf8),
               let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
               o["hub"] as? String == "auth", o["token"] as? String == token {
                clients[id] = (c, true)
                onChange?()
            } else { c.cancel() }
            return
        }
        // Nur echte typstage-Nachrichten, neu serialisiert: der Text landet im Mac in
        // `evaluateJavaScript` und darf dort kein Skript sein.
        guard let d = s.data(using: .utf8),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              (o["typstage"] as? NSNumber)?.intValue == 1, o["kanal"] is String,
              let rein = try? JSONSerialization.data(withJSONObject: o),
              let sauber = String(data: rein, encoding: .utf8) else { return }
        host?.remoteIncoming(sauber)
        // Seitenwechsel, Tinte, Textfelder auch an die anderen iPads.
        if let k = kanal(of: sauber), speakerRelayKinds.contains(k) { broadcast(sauber, except: c) }
    }

    func broadcast(_ s: String, except: NWConnection? = nil) {
        let meta = NWProtocolWebSocket.Metadata(opcode: .text)
        let ctx = NWConnection.ContentContext(identifier: "ts", metadata: [meta])
        let data = Data(s.utf8)
        for (_, e) in clients where e.authed && e.conn !== except {
            e.conn.send(content: data, contentContext: ctx, isComplete: true,
                        completion: .contentProcessed { _ in })
        }
    }

    /// Alle iPads auf den Einstieg schicken: der leitet aufs aktuelle Deck weiter.
    func navigateAll() {
        broadcast("{\"hub\":\"navigate\",\"url\":\"/\(token)/\"}")
    }

    // MARK: HTTP

    private func acceptHTTP(_ c: NWConnection) {
        c.start(queue: .main)
        readRequest(c, buffer: Data())
    }

    private func readRequest(_ c: NWConnection, buffer: Data) {
        c.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, done, err in
            guard let self else { return }
            var buf = buffer
            if let data { buf.append(data) }
            if let end = buf.range(of: Data("\r\n\r\n".utf8)) {
                let head = String(decoding: buf[..<end.lowerBound], as: UTF8.self)
                self.respond(c, head: head)
            } else if err != nil || done || buf.count > 65536 {
                c.cancel()
            } else {
                self.readRequest(c, buffer: buf)
            }
        }
    }

    private func respond(_ c: NWConnection, head: String) {
        let lines = head.components(separatedBy: "\r\n")
        let parts = lines.first?.split(separator: " ") ?? []
        guard parts.count >= 2, parts[0] == "GET" || parts[0] == "HEAD" else {
            return send(c, status: "405 Method Not Allowed", type: "text/plain", body: Data("405".utf8))
        }
        let headOnly = parts[0] == "HEAD"
        var range: String?
        var isApp = false
        for l in lines.dropFirst() {
            let low = l.lowercased()
            if low.hasPrefix("range:") { range = l.dropFirst(6).trimmingCharacters(in: .whitespaces) }
            // Die iPad-App hat eigene Knöpfe; die schwebenden Web-Knöpfe gibt es nur für Safari.
            if low.hasPrefix("user-agent:"), low.contains("typstageremote/") { isApp = true }
        }
        var path = String(parts[1])
        if let q = path.firstIndex(of: "?") { path = String(path[..<q]) }
        let comps = path.split(separator: "/", omittingEmptySubsequences: true).map(String.init)
        guard comps.first == token else {
            return send(c, status: "404 Not Found", type: "text/plain", body: Data("Nicht gefunden".utf8))
        }
        if comps.count == 2, comps[1] == "hub.json" {
            var o: [String: Any] = ["id": instanceID, "name": Self.macName, "ws": wsPort]
            if let h = host { o["deck"] = h.remoteFileURL.deletingPathExtension().lastPathComponent }
            let body = (try? JSONSerialization.data(withJSONObject: o)) ?? Data("{}".utf8)
            return send(c, status: "200 OK", type: "application/json", body: body,
                        extra: ["Cache-Control: no-store"])
        }
        guard let host else {
            return send(c, status: "200 OK", type: "text/html; charset=utf-8", body: Data(waitingPage.utf8))
        }
        let deck = host.remoteFileURL
        let dir = deck.deletingLastPathComponent().resolvingSymlinksInPath()
        if comps.count == 1 {
            let name = deck.lastPathComponent.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ""
            return send(c, status: "302 Found", type: "text/plain", body: Data(),
                        extra: ["Location: /\(token)/\(name)#speaker"])
        }
        let rel = comps.dropFirst().map { $0.removingPercentEncoding ?? $0 }.joined(separator: "/")
        let file = dir.appendingPathComponent(rel).resolvingSymlinksInPath()
        let istDeck = file.path == deck.resolvingSymlinksInPath().path
        // Neben dem Deck nur, was eine Folie einbinden kann – nicht den ganzen Ordner.
        guard file.path.hasPrefix(dir.path + "/"),
              istDeck || Self.erlaubt.contains(file.pathExtension.lowercased()),
              !file.pathComponents.contains(where: { $0.hasPrefix(".") }),
              FileManager.default.isReadableFile(atPath: file.path) else {
            return send(c, status: "404 Not Found", type: "text/plain", body: Data("Nicht gefunden".utf8))
        }
        if istDeck {
            guard let html = try? String(contentsOf: file, encoding: .utf8) else {
                return send(c, status: "500 Internal Server Error", type: "text/plain", body: Data())
            }
            let body = Data(inject(into: html, controls: !isApp).utf8)
            return send(c, status: "200 OK", type: "text/html; charset=utf-8",
                        body: headOnly ? Data() : body, extra: ["Cache-Control: no-store"],
                        length: body.count)
        }
        serveFile(c, file: file, range: range, headOnly: headOnly)
    }

    private func inject(into html: String, controls: Bool) -> String {
        let script = "<meta name=\"apple-mobile-web-app-capable\" content=\"yes\">"
            + "<meta name=\"mobile-web-app-capable\" content=\"yes\">"
            + "<script>" + hubShim(transport: webSocketTransport(port: wsPort, token: token))
            + "</script>" + (controls ? "<script>" + remoteControls + "</script>" : "")
        if let r = html.range(of: "<head", options: .caseInsensitive),
           let close = html[r.upperBound...].firstIndex(of: ">") {
            var s = html
            s.insert(contentsOf: script, at: s.index(after: close))
            return s
        }
        if let r = html.range(of: "<script", options: .caseInsensitive) {
            var s = html
            s.insert(contentsOf: script, at: r.lowerBound)
            return s
        }
        return script + html
    }

    private func serveFile(_ c: NWConnection, file: URL, range: String?, headOnly: Bool) {
        guard let fh = try? FileHandle(forReadingFrom: file),
              let size = (try? FileManager.default.attributesOfItem(atPath: file.path)[.size]) as? Int
        else { return send(c, status: "404 Not Found", type: "text/plain", body: Data()) }
        defer { try? fh.close() }
        let type = mimeType(file.pathExtension)
        // Safari spielt Videos nur mit Range-Anfragen ab.
        if let range, range.hasPrefix("bytes="), size > 0 {
            let spec = range.dropFirst(6).split(separator: ",").first.map(String.init) ?? ""
            let ab = spec.split(separator: "-", omittingEmptySubsequences: false).map(String.init)
            var a = 0, b = size - 1
            if ab.count == 2 {
                if ab[0].isEmpty, let n = Int(ab[1]) { a = max(0, size - n) }
                else {
                    a = Int(ab[0]) ?? 0
                    if let e = Int(ab[1]) { b = min(e, size - 1) }
                    else { b = min(size - 1, a + 8 * 1024 * 1024 - 1) }
                }
            }
            guard a <= b, a < size else {
                return send(c, status: "416 Range Not Satisfiable", type: type, body: Data(),
                            extra: ["Content-Range: bytes */\(size)"])
            }
            try? fh.seek(toOffset: UInt64(a))
            let body = headOnly ? Data() : (try? fh.read(upToCount: b - a + 1)) ?? Data()
            return send(c, status: "206 Partial Content", type: type, body: body,
                        extra: ["Content-Range: bytes \(a)-\(b)/\(size)", "Accept-Ranges: bytes"],
                        length: b - a + 1)
        }
        let body = headOnly ? Data() : (try? fh.readToEnd()) ?? Data()
        send(c, status: "200 OK", type: type, body: body, extra: ["Accept-Ranges: bytes"], length: size)
    }

    private func send(_ c: NWConnection, status: String, type: String, body: Data,
                      extra: [String] = [], length: Int? = nil) {
        var h = "HTTP/1.1 \(status)\r\nContent-Type: \(type)\r\nContent-Length: \(length ?? body.count)\r\n"
        h += "Connection: close\r\n"
        for e in extra { h += e + "\r\n" }
        h += "\r\n"
        var out = Data(h.utf8)
        out.append(body)
        c.send(content: out, isComplete: true, completion: .contentProcessed { _ in c.cancel() })
    }

    private var waitingPage: String {
        """
        <!DOCTYPE html><html lang="de"><head><meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <meta name="apple-mobile-web-app-capable" content="yes">
        <meta http-equiv="refresh" content="2"><title>Typstage</title>
        <style>body{margin:0;height:100vh;display:grid;place-items:center;background:#1a2430;
        color:#c9d1db;font:500 20px -apple-system,sans-serif;text-align:center}
        b{display:block;color:#eb5e28;font-size:28px;margin-bottom:8px}</style></head>
        <body><div><b>Typstage</b>Auf dem Mac ist keine Präsentation geöffnet.<br>
        Diese Seite verbindet sich von selbst.</div></body></html>
        """
    }
}

func kanal(of json: String) -> String? {
    // Schneller als ganz zu parsen: "kanal":"…" steht flach im Objekt.
    guard let r = json.range(of: "\"kanal\":\"") else { return nil }
    let rest = json[r.upperBound...]
    guard let e = rest.firstIndex(of: "\"") else { return nil }
    return String(rest[..<e])
}

func mimeType(_ ext: String) -> String {
    switch ext.lowercased() {
    case "html", "htm": return "text/html; charset=utf-8"
    case "js", "mjs": return "text/javascript; charset=utf-8"
    case "css": return "text/css; charset=utf-8"
    case "json": return "application/json"
    case "svg": return "image/svg+xml"
    case "png": return "image/png"
    case "jpg", "jpeg": return "image/jpeg"
    case "gif": return "image/gif"
    case "webp": return "image/webp"
    case "avif": return "image/avif"
    case "mp4", "m4v": return "video/mp4"
    case "mov": return "video/quicktime"
    case "webm": return "video/webm"
    case "mp3": return "audio/mpeg"
    case "m4a": return "audio/mp4"
    case "wav": return "audio/wav"
    case "ogg": return "audio/ogg"
    case "vtt": return "text/vtt"
    case "pdf": return "application/pdf"
    case "woff": return "font/woff"
    case "woff2": return "font/woff2"
    case "ttf": return "font/ttf"
    case "otf": return "font/otf"
    case "ggb": return "application/vnd.geogebra.file"
    default: return "application/octet-stream"
    }
}

func qrCode(_ text: String, size: CGFloat) -> NSImage? {
    guard let f = CIFilter(name: "CIQRCodeGenerator") else { return nil }
    f.setValue(Data(text.utf8), forKey: "inputMessage")
    f.setValue("M", forKey: "inputCorrectionLevel")
    guard let out = f.outputImage else { return nil }
    let scale = size / out.extent.width * 2   // @2x
    let img = out.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
    let rep = NSCIImageRep(ciImage: img)
    let ns = NSImage(size: NSSize(width: size, height: size))
    ns.addRepresentation(rep)
    return ns
}
