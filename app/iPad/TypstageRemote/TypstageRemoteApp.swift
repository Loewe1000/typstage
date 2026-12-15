// Typstage-Fernbedienung fürs iPad.
//
// Zeigt die Sprecheransicht der Präsentation, die gerade in Typstage am Mac läuft,
// und hält sie mit dem Mac-Pult und dem Beamer in Gleichschritt. Siehe PLAN-ipad.md.

import SwiftUI

@main
struct TypstageRemoteApp: App {
    @State private var store = PairingStore()

    var body: some Scene {
        WindowGroup {
            ContentView().environment(store)
                .onOpenURL { url in
                    // typstage://pair?url=http://host:port/token/
                    guard url.host == "pair",
                          let c = URLComponents(url: url, resolvingAgainstBaseURL: false),
                          let ziel = c.queryItems?.first(where: { $0.name == "url" })?.value else { return }
                    // Ein Link darf nur koppeln, solange noch kein Mac gekoppelt ist –
                    // sonst könnte jede Webseite die Fernbedienung umleiten. Umkoppeln
                    // geht bewusst über „Anderen Mac koppeln …“.
                    guard store.macs.isEmpty else { return }
                    Task { try? await store.pair(with: ziel) }
                }
        }
    }
}
