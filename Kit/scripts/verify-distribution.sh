#!/bin/bash
# Inspect the packaged app without installing or launching it.
set -eu
export PATH=/usr/bin:/bin:/usr/sbin:/sbin LC_ALL=C

fail() { echo "error: $1" >&2; exit 1; }
usage() {
    echo "Usage: ${0##*/} [--local] IMAGE.dmg [EXPECTED_VERSION]" >&2
    echo "Defaults to the checkout's Release version. --local is NOT a distribution check." >&2
    exit "${1:-2}"
}

mode=distribution
case ${1:-} in
    -h|--help) usage 0 ;;
    --local) mode=local; shift ;;
esac
[[ $# -eq 1 || $# -eq 2 ]] || usage
[[ -n $1 && $1 != -* ]] || usage
[[ $OSTYPE == darwin* ]] || fail "Verification requires macOS and Xcode command-line tools."
image=$1
[[ $image == /* ]] || image=$PWD/$image
[[ -f $image && -r $image ]] || fail "Expected a readable disk image."

if [[ $# -eq 2 ]]; then
    expected=$2
else
    root=$(cd "$(dirname "$0")/../.." && pwd -P)
    expected=$(/usr/libexec/PlistBuddy -c 'Print :objects:9A141107229E721200D29793:buildSettings:MARKETING_VERSION' \
        "$root/MacStats.xcodeproj/project.pbxproj") || fail "Cannot read the Release version; specify EXPECTED_VERSION."
fi
[[ $expected =~ ^[0-9]+([.][0-9]+){0,2}$ ]] || fail "Invalid expected version."
hdiutil verify -quiet "$image" </dev/null || fail "Disk image verification failed."

# An already attached image may not mount here. Never detach by name or device
# guessed from hdiutil output, and never recursively remove a mount point.
mounted() {
    local device
    [[ -d $volume && ! -L $volume ]] && device=$(stat -f %d "$volume") && [[ $device != "$parent_device" ]]
}
cleanup() {
    trap - EXIT
    trap '' HUP INT TERM
    if mounted; then
        hdiutil detach -quiet "$volume" || fail "Could not detach $volume; eject it manually."
    fi
    if [[ -d $volume ]]; then rmdir "$volume"; fi
    rmdir "$work"
}
parent_device=$(stat -f %d /private/tmp)
work=$(mktemp -d /private/tmp/macstats-verify.XXXXXXXX)
volume=$work/volume
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
mkdir "$volume"
hdiutil attach -quiet -readonly -nobrowse -noautoopen -mountpoint "$volume" "$image" </dev/null || fail "Could not attach disk image."
mounted || fail "Image did not mount at the private mount point."

app=$volume/MacStats.app
for item in "$volume"/*; do
    [[ $item == "$app" || $item == "$volume/Applications" ]] || fail "Unexpected visible item in disk image."
done
[[ -L $volume/Applications && $(readlink "$volume/Applications") == /Applications ]] || fail "Expected an Applications symlink to /Applications."
for dir in "$app" "$app/Contents" "$app/Contents/MacOS"; do
    [[ ! -L $dir && -d $dir ]] || fail "Missing or linked MacStats.app bundle directory."
done
plist=$app/Contents/Info.plist
binary=$app/Contents/MacOS/MacStats
[[ ! -L $plist && -f $plist ]] || fail "Missing or linked app Info.plist."
[[ ! -L $binary && -f $binary && -x $binary ]] || fail "Missing, linked or non-executable MacStats binary."
info() { /usr/libexec/PlistBuddy -c "Print :$1" "$plist"; }
[[ $(info CFBundleIdentifier) == vc.harshith.macstats ]] || fail "Unexpected bundle identifier."
[[ $(info CFBundlePackageType) == APPL && $(info CFBundleExecutable) == MacStats ]] || fail "Unexpected app type or executable."
[[ $(info CFBundleShortVersionString) == "$expected" ]] || fail "App version does not match $expected."
build=$(info CFBundleVersion) || fail "Missing build number."
[[ $build =~ ^[0-9]+([.][0-9]+){0,2}$ ]] || fail "Invalid build number."
widget=$app/Contents/PlugIns/WidgetsExtension.appex
[[ -d $widget && ! -L $widget ]] || fail "Missing or linked widget extension."
widget_plist=$widget/Contents/Info.plist
[[ -f $widget_plist && ! -L $widget_plist ]] || fail "Missing or linked widget Info.plist."
[[ $(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$widget_plist") == "$expected" &&
   $(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$widget_plist") == "$build" ]] || fail "Widget and app version or build differ."
architectures=$(lipo -archs "$binary") || fail "Cannot inspect executable architectures."
for arch in arm64 x86_64; do
    [[ " $architectures " == *" $arch "* ]] || fail "Missing $arch in universal executable."
done
codesign --verify --deep --strict --all-architectures "$app" || fail "App signature verification failed."

if [[ $mode == distribution ]]; then
    # Check the app's Apple Developer ID CA and Application leaf, not a display name.
    requirement='identifier "vc.harshith.macstats" and anchor apple generic
        and certificate 1[field.1.2.840.113635.100.6.2.6]
        and certificate leaf[field.1.2.840.113635.100.6.1.13]'
    codesign --verify --all-architectures -R="$requirement" "$app" || fail "Developer ID Application signature required."
    xcrun stapler validate "$app" || fail "Expected a valid notarization ticket stapled to MacStats.app."
    assessment=$(spctl --assess --type execute --ignore-cache --no-cache --verbose=4 "$app" 2>&1) || fail "Gatekeeper rejected MacStats.app."
    [[ $'\n'"$assessment"$'\n' == *$'\nsource=Notarized Developer ID\n'* ]] || fail "Gatekeeper did not confirm Notarized Developer ID."
fi

cleanup
if [[ $mode == local ]]; then
    echo "MacStats $expected ($build): local package checks only. NOT a distribution pass; Developer ID, notarization and Gatekeeper were not checked."
else
    echo "MacStats $expected ($build): distribution checks passed (Notarized Developer ID, Gatekeeper accepted)."
fi
