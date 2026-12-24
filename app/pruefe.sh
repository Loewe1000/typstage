#!/bin/zsh
# Prüft die Mac-App unsichtbar: ./pruefe.sh [abschnitt,…]
#
#   Abschnitte: fremd links beamer spiegel absturz export neuladen wechsel leitung dateien
#               server nachreichen klasse pdf weg anschluss sammeln schueler
#               datei abgabe dreissig schluss absturz7 absturzbuehne (Vorgabe: alle)
#   `halten` öffnet nur ein Deck und wartet zehn Minuten, etwa für die iPad-App im Simulator
#   PRUEF_BILDER=<ordner>   `weg` legt dort seine beiden PDFs zum Ansehen ab, `abgabe` ein Bild je Schritt
#   PRUEF_ZEIT=1       vor jeder Zeile die Sekunden seit dem Start
#   QUELLEN=<ordner>   statt Sources/ – etwa ein älterer Stand, um zu sehen, was rot wird
#
# Übersetzt die echten Quellen mit pruefung/main.swift zu einem Wegwerfprogramm. Es
# lauscht nur auf 127.0.0.1 an eigenen Ports, meldet sich nicht im Netz an und stört
# eine laufende Typstage-App nicht.
set -euo pipefail
cd "${0:A:h}"
QUELLEN="${QUELLEN:-Sources}"
NAME=typstage-pruefung-$$
BEGINN="$(date "+%Y-%m-%d %H:%M:%S")"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/$NAME.XXXX")"; TMP="${TMP:A}"
aufraeumen() {
  [[ -n ${PY:-} ]] && kill $PY 2>/dev/null
  [[ -n ${VOLL:-} ]] && hdiutil detach -quiet -force "$VOLL"
  chmod -R u+rwx "$TMP" 2>/dev/null
  rm -rf "$TMP" "$HOME/Library/WebKit/$NAME" "$HOME/Library/Caches/$NAME" "$HOME/Library/HTTPStorages/$NAME" "${TMPDIR:-/tmp}/$NAME"
  defaults delete $NAME >/dev/null 2>&1 || true
  rm -f "$HOME/Library/Preferences/$NAME.plist"
}
trap aufraeumen EXIT
trap 'exit 130' INT TERM

