#!/bin/zsh
# Builds the app for TestFlight, checks the archive and uploads it when told to.
#
#   werkzeug/testflight.sh                         archive and check only, nothing leaves the Mac
#   werkzeug/testflight.sh --profil                the same, but Xcode may register the bundle ID with Apple and fetch the
#                                                  profile for signing. Needed once for every new bundle ID
#   werkzeug/testflight.sh --hochladen <Archiv>    upload an archive that was checked before, wait for Apple, fill in
#                                                  "Zu testen" and hand the build to the internal group (testflight.mjs)
#
# The archive lands where Xcode looks for it: Window > Organizer shows it and can upload it as well.
# Signing needs an Apple account in Xcode > Settings > Accounts. Uploading needs a key for App Store Connect, kept outside
# the repository: ~/.appstoreconnect/private_keys/AuthKey_<ID>.p8 and the issuer ID in ~/.appstoreconnect/issuer.
# With several keys ASC_KEY_ID says which one, ASC_ISSUER_ID replaces the file.
set -eu -o pipefail

sterben() { print -u2 -- "$1"; exit 1 }
wurzel=${0:A:h:h}
# Exporting fails with "Copy failed" when xcodebuild finds the rsync of Homebrew first
werkzeugpfad=/usr/bin:/bin:/usr/sbin:/sbin:$PATH

pruefen() {
  local app=$1/Products/Applications/KnappDaneben.app
  info=$app/Info.plist
  [[ -f $info ]] || sterben "In $1 steckt keine App."
  wert() { /usr/libexec/PlistBuddy -c "Print :$1" "$info" 2>/dev/null || true }
  [[ $(wert ITSAppUsesNonExemptEncryption) == false ]] || sterben "ITSAppUsesNonExemptEncryption fehlt in der Info.plist."
  for name in NSCameraUsageDescription NSMicrophoneUsageDescription NSSpeechRecognitionUsageDescription; do
    [[ -n $(wert $name) ]] || sterben "$name fehlt in der Info.plist."
  done
  [[ -f $app/PrivacyInfo.xcprivacy ]] || sterben "PrivacyInfo.xcprivacy fehlt in der App."
  [[ -d $1/dSYMs/KnappDaneben.app.dSYM ]] || sterben "Die Symbole für Absturzberichte fehlen."
  [[ $(wert CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconName) == AppIcon && -f $app/Assets.car ]] || sterben "Das App-Icon fehlt."
  codesign --verify --strict "$app" || sterben "Die Signatur stimmt nicht."
  # Finger.swift reaches into AppKit by name. That is for the demo on the Mac and must never get to Apple.
  # Into a file first: with pipefail, grep -q would end strings early and hide what it found
  local worte=$(mktemp)
  strings -a "$app/KnappDaneben" > "$worte"
  if grep -q "mouseEventWithType" "$worte"; then rm -f "$worte"; sterben "Code der Mac-Demo steckt in der App."; fi
  rm -f "$worte"
  print "Geprüft: $(wert CFBundleDisplayName) $(wert CFBundleShortVersionString) ($(wert CFBundleVersion)), $(wert CFBundleIdentifier)"
}

if [[ ${1:-} == --hochladen ]]; then
  [[ $# -eq 2 ]] || sterben "So geht es: $0 --hochladen <Archiv>"
  pruefen "${2:A}"
  # Fails early when the key or the entry in App Store Connect is missing
  node "$wurzel/werkzeug/testflight.mjs" --pruefen
  ausgabe=$(mktemp -d)
  trap 'rm -rf -- "$ausgabe"' EXIT
  PATH=$werkzeugpfad xcodebuild -exportArchive -archivePath "${2:A}" -exportPath "$ausgabe" \
    -exportOptionsPlist "$wurzel/werkzeug/testflight.plist" -allowProvisioningUpdates -quiet
  node "$wurzel/werkzeug/testflight.mjs" "$ausgabe"/*.ipa "$(wert CFBundleShortVersionString)" "$(wert CFBundleVersion)"
  exit
fi
anmelden=()
if [[ ${1:-} == --profil ]]; then anmelden=(-allowProvisioningUpdates); shift; fi
[[ $# -eq 0 ]] || sterben "So geht es: $0 [--profil | --hochladen <Archiv>]"

# What is uploaded has to be found again later
[[ -z $(git -C "$wurzel" status --porcelain) ]] || sterben "Es gibt Änderungen, die nicht eingecheckt sind."
[[ -f $wurzel/Config/Local.xcconfig ]] || sterben "Config/Local.xcconfig mit der Team-ID fehlt."

arbeit=$(mktemp -d)
trap 'rm -rf -- "$arbeit"' EXIT
archiv=~/Library/Developer/Xcode/Archives/$(date +%Y-%m-%d)/"Knapp daneben $(git -C "$wurzel" rev-parse --short HEAD).xcarchive"
xcodebuild -project "$wurzel/KnappDaneben.xcodeproj" -scheme KnappDaneben -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath "$arbeit/bau" -archivePath "$archiv" -quiet $anmelden archive
pruefen "$archiv"
print "Archiv: $archiv"
print "Hochladen: $0 --hochladen ${(q-)archiv}"
