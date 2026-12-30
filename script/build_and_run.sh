#!/usr/bin/env bash
# Build a standalone sender with the system Swift compiler. The official
# updater is intentionally absent: it would replace the fork with upstream.
set -euo pipefail
cd "$(dirname "$0")/.."
mode=${1:-run}
case "$mode" in
  --build|--test|--verify|run) ;;
  *) echo "usage: $0 [--build|--test|--verify]" >&2; exit 2 ;;
esac
base=build/Build/Products/Debug
name='OpenDisplay Dev'
app="$base/$name.app"
id='com.peetzweg.opensidecar.mac.debug'
mkdir -p "$base" build/local
if [[ "$mode" == --test ]]; then
  swiftc -parse-as-library Mac/SenderPanel.swift Mac/StreamConfiguration.swift Shared/Protocol.swift \
    script/SenderPanelTests.swift -o build/local/panel-tests
  build/local/panel-tests "$app"
  exit
fi
if pgrep -x "$name" >/dev/null; then
  if [[ "$mode" == run ]]; then
    pkill -x "$name"
  else
    echo "Quit 随身副屏 before rebuilding. OpenDisplay can stay running." >&2
    exit 1
  fi
fi
stage=$(mktemp -d "$base/sender.XXXXXXXX")
bundle="$stage/$name.app/Contents"
resources="$bundle/Resources"
mkdir -p "$bundle/MacOS" "$resources" "$stage/AppIcon.iconset"
arch=$(uname -m)
version=$(awk -F'"' '/"\."/ { print $4; exit }' .release-please-manifest.json)
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Missing version" >&2; exit 1; }
sources=()
for file in Mac/*.swift Shared/*.swift; do
  [[ "$file" == Mac/CheckForUpdatesView.swift ]] || sources+=("$file")
done
swiftc -parse-as-library -D LOCAL_SENDER -swift-version 5 -whole-module-optimization -O \
  -target "$arch-apple-macosx14.0" -import-objc-header Mac/OpenSidecarMac-Bridging-Header.h \
  "${sources[@]}" -o "$bundle/MacOS/$name"
cp -R Mac/*.lproj "$resources/"
bash script/name_debug_sender.sh "$resources"
for size in 16 32 128 256 512; do
  cp "Mac/Assets.xcassets/AppIcon-Dev.appiconset/icon_$size.png" "$stage/AppIcon.iconset/icon_${size}x$size.png"
  cp "Mac/Assets.xcassets/AppIcon-Dev.appiconset/icon_$((size*2)).png" "$stage/AppIcon.iconset/icon_${size}x$size@2x.png"
done
iconutil -c icns "$stage/AppIcon.iconset" -o "$resources/AppIcon.icns"
cat >"$bundle/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>$id</string>
  <key>CFBundleExecutable</key><string>$name</string>
  <key>CFBundleName</key><string>$name</string>
  <key>CFBundleDisplayName</key><string>$name</string>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
  <key>NSLocalNetworkUsageDescription</key><string>Find nearby OpenDisplay receivers over Wi-Fi.</string>
  <key>NSBonjourServices</key><array><string>_opensidecar._tcp</string></array>
</dict></plist>
PLIST
plutil -lint "$bundle/Info.plist" "$resources"/*.lproj/*.strings
codesign --force --sign - --requirements "=designated => identifier \"$id\"" \
  --entitlements Mac/OpenSidecarMac.entitlements "$stage/$name.app"
codesign --verify --deep --strict "$stage/$name.app"
if [[ -d "$app" ]]; then
  [[ "$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")" == "$id" ]] || exit 1
  mv "$app" "$stage/previous.app"
fi
mv "$stage/$name.app" "$app"
# Only the generated icon set and previous build are left in this staging directory.
if [[ -x /usr/bin/trash ]]; then /usr/bin/trash "$stage"; fi
echo "Built $app"
if [[ "$mode" == --build ]]; then exit; fi
if [[ "$mode" == --verify ]]; then
  ./run.sh -autostart NO -presentation dock
  sleep 2
  pgrep -x "$name"
else
  ./run.sh
fi
