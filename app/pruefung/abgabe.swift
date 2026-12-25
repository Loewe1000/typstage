// Eine Stunde mit Schul-iPads, alles echt: die App, die Bühne in ihrer WKWebView, das Pult übers
// Netz wie auf dem iPad der Lehrkraft, der Schülerserver und die Eingabeseite in eigenen WebViews.
// Den Server allein prüft schueler.swift, die Brücke schueler-app.swift; Nummern A7, A8, A9 und
// A12 nach dem Plan zu Schritt 4. Deck: abgabe.typ.
//
//   abgabe     Karte lesen (A9), abgeben, Handänderung, Abriss am Pult, lösen, zeigen, Leck (A12)
//   dreissig   30 Geräte, Bühne mittendrin neu geladen; „Ergebnis zeigen“ gegen Abgaben unterwegs
//   schluss    Klassenwechsel, Fenster zu, zweite Präsentation (A8)
//   absturz7   die ganze App mitten im Sammeln getötet und wieder geöffnet (A7)
//   absturzbuehne  nur der Webprozess der Bühne getötet, mit und ohne Klasse; Vortrag zu, während sie lädt
//
// PRUEF_BILDER=<ordner> legt von `abgabe` jeden Schritt als Bild ab.

import AppKit
import CoreImage
import WebKit

let abgabeAbschnitte: [(String, @MainActor () async -> Void)] =
    [("abgabe", abgabe), ("dreissig", dreissig), ("schluss", schluss), ("absturz7", absturz7), ("absturzbuehne", absturzbuehne)]

// MARK: Werkzeug

/// Griffe am Pult: gedrückt wird, was auf dem Schirm steht, nicht die Schnittstelle.
private let griffe = """
function knopf(t){var da=function(b){return !!b&&b.getClientRects().length>0},k=document.querySelector(t==='Werte'?'[data-k=werte]':'[data-k=ergebnis]');
  if(t==='Werte')return da(k)?k:undefined;
  if(/^Ergebnis/.test(t))return da(k)&&(k.getAttribute('aria-pressed')==='true')===/verbergen/.test(t)?k:undefined;
  return [].filter.call(document.querySelectorAll('#ts-sp-blatt button'),function(b){return da(b)&&b.textContent.trim().indexOf(t)===0})[0]}
function blatt(){var b=document.querySelector('#ts-sp-blatt:not([hidden]) .ts-sp-werte');return b&&!b.hidden?b:null}
function drueck(t){var b=t==='zu'?document.querySelector('.ts-sp-blattzu'):/^w-/.test(t)?document.querySelector('.ts-sp-werte [data-k='+t+']'):knopf(t)||document.querySelector('.ts-sp-werte [data-t="'+t+'"]');if(!b)return 'fehlt: '+t;if(b.disabled)return 'gesperrt: '+t;b.click();return 'ja'}
function auf(){return blatt()?'ja':drueck('Werte')}
function fuss(){return blatt()?['w-ipads','w-qr'].map(function(k){k=blatt().querySelector('[data-k='+k+']');return k.disabled?'blass':k.getAttribute('aria-pressed')==='true'?'an':'aus'}).join(' '):'nichts'}
function satz(){var p=blatt()&&document.querySelector('#ts-sp-blatt .ts-sp-wsatz');return p?p.textContent:''}
function reihe(g){var z=blatt()&&blatt().querySelector('.ts-sp-wzeile[data-id="g:'+g+'"]');return z?z.lastChild.getAttribute('aria-label')||'':'fehlt'}
"""
@MainActor private func pult(_ v: WKWebView, _ was: String) async -> String {
    await js(v, "(function(){\(griffe);return (\(was))})()")
}
@MainActor private func pultBis(_ s: Double, _ v: WKWebView, _ was: String) async -> Bool {
    await bis(s, v, "(function(){\(griffe);return !!(\(was))})()", "true")
}

/// Das iPad der Lehrkraft: nur der Server, kein Fenster der App.
@MainActor private func lehreripad(_ breit: Double = 1180, _ hoch: Double = 820) async -> (WKWebView, NSWindow) {
    let (v, w) = ipad(delegate.remote.entryURL(host: "127.0.0.1") ?? "")
    w.setContentSize(NSSize(width: breit, height: hoch))
    _ = await bis(15, v, "!!(window.typstage && typstage.rolle === 'speaker' && typstage.sammlung)", "true")
    _ = await bis(5) { delegate.remote.connectedCount > 0 }
    await warte(1.2)
    return (v, w)
}
@MainActor private func weg(_ w: NSWindow) { w.contentView = nil; w.close() }

/// Was auf der Bühne gilt.
private let lauf = "(function(){var l=typstage.sammlung.lage()||{};return [l.id||'-',l.adresse||'-',l.code||'-'].join()})()"
@MainActor private func ort(_ p: Presentation) async -> (id: String, port: UInt16, code: String) {
    let l = await js(p.stageView, lauf).split(separator: ",").map(String.init)
    return (l.first ?? "", l.count == 3 ? UInt16(l[1].split(separator: ":").last ?? "") ?? 0 : 0, l.last ?? "")
}
/// Rohwerte eines Eintrags auf der Bühne, „-“ ohne.
@MainActor private func wert(_ p: Presentation, _ e: String, _ id: String = "wurf") async -> String {
    await js(p.stageView, "(function(){var e=((typstage.pruef.klasse().dok.sammlungen['\(id)']||{}).eintraege||{})['\(e)'];return e&&!e.weg?Object.keys(e.roh).sort().map(function(k){return e.roh[k]}).join():'-'})()")
}
private func datei(_ deck: String, _ k: String) -> URL { arbeit.appendingPathComponent("\(deck).klassen/\(k).json") }
private func sammlung(_ deck: String, _ k: String, _ id: String = "wurf") -> [String: Any] {
    let o = (try? JSONSerialization.jsonObject(with: Data(inhalt(datei(deck, k)).utf8))) as? [String: Any]
    return (o?["sammlungen"] as? [String: Any])?[id] as? [String: Any] ?? [:]
}
private func inDatei(_ deck: String, _ k: String, _ e: String, _ id: String = "wurf") -> String {
    let r = ((sammlung(deck, k, id)["eintraege"] as? [String: Any])?[e] as? [String: Any])?["roh"] as? [String: String] ?? [:]
    return r.isEmpty ? "-" : r.keys.sorted().map { r[$0]! }.joined(separator: ",")
}
private func sammelmerker() -> String { UserDefaults.standard.dictionary(forKey: Schuelerserver.merker)?["code"] as? String ?? "-" }
private func kennungen(_ u: URL) -> Bool { inhalt(u).range(of: "\"(ger|ab)\":", options: .regularExpression) != nil }

