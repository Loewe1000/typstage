// Die Knopfleiste unter der Sprecheransicht.
//
// Alles, was im Pult sonst nur eine Taste hat. Stift, Zeiger, Radierer, Farben,
// Rückgängig und Leeren hat die Sprecheransicht schon als Knöpfe; die stehen
// hier nicht noch einmal. Die großen Pfeile sitzen außen, unter den Daumen.

import SwiftUI

struct ControlBar: View {
    let web: WebController
    /// Ein Pult ist geladen; sonst geht nur das Mac-Menü.
    let bereit: Bool
    let onReconnect: () -> Void
    let onWaehle: (String) -> Void
    let onKoppeln: () -> Void

    @Environment(PairingStore.self) private var store
    private var macName: String { store.aktiv?.name ?? "Mac" }

    @State private var zeitOffen = false
    @State private var medienOffen = false
    @State private var ansichtOffen = false
    @State private var stiftOffen = false

    var body: some View {
        HStack(spacing: 10) {
            PfeilKnopf(symbol: "chevron.left", titel: "Zurück") { web.taste("ArrowLeft") }
                .disabled(!bereit).opacity(bereit ? 1 : 0.35)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    Group {
                        Werkzeug("square.grid.3x3", "Übersicht") { web.taste("o") }
                        Werkzeug("backward.end", "Anfang") { web.taste("Home") }
                        Werkzeug("forward.end", "Ende") { web.taste("End") }
                        Trenner()
                        Werkzeug("rectangle.fill", "Schwarz", aktiv: web.schwarz) { web.taste("b") }
                        Werkzeug("snowflake", "Einfrieren", aktiv: web.frost) { web.taste("e") }
                        Trenner()
                        Werkzeug("timer", "Zeit") { zeitOffen = true }
                            .popover(isPresented: $zeitOffen) { ZeitPanel(web: web) }
                        Werkzeug("play.rectangle", "Medien") { medienOffen = true }
                            .popover(isPresented: $medienOffen) { MedienPanel(web: web) }
                        Werkzeug("rectangle.split.3x1", "Ansicht") { ansichtOffen = true }
                            .popover(isPresented: $ansichtOffen) { AnsichtPanel(web: web) }
                        Werkzeug(web.stiftModus == .auchFinger ? "hand.draw" : "applepencil.tip", "Stift") {
                            stiftOffen = true
                        }
                        .popover(isPresented: $stiftOffen) { StiftPanel(web: web) }
                        Trenner()
                    }
                    .disabled(!bereit).opacity(bereit ? 1 : 0.35)
                    Menu {
                        Section(web.verbunden ? "Verbunden mit „\(macName)“" : "Keine Verbindung zu „\(macName)“") {
                            Button("Neu verbinden", systemImage: "arrow.clockwise", action: onReconnect)
                        }
                        if store.macs.count > 1 {
                            // Von selbst gewinnt der Mac mit offener Präsentation;
                            // die Wahl zählt, wenn beide eine offen haben.
                            Picker("Mac", selection: Binding(get: { store.aktiv?.id ?? "" }, set: onWaehle)) {
                                ForEach(store.macs) { Text($0.name).tag($0.id) }
                            }
                        }
                        Section {
                            Button("Mac hinzufügen …", systemImage: "qrcode.viewfinder", action: onKoppeln)
                            Menu("Mac entfernen", systemImage: "trash") {
                                ForEach(store.macs) { m in
                                    Button(m.name, role: .destructive) { store.entferne(m.id); onReconnect() }
                                }
                            }
                        }
                    } label: {
                        VStack(spacing: 3) {
                            ZStack(alignment: .topTrailing) {
                                Image(systemName: "laptopcomputer").font(.system(size: 20))
                                Circle().fill(web.verbunden ? Color.green : Color.red)
                                    .frame(width: 9, height: 9).offset(x: 4, y: -2)
                            }
                            .frame(height: 24)
                            Text("Mac").font(.system(size: 10, weight: .medium))
                        }
                        .frame(minWidth: 58, minHeight: 50)
                        .foregroundStyle(.white.opacity(0.85))
                    }
                }
                .padding(.horizontal, 4)
            }
            .scrollBounceBehavior(.basedOnSize)

            PfeilKnopf(symbol: "chevron.right", titel: "Weiter") { web.taste("ArrowRight") }
                .disabled(!bereit).opacity(bereit ? 1 : 0.35)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color(red: 0.07, green: 0.09, blue: 0.12))
        // Nach einem Popover die Hardwaretastatur wieder ins Pult lenken.
        .onChange(of: zeitOffen || medienOffen || ansichtOffen || stiftOffen) { _, offen in
            if !offen { web.fokus() }
        }
    }
}

// MARK: - Bausteine

private struct PfeilKnopf: View {
    let symbol: String
    let titel: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 26, weight: .bold))
                .frame(width: 92, height: 56)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.accentColor))
                .foregroundStyle(.white)
        }
        .buttonStyle(Gedrueckt())
        .accessibilityLabel(titel)
    }
}

