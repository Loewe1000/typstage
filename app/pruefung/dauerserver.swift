// Der echte Server mit der echten Seite für pruefe-zusammen.mjs: ein Befehl je Zeile auf stdin, die
// Antworten und alles, was die Bühne bekäme, auf stdout. Nur 127.0.0.1, eigene Ports und Einstellungen.
import AppKit
setbuf(stdout, nil)
let u = ProcessInfo.processInfo.environment
let s = Schuelerserver()
s.nurHier = true; s.adressen = { ["127.0.0.1"] }
let ab = UInt16(u["PORT"]!)!
s.ports = Array(ab...(ab + 5))
s.ablage = UserDefaults(suiteName: u["ABLAGE"]!)!
func aus(_ o: [String: Any]) {
    var d = try! JSONSerialization.data(withJSONObject: o)
    d.append(10)
    FileHandle.standardOutput.write(d)
}
Thread.detachNewThread {
    while let z = readLine() {
        guard let o = (try? JSONSerialization.jsonObject(with: Data(z.utf8))) as? [String: Any], let nr = o["nr"] else { continue }
        DispatchQueue.main.async {
            s.sammeln(o, deck: "/deck.html", an: { aus(["art": $0, "daten": $1]) }) { var r = $0; r["qr"] = nil; aus(["nr": nr, "antwort": r]) }
        }
    }
    exit(0)
}
NSApplication.shared.setActivationPolicy(.prohibited)
NSApp.run()
