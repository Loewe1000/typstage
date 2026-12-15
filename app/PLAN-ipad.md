# Plan: Typstage-Fernbedienung als iPad-App

Stand 2026-12-11. Grundlage: typstage 0.5.0, Mac-App `app` mit Weiche (`Sources/Remote.swift`).

## Ziel

Eine native iPad-App, die

1. die **Sprecheransicht** des gerade am Mac geöffneten Decks zeigt (Notizen, nächste Folie, Uhren, Stift),
2. mit dem **Mac-Pult** und der **Bühne** (Beamer/AirPlay) synchron bleibt – drei Ansichten, eine Folie,
3. **Apple Pencil** auf der Folie schreiben lässt (Finger blättern weiter per Wischen, Handballen malt nicht),
4. **Textfelder** auf Folien per Bildschirm- oder Hardwaretastatur beschreiben lässt,
5. alles, was sonst **nur per Taste** geht, als **Knopf** anbietet (Übersicht, Uhren, Schwarz, Einfrieren …),
6. den Mac **ohne Abtippen** findet und das Display wach hält.

## Architektur

```
            WebSocket (JSON, wie postMessage)
 iPad-App ───────────────┐
 (WKWebView,             │        Mac-App (Hub)
  Sprecheransicht)       ├──►  RemoteServer ──► Presentation.hub ──► Bühne (WKWebView)
                         │                              │
 weitere iPads ──────────┘                              └──► Mac-Pult (WKWebView)
```

- **Kein neues Protokoll.** Die iPad-App lädt dieselbe HTML wie Safari (`http://mac:8137/<token>/deck.html#speaker`).
  Die Weiche im Deck ersetzt `window.opener` durch einen MessagePort, dessen Nachrichten per WebSocket
  zum Mac gehen. Die native App ist eine Hülle: Verbindung, Knöpfe, Pencil-Schutz, Display wach.
- **Hub-Regeln (Mac):** Bühne → alle Pulte. Pult → Bühne. Zusätzlich Pult → andere Pulte für die Kanäle,
  die die Bühne nicht zurückmeldet: `gehe`, `tinte`, `tintestand`, `textbox`, `adaptiv`.
  Nicht weitergereicht: `hallo` (nur Bühne antwortet), `medien*`, `uhrziffer`, `klang`, `sicht`, `stunde`
  (Bühnenzustand – Schwarz, Einfrieren, Uhr – kommt jede Sekunde mit der Begrüßung zurück und gleicht
  damit alle Pulte an).
- **Knöpfe = Tasten.** Jeder Knopf löst im Pult das `keydown` aus, das die Taste auslösen würde
  (`document.dispatchEvent(new KeyboardEvent(...))`). So bleibt die Logik in typstage, auch Sonderfälle
  wie cue-Folien (Ziffern rufen dort Punkte auf statt die Uhr zu stellen).

## iPad-App

- **SwiftUI**, iPadOS 17+, Bundle `de.schule.typstage.remote`, Team `XPFXU55RW9` (automatisch signieren).
- **Kopplung:**
  1. Mac zeigt im iPad-Menü einen QR-Code (wie bisher). Die App scannt ihn (VisionKit
     `DataScannerViewController`) oder man fügt die Adresse ein (Simulator, kein Kamera).
  2. Die App ruft `/<token>/hub.json` ab → `{id, name}` und speichert `{id, token, host, port, name}`.
  3. Der Mac meldet seinen Server per **Bonjour** (`_typstage._tcp`, TXT `id=<zufall>`, *kein* Token).
     Ändert sich die IP, findet die App den Mac über die `id` wieder; sonst die gespeicherte Adresse.
- **Hauptansicht:** WKWebView vollflächig, darunter eine **Knopfleiste** (Gruppen mit Popovers):
  - **Folien:** ‹ › · Anfang · Ende · Übersicht (`o`)
  - **Raum:** Schwarz (`b`) · Einfrieren (`e`)
  - **Zeit:** Ziffernblock 1–9 (Pausenuhr in Minuten bzw. cue-Punkt) · Uhr aus (`0`) · Klassenuhr (`t`) ·
    Uhr auf Folie (`⇧T`) · −1/+1 min (`⇧←`/`⇧→`) · Zielzeit (`d`) · Zeit zurücksetzen (`r`)
  - **Medien:** Pause (`k`) · −10 s (`j`) · +10 s (`l`)
  - **Ansicht:** Notizen −/+ (`-`/`+`) · Hell/Dunkel (`⇧L`) · Ansicht anpassen (`,`) · Tastenleiste (`h`) · Hilfe (`?`)
  - Stift/Zeiger/Radierer, Farben, Rückgängig, Leeren hat die Sprecheransicht schon als Knöpfe – nicht doppeln.
  - Rechts: Verbindungsstatus + Menü (Neu laden, Mac wechseln/koppeln).
