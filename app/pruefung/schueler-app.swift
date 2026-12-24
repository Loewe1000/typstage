// Der Anschluss des Schülerservers an die App: Brücke, Fenster, Beenden, Weiche. Den Server
// selbst prüft schueler.swift; beide laufen im Abschnitt `schueler` von pruefe.sh.

import AppKit
import WebKit

let schuelerAbschnitte: [(String, @MainActor () async -> Void)] = [("anschluss", anschluss), ("sammeln", sammeln), ("schueler", schueler)]

/// Vor allem anderen: Auch wenn ein Deck in einem anderen Abschnitt sammelt, bleibt es auf diesem Rechner.
@MainActor func schuelerVorbereiten() {
    let s = delegate.schueler
    s.nurHier = true
    s.ports = freierBlock()
    s.adressen = { ["127.0.0.1"] }
    s.grenzen.abstand = 0; s.grenzen.nachlauf = 0.5
}

/// Nimmt auf der Bühne an wie das Deck und hebt auf, was kam. `ENDE`: die `lage` mit `zu`.
private let nehmer = """
(function(){window.WERTE=[];window.LAGEN=[];window.ENDE='';typstage.app={nimm:async function(art,a){
  if(art==='lage'){LAGEN.push(a);if(a.zu)ENDE+=a.zu;return}
  if(art!=='abgabe')return;WERTE.push(a.g+':'+a.roh['1']+(ENDE?' danach':''));
  ruf({tu:'sammeln',was:'quittung',lauf:a.lauf,id:a.id,n:a.n})}};return 1})()
"""
private let seit = ISO8601DateFormatter().string(from: Date())
private func auftrag(_ id: String = "wurf", bekannt: String = "[]") -> String {
    let plan = String(decoding: try! JSONSerialization.data(withJSONObject: pruefplan(gruppen: 7)), as: UTF8.self)
    return "{tu:'sammeln',was:'oeffne',id:'\(id)',k:'7a',seit:'\(seit)',plan:\(plan),bekannt:\(bekannt),voll:[]}"
}
@MainActor private func frag(_ v: WKWebView?, _ o: String) async -> String {
    _ = await js(v, "frag('R', \(o))")
    _ = await bis(10, v, "R !== '…'", "true")
    return await js(v, "R")
}
private func aus(_ r: String) -> (port: UInt16, code: String, lauf: String) {
    let o = (try? JSONSerialization.jsonObject(with: Data(r.utf8))) as? [String: Any] ?? [:]
    return ((o["adressen"] as? [String])?.first.flatMap { UInt16($0.split(separator: ":").last!) } ?? 0,
            o["code"] as? String ?? "", o["lauf"] as? String ?? "")
}
/// Öffnet auf der Bühne eine Sammlung und liefert ein Gerät dazu.
@MainActor func sammle(_ p: Presentation, _ id: String = "wurf") async -> (Ger, String) {
    _ = await js(p.stageView, nehmer)
    let r = await frag(p.stageView, auftrag(id)), a = aus(r)
    return (Ger(Ger.kennung(), a.port, a.code), r)
}
private func merker() -> String? { UserDefaults.standard.dictionary(forKey: Schuelerserver.merker)?["id"] as? String }

