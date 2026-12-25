// Die Sprecheransicht in einer WKWebView.
//
// Die Seite kommt vom Mac und bringt die Weiche schon mit (WebSocket zum Hub).
// Hier kommt nur dazu, was ein iPad braucht: Knöpfe lösen die Tasten des Pults
// aus, der Handballen malt nicht, kein Zoom und keine Textauswahl, die Leiste
// erfährt, ob die Verbindung steht und ob der Saal schwarz oder eingefroren ist.

import SwiftUI
import WebKit
import Observation

/// Sagt dem Pult, dass sein Bildschirm gespiegelt wird; 0 = nein. Gilt vor dem Laden wie
/// danach. Dieselbe Zeile steht in der Mac-App, pruefe.sh vergleicht sie.
func spiegelRuf(_ nr: Int) -> String { "window.tsGespiegelt=\(nr);if(window.typstage&&typstage.pult&&typstage.pult.gespiegelt)typstage.pult.gespiegelt(\(nr));void 0" }

enum StiftModus: String, CaseIterable, Identifiable {
    /// Sobald der Pencil einmal auf der Folie war, zeichnet nur noch er.
    case automatisch
    case nurPencil
    case auchFinger
    var id: String { rawValue }
    var titel: String {
        switch self {
        case .automatisch: "Automatisch"
        case .nurPencil: "Nur Apple Pencil zeichnet"
        case .auchFinger: "Finger zeichnen auch"
        }
    }
    var erklaerung: String {
        switch self {
        case .automatisch: "Nach dem ersten Pencil-Strich zeichnet nur noch der Pencil; der aufgelegte Handballen malt nicht mit."
        case .nurPencil: "Finger zeichnen nie auf der Folie. Geblättert wird mit den Pfeilen unten."
        case .auchFinger: "Finger und Pencil zeichnen gleichermaßen."
        }
    }
}

@MainActor @Observable
final class WebController: NSObject {
    /// Die WebSocket-Verbindung der Seite zum Mac steht.
    private(set) var verbunden = false
    /// Die Seite ist eine Sprecheransicht (typstage geladen, Rolle speaker).
    private(set) var istPult = false
    private(set) var schwarz = false
    private(set) var frost = false
    /// Das Deck hat Video oder Ton.
    private(set) var medien = false
    private(set) var geladeneURL: URL?
    /// Wann die Verbindung zuletzt stand (für den Wachhund).
    private(set) var zuletztVerbunden = Date.distantPast

    var stiftModus: StiftModus = .automatisch {
        didSet {
            UserDefaults.standard.set(stiftModus.rawValue, forKey: "stiftModus")
            js("window.__tsStiftModus && window.__tsStiftModus('\(stiftModus.rawValue)')")
        }
    }

    /// Das iPad wird gespiegelt (AirPlay, Kabel), übertragen oder aufgezeichnet. Gemeldet
    /// wird eine Nummer: Aufgedecktes gilt nur für diese eine Spiegelung.
    var gespiegelt = false {
        didSet {
            guard gespiegelt != oldValue else { return }
            spiegelung = gespiegelt ? Int(Date().timeIntervalSince1970 * 1000) : 0
            setzeSkripte()
            js(spiegelRuf(spiegelung))
        }
    }
    @ObservationIgnored private var spiegelung = 0

    let webView: WKWebView
    private var poll: Timer?