@MainActor private func bild(_ v: WKWebView?) async -> NSImage? {
    guard let v else { return nil }
    let c = WKSnapshotConfiguration(); c.afterScreenUpdates = true
    return await withCheckedContinuation { k in v.takeSnapshot(with: c) { i, _ in k.resume(returning: i) } }
}
@MainActor private func leg(_ v: WKWebView?, _ name: String) async {
    guard let o = umgebung["PRUEF_BILDER"], !o.isEmpty else { return }
    await warte(0.5)
    guard let i = await bild(v), let c = i.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return print("  --   kein Bild: \(name)") }
    try? NSBitmapImageRep(cgImage: c).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: o).appendingPathComponent(name + ".png"))
}
/// Liest den Code aus dem Bild wie eine Kamera; `breit`: auf so viele Punkte verkleinert.
@MainActor private func gelesenerCode(_ v: WKWebView?, breit: Double? = nil) async -> String {
    guard let i = await bild(v), let c = i.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return "kein Bild" }
    var x = CIImage(cgImage: c)
    if let breit { let m = breit / x.extent.width; x = x.transformed(by: CGAffineTransform(scaleX: m, y: m)) }
    let d = CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh])
    return (d?.features(in: x) ?? []).compactMap { ($0 as? CIQRCodeFeature)?.messageString }.joined(separator: " ")
}

/// Ein Schüler-iPad mit der echten Seite.
@MainActor private final class Kind {
    let s: Pruefseite
    init(_ p: UInt16, _ code: String) { s = Pruefseite(p, code) }
    func lage() async -> String { await s.lage() }
    func liest(_ t: String, _ sek: Double = 12) async -> Bool { await s.bis(sek, "document.getElementById('lage').textContent.indexOf('\(t)')>=0") }
    func seite() async -> String { await s.js("document.getElementById('m').innerText.replace(/\\s+/g,' ')") }
    func waehle(_ g: Int) async -> Bool {
        guard await s.bis(10, "document.querySelectorAll('.kacheln button').length>=\(g)") else { return false }
        _ = await s.js("document.querySelectorAll('.kacheln button')[\(g - 1)].click()")
        return await s.bis(8, "document.querySelectorAll('.feld input').length>0")
    }
    /// Mit dem Finger auf dem Zahlenfeld, Ziffer für Ziffer.
    func tippe(_ w: [String]) async {
        let l = String(decoding: try! JSONSerialization.data(withJSONObject: w), as: UTF8.self)
        _ = await s.js("""
            (function(){\(l).forEach(function(x,i){var n=document.querySelectorAll('.feld input')[i];n.focus();n.select();
            x.split('').forEach(function(z){var b=document.getElementById('t'+z);['pointerdown','pointerup'].forEach(function(a){b.dispatchEvent(new PointerEvent(a,{bubbles:true,cancelable:true,button:0,pointerId:1}))})})});return 1})()
            """)
        await warte(0.05)
    }
    func abgeben() async { _ = await s.js("(document.querySelector('.fuss .haupt').click(),1)") }
    func gib(_ w: [String]) async { await tippe(w); await abgeben() }
    func knopf(_ t: String) async -> Bool {
        await s.js("(function(){var b=[].filter.call(document.querySelectorAll('main button'),function(b){return b.offsetParent&&b.textContent.indexOf('\(t)')===0})[0];if(!b)return false;b.click();return true})()") == "true"
    }
    func groesse(_ b: Double, _ h: Double, dunkel: Bool = false) async {
        s.w.appearance = NSAppearance(named: dunkel ? .darkAqua : .aqua)
        s.w.setContentSize(NSSize(width: b, height: h)); await warte(0.3)
    }
    func zu() { s.w.contentView = nil; s.w.close() }
}
private let zwoelf = ["12", "15", "9", "14", "13", "17"]   // zusammen 80
private func mit(_ erste: Int) -> [String] { ["\(erste)", "\(27 - erste)", "9", "14", "13", "17"] }

/// Vom Titel zur Folie mit der Tabelle; steht die Karte, nimmt der erste Druck nur sie weg.
@MainActor private func zurTabelle(_ p: Presentation, _ v: WKWebView) async {
    for _ in 0..<2 where await js(p.stageView, schritt) != "#slide-2" {
        _ = await js(v, taste("ArrowRight"))
        _ = await bis(1.5, p.stageView, schritt, "#slide-2")
    }
    _ = await bis(4, v, "typstage.current", "1")
}

// MARK: Eine Stunde