@MainActor func anschluss() async {
    let p = await oeffne("klasse.html")

    // Nur die Bühne, nur ihr Hauptrahmen
    let vomPult = await frag(p.speakerView, auftrag())
    pruefe(vomPult.hasPrefix("abgelehnt") && delegate.schueler.l == nil, "das Pult öffnet keine Sammlung", vomPult)
    _ = await js(p.stageView, "(function(){window.R='…';var f=document.createElement('iframe');f.srcdoc='<script>webkit.messageHandlers.typstageApp.postMessage(parent.A).then(function(r){parent.R=JSON.stringify(r)},function(e){parent.R=\"abgelehnt: \"+e})<\\/script>';window.A=\(auftrag());document.body.appendChild(f);return 1})()")
    _ = await bis(5, p.stageView, "R !== '…'", "true")
    let vomRahmen = await js(p.stageView, "R")
    pruefe(vomRahmen.hasPrefix("abgelehnt") && delegate.schueler.l == nil, "ein Rahmen in der Bühne auch nicht", vomRahmen)

    // Der ganze Weg
    let (g, r) = await sammle(p)
    pruefe(g.p != 0 && r.contains("\"qr\":{"), "die Bühne öffnet", r)
    pruefe(!r.contains(delegate.remote.token) && !r.contains(":\(delegate.remote.httpPort)"), "… und erfährt nichts von der Fernbedienung")
    let da = await g.gib(1, 1, 3)
    pruefe(da.st == 200, "eine Abgabe kommt bis zur Bühne und zurück", da.kurz)
    pruefe(await js(p.stageView, "WERTE.join()") == "3:12", "… unverändert", await js(p.stageView, "WERTE.join()"))
    pruefe(await bis(3, p.stageView, "LAGEN.some(function(l){return l.belegt.join()==='3'&&l.da===1})", "true"), "die Lage nennt Gerät und Gruppe")
    let stand = await g.stand()
    pruefe(stand.st == 200 && !stand.text.contains(delegate.remote.token) && !stand.text.contains("PRUEFWORT"), "das Gerät liest weder Pultschlüssel noch Lösung")
    let (pultweg, _) = await hol("http://127.0.0.1:\(g.p)/\(delegate.remote.token)/bild.png")
    pruefe(pultweg == 404, "der Pultschlüssel öffnet am Schülerserver nichts", "\(pultweg)")
    pruefe(merker() == "wurf", "ein Merker für den Fall eines Absturzes")

    // Neu geladen: dieselbe Sammlung, derselbe Code
    _ = await js(p.stageView, "(window.ALT=1)")
    p.neuLaden(fragen: false)
    _ = await bis(15, p.stageView, "!window.ALT && !!(window.typstage && typstage.steps && window.frag)", "true")
    pruefe(merker() == "wurf", "Neuladen beendet nicht")
    _ = await js(p.stageView, nehmer)
    let wieder = await frag(p.stageView, auftrag(bekannt: "[{id:'\(g.ger)-1',n:1,ger:'\(g.ger)',g:3}]"))
    pruefe(aus(wieder) == aus(r) && g.p != 0, "… derselbe Code am selben Port", "\(aus(wieder)) statt \(aus(r))")
    pruefe(await g.gib(1, 2, 3, "15").st == 200, "… und die Gruppe ändert ihren Wert")

    // Die Bühne ist verborgen und muss trotzdem sofort antworten.
    pruefe(!p.stageWindow.isVisible && p.config.preferences.inactiveSchedulingPolicy == .none, "die verborgene Bühne wird nicht gebremst")
    var ms: [Double] = [], st: Set<String> = []
    for n in 3...22 { let a = await g.gib(1, n, 3, "\(n)"); ms.append(a.ms); st.insert(a.kurz) }
    let zuletzt = await js(p.stageView, "WERTE[WERTE.length-1]")
    pruefe(st == ["200"] && zuletzt == "3:22" && ms.max()! < 1000, "… 20 Abgaben nacheinander, jede unter einer Sekunde",
           String(format: "längste %.0f ms, ", ms.max()!) + st.sorted().joined(separator: " ") + ", zuletzt " + zuletzt)

    // Eine zweite Präsentation löst ab; die erste erfährt es, und ihr Schließen stört nicht.
    let q = await oeffne("stundenende.html")
    let (h, _) = await sammle(q, "zweite")
    pruefe(await bis(3, p.stageView, "ENDE", "ersetzt"), "eine zweite Präsentation löst ab, die erste erfährt es", await js(p.stageView, "ENDE"))
    await zu(p)
    pruefe(await h.gib(1, 1, 1).st == 200, "… und schließt, ohne die zweite zu stören")

    // Schließen: erst Schluss mit den Abgaben, dann sichern (hier dauert das 0,3 s)
    let v = q.stageView!
    _ = await js(v, "(OFFEN={k:'7a',doc:'x'},window.VORHER=null,(function(){var s=typstage.klasse.sichernJetzt;typstage.klasse={sichernJetzt:function(){VORHER=ENDE;return s()}}})(),1)")
    q.close()
    let spaet = await h.gib(1, 2, 1)
    pruefe(spaet.kurz == "410 zu", "Fenster zu: keine Abgabe mehr", spaet.kurz)
    _ = await js(v, "frag('R', \(auftrag("zweite")))")
    pruefe(await bis(2, v, "VORHER", "app"), "… die Bühne weiß es, bevor sie sichert", await js(v, "VORHER"))
    pruefe(await bis(2, v, "R", "{\"fehler\":\"zu\"}"), "… und öffnet nicht noch einmal", await js(v, "R"))
    pruefe(!(await js(v, "WERTE.join()")).contains("danach"), "… nach dem Schluss kam nichts mehr")
    pruefe(merker() == nil, "… der Merker ist weg")
    pruefe(await bis(3) { verbinde(h.p) == -1 }, "… und der Port zu")
    _ = await bis(3) { delegate.presentations.isEmpty }

    // Nur das Fenster der Klasse zu
    let s = await oeffne("klasse.html")
    let (i, _) = await sammle(s, "dritte")
    let offen = await i.gib(1, 1, 2).st
    s.webViewDidClose(s.stageView)
    let danach = await i.gib(1, 2, 2)
    pruefe(offen == 200 && danach.kurz == "410 zu" && merker() == nil, "Bühne geschlossen: Sammlung beendet", "\(offen), dann \(danach.kurz)")
    pruefe(await bis(2, s.stageView, "ENDE", "app"), "… und sie weiß es")
    await zu(s)

    await weicheSammelt()
}