    override init() {
        let c = WKWebViewConfiguration()
        c.allowsInlineMediaPlayback = true
        // Fenster nur nach einem Tipp, nicht von selbst aus einer eingebetteten Seite.
        c.preferences.javaScriptCanOpenWindowsAutomatically = false
        c.mediaTypesRequiringUserActionForPlayback = []
        c.applicationNameForUserAgent = "Mobile/15E148 TypstageRemote/1"
        let modus = StiftModus(rawValue: UserDefaults.standard.string(forKey: "stiftModus") ?? "") ?? .automatisch
        webView = WKWebView(frame: .zero, configuration: c)
        stiftModus = modus
        super.init()
        setzeSkripte()
        webView.configuration.userContentController.add(WeakHandler(self), name: "app")
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 0.08, green: 0.1, blue: 0.13, alpha: 1)
        webView.scrollView.backgroundColor = webView.backgroundColor
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsBackForwardNavigationGestures = false
        webView.allowsLinkPreview = false
        #if DEBUG
        webView.isInspectable = true
        #endif
        poll = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.abfragen() }
        }
    }

    private func setzeSkripte() {
        let ucc = webView.configuration.userContentController
        ucc.removeAllUserScripts()
        for q in [Self.helfer(modus: stiftModus), spiegelRuf(spiegelung)] {
            ucc.addUserScript(WKUserScript(source: q, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
    }

    // MARK: Laden

    func laden(_ url: URL) {
        geladeneURL = url
        // Was der Mac noch nicht hat, legt die Seite vorher beiseite.
        webView.evaluateJavaScript("window.__tsHub&&__tsHub.sichere&&__tsHub.sichere();void 0") { [weak self] _, _ in
            guard let self, self.geladeneURL == url else { return }
            self.webView.load(URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData))
        }
    }

    /// Der Mac antwortet wieder, vielleicht unter einer neuen Adresse: Die Seite, die
    /// dasteht, soll sich selbst verbinden.
    func wecke(_ url: URL, leitung: Int?) {
        geladeneURL = url
        js("window.__tsHub&&__tsHub.wecke&&__tsHub.wecke('\(url.absoluteString)', \(leitung ?? 0))")
    }

    /// Das Blatt „Ansicht anpassen“; ein älteres Deck hat dafür nur die Taste.
    func ansichtAnpassen() {
        js("window.typstage&&typstage.pult&&typstage.pult.blatt?typstage.pult.blatt(true):window.__tsTaste&&window.__tsTaste(',')")
    }

    func neuLaden() {
        if let u = geladeneURL { laden(u) } else { webView.reload() }
    }

    // MARK: Tasten

    /// Löst im Pult die Taste aus, als käme sie von einer Tastatur.
    func taste(_ key: String, shift: Bool = false) {
        let k = key.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "'", with: "\\'")
        js("window.__tsTaste && window.__tsTaste('\(k)', \(shift))")
    }

    /// Die Tastatur soll im Pult landen, ohne dass man erst hineintippt.
    func fokus() {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.webView.window != nil else { return }
            // Die Tasten nimmt WebKits Inhaltsansicht an, nicht die WKWebView selbst.
            let inhalt = self.webView.scrollView.subviews.first {
                String(describing: type(of: $0)).hasPrefix("WKContent")
            }
            (inhalt ?? self.webView).becomeFirstResponder()
        }
    }

    private func js(_ s: String) {
        webView.evaluateJavaScript(s + "; void 0", completionHandler: nil)
    }

    // MARK: Stand der Seite

    private func abfragen() {
        let s = """
        JSON.stringify({p: !!(window.typstage && typstage.rolle === 'speaker'),
          s: !!(window.typstage && typstage.sprecher && typstage.sprecher.schwarz && typstage.sprecher.schwarz()),
          f: !!(window.typstage && typstage.sprecher && typstage.sprecher.frost && typstage.sprecher.frost()),
          m: !!document.querySelector('.ts-slide video, .ts-slide audio, .ts-slide [data-medium]'),
          v: !!window.__tsVerbunden})
        """
        webView.evaluateJavaScript(s) { [weak self] r, _ in
            guard let self, let t = r as? String, let d = t.data(using: .utf8),
                  let o = try? JSONSerialization.jsonObject(with: d) as? [String: Bool] else { return }
            self.istPult = o["p"] ?? false
            self.schwarz = o["s"] ?? false
            self.frost = o["f"] ?? false
            self.medien = o["m"] ?? false
            self.setzeVerbunden(o["v"] ?? false)
        }
    }

    fileprivate func setzeVerbunden(_ v: Bool) {
        if v { zuletztVerbunden = Date() }
        if verbunden != v { verbunden = v }
    }

    fileprivate func nachricht(_ body: Any) {
        guard let o = body as? [String: Any] else { return }
        if let v = o["verbunden"] as? Bool { setzeVerbunden(v) }
    }

    // MARK: Hilfsskript im Pult

    private static func helfer(modus: StiftModus) -> String {
        """
        (function(){
          // Tasten: dieselbe Taste wie von einer Tastatur. Ein offenes Textfeld gibt
          // vorher den Fokus ab, sonst hielte typstage die Taste für Tippen.
          window.__tsTaste = function (k, shift) {
            var a = document.activeElement;
            if (a && a !== document.body && a.blur) a.blur();
            var o = { key: k, bubbles: true, cancelable: true, shiftKey: !!shift };
            document.dispatchEvent(new KeyboardEvent("keydown", o));
          };

          // Verbindung: die Weiche meldet sich mit `tshub`.
          window.__tsVerbunden = false;
          addEventListener("tshub", function (e) {
            window.__tsVerbunden = !!(e.detail && e.detail.verbunden);
            try { webkit.messageHandlers.app.postMessage({ verbunden: window.__tsVerbunden }); } catch (x) {}
          });

          // Handballen: Berührungen auf der Folie verwerfen, wenn nur der Pencil zeichnen soll.
          // Wischen zum Blättern läuft über Touch-Events und bleibt.
          var modus = "\(modus.rawValue)", stiftGesehen = false;
          window.__tsStiftModus = function (m) { modus = m; };
          function aufFolie(t) { var s = document.getElementById("ts-stage"); return s && t && s.contains(t); }
          function sieb(e) {
            if (e.pointerType === "pen") { if (aufFolie(e.target)) stiftGesehen = true; return; }
            if (e.pointerType !== "touch") return;
            var nur = modus === "nurPencil" || (modus === "automatisch" && stiftGesehen);
            if (!nur || !aufFolie(e.target)) return;
            // Ein offenes Textfeld: Tippen hinein (Cursor) und daneben (schließen) bleibt.
            var a = document.activeElement;
            if (a && (a.tagName === "TEXTAREA" || a.tagName === "INPUT")) return;
            e.stopImmediatePropagation();
          }
          ["pointerdown", "pointermove", "pointerup", "pointercancel"].forEach(function (t) {
            addEventListener(t, sieb, true);
          });

          // Kein Zoom, keine Lupe, keine Textauswahl außer in Eingabefeldern.
          function stil() {
            var v = document.querySelector('meta[name="viewport"]');
            if (!v) { v = document.createElement("meta"); v.name = "viewport"; document.head.appendChild(v); }
            v.content = "width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover";
            var st = document.createElement("style");
            st.textContent = "html,body{-webkit-touch-callout:none;-webkit-user-select:none;user-select:none;" +
              "-webkit-text-size-adjust:100%}input,textarea,[contenteditable],[contenteditable] *{" +
              "-webkit-user-select:text;user-select:text}";
            document.head.appendChild(st);
          }
          if (document.head) stil(); else addEventListener("DOMContentLoaded", stil);
        })();
        """
    }
}

