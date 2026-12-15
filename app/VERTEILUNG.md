# Verteilung: GitHub-Releases und TestFlight

Zwei Workflows im Repo bauen die Apps, sobald sich auf `main` etwas an ihnen ändert:

| | Workflow | Ergebnis |
|---|---|---|
| Mac | `typstage-mac.yml` | signierte, von Apple beglaubigte App als Release `typstage-app-v0.2.<Nr>` |
| iPad | `typstage-ipad.yml` | Build in TestFlight; zusätzlich jeden Monat, weil Builds nach 90 Tagen ablaufen |

Schlägt ein Lauf fehl, bleibt die letzte Version einfach stehen. Solange die Secrets fehlen, bauen
beide nur zur Probe.

## Einmal einrichten

Alles Geheime (Zertifikat, Passwort, Schlüssel) nur hier eintragen, nie ins Repo legen und nicht in
einen Chat kopieren.

### 1. Apple Developer Program

Auf <https://developer.apple.com/programs/enroll/> anmelden (99 $ im Jahr, als Einzelperson). Die
Freischaltung kann etwas dauern. Danach steht unter *Account → Membership details* die **Team ID**.

### 2. Zertifikat für den Mac

1. Xcode → Settings → Apple Accounts → das neue, bezahlte Team → *Manage Certificates …*
2. **+** → *Developer ID Application*.
3. Rechtsklick auf das neue Zertifikat → *Export Certificate …*, ein Passwort vergeben, als
   `typstage.p12` auf dem Schreibtisch sichern.

### 3. Schlüssel für App Store Connect

<https://appstoreconnect.apple.com> → *Benutzer und Zugriff → Integrationen → App Store Connect API →
Team-Schlüssel*: Schlüssel mit der Rolle **Admin** erzeugen (die braucht die automatische Signatur).
Die `.p8` laden (geht nur einmal) und **Schlüssel-ID** und **Aussteller-ID** notieren.

### 4. iPad-App anlegen

1. <https://developer.apple.com/account/resources/identifiers/list> → **+** → App IDs → App, Bundle ID
   *explicit*: `de.schule.typstage.remote`.
2. App Store Connect → *Apps → + → Neue App*: Plattform iOS, Sprache Deutsch, diese Bundle ID, ein
   freier Name (etwa „Typstage Remote“), SKU beliebig.
3. In der App unter *TestFlight* eine interne Gruppe anlegen, *automatische Verteilung* an, dich selbst
   hinzufügen. Interne Tester brauchen keine Prüfung durch Apple.

### 5. Secrets im Repo

Im Terminal; nach Passwort und IDs fragt `gh` selbst:

```bash
base64 -i ~/Desktop/typstage.p12 | gh secret set MAC_CERT_P12 -R Loewe1000/typstage
```
```bash
gh secret set MAC_CERT_PASSWORD -R Loewe1000/typstage
```
```bash
gh secret set ASC_KEY_P8 -R Loewe1000/typstage < ~/Downloads/AuthKey_XXXXXXXXXX.p8
```
```bash
gh secret set ASC_KEY_ID -R Loewe1000/typstage
```
```bash
gh secret set ASC_ISSUER_ID -R Loewe1000/typstage
```
```bash
gh variable set APPLE_TEAM_ID -R Loewe1000/typstage
```

Die `.p12` und die `.p8` danach im Passwortmanager aufheben und vom Schreibtisch löschen.

### 6. Starten

Im Repo unter *Actions* beide Workflows einmal mit *Run workflow* starten. Dann auf jedem Mac die
[Typstage.zip](https://github.com/Loewe1000/typstage/releases/latest/download/Typstage.zip) laden und
die App nach „Programme“ ziehen; am iPad die App *TestFlight* installieren und die Einladung annehmen.

## Im Betrieb

- **Läuft die Mitgliedschaft aus**, starten bereits geladene Mac-Apps weiter, neue Versionen gibt es
  dann nicht mehr. Die iPad-App endet mit dem letzten TestFlight-Build.
- **Wechselt das Team**, nimmt die Mac-App das Update nicht an (sie vertraut nur dem eigenen Team) und
  muss einmal von Hand neu geladen werden.
- **Das Zertifikat** gilt 5 Jahre, dann Schritt 2 wiederholen und `MAC_CERT_P12` und
  `MAC_CERT_PASSWORD` ersetzen.
- **Ruht das Repo 60 Tage**, schaltet GitHub den monatlichen iPad-Lauf ab; unter *Actions* wieder
  einschalten.
