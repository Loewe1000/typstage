// Selbst aktualisieren aus den GitHub-Releases.
//
// Beim Start und danach einmal am Tag wird nach einem neueren Release
// `typstage-app-v…` gesehen. Ist eins da, wird es im Hintergrund geladen, geprüft
// und bereitgelegt. Eingesetzt wird es erst beim Beenden, nie während eines
// Vortrags. Ohne Netz passiert nichts.
//
// Vertraut wird nicht dem Server, sondern der Signatur: eingesetzt wird nur eine
// App mit derselben Kennung vom selben Entwicklerteam wie die laufende. Lokale
// Builds (ad hoc signiert) haben kein Team und aktualisieren sich darum nicht.

import AppKit
import Security

func versionIstNeuer(_ a: String, als b: String) -> Bool {
    a.compare(b, options: .numeric) == .orderedDescending
}

final class Updater {
    static let releases = URL(string:
        "https://api.github.com/repos/Loewe1000/typstage/releases?per_page=30")!
    static let tagPrefix = "typstage-app-v"
    static let assetName = "Typstage.zip"

    enum Problem: LocalizedError {
        case lokalerBuild, ort, antwort, archiv, signatur
        var errorDescription: String? {
            switch self {
            case .lokalerBuild: "Dies ist ein selbst gebauter Stand. Updates gibt es nur für die App aus den GitHub-Releases."
            case .ort: "Typstage kann sich an diesem Ort nicht ersetzen. Bitte die App in den Ordner „Programme“ ziehen und von dort öffnen."
            case .antwort: "GitHub hat nicht wie erwartet geantwortet. Bitte später noch einmal versuchen."
            case .archiv: "Das geladene Update ließ sich nicht entpacken."
            case .signatur: "Das geladene Update trägt nicht die erwartete Signatur und wurde verworfen."
            }
        }
    }

    enum Ergebnis { case aktuell, bereit(String) }

    /// Version, die beim Beenden eingesetzt wird.
    private(set) var bereit: String? { didSet { onChange?() } }
    var onChange: (() -> Void)?

    private var laeuft = false
    private var timer: Timer?
    private let app = Bundle.main.bundleURL
    private let ablage: URL
    private var kandidat: URL { ablage.appendingPathComponent("Typstage.app") }

    var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    init() {
        ablage = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Typstage/Update", isDirectory: true)
    }

    func start() {
        guard Self.eigenesTeam != nil else { return }
        // Ein Update vom letzten Mal, das nicht mehr eingesetzt wurde (Absturz, Ausschalten).
        if let v = geprueft(kandidat) { bereit = v }
        Task { @MainActor in _ = try? await self.suchen() }
        timer = Timer.scheduledTimer(withTimeInterval: 24 * 3600, repeats: true) { [weak self] _ in
            Task { @MainActor in _ = try? await self?.suchen() }
        }
    }

    // MARK: Suchen und laden

    private struct Release: Decodable {
        struct Asset: Decodable { let name: String; let browser_download_url: URL }
        let tag_name: String
        let draft: Bool
        let prerelease: Bool
        let assets: [Asset]
    }

