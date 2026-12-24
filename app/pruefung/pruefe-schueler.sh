#!/bin/zsh
# Nur der Schülerserver, schneller als `../pruefe.sh schueler`: ./pruefe-schueler.sh [1,2,…]
#   QUELLEN=<ordner>   mit den Quellen der ganzen App übersetzen (Schueler.swift und SchuelerSeite.swift
#                      gelten auch dann von hier); ohne nur mit einem Stellvertreter für RemoteServer
#   SERVER=<datei>     eine andere Schueler.swift, etwa eine absichtlich verdorbene
# Lauscht nur auf 127.0.0.1 an eigenen Ports und schreibt nur in eigene Einstellungen.
set -euo pipefail
cd "${0:A:h}"
SERVER="${SERVER:-../Sources/Schueler.swift}"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/typstage-schueler.XXXX")"; TMP="${TMP:A}"
NAME=typstage-schueler-pruefung-$$
aufraeumen() {
  rm -rf "$TMP" "$HOME/Library/WebKit/$NAME" "$HOME/Library/Caches/$NAME" "$HOME/Library/HTTPStorages/$NAME"
  for d in $NAME $NAME-{1..8}; do defaults delete $d >/dev/null 2>&1 || true; done
  rm -f "$HOME/Library/Preferences/$NAME"*.plist
}
trap aufraeumen EXIT; trap 'exit 130' INT TERM
mkdir "$TMP/src"
if [[ -n ${QUELLEN:-} ]]; then
  cp "$QUELLEN"/*.swift "$TMP/src/"
  sed '/^let app = NSApplication.shared/,$d' "$QUELLEN/main.swift" > "$TMP/src/App.swift"
else
  print 'final class RemoteServer {}' > "$TMP/src/App.swift"
fi
cp "$SERVER" "$TMP/src/Schueler.swift"
cp ../Sources/SchuelerSeite.swift "$TMP/src/"
cp allein.swift "$TMP/src/main.swift"; cp schueler.swift "$TMP/src/pruefung-schueler.swift"; cp buehne.html "$TMP/"
swiftc -swift-version 5 -target "$(uname -m)-apple-macos14" -framework AppKit -framework WebKit -framework Network \
  -framework SystemConfiguration -framework Security "$TMP"/src/*.swift -o "$TMP/$NAME" 2>"$TMP/bau.txt" || { grep -A3 error: "$TMP/bau.txt"; exit 2; }
# Teil 1 misst Zeiten und läuft deshalb erst allein, danach drei Prozesse zugleich.
R=0
if [[ -n ${1:-} ]]; then T=("$1"); else T=(1 2,3,5,6 4 7,8); fi
for t in $T; do
  { PRUEF_BUEHNE="$TMP/buehne.html" PRUEF_NUR=$t PRUEF_ABLAGE=$NAME-${t[1]} CUPS_SERVER=/nicht/da sandbox-exec -f druck-zu.sb "$TMP/$NAME" > "$TMP/$t.txt" 2>&1 && print 0 || print $?; } > "$TMP/$t.ende" &
  [[ $t != 1 ]] || wait
done
wait
for t in $T; do
  cat "$TMP/$t.txt"; E=$(<"$TMP/$t.ende")
  [[ $E == 0 ]] || { R=1; print "  ROT  Teil $t endet mit $E"; }
done
(( R )) && print 'ROT' || print 'alles gut'
exit $R