@MainActor private func abgabe() async {
    let nachlauf = delegate.schueler.grenzen.nachlauf
    delegate.schueler.grenzen.nachlauf = 6   // damit die Seite „Geschlossen“ noch liest; in der App 20 s
    defer { delegate.schueler.grenzen.nachlauf = nachlauf }
    // A9: Der Code auf der Bühne führt genau dorthin, wo der Server wartet: hell, dunkel, 4:3.
    for (name, was) in [("abgabe-dunkel", "dunkel"), ("abgabe-43", "4:3")] {
        let p = await oeffne(name + ".html")
        _ = await rufe(p.stageView, "typstage.klasse.neu('7A')")
        _ = await js(p.stageView, "typstage.sammlung.oeffne('wurf')")
        _ = await bis(5, p.stageView, "!!(typstage.sammlung.lage()||{}).karte", "true")
        let o = await ort(p), soll = "http://127.0.0.1:\(o.port)/\(o.code)"
        let ist = await gelesenerCode(p.stageView)
        pruefe(o.port != 0 && ist == soll, "A9 \(was): der Code ist von der Bühne zu lesen", ist)
        await leg(p.stageView, "1-buehne-karte-" + name.dropFirst(7))
        await zu(p)
    }

    let p = await oeffne("abgabe.html")
    _ = await rufe(p.stageView, "typstage.klasse.neu('Geheim9')")
    let (v, w) = await lehreripad()
    await zurTabelle(p, v)
    let klassen = await js(p.stageView, "typstage.klasse.stand().k")
    pruefe(await pult(v, "auf()") == "ja", "das Werteblatt geht am iPad auf")
    await leg(v, "2-pult-quer-vorher")
    pruefe(await pult(v, "fuss()") == "aus blass", "dort stehen „iPads sammeln“ und, noch blass, „QR-Code“", await pult(v, "fuss()"))
    _ = await pult(v, "drueck('w-ipads')")
    pruefe(await bis(6, p.stageView, "!!(typstage.sammlung.lage()||{}).karte", "true"), "gedrückt: die Karte steht im Saal")
    let o = await ort(p), soll = "http://127.0.0.1:\(o.port)/\(o.code)"
    guard o.port != 0 else { weg(w); await zu(p); return }
    await warte(0.4)
    for (was, x, breit) in [("Bühne", p.stageView!, nil), ("Bühne, wie von hinten (480 Punkte)", p.stageView!, 480), ("Pult am iPad", v, nil)] as [(String, WKWebView, Double?)] {
        let ist = await gelesenerCode(x, breit: breit)
        pruefe(ist == soll, "A9 \(was): der Code ist zu lesen", ist)
    }
    let text = await js(p.stageView, "document.getElementById('ts-einladung').innerText.replace(/\\s+/g,' ')")
    pruefe(text.contains("127.0.0.1:\(o.port)") && text.replacingOccurrences(of: " ", with: "").contains("Code" + o.code), "A9 … und steht zum Abtippen daneben", text)
    await leg(p.stageView, "1-buehne-karte-hell"); await leg(v, "3-pult-quer-karte")

    // Drei Gruppen geben ab.
    let a = Kind(o.port, o.code), b = Kind(o.port, o.code), c = Kind(o.port, o.code)
    _ = await a.s.bis(10, "document.querySelectorAll('.kacheln button').length===7")
    await a.groesse(1180, 820); await leg(a.s.v, "4-schueler-quer-gruppen")
    pruefe(await a.waehle(3), "das Kind wählt Gruppe 3", await a.lage())
    pruefe(await a.s.js("document.querySelectorAll('.feld input').length") == "6", "sechs Felder")
    await a.tippe(Array(zwoelf.prefix(4))); await leg(a.s.v, "5-schueler-quer-tippt")
    await a.gib(zwoelf)
    pruefe(await a.liest("Angekommen (Gruppe 3)"), "es liest „Angekommen“", await a.lage())
    pruefe(await wert(p, "g:3") == zwoelf.joined(separator: ","), "… und der Wert steht auf der Bühne", await wert(p, "g:3"))
    await leg(a.s.v, "6-schueler-quer-angekommen")
    await a.groesse(820, 1180, dunkel: true); await leg(a.s.v, "6-schueler-hoch-dunkel")
    await a.groesse(1180, 820)
    _ = await b.waehle(1); await b.gib(mit(10)); _ = await b.liest("Angekommen")
    _ = await c.waehle(6)
    pruefe(await pultBis(5, v, "satz()==='3 iPads da. 5 Gruppen fehlen noch.'"), "das Pult sagt, wie viele fehlen", await pult(v, "satz()"))
    // Verdeckt: Kein Wert steht im Saal, auch nicht für Vorlesehilfen.
    let saal = "(function(){var t=[];document.querySelectorAll('#ts-stage *').forEach(function(x){if(/^(script|style)$/i.test(x.tagName))return;[].forEach.call(x.attributes,function(a){if(/^(aria-|title|alt|value)/.test(a.name))t.push(a.value)});[].forEach.call(x.childNodes,function(n){if(n.nodeType===3)t.push(n.data)})});return t.join('|')})()"
    let verdeckt = await js(p.stageView, saal)
    pruefe(!verdeckt.contains("|12|") && !verdeckt.contains("|15|") && verdeckt.contains("2 von 7"), "im Saal nur „2 von 7“, kein Wert", String(verdeckt.suffix(160)))

    // „Weiter“ nimmt erst die Karte weg, gesammelt wird weiter.
    _ = await pult(v, "drueck('zu')")
    _ = await js(v, taste("ArrowRight"))
    pruefe(await bis(3, p.stageView, "document.getElementById('ts-einladung') ? 1 : 0", "0"), "„Weiter“ am iPad nimmt die Karte weg")
    let o2 = await ort(p)
    pruefe(await js(p.stageView, schritt) != "#slide-3" && o2.code == o.code, "… und nichts sonst", await js(p.stageView, schritt))
    await leg(p.stageView, "7-buehne-verdeckt")

    // Handänderung: Danach ändert das iPad der Gruppe nichts mehr, und das Pult sieht den Wunsch.
    _ = await pult(v, "auf()")
    _ = await js(v, "typstage.sammlung.setze('wurf',{g:'3',roh:{'1':'11','2':'16'}})")
    let hand = "11,16,9,14,13,17", ersatz = ContinuousClock.now + .seconds(4)
    while await wert(p, "g:3") != hand, .now < ersatz { await warte(0.05) }
    pruefe(await wert(p, "g:3") == hand, "Handänderung am iPad der Lehrkraft gilt auf der Bühne", await wert(p, "g:3"))
    await a.gib(["10", "17"])
    pruefe(await a.liest("Die Lehrkraft hat euren Wert übernommen"), "die Gruppe ändert: das iPad sagt, dass der Wert vorn übernommen ist", await a.lage())
    pruefe(await wert(p, "g:3") == hand, "… und die Hand gilt weiter", await wert(p, "g:3"))
    pruefe(await pultBis(4, v, "reihe(3).indexOf('iPad meldet')>=0"), "… am Pult steht es an der Gruppe", await pult(v, "reihe(3)"))
    _ = await pult(v, "drueck('f:g:3:0')")
    pruefe(await pultBis(2, v, "satz().indexOf('iPad meldet 10 · 17')>=0"), "… angetippt nennt es die Zahlen", await pult(v, "satz()"))
    _ = await pult(v, "drueck('w-tippen')")
    await leg(a.s.v, "8-schueler-gesperrt")

    // Am iPad der Lehrkraft reißt das WLAN ab. Die Gruppen geben weiter ab.
    _ = await js(v, "(function(){window.NEU=1;var W=window.W=WebSocket,s=W.prototype.send;W.prototype.send=function(){window.WS=this;return s.apply(this,arguments)};return 1})()")
    pruefe(await bis(12, v, "window.WS ? 1 : 0", "1"), "das Pult funkt, die Leitung ist zu greifen")
    _ = await js(v, "(window.WebSocket=function(){return new W('ws://127.0.0.1:1/')},WS.close(),1)")
    pruefe(await bis(4) { delegate.remote.connectedCount == 0 }, "… und ist getrennt", "\(delegate.remote.connectedCount)")
    await c.gib(mit(13))
    pruefe(await c.liest("Angekommen (Gruppe 6)"), "Pult ohne WLAN: die Abgabe kommt trotzdem an", await c.lage())
    // Sofort gedrückt, bevor das Pult den Abriss bemerkt: Es nimmt das wieder zurück.
    _ = await pult(v, "drueck('w-qr')")
    pruefe(await pultBis(9, v, "fuss()==='blass blass'&&/^gesperrt/.test(drueck('w-qr'))&&!document.getElementById('ts-einladung')"), "… am Pult ist „QR-Code“ gesperrt, und dort steht auch keine Karte", await pult(v, "fuss()"))
    await leg(v, "9-pult-ohne-wlan")
    _ = await js(v, "(window.WebSocket=W,1)")
    pruefe(await pultBis(15, v, "satz().indexOf('Es fehlen die Gruppen 2, 4, 5, 7.')>=0"), "… wieder da: Das Pult weiß, was inzwischen ankam", await pult(v, "satz()"))
    let danach = await ort(p).code
    pruefe(await js(v, "window.NEU") == "1" && danach == o.code, "… ohne neu zu laden, dieselbe Sammlung")
    pruefe(await js(p.stageView, "document.getElementById('ts-einladung') ? 1 : 0") == "0", "… und kein QR-Code springt verspätet auf den Beamer")
    pruefe(await pultBis(5, v, "fuss()==='an aus'&&drueck('w-qr')==='ja'"), "… und der Knopf geht wieder")
    pruefe(await bis(3, p.stageView, "document.getElementById('ts-einladung') ? 1 : 0", "1"), "… jetzt steht die Karte wieder da")
    _ = await pult(v, "drueck('w-qr')")

    // Lösen: Die Nummer wird frei, der Wert bleibt, dieses Gerät bekommt sie nicht wieder.
    _ = await js(v, "typstage.sammlung.loese('wurf','6')")
    pruefe(await c.liest("Gruppe 6 geht auf diesem iPad nicht mehr"), "„iPad freigeben“ erreicht das iPad", await c.lage())
    pruefe(await wert(p, "g:6") == mit(13).joined(separator: ","), "… der Wert bleibt", await wert(p, "g:6"))
    let d = Kind(o.port, o.code)
    _ = await d.waehle(6); await d.gib(mit(14))
    pruefe(await d.liest("Angekommen (Gruppe 6)"), "… ein anderes iPad macht mit der Nummer weiter", await d.lage() + " / " + (await d.seite()))
    pruefe(await wert(p, "g:6") == mit(14).joined(separator: ","), "… und ersetzt den Wert", await wert(p, "g:6"))
    // Von Hand daneben, die Gruppe ohne iPad.
    _ = await js(v, "typstage.sammlung.setze('wurf',{g:'2',roh:{'1':'20','2':'20','3':'10','4':'10','5':'10','6':'10'}})")
    pruefe(await pultBis(4, v, "satz().indexOf('Es fehlen die Gruppen 4, 5, 7.')>=0"), "eine Gruppe auf Zuruf, in derselben Sammlung", await pult(v, "satz()"))
    await leg(v, "9-pult-quer-laeuft")
    w.setContentSize(NSSize(width: 820, height: 1180)); await warte(0.6)
    await leg(v, "9-pult-hoch-laeuft")
    if umgebung["PRUEF_BILDER"]?.isEmpty == false {   // hell, mit der Leiste der iPad-App; und das Pult am Mac
        let hell = "document.dispatchEvent(new KeyboardEvent('keydown',{key:'L',shiftKey:true,bubbles:true,cancelable:true}))"
        w.setContentSize(NSSize(width: 1180, height: 728)); _ = await js(v, hell)
        await leg(v, "9-pult-app-hell")
        await zurTabelle(p, p.speakerView!); _ = await pult(p.speakerView!, "auf()")
        p.speakerView!.window?.setContentSize(NSSize(width: 1440, height: 900))
        await leg(p.speakerView, "9-pult-mac-dunkel"); _ = await js(p.speakerView, hell); await leg(p.speakerView, "9-pult-mac-hell")
        _ = await js(v, hell); _ = await js(p.speakerView, hell)
    }
    w.setContentSize(NSSize(width: 1180, height: 820)); await warte(0.4)

    // A12: Prüfwörter und Pultschlüssel, überall, wo die Klasse etwas sieht oder holt.
    let geheim = ["NOTIZWORT", "LOESUNGSWORT", "TABELLENWORT", "Geheim9", klassen, delegate.remote.token, String(delegate.remote.httpPort), String(delegate.remote.wsPort)]
    pruefe(klassen.count > 3 && delegate.remote.token.count > 8 && delegate.remote.httpPort != 0, "A12 die Prüfwörter stehen", klassen)
    func leck(_ t: String) -> String { geheim.filter { t.range(of: $0, options: .caseInsensitive) != nil }.joined(separator: " ") }
    let g = Ger(Ger.kennung(), o.port, o.code)
    var quellen: [(String, String)] = [("Seite im iPad", await a.s.js("document.documentElement.outerHTML+JSON.stringify(localStorage)")),
                                       ("Karte im Saal", await js(p.stageView, "(typstage.sammlung.karte(true),(document.getElementById('ts-einladung')||{}).outerHTML)"))]
    for x in ["/", "/\(o.code)", "/\(o.code)/stand", "/hub.json", "/abgabe.html", "/\(delegate.remote.token)/", "/XXXXXX/stand"] {
        let r = await roh(o.port, "GET \(x) HTTP/1.1\r\nHost: x\r\nX-Geraet: \(g.ger)\r\n\r\n")
        quellen.append(("GET " + x.replacingOccurrences(of: delegate.remote.token, with: "<Pultschlüssel>"), r.kopf + r.text))
    }
    quellen.append(("Abgabe", (await g.waehle(4)).text + (await g.gib(1, 1, 4, "9")).text))
    for (was, t) in quellen { let l = leck(t); pruefe(l.isEmpty && !t.isEmpty && t != "undefined", "A12 \(was): nichts Vertrauliches", l) }
    // Notiz und Lösung reisen im Deck mit; zu sehen sein dürfen sie im Saal nicht. Der Pultschlüssel steht dort nirgends.
    let sicht = await js(p.stageView, "document.body.innerText")
    pruefe(leck(sicht).isEmpty && sicht.contains("von 7"), "A12 im Saal ist nichts davon zu lesen", leck(sicht))
    let ganz = await js(p.stageView, "document.documentElement.outerHTML+JSON.stringify(localStorage)+JSON.stringify(sessionStorage)")
    pruefe(ganz.count > 1000 && !ganz.contains(delegate.remote.token), "A12 der Pultschlüssel steht auch im Quelltext der Bühne nicht")
    _ = await js(p.stageView, "typstage.sammlung.karte(false)")

    // „Ergebnis zeigen“: beendet und deckt auf.
    _ = await pult(v, "auf()")
    let gedrueckt = await pult(v, "drueck('Ergebnis zeigen')")
    pruefe(gedrueckt == "ja", "„Ergebnis zeigen“ am iPad", gedrueckt)
    // Es fehlen noch Gruppen: Erst fragt das Pult, und solange bleibt alles.
    let gefragt = await pult(v, "document.querySelector('.ts-sp-nachfrage p').textContent")
    pruefe(gefragt.contains("fehlen noch"), "… fragt, solange Gruppen fehlen", gefragt)
    _ = await pult(v, "document.querySelector('.ts-sp-nachfrage [data-t=ja]').click()")
    pruefe(await a.liest("Geschlossen", 8), "… das Schüler-iPad liest „Geschlossen“", await a.lage())
    pruefe(await a.s.js("localStorage.length") == "0", "… und hat nichts behalten")
    pruefe(await js(p.stageView, "typstage.sammlung.stand('wurf').gezeigt") == "true", "… der Saal zeigt das Ergebnis")
    await warte(1); await leg(p.stageView, "10-buehne-ergebnis"); await leg(v, "10-pult-quer-ergebnis"); await leg(a.s.v, "10-schueler-geschlossen")
    _ = await bis(8) { sammlung("abgabe", klassen)["phase"] as? String == "fertig" }
    pruefe(sammlung("abgabe", klassen)["phase"] as? String == "fertig" && !kennungen(datei("abgabe", klassen)), "… in der Datei steht keine Gerätekennung mehr")
    for x in [a, b, c, d] { x.zu() }
    weg(w); await zu(p)
}