extension WebController: WKNavigationDelegate, WKUIDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        // Hardwaretastatur: die Tasten sollen ohne Antippen im Pult landen.
        fokus()
        abfragen()
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        // iOS hat den Web-Prozess beendet (Hintergrund, Speicher): sonst bliebe es weiß.
        setzeVerbunden(false)
        neuLaden()
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
        // Links nicht in der Fernbedienung öffnen, sondern in Safari – auch auf Dateien
        // neben dem Deck: sie stünden sonst anstelle des Pults da, ohne Weg zurück.
        if navigationAction.navigationType == .linkActivated, let u = navigationAction.request.url,
           navigationAction.targetFrame?.isMainFrame ?? true,
           !(vomMac(u) && u.path == webView.url?.path) {
            oeffneAussen(u)
            decisionHandler(.cancel)
            return
        }
        // Von selbst darf der Hauptrahmen nur beim Mac bleiben (dessen Adresse wechselt
        // mit dem Deck); eine eingebettete Seite führt ihn nirgendwohin.
        if navigationAction.targetFrame?.isMainFrame == true, let u = navigationAction.request.url, !vomMac(u) {
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    private func vomMac(_ u: URL) -> Bool {
        u.host == geladeneURL?.host && u.port == geladeneURL?.port
    }

    private func oeffneAussen(_ u: URL) {
        guard ["http", "https", "mailto"].contains(u.scheme?.lowercased() ?? "") else { return }
        UIApplication.shared.open(u)
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        // `n` („Vortrag nach vorn“) öffnet im Browser ein Fenster; hier gibt es keins.
        if let u = navigationAction.request.url, !vomMac(u) { oeffneAussen(u) }
        return nil
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor () -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        guard zeige(a) else { return completionHandler() }
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping @MainActor (Bool) -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Abbrechen", style: .cancel) { _ in completionHandler(false) })
        a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        guard zeige(a) else { return completionHandler(false) }
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String,
                 defaultText: String?, initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping @MainActor (String?) -> Void) {
        let a = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
        a.addTextField { $0.text = defaultText }
        a.addAction(UIAlertAction(title: "Abbrechen", style: .cancel) { _ in completionHandler(nil) })
        a.addAction(UIAlertAction(title: "OK", style: .default) { [weak a] _ in
            completionHandler(a?.textFields?.first?.text)
        })
        guard zeige(a) else { return completionHandler(nil) }
    }

    /// Zeigt einen Dialog über dem obersten Controller; false, wenn es keinen gibt.
    private func zeige(_ a: UIAlertController) -> Bool {
        var vc = webView.window?.rootViewController
        while let p = vc?.presentedViewController { vc = p }
        guard let vc else { return false }
        vc.present(a, animated: true)
        return true
    }
}

/// Der Script-Message-Handler hält sein Ziel sonst fest.
private final class WeakHandler: NSObject, WKScriptMessageHandler {
    weak var ziel: WebController?
    init(_ z: WebController) { ziel = z }
    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
        MainActor.assumeIsolated {
            // Auch eine eingebettete fremde Seite erreicht den Handler; gehört wird nur das Pult.
            let h = m.frameInfo.securityOrigin
            guard m.frameInfo.isMainFrame, h.host == ziel?.geladeneURL?.host,
                  h.port == ziel?.geladeneURL?.port ?? 0 else { return }
            ziel?.nachricht(m.body)
        }
    }
}

/// Die WebView in SwiftUI.
struct WebViewHost: UIViewRepresentable {
    let controller: WebController
    func makeUIView(context: Context) -> WKWebView { controller.webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