- **Pencil:** Script im Pult: Sobald ein `pointerType == "pen"` gesehen wurde, werden `pointerdown/move/up`
  mit `pointerType == "touch"` auf der Folie (`#ts-stage`) in der Capture-Phase verworfen. Wischen (Touch-Events)
  blättert weiter, der Handballen malt nicht. Umschalter in den Einstellungen („Finger zeichnen auch“).
- **Tastatur:** WKWebView leitet Hardwaretasten ans Pult (Pfeile, Ziffern …). Textfelder öffnen die
  Bildschirmtastatur. Keine nativen Tastenkürzel, die Tasten wegnehmen.
- **Sonst:** `isIdleTimerDisabled` während verbunden · `allowsInlineMediaPlayback` · Zoom/Callout/Textauswahl
  außerhalb von Eingabefeldern aus · bei beendetem Web-Prozess neu laden · Ausrichtung frei.
- **Mac-Server erkennt die App** am User-Agent (`TypstageRemote/1`) und lässt dann die schwebenden
  Web-Blätterknöpfe weg (die App hat eigene).

## Änderungen an der Mac-App

1. Bonjour-Anzeige des HTTP-Servers mit TXT `id`, `name`.
2. Route `/<token>/hub.json`.
3. Relay-Kanäle erweitern (s. o.), für Mac-Pult und iPads gleich.
4. User-Agent-Weiche für die Web-Knöpfe.
5. `Info.plist`: `NSBonjourServices` ist auf dem Mac nicht nötig; bleibt bei `NSLocalNetworkUsageDescription`.

## Test

- Mac-App lokal mit Deck starten, Server ein.
- iPad-Simulator: App bauen, Adresse einfügen (`http://127.0.0.1:8137/<token>/`), verbinden.
- Prüfen: Blättern (Knopf, Wischen) → Bühne & Mac-Pult folgen (Mac-Pult über zweiten Browser-Tab/
  Reload-Probe); Übersicht öffnen und Folie antippen; Pausenuhr 3 min starten → Bühne zeigt Uhr
  (Begrüßungsstand `uhr`); Schwarz; Textfeld (Deck `textfeld.typ`) tippen → Bühne zeigt Text;
  Stift (Simulator: Maus = touch; Pen-Pfad per synthetischem PointerEvent prüfen).

---

## Kritik am Plan (Runde 1)

| # | Schwere | Befund | Folge im Plan |
|---|---|---|---|
| 1 | grob | Token im Bonjour-TXT wäre im ganzen Schulnetz lesbar → jeder könnte steuern. | TXT nur `id`; Token kommt ausschließlich per QR/Einfügen. ✔ eingeplant |
| 2 | mittel | Zwei Pulte: Die Bühne meldet einen fremden Seitenwechsel nicht zurück; `textbox`/`adaptiv` vom iPad kämen nie im Mac-Pult an. | Relay-Liste erweitert. ✔ |
| 3 | mittel | `tintestand` eines Pults könnte die Tinte eines anderen mit altem Stand überschreiben. | Wird nur bei neuer Partnersitzung gesendet (selten, Bühne ist Quelle der Wahrheit, ihr `tintestand` geht an alle). Akzeptiert. |
| 4 | mittel | Synthetische Tasten: Handler könnte `e.code` lesen. | Geprüft: `e.code` wird in 0.5.0 nirgends zur Entscheidung genutzt (1 Fundstelle = Weitergabe). ✔ |
| 5 | mittel | Handballen auf dem Display zeichnet Striche. | Pen-Erkennung + Touch-Verwurf auf `#ts-stage`. Wischen bleibt (Touch-Events, nicht Pointer). ✔ |
| 6 | mittel | Simulator hat keine Kamera → Kopplung nicht testbar. | Einfügen der Adresse als gleichwertiger Weg. ✔ |
| 7 | mittel | Nach Hintergrund/Speicherdruck beendet iOS den Web-Prozess → weißer Bildschirm. | `webViewWebContentProcessDidTerminate` → neu laden. ✔ |
| 8 | mittel | Server ist aus, wenn am Mac nie der iPad-Knopf gedrückt wurde → App findet nichts. | App zeigt klaren Hinweis „Am Mac im Pult auf den iPad-Knopf tippen“. Server bleibt danach an (persistiert). ✔ |
| 9 | klein | ATS blockiert http/ws. | `NSAllowsLocalNetworking` + `NSAllowsArbitraryLoadsInWebContent`. ✔ |
| 10 | klein | Doppelte Blätterknöpfe (Web + nativ). | User-Agent-Weiche. ✔ |
| 11 | mittel | Gerät: „iPad-Schulz“ ist nicht mit Xcode gekoppelt → Installation aufs Gerät hier nicht möglich. | Simulator-Test; Gerät per Xcode „Run“ durch den Nutzer (Projekt fertig signierbar). Im Ergebnis klar sagen. |

