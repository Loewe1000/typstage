// Rahmen für pruefe-schueler.sh. In app/pruefe.sh kommt all das aus pruefung/main.swift.
import AppKit
setbuf(stdout, nil)
var rot = 0
func pruefe(_ gut: Bool, _ was: String, _ mess: String = "") {
    if !gut { rot += 1 }
    print((gut ? "  gut  " : "  ROT  ") + was + (mess.isEmpty ? "" : "  [\(mess)]"))
}
func warte(_ s: Double) async { try? await Task.sleep(nanoseconds: UInt64(s * 1e9)) }

NSApplication.shared.setActivationPolicy(.prohibited)
let nur = (ProcessInfo.processInfo.environment["PRUEF_NUR"] ?? "").split(separator: ",").map(String.init)
Task { @MainActor in
    if nur == ["opfer"] { await schuelerOpfer() }
    let ab = Date()
    for (n, f) in schuelerTeile where nur.isEmpty || nur.contains(n) { await f() }
    print(String(format: "  --   Teil %@: %.1f s", nur.joined(separator: ","), Date().timeIntervalSince(ab)))
    exit(rot == 0 ? 0 : 1)
}
NSApp.run()
