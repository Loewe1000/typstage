# Typstage – Präsentations-App für macOS

Eine schlanke App zum Vortragen von typstage-HTML (`typst compile deck.typ deck.html --format html --features html`):
kein Browser-Rahmen, keine Adressleiste.

Sie ist eine freiwillige Ergänzung: Das Paket und jeder Vortrag kommen ohne sie aus. Die Oberfläche der App ist
deutsch, das Pult folgt der Sprache des Decks.

*English:* an optional companion for the Mac. The package does not need it; its menus and this file are in German.

## Laden

Eine fertige App zum Herunterladen gibt es noch nicht; bis zum ersten Release unter
[Releases](https://github.com/Loewe1000/typstage/releases) baut man sie sich selbst (nächster Abschnitt). Gibt es ein Release: `Typstage.zip` laden, entpacken, **Typstage** in den Ordner
„Programme“ ziehen und von dort öffnen (ab macOS 14, Apple- und Intel-Macs). Eine so
geladene App hält sich selbst aktuell: Sie sieht beim Start und einmal am Tag nach, lädt eine neue
Version im Hintergrund und setzt sie beim Beenden ein, nie während eines Vortrags.
*Typstage → Nach Updates suchen …* fragt sofort nach.

Wie die Versionen entstehen und was dafür einzurichten ist, steht in [VERTEILUNG.md](VERTEILUNG.md).

## Selbst bauen

```
git clone https://github.com/Loewe1000/typstage
cd typstage/app
./build.sh            # → build/Typstage.app
./build.sh --install  # zusätzlich nach /Applications kopieren
```

Auf einem Intel-Mac: `UNIVERSAL=1 ./build.sh`. Braucht nur die Command Line Tools (swiftc) und typst, kein Xcode-Projekt. Ein selbst gebauter Stand
aktualisiert sich nicht.

`./pruefe.sh` prüft die Mac-App (Weiche, Links, Bildschirme, Spiegelung, Neuladen, Deckwechsel, Server, Klassen, PDF) ohne sichtbares Fenster
und an eigenen Ports; eine laufende Typstage-App stört es nicht. `./pruefe.sh fremd,links` läuft nur
diese Abschnitte, `weg` allein den ganzen Weg einer Stunde mit einem echten Deck: Klasse anlegen, zeichnen,
neu laden, schließen, PDF. `schueler` prüft den Server für die Schülergeräte, `anschluss` sein Zusammenspiel mit
Fenstern und Beenden, `sammeln` den ganzen Weg mit einem echten Deck. `datei` liest Werte aus einer echten CSV-Datei,
die wächst, ersetzt wird, verschwindet und wiederkommt. `abgabe`, `dreissig`, `schluss`, `absturz7` und `absturzbuehne` spielen eine Stunde mit der
echten Eingabeseite: QR-Code aus dem Bild gelesen, 30 Geräte, WLAN-Abriss am Pult, Klassenwechsel, die App oder nur die Bühne mitten im Sammeln getötet.
Mit `PRUEF_BILDER=<ordner>` bleiben die PDFs von `weg` und ein Bild je Schritt von `abgabe` zum Ansehen liegen. Vor jedem Release läuft es im GitHub-Workflow.

Die Eingabeseite der Schülergeräte steht in `pruefung/seite.html`; nach einer Änderung baut
`node pruefung/seite-bauen.mjs` daraus `Sources/SchuelerSeite.swift`. Eigene, schnelle Läufe dazu:
`pruefung/pruefe-schueler.sh` (nur der Server) und, mit Playwright,
`PLAYWRIGHT=/voller/Pfad/node_modules/playwright-core node pruefung/pruefe-seite.mjs` sowie `pruefe-zusammen.mjs`
(echter Server mit echter Seite). `--rot` macht dort jede Prüfung einmal absichtlich rot, für den Server tut das `pruefung/rotbeweis.py`.

## Benutzen

1. `.html` ins Startfenster ziehen (oder aufs Dock-Symbol, oder klicken zum Auswählen).
2. Es öffnet sich nur das **Moderatorenfenster** (typstage-Sprecheransicht: Notizen, nächste Folie, Uhr, Stift).
   Die Präsentation selbst hat auf dem Mac kein Fenster – sie läuft verborgen mit und erscheint nur
   auf dem AirPlay-Bildschirm (wie Keynote auf dem iPad).
3. **AirPlay-Knopf** (oben rechts): Bildschirm wählen, auf dem das Publikum randlos im Vollbild läuft.
   „AirPlay-Bildschirm verbinden …“ öffnet die Bildschirm-Einstellungen mit dem „+“-Menü für AirPlay-Ziele.
   Im Kontrollzentrum unter *Bildschirmsynchronisierung* das Apple TV wählen und **„Für das erweiterte Display nutzen“**
   einstellen (nicht spiegeln, sonst sieht der Saal das Pult). Wird trotzdem gespiegelt,
   deckt das Pult Notiz und Lösung zu und sagt es; „Trotzdem zeigen“ gilt für diese eine Spiegelung. Ebenso die iPad-App.
4. Sobald ein neuer Bildschirm auftaucht, wandert die Präsentation automatisch dorthin; wird er getrennt,
   wird sie wieder verborgen. Während der Präsentation geht der Bildschirm nicht in den Ruhezustand.
5. **Ansicht-Knopf** (Toolbar, neben AirPlay) und Menü **Darstellung**: was das Pult zeigt.
   - **Voll** (⌘1), **Unterricht** (⌘2), **Schlank** (⌘3): die drei Voreinstellungen der Sprecheransicht;
     das Häkchen steht an der aktiven (bei einer eigenen Auswahl an keiner).
   - **Anpassen …** öffnet im Pult das Einstellungsblatt (wie „Mehr → Ansicht …“): einzelne Module
     wie nächste Folie, Notizen, Uhren, Werkzeuge an- und ausschalten.
   - **Zurücksetzen** setzt Ansicht, Licht, Aufteilung und Notizgröße auf die Vorgabe des Decks zurück
     (die Zieldauern der Decks bleiben).

   Die Menüleisten-Befehle wirken auf die Präsentation des vorderen Fensters; sind mehrere offen und
   keines davon vorn, sind sie ausgegraut. Die Auswahl merkt sich das Deck selbst (localStorage der
   WebView): in der App gilt sie für alle Decks gemeinsam, aber nicht zugleich in Safari oder anderen
   Browsern. Ältere Decks ohne `typstage.pult` lassen die Einträge ausgegraut.

6. **Deck neu exportiert?** *Ablage → Präsentation neu laden* (⌘R) bringt Bühne, Pult und iPads zusammen
   auf den neuen Stand und bleibt auf der Folie. Bis dahin zeigen alle den alten; die Statuszeile des
   Pults weist darauf hin, sobald man in das Fenster zurückkehrt. Zeichnungen und Texte bleiben: Die App
   sichert sie vorher. Nur ein Deck von vor typstage 0.6.0 verliert sie mit einem neuen Export, und dann
   fragt die App.
7. „Präsentation ausblenden“ im AirPlay-Menü gilt, bis man dort wieder einen Bildschirm wählt.
   Links auf Dateien neben dem Deck öffnen sich im zuständigen Programm, nicht im Pult.

8. Dieselbe Datei noch einmal geöffnet holt ihr Fenster nach vorn.

## Klassen und die Stunde als PDF

Decks ab typstage 0.6.0 merken sich je Klasse, was geschrieben wurde. Die App legt das neben das Deck:

```
vortrag.html
vortrag.klassen/7a.json
```

- Wer das Deck verschiebt oder umbenennt, nimmt den Ordner mit (gleicher Name, Endung `.klassen`). Liegt das
  Deck in iCloud oder einem geteilten Ordner, liegen die Klassen dort mit.
- Lässt sich neben dem Deck nicht schreiben, liegen sie unter `~/Library/Application Support/Typstage/Klassen`,
  ebenso alles, was ohne Klasse geschrieben wurde.
- Überschrieben wird nichts, was die App nicht selbst zuletzt gelesen hat. Ändert jemand anderes die Datei,
  führt das Deck beide Stände zusammen; geht das nicht, bleibt der fremde als `7a (Konflikt …).json` liegen.
  Eine unlesbare Datei bleibt unangetastet, eine geleerte liegt im Papierkorb.
- Beim Schließen, Beenden und Neuladen sichert die Bühne zuerst; das dauert höchstens zwei Sekunden.
- Fragt macOS beim ersten Mal, ob Typstage auf den Ordner zugreifen darf, kann man sich Zeit lassen: Die Klassen
  kommen nach, sobald zugestimmt ist.

Gewählt und angelegt wird die Klasse am Pult, auf dem Mac wie auf dem iPad: oben links auf „Klasse“ tippen
(oder ⇧K). Gibt es noch keine, fragt nichts; danach fragt jedes Deck beim Öffnen und am nächsten Tag
„Welche Klasse?“. Blättern und schreiben geht schon vor der Antwort. *Datei laden* und *Datei im Finder zeigen*
gibt es dort nur am Mac.

Auch gesammelte Werte (`collection`) gehören zur Klasse und liegen in derselben Datei. *Als CSV sichern* unter
„Details“ im Werteblatt legt sie als `7a – Würfe – 2026-12-23.csv` neben das Deck (sonst in „Downloads“); eine
vorhandene Datei bleibt, die neue bekommt eine Nummer. Den Knopf gibt es nur am Mac.

*Stunde als PDF* („Mehr → Stunde als PDF …“ am Pult oder *Ablage → Stunde als PDF*) setzt die gezeigten Folien mit allem, was die Klasse dazugeschrieben hat, und legt
`7a – Titel – 2026-12-22.pdf` neben das Deck (sonst in „Downloads“). Dafür braucht die App Typst (Homebrew,
`/usr/local/bin`, cargo) und die Quelle: `vortrag.typ` neben der HTML-Datei oder einen Ordner darüber; am Mac
fragt sie sonst einmal danach. Fehlt etwas oder scheitert das Setzen, druckt sie stattdessen das Browserbild und
sagt, warum. Was gerade geschieht, steht im Blatt und in der Statuszeile des Pults; am Mac öffnen „Im Finder zeigen“
und „Teilen …“ das fertige PDF. Schriften findet sie auch in `fonts` oder `schriften` neben der Quelle.

## Werte einsammeln

**Noch in keinem Schulnetz erprobt**, auch nicht mit echten Schul-iPads; vor der ersten Stunde ausprobieren (siehe unten).

Schülergeräte im selben WLAN können Werte für eine `collection` selbst abgeben, ohne App und ohne Konto. Das geht nur
mit der Mac-App, nicht aus Safari, und mit Decks ab typstage 0.6.0, deren Sammlung Gruppen hat oder mehrere Werte annimmt.

1. Am Pult (Mac oder iPad) **Werte**, dann **iPads sammeln** tippen. Auf dem Beamer steht ein QR-Code.
2. Die Gruppen scannen ihn mit der Kamera, wählen ihre Nummer, tippen die Werte und drücken „Abgeben“. „Angekommen“
   heißt: Der Wert steht in der Sammlung. Auf dem Beamer bleibt er verdeckt, bis du „Ergebnis“ drückst.
3. „Ergebnis“ schließt die Abgabe, ein zweiter Druck auf „iPads sammeln“ auch (dann „Beenden“), ebenso das Schließen des Vortrags und das Beenden der App.
   Nach zwei Stunden schließt sie von selbst.

Von Hand eintragen geht die ganze Zeit weiter. Ein solcher Wert wird von keinem Schülergerät überschrieben.

- **Netz:** Der Server lauscht nur, solange gesammelt wird, auf Port **8139** (ist er belegt, auf dem nächsten freien bis
  8149). Adresse und QR-Code nennen immer den richtigen. Er ist getrennt von der Fernbedienung und kennt weder das Deck
  noch den Schlüssel des Pults. Auf den Geräten erscheinen nur der Titel der Folie, Namen, Einheiten und Grenzen der Felder, die erwartete Summe und die Gruppen.
- **Vor der ersten Stunde ausprobieren:** Auf einem Schülergerät den QR-Code scannen. Lädt die Seite endlos, trennt das WLAN
  die Geräte voneinander, oder eine Firewall ist im Weg. Kommt eine Warnseite, filtert das Schülerprofil. Dann bleibt die Eingabe von Hand.
- **Firewall:** Fragt macOS, ob Typstage eingehende Verbindungen annehmen darf, erlauben. Später steht das unter
  *Systemeinstellungen → Netzwerk → Firewall → Optionen*: Typstage auf „Eingehende Verbindungen erlauben“, „Alle eingehenden
  Verbindungen blockieren“ aus. Eine selbst gebaute App fragt nach jedem Bauen möglicherweise neu.
- **Neu geladen oder abgestürzt:** Nach ⌘R läuft die Sammlung mit demselben Code weiter, nach einem Absturz ebenso, sobald
  dasselbe Deck mit derselben Klasse wieder offen ist. Werte, die noch nicht angekommen oder beim Absturz
  noch nicht gesichert waren, senden die Geräte von selbst nach, solange die Seite dort offen ist.
- **Zwei Vorträge offen:** Es sammelt immer nur einer. Öffnet der zweite eine Sammlung, endet die des ersten.
- Namen fragt die Seite nicht ab. Auf dem Mac liegen die Werte in der Datei der Klasse, sonst nirgends; ein Gerät vergisst
  seine beim Schließen der Sammlung, wenn die Seite dann noch offen ist, sonst erst beim nächsten Code von derselben Adresse
  oder mit den Websitedaten.

### Aus einer CSV-Datei

**Werte → Details → CSV-Datei lesen …** liest Zahlen mit Überschrift in eine `collection` und sieht alle 5 oder
10 Sekunden nach neuen. Wie die Datei aussehen muss, steht im Handbuch unter „Aus einer CSV-Datei“.

- **Gemerkt** wird der Ort der Datei je Deck und Sammlung in den Einstellungen der App. Im Deck und in der Datei der
  Klasse steht er nicht; das Deck erfährt nur Namen und Inhalt.
- **Neu geladen:** Nach ⌘R beginnt nichts von selbst, „Weiter lesen“ nimmt die Datei wieder auf.
- **Dateien:** `.csv`, `.tsv` und `.txt` bis 2 MB, in UTF-8, UTF-16 mit Marke am Anfang (BOM) oder Windows-1252. Die App liest nur, sie
  ändert die Datei nie.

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
  Neustart der App). Ohne den Schlüssel in der Adresse liefert er nichts aus. *Neuen Schlüssel erzeugen …* im
  iPad-Menü sperrt alle bisher gekoppelten iPads aus; sie müssen neu scannen.
