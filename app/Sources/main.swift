// Typstage – eine kleine Präsentations-App für typstage-HTML.
//
// Ablauf: Eine .html wird ins Startfenster gezogen. Die App lädt den Vortrag
// zweimal: als Bühne (verborgen oder auf dem AirPlay-Bildschirm) und mit
// `#speaker` als Moderatorenansicht. Gekoppelt sind die beiden über die Weiche
// aus Remote.swift: typstage spricht weiter `window.opener.postMessage`, die App
// verteilt die Nachrichten – auch an iPads, die die Sprecheransicht über den
// eingebauten Server in Safari öffnen.
//
// Der AirPlay-Knopf schickt das Publikumsfenster randlos auf einen anderen
// Bildschirm. Ein AirPlay-Ziel ist für macOS ein solcher Bildschirm, sobald es
// über die Bildschirmsynchronisierung als *separater* Bildschirm verbunden ist.
// Taucht ein neuer Bildschirm auf, wandert die Präsentation von selbst dorthin.

import AppKit
import UniformTypeIdentifiers
import WebKit

// MARK: - Hilfen

let speakerSuffix = "#speaker"

func isSpeakerURL(_ url: URL?) -> Bool {
    guard let u = url?.absoluteString.lowercased() else { return false }
    return u.contains("#speaker")
}

/// Sagt dem Pult, dass sein Bildschirm gespiegelt wird; 0 = nein. Gilt vor dem Laden wie
/// danach. Dieselbe Zeile steht in der iPad-App, pruefe.sh vergleicht sie.
func spiegelRuf(_ nr: Int) -> String { "window.tsGespiegelt=\(nr);if(window.typstage&&typstage.pult&&typstage.pult.gespiegelt)typstage.pult.gespiegelt(\(nr));void 0" }

func screenName(_ s: NSScreen) -> String {
    s.localizedName
}

// MARK: - Drop-Fläche

final class DropView: NSView {
    var onDrop: ((URL) -> Void)?
    private var highlighted = false { didSet { needsDisplay = true } }
    private let title = NSTextField(labelWithString: "Präsentation hierher ziehen")
    private let subtitle = NSTextField(labelWithString: "typstage-HTML (.html) – oder klicken zum Auswählen")
    private let icon = NSImageView()

    override init(frame: NSRect) {
        super.init(frame: frame)
        registerForDraggedTypes([.fileURL])
        icon.image = NSImage(systemSymbolName: "play.rectangle.on.rectangle",
                             accessibilityDescription: nil)
        icon.symbolConfiguration = .init(pointSize: 54, weight: .light)
        icon.contentTintColor = .secondaryLabelColor
        title.font = .systemFont(ofSize: 20, weight: .semibold)
        subtitle.font = .systemFont(ofSize: 13)
        subtitle.textColor = .secondaryLabelColor
        let stack = NSStackView(views: [icon, title, subtitle])
        stack.orientation = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ dirtyRect: NSRect) {
        let r = bounds.insetBy(dx: 18, dy: 18)
        let p = NSBezierPath(roundedRect: r, xRadius: 18, yRadius: 18)
        p.lineWidth = 2
        p.setLineDash([8, 6], count: 2, phase: 0)
        (highlighted ? NSColor.controlAccentColor.withAlphaComponent(0.12)
                     : NSColor.clear).setFill()
        p.fill()
        (highlighted ? NSColor.controlAccentColor : NSColor.tertiaryLabelColor).setStroke()
        p.stroke()
    }

    private func htmlURL(_ info: NSDraggingInfo) -> URL? {
        let opts: [NSPasteboard.ReadingOptionKey: Any] = [.urlReadingFileURLsOnly: true]
        let urls = info.draggingPasteboard.readObjects(forClasses: [NSURL.self],
                                                       options: opts) as? [URL]
        return urls?.first { ["html", "htm"].contains($0.pathExtension.lowercased()) }
    }
    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard htmlURL(sender) != nil else { return [] }
        highlighted = true
        return .copy
    }
    override func draggingExited(_ sender: NSDraggingInfo?) { highlighted = false }
    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        highlighted = false
        guard let u = htmlURL(sender) else { return false }
        onDrop?(u)
        return true
    }
    override func mouseUp(with event: NSEvent) {
        (NSApp.delegate as? AppDelegate)?.openDocument(nil)
    }
}

// MARK: - Publikumsfenster

/// Ein randloses Fenster darf trotzdem Tastatur bekommen.
final class StageWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

// MARK: - Eine laufende Präsentation

/// Nimmt die Nachrichten der Weiche aus Bühne und Pult entgegen.
final class HubHandler: NSObject, WKScriptMessageHandler {
    weak var presentation: Presentation?
    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
        // Der Handler ist in jedem Rahmen erreichbar, auch in einer eingebetteten
        // fremden Seite. Gehört wird nur das Deck selbst.
        guard let p = presentation, m.frameInfo.isMainFrame,
              m.frameInfo.securityOrigin.protocol == "file", p.istDeck(m.webView?.url),
              let s = m.body as? String, let n = HubNachricht(s) else { return }
        p.hubIncoming(n, from: m.webView)
    }
}

/// Die Brücke der Bühne zur Ablage und zum PDF: `typstageApp.postMessage({tu: …})`, im Deck
/// ein Promise. Dokumente reisen als JSON-Text. Pfade nimmt und nennt sie keine, denn ein
/// Rahmen gleichen Ursprungs kann über `parent` mitrufen.
final class AppBruecke: NSObject, WKScriptMessageHandlerWithReply {
    weak var presentation: Presentation?

    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage,
                               replyHandler antwort: @escaping (Any?, String?) -> Void) {
        guard let p = presentation, m.webView === p.stageView, m.frameInfo.isMainFrame,
              m.frameInfo.securityOrigin.protocol == "file", p.istDeck(m.webView?.url),
              let o = m.body as? [String: Any], let tu = o["tu"] as? String else { return antwort(nil, "nicht erlaubt") }
        let a = p.ablage, k = o["k"] as? String ?? "", doc = o["doc"] as? String ?? ""
        func leer(_ r: Result<Void, AblageFehler>) -> [String: Any] {
            switch r {
            case .success: return ["ok": true]
            case .failure(.konflikt(let fremd)): return ["fehler": "konflikt", "doc": fremd]
            case .failure(let f): return ["fehler": f.kennung]
            }
        }
        switch tu {
        case "start":
            // Liest den Ordner schon beim Öffnen: Fragt macOS nach der Erlaubnis, dann jetzt
            // und nicht mitten in der Stunde.
            let deck = p.fileURL
            // Eine frisch geladene Bühne kennt keinen Lauf: Sie bietet „Weiter lesen“ an.
            p.leser.beende()
            let dateien = p.leser.gemerkt
            a.auf({ ["fassung": 1, "dateien": dateien, "klassen": a.klassen(), "typst": PdfBauer.typst() != nil,
                     "quelle": PdfBauer.quelle(zu: deck) != nil, "ort": a.ortName] as [String: Any] }) { antwort($0, nil) }
        case "lies":
            a.auf({ () -> [String: Any] in
                switch a.lies(k) {
                case .failure(let f): return leer(.failure(f))
                case .success(let g):
                    var r: [String: Any] = ["doc": g.text ?? NSNull()]
                    if let z = g.zweit { r["zweit"] = z }
                    if let b = g.beiseite { r["beiseite"] = b }
                    return r
                }
            }) { antwort($0, nil) }
        case "schreib":
            let weg = o["beiseite"] as? Bool ?? false
            a.auf({ leer(a.schreib(k, doc, beiseite: weg)) }) { antwort($0, nil) }
        case "leere":
            a.auf({ leer(a.leere(k, doc)) }) { antwort($0, nil) }
        case "pdf":
            // `mac`: Der Wunsch kam vom Pult am Mac, dort darf nach der Quelle gefragt werden.
            p.pdf(doc, amMac: o["mac"] as? Bool ?? false) { antwort($0, nil) }
        case "csv":
            // Die Werte einer Sammlung, fertig als Text. Nur am Mac gefragt, höchstens 1 MB.
            let text = o["text"] as? String ?? ""
            guard !text.isEmpty, text.utf8.count <= 1_000_000 else { return antwort(["fehler": "rechte"], nil) }
            let klasse = o["klasse"] as? String ?? "", id = o["id"] as? String ?? "", deck = p.fileURL
            a.auf({ PdfBauer.sichere(text, name: [klasse, id], neben: deck) }) { name in
                antwort(name.map { ["ok": true, "pfad": $0] as [String: Any] } ?? ["fehler": "rechte"], nil)
            }
        case "sammeln":
            // Werte von Schülergeräten. Ist hier schon Schluss, geht nichts mehr auf: Die Bühne
            // sichert gerade noch, und danach fragte sie niemand mehr.
            guard let s = p.schueler, !p.amEnde || o["was"] as? String != "oeffne" else { return antwort(["fehler": "zu"], nil) }
            s.sammeln(o, deck: p.fileURL.path, an: { [weak p] art, d in p?.anBuehne(art, d) }) { antwort($0, nil) }
        case "datei":
            // Eine CSV-Datei, die im Dialog gewählt wurde oder einmal war. Das Deck nennt keine.
            guard !p.amEnde else { return antwort(["fehler": "zu"], nil) }
            p.leser.tu(o, fenster: p.speakerWindow ?? p.stageWindow) { antwort($0, nil) }
        case "zeige", "teile":
            antwort(p.letztes(klasse: k, teilen: tu == "teile") ? ["ok": true] : ["fehler": "nichts"], nil)
        default: antwort(nil, "unbekannt: " + tu)
        }
    }
}

