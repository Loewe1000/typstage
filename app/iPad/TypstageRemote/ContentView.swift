// Ablauf der App: ungekoppelt → Kopplung; gekoppelt → Mac suchen, Pult laden,
// Verbindung bewachen.

import SwiftUI

struct ContentView: View {
    @Environment(PairingStore.self) private var store
    var body: some View {
        Group {
            if store.macs.isEmpty { PairingView() } else { PultScreen() }
        }
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
    }
}

/// Wo die Verbindung gerade steht.
enum Lage: Equatable {
    case suche
    case keinePraesentation
    case unerreichbar
    case geladen
}

struct PultScreen: View {
    @Environment(PairingStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.isSceneCaptured) private var gespiegelt
    @State private var web = WebController()
    @State private var lage: Lage = .suche
    @State private var suchlauf = 0
    @State private var geladenSeit = Date()
    @State private var koppelt = false

    private var name: String { store.aktiv?.name ?? "Mac" }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                WebViewHost(controller: web)
                    .ignoresSafeArea(.container, edges: [.top, .horizontal])
                    .opacity(lage == .geladen ? 1 : 0)
                if lage != .geladen { Hinweis(lage: lage, namen: store.macs.map(\.name), erneut: neuVerbinden,
                                              koppeln: { koppelt = true }) }
            }
            ControlBar(web: web, bereit: lage == .geladen, onReconnect: neuVerbinden,
                       onWaehle: { store.waehle($0); neuVerbinden() },
                       onKoppeln: { koppelt = true })
        }
        .background(Color(red: 0.08, green: 0.1, blue: 0.13).ignoresSafeArea())
        // Die Bildschirmtastatur legt sich über die Leiste, statt das Pult zu stauchen:
        // die Folie mit dem Textfeld sitzt oben und bleibt groß.
        .ignoresSafeArea(.keyboard)
        .persistentSystemOverlays(.hidden)
        .sheet(isPresented: $koppelt) {
            PairingView(fertig: { koppelt = false; neuVerbinden() }, abbrechen: { koppelt = false })
                .preferredColorScheme(.dark)
        }
        .task(id: suchlauf) { await verbinden() }
        .task { await wachhund() }
        .onChange(of: scenePhase) { _, p in
            UIApplication.shared.isIdleTimerDisabled = (p == .active)
            if p == .active, !web.verbunden { neuVerbinden() }
        }
        .onChange(of: gespiegelt, initial: true) { _, an in web.gespiegelt = an }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func neuVerbinden() { suchlauf += 1 }

    /// Mac suchen und das Pult laden. Ohne offene Präsentation wird gewartet.
    private func verbinden() async {
        // Ein Pult, das schon dasteht, bleibt stehen: Darauf wird weitergeschrieben.
        if lage != .geladen, !web.istPult { lage = .suche }
        var runde = 0
        while !Task.isCancelled {
            // Die Suche im Netz dauert: erst melden, was sofort antwortet, dann ab und
            // zu auch nach Macs mit neuer Adresse sehen.
            let gefunden = await store.locate(bonjour: runde % 5 == 1)
            runde += 1
            guard !Task.isCancelled else { return }
            guard let info = gefunden else {
                if !web.istPult { lage = .unerreichbar }
                try? await Task.sleep(for: .seconds(4))
                continue
            }
            guard info.deck != nil else {
                lage = .keinePraesentation
                try? await Task.sleep(for: .seconds(2))
                continue
            }
            if let u = store.aktiv?.entryURL, web.istPult, web.geladeneURL?.path == u.path {
                // Dasselbe Pult: Es verbindet sich selbst und reicht nach, was der Mac nicht
                // hat. Neu geladen wird erst, wenn das nicht gelingt.
                lage = .geladen
                web.wecke(u, leitung: info.ws)
                let bis = Date().addingTimeInterval(10)
                while !web.verbunden, Date() < bis, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(300)) }
                if !web.verbunden, !Task.isCancelled { web.laden(u); geladenSeit = Date() }
            } else if let u = store.aktiv?.entryURL {
                // Gleiche Adresse und Seite verbunden: nichts neu laden (Tinte, Notizen bleiben).
                if !(web.verbunden && web.geladeneURL == u) { web.laden(u); geladenSeit = Date() }
            }
            lage = .geladen
            return
        }
    }

    /// Steht die Verbindung länger nicht, wird neu gesucht – etwa wenn der Mac eine
    /// neue Adresse hat oder Typstage dort neu gestartet wurde.
    private func wachhund() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(3))
            // Nicht `scenePhase`: in einer laufenden Task bleibt die Umgebung auf dem Stand
            // vom Start stehen, und da ist die App noch nicht aktiv.
            guard lage == .geladen, UIApplication.shared.applicationState == .active,
                  !web.verbunden else { continue }
            // Dem ersten Laden Zeit lassen: gezählt wird ab dem letzten Laden oder Verbinden.
            let bezug = max(web.zuletztVerbunden, geladenSeit)
            if Date().timeIntervalSince(bezug) > 8 { neuVerbinden() }
        }
    }
}

private struct Hinweis: View {
    let lage: Lage
    let namen: [String]
    let erneut: () -> Void
    let koppeln: () -> Void

    private var mehrere: Bool { namen.count > 1 }
    private var wer: String { namen.map { "„\($0)“" }.formatted(.list(type: .or).locale(Locale(identifier: "de"))) }

    var body: some View {
        VStack(spacing: 16) {
            switch lage {
            case .suche:
                ProgressView().controlSize(.large)
                Text("Suche \(wer) …").font(.title3)
            case .keinePraesentation:
                Image(systemName: "rectangle.on.rectangle.slash").font(.system(size: 44))
                Text(mehrere ? "Auf keinem Mac ist eine Präsentation geöffnet" : "Am Mac ist keine Präsentation geöffnet").font(.title3.weight(.semibold))
                Text("Sobald du in Typstage eine Präsentation öffnest, erscheint hier das Pult.")
                    .foregroundStyle(.secondary)
            case .unerreichbar:
                Image(systemName: "wifi.exclamationmark").font(.system(size: 44))
                Text(mehrere ? "Kein Mac ist erreichbar" : "\(wer) ist nicht erreichbar").font(.title3.weight(.semibold))
                Text("Ist Typstage am Mac geöffnet und die Fernbedienung eingeschaltet (iPad-Knopf im Pult)? iPad und Mac müssen im selben WLAN sein.")
                    .foregroundStyle(.secondary)
                HStack {
                    Button("Erneut versuchen", action: erneut).buttonStyle(.borderedProminent)
                    Button("Mac koppeln", action: koppeln).buttonStyle(.bordered)
                }
            case .geladen:
                EmptyView()
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: 460)
        .padding(32)
    }
}