- Neben dem Deck gibt er nur heraus, was eine Folie einbinden kann. `json`-, `csv`- und `pdf`-Dateien müssen
  dafür im Deck mit ihrem Namen stehen (`csv` bleibt bis auf Weiteres ganz gesperrt). Eine `loesung.pdf`, die
  nur daneben liegt, bekommt also niemand. Die Klassenordner gibt er nie heraus.
- Reißt das WLAN ab, bleibt das Pult auf dem iPad stehen, und man schreibt weiter. Steht die Leitung wieder,
  reicht es nach, ohne neu zu laden; ein offenes Feld bleibt offen. Das gilt auch, wenn der Mac inzwischen eine
  neue Adresse hat oder Typstage dort neu gestartet wurde. Fragt der Mac dann nach der Klasse oder ist gerade eine
  andere dran, wartet das Geschriebene, bis seine Klasse gewählt ist, und das iPad sagt es.
- Mehrere Pulte (Mac und iPad, auch zwei iPads) bleiben auf derselben Folie.
- Die Auto-Sperre des iPads sollte während des Vortrags aus sein (Safari darf das Display über http nicht
  wach halten).

## iPad-App (Typstage Remote)

Die eigene iPad-App in `iPad/` kann mehr als Safari: Knöpfe für alles, was im Pult sonst nur per Taste
geht, Handballen-Schutz beim Zeichnen mit dem Apple Pencil, das Display bleibt wach, und sie findet den
Mac von selbst wieder (Bonjour), wenn er eine neue Adresse bekommen hat.