// MARK: Dreißig, und Zeigen im selben Augenblick

@MainActor private func dreissig() async {
    let s = delegate.schueler, vorher = s.grenzen
    s.grenzen.neueGeraete = 100; s.grenzen.jeAdresse = 60   // alle kommen hier von 127.0.0.1
    let p = await oeffne("abgabe.html")
    _ = await rufe(p.stageView, "typstage.klasse.neu('8C')")
    let (v, w) = await lehreripad()
    _ = await js(v, "typstage.sammlung.oeffne('alle')")
    _ = await bis(6, p.stageView, "!!(typstage.sammlung.lage()||{}).code", "true")
    let o = await ort(p)
    pruefe(o.id == "alle" && o.port != 0, "30 Gruppen: geöffnet vom iPad der Lehrkraft", o.id)

    /// Gibt ab, bis „angekommen“ da ist, wie die Seite. Zurück: Millisekunden und Anläufe.
    @Sendable func bisDa(_ g: Ger, _ n: Int, _ gr: Int, _ w: String) async -> (Double, Int, Bool) {
        let ab = Date()
        for i in 1...60 {
            let r = await g.gib(1, n, gr, w)
            if r.st == 200 { return (Date().timeIntervalSince(ab) * 1000, i, true) }
            if r.st == 410 { return (0, i, false) }
            await warte(0.3)
        }
        return (0, 60, false)
    }
    let geraete = (1...30).map { _ in Ger(Ger.kennung(), o.port, o.code) }
    var zeiten: [Double] = [], versuche = 0, fehlt = 0
    // Drei Fassungen; mitten in der zweiten lädt die Bühne neu.
    for n in 1...3 {
        if n == 2 { _ = await js(p.stageView, "(window.ALT=1)"); Task { @MainActor in await warte(0.15); delegate.menuReload(nil) } }
        await withTaskGroup(of: (Double, Int, Bool).self) { t in
            for (i, g) in geraete.enumerated() {
                t.addTask { await warte(Double.random(in: 0...0.8)); return await bisDa(g, n, i + 1, "\(n * 10 + (i + 1) % 10)") }
            }
            for await (ms, i, da) in t { if da, n != 2 { zeiten.append(ms) }; if !da { fehlt += 1 }; versuche += i }
        }
        if n == 2 { pruefe(await js(p.stageView, "window.ALT") == "undefined", "die Bühne hat mittendrin neu geladen") }
    }
    zeiten.sort()
    let p95 = zeiten.isEmpty ? 9999 : zeiten[Int(Double(zeiten.count) * 0.95)]
    pruefe(fehlt == 0, "30 Geräte, je drei Fassungen: alle angekommen", "\(fehlt) nicht, \(versuche) Anfragen")
    pruefe(p95 < 1000, "… 95 von 100 unter einer Sekunde", String(format: "Median %.0f ms, p95 %.0f ms, längste %.0f ms", zeiten[zeiten.count / 2], p95, zeiten.last ?? 0))
    let l = await js(p.stageView, "(function(){var e=typstage.pruef.klasse().dok.sammlungen.alle.eintraege;return Object.keys(e).length+' '+Object.keys(e).filter(function(k){return e[k].roh['1']!==String(30+(+k.slice(2))%10)||!e[k].ab||e[k].ab[1]!==3||e[k].r>5}).join()})()")
    pruefe(l == "30 ", "… genau 30 Einträge, jeder mit der letzten Fassung, keiner doppelt geschrieben", l)
    pruefe(await ort(p).code == o.code, "… mit demselben Code")
    pruefe(await bis(4, v, "typstage.sammlung.lage().da+' '+typstage.sammlung.lage().belegt.length", "30 30"), "das Pult zählt 30 iPads", await js(v, "JSON.stringify(typstage.sammlung.lage().belegt)"))

    // „Ergebnis zeigen“, während alle abgeben. „Angekommen“ heißt: Es zählt. Sonst „zu“, und nie etwas danach.
    for runde in 1...3 {
        _ = await js(v, "typstage.sammlung.oeffne('alle')")
        _ = await bis(6, p.stageView, "!!(typstage.sammlung.lage()||{}).code", "true")
        let o = await ort(p), l = (1...30).map { _ in Ger(Ger.kennung(), o.port, o.code) }
        // Zeigen hat verdeckt beendet: neu beginnen, damit alle dürfen.
        if runde > 1 { _ = await js(v, "typstage.sammlung.oeffne('alle',true)"); await warte(0.5) }
        let q = await ort(p), alle = runde > 1 ? l.map { Ger($0.ger, q.port, q.code) } : geraete
        let grund = runde > 1 ? 0 : 3
        Task { @MainActor in await warte(0.12 * Double(runde)); _ = await js(v, "typstage.sammlung.zeige('alle')") }
        var da: [Int: String] = [:], zuGemeldet = 0, sonst: [String] = []
        await withTaskGroup(of: (Int, String, String).self) { t in
            for (i, g) in alle.enumerated() {
                t.addTask {
                    var letzter = "", ende = ""
                    for n in 1...40 {
                        let w = "\((i + n) % 80)", r = await g.gib(1, grund + n, i + 1, w)
                        if r.st == 200 { letzter = w } else if r.st == 410 { ende = "zu"; break } else if r.st != 429 && r.st != 202 { ende = r.kurz; break }
                        await warte(0.03)
                    }
                    return (i + 1, letzter, ende)
                }
            }
            for await (g, w, e) in t { if !w.isEmpty { da[g] = w }; if e == "zu" { zuGemeldet += 1 } else { sonst.append("\(g): \(e)") } }
        }
        let gezeigt = await js(p.stageView, "(function(){var s=typstage.pruef.klasse().dok.sammlungen.alle,e=s.eintraege;return [s.gezeigt,s.phase].concat(Object.keys(e).filter(function(k){return !e[k].weg}).map(function(k){return k.slice(2)+'='+e[k].roh['1']})).join()})()")
        let steht = Dictionary(uniqueKeysWithValues: gezeigt.split(separator: ",").filter { $0.contains("=") }.map { x -> (Int, String) in let t = x.split(separator: "="); return (Int(t[0])!, String(t[1])) })
        let falsch = da.filter { steht[$0.key] != $0.value }.map { "\($0.key): gesagt \($0.value), da \(steht[$0.key] ?? "-")" }
        pruefe(zuGemeldet == 30 && gezeigt.hasPrefix("true,fertig"), "Zeigen gegen Abgaben unterwegs, Runde \(runde): Danach ist für alle zu", "\(da.count) kamen noch an; sonst: \(sonst.joined(separator: " "))")
        pruefe(falsch.isEmpty && !steht.isEmpty, "… was „angekommen“ hieß, steht im Ergebnis", falsch.joined(separator: " · "))
        await warte(0.4)
        pruefe(await js(p.stageView, "(function(){var s=typstage.pruef.klasse().dok.sammlungen.alle,e=s.eintraege;return [s.gezeigt,s.phase].concat(Object.keys(e).filter(function(k){return !e[k].weg}).map(function(k){return k.slice(2)+'='+e[k].roh['1']})).join()})()") == gezeigt, "… und danach ändert sich nichts mehr")
    }
    weg(w); await zu(p)
    s.grenzen = vorher
}