struct Werkzeug: View {
    let symbol: String
    let titel: String
    var aktiv = false
    let action: () -> Void
    init(_ symbol: String, _ titel: String, aktiv: Bool = false, action: @escaping () -> Void) {
        self.symbol = symbol; self.titel = titel; self.aktiv = aktiv; self.action = action
    }
    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: symbol).font(.system(size: 20)).frame(height: 24)
                Text(titel).font(.system(size: 10, weight: .medium)).lineLimit(1)
            }
            .frame(minWidth: 58, minHeight: 50)
            .padding(.horizontal, 2)
            .background(RoundedRectangle(cornerRadius: 10).fill(aktiv ? Color.accentColor : .clear))
            .foregroundStyle(aktiv ? .white : .white.opacity(0.85))
        }
        .buttonStyle(Gedrueckt())
    }
}

private struct Trenner: View {
    var body: some View {
        Rectangle().fill(.white.opacity(0.15)).frame(width: 1, height: 34).padding(.horizontal, 4)
    }
}

struct Gedrueckt: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
            .animation(.spring(duration: 0.18), value: configuration.isPressed)
    }
}

/// Ein Knopf in den Popovers: Symbol, Text, Taste.
private struct Zeile: View {
    let symbol: String
    let titel: String
    let taste: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: symbol).frame(width: 26)
                Text(titel)
                Spacer()
                Text(taste).font(.caption.monospaced()).foregroundStyle(.secondary)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: 4).stroke(.secondary.opacity(0.5)))
            }
            .contentShape(Rectangle())
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Popovers

private struct ZeitPanel: View {
    let web: WebController
    private let spalten = Array(repeating: GridItem(.fixed(64), spacing: 10), count: 3)
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Pausenuhr").font(.headline)
            Text("Ziffer = Minuten auf dem Beamer. Auf Folien mit Aufrufpunkten (cue) ruft die Ziffer stattdessen den Punkt auf.")
                .font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            LazyVGrid(columns: spalten, spacing: 10) {
                ForEach(1...9, id: \.self) { n in
                    Button("\(n)") { web.taste("\(n)") }
                        .font(.title2.weight(.semibold))
                        .frame(width: 64, height: 50)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.accentColor.opacity(0.15)))
                        .buttonStyle(Gedrueckt())
                }
            }
            .frame(maxWidth: .infinity)
            Divider()
            Zeile(symbol: "xmark.circle", titel: "Uhr aus", taste: "0") { web.taste("0") }
            Zeile(symbol: "minus.circle", titel: "Eine Minute weniger", taste: "⇧←") { web.taste("ArrowLeft", shift: true) }
            Zeile(symbol: "plus.circle", titel: "Eine Minute mehr", taste: "⇧→") { web.taste("ArrowRight", shift: true) }
            Zeile(symbol: "clock", titel: "Klassenuhr", taste: "t") { web.taste("t") }
            Zeile(symbol: "pin", titel: "Uhr auf der Folie", taste: "⇧T") { web.taste("T", shift: true) }
            Divider()
            Zeile(symbol: "target", titel: "Zielzeit eingeben", taste: "d") { web.taste("d") }
            Zeile(symbol: "arrow.counterclockwise", titel: "Vortragszeit zurücksetzen", taste: "r") { web.taste("r") }
        }
        .padding(18)
        .frame(width: 320)
    }
}

private struct MedienPanel: View {
    let web: WebController
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Video und Ton auf dem Beamer").font(.headline).padding(.bottom, 6)
            Zeile(symbol: "playpause", titel: "Abspielen / Pause", taste: "k") { web.taste("k") }
            Zeile(symbol: "gobackward.10", titel: "10 s zurück", taste: "j") { web.taste("j") }
            Zeile(symbol: "goforward.10", titel: "10 s vor", taste: "l") { web.taste("l") }
        }
        .padding(18)
        .frame(width: 300)
    }
}

private struct AnsichtPanel: View {
    let web: WebController
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Ansicht des Pults").font(.headline).padding(.bottom, 6)
            Zeile(symbol: "textformat.size.smaller", titel: "Notizen kleiner", taste: "−") { web.taste("-") }
            Zeile(symbol: "textformat.size.larger", titel: "Notizen größer", taste: "+") { web.taste("+") }
            Zeile(symbol: "circle.lefthalf.filled", titel: "Hell / Dunkel", taste: "⇧L") { web.taste("L", shift: true) }
            Zeile(symbol: "slider.horizontal.3", titel: "Ansicht anpassen …", taste: ",") { web.taste(",") }
            Zeile(symbol: "keyboard", titel: "Tastenleiste zeigen", taste: "h") { web.taste("h") }
            Zeile(symbol: "questionmark.circle", titel: "Alle Tasten", taste: "?") { web.taste("?") }
            Divider().padding(.vertical, 4)
            Zeile(symbol: "arrow.clockwise", titel: "Pult neu laden", taste: "") { web.neuLaden() }
        }
        .padding(18)
        .frame(width: 320)
    }
}

private struct StiftPanel: View {
    @Bindable var web: WebController
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Wer auf der Folie zeichnet").font(.headline)
            Picker("Stift", selection: $web.stiftModus) {
                ForEach(StiftModus.allCases) { Text($0.titel).tag($0) }
            }
            .pickerStyle(.inline)
            .labelsHidden()
            Text(web.stiftModus.erklaerung).font(.footnote).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text("Stift, Zeiger, Radierer, Farben, Rückgängig und Leeren sitzen in der Werkzeugleiste des Pults.")
                .font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(width: 320)
    }
}
