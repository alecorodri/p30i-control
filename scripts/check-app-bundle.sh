#!/bin/bash
# Check the built app's public identity and embedded resources.
set -euo pipefail

app=${1:?Usage: check-app-bundle.sh path/to/soundcore_mac_control.app}
info="$app/Contents/Info.plist"
read_key() { /usr/libexec/PlistBuddy -c "Print :$1" "$2"; }
expect() {
    if [[ $1 != "$2" ]]; then
        printf 'Expected %s, got %s\n' "$2" "$1" >&2
        exit 1
    fi
}

expect "$(basename "$app")" soundcore_mac_control.app
expect "$(read_key CFBundleDisplayName "$info")" 'Soundcore Mac Control'
expect "$(read_key CFBundleIdentifier "$info")" com.aleco.p30icontrol
expect "$(read_key LSUIElement "$info")" true
icon=$(read_key CFBundleIconFile "$info")
if [[ ! -s "$app/Contents/Resources/${icon%.icns}.icns" ]]; then
    printf 'Missing compiled app icon: %s\n' "$icon" >&2
    exit 1
fi
widget="$app/Contents/PlugIns/SoundcoreMacControlWidgetExtension.appex/Contents/Info.plist"
expect "$(read_key CFBundleIdentifier "$widget")" com.aleco.p30icontrol.widget
printf 'Verified app identity, icon, and embedded widget.\n'