// MARK: Schluss

@MainActor private func schluss() async {
    let s = delegate.schueler, vorher = s.grenzen
    s.grenzen.nachlauf = 6   // wie oben
    // A8 Klassenwechsel, während ein iPad abgibt.
    let p = await oeffne("abgabe.html")
    _ = await rufe(p.stageView, "typstage.klasse.neu('9A')")
    let (v, w) = await lehreripad()
    _ = await js(v, "typstage.sammlung.oeffne('wurf')")
    _ = await bis(6, p.stageView, "!!(typstage.sammlung.lage()||{}).code", "true")
    let o = await ort(p), a = Kind(o.port, o.code), b = Kind(o.port, o.code), g = Ger(Ger.kennung(), o.port, o.code)
    _ = await a.waehle(1); await a.gib(mit(10)); _ = await a.liest("Angekommen")
    _ = await b.waehle(2); await b.tippe(mit(12))
    let sechs: @Sendable (Int, String) -> [String: Any] = { n, x in ["id": g.ger + "-1", "n": n, "g": 5, "roh": Dictionary(uniqueKeysWithValues: (1...6).map { ("\($0)", x) })] }
    let salve = Task { () -> [String] in
        var l: [String] = []
        for n in 1...200 { let r = await g.post(sechs(n, "\(n % 60)")); l.append(r.kurz); if r.st == 410 || r.st <= 0 { break }; await warte(0.01) }
        return l
    }
    await warte(0.3)
    async let gewechselt = rufe(v, "typstage.klasse.neu('9B')")
    await b.abgeben()
    _ = await gewechselt
    pruefe(await bis(6, p.stageView, "typstage.klasse.stand().z+typstage.klasse.stand().k", "fest9b"), "A8 Klassenwechsel am iPad, während abgegeben wird", await js(p.stageView, "typstage.klasse.stand().k"))
    let r = await salve.value
    pruefe(r.contains("200") && r.last == "410 zu", "A8 … die Abgabe endet mit „zu“", "\(r.filter { $0 == "200" }.count) angekommen, dann \(r.last ?? "-")")
    for (n, k) in [("1", a), ("2", b)] { pruefe(await k.liest("Geschlossen", 9), "A8 … das iPad der Gruppe \(n) liest „Geschlossen“", await k.lage()) }
    let neunB = await js(p.stageView, "Object.keys((typstage.pruef.klasse().dok.sammlungen.wurf||{}).eintraege||{}).length")
    pruefe(neunB == "0" && !inhalt(datei("abgabe", "9b")).contains("\"roh\""), "A8 … in 9b steht nichts", neunB)
    let letzter = r.filter { $0 == "200" }.count % 60
    pruefe(sammlung("abgabe", "9a")["phase"] as? String == "fertig" && !kennungen(datei("abgabe", "9a")) && inDatei("abgabe", "9a", "g:1") == mit(10).joined(separator: ","), "A8 … 9a ist beendet, ohne Gerätekennung, mit ihrem Wert")
    pruefe(inDatei("abgabe", "9a", "g:5").hasPrefix("\(letzter),"), "A8 … auch der letzte „angekommen“ kurz vor dem Wechsel", inDatei("abgabe", "9a", "g:5"))
    pruefe(sammelmerker() == "-", "A8 … kein Merker")
    // 9b sammelt selbst; das liegen gebliebene iPad von 9a kommt nicht hinein.
    _ = await js(v, "typstage.sammlung.oeffne('wurf')")
    _ = await bis(6, p.stageView, "!!(typstage.sammlung.lage()||{}).code", "true")
    let o2 = await ort(p)
    pruefe(o2.code != o.code && o2.port != 0, "A8 9b bekommt einen eigenen Code")
    pruefe(await g.post(sechs(500, "7")).kurz == "410 zu", "A8 … der alte gilt nicht mehr")

    // Zweite Präsentation: löst ab, und das Pult der ersten sagt es.
    let h = Kind(o2.port, o2.code)
    _ = await h.waehle(4); await h.gib(mit(11)); _ = await h.liest("Angekommen")
    let mac = p.speakerView!
    await zurTabelle(p, mac)
    _ = await pult(mac, "auf()")
    let q = await oeffne("abgabe-dunkel.html")
    _ = await rufe(q.stageView, "typstage.klasse.neu('9B')")
    _ = await js(q.speakerView, "typstage.sammlung.oeffne('wurf')")
    _ = await bis(6, q.stageView, "!!(typstage.sammlung.lage()||{}).code", "true")
    let o3 = await ort(q)
    pruefe(o3.port != 0 && o3.code != o2.code, "zweite Präsentation: sammelt mit eigenem Code")
    pruefe(await pultBis(5, mac, "satz().indexOf('Sammeln ist beendet.')===0 && fuss()==='aus blass'"), "… am Pult der ersten: „Sammeln ist beendet“, und „iPads sammeln“ geht wieder", await pult(mac, "fuss()+' | '+satz()"))
    pruefe(await h.liest("Geschlossen", 9), "… ihr iPad liest „Geschlossen“", await h.lage())
    pruefe(await wert(p, "g:4") == mit(11).joined(separator: ","), "… ihr Wert bleibt", await wert(p, "g:4"))
    let i = Kind(o3.port, o3.code)
    _ = await i.waehle(7); await i.gib(mit(8))
    pruefe(await i.liest("Angekommen (Gruppe 7)"), "… die zweite nimmt an", await i.lage() + " / " + (await i.seite()))
    let fremd = await wert(p, "g:7"), eigen = await wert(q, "g:7")
    pruefe(fremd == "-" && eigen == mit(8).joined(separator: ","), "… und nur sie bekommt den Wert", "\(fremd) / \(eigen)")
    await zu(p)

    // A8 Nur das Fenster der Klasse zu: Schluss mit den iPads, das Pult geht von Hand weiter.
    let vq = q.speakerView!
    await zurTabelle(q, vq)
    _ = await pult(vq, "auf()")
    q.webViewDidClose(q.stageView)
    pruefe(await i.liest("Geschlossen", 9), "A8 Bühne zu: das iPad liest „Geschlossen“", await i.lage())
    pruefe(await pultBis(4, vq, "satz().indexOf('Sammeln ist beendet.')===0"), "A8 … das Pult sagt „Sammeln ist beendet“", await pult(vq, "satz()"))
    _ = await js(vq, "typstage.sammlung.setze('wurf',{g:'1',roh:{'1':'80'}})")
    pruefe(await bis(4, q.stageView, "((typstage.pruef.klasse().dok.sammlungen.wurf.eintraege['g:1']||{}).roh||{})['1']", "80"), "A8 … und Eintippen geht weiter")
    _ = await pult(vq, "drueck('w-ipads')"); await warte(0.8)
    let ohne = await pult(vq, "fuss()+' | '+satz()")
    pruefe(ohne.hasPrefix("aus blass") && ohne.contains("Sammeln ist beendet") && !ohne.contains("Netz"), "A8 … ohne Bühne geht keine auf, und das Pult schiebt es nicht aufs Netz", ohne)
    await zu(q)
    // A8 Fenster zu, mitten im Sammeln.
    let q2 = await oeffne("abgabe-dunkel.html")
    _ = await rufe(q2.stageView, "typstage.klasse.waehle('9b')")
    pruefe(await ort(q2).id == "-", "A8 wieder geöffnet: Es sammelt nicht von selbst weiter")
    _ = await js(q2.speakerView, "typstage.sammlung.oeffne('wurf')")
    _ = await bis(6, q2.stageView, "!!(typstage.sammlung.lage()||{}).code", "true")
    let o4 = await ort(q2), j = Kind(o4.port, o4.code)
    _ = await j.waehle(3); await j.gib(mit(9))
    pruefe(await j.liest("Angekommen (Gruppe 3)"), "A8 … auf Knopfdruck schon", await j.lage())
    q2.close()
    pruefe(await Ger(Ger.kennung(), o4.port, o4.code).gib(1, 1, 5).kurz == "410 zu", "A8 Vortrag zu: keine Abgabe mehr")
    pruefe(await j.liest("Geschlossen", 9), "A8 … das iPad liest „Geschlossen“", await j.lage())
    _ = await bis(6) { delegate.presentations.isEmpty }
    let zuletzt = sammlung("abgabe-dunkel", "9b")
    pruefe(zuletzt["phase"] as? String == "fertig" && inDatei("abgabe-dunkel", "9b", "g:3") == mit(9).joined(separator: ",") && !kennungen(datei("abgabe-dunkel", "9b")), "A8 … gesichert als beendet, mit dem letzten Wert")
    pruefe(await bis(8) { verbinde(o4.port) == -1 }, "A8 … und der Port ist zu")
    for x in [a, b, h, i, j] { x.zu() }
    weg(w)
    s.grenzen = vorher
}

