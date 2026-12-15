// Erste Kopplung: QR-Code vom Mac scannen oder die Adresse einfügen.

import SwiftUI
import VisionKit

struct PairingView: View {
    /// Nur als Blatt über dem Pult (weiterer Mac): nach dem Koppeln bzw. beim Abbrechen.
    var fertig: (() -> Void)?
    var abbrechen: (() -> Void)?
    @Environment(PairingStore.self) private var store
    @State private var adresse = ""
    @State private var fehler: String?
    @State private var arbeitet = false
    @State private var scannt = false

    private var kannScannen: Bool {
        DataScannerViewController.isSupported && DataScannerViewController.isAvailable
    }

    var body: some View {
        VStack(spacing: 28) {
            VStack(spacing: 10) {
                Text("Typstage").font(.system(size: 44, weight: .bold))
                Text("Fernbedienung für Präsentationen am Mac").font(.title3).foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 14) {
                Schritt(n: 1, text: "Am Mac in Typstage eine Präsentation öffnen.")
                Schritt(n: 2, text: "Im Pult oben rechts auf den iPad-Knopf tippen – dort erscheint ein QR-Code.")
                Schritt(n: 3, text: "Den Code hier scannen. Danach findet das iPad den Mac von selbst.")
            }
            .frame(maxWidth: 520, alignment: .leading)

            if kannScannen {
                Button {
                    scannt = true
                } label: {
                    Label("QR-Code scannen", systemImage: "qrcode.viewfinder")
                        .font(.title3.weight(.semibold)).frame(maxWidth: 360).padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }

            VStack(spacing: 10) {
                Text(kannScannen ? "Oder die Adresse aus dem Mac-Menü einfügen:" : "Adresse aus dem Mac-Menü einfügen:")
                    .font(.callout).foregroundStyle(.secondary)
                HStack {
                    TextField("http://192.168.1.20:8137/…/", text: $adresse)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .onSubmit { koppeln(adresse) }
                    Button("Verbinden") { koppeln(adresse) }
                        .buttonStyle(.bordered)
                        .disabled(adresse.isEmpty || arbeitet)
                }
                .frame(maxWidth: 520)
            }

            if arbeitet { ProgressView() }
            if let fehler {
                Text(fehler).foregroundStyle(.red).multilineTextAlignment(.center).frame(maxWidth: 520)
            }
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.08, green: 0.1, blue: 0.13).ignoresSafeArea())
        .overlay(alignment: .topLeading) {
            if let abbrechen { Button("Abbrechen", action: abbrechen).padding(20) }
        }
        .sheet(isPresented: $scannt) {
            ScannerSheet { text in
                scannt = false
                koppeln(text)
            }
        }
    }

    private func koppeln(_ text: String) {
        guard !arbeitet else { return }
        fehler = nil
        arbeitet = true
        Task {
            do { try await store.pair(with: text); fertig?() }
            catch { fehler = error.localizedDescription }
            arbeitet = false
        }
    }
}

private struct Schritt: View {
    let n: Int
    let text: String
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(n)").font(.headline).foregroundStyle(.white)
                .frame(width: 28, height: 28).background(Circle().fill(Color.accentColor))
            Text(text).font(.body)
        }
    }
}

/// Der QR-Scanner (VisionKit) in einem Blatt.
private struct ScannerSheet: View {
    let gefunden: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            QRScanner(gefunden: gefunden)
                .ignoresSafeArea()
                .navigationTitle("QR-Code vom Mac")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } } }
        }
    }
}

private struct QRScanner: UIViewControllerRepresentable {
    let gefunden: (String) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let vc = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.qr])],
                                           qualityLevel: .balanced, isHighlightingEnabled: true)
        vc.delegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ vc: DataScannerViewController, context: Context) {
        if !vc.isScanning { try? vc.startScanning() }
    }

    func makeCoordinator() -> Coordinator { Coordinator(gefunden: gefunden) }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let gefunden: (String) -> Void
        private var fertig = false
        init(gefunden: @escaping (String) -> Void) { self.gefunden = gefunden }

        func dataScanner(_ s: DataScannerViewController, didAdd items: [RecognizedItem],
                         allItems: [RecognizedItem]) {
            guard !fertig else { return }
            for case .barcode(let b) in items {
                if let text = b.payloadStringValue, PairingStore.parse(text) != nil {
                    fertig = true
                    s.stopScanning()
                    gefunden(text)
                    return
                }
            }
        }
    }
}