    @MainActor
    func suchen() async throws -> Ergebnis {
        guard Self.eigenesTeam != nil else { throw Problem.lokalerBuild }
        guard ersetzbar else { throw Problem.ort }
        // Läuft schon eine Suche (die vom Start), auf sie warten.
        while laeuft { try await Task.sleep(nanoseconds: 200_000_000) }
        laeuft = true
        defer { laeuft = false }

        var req = URLRequest(url: Self.releases, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200,
              let liste = try? JSONDecoder().decode([Release].self, from: data) else { throw Problem.antwort }

        let neueste = liste
            .filter { !$0.draft && !$0.prerelease && $0.tag_name.hasPrefix(Self.tagPrefix) }
            .compactMap { r -> (String, URL)? in
                guard let a = r.assets.first(where: { $0.name == Self.assetName }) else { return nil }
                return (String(r.tag_name.dropFirst(Self.tagPrefix.count)), a.browser_download_url)
            }
            .max { versionIstNeuer($1.0, als: $0.0) }
        guard let (v, url) = neueste, versionIstNeuer(v, als: bereit ?? version) else {
            if let b = bereit { return .bereit(b) }
            return .aktuell
        }

        let (zip, r2) = try await URLSession.shared.download(from: url)
        defer { try? FileManager.default.removeItem(at: zip) }
        guard (r2 as? HTTPURLResponse)?.statusCode == 200 else { throw Problem.antwort }
        bereit = try await Task.detached { [self] in try bereitlegen(zip) }.value
        return .bereit(bereit!)
    }

    /// Entpackt, prüft und legt das Update ab. Gibt seine Version zurück.
    private func bereitlegen(_ zip: URL) throws -> String {
        let fm = FileManager.default
        let neu = ablage.appendingPathComponent("neu", isDirectory: true)
        try? fm.removeItem(at: neu)
        try fm.createDirectory(at: neu, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: neu) }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        p.arguments = ["-x", "-k", zip.path, neu.path]
        try p.run()
        p.waitUntilExit()
        guard p.terminationStatus == 0 else { throw Problem.archiv }
        let geladen = neu.appendingPathComponent("Typstage.app")
        guard let v = geprueft(geladen) else { throw Problem.signatur }
        try? fm.removeItem(at: kandidat)
        try fm.moveItem(at: geladen, to: kandidat)
        return v
    }

    // MARK: Prüfen

    /// Das Team, das die laufende App signiert hat; nil bei lokalen Builds.
    static let eigenesTeam: String? = {
        var code: SecCode?, stat: SecStaticCode?, info: CFDictionary?
        guard SecCodeCopySelf([], &code) == errSecSuccess, let code,
              SecCodeCopyStaticCode(code, [], &stat) == errSecSuccess, let stat,
              SecCodeCopySigningInformation(stat, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess
        else { return nil }
        return (info as? [String: Any])?[kSecCodeInfoTeamIdentifier as String] as? String
    }()

    /// Version der App unter `url`, wenn sie echt und neuer als die laufende ist.
    private func geprueft(_ url: URL) -> String? {
        guard let team = Self.eigenesTeam, let id = Bundle.main.bundleIdentifier,
              FileManager.default.fileExists(atPath: url.path) else { return nil }
        var code: SecStaticCode?, regel: SecRequirement?
        let text = "anchor apple generic and identifier \"\(id)\" and certificate leaf[subject.OU] = \"\(team)\""
        let flags = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSStrictValidate)
        guard SecRequirementCreateWithString(text as CFString, [], &regel) == errSecSuccess,
              SecStaticCodeCreateWithPath(url as CFURL, [], &code) == errSecSuccess, let code,
              SecStaticCodeCheckValidity(code, flags, regel) == errSecSuccess,
              // Die Plist direkt lesen: `Bundle` merkt sich den Stand je Pfad.
              let pl = NSDictionary(contentsOf: url.appendingPathComponent("Contents/Info.plist")),
              let v = pl["CFBundleShortVersionString"] as? String,
              versionIstNeuer(v, als: version) else { return nil }
        return v
    }

    /// Aus „Downloads“ gestartet läuft die App aus einem schreibgeschützten
    /// Schattenordner (App Translocation); dort lässt sie sich nicht ersetzen.
    private var ersetzbar: Bool {
        !app.path.contains("/AppTranslocation/")
            && FileManager.default.isWritableFile(atPath: app.deletingLastPathComponent().path)
            && FileManager.default.isWritableFile(atPath: app.path)
    }

    // MARK: Einsetzen

    /// Beim Beenden: die laufende App durch das geprüfte Update ersetzen.
    @discardableResult
    func einsetzen() -> Bool {
        guard bereit != nil, ersetzbar, geprueft(kandidat) != nil else { return false }
        do {
            _ = try FileManager.default.replaceItemAt(app, withItemAt: kandidat)
            return true
        } catch {
            NSLog("Typstage-Update: %@", error.localizedDescription)
            return false
        }
    }

    /// Beenden (dabei wird eingesetzt) und danach wieder öffnen.
    func neuStarten() {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", "while kill -0 \"$1\" 2>/dev/null; do sleep 0.2; done; open \"$2\"",
                       "sh", String(ProcessInfo.processInfo.processIdentifier), app.path]
        try? p.run()
        NSApp.terminate(nil)
    }
}