**Installieren:** Über TestFlight bekommen sie bisher nur eingeladene Tester (siehe [VERTEILUNG.md](VERTEILUNG.md)), neue
Versionen kommen dort von selbst. Alle anderen nehmen Safari (voriger Abschnitt).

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
- Medien: Abspielen/Pause, ±10 s · Ansicht: Notizen kleiner/größer, Hell/Dunkel, Ansicht anpassen, alle Tasten
- Stift: wer zeichnet – *Automatisch* (nach dem ersten Pencil-Strich nur noch der Pencil),
  *Nur Pencil* oder *Finger auch*. Stift, Zeiger, Radierer, Farben, Rückgängig, Leeren sitzen in der Pult-Werkzeugleiste.
- Mac: Verbindungspunkt (grün/rot), neu verbinden, Mac wählen, hinzufügen, entfernen.

Textfelder auf Folien antippen und tippen (Bildschirm- oder Hardwaretastatur); der Text erscheint
sofort am Mac-Pult und auf dem Beamer. Auf Lücken gilt: Der Finger deckt auf, der Pencil schreibt hinein.
Tippt der Finger auf eine Tabelle oder ein Diagramm, öffnet sich das Werteblatt mit eigenem Zahlenfeld, ohne Tastatur.
„Tafel“ legt eine leere Tafel über die Folie. Klasse, Tafel, Lücken, Werte und die Farbwahl hinter „+“ bedient man in der Seite, nicht in der
Leiste der App; eine ältere iPad-App kann sie deshalb auch.