/// `sammellage` erreicht alle Pulte, `sammelwunsch` nur die Bühne, vom Mac wie vom iPad.
@MainActor private func weicheSammelt() async {
    let p = await oeffne("klasse.html")
    let (v, w) = ipad(delegate.remote.entryURL(host: "127.0.0.1") ?? "")
    _ = await bis(10, v, "!!(window.typstage && typstage.steps)", "true")
    _ = await bis(5) { delegate.remote.connectedCount > 0 }
    let alle: [(String, WKWebView?)] = [("Bühne", p.stageView), ("Pult", p.speakerView), ("iPad", v)]
    for (_, x) in alle {
        _ = await js(x, "(window.KAM=[],addEventListener('message',function(e){var d=e.data;if(d&&/^sammel/.test(d.kanal)&&d.probe)KAM.push(d.kanal+' '+d.probe)}),1)")
    }
    func sag(_ x: WKWebView?, _ kanal: String, _ probe: String) async {
        _ = await js(x, "opener.postMessage({typstage:1,kanal:'\(kanal)',probe:'\(probe)',k:'7a',nr:0,id:null,tu:'probe',deck:'x|'+typstage.slides.length+'.'+typstage.steps.length})")
        await warte(0.4)
    }
    await sag(p.stageView, "sammellage", "a")
    await sag(p.speakerView, "sammelwunsch", "b")
    await sag(v, "sammelwunsch", "c")
    var kam: [String] = []
    for (n, x) in alle { kam.append(n + ": " + (await js(x, "KAM.join()"))) }
    pruefe(kam == ["Bühne: sammelwunsch b,sammelwunsch c", "Pult: sammellage a", "iPad: sammellage a"],
           "sammellage geht an alle Pulte, sammelwunsch nur an die Bühne", kam.joined(separator: " · "))
    w.contentView = nil; w.close()
    await zu(p)
}

