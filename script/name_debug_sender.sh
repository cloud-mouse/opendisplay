#!/bin/bash
# Finder uses localized names when the unlocalized display name still
# matches the .app on disk. Keep the bundle path, identifier and executable.
set -euo pipefail
resources=${1:?Missing sender resources directory}
for locale in en zh-Hans; do
    strings="$resources/$locale.lproj/InfoPlist.strings"
    plutil -convert binary1 "$strings"
    plutil -replace CFBundleName -string '随身副屏' "$strings"
    plutil -replace CFBundleDisplayName -string '随身副屏' "$strings"
done