/// Für `beendenEcht`: Die App endet mitten im Sammeln; was dann in der Datei steht, sieht pruefe.sh.
@MainActor func beendenEcht() async {
    let p = await oeffne("abgabe-43.html")
    _ = await rufe(p.stageView, "typstage.klasse.neu('8b')")
    _ = await js(p.stageView, "typstage.sammlung.oeffne('wurf')")
    _ = await bis(6, p.stageView, "!!(typstage.sammlung.lage()||{}).code", "true")
    let o = await ort(p), g = Ger(Ger.kennung(), o.port, o.code)
    let r = await g.post(["id": g.ger + "-1", "n": 1, "g": 5, "roh": Dictionary(uniqueKeysWithValues: (1...6).map { ("\($0)", "7") })])
    try? "\(sammelmerker() == o.code) \(r.st)".write(to: tmp.appendingPathComponent("echt-vorher"), atomically: true, encoding: .utf8)
    DispatchQueue.global().asyncAfter(deadline: .now() + 6) { print("  ROT  das Beenden hängt"); exit(1) }
    RunLoop.main.perform { NSApp.terminate(nil) }
}

// MARK: Absturz (A7)

/// Die ganze App in einem eigenen Prozess, den `absturz7` hart beendet. Schreibt mit, was sie hat.
@MainActor func abgabeOpfer() async {
    delegate.schueler.ports = umgebung["PRUEF_PORTS"]!.split(separator: ",").map { UInt16($0)! }
    let p = await oeffne("abgabe-absturz.html"), wieder = umgebung["PRUEF_WIEDER"] == "1"
    if wieder { print("STAND " + (await js(p.stageView, "typstage.klasse.stand().z"))) }
    _ = await rufe(p.stageView, wieder ? "typstage.klasse.waehle('10c')" : "typstage.klasse.neu('10C')")
    if !wieder { _ = await js(p.stageView, "typstage.sammlung.oeffne('wurf')") }
    _ = await bis(8, p.stageView, "!!(typstage.sammlung.lage()||{}).code", "true")
    let o = await ort(p)
    print("OPFER \(o.port) \(o.code)")
    var war = ""
    for _ in 0..<1200 {
        var l: [String] = []
        for g in [3, 5, 6] { l.append(await wert(p, "g:\(g)")) }
        let t = l.joined(separator: " ") + " | " + inDatei("abgabe-absturz", "10c", "g:3")
        if t != war { print("WERTE " + t); war = t }
        if FileManager.default.fileExists(atPath: tmp.appendingPathComponent("opfer-ende").path) { p.close(); _ = await bis(4) { delegate.presentations.isEmpty }; exit(0) }
        await warte(0.05)
    }
    exit(3)
}
@MainActor private final class Opfer {
    let p = Process(); private(set) var zeilen: [String] = []; private var rest = ""
    init(_ ports: [UInt16], wieder: Bool) {
        let rohr = Pipe()
        p.executableURL = Bundle.main.executableURL
        p.environment = umgebung.merging(["PRUEF_NUR": "abgabeOpfer", "PRUEF_WIEDER": wieder ? "1" : "0", "PRUEF_PORTS": ports.map(String.init).joined(separator: ",")]) { $1 }
        p.standardOutput = rohr
        rohr.fileHandleForReading.readabilityHandler = { h in
            let t = String(decoding: h.availableData, as: UTF8.self)
            if t.isEmpty { h.readabilityHandler = nil; return }
            DispatchQueue.main.async { MainActor.assumeIsolated {
                self.rest += t; var x = self.rest.components(separatedBy: "\n"); self.rest = x.removeLast(); self.zeilen += x } }
        }
        try! p.run()
    }
    func letzte(_ w: String) -> String { zeilen.last { $0.hasPrefix(w) }.map { String($0.dropFirst(w.count + 1)) } ?? "" }
}

