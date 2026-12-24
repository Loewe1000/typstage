// Prüft die Mac-App im laufenden Zustand, ohne ein sichtbares Fenster.
//
// Übersetzt werden die echten Quellen (nur ohne die letzten Zeilen von main.swift und
// mit eigenen Ports, siehe pruefe.sh). Was nach außen wirkte – Fenster zeigen, Programme
// öffnen, Töne, Bildschirme –, ist hier zur Laufzeit ausgetauscht und wird aufgeschrieben.
// Jeder Abschnitt nennt den Fehler, gegen den er steht; `./pruefe.sh` mit
// QUELLEN=<älterer Stand von Sources> zeigt, dass er ohne die Behebung rot ist.

import AppKit
import Network
import WebKit

setbuf(stdout, nil)
// Über die Umgebung: Argumente hielte AppKit für Dateien, die zu öffnen sind.
let umgebung = ProcessInfo.processInfo.environment
let arbeit = URL(fileURLWithPath: umgebung["PRUEF_DECKS"]!, isDirectory: true)
let fremdURL = umgebung["PRUEF_FREMD"]!
let nurDiese = umgebung["PRUEF_NUR"] ?? ""

// MARK: Austausch

var geoeffnet: [String] = []
var zweiter: NSScreen?
/// So lange lässt der Server auf jede Antwort warten; steht für das WLAN (pruefe.sh).
var pruefVerzug = 0.0
var fragen = 0, antwort = NSApplication.ModalResponse.alertSecondButtonReturn

final class Beamer: NSScreen {
    override var frame: NSRect { NSRect(x: 6000, y: 0, width: 1280, height: 720) }
    override var visibleFrame: NSRect { frame }
    override var localizedName: String { "Beamer" }
}

/// Einer für den ganzen Lauf: AppKit verträgt nicht, dass er wieder abgeräumt wird.
let derBeamer = Beamer()

func tausche(_ k: AnyClass, _ s: String, _ block: Any) {
    method_setImplementation(class_getInstanceMethod(k, NSSelectorFromString(s))!, imp_implementationWithBlock(block))
}