final class Presentation: NSObject, WKUIDelegate, WKNavigationDelegate, NSWindowDelegate,
                          NSToolbarDelegate, NSMenuDelegate, RemoteHost {
    let fileURL: URL
    let config: WKWebViewConfiguration
    var stageWindow: StageWindow!
    var stageView: WKWebView!
    var speakerWindow: NSWindow?
    var speakerView: WKWebView?
    /// Der Bildschirm, auf dem das Publikum gerade randlos zu sehen ist; nil = verborgen.
    var targetScreen: NSScreen?
    var onClose: ((Presentation) -> Void)?
    private var activity: NSObjectProtocol?
    private(set) var closing = false
    private var stageClosed = false
    /// Von Hand ausgeblendet: dann holt auch ein neuer Bildschirm die Bühne nicht vor.
    private var ausgeblendet = false
    /// Die Datei ist kein typstage-Deck; die Bühne steht als gewöhnliches Fenster da.
    private var keinDeck = false
    /// Der Stand, den die Bühne zeigt – ihn bekommen auch die iPads.
    private(set) var remoteHTML: Data?
    private var standVom: Date?
    /// Nach „Neu laden“: die iPads folgen, sobald diese Ansicht wieder steht.
    private weak var ipadsFolgen: WKWebView?
    /// Nach „Neu laden“ derselben Datei: so viele Striche soll die Bühne vom Pult
    /// zurückbekommen, bevor auch das Pult lädt. nil = kein solches Laden im Gang.
    private var striche: Int?
    private var abstuerze: [Date] = []
    private var airplayItem: NSToolbarItem?
    private(set) var statusField = NSTextField(labelWithString: "")
    private var meldung: (kurz: String, lang: String)?
    private var meldungNr = 0
    /// Das Menü hinter dem Toolbar-Eintrag „Ansicht“ (das AirPlay-Menü hat denselben Delegate).
    private var viewMenu: NSMenu?
    /// Zuletzt aus `typstage.pult.stand()` gelesene Voreinstellung
    /// ("full", "lesson", "minimal" oder "custom"); nil = noch unbekannt.
    private(set) var pultPreset: String?
    /// false, wenn das Deck kein `typstage.pult` kennt (älteres typstage); nil = unbekannt.
    private(set) var pultDa: Bool?
    /// Kennt das Deck `typstage.klasse`? Ältere nicht.
    private(set) var klasseDa = false
    let ablage: Klassenablage
    private(set) lazy var leser = Dateileser(deck: fileURL) { [weak self] d in self?.anBuehne("datei", d) }
    private let pdfBauer = PdfBauer()
    private(set) var letztesPDF: URL?
    /// Nummer der laufenden Spiegelung des Pult-Bildschirms, 0 = keine. Deckt das Deck
    /// auf, gilt das nur für diese Nummer.
    private(set) var spiegelung = 0
    private let hub = HubHandler()
    private let bruecke = AppBruecke()
    private var remoteItem: NSToolbarItem?
    private var remoteMenu: NSMenu?
    var remoteFileURL: URL { fileURL }
    var remote: RemoteServer? { (NSApp.delegate as? AppDelegate)?.remote }
    var schueler: Schuelerserver? { (NSApp.delegate as? AppDelegate)?.schueler }
    /// Fenster oder App schließen gerade.
    var amEnde: Bool { closing || stageClosed || (NSApp.delegate as? AppDelegate)?.endet == true }

    init(fileURL: URL) {
        // Eine Verknüpfung darf WebKit nicht lesen: der Zugriff gilt nur für ihren Ordner.
        self.fileURL = fileURL.resolvingSymlinksInPath()
        ablage = Klassenablage(deck: fileURL)
        let c = WKWebViewConfiguration()
        // Fenster nur nach Klick oder Taste: eingebettete Seiten öffneten sonst von selbst welche.
        c.preferences.javaScriptCanOpenWindowsAutomatically = false
        c.preferences.isElementFullscreenEnabled = true
        // Die Bühne ist meist verborgen und muss trotzdem weiterrechnen und sichern.
        c.preferences.inactiveSchedulingPolicy = .none
        c.mediaTypesRequiringUserActionForPlayback = []
        c.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")
        c.setValue(true, forKey: "allowUniversalAccessFromFileURLs")
        let ucc = WKUserContentController()
        c.userContentController = ucc
        self.config = c
        super.init()
        setzeSkripte()
        hub.presentation = self
        ucc.add(hub, name: "typstageHub")
        bruecke.presentation = self
        ucc.addScriptMessageHandler(bruecke, contentWorld: .page, name: "typstageApp")
    }

    private func setzeSkripte() {
        let ucc = config.userContentController
        ucc.removeAllUserScripts()
        for q in [hubShim(transport: nativeTransport), spiegelRuf(spiegelung)] {
            ucc.addUserScript(WKUserScript(source: q, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
    }

    // MARK: Start

    func start() {
        stageView = makeWebView(config)
        stageWindow = StageWindow(contentRect: NSRect(x: 0, y: 0, width: 640, height: 400),
                                  styleMask: [.titled, .closable, .resizable, .miniaturizable],
                                  backing: .buffered, defer: false)
        stageWindow.isReleasedWhenClosed = false
        stageWindow.title = "Publikum – " + fileURL.deletingPathExtension().lastPathComponent
        stageWindow.contentView = stageView
        stageWindow.delegate = self
        stageWindow.backgroundColor = .black
        stageWindow.contentAspectRatio = NSSize(width: 16, height: 10)

        leseStand()
        lade(stageView)

        // Das Pult lädt dieselbe Datei mit `#speaker`; die Weiche koppelt beide.
        let v = makeWebView(config)
        speakerView = v
        buildSpeakerWindow(with: v)
        lade(v)

        activity = ProcessInfo.processInfo.beginActivity(
            options: [.idleDisplaySleepDisabled, .userInitiated],
            reason: "Präsentation läuft")

        // Gibt es schon einen zweiten Bildschirm, geht das Publikum gleich dorthin.
        if let s = preferredExternalScreen() { show(on: s) } else { hideStage() }
    }

    func makeWebView(_ c: WKWebViewConfiguration) -> WKWebView {
        let w = WKWebView(frame: .zero, configuration: c)
        w.uiDelegate = self
        w.navigationDelegate = self
        w.allowsBackForwardNavigationGestures = false
        w.allowsMagnification = false
        w.setValue(false, forKey: "drawsBackground")
        return w
    }

    // MARK: Laden

    /// Lädt Bühne oder Pult, frisch oder noch einmal an derselben Stelle.
    private func lade(_ v: WKWebView) {
        if v.url != nil { v.reload(); return }
        // Nach einem Absturz des Web-Prozesses ist die Adresse weg, der Verlauf nicht:
        // darin steht der Schritt (`#slide-…`).
        let neu = v === speakerView ? URL(string: fileURL.absoluteString + speakerSuffix) : fileURL
        guard let u = v.backForwardList.currentItem?.url ?? neu else { return }
        v.loadFileURL(u, allowingReadAccessTo: fileURL.deletingLastPathComponent())
    }

    private func dateiStand() -> Date? {
        (try? FileManager.default.attributesOfItem(atPath: fileURL.path))?[.modificationDate] as? Date
    }

    private func leseStand() {
        standVom = dateiStand()
        remoteHTML = try? Data(contentsOf: fileURL)
    }

    /// Das Deck ist seit dem Laden neu exportiert worden.
    private var neuExportiert: Bool {
        guard let d = dateiStand() else { return false }
        return d != standVom
    }

    /// Bühne, Pult und iPads zusammen auf den neuen Stand der Datei bringen. Einzeln
    /// geladen zählten sie verschieden viele Schritte und hörten nicht mehr aufeinander.
    ///
    /// Bei älteren Decks liegen die Zeichnungen nur in den Ansichten, und wer neu lädt,
    /// bekommt sie von der anderen. Ist die Datei dieselbe, laden Bühne und Pult deshalb
    /// nacheinander. Ist sie neu, geht das nicht; dann wird gefragt, wenn etwas gezeichnet
    /// ist. Ein Deck mit `typstage.klasse` legt sie ab und findet sie wieder; gefragt wird
    /// nur, wenn das Ablegen scheitert.
    func neuLaden(fragen: Bool = true) {
        guard let b = stageView, FileManager.default.isReadableFile(atPath: fileURL.path) else {
            NSSound.beep(); return
        }
        guard fragen, let v = speakerView else { ladeZusammen(); return }
        zaehleStriche(v) { [weak self] n in
            guard let self, !self.closing else { return }
            if !self.neuExportiert {
                self.striche = n
                self.lade(b)
            } else if n == 0 { self.ladeZusammen() } else if self.klasseDa {
                self.sichern { f in if f == "" || self.zeichnungenAufgeben() { self.ladeZusammen() } }
            } else if self.zeichnungenAufgeben() { self.ladeZusammen() }
        }
    }

    private func ladeZusammen() {
        guard let b = stageView else { return }
        leseStand()
        striche = nil
        ipadsFolgen = b
        lade(b)
        if let v = speakerView { lade(v) }
        updateStatus()
    }

    private func zeichnungenAufgeben() -> Bool {
        let a = NSAlert()
        a.messageText = "Zeichnungen verwerfen?"
        a.informativeText = "Die Präsentation ist neu exportiert worden. Beim Laden des neuen Stands "
            + "gehen die Zeichnungen auf den Folien verloren."
        a.addButton(withTitle: "Neu laden"); a.addButton(withTitle: "Abbrechen")
        return a.runModal() == .alertFirstButtonReturn
    }

    /// Die Striche auf allen Folien; 0, wenn die Ansicht nicht antwortet.
    private func zaehleStriche(_ v: WKWebView, _ dann: @escaping (Int) -> Void) {
        var offen = true
        let fertig = { (n: Int) in if offen { offen = false; dann(n) } }
        v.evaluateJavaScript("""
            (function(){try{var n=0;typstage.slides.forEach(function(_,i){n+=typstage.sprecher.striche(i).length});
            return n}catch(e){return 0}})()
            """) { r, _ in fertig((r as? NSNumber)?.intValue ?? 0) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { fertig(0) }
    }

    /// Die Bühne steht wieder: das Pult folgt, sobald sie ihre Zeichnungen hat.
    private func pultFolgt(bis: Date) {
        guard let soll = striche, let b = stageView, let v = speakerView else { return }
        zaehleStriche(b) { [weak self] n in
            guard let self, !self.closing, self.striche != nil else { return }
            if n >= soll || bis.timeIntervalSinceNow < 0 {
                self.striche = nil
                self.ipadsFolgen = v
                self.lade(v)
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { self.pultFolgt(bis: bis) }
            }
        }
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        // Die verborgene Bühne lädt WebKit nicht von selbst neu. Wer aber immer wieder
        // abstürzt, soll nicht endlos laden.
        guard !closing, webView === stageView || webView === speakerView else { return }
        abstuerze = abstuerze.filter { $0.timeIntervalSinceNow > -60 } + [Date()]
        guard abstuerze.count <= 6 else {
            if webView === stageView { schueler?.beende(deck: fileURL.path) }   // niemand nimmt mehr etwas an
            return
        }
        // Ohne Rückfrage: hier geht es darum, dass überhaupt wieder etwas zu sehen ist.
        if neuExportiert { neuLaden(fragen: false) } else { lade(webView) }
    }

    // MARK: Navigation

    /// Ist das die Datei dieser Präsentation (gleich, an welcher Stelle)?
    func istDeck(_ u: URL?) -> Bool {
        guard let u, u.isFileURL else { return false }
        return u.standardizedFileURL.path == fileURL.standardizedFileURL.path
    }

    /// Öffnet, was nicht ins Deck gehört, im zuständigen Programm.
    private func oeffneAussen(_ u: URL, von frame: WKFrameInfo) {
        switch u.scheme?.lowercased() ?? "" {
        case "http", "https", "mailto":
            NSWorkspace.shared.open(u)
        case "file" where frame.isMainFrame || frame.securityOrigin.protocol == "file":
            // Dokumente öffnen; was laufen könnte oder unbekannt ist, nur im Finder zeigen.
            let typ = (try? u.resourceValues(forKeys: [.contentTypeKey]))?.contentType
            // Ein Profil und ein Kurzbefehl gelten auch als Inhalt, richten aber etwas ein.
            if let typ, typ.conforms(to: .content), !typ.conforms(to: .script), !typ.conforms(to: .executable),
               !["mobileconfig", "shortcut"].contains(u.pathExtension.lowercased()) {
                NSWorkspace.shared.open(URL(fileURLWithPath: u.path))
            } else if typ != nil {
                NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: u.path)])
            } else {
                NSSound.beep()   // gibt es nicht
            }
        default: break
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        // Kein typstage im Deck: dann gibt es nichts zu koppeln.
        if webView === stageView {
            webView.evaluateJavaScript("window.typstage && window.typstage.steps ? 'ok' : 'kein typstage'") {
                [weak self] result, _ in
                if let r = result as? String, r != "ok" { self?.notTypstage() }
            }
            webView.evaluateJavaScript("!!(window.typstage && typstage.klasse && typstage.klasse.pdf)") {
                [weak self] r, _ in self?.klasseDa = r as? Bool ?? false
            }
            pultFolgt(bis: Date() + 5)
        }
        if webView === ipadsFolgen {
            ipadsFolgen = nil
            if remote?.host === self { remote?.navigateAll() }
        }
        // Das Pult ist da: gleich lesen, welche Ansicht es hat (für die Häkchen).
        if webView === speakerView { refreshPult() }
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        // Rahmen laden, was sie wollen; der Hauptrahmen bleibt beim Deck. Alles andere
        // – ein Link ins Netz, auf ein PDF neben dem Deck – öffnet sich draußen, sonst
        // stünde es anstelle des Pults da, ohne Weg zurück.
        guard navigationAction.targetFrame?.isMainFrame ?? true, let u = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }
        if istDeck(u) {
            if navigationAction.navigationType == .reload, neuExportiert {
                decisionHandler(.cancel)
                DispatchQueue.main.async { [weak self] in self?.neuLaden() }
                return
            }
            decisionHandler(.allow)
            return
        }
        let klick = navigationAction.navigationType == .linkActivated
        // `window.open` geht seinen Weg über `createWebViewWith`.
        if navigationAction.targetFrame == nil, !klick { decisionHandler(.allow); return }
        if klick || navigationAction.sourceFrame.isMainFrame {
            oeffneAussen(u, von: navigationAction.sourceFrame)
        }
        decisionHandler(.cancel)
    }

    // window.open aus dem Deck
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        let url = navigationAction.request.url
        if istDeck(url), isSpeakerURL(url) {
            if speakerView != nil { speakerWindow?.makeKeyAndOrderFront(nil); return nil }
            let v = makeWebView(configuration)
            speakerView = v
            buildSpeakerWindow(with: v)
            return v
        }
        if istDeck(url) {
            // Die Moderatorenansicht holt ein geschlossenes Publikumsfenster zurück.
            if stageView != nil, !stageClosed { return nil }
            stageClosed = false
            let v = makeWebView(configuration)
            stageView = v
            stageWindow.contentView = v
            if let s = targetScreen { show(on: s) } else { hideStage() }
            return v
        }
        if let u = url { oeffneAussen(u, von: navigationAction.sourceFrame) }
        return nil
    }

    func webViewDidClose(_ webView: WKWebView) {
        if webView === speakerView { close() }
        else if webView === stageView { stageClosed = true; sammlungBeenden(); hideStage() }
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let a = NSAlert(); a.messageText = message; a.runModal(); completionHandler()
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let a = NSAlert(); a.messageText = message
        a.addButton(withTitle: "OK"); a.addButton(withTitle: "Abbrechen")
        completionHandler(a.runModal() == .alertFirstButtonReturn)
    }

    func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping ([URL]?) -> Void) {
        let p = NSOpenPanel(); p.allowsMultipleSelection = parameters.allowsMultipleSelection
        completionHandler(p.runModal() == .OK ? p.urls : nil)
    }

    private func notTypstage() {
        // Keine typstage-Datei: dann ist das Publikumsfenster eben die einzige Ansicht.
        // Das Pult hätte nichts zu zeigen: weg damit, die Bühne wird ein Fenster.
        if let w = speakerWindow {
            w.delegate = nil
            w.orderOut(nil)
            w.contentView = nil
            speakerWindow = nil
            speakerView = nil
        }
        // Auf dem Mac und nie randlos auf dem Beamer: dort hätte sie keinen Knopf.
        keinDeck = true
        targetScreen = nil
        stageWindow.level = .normal
        stageWindow.collectionBehavior = []
        stageWindow.styleMask = [.titled, .closable, .resizable, .miniaturizable]
        stageWindow.hasShadow = true
        stageWindow.title = fileURL.lastPathComponent
        stageWindow.subtitle = "keine typstage-Präsentation"
        stageWindow.backgroundColor = .white
        let vis = moderatorScreen().visibleFrame
        let size = NSSize(width: min(1024, vis.width * 0.9), height: min(668, vis.height * 0.9))
        stageWindow.setFrame(NSRect(x: vis.midX - size.width / 2, y: vis.midY - size.height / 2,
                                    width: size.width, height: size.height), display: true)
        stageWindow.makeKeyAndOrderFront(nil)
    }

    // MARK: Moderatorenfenster

    func buildSpeakerWindow(with v: WKWebView) {
        let screen = moderatorScreen()
        let vis = screen.visibleFrame
        let size = NSSize(width: min(1280, vis.width * 0.9), height: min(820, vis.height * 0.9))
        let w = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                         styleMask: [.titled, .closable, .resizable, .miniaturizable],
                         backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false
        w.title = fileURL.deletingPathExtension().lastPathComponent
        w.titleVisibility = .hidden
        w.contentView = v
        w.delegate = self
        w.collectionBehavior.insert(.fullScreenPrimary)
        w.setFrameAutosaveName("TypstageModerator")
        if !w.setFrameUsingName("TypstageModerator") {
            w.setFrame(NSRect(x: vis.midX - size.width / 2, y: vis.midY - size.height / 2,
                              width: size.width, height: size.height), display: false)
        }
        let tb = NSToolbar(identifier: "moderator")
        tb.delegate = self
        tb.displayMode = .iconOnly
        tb.allowsUserCustomization = false
        w.toolbar = tb
        w.toolbarStyle = .unifiedCompact
        speakerWindow = w
        w.makeKeyAndOrderFront(nil)
        // Ohne zweiten Bildschirm bleibt die Bühne verborgen.
        if targetScreen == nil { hideStage() }
        w.makeKeyAndOrderFront(nil)
        pruefeSpiegelung()
        updateStatus()
    }

    // MARK: Toolbar

    static let airplayID = NSToolbarItem.Identifier("airplay")
    static let viewID = NSToolbarItem.Identifier("ansicht")
    static let statusID = NSToolbarItem.Identifier("status")
    static let endID = NSToolbarItem.Identifier("end")
    static let remoteID = NSToolbarItem.Identifier("ipad")

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [.flexibleSpace, Self.statusID, Self.viewID, Self.remoteID, Self.airplayID, Self.endID]
    }
    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        toolbarDefaultItemIdentifiers(toolbar)
    }
    func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier id: NSToolbarItem.Identifier,
                 willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        switch id {
        case Self.airplayID:
            let item = NSMenuToolbarItem(itemIdentifier: id)
            item.image = NSImage(systemSymbolName: "airplayvideo",
                                 accessibilityDescription: "AirPlay")
            item.label = "AirPlay"
            item.toolTip = "Präsentation auf einem anderen Bildschirm oder AirPlay-Ziel zeigen"
            item.showsIndicator = false
            let menu = NSMenu()
            menu.delegate = self
            menu.autoenablesItems = false
            item.menu = menu
            airplayItem = item
            return item
        case Self.viewID:
            // Wie AirPlay: ein Menü, das bei jedem Öffnen frisch gebaut wird.
            let item = NSMenuToolbarItem(itemIdentifier: id)
            item.image = NSImage(systemSymbolName: "square.grid.2x2",
                                 accessibilityDescription: "Ansicht")
            item.label = "Ansicht"
            item.toolTip = "Ansicht des Pults: Voreinstellung wählen oder anpassen"
            item.showsIndicator = false
            let menu = NSMenu()
            menu.delegate = self
            menu.autoenablesItems = false
            item.menu = menu
            viewMenu = menu
            return item
        case Self.remoteID:
            let item = NSMenuToolbarItem(itemIdentifier: id)
            item.image = NSImage(systemSymbolName: "ipad.landscape",
                                 accessibilityDescription: "iPad-Fernbedienung")
            item.label = "iPad"
            item.toolTip = "iPad als Fernbedienung: Sprecheransicht in Safari"
            item.showsIndicator = false
            let menu = NSMenu()
            menu.delegate = self
            menu.autoenablesItems = false
            item.menu = menu
            remoteItem = item
            remoteMenu = menu
            return item
        case Self.statusID:
            let item = NSToolbarItem(itemIdentifier: id)
            statusField.font = .systemFont(ofSize: 12)
            statusField.textColor = .secondaryLabelColor
            statusField.lineBreakMode = .byTruncatingTail
            statusField.translatesAutoresizingMaskIntoConstraints = false
            statusField.widthAnchor.constraint(equalToConstant: 260).isActive = true
            statusField.alignment = .right
            item.view = statusField
            return item
        case Self.endID:
            let item = NSToolbarItem(itemIdentifier: id)
            item.image = NSImage(systemSymbolName: "xmark.circle",
                                 accessibilityDescription: "Beenden")
            item.label = "Beenden"
            item.toolTip = "Präsentation beenden"
            item.target = self
            item.action = #selector(endClicked)
            return item
        default: return nil
        }
    }

    @objc func endClicked() { close() }

    // Das AirPlay-Menü wird bei jedem Öffnen frisch gebaut: die Bildschirme ändern sich.
    func menuNeedsUpdate(_ menu: NSMenu) {
        if menu === viewMenu { fillViewMenu(menu); return }
        if menu === remoteMenu { fillRemoteMenu(menu); return }
        menu.removeAllItems()
        let head = NSMenuItem(title: "Präsentation zeigen auf", action: nil, keyEquivalent: "")
        head.isEnabled = false
        menu.addItem(head)
        let modScreen = speakerWindow?.screen
        for s in NSScreen.screens {
            var t = screenName(s)
            if s == modScreen { t += " (Moderator)" }
            let it = NSMenuItem(title: t, action: #selector(pickScreen(_:)), keyEquivalent: "")
            it.target = self
            it.representedObject = s
            it.state = (s == targetScreen) ? .on : .off
            // Auf dem eigenen Bildschirm läge das Publikum randlos über dem Pult.
            if s == modScreen { it.action = nil; it.isEnabled = false }
            it.image = NSImage(systemSymbolName: s == modScreen ? "laptopcomputer" : "tv",
                               accessibilityDescription: nil)
            menu.addItem(it)
        }
        if NSScreen.screens.count < 2 {
            let none = NSMenuItem(title: "Kein AirPlay-Bildschirm verbunden", action: nil,
                                  keyEquivalent: "")
            none.isEnabled = false
            menu.addItem(none)
        }
        if targetScreen != nil {
            let off = NSMenuItem(title: "Präsentation ausblenden", action: #selector(pickHide),
                                 keyEquivalent: "")
            off.target = self
            menu.addItem(off)
        }
        menu.addItem(.separator())
        let ap = NSMenuItem(title: "AirPlay-Bildschirm verbinden …",
                            action: #selector(connectAirPlay), keyEquivalent: "")
        ap.target = self
        ap.image = NSImage(systemSymbolName: "airplayvideo", accessibilityDescription: nil)
        menu.addItem(ap)
        let hint = NSMenuItem(title: "Tipp: im AirPlay-Menü „Für das erweiterte Display nutzen“ wählen",
                              action: nil, keyEquivalent: "")
        hint.isEnabled = false
        menu.addItem(hint)
    }

    @objc func pickScreen(_ sender: NSMenuItem) {
        guard let s = sender.representedObject as? NSScreen else { return }
        ausgeblendet = false
        show(on: s)
    }
    @objc func pickHide() { ausgeblendet = true; hideStage() }

    @objc func connectAirPlay() {
        // Eine öffentliche Schnittstelle, um die Bildschirmsynchronisierung selbst
        // zu starten, gibt es nicht. Die Bildschirm-Einstellungen haben das
        // „+“-Menü mit allen AirPlay-Zielen; danach übernimmt die App von selbst.
        let urls = ["x-apple.systempreferences:com.apple.Displays-Settings.extension",
                    "x-apple.systempreferences:com.apple.preference.displays"]
        for s in urls { if let u = URL(string: s), NSWorkspace.shared.open(u) { break } }
    }

    // MARK: Weiche: Bühne ↔ Pulte

    /// Eine Nachricht aus Bühne oder Mac-Pult (über den Script-Message-Handler).
    func hubIncoming(_ n: HubNachricht, from view: WKWebView?) {
        if view === stageView {
            toPage(speakerView, n)
            // Nur die Präsentation, der die iPads gerade folgen.
            if remote?.host === self { remote?.broadcast(n.json) }
        } else if view === speakerView {
            toPage(stageView, n)
            if remote?.host === self, speakerRelayKinds.contains(n.kanal) { remote?.broadcast(n.json) }
        }
    }

    /// Eine Nachricht von einem iPad.
    func remoteIncoming(_ n: HubNachricht) {
        toPage(stageView, n)
        if speakerRelayKinds.contains(n.kanal) { toPage(speakerView, n) }
    }

    private func toPage(_ v: WKWebView?, _ n: HubNachricht) {
        // JSON ist ein gültiger JS-Ausdruck; `recv` nimmt das Objekt direkt.
        v?.evaluateJavaScript("window.__tsHub && window.__tsHub.recv(\(n.json)); void 0",
                              completionHandler: nil)
    }

    // MARK: iPad-Menü

    private func fillRemoteMenu(_ menu: NSMenu) {
        menu.removeAllItems()
        guard let r = remote else { return }
        if !r.running {
            r.start()
            // Die Ports kommen erst mit dem Start; das Menü füllt sich gleich neu.
        }
        let head = NSMenuItem(title: "iPad als Fernbedienung", action: nil, keyEquivalent: "")
        head.isEnabled = false
        menu.addItem(head)
        if let url = r.entryURL() {
            let box = NSView(frame: NSRect(x: 0, y: 0, width: 280, height: 300))
            let qr = NSImageView(frame: NSRect(x: 40, y: 80, width: 200, height: 200))
            qr.image = qrCode(url, size: 200)
            qr.imageScaling = .scaleProportionallyUpOrDown
            box.addSubview(qr)
            let t = NSTextField(wrappingLabelWithString:
                "Mit der iPad-Kamera scannen und in Safari öffnen.\n\(url)")
            t.frame = NSRect(x: 16, y: 8, width: 248, height: 66)
            t.font = .systemFont(ofSize: 11)
            t.textColor = .secondaryLabelColor
            t.alignment = .center
            t.isSelectable = true
            box.addSubview(t)
            let it = NSMenuItem()
            it.view = box
            menu.addItem(it)
            let n = r.connectedCount
            let st = NSMenuItem(title: n == 0 ? "Kein iPad verbunden"
                                : n == 1 ? "1 iPad verbunden" : "\(n) iPads verbunden",
                                action: nil, keyEquivalent: "")
            st.isEnabled = false
            menu.addItem(st)
            menu.addItem(.separator())
            let copy = NSMenuItem(title: "Adresse kopieren", action: #selector(copyRemoteURL),
                                  keyEquivalent: "")
            copy.target = self
            menu.addItem(copy)
            if let b = RemoteServer.bonjourName(), let bu = r.entryURL(host: b) {
                let alt = NSMenuItem(title: "Oder: \(bu)", action: nil, keyEquivalent: "")
                alt.isEnabled = false
                menu.addItem(alt)
            }
            let tip = NSMenuItem(title: "Tipp: in Safari „Zum Home-Bildschirm“ – dann ohne Leisten",
                                 action: nil, keyEquivalent: "")
            tip.isEnabled = false
            menu.addItem(tip)
        } else {
            let w = NSMenuItem(title: r.running ? "Server startet … Menü erneut öffnen"
                               : "Kein Netzwerk gefunden", action: nil, keyEquivalent: "")
            w.isEnabled = false
            menu.addItem(w)
        }
        menu.addItem(.separator())
        let neu = NSMenuItem(title: "Neuen Schlüssel erzeugen …", action: #selector(neuerSchluessel), keyEquivalent: "")
        neu.target = self
        neu.toolTip = "Sperrt alle bisher gekoppelten iPads aus"
        menu.addItem(neu)
        let off = NSMenuItem(title: "Fernbedienung ausschalten", action: #selector(stopRemote),
                             keyEquivalent: "")
        off.target = self
        off.isEnabled = r.running
        menu.addItem(off)
    }

    @objc func copyRemoteURL() {
        guard let u = remote?.entryURL() else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(u, forType: .string)
    }

    @objc func stopRemote() { remote?.stop() }

    func updateRemoteItem() {
        let n = remote?.connectedCount ?? 0
        remoteItem?.image = NSImage(systemSymbolName: n > 0 ? "ipad.landscape.badge.play" : "ipad.landscape",
                                    accessibilityDescription: "iPad-Fernbedienung")
            ?? NSImage(systemSymbolName: "ipad.landscape", accessibilityDescription: nil)
    }

    // MARK: Ansicht des Pults
    //
    // Die Sprecheransicht kennt Module (nächste Folie, Notizen, Uhren …) und drei
    // Voreinstellungen. Die App schaltet sie nur über `typstage.pult` im
    // Moderatorenfenster; gespeichert wird im Deck selbst (localStorage der WebView).

    /// Die Voreinstellungen in der Reihenfolge des Menüs, mit Tastenkürzel (⌘1 …).
    static let presets: [(id: String, title: String, key: String)] = [
        ("full", "Voll", "1"), ("lesson", "Unterricht", "2"), ("minimal", "Schlank", "3"),
    ]

    /// Ausdruck, der `typstage.pult` liefert oder null (Bühne, älteres Deck).
    private static let pultJS = "(window.typstage && window.typstage.pult || null)"

    /// Liest `typstage.pult.stand()` und merkt sich Voreinstellung und ob es das Pult gibt.
    func refreshPult(_ done: (() -> Void)? = nil) {
        guard let v = speakerView else { pultPreset = nil; done?(); return }
        v.evaluateJavaScript(
            "JSON.stringify(window.typstage&&typstage.pult&&typstage.pult.stand())"
        ) { [weak self] result, _ in
            guard let self else { return }
            // JSON.stringify(undefined) kommt als nil an, ein fehlendes Pult als "null"/"false".
            if let s = result as? String, let d = s.data(using: .utf8),
               let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] {
                self.pultDa = true
                self.pultPreset = o["preset"] as? String
            } else {
                self.pultDa = false
                self.pultPreset = nil
            }
            done?()
        }
    }

    /// Ruft eine Funktion von `typstage.pult` auf und liest danach den Stand neu.
    private func callPult(_ call: String, _ done: (() -> Void)? = nil) {
        guard let v = speakerView else { return }
        v.evaluateJavaScript("(function(p){ return p ? p.\(call) : null; })(\(Self.pultJS))") {
            [weak self] _, _ in self?.refreshPult(done)
        }
    }

    /// Voreinstellung setzen; `id` ist eine der Kennungen aus `presets`.
    func setPreset(_ id: String, _ done: (() -> Void)? = nil) {
        guard Self.presets.contains(where: { $0.id == id }) else { return }
        callPult("voreinstellung('\(id)')", done)
    }

    /// Das Einstellungsblatt im Pult öffnen. Das Fenster muss dafür vorn sein und
    /// die WebView den Fokus haben, sonst landen Tasten (Esc, Leertaste) nicht im Blatt.
    func openPultSheet(_ done: (() -> Void)? = nil) {
        guard let v = speakerView else { return }
        speakerWindow?.makeKeyAndOrderFront(nil)
        speakerWindow?.makeFirstResponder(v)
        callPult("blatt(true)", done)
    }

    /// Wie „Alles zurücksetzen“ im Blatt.
    func resetPult(_ done: (() -> Void)? = nil) { callPult("zuruecksetzen()", done) }

    /// Setzt Häkchen und Freigabe der Voreinstellungs-Einträge eines Menüs nach dem
    /// zuletzt gelesenen Stand (Einträge mit `representedObject` = Kennung).
    func markPresets(in menu: NSMenu) {
        let an = speakerView != nil && pultDa != false
        for it in menu.items {
            guard let id = it.representedObject as? String,
                  Self.presets.contains(where: { $0.id == id }) else { continue }
            it.state = (id == pultPreset) ? .on : .off
            if !menu.autoenablesItems { it.isEnabled = an }
        }
    }

    private func fillViewMenu(_ menu: NSMenu) {
        menu.removeAllItems()
        for p in Self.presets {
            let it = NSMenuItem(title: p.title, action: #selector(presetPicked(_:)), keyEquivalent: "")
            it.target = self
            it.representedObject = p.id
            menu.addItem(it)
        }
        menu.addItem(.separator())
        let cust = NSMenuItem(title: "Anpassen …", action: #selector(customizePicked), keyEquivalent: "")
        cust.target = self
        menu.addItem(cust)
        let reset = NSMenuItem(title: "Zurücksetzen", action: #selector(resetPicked), keyEquivalent: "")
        reset.target = self
        reset.toolTip = "Pult (Ansicht, Licht, Aufteilung, Notizgröße) auf die Vorgabe des Decks zurücksetzen"
        menu.addItem(reset)
        // Erst mit dem bekannten Stand füllen, dann frisch lesen: evaluateJavaScript
        // antwortet erst, wenn das Menü schon offen ist, und die Häkchen ziehen nach.
        let an = speakerView != nil && pultDa != false
        cust.isEnabled = an
        reset.isEnabled = an
        markPresets(in: menu)
        refreshPult { [weak self, weak menu, weak cust, weak reset] in
            guard let self, let menu else { return }
            self.markPresets(in: menu)
            let an = self.speakerView != nil && self.pultDa != false
            cust?.isEnabled = an
            reset?.isEnabled = an
        }
    }

    @objc func presetPicked(_ sender: NSMenuItem) {
        if let id = sender.representedObject as? String { setPreset(id) }
    }
    @objc func customizePicked() { openPultSheet() }
    @objc func resetPicked() { resetPult() }

    /// Gehört dieses Fenster zu dieser Präsentation?
    func owns(_ w: NSWindow) -> Bool { w === speakerWindow || w === stageWindow }

    func windowDidBecomeKey(_ notification: Notification) {
        // Wer im Pult etwas umgeschaltet hat (Taste `,`, Blatt), dessen Stand ist
        // beim nächsten Blick ins Menü schon bekannt.
        if (notification.object as? NSWindow) === speakerWindow {
            refreshPult()
            updateStatus()   // ist das Deck inzwischen neu exportiert?
        }
    }

    // MARK: Bildschirme

    func moderatorScreen() -> NSScreen {
        NSScreen.screens.first ?? NSScreen.main!
    }

    /// Ein Bildschirm, der nicht der des Moderators ist – der zuletzt hinzugekommene.
    func preferredExternalScreen() -> NSScreen? {
        let mod = speakerWindow?.screen ?? moderatorScreen()
        return NSScreen.screens.last { $0 != mod }
    }

    func show(on screen: NSScreen) {
        targetScreen = screen
        stageWindow.styleMask = [.borderless]
        stageWindow.level = .normal
        stageWindow.collectionBehavior = [.fullScreenAuxiliary, .canJoinAllSpaces]
        stageWindow.contentAspectRatio = .zero
        stageWindow.contentResizeIncrements = NSSize(width: 1, height: 1)
        stageWindow.hasShadow = false
        stageWindow.setFrame(screen.frame, display: true)
        // Über die Menüleiste dieses Bildschirms hinweg.
        stageWindow.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.mainMenuWindow)) + 1)
        stageWindow.orderFrontRegardless()
        speakerWindow?.makeKeyAndOrderFront(nil)
        updateStatus()
    }

    /// Ohne zweiten Bildschirm gibt es kein Publikumsfenster: die Bühne läuft
    /// unsichtbar weiter (sie muss leben, weil die Moderatorenansicht mit ihr
    /// gekoppelt ist) und taucht erst auf dem AirPlay-Bildschirm auf.
    func hideStage() {
        targetScreen = nil
        stageWindow.level = .normal
        stageWindow.collectionBehavior = []
        stageWindow.styleMask = [.borderless]
        stageWindow.hasShadow = false
        stageWindow.contentAspectRatio = .zero
        // Eine übliche Beamer-Größe, damit das Deck schon richtig gesetzt ist.
        stageWindow.setFrame(NSRect(x: 0, y: 0, width: 1920, height: 1080), display: false)
        stageWindow.orderOut(nil)
        speakerWindow?.makeKeyAndOrderFront(nil)
        updateStatus()
    }

    func windowDidChangeScreen(_ notification: Notification) {
        if (notification.object as? NSWindow) === speakerWindow { pruefeSpiegelung() }
    }

    /// Wird der Bildschirm gespiegelt, auf dem das Pult steht (Kabel oder AirPlay)? Dann
    /// deckt das Pult Notiz und Lösung zu. Zwei Beamer, die nur sich gegenseitig
    /// spiegeln, zählen nicht.
    private func pruefeSpiegelung() {
        guard let s = speakerWindow?.screen ?? NSScreen.screens.first,
              let nr = s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else { return }
        let ist = CGDisplayIsInMirrorSet(nr.uint32Value) != 0
        guard ist != (spiegelung != 0) else { return }
        spiegelung = ist ? Int(Date().timeIntervalSince1970 * 1000) : 0
        setzeSkripte()
        speakerView?.evaluateJavaScript(spiegelRuf(spiegelung), completionHandler: nil)
        updateStatus()
    }

    func screensChanged() {
        if keinDeck { return }
        pruefeSpiegelung()
        if let t = targetScreen, !NSScreen.screens.contains(t) {
            // Ziel weg (AirPlay getrennt): Bühne wieder verbergen.
            if let s = preferredExternalScreen() { show(on: s) } else { hideStage() }
            return
        }
        if targetScreen == nil, !ausgeblendet, let s = preferredExternalScreen() {
            // Neuer Bildschirm (z. B. AirPlay verbunden): dorthin.
            show(on: s)
            return
        }
        if let t = targetScreen { stageWindow.setFrame(t.frame, display: true) }
        updateStatus()
    }

    func updateStatus() {
        if let t = targetScreen {
            statusField.stringValue = "Publikum: \(screenName(t))"
            airplayItem?.image = NSImage(systemSymbolName: "airplayvideo.circle.fill",
                                         accessibilityDescription: "AirPlay aktiv")
        } else {
            statusField.stringValue = ausgeblendet && preferredExternalScreen() != nil
                ? "Präsentation ausgeblendet" : "Kein AirPlay-Bildschirm"
            airplayItem?.image = NSImage(systemSymbolName: "airplayvideo",
                                         accessibilityDescription: "AirPlay")
        }
        if spiegelung != 0 { statusField.stringValue = "Gespiegelt: Klasse sieht das Pult" }
        if neuExportiert { statusField.stringValue = "Neu exportiert – ⌘R lädt neu" }
        if let meldung { statusField.stringValue = meldung.kurz }
        statusField.toolTip = meldung?.lang ?? (spiegelung == 0 ? nil
            : "Der Bildschirm mit dem Pult wird gespiegelt. In den Bildschirm-Einstellungen "
            + "„Erweitertes Display“ wählen, dann sieht die Klasse nur die Folien.")
    }

    /// Steht eine Weile dort, wo sonst der Bildschirm genannt wird.
    func melde(_ kurz: String, _ lang: String? = nil, fuer dauer: Double = 12) {
        meldung = (kurz, lang.map { kurz + "\n\n" + $0 } ?? kurz)
        meldungNr += 1
        let nr = meldungNr
        updateStatus()
        DispatchQueue.main.asyncAfter(deadline: .now() + dauer) { [weak self] in
            guard let self, self.meldungNr == nr else { return }
            self.meldung = nil
            self.updateStatus()
        }
    }

    // MARK: Klasse und PDF

    /// Aus dem Menü. Das Deck stößt es an: Es weiß, welche Klasse gerade gilt.
    func stundeAlsPdf() {
        stageView?.callAsyncJavaScript("const a = await typstage.klasse.pdf(); return a && a.fehler || ''",
                                       arguments: [:], in: nil, in: .page) { [weak self] r in
            switch (try? r.get()) as? String {
            case "fragt": self?.melde("Kein PDF: erst eine Klasse wählen")
            case "laedt": self?.melde("Kein PDF: die Klasse wird noch geladen")
            default: break   // alles andere sagt `pdf`
            }
        }
    }

    /// Setzt oder druckt das PDF; die Antwort nennt nur den Dateinamen.
    func pdf(_ dokument: String, amMac: Bool, _ dann: @escaping ([String: Any]) -> Void) {
        melde("PDF wird gesetzt …", fuer: 180)
        pdfBauer.baue(PdfAuftrag(deck: fileURL, dokument: dokument), fenster: amMac ? speakerWindow : nil) { [weak self] e in
            switch e {
            case .fertig(let u, let warnung, let lang):
                self?.letztesPDF = u
                self?.melde("Fertig: " + u.lastPathComponent, [warnung, lang].compactMap { $0 }.joined(separator: "\n\n"))
                var r: [String: Any] = ["ok": true, "pfad": u.lastPathComponent]
                if let warnung { r["warnung"] = warnung }
                if let lang { r["lang"] = lang }
                dann(r)
            case .fehler(let kurz, let lang):
                self?.melde(kurz, lang)
                dann(["fehler": "pdf", "text": kurz, "lang": lang])
            }
        }
    }

    /// Das letzte PDF, sonst die Datei der Klasse: im Finder oder im Teilen-Menü.
    func letztes(klasse: String, teilen: Bool) -> Bool {
        let da = letztesPDF.flatMap { FileManager.default.fileExists(atPath: $0.path) ? $0 : nil }
        guard let u = da ?? ablage.dateiDa(klasse) else { return false }
        if !teilen { NSWorkspace.shared.activateFileViewerSelecting([u]); return true }
        guard let v = speakerView else { return false }
        NSSharingServicePicker(items: [u]).show(relativeTo: NSRect(x: v.bounds.midX, y: v.bounds.maxY - 1, width: 1, height: 1),
                                                of: v, preferredEdge: .minY)
        return true
    }

    /// Holt das Pult nach vorn, etwa wenn dieselbe Datei noch einmal geöffnet wird.
    func nachVorn() { (speakerWindow ?? stageWindow)?.makeKeyAndOrderFront(nil) }

    @objc func neuerSchluessel() {
        let a = NSAlert()
        a.messageText = "Neuen Schlüssel erzeugen?"
        a.informativeText = "Gekoppelte iPads müssen danach neu scannen. Der alte Schlüssel gilt sofort nicht mehr."
        a.addButton(withTitle: "Neuer Schlüssel"); a.addButton(withTitle: "Abbrechen")
        if a.runModal() == .alertFirstButtonReturn { remote?.neuerSchluessel() }
    }

    // MARK: Schließen

    func windowWillClose(_ notification: Notification) {
        guard let w = notification.object as? NSWindow else { return }
        if w === speakerWindow { close() }
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        // Das Publikumsfenster schließt nicht die Präsentation; es geht nur weg.
        if sender === stageWindow, speakerWindow != nil {
            stageWindow.orderOut(nil)
            return false
        }
        if sender === stageWindow { close(); return false }
        return true
    }

    /// Reicht der Bühne etwas vom Schülerserver, als Wert und nie als Quelltext.
    func anBuehne(_ art: String, _ d: [String: Any]) {
        stageView?.callAsyncJavaScript("await typstage.app.nimm(art, d)", arguments: ["art": art, "d": d], in: nil, in: .page) { _ in }
    }

    /// Schließt die eigene Sammlung und liest keine Datei mehr. Immer vor `sichern`: Danach kommt kein Wert mehr, und die Bühne
    /// legt sie als beendet ab. Beim Neuladen nicht, da sammelt sie weiter.
    func sammlungBeenden() {
        leser.beende()
        if let ende = schueler?.beende(deck: fileURL.path) { anBuehne("lage", ende) }
    }

    /// Lässt die Bühne sichern, was noch offen ist. Von selbst täte sie es nicht: Wird eine
    /// Ansicht nur losgelassen, kommt kein `pagehide`. Zurück kommt "" oder der Fehler, nil
    /// ohne Antwort.
    func sichern(_ dann: @escaping (String?) -> Void) {
        var offen = true
        let fertig = { (f: String?) in if offen { offen = false; dann(f) } }
        guard let b = stageView else { return fertig(nil) }
        b.callAsyncJavaScript("""
            const k = window.typstage && window.typstage.klasse;
            return k && k.sichernJetzt ? await k.sichernJetzt() || "" : null;
            """, arguments: [:], in: nil, in: .page) { r in fertig((try? r.get()) as? String) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { fertig(nil) }
    }

    func close() {
        if closing { return }
        closing = true
        // Zu sehen ist sofort nichts mehr, gelöst wird erst nach dem Sichern.
        stageWindow?.orderOut(nil)
        speakerWindow?.orderOut(nil)
        sammlungBeenden()
        sichern { [self] _ in loese() }
    }

    private func loese() {
        if let a = activity { ProcessInfo.processInfo.endActivity(a) }
        config.userContentController.removeScriptMessageHandler(forName: "typstageApp", contentWorld: .page)
        config.userContentController.removeScriptMessageHandler(forName: "typstageHub")
        stageView?.stopLoading()
        speakerView?.stopLoading()
        stageWindow?.orderOut(nil)
        stageWindow?.contentView = nil
        speakerWindow?.delegate = nil
        speakerWindow?.close()
        speakerWindow?.contentView = nil
        onClose?(self)
    }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSMenuItemValidation {
    var startWindow: NSWindow!
    var presentations: [Presentation] = []
    /// Der Server für die iPad-Fernbedienung; startet erst, wenn jemand ihn braucht.
    let remote = RemoteServer()
    /// Nimmt Werte von Schülergeräten entgegen; lauscht nur, solange eine Sammlung offen ist.
    let schueler = Schuelerserver()
    /// Die App wird beendet; es geht keine Sammlung mehr auf.
    private(set) var endet = false
    /// Holt neue Versionen aus den GitHub-Releases; eingesetzt wird beim Beenden.
    let updater = Updater()
    private var updateButton: NSButton!
    /// Menüleisten-Menü „Darstellung“ (Ansicht des Pults).
    private var viewMenu: NSMenu?

    /// Die Präsentation, auf die Menübefehle wirken: die des vorderen Fensters
    /// (Pult oder Bühne); ist nur eine offen, diese. Sonst keine.
    func activePresentation() -> Presentation? {
        for w in [NSApp.keyWindow, NSApp.mainWindow].compactMap({ $0 }) {
            if let p = presentations.first(where: { $0.owns(w) }) { return p }
        }
        return presentations.count == 1 ? presentations.first : nil
    }

    @objc func menuPreset(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        activePresentation()?.setPreset(id)
    }
    @objc func menuCustomize(_ sender: Any?) { activePresentation()?.openPultSheet() }
    @objc func menuReset(_ sender: Any?) { activePresentation()?.resetPult() }
    @objc func menuReload(_ sender: Any?) { activePresentation()?.neuLaden() }
    @objc func menuPdf(_ sender: Any?) { activePresentation()?.stundeAlsPdf() }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        let pultActions: [Selector] = [#selector(menuPreset(_:)), #selector(menuCustomize(_:)),
                                       #selector(menuReset(_:))]
        // Neu starten nie während eines Vortrags.
        if item.action == #selector(updateMenu(_:)) {
            item.title = updater.bereit.map { "Update auf \($0) installieren und neu starten" }
                ?? "Nach Updates suchen …"
            return updater.bereit == nil || presentations.isEmpty
        }
        if item.action == #selector(menuReload(_:)) { return activePresentation() != nil }
        if item.action == #selector(menuPdf(_:)) { return activePresentation()?.klasseDa == true }
        guard let action = item.action, pultActions.contains(action) else { return true }
        guard let p = activePresentation(), p.speakerView != nil, p.pultDa != false else {
            item.state = .off
            return false
        }
        if action == #selector(menuPreset(_:)) {
            item.state = (item.representedObject as? String) == p.pultPreset ? .on : .off
        }
        return true
    }

    // Beim Öffnen des Menüs den Stand frisch lesen; die Häkchen ziehen nach.
    func menuNeedsUpdate(_ menu: NSMenu) {
        guard menu === viewMenu, let p = activePresentation() else { return }
        p.refreshPult { [weak menu, weak p] in
            guard let menu, let p else { return }
            p.markPresets(in: menu)
        }
    }

    func applicationWillFinishLaunching(_ n: Notification) {
        // Schon hier: per „Öffnen mit“ kommen Dateien vor didFinishLaunching an.
        buildMenu()
        buildStartWindow()
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        if presentations.isEmpty { startWindow.makeKeyAndOrderFront(nil) }
        remote.onChange = { [weak self] in self?.presentations.forEach { $0.updateRemoteItem() } }
        if RemoteServer.wasOn { remote.start() }
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil,
            queue: .main) { [weak self] _ in
                self?.presentations.forEach { $0.screensChanged() }
            }
        NSApp.activate(ignoringOtherApps: true)
        updater.onChange = { [weak self] in self?.showUpdate() }
        updater.start()
    }

    /// Erst sichert jede Bühne, was noch offen ist; spätestens nach zwei Sekunden ist Schluss.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if presentations.isEmpty { return .terminateNow }
        endet = true
        presentations.forEach { $0.sammlungBeenden() }
        let alle = DispatchGroup()
        for p in presentations { alle.enter(); p.sichern { _ in alle.leave() } }
        alle.notify(queue: .main) { sender.reply(toApplicationShouldTerminate: true) }
        return .terminateLater
    }

    func applicationWillTerminate(_ n: Notification) {
        PdfBauer.halt()
        schueler.beende()
        updater.einsetzen()
    }

    private func showUpdate() {
        updateButton.isHidden = updater.bereit == nil
        updateButton.title = "Update auf \(updater.bereit ?? "") installieren"
    }

    @objc func updateMenu(_ sender: Any?) {
        if updater.bereit != nil {
            if presentations.isEmpty { updater.neuStarten() }
            return
        }
        Task { @MainActor in
            let a = NSAlert()
            do {
                switch try await updater.suchen() {
                case .aktuell:
                    a.messageText = "Typstage ist aktuell"
                    a.informativeText = "Version \(updater.version)"
                case .bereit(let v):
                    a.messageText = "Version \(v) ist geladen"
                    a.informativeText = "Sie wird beim nächsten Beenden installiert."
                }
            } catch {
                a.messageText = "Keine Update-Prüfung möglich"
                a.informativeText = error.localizedDescription
            }
            a.runModal()
        }
    }

    func application(_ sender: NSApplication, openFiles filenames: [String]) {
        for f in filenames { open(URL(fileURLWithPath: f)) }
        sender.reply(toOpenOrPrint: .success)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { startWindow.makeKeyAndOrderFront(nil) }
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func buildStartWindow() {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 520, height: 340),
                         styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                         backing: .buffered, defer: false)
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.isMovableByWindowBackground = true
        w.isReleasedWhenClosed = false
        let fx = NSVisualEffectView()
        fx.material = .underWindowBackground
        fx.blendingMode = .behindWindow
        fx.state = .active
        let drop = DropView(frame: .zero)
        drop.onDrop = { [weak self] u in self?.open(u) }
        drop.translatesAutoresizingMaskIntoConstraints = false
        fx.addSubview(drop)
        let up = NSButton(title: "", target: self, action: #selector(updateMenu(_:)))
        up.bezelStyle = .rounded
        up.controlSize = .small
        up.isHidden = true
        up.translatesAutoresizingMaskIntoConstraints = false
        fx.addSubview(up)
        updateButton = up
        NSLayoutConstraint.activate([
            drop.leadingAnchor.constraint(equalTo: fx.leadingAnchor),
            drop.trailingAnchor.constraint(equalTo: fx.trailingAnchor),
            drop.topAnchor.constraint(equalTo: fx.topAnchor, constant: 10),
            drop.bottomAnchor.constraint(equalTo: fx.bottomAnchor),
            up.centerXAnchor.constraint(equalTo: fx.centerXAnchor),
            up.bottomAnchor.constraint(equalTo: fx.bottomAnchor, constant: -12),
        ])
        w.contentView = fx
        w.center()
        startWindow = w
    }

    func open(_ url: URL) {
        NSDocumentController.shared.noteNewRecentDocumentURL(url)
        // Dieselbe Datei hat nur ein Fenster: Zwei Bühnen schrieben in dieselbe Klasse.
        if let p = presentations.first(where: { !$0.closing && $0.istDeck(url.resolvingSymlinksInPath()) }) {
            startWindow.orderOut(nil)
            p.nachVorn()
            remote.host = p
            return
        }
        let p = Presentation(fileURL: url)
        p.onClose = { [weak self] p in
            self?.presentations.removeAll { $0 === p }
            self?.remote.host = self?.presentations.last
            if self?.presentations.isEmpty == true { self?.startWindow.makeKeyAndOrderFront(nil) }
        }
        presentations.append(p)
        startWindow.orderOut(nil)
        p.start()
        // Die iPads folgen dem zuletzt geöffneten Deck.
        remote.host = p
    }

    @objc func openDocument(_ sender: Any?) {
        let p = NSOpenPanel()
        p.allowedContentTypes = [.html]
        p.allowsMultipleSelection = false
        if p.runModal() == .OK, let u = p.url { open(u) }
    }

    @objc func showStart(_ sender: Any?) { startWindow.makeKeyAndOrderFront(nil) }

    func buildMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem(); main.addItem(appItem)
        let app = NSMenu()
        app.addItem(withTitle: "Über Typstage",
                    action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
                    keyEquivalent: "")
        app.addItem(withTitle: "Nach Updates suchen …", action: #selector(updateMenu(_:)),
                    keyEquivalent: "").target = self
        app.addItem(.separator())
        app.addItem(withTitle: "Typstage ausblenden", action: #selector(NSApplication.hide(_:)),
                    keyEquivalent: "h")
        app.addItem(withTitle: "Typstage beenden", action: #selector(NSApplication.terminate(_:)),
                    keyEquivalent: "q")
        appItem.submenu = app

        let fileItem = NSMenuItem(); main.addItem(fileItem)
        let file = NSMenu(title: "Ablage")
        file.addItem(withTitle: "Öffnen …", action: #selector(openDocument(_:)), keyEquivalent: "o")
        file.addItem(withTitle: "Präsentation neu laden", action: #selector(menuReload(_:)),
                     keyEquivalent: "r").target = self
        file.addItem(withTitle: "Stunde als PDF", action: #selector(menuPdf(_:)), keyEquivalent: "").target = self
        file.addItem(withTitle: "Startfenster", action: #selector(showStart(_:)), keyEquivalent: "n")
        file.addItem(withTitle: "Fenster schließen", action: #selector(NSWindow.performClose(_:)),
                     keyEquivalent: "w")
        fileItem.submenu = file

        // Bearbeiten, damit Kopieren/Einsetzen in Notizfeldern der Sprecheransicht geht.
        let editItem = NSMenuItem(); main.addItem(editItem)
        let edit = NSMenu(title: "Bearbeiten")
        edit.addItem(withTitle: "Ausschneiden", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Kopieren", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Einsetzen", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Alles auswählen", action: #selector(NSText.selectAll(_:)),
                     keyEquivalent: "a")
        editItem.submenu = edit

        // Darstellung: Ansicht des Pults der vorderen Präsentation (⌘1–⌘3 sind sonst frei;
        // das Deck selbst wertet Ziffern nur ohne ⌘ aus).
        let viewItem = NSMenuItem(); main.addItem(viewItem)
        let view = NSMenu(title: "Darstellung")
        view.delegate = self
        for p in Presentation.presets {
            let it = view.addItem(withTitle: p.title, action: #selector(menuPreset(_:)),
                                  keyEquivalent: p.key)
            it.target = self
            it.representedObject = p.id
        }
        view.addItem(.separator())
        view.addItem(withTitle: "Ansicht anpassen …", action: #selector(menuCustomize(_:)),
                     keyEquivalent: "").target = self
        view.addItem(withTitle: "Ansicht zurücksetzen", action: #selector(menuReset(_:)),
                     keyEquivalent: "").target = self
        viewItem.submenu = view
        viewMenu = view

        let winItem = NSMenuItem(); main.addItem(winItem)
        let win = NSMenu(title: "Fenster")
        win.addItem(withTitle: "Vollbild", action: #selector(NSWindow.toggleFullScreen(_:)),
                    keyEquivalent: "f").keyEquivalentModifierMask = [.control, .command]
        win.addItem(withTitle: "Im Dock ablegen", action: #selector(NSWindow.miniaturize(_:)),
                    keyEquivalent: "m")
        winItem.submenu = win
        NSApp.windowsMenu = win
        NSApp.mainMenu = main
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
