// Fortsetzung von klasse.swift: der ganze Weg mit dem echten Deck und ohne Attrappe. Eine
// Klasse über `typstage.klasse` anlegen, zeichnen, neu laden, schließen, wieder öffnen, das
// PDF setzen und drucken.

import AppKit
import PDFKit
import WebKit

/// Führt `was` im Deck aus und wartet, auch auf Zusagen; heraus kommt der Text dazu.
@MainActor func rufe(_ v: WKWebView?, _ was: String) async -> String {
    guard let v else { return "nil" }
    return await withCheckedContinuation { k in
        v.callAsyncJavaScript("const r = await (\(was)); return typeof r === 'string' ? r : JSON.stringify(r) || 'nichts'",
                              arguments: [:], in: nil, in: .page) { r in
            switch r {
            case .success(let x): k.resume(returning: x as? String ?? "nichts")
            case .failure(let e): k.resume(returning: "FEHLER " + (((e as NSError).userInfo["WKJavaScriptExceptionMessage"] as? String) ?? "\(e)"))
            }
        }
    }
}

/// Ein Zug mit dem Zeiger über die Folie, wie ihn die Hand macht.
func zug(_ y: Double, _ n: Int = 9) -> String {
    """
    (function(){var b=document.getElementById('ts-stage'),r=b.getBoundingClientRect();
    function z(art,j){b.dispatchEvent(new PointerEvent('pointer'+art,{pointerId:1,pointerType:'mouse',button:art==='move'?-1:0,
      buttons:art==='up'?0:1,bubbles:true,cancelable:true,clientX:r.left+(.1+.8*j/\(n))*r.width,clientY:r.top+(\(y)+(j%2?\(y > 0.5 ? -0.35 : 0.35):0))*r.height}))}
    z('down',0);for(var j=1;j<\(n);j++)z('move',j);z('up',\(n)-1);return 1})()
    """
}
let schreibe = { (t: String) in
    "(function(){var e=document.querySelector('.ts-slide .ts-textbox[data-tb-name=ideen]');e.click();var f=e.querySelector('textarea');" +
    "f.value='\(t)';f.dispatchEvent(new Event('input',{bubbles:true}));" +
    "f.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape',bubbles:true,cancelable:true}));return 1})()"
}
/// Punkte je Strich, der Reihe nach.
let punkte = "typstage.pruef.klasse().dok.striche.map(function(s){return s.p.length/2}).join()"
let zustand = "typstage.klasse.stand().z + ':' + typstage.klasse.stand().k"
let da = "!!(window.typstage && typstage.steps && typstage.klasse) && window.ALT === undefined"

