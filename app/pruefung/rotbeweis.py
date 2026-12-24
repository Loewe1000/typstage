#!/usr/bin/env python3
"""Verdirbt Schueler.swift je einmal und zeigt, dass die zugehörige Prüfung rot wird.
Aufruf: rotbeweis.py [Suchwort]   Die echte Datei bleibt unberührt."""
import concurrent.futures as cf, os, re, subprocess, sys, tempfile
HIER = os.path.dirname(os.path.abspath(__file__))
QUELLE = open(os.path.join(HIER, "..", "Sources", "Schueler.swift")).read()
# Abschnitt, was verdorben ist, alt, neu, Muster der Zeile, die rot werden muss
FAELLE = [
    ("1", "Neuladen der Bühne beginnt eine neue Sammlung", "r.id == id, r.seit == seit {\n            s!.plan", "r.id == id, r.seit == \"\" {\n            s!.plan", r"1 (alle 150|genau 30)"),
    ("1", "Abgaben erreichen die Bühne 1,2 s zu spät", "if reichen { DispatchQueue.main.async { r.an", "if reichen { DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { r.an", r"1 p95"),
    ("2", "„angekommen“ ohne Quittung", 'json(c, 202, ["da": false])', 'json(c, 200, ["da": true])', r"2 Bühne blockiert"),
    ("3", "Zahlenmuster fehlt", "Self.muster.firstMatch(in: s, range: NSRange(location: 0, length: s.utf16.count)) != nil", "true", r"3 (Exponent|inf)"),
    ("3", "Ganzzahl nimmt wahr", "guard let z = x as? NSNumber, CFGetTypeID(z) != CFBooleanGetTypeID() else { return nil }\n    return z as? Int", "return (x as? NSNumber) as? Int", r"3 (n|Gruppe) .*wahr"),
    ("3", "ganzer Plan statt Auswahl", "var o = r.plan.schau\n", 'var o = r.plan.schau; o["geheim"] = "PRUEFWORT"\n', r"3 stand enthält"),
    ("4", "Nachsehen legt Geräte an", "if geraete[ger] != nil { geraete[ger]!.gesehen = uhr() }\n        if weg", "_ = melde(an: ger, a)\n        if weg", r"4a nach 200"),
    ("4", "keine Grenze je Gerät", ".count >= grenzen.gruppenJeGeraet", ".count >= 99", r"4b ein Gerät"),
    ("4", "Lösen sperrt nicht", 's!.geloest.insert("\\(ger)/\\(g)")', "", r"4b die gelöste"),
    ("4", "Nummer verfällt", "&& !halten.contains(x) {", "{ _ = halten", r"4c nach 5 min"),
    ("4", "Wert wechselt das Gerät", 'if hatWert(g) { return (409, "vergeben") }', "", r"4c mit Wert"),
    ("4", "Geleertes kommt zurück", "geleert[id] = max(n, geleert[id] ?? 0)", "", r"4c eine Wiederholung"),
    ("3", "ein Schlüssel zu viel im stand", 'o["geleert"] = geleert.filter', 'o["code"] = 1; o["geleert"] = geleert.filter', r"3 stand hat genau"),
    ("4", "Verlorenes heißt weiter „da“", "else { abgaben[id]!.da = 0 }", "", r"4c verloren, nicht geleert"),
    ("4", "Verlorenes gibt die Gruppe frei", "else { abgaben[id]!.da = 0 }", "else { abgaben[id] = nil }", r"4c verloren, nicht geleert"),
    ("4", "Übernahmen ohne Grenze", "if nimmt, zuletzt.count >= grenzen.jaJeAdresse {", "if false {", r"4c höchstens 3 Übernahmen"),
    ("4", "Beendetes geht von selbst auf", 'if o["wieder"] as? Bool == true, zu.contains(seit) {', "if false {", r"4c Beendetes"),
    ("4", "Neuer Code bleibt der alte", "s!.code = Self.zufall(6); s!.geloest", "s!.geloest", r"4d neuer"),
    ("4", "Ausfall wird nicht behoben", "if gemeldet { self.ausgefallen(p) }", "if gemeldet { }", r"4e nach einem"),
    ("4", "Wartende bleiben hängen", "guard let r = s else { return }\n        weiseAb()", "guard let r = s else { return }", r"4e Fenster zu"),
    ("4", "keine Grenze je Adresse", ".count < grenzen.jeAdresse,", ".count < 999,", r"4 von 200"),
    ("4", "keine Frist", "q.asyncAfter(deadline: .now() + grenzen.frist, execute: frist)", "", r"4 nach der Frist"),
    ("4", "Fassung geht nie zurück", "abgaben[id]!.da = n\n                if n != a.n", "abgaben[id]!.da = max(a.da, n)\n                if n != a.n", r"4c ältere Fassung"),
    ("4", "Wiederholung nach dem Rückfall bleibt hängen", "abgaben[id]!.da = n\n                if n != a.n", "abgaben[id]!.da = max(a.da, n)\n                if n != a.n", r"4c und dieselbe Sendung"),
    ("4", "anderer Wert gilt als Wiederholung", "if n == alt.n, let p = alt.probe, p != probe {", "if false {", r"4c gleiche Fassung"),
    ("4", "Adresse ohne Port", "port == 0 ? [] : netz.map", "netz.map", r"4e Neuladen ohne Port"),
    ("4", "alte Fassung wird mit nachgereicht", "let nochmal = Array(neueste.values)", "let nochmal = wartend.values.compactMap(\\.first?.daten)", r"4e nachgereicht"),
    ("4", "Gesamtgrenze sperrt aus", "offen.count < grenzen.verbindungen || machePlatz()", "offen.count < grenzen.verbindungen", r"4 neun Adressen"),
    ("4", "Wartende werden verdrängt", "let stumm = offen.filter { !$0.value.fertig }", "let stumm = offen", r"4 wartende Abgaben"),
    ("4", "gelöst bleibt ungesagt", 'o["geloest"] = alle.filter { r.geloest.contains("\\(ger)/\\($0)") }', 'o["geloest"] = [Int]()', r"4b und sieht"),
    ("3", "Schlüssel in wechselnder Reihenfolge", ", options: .sortedKeys))", "))", r"3 stand sieht"),
    ("5", "gibt eine Datei heraus", 'if weg.first?.contains(".") == true { return json(c, 404, ["grund": "form"]) }', 'if weg.first?.contains(".") == true { return sende(c, 200, "text/plain", Data("Deck".utf8)) }', r"5 /deck"),
    ("6", "QR nennt immer den ersten Port", 'let t = "http://\\(wahl):\\(port)/', 'let t = "http://\\(wahl):\\(ports[0])/', r"6 der QR"),
    ("7", "kein Merker", "guard let r = s, port != 0 else { return }\n        ablage.set", "guard let r = s, port == 1 else { return }\n        ablage.set", r"7 nach dem Absturz"),
    ("7", "Zuordnung nicht hergestellt", "            stelleHer(bekannt)\n", "", r"7 die Zuordnung"),
    ("7", "Bindung überdauert den Umzug", "d.gesehen >= wechsel else { return nil }", "d.gesehen >= .distantPast else { return nil }", r"7 (wer sich|seine Nummer)"),
    ("7", "kein Ende nach 2 h", 'return self.ende("zeit")', "return", r"7 nach 2 h beendet"),
    ("7", "Portwechsel ohne Hinweis", "if neu != p { self.umgezogen() }", "if neu != p { }", r"7 Listener weg"),
    ("7", "Port nach dem Beenden sofort zu", "q.asyncAfter(deadline: .now() + grenzen.nachlauf, execute: w)", "q.async(execute: w)", r"7 nach dem Beenden liest"),
    ("7", "WLAN weg bleibt ungesagt", 'if neu.isEmpty { warnung = "netz" }', "if neu.isEmpty { }", r"7 WLAN weg"),
    ("7", "Lage nach dem Neuladen fehlt", "            letzteLage = nil\n            melde()\n            // Was", "            // Was", r"7 (und die Lage|Bühne neu)"),
    ("8", "Wechsel der Präsentation bleibt ungesagt", 'if s != nil { ende("ersetzt") }', "if s != nil { ende(nil) }", r"8 eine zweite"),
    ("8", "Port bleibt offen", "q.asyncAfter(deadline: .now() + grenzen.nachlauf, execute: w)", "", r"8 nach dem Nachlauf"),
    ("8", "alter Code gilt weiter", "weg[0].uppercased() == r.code else", "weg[0].count == r.code.count else", r"8 nichts aus 7a"),
]
def lauf(f):
    teil, name, alt, neu, muster = f
    assert QUELLE.count(alt) == 1, (name, QUELLE.count(alt))
    with tempfile.NamedTemporaryFile("w", suffix=".swift") as t:
        t.write(QUELLE.replace(alt, neu)); t.flush()
        a = subprocess.run([os.path.join(HIER, "pruefe-schueler.sh"), teil], env={**os.environ, "SERVER": t.name}, capture_output=True, text=True).stdout
    rote = [z.strip() for z in a.splitlines() if "ROT  " in z and " endet mit " not in z]
    gut = any(re.search(r"ROT  " + muster, z) for z in rote)
    return gut, f"{'rot ' if gut else 'NICHT ROT '} {teil}  {name}: " + (next((z for z in rote if re.search(muster, z)), a[-300:]))
wort = sys.argv[1] if len(sys.argv) > 1 else ""
with cf.ThreadPoolExecutor(4) as p:
    e = list(p.map(lauf, [f for f in FAELLE if wort in f[1] or wort == f[0]] if wort else FAELLE))
print("\n".join(t for _, t in e)); print(sum(g for g, _ in e), "von", len(e), "rot"); sys.exit(not all(g for g, _ in e))