freiePorts() { python3 -c 'import socket
while True:
    a=socket.socket(); a.bind(("127.0.0.1",0)); p=a.getsockname()[1]; b=socket.socket()
    try: b.bind(("127.0.0.1",p+1)); print(p); break
    except OSError: pass'; }

# --- Bauen: ohne den Start der App, mit eigenen Ports, nur auf diesem Rechner
mkdir "$TMP/src" "$TMP/deck" "$TMP/netz"
# Ob ein iPad gespiegelt wird, weiß nur das Gerät; was es dem Pult dann sagt, ist hier dasselbe.
RUF="$(grep '^func spiegelRuf' "$QUELLEN/main.swift" || true)"
if [[ -n $RUF && $RUF != "$(grep '^func spiegelRuf' iPad/TypstageRemote/WebController.swift)" ]]; then
  echo "spiegelRuf ist in Mac- und iPad-App verschieden"; exit 2
fi
PORT=$(freiePorts)
sed -e '/^let app = NSApplication.shared/,$d' -e 's/NSScreen\.screens/pruefSchirme()/g' \
    -e 's/CGDisplayIsInMirrorSet(/pruefSpiegel(/g' "$QUELLEN/main.swift" > "$TMP/src/App.swift"
cp "$QUELLEN/Updater.swift" pruefung/main.swift "$TMP/src/"
if [[ -f "$QUELLEN/Schueler.swift" ]]; then
  cp "$QUELLEN"/Schueler*.swift pruefung/schueler-app.swift pruefung/abgabe.swift "$TMP/src/"
  cp pruefung/schueler.swift "$TMP/src/pruefung-schueler.swift"
  # Die Seite im Programm ist die aus seite.html (auf dem Rechner für Releases gibt es node).
  if command -v node >/dev/null; then node pruefung/seite-bauen.mjs --pruefe pruefung/seite.html "$QUELLEN/SchuelerSeite.swift"
  else echo "ohne node nicht verglichen: seite.html und SchuelerSeite.swift"; fi
else   # älterer Stand: ohne Schülerserver
  print -r -- 'let schuelerAbschnitte: [(String, @MainActor () async -> Void)] = []
let abgabeAbschnitte = schuelerAbschnitte
@MainActor func schuelerOpfer() async {}
@MainActor func abgabeOpfer() async {}
@MainActor func beendenEcht() async {}
@MainActor func schuelerVorbereiten() {}
@MainActor func sammelnBeimBeenden(_ p: Presentation) async {}' > "$TMP/src/ohne-schueler.swift"
fi
if [[ -f "$QUELLEN/Klassenablage.swift" ]]; then
  cp "$QUELLEN/Klassenablage.swift" "$QUELLEN/Pdf.swift" pruefung/klasse.swift pruefung/weg.swift "$TMP/src/"
else   # älterer Stand: ohne die Abschnitte ab `server`
  print -r -- 'let neueAbschnitte: [(String, @MainActor () async -> Void)] = []
@MainActor func beenden() async {}' > "$TMP/src/klasse.swift"
fi
if [[ -f "$QUELLEN/Dateileser.swift" ]]; then cp "$QUELLEN/Dateileser.swift" pruefung/datei.swift "$TMP/src/"
else print -r -- 'let dateiAbschnitte: [(String, @MainActor () async -> Void)] = []' > "$TMP/src/ohne-datei.swift"; fi   # älterer Stand
sed -e "s/preferredPort: UInt16 = 8137/preferredPort: UInt16 = $PORT/" \
    -e 's/let params = NWParameters.tcp$/&; params.requiredInterfaceType = .loopback/' \
    -e 's/self\.respond(c, head: head)/DispatchQueue.main.asyncAfter(deadline: .now() + pruefVerzug) { self.respond(c, head: head) }/' \
    -e 's/l\.service = NWListener\.Service/_ = NWListener.Service/' "$QUELLEN/Remote.swift" > "$TMP/src/Remote.swift"
for w in "= $PORT" 'requiredInterfaceType' '_ = NWListener.Service' pruefVerzug; do
  grep -q -- "$w" "$TMP/src/Remote.swift" || { echo "Remote.swift passt nicht mehr zu pruefe.sh: $w"; exit 2; }
done
swiftc -swift-version 5 -target "$(uname -m)-apple-macos14" -framework AppKit -framework WebKit \
  -framework Network -framework SystemConfiguration -framework Security "$TMP"/src/*.swift -o "$TMP/$NAME" 2>"$TMP/bau.txt" \
  || { cat "$TMP/bau.txt"; exit 2; }

# --- Decks und was daneben liegt
FPORT=$(freiePorts)
cp pruefung/fremd.html "$TMP/netz/"
(cd "$TMP/netz" && exec python3 -m http.server --bind 127.0.0.1 $FPORT >/dev/null 2>&1) & PY=$!
D="$TMP/deck"
deck() { typst compile --root .. --features html --format html "${@:2}" pruefung/deck.typ "$D/$1" 2>"$TMP/typst.txt" || { cat "$TMP/typst.txt"; exit 2; }; }
deck deck.html
deck deck2.html --input fassung=2
deck notiz.html --input notiz=1
for n in "" 2; do
  typst compile --root .. --features html --format html --input fassung=${n:-1} pruefung/sammeln.typ "$D/sammeln$n.html" 2>"$TMP/typst.txt" \
    || { cat "$TMP/typst.txt"; exit 2; }
done
for n in "" -dunkel -43; do
  typst compile --root .. --features html --format html --input fassung=${${n#-}:-hell} pruefung/abgabe.typ "$D/abgabe$n.html" 2>"$TMP/typst.txt" \
    || { cat "$TMP/typst.txt"; exit 2; }
done
cp "$D/abgabe.html" "$D/abgabe-absturz.html"
deck loesung.html --input notiz=ohne
deck fremd.html --input fremd=http://127.0.0.1:$FPORT/fremd.html
# `embed` steckt den Rahmen in einen Sandkasten; von Hand gesetztes HTML tut das nicht.
print -r -- "<iframe src=\"http://127.0.0.1:$FPORT/fremd.html?frei\" style=\"position:absolute;width:9px;height:9px\"></iframe>" >> "$D/fremd.html"
print -r -- '<!DOCTYPE html><title>kein Vortrag</title><p>nur eine Seite' > "$D/kein.html"
print -r -- '"GEHEIM"' | tee "$D/noten.json" "$D/.geheim.json" "$D/liste.csv" >/dev/null
print -r -- '%PDF-1.4' > "$D/material.pdf"
print -r -- 'exit' > "$D/lauf.command"
: > "$D/profil.mobileconfig"
: > "$D/leer.css"
mkfile -n 600m "$D/film.mp4"
head -c 3000001 /dev/urandom > "$D/muster.wasm"
cp ../assets/logo.png "$D/bild.png"
cp ../assets/logo.png "$TMP/ausserhalb.png"
mkdir "$D/.versteckt" "$D/verweis" "$D/Übung #3 50% (a+b)"
cp "$D/deck.html" "$D/.versteckt/"; print 1 > "$D/.versteckt/neben.json"
ln -s ../deck.html "$D/verweis/deck.html"
cp "$D/deck.html" "$D/Übung #3 50% (a+b)/Übung?.html"


# --- Klasse und PDF
print -r -- 'a' > "$D/aufgabe-loesung.pdf"; print -r -- 'b' > "$D/loesung.pdf"; print -r -- 'c' > "$D/übersicht 1.pdf"
print -r -- '{}' > "$D/loesung.json"
mkdir "$D/deck.klassen"; print -r -- '{}' > "$D/deck.klassen/7a.json"; cp "$D/bild.png" "$D/deck.klassen/"
ln -s deck.klassen "$D/getarnt"
ln -s deck.klassen/bild.png "$D/bild-getarnt.png"
print -r -- '{}' > "$D/werte-v3.json"; ln -s werte-v3.json "$D/werte.json"
# Ein Deck mit Brücke, wie das Deck sie benutzen wird; das Papier stellt es selbst um.
{ cat "$D/deck.html" pruefung/bruecke.html; } > "$D/klasse.html"
# Ein älteres Deck kennt keine Klassen.
for n in "" 2; do cat "$D/deck$n.html" - > "$D/alt$n.html" <<<'<script>Object.defineProperty(typstage, "klasse", { value: undefined })</script>'; done
cp "$D/deck.html" "$D/ende.html"; cp "$D/klasse.html" "$D/stundenende.html"
P="$D/Größen & Maße"; mkdir -p "$P/projekt/kapitel/tief" "$P/ziel"
for n in stunde ohne fehler buendel schrift gross grossalt seiten; do cp "$D/klasse.html" "$P/$n.html"; done
for n in höher nur fehlt; do cp "$D/klasse.html" "$P/projekt/kapitel/tief/$n.html"; done
cp pruefung/papier.typ "$P/stunde.typ"
sed 's/^#let annotations = none/#let annotations = p => json(p)/' pruefung/papier.typ > "$P/gross.typ"
cp pruefung/papier.typ "$P/grossalt.typ"
print -r -- $'\n\n#gibtesnicht' > "$P/fehler.typ"
print -r -- '#document("a.pdf")[x]' > "$P/buendel.typ"
print -r -- '#set text(font: "Gibt Es Nicht")
Hallo' > "$P/schrift.typ"
print -r -- '#image("../../bild.png") #image("/bild.png")' > "$P/projekt/kapitel/tief/höher.typ"
print -r -- '#image("/bild.png")' > "$P/projekt/kapitel/tief/nur.typ"
print -r -- '#image("gibt es nicht.png")' > "$P/projekt/kapitel/tief/fehlt.typ"
cp "$D/bild.png" "$P/projekt/"; : > "$P/projekt/typst.toml"
# Und ein echtes Deck samt Paket: Die Wurzel liegt einen Ordner höher.
mkdir -p "$P"/echt/{vortrag,stunde}; cp -R ../src ../assets ../typst.toml "$P/echt/"
sed 's|"../../src|"../src|' pruefung/deck.typ > "$P/echt/vortrag/echt.typ"; cp "$D/klasse.html" "$P/echt/vortrag/echt.html"
cp pruefung/stunde.typ "$P/echt/stunde/"
for n in 1 2; do
  typst compile --root "$P/echt" --features html --format html --input fassung=$n "$P/echt/stunde/stunde.typ" \
    "$P/echt/stunde/stunde${n#1}.html" 2>"$TMP/typst.txt" || { cat "$TMP/typst.txt"; exit 2; }
done
mkdir "$TMP/langsam" "$TMP/laut"
print -r -- $'#!/bin/sh\necho $$ > "${0%/*}/pid"\nexec sleep 40' > "$TMP/langsam/typst"
print -r -- $'#!/bin/sh\nhead -c 3000000 /dev/zero | tr "\\0" x >&2\nexit 1' > "$TMP/laut/typst"
chmod +x "$TMP"/{langsam,laut}/typst
# Ein voller Datenträger
if [[ -z ${1:-} || ",$1," == *,klasse,* ]]; then
  hdiutil create -quiet -size 3m -fs HFS+ -volname voll "$TMP/voll.dmg"
  mkdir "$TMP/voll"
  hdiutil attach -quiet -nobrowse -mountpoint "$TMP/voll" "$TMP/voll.dmg" && VOLL="$TMP/voll"
fi

# Der PATH, den eine App aus dem Finder hat.
TYPST="$(dirname "$(command -v typst)")"
# Kein Fehler darf je Papier kosten: Das Drucksystem ist für die Prüfung gesperrt.
if [[ "$(CUPS_SERVER=/nicht/da sandbox-exec -f pruefung/druck-zu.sb /usr/bin/lpstat -r 2>&1)" == "$(/usr/bin/lpstat -r 2>&1)" && -n "$(/usr/bin/lpstat -e 2>/dev/null)" ]]; then
  echo "Die Drucksperre hält nicht"; exit 2
fi
lauf() { PATH=/usr/bin:/bin PRUEF_DECKS="$D" PRUEF_FREMD="http://127.0.0.1:$FPORT/fremd.html" PRUEF_TMP="$TMP" PRUEF_BUEHNE="$PWD/pruefung/buehne.html" PRUEF_TYPST="$TYPST" PRUEF_BILDER="${PRUEF_BILDER:-}" PRUEF_NUR="$1" CUPS_SERVER=/nicht/da sandbox-exec -f pruefung/druck-zu.sb "$TMP/$NAME"; }
R=0
[[ ${1:-} == beenden ]] || lauf "${1:-}" || R=$?
# Beenden lässt sich nur einmal: ein eigener Lauf, der wirklich über „Typstage beenden“ endet.
if [[ -f "$QUELLEN/Klassenablage.swift" && ( -z ${1:-} || ",$1," == *,klasse,* || $1 == beenden ) ]]; then
  print beenden
  lauf beenden || true
  if grep -q 'beim Beenden' "$D/klasse.klassen/ende.json" 2>/dev/null; then print '  gut  die Bühne sichert beim Beenden'
  else print '  ROT  die Bühne sichert beim Beenden'; R=1; fi
  if grep -q '"p":\[[0-9]' "$D/ende.klassen/8b.json" 2>/dev/null; then print '  gut  … auch ein echtes Deck den eben gezogenen Strich'
  else print '  ROT  … auch ein echtes Deck den eben gezogenen Strich'; R=1; fi
  if [[ -f "$QUELLEN/Schueler.swift" ]]; then
    if [[ "$(cat "$TMP/sammlung-vorher" 2>/dev/null)" == "beimBeenden 200" ]] && ! defaults read $NAME sammlungOffen >/dev/null 2>&1; then
      print '  gut  … eine offene Sammlung endet mit, ohne Merker für einen Absturz'
    else print '  ROT  … eine offene Sammlung endet mit, ohne Merker für einen Absturz'; R=1; fi
    if grep -q 'beim Beenden app' "$D/klasse.klassen/ende.json" 2>/dev/null; then print '  gut  … und die Bühne sichert sie als beendet'
    else print '  ROT  … und die Bühne sichert sie als beendet'; R=1; fi
    # Dasselbe mit echtem Deck: beendet, mit dem letzten bestätigten Wert, ohne Gerätekennung.
    lauf beendenEcht || true
    E="$D/abgabe-43.klassen/8b.json"
    if [[ "$(cat "$TMP/echt-vorher" 2>/dev/null)" == "true 200" ]] && grep -q '"phase":"fertig"' "$E" && grep -q '"6":"7"' "$E" \
       && ! grep -qE '"(ger|ab)":' "$E" && ! defaults read $NAME sammlungOffen >/dev/null 2>&1; then print '  gut  A8 … auch bei einem echten Deck, mit dem letzten Wert und ohne Gerätekennung'
    else print '  ROT  A8 … auch bei einem echten Deck, mit dem letzten Wert und ohne Gerätekennung'; R=1; fi
  fi
  LANGSAM="$(cat "$TMP/langsam/pid" 2>/dev/null || echo 0)"
  if [[ $LANGSAM != 0 ]] && ! kill -0 $LANGSAM 2>/dev/null; then print '  gut  … und ein laufendes Typst endet mit'
  else print '  ROT  … und ein laufendes Typst endet mit'; R=1; [[ $LANGSAM == 0 ]] || kill $LANGSAM; fi
fi
# Auf einem ausgelasteten Rechner antwortet WebKits Grafikprozess zuweilen über drei Sekunden nicht.
# WebKit beendet ihn dann, beim dritten Mal auch Bühne und Pult, und vieles danach ist rot.
if (( R )); then
  H=$(/usr/bin/log show --start "$BEGINN" --predicate "process == '$NAME' AND eventMessage CONTAINS 'became unresponsive'" --style compact 2>/dev/null | grep -c 'GPUProcess with' || true)
  (( ${H:-0} == 0 )) || print "Achtung: Der Grafikprozess von WebKit hing währenddessen ${H}-mal. Bei weniger Last wiederholen."
fi
exit $R
