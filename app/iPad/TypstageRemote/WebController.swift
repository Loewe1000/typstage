// Die Sprecheransicht in einer WKWebView.
//
// Die Seite kommt vom Mac und bringt die Weiche schon mit (WebSocket zum Hub).
// Hier kommt nur dazu, was ein iPad braucht: Knöpfe lösen die Tasten des Pults
// aus, der Handballen malt nicht, kein Zoom und keine Textauswahl, die Leiste
// erfährt, ob die Verbindung steht und ob der Saal schwarz oder eingefroren ist.

import SwiftUI
import WebKit
import Observation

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
    private(set) var geladeneURL: URL?
    /// Wann die Verbindung zuletzt stand (für den Wachhund).
    private(set) var zuletztVerbunden = Date.distantPast

    var stiftModus: StiftModus = .automatisch {
        didSet {
            UserDefaults.standard.set(stiftModus.rawValue, forKey: "stiftModus")
            js("window.__tsStiftModus && window.__tsStiftModus('\(stiftModus.rawValue)')")
        }
    }

    let webView: WKWebView
    private var poll: Timer?

    override init() {
        let c = WKWebViewConfiguration()
        c.allowsInlineMediaPlayback = true
        c.mediaTypesRequiringUserActionForPlayback = []
        c.applicationNameForUserAgent = "Mobile/15E148 TypstageRemote/1"
        let ucc = WKUserContentController()
        let modus = StiftModus(rawValue: UserDefaults.standard.string(forKey: "stiftModus") ?? "") ?? .automatisch
        ucc.addUserScript(WKUserScript(source: Self.helfer(modus: modus), injectionTime: .atDocumentStart,
                                       forMainFrameOnly: true))
        c.userContentController = ucc
        webView = WKWebView(frame: .zero, configuration: c)
        stiftModus = modus
        super.init()
        ucc.add(WeakHandler(self), name: "app")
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

    // MARK: Laden

    func laden(_ url: URL) {
        geladeneURL = url
        webView.load(URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData))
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
          v: !!window.__tsVerbunden})
        """
        webView.evaluateJavaScript(s) { [weak self] r, _ in
            guard let self, let t = r as? String, let d = t.data(using: .utf8),
                  let o = try? JSONSerialization.jsonObject(with: d) as? [String: Bool] else { return }
            self.istPult = o["p"] ?? false
            self.schwarz = o["s"] ?? false
            self.frost = o["f"] ?? false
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
        // Links aus Notizen nicht in der Fernbedienung öffnen, sondern in Safari.
        if navigationAction.navigationType == .linkActivated, let u = navigationAction.request.url,
           u.host != geladeneURL?.host {
            UIApplication.shared.open(u)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        // `n` („Vortrag nach vorn“) öffnet im Browser ein Fenster; hier gibt es keins.
        if let u = navigationAction.request.url, u.host != geladeneURL?.host { UIApplication.shared.open(u) }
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
        let body = m.body
        MainActor.assumeIsolated { ziel?.nachricht(body) }
    }
}

/// Die WebView in SwiftUI.
struct WebViewHost: UIViewRepresentable {
    let controller: WebController
    func makeUIView(context: Context) -> WKWebView { controller.webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
