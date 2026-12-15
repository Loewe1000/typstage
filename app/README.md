# Typstage – Präsentations-App für macOS

Eine schlanke App zum Vortragen von typstage-HTML (`typst compile deck.typ deck.html --format html --features html`):
kein Browser-Rahmen, keine Adressleiste.

## Laden

[Typstage.zip](https://github.com/Loewe1000/typstage/releases/latest/download/Typstage.zip) laden,
entpacken, **Typstage** in den Ordner „Programme“ ziehen und von dort öffnen (ab macOS 14, Apple- und
Intel-Macs). Danach hält sich die App selbst aktuell: Sie sieht beim Start und einmal am Tag nach, lädt
eine neue Version im Hintergrund und setzt sie beim Beenden ein, nie während eines Vortrags.
*Typstage → Nach Updates suchen …* fragt sofort nach.

Wie die Versionen entstehen und was dafür einzurichten ist, steht in [VERTEILUNG.md](VERTEILUNG.md).

## Selbst bauen

```
./build.sh            # → build/Typstage.app
./build.sh --install  # zusätzlich nach /Applications kopieren
```

Braucht nur die Command Line Tools (swiftc) und typst, kein Xcode-Projekt. Ein selbst gebauter Stand
aktualisiert sich nicht.

## Benutzen

1. `.html` ins Startfenster ziehen (oder aufs Dock-Symbol, oder klicken zum Auswählen).
2. Es öffnet sich nur das **Moderatorenfenster** (typstage-Sprecheransicht: Notizen, nächste Folie, Uhr, Stift).
   Die Präsentation selbst hat auf dem Mac kein Fenster – sie läuft verborgen mit und erscheint nur
   auf dem AirPlay-Bildschirm (wie Keynote auf dem iPad).
3. **AirPlay-Knopf** (oben rechts): Bildschirm wählen, auf dem das Publikum randlos im Vollbild läuft.
   „AirPlay-Bildschirm verbinden …“ öffnet die Bildschirm-Einstellungen mit dem „+“-Menü für AirPlay-Ziele.
   Im Kontrollzentrum unter *Bildschirmsynchronisierung* das Apple TV wählen und **„Für das erweiterte Display nutzen“**
   einstellen (nicht spiegeln, sonst sieht der Saal das Pult).
4. Sobald ein neuer Bildschirm auftaucht, wandert die Präsentation automatisch dorthin; wird er getrennt,
   wird sie wieder verborgen. Während der Präsentation geht der Bildschirm nicht in den Ruhezustand.
5. **Ansicht-Knopf** (Toolbar, neben AirPlay) und Menü **Darstellung**: was das Pult zeigt.
   - **Voll** (⌘1), **Unterricht** (⌘2), **Schlank** (⌘3): die drei Voreinstellungen der Sprecheransicht;
     das Häkchen steht an der aktiven (bei einer eigenen Auswahl an keiner).
   - **Anpassen …** öffnet im Pult das Einstellungsblatt (dasselbe wie die Taste `,`): einzelne Module
     wie nächste Folie, Notizen, Uhren, Werkzeuge an- und ausschalten.
   - **Zurücksetzen** setzt Ansicht, Licht, Aufteilung und Notizgröße auf die Vorgabe des Decks zurück
     (die Zieldauern der Decks bleiben).

   Die Menüleisten-Befehle wirken auf die Präsentation des vorderen Fensters; sind mehrere offen und
   keines davon vorn, sind sie ausgegraut. Die Auswahl merkt sich das Deck selbst (localStorage der
   WebView): in der App gilt sie für alle Decks gemeinsam, aber nicht zugleich in Safari oder anderen
   Browsern. Ältere Decks ohne `typstage.pult` lassen die Einträge ausgegraut.

## iPad als Fernbedienung

Im Moderatorenfenster auf den **iPad-Knopf** klicken: Die App startet einen kleinen Server im lokalen Netz
und zeigt einen QR-Code. Mit der iPad-Kamera scannen, in Safari öffnen – das iPad bekommt die volle
Sprecheransicht des Decks (Notizen, nächste Folie, Uhr, Stift/Apple Pencil) und zwei große Blätterknöpfe
unten rechts.

- Mac und iPad müssen im selben Netz sein. Beim ersten Mal fragt macOS evtl., ob Typstage eingehende
  Verbindungen / das lokale Netzwerk nutzen darf – erlauben.
- Die Adresse bleibt gleich (fester Port 8137, fester Schlüssel). In Safari „Zum Home-Bildschirm“ – dann
  läuft die Fernbedienung ohne Safari-Leisten und findet beim nächsten Vortrag das gerade geöffnete Deck.
- Der Server bleibt eingeschaltet, bis man im iPad-Menü „Fernbedienung ausschalten“ wählt (auch über einen
  Neustart der App). Ohne den Schlüssel in der Adresse liefert er nichts aus.
- Mehrere Pulte (Mac und iPad, auch zwei iPads) bleiben auf derselben Folie.
- Die Auto-Sperre des iPads sollte während des Vortrags aus sein (Safari darf das Display über http nicht
  wach halten).

## iPad-App (Typstage Remote)

Die eigene iPad-App in `iPad/` kann mehr als Safari: Knöpfe für alles, was im Pult sonst nur per Taste
geht, Handballen-Schutz beim Zeichnen mit dem Apple Pencil, das Display bleibt wach, und sie findet den
Mac von selbst wieder (Bonjour), wenn er eine neue Adresse bekommen hat.

**Installieren:** über TestFlight (siehe [VERTEILUNG.md](VERTEILUNG.md)); neue Versionen kommen von selbst.

Oder direkt aus Xcode (iPad per Kabel am Mac, Entwicklermodus am iPad an). Mit einem kostenlosen
Apple-Konto läuft die App dann nur 7 Tage, danach muss man sie neu aufspielen:

1. `iPad/TypstageRemote.xcodeproj` in Xcode öffnen.
2. Oben das iPad als Ziel wählen, ▶︎ drücken. Signiert wird mit dem eigenen Team (automatisch).

**Koppeln:** In der Mac-App ein Deck öffnen, im Pult auf den iPad-Knopf klicken. In der iPad-App
„QR-Code scannen“ (oder die Adresse einfügen). Das passiert einmal je Mac; danach verbindet sich die App
beim Öffnen selbst. Einen weiteren Mac nimmst du über *Mac → Mac hinzufügen …* auf. Gezeigt wird immer
der Mac, auf dem gerade eine Präsentation offen ist; haben mehrere eine offen, wählst du im Mac-Menü.
Auf einem iPad ohne gekoppelten Mac koppelt auch ein Link `typstage://pair?url=http://…`.

**Bedienen:** Die volle Sprecheransicht, darunter eine Leiste:

- ‹ › blättern (auch mit den Pfeiltasten einer Tastatur)
- Übersicht, Anfang, Ende · Schwarz, Einfrieren (leuchten, wenn aktiv)
- Zeit: Pausenuhr 1–9 Minuten, Uhr aus, ±1 Minute, Klassenuhr, Uhr auf der Folie, Zielzeit, Zeit zurücksetzen
- Medien: Abspielen/Pause, ±10 s · Ansicht: Notizen kleiner/größer, Hell/Dunkel, Ansicht anpassen, Tastenleiste, alle Tasten
- Stift: wer zeichnet – *Automatisch* (nach dem ersten Pencil-Strich nur noch der Pencil),
  *Nur Pencil* oder *Finger auch*. Stift, Zeiger, Radierer, Farben, Rückgängig, Leeren sitzen in der Pult-Werkzeugleiste.
- Mac: Verbindungspunkt (grün/rot), neu verbinden, Mac wählen, hinzufügen, entfernen.

Textfelder auf Folien antippen und tippen (Bildschirm- oder Hardwaretastatur); der Text erscheint
sofort am Mac-Pult und auf dem Beamer.

## Wie es funktioniert

Die App lädt den Vortrag zweimal: als Bühne und mit `#speaker` als Pult. typstage koppelt die beiden
eigentlich über `window.opener.postMessage`. Eine kleine Weiche (`Sources/Remote.swift`) gibt jeder
Ansicht statt des Gegenfensters einen MessagePort, dessen Nachrichten an die App gehen – aus den
WebViews per Script-Message-Handler, vom iPad per WebSocket. Die App verteilt sie: Bühne → alle Pulte,
Pult → Bühne (Seitenwechsel und Tinte auch an die anderen Pulte). Am Deck selbst ändert sich nichts.

Einzige Ausnahme ist die Ansicht: Die App ruft im Moderatorenfenster per `evaluateJavaScript` die
Schnittstelle `typstage.pult` auf (`stand()` beim Öffnen des Menüs für die Häkchen, `voreinstellung(id)`,
`blatt(true)`, `zuruecksetzen()`). Speichern und Anwenden bleibt ganz beim Deck.

macOS hat keine öffentliche Schnittstelle, um eine AirPlay-Bildschirmverbindung selbst zu starten;
deshalb führt der Knopf zu den Systemeinstellungen und die App übernimmt, sobald der Bildschirm da ist.