@MainActor func weg() async {
    umlenken()
    if PdfBauer.typst() == nil { PdfBauer.suchorte = [umgebung["PRUEF_TYPST"]!] }
    let fm = FileManager.default, o = arbeit.appendingPathComponent("Größen & Maße/echt/stunde")
    let ordner = o.appendingPathComponent("stunde.klassen"), f = ordner.appendingPathComponent("7a.json")
    let deck = "Größen & Maße/echt/stunde/stunde.html"
    func datei(_ k: String = "7a") -> [String: Any] {
        (try? JSONSerialization.jsonObject(with: Data(contentsOf: ordner.appendingPathComponent(k + ".json")))) as? [String: Any] ?? [:]
    }
    func dort(_ k: String = "7a") -> String {
        (datei(k)["striche"] as? [[String: Any]] ?? []).map { "\((($0["p"] as? [Any]) ?? []).count / 2)" }.joined(separator: ",")
    }
    func pdfs() -> [String] { namen(o).filter { $0.hasSuffix(".pdf") } }
    /// Zum Ansehen, wenn jemand PRUEF_BILDER setzt.
    func behalte(_ n: String, _ als: String) {
        guard let z = umgebung["PRUEF_BILDER"], !z.isEmpty else { return }
        let u = URL(fileURLWithPath: z).appendingPathComponent(als); try? fm.removeItem(at: u)
        try? fm.copyItem(at: o.appendingPathComponent(n), to: u)
    }
    func gelesen(_ n: String) -> PDFDocument? { PDFDocument(url: o.appendingPathComponent(n)) }

    var p = await oeffne(deck)
    pruefe(await bis(10, p.stageView, zustand, "ohne:"), "nie eine Klasse: „ohne“, keine Frage", await js(p.stageView, zustand))
    pruefe(await js(p.stageView, "[typstage.app.da, typstage.app.start.ort, typstage.app.start.quelle].join()") == "true,stunde.klassen,true",
           "das Deck kennt die App", await js(p.stageView, "[typstage.app.da, JSON.stringify(typstage.app.start)].join()"))
    let neu = await rufe(p.speakerView, "typstage.klasse.neu('7A')")
    pruefe(neu.contains("\"ok\":true"), "am Pult die 7A angelegt", neu)

    // Strich und sofort ⌘R
    _ = await js(p.speakerView, taste("ArrowRight"))
    _ = await bis(5, p.stageView, schritt, "#slide-2")
    _ = await js(p.speakerView, zug(0.3))
    _ = await bis(5, p.stageView, punkte, "9")
    for v in [p.stageView, p.speakerView] { _ = await js(v, "(window.ALT=1)") }
    // Das Pult schweigt: Sonst brächte es der neuen Bühne den Strich zurück.
    _ = await js(p.speakerView, "(__tsHub.send=function(){},1)")
    delegate.menuReload(nil)
    _ = await bis(20, p.stageView, da, "true")
    pruefe(await bis(10) { dort() == "9" }, "Strich und sofort ⌘R: in der Datei", dort() + " " + namen(ordner).joined(separator: ","))
    pruefe(await bis(10, p.stageView, zustand + " + ' ' + " + punkte, "fest:7a 9"), "… und auf der Bühne, ohne Frage", await js(p.stageView, zustand + " + ' ' + " + punkte))
    _ = await bis(20, p.speakerView, da, "true")
    pruefe(await bis(10, p.speakerView, zustand + " + ' ' + " + punkte, "fest:7a 9"), "… und am Pult", await js(p.speakerView, zustand + " + ' ' + " + punkte))
    pruefe((datei()["klasse"] as? [String: Any])?["name"] as? String == "7A", "der Name bleibt, wie er geschrieben wurde")

    // Text, Strich und sofort zu
    _ = await js(p.speakerView, taste("ArrowRight"))
    _ = await bis(8, p.stageView, schritt, "#slide-3")
    _ = await js(p.speakerView, schreibe("# Größe\\n- **fett** und 2,50"))
    _ = await js(p.speakerView, zug(0.75, 7))
    _ = await bis(5, p.stageView, punkte, "9,7")
    await warte(2)   // so lange muss eine Folie stehen, damit sie als gezeigt gilt
    _ = await js(p.speakerView, zug(0.85, 5))
    _ = await bis(5, p.stageView, punkte, "9,7,5")
    p.close()
    _ = await bis(6) { delegate.presentations.isEmpty }
    pruefe(dort() == "9,7,5", "Strich und sofort geschlossen: gesichert", dort())
    pruefe(datei()["bis"] as? String == "f:Zwei", "… samt der letzten gezeigten Folie", "\(datei()["bis"] ?? "-")")

    // Am nächsten Tag: Die Ansicht ist neu und weiß von nichts.
    p = await oeffne(deck)
    pruefe(await bis(10, p.speakerView, zustand + " + ' ' + " + punkte, "fragt:? "), "wieder geöffnet: gefragt wird, nichts steht da", await js(p.speakerView, zustand + " + ' ' + " + punkte))
    delegate.menuPdf(nil)
    pruefe(await bis(5) { p.statusField.stringValue == "Kein PDF: erst eine Klasse wählen" }, "PDF während der Frage: gesagt, warum nicht", p.statusField.stringValue)
    _ = await rufe(p.speakerView, "typstage.klasse.waehle('7a')")
    pruefe(await bis(10, p.speakerView, punkte, "9,7,5"), "7a gewählt: alles wieder da", await js(p.speakerView, punkte))
    pruefe(await js(p.stageView, "document.querySelector('.ts-textbox .ts-tb-ansicht').textContent").contains("fett und 2,50"), "… auch der Text")

    // Jemand anderes schreibt in die Datei
    var fremd = datei()
    var alle: [[String: Any]] { fremd["striche"] as? [[String: Any]] ?? [] }
    let strich = alle.first ?? [:]
    func lege(_ ep: String, _ i: String, _ n: Int) {
        var s = strich; s["i"] = i; s["p"] = [1000, 3000] + (1..<n).flatMap { _ in [100, 20] }
        fremd["ep"] = ep; fremd["striche"] = alle.filter { ($0["i"] as? String)?.hasPrefix("ffffff") != true } + [s]
        fremd["rev"] = 900; fremd["von"] = "ffffff"
        try! JSONSerialization.data(withJSONObject: fremd).write(to: f)
    }
    let ep = fremd["ep"] as? String ?? ""
    lege(ep, "ffffff-1", 3)
    _ = await js(p.speakerView, zug(0.5, 4))
    pruefe(await bis(12) { Set(dort().split(separator: ",")) == ["9", "7", "5", "3", "4"] }, "fremde Änderung, gleiche Epoche: beides bleibt", dort())
    pruefe(await bis(5, p.speakerView, "typstage.pruef.klasse().dok.striche.length + '' + typstage.klasse.stand().konflikt", "5false"), "… auch am Pult zu sehen", await js(p.speakerView, punkte))
    lege("eeeeee", "ffffff-2", 6)
    _ = await js(p.speakerView, zug(0.55, 8))
    pruefe(await bis(12) { dort().hasSuffix(",8") && namen(ordner).count == 2 }, "fremde Epoche: meins gilt, das andere liegt daneben", dort() + " " + namen(ordner).joined(separator: ", "))
    pruefe(await bis(5, p.speakerView, "typstage.klasse.stand().konflikt", "true"), "… und das Deck sagt es")

    // Beide Orte: Der Ordner war gesperrt und ist es nicht mehr.
    _ = await rufe(p.speakerView, "typstage.klasse.waehle('')")
    _ = p.ablage.lies("?")
    _ = p.ablage.schreib("?", "[]")
    let ausweich = Klassenablage.ausweichBasis.appendingPathComponent(namen(Klassenablage.ausweichBasis).first { $0.hasPrefix("stunde-") } ?? "-")
    fremd = datei(); let vorher = alle.count
    var s2 = strich; s2["i"] = "dddddd-1"; fremd["striche"] = [s2]
    try? JSONSerialization.data(withJSONObject: fremd).write(to: ausweich.appendingPathComponent("7a.json"))
    _ = await rufe(p.speakerView, "typstage.klasse.waehle('7a')")
    pruefe(await bis(8, p.speakerView, "typstage.pruef.klasse().dok.striche.length", "\(vorher + 1)"), "beide Orte: zusammengeführt", await js(p.speakerView, punkte))
    pruefe(await bis(8) { (datei()["striche"] as? [Any])?.count == vorher + 1 && !fm.fileExists(atPath: ausweich.appendingPathComponent("7a.json").path) },
           "… und danach nur noch neben dem Deck", namen(ausweich).joined(separator: ","))

    // Leeren und zurück: die Datei geht in den Papierkorb
    let korb = namen(tmp.appendingPathComponent("korb")).count
    _ = await rufe(p.speakerView, "typstage.klasse.leeren()")
    pruefe(dort() == "" && namen(tmp.appendingPathComponent("korb")).count == korb + 1, "geleert, das alte liegt im Papierkorb", dort())
    _ = await rufe(p.speakerView, "typstage.klasse.zurueck()")
    pruefe(await bis(5) { (datei()["striche"] as? [Any])?.count == vorher + 1 }, "… und zurückgeholt", dort())

    // Die Stunde als PDF
    pruefe(pdfs().isEmpty, "noch kein PDF")
    _ = await rufe(p.speakerView, "typstage.klasse.setze('luecken','blau',{auf:true})")
    pruefe(await bis(5, p.stageView, "!!(typstage.pruef.klasse().dok.luecken.blau||{}).auf", "true"), "eine Lücke aufgedeckt")
    delegate.menuPdf(nil)
    pruefe(await bis(90) { !pdfs().isEmpty }, "Menü: das PDF liegt neben dem Deck", pdfs().joined(separator: ", ") + " " + p.statusField.stringValue)
    if let n = pdfs().first {
        pruefe(n.hasPrefix("7A – Steigung & Höhe – "), "… mit Klasse, Titel und Datum", n)
        let t = (gelesen(n)?.string ?? "").split(whereSeparator: \.isWhitespace).joined(separator: " ")
        pruefe(gelesen(n)?.pageCount == 3 && t.contains("fett und 2,50") && !t.contains("Das zeigt"), "… Text der Klasse, bis zur letzten gezeigten Folie", "\(gelesen(n)?.pageCount ?? 0) Seiten: " + t.prefix(200))
        pruefe(rotAnteil(gelesen(n), 1) > 0.002, "… mit den Strichen", String(format: "%.4f", rotAnteil(gelesen(n), 1)))
        pruefe(await bis(5, p.speakerView, "(typstage.klasse.stand().pdf || {}).name", n), "… und das Pult erfährt den Namen", await js(p.speakerView, "JSON.stringify(typstage.klasse.stand().pdf)"))
        pruefe(p.statusField.stringValue == "Fertig: " + n, "… die Leiste auch", p.statusField.stringValue)
        geoeffnet = []
        let r = await rufe(p.speakerView, "typstage.klasse.zeige()")
        pruefe(r == "{\"ok\":true}" && geoeffnet == ["finder:" + n], "… im Finder gezeigt", r + geoeffnet.joined())
        pruefe(rotAnteil(gelesen(n), 1, blau: true) > 0.01, "… mit der aufgedeckten Lösung", String(format: "%.4f", rotAnteil(gelesen(n), 1, blau: true)))
        behalte(n, "typst.pdf")
        try? fm.removeItem(at: o.appendingPathComponent(n))
    }
    // Ohne Quelle: gedruckt aus einer eigenen Ansicht desselben Decks
    try! fm.moveItem(at: o.appendingPathComponent("stunde.typ"), to: o.appendingPathComponent("weg.txt"))
    let ort = await js(p.stageView, schritt + " + ' ' + " + punkte)
    _ = await js(p.stageView, "(window.DRUCKT=0,addEventListener('beforeprint',function(){DRUCKT++}),1)")
    let r = await rufe(p.stageView, "webkit.messageHandlers.typstageApp.postMessage({tu:'pdf',k:'7a',doc:JSON.stringify(typstage.pruef.klasse().dok)})")
    pruefe(r.contains("\"ok\":true") && r.contains("Typst-Datei nicht gefunden"), "ohne Quelle: gedruckt", r)
    if let n = pdfs().first {
        let t = (gelesen(n)?.string ?? "").split(whereSeparator: \.isWhitespace).joined(separator: " ")
        pruefe(gelesen(n)?.pageCount == 3 && t.contains("fett und 2,50") && !t.contains("Das zeigt"), "… dieselben Seiten", "\(gelesen(n)?.pageCount ?? 0) Seiten: " + t.prefix(200))
        pruefe(rotAnteil(gelesen(n), 1) > 0.002, "… mit den Strichen", String(format: "%.4f", rotAnteil(gelesen(n), 1)))
        // Die unsichtbare Ansicht blendet nichts ein: Was erst erschiene, fehlte.
        pruefe(rotAnteil(gelesen(n), 1, blau: true) > 0.01, "… mit der aufgedeckten Lösung", String(format: "%.4f", rotAnteil(gelesen(n), 1, blau: true)))
        behalte(n, "druck.pdf")
        try? fm.removeItem(at: o.appendingPathComponent(n))
    }
    pruefe(await js(p.stageView, "DRUCKT + ' ' + \(schritt) + ' ' + \(punkte)") == "0 " + ort, "… und die Bühne merkt nichts davon", await js(p.stageView, "DRUCKT + ' ' + \(schritt) + ' ' + \(punkte)"))
    try! fm.moveItem(at: o.appendingPathComponent("weg.txt"), to: o.appendingPathComponent("stunde.typ"))

    // Neu exportiert: Die Striche liegen in der Datei, also wird nicht gefragt.
    let vorNeu = await js(p.stageView, punkte)
    try! fm.removeItem(at: o.appendingPathComponent("stunde.html"))
    try! fm.copyItem(at: o.appendingPathComponent("stunde2.html"), to: o.appendingPathComponent("stunde.html"))
    try! fm.setAttributes([.modificationDate: Date()], ofItemAtPath: o.appendingPathComponent("stunde.html").path)
    fragen = 0
    for v in [p.stageView, p.speakerView] { _ = await js(v, "(window.ALT=1)") }
    delegate.menuReload(nil)
    pruefe(await bis(20, p.stageView, da + " && typstage.slides.length === 5", "true") && fragen == 0, "neuer Export mit Klasse: geladen, ohne zu fragen", "\(fragen) Mal gefragt")
    _ = await bis(20, p.speakerView, da, "true")
    pruefe(await bis(10, p.speakerView, zustand + " + ' ' + " + punkte, "fest:7a " + vorNeu), "… alles da", await js(p.speakerView, zustand + " + ' ' + " + punkte))
    pruefe(await js(p.stageView, "[0,1,2,3,4].map(function(i){return typstage.sprecher.striche(i).length}).join()") == "2,3,0,2,0", "… und an seiner Folie, auch wo sie umzog",
           await js(p.stageView, "[0,1,2,3,4].map(function(i){return typstage.sprecher.striche(i).length}).join()"))

    // Ein iPad verliert die Leitung, und am iPad wird weitergeschrieben.
    let (v, w) = ipad(delegate.remote.entryURL(host: "127.0.0.1") ?? "")
    pruefe(await bis(20, v, da + " && \(zustand) + ' ' + \(punkte) === 'fest:7a \(vorNeu)'", "true"), "iPad: hat die Klasse", await js(v, zustand + " + ' ' + " + punkte))
    await warte(1)
    _ = await js(v, "(function(){window.NEU=1;var W=window.W=WebSocket,s=W.prototype.send;W.prototype.send=function(){window.WS=this;return s.apply(this,arguments)};return 1})()")
    _ = await bis(5, v, "!!window.WS", "true")
    _ = await js(v, "(window.WebSocket=function(){return new W('ws://127.0.0.1:1/')},WS.close(),1)")
    await warte(0.5)
    _ = await js(v, zug(0.2, 11))
    await warte(0.3)
    pruefe(await js(p.stageView, punkte) == vorNeu, "… ohne Leitung kommt nichts an")
    _ = await js(v, "(window.WebSocket=W,1)")
    pruefe(await bis(15, p.stageView, punkte, vorNeu + ",11"), "… mit ihr ist der Strich da", await js(p.stageView, punkte))
    // Neu geladen wird nicht mehr: Das unterbräche, wer gerade schreibt.
    pruefe(await bis(15, v, "window.NEU + ' ' + \(punkte)", "1 \(vorNeu),11"), "… das iPad hat ihn behalten, ohne neu zu laden", await js(v, "window.NEU + ' ' + " + punkte))
    pruefe(await bis(8) { dort() == vorNeu + ",11" }, "… und die Datei", dort())

    // Beide schreiben ins selbe Feld, während die Leitung weg ist.
    func reiss(_ was: () async -> Void) async {
        _ = await js(v, "(function(){window.NEU=1;window.WS=null;var W=window.W=WebSocket,s=W.prototype.send;W.prototype.send=function(){window.WS=this;return s.apply(this,arguments)};return 1})()")
        _ = await bis(5, v, "!!window.WS", "true")
        _ = await js(v, "(window.WebSocket=function(){return new W('ws://127.0.0.1:1/')},WS.close(),1)")
        await warte(1.2)
        await was()
        _ = await js(v, "(window.WebSocket=W,1)")
        _ = await bis(20, v, "document.documentElement.dataset.tsSaal !== 'weg' && !!window.WS && WS.readyState === 1", "true")
        await warte(2.5)
    }
    let beide = "(function(){var d=typstage.pruef.klasse().dok;return [d.texte.ideen.t].concat(d.verdraengt.map(function(x){return x.t})).sort().join('|')})()"
    let feld = "typstage.steps.findIndex(function(s){return !!typstage.slides[s.slide].querySelector('.ts-textbox')})"
    _ = await js(p.speakerView, "(typstage.goto(\(feld)),1)")
    await warte(1.5)
    await reiss {
        _ = await js(v, schreibe("Vom iPad"))
        _ = await js(p.speakerView, schreibe("Am Mac"))
        await warte(0.5)
    }
    pruefe(await bis(8, p.stageView, beide, "Am Mac|Vom iPad"), "beide am selben Feld: keine Fassung geht verloren", await js(p.stageView, beide))
    pruefe(await bis(8, v, beide, "Am Mac|Vom iPad"), "… auch am iPad", await js(v, beide))
    _ = await rufe(p.stageView, "typstage.klasse.sichernJetzt()")
    pruefe(inhalt(f).contains("Am Mac") && inhalt(f).contains("Vom iPad"), "… und in der Datei")

    // Mitten im Tippen reißt die Leitung und kommt wieder: Das Feld bleibt offen. Und am Mac
    // wurde weitergeblättert: Das iPad geht dorthin, statt ihn zurückzuholen.
    let offenFeld = "(function(){var f=document.querySelector('.ts-slide .ts-textbox[data-tb-name=ideen] textarea');return document.activeElement===f?f.value:'zu'})()"
    _ = await js(v, "(function(){var e=document.querySelector('.ts-slide .ts-textbox[data-tb-name=ideen]');e.click();return 1})()")
    await reiss {
        _ = await js(v, "(function(){var f=document.activeElement;f.value='halber Sa';f.dispatchEvent(new Event('input',{bubbles:true}));return 1})()")
    }
    pruefe(await js(v, offenFeld) == "halber Sa", "Abriss mitten im Tippen: das Feld bleibt offen", await js(v, "window.NEU + ' ' + " + offenFeld))
    _ = await js(v, "(function(){document.activeElement.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape',bubbles:true,cancelable:true}));return 1})()")
    pruefe(await bis(5, p.stageView, "typstage.pruef.klasse().dok.texte.ideen.t", "halber Sa"), "… und der Text kommt an", await js(p.stageView, "typstage.pruef.klasse().dok.texte.ideen.t"))
    await reiss { _ = await js(p.speakerView, taste("Home")); await warte(0.5) }
    let auf = "[].findIndex.call(document.querySelectorAll('#ts-stage .ts-slide'),function(f){return getComputedStyle(f).visibility!=='hidden'&&+getComputedStyle(f).opacity>0&&f.getClientRects().length>0})"
    pruefe(await js(v, auf) + (await js(p.stageView, schritt)) == "0#slide-1", "am Mac inzwischen geblättert: das iPad geht mit", await js(v, auf) + (await js(p.stageView, schritt)))

    // Typstage am Mac beendet und neu geöffnet, während das iPad weg ist: Der Mac fragt nach
    // der Klasse. Was am iPad dazukam, wartet, bis seine Klasse gewählt ist.
    _ = await js(v, "(function(){window.NEU=1;window.WS=null;var W=window.W=WebSocket,s=W.prototype.send;W.prototype.send=function(){window.WS=this;return s.apply(this,arguments)};return 1})()")
    _ = await bis(5, v, "!!window.WS", "true")
    _ = await js(v, "(window.WebSocket=function(){return new W('ws://127.0.0.1:1/')},WS.close(),1)")
    await warte(1.2)
    _ = await js(v, zug(0.4, 13))
    await warte(0.3)
    p.close()
    _ = await bis(6) { delegate.presentations.isEmpty }
    pruefe(!dort().hasSuffix(",13"), "neu geöffnet: der Mac kennt den Strich vom iPad nicht", dort())
    p = await oeffne(deck)
    _ = await bis(10, p.stageView, zustand, "fragt:?")
    _ = await js(v, "(window.WebSocket=W,1)")
    _ = await bis(12) { delegate.remote.connectedCount == 1 }
    _ = await bis(10, v, zustand, "fragt:?")
    let zuvor = dort()
    pruefe(await bis(4, v, "(\(banner)).indexOf('as soon as its class') > 0", "true"), "… das iPad sagt, dass es wartet", await js(v, banner))
    _ = await rufe(p.speakerView, "typstage.klasse.neu('7X')")
    await warte(2.5)
    pruefe(await js(p.stageView, punkte) == "", "… in einer anderen Klasse kommt nichts an", await js(p.stageView, punkte))
    _ = await rufe(p.speakerView, "typstage.klasse.waehle('7a')")
    pruefe(await bis(12, p.stageView, punkte, zuvor + ",13"), "… in seiner ist der Strich da", await js(p.stageView, punkte))
    pruefe(await bis(8, v, punkte, zuvor + ",13"), "… auch am iPad", await js(v, punkte))
    pruefe(await bis(8) { dort() == zuvor + ",13" }, "… und in der Datei", dort())

    // Der Mac hat eine neue Adresse: Die alte Seite reicht dort nach und zieht um.
    _ = await js(v, "(function(){window.NEU=1;window.WS=null;var W=window.W=WebSocket,s=W.prototype.send;W.prototype.send=function(){window.WS=this;return s.apply(this,arguments)};return 1})()")
    _ = await bis(5, v, "!!window.WS", "true")
    _ = await js(v, "(window.WebSocket=function(u){return new W(u.indexOf('localhost')<0?'ws://127.0.0.1:1/':u)},WS.close(),1)")
    await warte(1.2)
    _ = await js(v, zug(0.8, 14))
    await warte(0.3)
    _ = await js(v, "(__tsHub.wecke('\(delegate.remote.entryURL(host: "localhost") ?? "")', \(delegate.remote.wsPort)),1)")
    pruefe(await bis(12, p.stageView, punkte, zuvor + ",13,14"), "neue Adresse: der Strich kommt an", await js(p.stageView, punkte))
    pruefe(await bis(15, v, "location.hostname + ' ' + (\(da)) + ' ' + \(punkte)", "localhost true \(zuvor),13,14"), "… und das iPad steht dort", await js(v, "location.hostname + ' ' + " + punkte))
    await warte(1)
    _ = await js(p.speakerView, "(typstage.goto(\(feld)),1)")

    // Am Mac geleert, während das iPad weg ist; sein letzter Strich war noch angekommen.
    _ = await js(v, zug(0.6, 12))
    _ = await bis(5, p.stageView, punkte + ".split(',').pop()", "12")
    await reiss {
        _ = await rufe(p.speakerView, "typstage.klasse.leeren()")
        await warte(3)
    }
    pruefe(await js(p.stageView, punkte) == "" && dort() == "", "geleert bleibt geleert, auch wenn das iPad zurückkommt", await js(p.stageView, punkte) + " " + dort())
    _ = await rufe(v, "typstage.klasse.waehle('')")
    w.contentView = nil; w.close()

    // Ohne Klasse: der Entwurf liegt nicht neben dem Deck, das PDF entsteht trotzdem.
    pruefe(await bis(8, p.stageView, zustand, "ohne:"), "ohne Klasse", await js(p.stageView, zustand))
    let vor = namen(ordner)
    _ = await js(p.speakerView, zug(0.4, 6))
    _ = await bis(5, p.stageView, punkte, "6")
    pruefe(await rufe(p.stageView, "typstage.klasse.sichernJetzt()") == "" && namen(ordner) == vor && inhalt(ausweich.appendingPathComponent("_entwurf.json")).contains("\"ohne\""),
           "… der Entwurf liegt am Ausweichort", namen(ordner).joined(separator: ","))
    let pr = await rufe(p.speakerView, "typstage.klasse.pdf()")
    pruefe(pr.contains("\"name\":\"Steigung & Höhe – "), "… und das PDF beginnt mit dem Titel", pr)
    await zu(p)
}

/// So viel der Seite ist in der Farbe des Stifts, ohne den Fortschrittsbalken ganz unten.
func rotAnteil(_ d: PDFDocument?, _ seite: Int, blau: Bool = false) -> Double {
    guard let s = d?.page(at: seite) else { return 0 }
    let b = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 420, pixelsHigh: 236, bitsPerSample: 8, samplesPerPixel: 4,
                             hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let g = NSGraphicsContext(bitmapImageRep: b)!, m = s.bounds(for: .mediaBox)
    g.cgContext.setFillColor(.white); g.cgContext.fill(CGRect(x: 0, y: 0, width: 420, height: 236))
    g.cgContext.scaleBy(x: 420 / m.width, y: 236 / m.height)
    s.draw(with: .mediaBox, to: g.cgContext)
    var n = 0
    for x in 0..<420 { for y in 0..<222 {
        guard let c = b.colorAt(x: x, y: y) else { continue }
        if blau { if c.blueComponent > 0.75, c.redComponent < 0.3, c.greenComponent < 0.3 { n += 1 } }
        else if c.redComponent > 0.75, c.greenComponent < 0.6, c.blueComponent < 0.45 { n += 1 }
    } }
    return Double(n) / Double(420 * 236)
}