/// Dasselbe mit einem echten Deck: vom Wunsch am iPad der Lehrkraft bis in die Datei der Klasse.
@MainActor func sammeln() async {
    let p = await oeffne("sammeln.html")
    let datei = arbeit.appendingPathComponent("sammeln.klassen/7a.json")
    func wurf() -> [String: Any] {
        let o = (try? JSONSerialization.jsonObject(with: Data(inhalt(datei).utf8))) as? [String: Any]
        return (o?["sammlungen"] as? [String: Any])?["wurf"] as? [String: Any] ?? [:]
    }
    func roh(_ g: Int) -> String { (((wurf()["eintraege"] as? [String: Any])?["g:\(g)"] as? [String: Any])?["roh"] as? [String: String])?["1"] ?? "-" }
    let lage = "(function(){var l=typstage.sammlung.lage()||{};return [l.id,(l.adressen||[l.adresse])[0],l.code].join()})()"
    func geraet() async -> Ger {
        let l = await js(p.stageView, lage).split(separator: ",").map(String.init)
        return Ger(Ger.kennung(), l.count == 3 ? UInt16(l[1].split(separator: ":").last ?? "") ?? 0 : 0, l.last ?? "")
    }
    _ = await rufe(p.speakerView, "typstage.klasse.neu('7A')")
    let (v, w) = ipad(delegate.remote.entryURL(host: "127.0.0.1") ?? "")
    _ = await bis(15, v, "!!(window.typstage && typstage.rolle === 'speaker' && typstage.sammlung)", "true")
    await warte(1.5)

    _ = await js(v, "typstage.sammlung.oeffne('wurf')")
    pruefe(await bis(6, p.stageView, "(typstage.sammlung.lage()||{}).code ? 1 : 0", "1"), "ein Wunsch vom iPad der Lehrkraft öffnet die Sammlung", await js(p.stageView, lage))
    let g = await geraet(), code = g.code
    for (n, x) in [("Mac", p.speakerView), ("iPad", v)] {
        pruefe(await bis(3, x, "(typstage.sammlung.lage()||{}).code", code), "\(n): das Pult nennt denselben Code", await js(x, lage))
    }
    let karte = await js(p.stageView, "(function(k){return k?(k.textContent+k.outerHTML).replace(/\\s/g,''):''})(document.getElementById('ts-einladung'))")
    pruefe(!karte.isEmpty && !karte.lowercased().contains(delegate.remote.token),
           "die Karte steht auf der Bühne, ohne den Schlüssel des Pults")
    let st = await g.stand()
    pruefe(st.st == 200 && !st.text.contains("WORT") && !st.text.contains("7A"), "das Gerät erfährt weder Notiz noch Lösung noch Klasse", st.text)
    let da = await g.gib(1, 1, 3, "40")
    pruefe(da.st == 200, "eine Abgabe: „Angekommen“", da.kurz)
    pruefe(await js(p.stageView, "JSON.stringify(typstage.sammlung.stand('wurf'))").contains("40"), "… der Wert steht in der Sammlung")
    pruefe(await bis(6) { roh(3) == "40" }, "… und in der Datei der Klasse", roh(3))
    // Von Hand geht daneben weiter, und niemand überschreibt es.
    _ = await js(p.speakerView, "typstage.sammlung.setze('wurf',{g:'5',roh:{'1':'11','2':'69'}})")
    _ = await bis(3, p.stageView, "JSON.stringify(typstage.sammlung.stand('wurf')).indexOf('69')>=0", "true")
    let h = await geraet()
    let nein = await h.gib(1, 1, 5, "40")
    pruefe(nein.st == 409, "eine Gruppe von Hand: das Gerät überschreibt sie nicht", nein.kurz)

    // ⌘R mitten im Sammeln
    _ = await js(p.stageView, "(window.ALT=1)")
    delegate.menuReload(nil)
    _ = await bis(20, p.stageView, "!window.ALT && !!(window.typstage && typstage.sammlung)", "true")
    pruefe(await bis(10, p.stageView, "(typstage.sammlung.lage()||{}).code", code), "⌘R: es geht mit demselben Code weiter", await js(p.stageView, lage))
    let neu = await g.gib(1, 2, 3, "39")
    pruefe(neu.st == 200, "… und die Gruppe ändert ihren Wert", neu.kurz)

    // Neu exportiert, und auf der Folie ist gezeichnet: Dann sichert die App vor dem Laden.
    _ = await bis(20, p.speakerView, "!!(window.typstage && typstage.sammlung && typstage.rolle === 'speaker')", "true")
    await warte(1)
    _ = await js(p.speakerView, zug(0.3))
    _ = await bis(5, p.stageView, punkte, "9")
    try! Data(contentsOf: arbeit.appendingPathComponent("sammeln2.html")).write(to: arbeit.appendingPathComponent("sammeln.html"))
    _ = await js(p.stageView, "(window.ALT=1)")
    delegate.menuReload(nil)
    pruefe(await bis(20, p.stageView, "!window.ALT && !!(window.typstage && typstage.slides && typstage.slides.length)", "true"), "neu exportiert, ⌘R")
    pruefe(await bis(10, p.stageView, "(typstage.sammlung.lage()||{}).code", code), "… auch dann geht es mit demselben Code weiter", await js(p.stageView, lage))
    let vier = await g.gib(1, 3, 3, "38")
    pruefe(vier.st == 200, "… und die Abgabe klappt", vier.kurz)

    // Zu: beendet, nichts Offenes bleibt in der Datei
    p.close()
    let spaet = await g.gib(1, 4, 3, "37")
    pruefe(spaet.kurz == "410 zu", "Vortrag zu: keine Abgabe mehr", spaet.kurz)
    _ = await bis(6) { delegate.presentations.isEmpty }
    pruefe(wurf()["phase"] as? String == "fertig" && roh(3) == "38", "… gesichert als beendet, mit dem letzten bestätigten Wert", "\(wurf()["phase"] ?? "-") \(roh(3))")
    pruefe(!inhalt(datei).contains(g.ger), "… und ohne Gerätekennung")
    w.contentView = nil; w.close()
}

/// Für `beenden`: Die Sammlung ist offen, wenn die App endet. Ob sie zu ist, sieht pruefe.sh von außen.
@MainActor func sammelnBeimBeenden(_ p: Presentation) async {
    let (g, _) = await sammle(p, "beimBeenden")
    let st = await g.gib(1, 1, 5).st
    _ = await js(p.stageView, """
        (function(){var s=typstage.klasse.sichernJetzt;typstage.klasse={sichernJetzt:function(){
          OFFEN.doc=OFFEN.doc.replace('beim Beenden','beim Beenden '+(ENDE||'offen'));return s()}};return 1})()
        """)
    try? "\(merker() ?? "-") \(st)".write(to: tmp.appendingPathComponent("sammlung-vorher"), atomically: true, encoding: .utf8)
}