## Wie es funktioniert

Die App lädt den Vortrag zweimal: als Bühne und mit `#speaker` als Pult. typstage koppelt die beiden
eigentlich über `window.opener.postMessage`. Eine kleine Weiche (`Sources/Remote.swift`) gibt jeder
Ansicht statt des Gegenfensters einen MessagePort, dessen Nachrichten an die App gehen – aus den
WebViews per Script-Message-Handler, vom iPad per WebSocket. Gehört wird nur der Hauptrahmen des Decks;
eine eingebettete Webseite erreicht weder die Weiche noch die Dateien neben dem Deck. Die App verteilt sie: Bühne → alle Pulte,
Pult → Bühne (Seitenwechsel und Tinte auch an die anderen Pulte). Am Deck selbst ändert sich nichts.

Einzige Ausnahme ist die Ansicht: Die App ruft im Moderatorenfenster per `evaluateJavaScript` die
Schnittstelle `typstage.pult` auf (`stand()` beim Öffnen des Menüs für die Häkchen, `voreinstellung(id)`,
`blatt(true)`, `zuruecksetzen()`). Speichern und Anwenden bleibt ganz beim Deck.

Die Klassen führt das Deck auf der Bühne; an die Dateien kommt es über `typstageApp`
(`AppBruecke` in `Sources/main.swift`, Ablage in `Klassenablage.swift`, PDF in `Pdf.swift`). Gehört wird nur die
Bühne, und Pfade bildet allein die App. Über dieselbe Brücke öffnet die Bühne den Server für die Schülergeräte
(`Schueler.swift`, Zweig `sammeln`) und quittiert jeden Wert; erst dann liest das Gerät „Angekommen“. Der Rückfall beim PDF druckt aus einer eigenen, unsichtbaren Ansicht.

macOS hat keine öffentliche Schnittstelle, um eine AirPlay-Bildschirmverbindung selbst zu starten;
deshalb führt der Knopf zu den Systemeinstellungen und die App übernimmt, sobald der Bildschirm da ist.