/// Steht in den Quellen der App anstelle von `NSScreen.screens` (pruefe.sh); AppKit
/// selbst darf den falschen Bildschirm nicht sehen, dafür weiß er zu wenig.
func pruefSchirme() -> [NSScreen] { [NSScreen.screens[0]] + (zweiter.map { [$0] } ?? []) }
/// Steht an der Stelle von `CGDisplayIsInMirrorSet`: diese Bildschirme werden gespiegelt.
var gespiegelte: Set<UInt32> = []
func pruefSpiegel(_ nr: UInt32) -> boolean_t { gespiegelte.contains(nr) ? 1 : 0 }
let echtVor = unsafeBitCast(
    class_getMethodImplementation(NSWindow.self, #selector(NSWindow.orderFrontRegardless))!,
    to: (@convention(c) (NSWindow, Selector) -> Void).self)
/// Gezeigt wird durchsichtig und unklickbar: WebKit hält die Seite so für sichtbar.
func vor(_ w: NSWindow) {
    w.alphaValue = 0
    w.ignoresMouseEvents = true
    echtVor(w, #selector(NSWindow.orderFrontRegardless))
}
tausche(NSWindow.self, "orderFrontRegardless", { w in vor(w) } as @convention(block) (NSWindow) -> Void)
tausche(NSWindow.self, "makeKeyAndOrderFront:", { w, _ in vor(w) } as @convention(block) (NSWindow, AnyObject?) -> Void)
tausche(NSScreen.self, "isEqual:", { a, b in
    a === b || !(a is Beamer) && !(b is Beamer) && (b as? NSScreen)?.frame == a.frame
} as @convention(block) (NSScreen, AnyObject?) -> Bool)
tausche(NSWorkspace.self, "openURL:",
        { _, u in geoeffnet.append(u.absoluteString); return true } as @convention(block) (AnyObject, URL) -> Bool)
tausche(NSWorkspace.self, "activateFileViewerSelectingURLs:",
        { _, u in geoeffnet.append("finder:" + (u.first?.lastPathComponent ?? "")) } as @convention(block) (AnyObject, [URL]) -> Void)
tausche(NSAlert.self, "runModal", { _ in fragen += 1; return antwort } as @convention(block) (NSAlert) -> NSApplication.ModalResponse)
tausche(NSDocumentController.self, "noteNewRecentDocumentURL:", { _, _ in } as @convention(block) (AnyObject, URL) -> Void)

/// Stürzt eine Ansicht von selbst ab, erklärt das jedes Rot danach.
let abgestuerzt = NSSelectorFromString("webViewWebContentProcessDidTerminate:")
let wieSonst = unsafeBitCast(class_getMethodImplementation(Presentation.self, abgestuerzt)!,
                             to: (@convention(c) (Presentation, Selector, WKWebView) -> Void).self)
tausche(Presentation.self, "webViewWebContentProcessDidTerminate:", { p, v in
    print("  --   Web-Prozess beendet: " + (v === p.stageView ? "Bühne" : "Pult"))
    wieSonst(p, abgestuerzt, v)
} as @convention(block) (Presentation, WKWebView) -> Void)

// MARK: Werkzeug

var rot = 0
let beginn = ProcessInfo.processInfo.systemUptime
func pruefe(_ gut: Bool, _ was: String, _ mess: String = "") {
    if !gut { rot += 1 }
    if umgebung["PRUEF_ZEIT"] == "1" { print(String(format: "%6.1f", ProcessInfo.processInfo.systemUptime - beginn), terminator: "") }
    print((gut ? "  gut  " : "  ROT  ") + was + (mess.isEmpty ? "" : "  [\(mess)]"))
}
func warte(_ s: Double) async { try? await Task.sleep(nanoseconds: UInt64(s * 1e9)) }
@MainActor func js(_ v: WKWebView?, _ s: String) async -> String {
    guard let v else { return "nil" }
    return await withCheckedContinuation { k in
        v.evaluateJavaScript("String(\(s))") { r, e in k.resume(returning: r as? String ?? "FEHLER") }
    }
}
@MainActor func bis(_ frist: Double, _ v: WKWebView?, _ s: String, _ soll: String) async -> Bool {
    let ab = Date()
    repeat {
        if await js(v, s) == soll { return true }
        await warte(0.1)
    } while Date().timeIntervalSince(ab) < frist
    return false
}
@MainActor func bis(_ frist: Double, _ f: () -> Bool) async -> Bool {
    let ab = Date()
    while !f() { if Date().timeIntervalSince(ab) > frist { return false }; await warte(0.05) }
    return true
}
func hol(_ u: String, _ kopf: [String: String] = [:]) async -> (Int, Int) {
    var r = URLRequest(url: URL(string: u)!, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)
    kopf.forEach { r.setValue($1, forHTTPHeaderField: $0) }
    guard let (d, a) = try? await URLSession(configuration: .ephemeral).data(for: r) else { return (0, 0) }
    return ((a as? HTTPURLResponse)?.statusCode ?? 0, d.count)
}
func speicher() -> Int {
    var i = rusage_info_current()
    _ = withUnsafeMutablePointer(to: &i) { q in
        q.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(getpid(), RUSAGE_INFO_CURRENT, $0) }
    }
    return Int(i.ri_phys_footprint / 1_000_000)
}
let folie = "typstage.current === undefined ? location.hash : typstage.current"
let schritt = "location.hash"

@MainActor func oeffne(_ name: String) async -> Presentation {
    let u = arbeit.appendingPathComponent(name)
    delegate.open(u)
    let p = delegate.presentations.last!
    _ = await bis(15, p.stageView, "!!(window.typstage && typstage.steps)", "true")
    _ = await bis(15, p.speakerView, "!!(window.typstage && typstage.rolle === 'speaker')", "true")
    await warte(1.5)   // die Begrüßung
    return p
}
@MainActor func zu(_ p: Presentation) async { p.close(); await warte(0.3) }
/// Ein Safari auf dem iPad: eine WebView, die nur den Server kennt.
@MainActor func ipad(_ u: String, html: String? = nil) -> (WKWebView, NSWindow) {
    let v = WKWebView(frame: NSRect(x: 0, y: 0, width: 1000, height: 700))
    let w = NSWindow(contentRect: v.frame, styleMask: [.borderless], backing: .buffered, defer: false)
    w.isReleasedWhenClosed = false
    w.contentView = v
    vor(w)
    if let html { v.loadHTMLString(html, baseURL: URL(string: "http://localhost/")) }
    else { v.load(URLRequest(url: URL(string: u)!)) }
    return (v, w)
}
let klick = { (href: String) in
    "(function(){var a=[].filter.call(document.querySelectorAll('a'),function(a){return (a.getAttribute('href')||a.getAttribute('xlink:href')||'').indexOf('\(href)')===0})[0];" +
    "a.dispatchEvent(new MouseEvent('click',{bubbles:true,cancelable:true,view:window}));return 1})()"
}
let taste = { (k: String) in "document.dispatchEvent(new KeyboardEvent('keydown',{key:'\(k)',bubbles:true,cancelable:true}))" }
let banner = "[].filter.call(document.querySelectorAll('div'),function(d){return d.style.zIndex==='2147483647'&&d.style.display==='block'}).map(function(d){return d.textContent})[0]||''"

// MARK: Abschnitte

@MainActor func fremdeSeite() async {
    let p = await oeffne("fremd.html")
    let server = delegate.remote.entryURL(host: "127.0.0.1") ?? ""
    // Das erste Ziel darf sie lesen: es ist ihr eigener Server und zeigt, dass die Versuche laufen.
    let ziele = [fremdURL, arbeit.appendingPathComponent("noten.json").absoluteString, "file:///etc/hosts",
                 server + "noten.json", server + "hub.json", server + "bild.png"]
    let liste = String(decoding: try! JSONSerialization.data(withJSONObject: ziele), as: UTF8.self)
    let horche = """
    (function(){window.BEUTE={};addEventListener('message',function(e){if(e.data&&e.data.fremd)BEUTE[e.data.fremd]=e.data.beute});
    [].forEach.call(document.querySelectorAll('iframe'),function(f){f.contentWindow.postMessage({ziele:\(liste)},'*')});return 1})()
    """
    for v in [p.stageView, p.speakerView] { _ = await js(v, horche) }
    await warte(4)
    for (name, v) in [("Bühne", p.stageView), ("Pult", p.speakerView)] {
        pruefe(await js(v, "Object.keys(BEUTE).sort().join()") == "embed,frei", "\(name): beide fremden Rahmen laufen")
        let u = await js(v, "document.documentElement.dataset.uebernommen || ''")
        pruefe(u.isEmpty, "\(name): kein fremdes Skript im Vortrag", u)
        let b = await js(v, "JSON.stringify(BEUTE)")
        let o = (try? JSONSerialization.jsonObject(with: Data(b.utf8))) as? [String: [String: String]] ?? [:]
        for (rahmen, beute) in o {
            // Erreichbar ist der Handler immer; nur hören darf die App nicht auf ihn.
            let gelesen = beute.filter { !$0.value.isEmpty && !$0.key.hasPrefix("weg-") && !$0.key.hasSuffix(" " + fremdURL) && $0.key != "referrer" && $0.key != "ahnen" }
            pruefe(["fetch ", "xhr ", "rahmen "].allSatisfy { beute[$0 + fremdURL]?.isEmpty == false } && beute["weg-typstageHub"] != nil,
                   "\(name)/\(rahmen): die Versuche laufen")
            pruefe(gelesen.isEmpty, "\(name)/\(rahmen): liest weder Dateien noch den Server", "\(gelesen)")
        }
        pruefe(v?.url?.lastPathComponent == "fremd.html", "\(name): der Hauptrahmen bleibt beim Deck", v?.url?.absoluteString ?? "-")
    }
    // Die Fälschung schickt `n: 2`, also auf die dritte Folie.
    pruefe(["", "#slide-1"].contains(await js(p.stageView, schritt)), "ein fremder Rahmen blättert nicht", await js(p.stageView, schritt))
    pruefe(geoeffnet.isEmpty, "nichts von selbst nach außen geöffnet", Set(geoeffnet).sorted().joined(separator: " "))
    // Und die Weiche selbst: vom Deck aus geht es weiter, auch mit sperrigem Text.
    _ = await js(p.speakerView, taste("End"))
    pruefe(await bis(3, p.stageView, schritt, "#slide-4"), "das Pult blättert die Bühne", await js(p.stageView, schritt))
    _ = await js(p.stageView, "(addEventListener('message',function(e){if(e.data&&e.data.kanal==='probe')window.PROBE=e.data.t}),1)")
    let heikel = "\u{2028}\\\"kanal\":\"tinte\" '</script>${1}äö"
    let js_ = String(decoding: try! JSONSerialization.data(withJSONObject: [heikel]), as: UTF8.self) + "[0]"
    _ = await js(p.speakerView, "opener.postMessage({typstage:1,kanal:'probe',deck:'x|'+typstage.slides.length+'.'+typstage.steps.length,t:\(js_)})")
    let kam = await bis(2, p.stageView, "window.PROBE === \(js_)", "true")
    pruefe(kam, "sperriger Text kommt unverändert an")

    // Am iPad kommt das Deck vom Server: der Schlüssel in der Adresse darf nicht mitreisen.
    let (v, w) = ipad(server)
    _ = await bis(10, v, "!!(window.typstage && typstage.steps)", "true")
    _ = await js(v, horche)
    await warte(2.5)
    let b = await js(v, "JSON.stringify(BEUTE)")
    pruefe(b.contains("ahnen"), "iPad: fremde Rahmen laufen")
    pruefe(!b.contains(delegate.remote.token) || !b.replacingOccurrences(of: "[^\"]*/noten.json|[^\"]*/hub.json|[^\"]*/bild.png", with: "", options: .regularExpression).contains(delegate.remote.token),
           "iPad: der Schlüssel bleibt verborgen", String(b.prefix(300)))
    pruefe(!b.contains("GEHEIM") && !b.contains("lesbar"), "iPad: selbst mit Schlüssel liest eine fremde Seite nichts")
    w.contentView = nil; w.close()
    await zu(p)
}

@MainActor func links() async {
    let p = await oeffne("deck.html")
    for (href, soll) in [("material.pdf", arbeit.appendingPathComponent("material.pdf").absoluteString),
                         ("mailto:", "mailto:a@example.org"), ("lauf.command", "finder:lauf.command"),
                         ("profil.mobileconfig", "finder:profil.mobileconfig")] {
        geoeffnet = []
        _ = await js(p.speakerView, klick(href))
        await warte(0.8)
        pruefe(geoeffnet.map { $0.replacingOccurrences(of: "/private/", with: "/") } == [soll.replacingOccurrences(of: "/private/", with: "/")],
               "Link \(href): draußen geöffnet", geoeffnet.joined(separator: " "))
        pruefe(await js(p.speakerView, "typstage.rolle") == "speaker", "Link \(href): das Pult bleibt",
               p.speakerView?.url?.lastPathComponent ?? "-")
    }
    // Ein Fenster aus dem Deck heraus geht weiter (hier wie nach einer Taste).
    geoeffnet = []
    _ = await js(p.speakerView, "(window.open('https://example.org/x'),1)")
    await warte(0.5)
    pruefe(geoeffnet == ["https://example.org/x"], "window.open des Decks öffnet den Browser", geoeffnet.joined(separator: " "))
    geoeffnet = []
    await zu(p)
}

@MainActor func beamer() async {
    zweiter = derBeamer
    let p = await oeffne("deck.html")
    pruefe(p.targetScreen === zweiter && p.stageWindow.isVisible, "mit Beamer steht die Bühne dort")
    p.pickHide()
    pruefe(p.targetScreen == nil && !p.stageWindow.isVisible, "Ausblenden verbirgt sie")
    p.screensChanged()
    pruefe(p.targetScreen == nil && !p.stageWindow.isVisible, "eine Bildschirmänderung holt sie nicht zurück")
    let it = NSMenuItem(); it.representedObject = zweiter
    p.pickScreen(it)
    pruefe(p.targetScreen === zweiter && p.stageWindow.isVisible, "Auswählen holt sie zurück")
    zweiter = nil; p.screensChanged()
    pruefe(p.targetScreen == nil, "Beamer abgezogen: verborgen")
    zweiter = derBeamer; p.screensChanged()
    pruefe(p.targetScreen === zweiter, "Beamer wieder da: von selbst dorthin")
    await zu(p)

    delegate.open(arbeit.appendingPathComponent("kein.html"))
    let k = delegate.presentations.last!
    pruefe(k.targetScreen === zweiter, "kein typstage: zuerst geht auch das zum Beamer")
    _ = await bis(5) { k.speakerWindow == nil }
    k.screensChanged()
    let w = k.stageWindow!
    pruefe(w.styleMask.contains(.closable) && w.isVisible, "kein typstage: ein Fenster zum Schließen", "styleMask \(w.styleMask.rawValue)")
    pruefe(!w.frame.intersects(derBeamer.frame), "… auf dem Mac und nicht auf dem Beamer", "\(w.frame)")
    pruefe(w.level == .normal, "… nicht über der Menüleiste")
    await zu(k)
    zweiter = nil
}

/// Wird der Bildschirm mit dem Pult gespiegelt, stehen Notiz und Lösung nicht offen da.
@MainActor func spiegelung() async {
    let pultSchirm = CGMainDisplayID(), fremderSchirm: UInt32 = 4_000_000_000
    let offen = """
    (function(){function da(s){var e=document.querySelector(s);return !!e&&e.getClientRects().length>0}
    return [da('.ts-sp-notiz')?'Notiz':'-',da('.ts-sp-loesung')?'Lösung':'-',da('.ts-sp-decke')?'Decke':'-'].join(' ')})()
    """
    let loesung = "(\(taste("S").replacingOccurrences(of: "key:'S'", with: "key:'S',shiftKey:true")),1)"
    let auf = "(document.querySelector('.ts-sp-decke button').click(),1)"
    func bild(_ p: Presentation, _ soll: String, _ was: String) async {
        pruefe(await bis(3, p.speakerView, offen, soll), was, await js(p.speakerView, offen))
    }
    defer { gespiegelte = []; zweiter = nil }

    // Kein Fehlalarm: ein Bildschirm, ein erweiterter, zwei Beamer nur untereinander.
    var p = await oeffne("notiz.html")
    // Auf einem Rechner mit zwei Bildschirmen könnte das Pult auf dem anderen stehen.
    let hier = (p.speakerWindow?.screen?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? pultSchirm
    _ = await js(p.speakerView, taste("End"))
    await bild(p, "Notiz - -", "ein Bildschirm: die Notiz steht da")
    // Das Fenster ist unsichtbar, und WebKit meldet es sprunghaft als verborgen. Dann ginge
    // die Lösung zu wie bei einem Fensterwechsel; hier geht es nur um das Spiegeln.
    _ = await js(p.speakerView, "(Object.defineProperty(document,'hidden',{value:false}),document.hasFocus=function(){return true},1)")
    _ = await js(p.speakerView, loesung)
    await bild(p, "Notiz Lösung -", "… und die Lösung geht auf")
    zweiter = derBeamer; p.screensChanged()
    await warte(0.5)
    await bild(p, "Notiz Lösung -", "erweiterter Schreibtisch: nichts wird zugedeckt")
    gespiegelte = [fremderSchirm]; p.screensChanged()
    await warte(0.5)
    await bild(p, "Notiz Lösung -", "zwei Beamer spiegeln einander: nichts wird zugedeckt")

    // Umgeschaltet, während das Pult läuft.
    zweiter = nil; gespiegelte = [hier]; p.screensChanged()
    await bild(p, "- - Decke", "gespiegelt: Notiz und Lösung sind zu")
    pruefe(await js(p.speakerView, "document.querySelector('.ts-sp-decke').textContent.indexOf('gespiegelt') > 0") == "true", "… und das Pult sagt, warum")
    pruefe(p.statusField.stringValue.hasPrefix("Gespiegelt"), "… die Fensterleiste auch", p.statusField.stringValue)
    _ = await js(p.speakerView, loesung)
    await warte(0.4)
    await bild(p, "- - Decke", "⇧S zeigt die Lösung nicht")
    _ = await js(p.speakerView, auf)
    await bild(p, "Notiz - -", "ein Griff deckt die Notiz auf, die Lösung bleibt zu")
    p.screensChanged()
    await warte(0.4)
    await bild(p, "Notiz - -", "… und das gilt für diese Spiegelung")
    p.speakerView?.reload()
    await warte(0.3)
    _ = await bis(10, p.speakerView, "document.readyState + !!(window.typstage && typstage.steps)", "completetrue")
    await bild(p, "Notiz - -", "… auch nach dem Neuladen des Pults")
    gespiegelte = []; p.screensChanged()
    gespiegelte = [hier]; p.screensChanged()
    await bild(p, "- - Decke", "die nächste Spiegelung deckt wieder zu")
    gespiegelte = []; p.screensChanged()
    await bild(p, "Notiz - -", "Spiegelung zu Ende: die Notiz ist von selbst wieder da")
    pruefe(!p.statusField.stringValue.hasPrefix("Gespiegelt"), "… und die Fensterleiste schweigt", p.statusField.stringValue)
    await zu(p)

    // Schon gespiegelt, wenn das Deck aufgeht: die Notiz darf nicht erst aufblitzen.
    gespiegelte = [hier]
    p = await oeffne("notiz.html")
    pruefe(await js(p.speakerView, "window.tsGespiegelt > 0") == "true", "schon beim Laden weiß es das Pult")
    await bild(p, "- - Decke", "beim Öffnen gespiegelt: gleich zugedeckt")
    pruefe(await js(p.stageView, "!!document.querySelector('.ts-sp-decke')") == "false", "die Bühne kümmert das nicht")
    await zu(p)
    // Ohne Notiz liegt die Decke auf dem leeren Kasten; auch der Kopf deckt auf und wieder zu.
    p = await oeffne("loesung.html")
    let kopf = "document.querySelector('.ts-sp-saal').title", kopfTipp = "(document.querySelector('.ts-sp-saal').click(),1)"
    _ = await js(p.speakerView, taste("End"))
    _ = await js(p.speakerView, loesung)
    await warte(0.4)
    await bild(p, "- - Decke", "Deck ohne Notiz: die Lösung bleibt zu")
    pruefe(await js(p.speakerView, kopf).hasSuffix("tippen zum Aufdecken"), "… der Kopf nennt den Weg", await js(p.speakerView, kopf))
    _ = await js(p.speakerView, taste("."))
    _ = await bis(2, p.speakerView, "!!typstage.sprecher.schwarz()", "true")
    _ = await js(p.speakerView, kopfTipp)
    _ = await js(p.speakerView, loesung)
    await bild(p, "- Lösung -", "… ein Tipp darauf, und sie geht auf, auch bei schwarzem Beamer")
    _ = await js(p.speakerView, taste("."))
    _ = await bis(2, p.speakerView, "!!typstage.sprecher.schwarz()", "false")
    _ = await js(p.speakerView, kopfTipp)
    await bild(p, "- - Decke", "… noch einer deckt sie zu")
    await zu(p)
    // Ein Deck ohne Notiz und Lösung hat nichts zu verbergen.
    p = await oeffne("deck.html")
    pruefe(await js(p.speakerView, "document.querySelector('.ts-sp-saal').dataset.an || ''") == "", "ohne Notiz und Lösung kein Hinweis im Pult")
    await zu(p)
}

@MainActor func absturz() async {
    let p = await oeffne("deck.html")
    _ = await js(p.speakerView, taste("End"))
    _ = await bis(3, p.stageView, schritt, "#slide-4")
    func pid(_ v: WKWebView?) -> Int32 { (v?.value(forKey: "_webProcessIdentifier") as? NSNumber)?.int32Value ?? 0 }
    pruefe(!p.stageWindow.isVisible, "die Bühne ist verborgen")
    let alt = pid(p.stageView)
    if alt > 1 { kill(alt, SIGKILL) }
    _ = await bis(6) { pid(p.stageView) > 1 && pid(p.stageView) != alt }
    pruefe(await bis(6, p.stageView, "!!(window.typstage && typstage.steps)", "true"), "nach dem Absturz lädt sie neu", "Prozess \(pid(p.stageView))")
    pruefe(await bis(3, p.stageView, schritt, "#slide-4"), "… auf derselben Folie", await js(p.stageView, schritt))
    pruefe(await bis(6, p.speakerView, "typstage.rolle", "speaker"), "… und das Pult steht")
    _ = await js(p.speakerView, taste("Home"))
    pruefe(await bis(4, p.stageView, schritt, "#slide-1"), "… und das Pult steuert sie", await js(p.stageView, schritt))
    await zu(p)
}

@MainActor func neuExport() async {
    let fm = FileManager.default, ziel = arbeit.appendingPathComponent("wechsel.html")
    func lege(_ n: String) { try? fm.removeItem(at: ziel); try! fm.copyItem(at: arbeit.appendingPathComponent(n), to: ziel)
        try! fm.setAttributes([.modificationDate: Date()], ofItemAtPath: ziel.path) }
    lege("deck.html")
    let p = await oeffne("wechsel.html")
    let server = delegate.remote.entryURL(host: "127.0.0.1") ?? ""
    var (v, w) = ipad(server)
    _ = await bis(10, v, "!!(window.typstage && typstage.steps)", "true")
    await warte(1.5)
    lege("deck2.html")
    await warte(0.2)
    w.contentView = nil; w.close()
    (v, w) = ipad(server)   // WLAN weg und wieder da: das iPad lädt neu
    _ = await bis(10, v, "!!(window.typstage && typstage.steps)", "true")
    await warte(1.5)
    pruefe(await js(v, "typstage.slides.length") == "4", "das iPad bekommt den Stand der Bühne", await js(v, "typstage.slides.length") + " Folien")
    _ = await js(v, taste("End"))
    pruefe(await bis(3, p.stageView, schritt, "#slide-4"), "… und steuert sie", await js(p.stageView, schritt))

    let neu = NSSelectorFromString("menuReload:")
    pruefe(delegate.responds(to: neu), "es gibt „Präsentation neu laden“")
    if delegate.responds(to: neu) {
        NSApp.mainMenu.map { m in pruefe(m.items.contains { $0.submenu?.items.contains { $0.action == neu } ?? false }, "… im Menü") }
        p.updateStatus()
        delegate.perform(neu, with: nil)
        pruefe(await bis(8, p.stageView, "typstage.slides.length", "5"), "Bühne neu")
        pruefe(await bis(8, p.speakerView, "typstage.slides.length + typstage.rolle", "5speaker"), "Pult neu")
        pruefe(await bis(8, v, "typstage.slides.length", "5"), "iPad neu", await js(v, "[typstage.slides.length, typstage.rolle, location.href, performance.now()].join(' ')"))
        pruefe(await js(p.stageView, schritt) == "#slide-4", "… auf derselben Folie", await js(p.stageView, schritt))
        await warte(2)
        _ = await js(v, taste("End"))
        pruefe(await bis(3, p.stageView, schritt, "#slide-5"), "das iPad erreicht die neue Folie", await js(p.stageView, schritt))
        pruefe(await js(v, banner) == "", "kein Hinweis, solange alles passt")
        // Zählt nur das iPad anders, bringt es sich selbst auf den Stand der Bühne.
        _ = await js(v, "(typstage.steps.pop(),window.ALT=1)")
        pruefe(await bis(6, v, "window.ALT === undefined && !!(window.typstage && typstage.steps)", "true"), "ein iPad mit altem Stand lädt sich neu")
        await warte(2.5)
        pruefe(await js(v, banner) == "", "… und ist damit einig")
        _ = await js(p.stageView, "(typstage.steps.pop(),1)")   // jetzt die Bühne
        pruefe(await bis(8, v, "(\(banner)).indexOf('different version') > 0", "true"), "ein fremder Stand wird gemeldet", await js(v, banner))
        await warte(5)
        pruefe(await js(v, "(\(banner)).indexOf('different version') > 0") == "true", "… und bleibt stehen", await js(v, banner))
    }
    w.contentView = nil; w.close()
    await zu(p)
}

/// „Neu laden“ und die Zeichnungen: dieselbe Datei behält sie, eine neue fragt.
@MainActor func neuLadenTinte() async {
    let fm = FileManager.default, ziel = arbeit.appendingPathComponent("tinte.html")
    func lege(_ n: String) { try? fm.removeItem(at: ziel); try! fm.copyItem(at: arbeit.appendingPathComponent(n), to: ziel)
        try! fm.setAttributes([.modificationDate: Date()], ofItemAtPath: ziel.path) }
    // Ein Deck ohne `typstage.klasse`; mit ihr liegen die Striche in der Ablage (weg.swift).
    lege("alt.html")
    let p = await oeffne("tinte.html")
    _ = await js(p.speakerView, taste("ArrowRight"))
    _ = await js(p.speakerView, "[[0,1],[0,2],[2,3]].forEach(function(q){[.2,.8].forEach(function(x){typstage.sprecher.malen({n:9e6+q[1],s:q[0],f:'#f00',x:x,y:.5})})})")
    let zahl = "[0,1,2].map(function(i){return typstage.sprecher.striche(i).length}).join()"
    pruefe(await bis(3, p.stageView, zahl, "2,0,1"), "drei Striche im Saal", await js(p.stageView, zahl))
    func marken() async { for a in [p.stageView, p.speakerView] { _ = await js(a, "(window.ALT=1)") } }
    let frisch = "window.ALT === undefined && !!(window.typstage && typstage.steps)"
    await marken()
    fragen = 0
    delegate.perform(NSSelectorFromString("menuReload:"), with: nil)
    for (name, a) in [("Bühne", p.stageView), ("Pult", p.speakerView)] {
        pruefe(await bis(12, a, frisch, "true"), "unveränderte Datei: \(name) lädt neu")
    }
    await warte(2.5)
    // Erst jetzt ein iPad: eines, das schon da ist, hätte die Zeichnungen auch gehabt und
    // der Bühne zurückgegeben. Es selbst bekommt sie von ihr, obwohl das Pult nebenher grüßt.
    let (v, w) = ipad(delegate.remote.entryURL(host: "127.0.0.1") ?? "")
    _ = await bis(10, v, "!!(window.typstage && typstage.steps)", "true")
    for (name, a) in [("Bühne", p.stageView), ("Pult", p.speakerView), ("ein neues iPad", v)] {
        pruefe(await bis(3, a, zahl, "2,0,1"), "… und \(name) hat die Zeichnungen", await js(a, zahl))
    }
    pruefe(await js(p.stageView, schritt) == "#slide-2", "… auf derselben Folie", await js(p.stageView, schritt))
    pruefe(fragen == 0, "… ohne Rückfrage")

    lege("alt2.html")
    await marken()
    antwort = .alertSecondButtonReturn
    delegate.perform(NSSelectorFromString("menuReload:"), with: nil)
    await warte(3)
    pruefe(fragen == 1, "neue Datei: es wird gefragt", "\(fragen) Mal")
    pruefe(await js(p.stageView, "window.ALT + '|' + \(zahl)") == "1|2,0,1", "… und „Abbrechen“ lässt alles stehen")
    antwort = .alertFirstButtonReturn
    delegate.perform(NSSelectorFromString("menuReload:"), with: nil)
    pruefe(await bis(8, p.stageView, "typstage.slides.length", "5"), "… „Neu laden“ lädt den neuen Stand")
    w.contentView = nil; w.close()
    await zu(p)
}

/// Ein zweites Deck auf und zu, ein iPad in Safari dabei. Mit Verzug, denn über die
/// Schleife im eigenen Rechner ist die neue Seite da, bevor ihr etwas dazwischenkommt.
@MainActor func deckwechsel() async {
    let a = await oeffne("deck.html")
    let server = delegate.remote.entryURL(host: "127.0.0.1") ?? ""
    let (v, w) = ipad(server)
    _ = await bis(10, v, "!!(window.typstage && typstage.steps)", "true")
    await warte(2)
    let folien = "window.typstage && typstage.slides ? typstage.slides.length : document.body.innerText.slice(0, 20)"
    func folgt(_ soll: String) async -> Bool {
        if await bis(7, v, folien, soll) { await warte(1.2); return await js(v, folien) == soll }
        v.load(URLRequest(url: URL(string: server)!)); await warte(3)
        return false
    }
    pruefVerzug = 0.08
    var auf = 0, zurueck = 0, hin = 0
    for _ in 0..<4 {
        let b = await oeffne("deck2.html")
        if await folgt("5") { auf += 1 }
        await zu(b)
        if await folgt("4") { zurueck += 1 }
    }
    pruefe(auf == 4, "zweites Deck geöffnet: das iPad folgt", "\(auf) von 4")
    pruefe(zurueck == 4, "zweites Deck geschlossen: das iPad folgt", "\(zurueck) von 4")
    pruefVerzug = 0.15
    let b = await oeffne("deck2.html")
    _ = await folgt("5")
    for i in 0..<12 {
        await warte(Double(i % 5) * 0.2)
        delegate.remote.host = i % 2 == 0 ? a : b
        if await folgt(i % 2 == 0 ? "4" : "5") { hin += 1 }
    }
    pruefe(hin == 12, "zwischen zwei offenen Decks: das iPad folgt", "\(hin) von 12")
    _ = await js(v, taste("End"))
    pruefe(await bis(4, b.stageView, schritt, "#slide-5"), "… und steuert die Bühne", await js(b.stageView, schritt))
    pruefVerzug = 0
    w.contentView = nil; w.close()
    await zu(b); await zu(a)
}

@MainActor func leitung() async {
    // Einer nimmt an und antwortet nie, 10.255.255.1 verwirft die Pakete: beide Male hängt
    // der Aufbau. An der dritten Stelle lauscht niemand.
    let stumm = try! NWListener(using: .tcp, on: .any)
    var offen: [NWConnection] = []
    stumm.newConnectionHandler = { offen.append($0); $0.start(queue: .main) }
    stumm.start(queue: .main)
    _ = await bis(3) { (stumm.port?.rawValue ?? 0) != 0 }
    let zu = try! NWListener(using: .tcp, on: .any)
    zu.newConnectionHandler = { $0.cancel() }
    zu.start(queue: .main)
    _ = await bis(3) { (zu.port?.rawValue ?? 0) != 0 }
    let zuPort = zu.port!.rawValue
    zu.cancel()
    await warte(0.3)
    func seite(_ host: String, _ port: UInt16) -> String {
        "<html><body><script>window.typstage={slides:[1],steps:[1]};var T=Date.now();window.ZEIT='';window.VERSUCHE=0;" +
        "var W=WebSocket;window.WebSocket=function(u){VERSUCHE++;return new W(u)};" +
        "setInterval(function(){var b=\(banner);if(b&&!ZEIT)ZEIT=((Date.now()-T)/1000).toFixed(1)},100);" +
        hubShim(transport: webSocketTransport(port: port, token: "x").replacingOccurrences(of: "location.hostname", with: "'\(host)'")) +
        "</script></body></html>"
    }
    let (a, wa) = ipad("", html: seite("127.0.0.1", stumm.port!.rawValue))
    let (b, wb) = ipad("", html: seite("10.255.255.1", zuPort))
    let (c, wc) = ipad("", html: seite("127.0.0.1", zuPort))
    await warte(12)
    for (was, v) in [("stummer Mac", a), ("verworfene Pakete", b), ("abgelehnter Port", c)] {
        let t = await js(v, "ZEIT")
        pruefe((Double(t) ?? 99) < 6, "\(was): Hinweis nach wenigen Sekunden", t.isEmpty ? "keiner in 12 s" : t + " s")
        let n = await js(v, "VERSUCHE")
        pruefe((Int(n) ?? 0) >= 2, "\(was): es wird neu versucht", n + " Versuche")
    }
    for w in [wa, wb, wc] { w.contentView = nil; w.close() }
    offen.forEach { $0.cancel() }
    stumm.cancel()
}

@MainActor func dateien() async {
    let p = await oeffne("deck.html")
    let server = delegate.remote.entryURL(host: "127.0.0.1") ?? ""
    let groesse = 600 * 1024 * 1024
    var letzter = Date(), luecke = 0.0
    let t = Timer(timeInterval: 0.01, repeats: true) { _ in luecke = max(luecke, -letzter.timeIntervalSinceNow); letzter = Date() }
    RunLoop.main.add(t, forMode: .common)
    // curl statt URLSession: dessen Speicher zählte sonst mit.
    func curl(_ a: [String]) async -> String {
        await withCheckedContinuation { k in
            let q = Process(), r = Pipe()
            q.executableURL = URL(fileURLWithPath: "/usr/bin/curl"); q.arguments = ["-s", "-m", "60"] + a
            q.standardOutput = r
            q.terminationHandler = { _ in k.resume(returning: String(decoding: r.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)) }
            try! q.run()
        }
    }
    await warte(0.5)
    let vorher = speicher(); var hoch = 0
    let m = Timer(timeInterval: 0.02, repeats: true) { _ in hoch = max(hoch, speicher()) }
    RunLoop.main.add(m, forMode: .common)
    luecke = 0; letzter = Date()
    let form = "%{http_code} %{size_download}"
    for (was, extra) in [("ganz", [String]()), ("als Bereich", ["-r", "0-\(groesse - 1)"])] {
        let r = await curl(["-o", "/dev/null", "-w", form] + extra + [server + "film.mp4"])
        pruefe(r == (extra.isEmpty ? "200" : "206") + " \(groesse)", "großes Video \(was) vollständig", r)
    }
    pruefe(luecke < 0.25, "die Oberfläche läuft weiter", String(format: "längste Pause %.2f s", luecke))
    pruefe(hoch - vorher < 150, "der Speicher bleibt klein", "+\(hoch - vorher) MB")
    t.invalidate(); m.invalidate()
    // Inhalt, nicht nur Länge: Stückgrenzen und Bereiche.
    let ganz = try! Data(contentsOf: arbeit.appendingPathComponent("muster.wasm"))
    _ = await curl(["-o", arbeit.path + "/a", server + "muster.wasm"])
    pruefe((try? Data(contentsOf: arbeit.appendingPathComponent("a"))) == ganz, "Stücke ergeben die Datei")
    _ = await curl(["-o", arbeit.path + "/b", "-r", "524280-1048600", server + "muster.wasm"])
    pruefe((try? Data(contentsOf: arbeit.appendingPathComponent("b"))) == ganz[524280...1048600], "ein Bereich über die Stückgrenze")
    _ = await curl(["-o", arbeit.path + "/c", "-r", "-7", server + "muster.wasm"])
    pruefe((try? Data(contentsOf: arbeit.appendingPathComponent("c"))) == ganz.suffix(7), "die letzten Bytes")
    let kopf = await curl(["-I", server + "muster.wasm"])
    pruefe(kopf.contains("200 OK") && kopf.contains("Content-Length: \(ganz.count)"), "HEAD nennt die Länge")
    // Abgebrochen: danach geht es weiter.
    _ = await curl(["-o", "/dev/null", "-m", "0.2", "--limit-rate", "1M", server + "film.mp4"])
    pruefe(await hol(server + "leer.css") == (200, 0), "leere Datei, nach einem Abbruch")

    for (name, soll) in [("noten.json", 200), (".geheim.json", 404), ("liste.csv", 404), ("../ausserhalb.png", 404)] {
        let r = await curl(["-o", "/dev/null", "-w", "%{http_code}", "--path-as-is", server + name])
        pruefe(r == "\(soll)", "\(name): \(soll)", r)
    }
    await zu(p)
    for (name, was) in [(".versteckt/deck.html", "Deck in verstecktem Ordner"), ("verweis/deck.html", "Deck als Verknüpfung"),
                        ("Übung #3 50% (a+b)/Übung?.html", "Deck mit Sonderzeichen")] {
        let q = await oeffne(name)
        pruefe(await js(q.speakerView, "typstage.rolle") == "speaker", "\(was): das Pult lädt")
        let r = await hol(server)
        pruefe(r.0 == 200 && r.1 > 10_000, "\(was): das iPad bekommt es", "\(r)")
        if name.hasPrefix(".") { pruefe(await hol(server + "neben.json").0 == 200, "… und was daneben liegt") }
        await zu(q)
    }
    // Zuletzt, weil es die App mitnahm.
    let q = await oeffne("deck.html")
    for b in ["bytes=9223372036854775807-", "bytes=9223372036854775807-9223372036854775807"] {
        let r = await curl(["-o", "/dev/null", "-w", "%{http_code}", "-H", "Range: " + b, server + "muster.wasm"])
        pruefe(r == "416", "Bereich hinter dem Ende: 416", r)
    }
    await zu(q)
}

/// Nur auf Zuruf: hält ein Deck offen, etwa für die iPad-App im Simulator.
@MainActor func halten() async {
    let p = await oeffne("fremd.html")
    print("ADRESSE", delegate.remote.entryURL(host: "127.0.0.1") ?? "-", delegate.remote.instanceID)
    var zuletzt = ""
    for _ in 0..<1200 {
        let stand = "iPads \(delegate.remote.connectedCount), Bühne " + (await js(p.stageView, schritt))
        if stand != zuletzt { print(stand); zuletzt = stand }
        await warte(0.5)
    }
}

// MARK: Lauf

let abschnitte: [(String, @MainActor () async -> Void)] = [
    ("fremd", fremdeSeite), ("links", links), ("beamer", beamer), ("spiegel", spiegelung), ("absturz", absturz),
    ("export", neuExport), ("neuladen", neuLadenTinte), ("wechsel", deckwechsel), ("leitung", leitung), ("dateien", dateien),
] + neueAbschnitte + dateiAbschnitte + schuelerAbschnitte + abgabeAbschnitte
let delegate = AppDelegate()
_ = NSApplication.shared
// Der Start der App holte sich nach vorn und sähe nach Updates; hier macht das der Lauf.
tausche(AppDelegate.self, "applicationDidFinishLaunching:", { _, _ in } as @convention(block) (AnyObject, AnyObject) -> Void)
NSApp.delegate = delegate
NSApp.setActivationPolicy(.accessory)
Task { @MainActor in
    // Der zweite Prozess aus schueler.swift, der mitten im Sammeln stirbt: nur der Schülerserver.
    if nurDiese == "opfer" { await schuelerOpfer() }
    schuelerVorbereiten()
    if nurDiese == "abgabeOpfer" { await abgabeOpfer() }   // die ganze App, für abgabe.swift
    UserDefaults.standard.set(true, forKey: "remoteOn")
    delegate.remote.onChange = { delegate.presentations.forEach { $0.updateRemoteItem() } }
    delegate.remote.start()
    guard await bis(5, { delegate.remote.httpPort != 0 && delegate.remote.wsPort != 0 }) else { print("Server startet nicht"); exit(2) }
    if nurDiese == "halten" { await halten() }
    if nurDiese == "beenden" { await beenden() }
    if nurDiese == "beendenEcht" { await beendenEcht(); return }   // die App endet selbst
    for (name, f) in abschnitte where nurDiese.isEmpty || nurDiese.split(separator: ",").contains(Substring(name)) {
        print(name)
        await f()
    }
    print(rot == 0 ? "alles gut" : "\(rot) rot")
    exit(rot == 0 ? 0 : 1)
}
NSApp.run()