@MainActor private func absturz7() async {
    let ports = freierBlock()
    UserDefaults.standard.removeObject(forKey: Schuelerserver.merker)
    let eins = Opfer(ports, wieder: false)
    defer { if eins.p.isRunning { kill(eins.p.processIdentifier, SIGKILL) } }
    guard await bis(25, { !eins.letzte("OPFER").isEmpty }) else { return pruefe(false, "A7 die zweite App öffnet", eins.zeilen.joined(separator: " / ")) }
    let o = eins.letzte("OPFER").split(separator: " ").map(String.init)
    guard let port = UInt16(o[0]), port != 0 else { return pruefe(false, "A7 sie sammelt", o.joined()) }
    let a = Kind(port, o[1]), b = Kind(port, o[1]), c = Kind(port, o[1])
    _ = await c.waehle(6); await c.tippe(mit(5))
    _ = await a.waehle(3); await a.gib(mit(10))
    pruefe(await a.liest("Angekommen (Gruppe 3)"), "A7 eine Abgabe an die ganze App", await a.lage())
    pruefe(await bis(8) { eins.letzte("WERTE").hasSuffix("| " + mit(10).joined(separator: ",")) }, "A7 … sie steht in der Datei", eins.letzte("WERTE"))
    _ = await b.waehle(5); await b.tippe(mit(12))
    // Eine Änderung ist bestätigt, aber noch nicht in der Datei: genau dann stürzt die App ab.
    await a.gib(mit(7))
    _ = await a.s.bis(5, "/Angekommen/.test(document.getElementById('lage').textContent)&&document.querySelector('.feld input').value==='7'")
    pruefe(await bis(3) { eins.letzte("WERTE").hasPrefix(mit(7).joined(separator: ",")) }, "A7 die Änderung ist angekommen", eins.letzte("WERTE"))
    // Ebenso eine allererste Abgabe: Von ihr weiß die Datei gar nichts.
    await c.abgeben()
    pruefe(await c.s.bis(5, "/Angekommen/.test(document.getElementById('lage').textContent)"), "A7 die erste Abgabe der Gruppe 6 ist angekommen", await c.lage())
    kill(eins.p.processIdentifier, SIGKILL); eins.p.waitUntilExit()
    print("  --   auf der Platte beim Absturz: " + inDatei("abgabe-absturz", "10c", "g:3") + " und " + inDatei("abgabe-absturz", "10c", "g:6"))
    await b.abgeben()
    pruefe(await b.liest("gemerkt", 9), "A7 App weg: Das iPad merkt sich die Werte und sagt es", await b.lage())
    let zwei = Opfer(ports, wieder: true)
    defer { if zwei.p.isRunning { kill(zwei.p.processIdentifier, SIGKILL) } }
    pruefe(await bis(25) { !zwei.letzte("OPFER").isEmpty } && zwei.letzte("OPFER") == eins.letzte("OPFER"), "A7 wieder da, Klasse gewählt: derselbe Code am selben Port", zwei.letzte("OPFER"))
    pruefe(await b.liest("Angekommen (Gruppe 5)", 20), "A7 das wartende iPad kommt von selbst an", await b.lage())
    pruefe(await bis(12) { zwei.letzte("WERTE").hasPrefix(mit(7).joined(separator: ",") + " " + mit(12).joined(separator: ",")) }, "A7 beide Werte stehen da, auch die Änderung kurz vor dem Absturz", zwei.letzte("WERTE"))
    pruefe(await bis(12) { zwei.letzte("WERTE").contains(mit(12).joined(separator: ",") + " " + mit(5).joined(separator: ",")) }, "A7 … und die erste Abgabe, die nie in der Datei stand", zwei.letzte("WERTE") + " / " + (await c.lage()))
    await a.gib(mit(6))
    pruefe(await bis(8) { zwei.letzte("WERTE").hasPrefix(mit(6).joined(separator: ",")) }, "A7 … und die Gruppe ändert weiter", zwei.letzte("WERTE"))
    try? Data().write(to: tmp.appendingPathComponent("opfer-ende"))
    _ = await bis(8) { !zwei.p.isRunning }
    pruefe(await bis(3) { UserDefaults.standard.object(forKey: Schuelerserver.merker) == nil && sammlung("abgabe-absturz", "10c")["phase"] as? String == "fertig" }, "A7 richtig geschlossen: beendet, der Merker ist weg")
    a.zu(); b.zu(); c.zu()
}