## Kritik am Plan (Runde 2)

| # | Schwere | Befund | Folge |
|---|---|---|---|
| 12 | mittel | Fokus: Nach einem nativen Knopf liegt der Tastaturfokus evtl. nicht mehr im Pult → Hardwaretasten tot. | Knöpfe nehmen keinen First Responder; nach Popover-Schluss WebView wieder `becomeFirstResponder`. |
| 13 | mittel | Pencil-Erkennung „einmal Pen gesehen“ hält ewig; wer dann mit dem Finger zeichnen will, kann es nicht. | Umschalter in der Leiste (Stift-Symbol: „nur Pencil“/„auch Finger“), Standard „nur Pencil“ erst nach erstem Pen. |
| 14 | klein | Ziffern 1–9 bedeuten je nach Folie Uhr oder cue-Punkt. | Block heißt „Ziffer“, Untertitel erklärt beides. |

Keine groben oder mittleren Punkte offen → Umsetzung.

## Kritik der Umsetzung (2026-12-11)

Im iPad-Simulator gegen die laufende Mac-App geprüft: Koppeln, Blättern in beide Richtungen,
Übersicht, Schwarz, Textfeld tippen (Bildschirmtastatur), Fingertinte, Pausenuhr – jeweils am
Mac-Pult und an einem zweiten Pult nachgesehen. Dabei und durch eine unabhängige Code-Prüfung gefunden
und behoben:

| # | Schwere | Befund | Behebung |
|---|---------|--------|----------|
| 15 | mittel | Bildschirmtastatur staucht das Pult, Folie winzig | `.ignoresSafeArea(.keyboard)` |
| 16 | mittel | Hardwaretastatur erreicht das Pult nicht (WKWebView statt Inhaltsansicht fokussiert) | `WKContentView` zum Ersthelfer, auch nach Popovers |
| 17 | grob | Nach Wiederverbindung (gleiche Bühne) altes Pult; nächster Tipp schickt den Beamer zurück | erste Begrüßung prüfen: gleiche Sitzung → neu laden |
| 18 | mittel | Tote Leitung (Mac schläft) wird nicht bemerkt | Wächter: 4 s ohne Nachricht → Leitung neu |
| 19 | grob | WebSocket-Text landete roh in `evaluateJavaScript` (Skript-Einschleusung mit dem Schlüssel) | nur `{typstage:1, kanal}`-Objekte, neu serialisiert |
| 20 | mittel | Server lieferte den ganzen Deck-Ordner, Symlinks nicht aufgelöst | Symlinks auflösen, nur Medien-/Asset-Endungen, keine versteckten Dateien |
| 21 | mittel | `typstage://pair` konnte eine bestehende Kopplung still ersetzen | Link koppelt nur, solange nichts gekoppelt ist |
| 22 | mittel | Zweites offenes Deck sendete auch an die iPads | nur `remote.host` sendet |
| 23 | mittel | Erste Kopplung scheitert am Lokales-Netz-Dialog von iOS | bis ~25 s wiederholen |
| 24 | klein | Im Pencil-Modus schloss Fingertipp ein offenes Textfeld nicht; Hilfetext versprach Wischen | Sieb lässt bei offenem Feld durch; Text korrigiert |

Mac-Neustart mitten im Vortrag geprüft: das Pult behält seine Folie und gibt sie an die neue Bühne.
Die Wiederverbindungslogik zusätzlich isoliert (Node, nachgebauter WebSocket) geprüft.

Bekannt und hingenommen: jedes Pult zählt „Verstrichen“ selbst. Nicht prüfbar ohne Gerät: Apple
Pencil (Handballen-Sieb), Hardwaretastatur, Lokales-Netz-Dialog, QR-Scanner, Bonjour-Wiederfinden.

Keine groben oder mittleren Punkte offen.
