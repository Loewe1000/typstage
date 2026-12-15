#!/bin/zsh
# Baut Typstage.app (ohne Xcode-Projekt). Aufruf: ./build.sh [--install]
#
# Für die Veröffentlichung (GitHub-Workflow) über Umgebungsvariablen:
#   VERSION=0.2.7 BUILD=7   Versionsnummern in der Info.plist
#   UNIVERSAL=1             für Apple- und Intel-Macs
#   SIGN="Developer ID Application: …"   signiert mit Hardened Runtime und Zeitstempel
# Ohne SIGN entsteht ein lokaler Build (ad hoc signiert); der aktualisiert sich nicht selbst.
set -euo pipefail
cd "${0:A:h}"
APP=build/Typstage.app
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

ARCHS=(arm64)
[[ -n ${UNIVERSAL:-} ]] && ARCHS=(arm64 x86_64)
TEILE=()
for a in $ARCHS; do
  swiftc -O -swift-version 5 -target $a-apple-macos14 \
    -framework AppKit -framework WebKit -framework Network -framework SystemConfiguration \
    -framework Security Sources/*.swift -o "build/Typstage-$a"
  TEILE+=("build/Typstage-$a")
done
lipo -create $TEILE -output "$APP/Contents/MacOS/Typstage"
rm -f $TEILE

PL="$APP/Contents/Info.plist"
cp Info.plist "$PL"
[[ -n ${VERSION:-} ]] && plutil -replace CFBundleShortVersionString -string "$VERSION" "$PL"
[[ -n ${BUILD:-} ]] && plutil -replace CFBundleVersion -string "$BUILD" "$PL"

# Icon: das Zeichen aus dem typstage-Logo, ohne Schrift (icon.typ)
IS=build/AppIcon.iconset; rm -rf $IS; mkdir -p $IS
typst compile icon.typ build/icon.png --ppi 72
for s in 16 32 128 256 512; do
  sips -z $s $s build/icon.png --out $IS/icon_${s}x${s}.png >/dev/null
  sips -z $((s*2)) $((s*2)) build/icon.png --out $IS/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns $IS -o "$APP/Contents/Resources/AppIcon.icns"

if [[ -n ${SIGN:-} ]]; then
  codesign --force --options runtime --timestamp --sign "$SIGN" "$APP"
else
  codesign --force --sign - "$APP" >/dev/null
fi
codesign --verify --strict "$APP"
echo "gebaut: $PWD/$APP"

if [[ ${1:-} == --install ]]; then
  rm -rf /Applications/Typstage.app
  cp -R "$APP" /Applications/
  echo "installiert: /Applications/Typstage.app"
fi