// MARK: Nur die Bühne stürzt ab

@MainActor private func webprozess(_ v: WKWebView?) -> Int32 { (v?.value(forKey: "_webProcessIdentifier") as? NSNumber)?.int32Value ?? 0 }
@MainActor private func toete(_ p: Presentation) async {
    let alt = webprozess(p.stageView)
    if alt > 1 { kill(alt, SIGKILL) }
    _ = await bis(8) { webprozess(p.stageView) > 1 && webprozess(p.stageView) != alt }
}
@MainActor private func gesammelt(_ deck: String, _ k: String?) async -> (Presentation, UInt16, String) {
    let p = await oeffne(deck)
    _ = await rufe(p.stageView, k.map { "typstage.klasse.neu('\($0)')" } ?? "typstage.klasse.waehle('')")
    _ = await js(p.stageView, "typstage.sammlung.oeffne('wurf')")
    _ = await bis(8, p.stageView, "!!(typstage.sammlung.lage()||{}).code", "true")
    let o = await ort(p)
    return (p, o.port, o.code)
}
@MainActor private func absturzbuehne() async {
    for (k, deck) in [("11a" as String?, "abgabe.html"), (nil, "abgabe-dunkel.html")] {
        let was = k == nil ? "ohne Klasse" : "mit Klasse", (p, port, code) = await gesammelt(deck, k)
        guard port != 0 else { pruefe(false, "Bühne tot, \(was): sie sammelt"); return }
        let a = Kind(port, code), b = Kind(port, code)
        _ = await a.waehle(1); await a.gib(mit(10)); _ = await a.liest("Angekommen")
        _ = await b.waehle(2); await b.tippe(mit(12))
        await warte(1.6)
        await a.gib(mit(8)); _ = await a.s.bis(5, "/Angekommen/.test(document.getElementById('lage').textContent)&&document.querySelector('.feld input').value==='8'")
        await b.abgeben(); _ = await b.liest("Angekommen")
        await toete(p)
        let soll = mit(8).joined(separator: ",") + " / " + mit(12).joined(separator: ",")
        var ist = ""
        for _ in 0..<150 { ist = await wert(p, "g:1") + " / " + (await wert(p, "g:2")); if ist == soll { break }; await warte(0.1) }
        pruefe(ist == soll, "Bühne tot, \(was): beide bestätigten Werte stehen wieder da", ist)
        pruefe(await ort(p).code == code, "Bühne tot, \(was): derselbe Code")
        let ga = await a.liest("Angekommen", 8), gb = await b.liest("Angekommen", 8)
        pruefe(ga && gb, "Bühne tot, \(was): die iPads sagen „Angekommen“", await a.lage() + " / " + (await b.lage()))
        let g = Ger(Ger.kennung(), port, code), n2 = await g.waehle(2, ja: true), n1 = await g.waehle(1, ja: true)
        pruefe(n1.kurz == "409 vergeben" && n2.kurz == "409 vergeben", "Bühne tot, \(was): niemand übernimmt eine Gruppe mit Wert", n1.kurz + ", " + n2.kurz)
        // Gleich nach „Ergebnis zeigen“ noch einmal: Bühne und Server dürfen nicht auseinanderlaufen.
        await warte(1.2)
        _ = await js(p.stageView, "typstage.sammlung.zeige('wurf')")
        await toete(p); await warte(5)
        let lage = await js(p.stageView, "(function(){var s=typstage.pruef.klasse().dok.sammlungen.wurf||{};return (s.phase||'-')+' '+!!(typstage.sammlung.lage()||{}).code})()")
        let st = await g.stand().st
        pruefe(lage == "fertig false" && st != 200 || lage == "offen true" && st == 200, "Bühne tot nach „zeigen“, \(was): Bühne und Server sagen dasselbe", lage + ", stand \(st)")
        a.zu(); b.zu(); await zu(p)
    }
    // Der Vortrag wird geschlossen, während die Bühne lädt: Das Ende kann sie nicht mehr sichern.
    let (p, port, code) = await gesammelt("abgabe.html", "11b"), a = Kind(port, code)
    _ = await a.waehle(1); await a.gib(mit(10)); _ = await a.liest("Angekommen"); await warte(1.3)
    p.stageView.reload(); await warte(0.02); p.close()
    _ = await bis(8) { delegate.presentations.isEmpty }
    let q = await oeffne("abgabe.html")
    _ = await rufe(q.stageView, "typstage.klasse.waehle('11b')"); await warte(2)
    let o = await ort(q), st = await Ger(Ger.kennung(), port, code).stand().st
    pruefe(o.id == "-" && st != 200, "Vortrag zu, während die Bühne lädt: Das Sammeln geht nicht von selbst wieder auf", o.id)
    pruefe(await wert(q, "g:1") == mit(10).joined(separator: ","), "… und der Wert ist da", await wert(q, "g:1"))
    a.zu(); await zu(q)
}
