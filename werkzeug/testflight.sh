#!/bin/zsh
# Builds the app for TestFlight, checks the archive and uploads it when told to.
#
#   werkzeug/testflight.sh                         archive and check only, nothing leaves the Mac
#   werkzeug/testflight.sh --profil                the same, but Xcode may register the bundle ID with Apple and fetch the
#                                                  profile for signing. Needed once for every new bundle ID
#   werkzeug/testflight.sh --hochladen <Archiv>    upload an archive that was checked before
#
# The archive lands where Xcode looks for it: Window > Organizer shows it and can upload it as well.
# Uploading needs an Apple account in Xcode > Settings > Accounts, or a key for App Store Connect in the variables
# ASC_KEY_PATH, ASC_KEY_ID and ASC_ISSUER_ID. Xcode then registers the bundle ID and creates certificates if they are missing.
set -eu -o pipefail

sterben() { print -u2 -- "$1"; exit 1 }
wurzel=${0:A:h:h}

pruefen() {
  local app=$1/Products/Applications/KnappDaneben.app info
  info=$app/Info.plist
  [[ -f $info ]] || sterben "In $1 steckt keine App."
  wert() { /usr/libexec/PlistBuddy -c "Print :$1" "$info" 2>/dev/null || true }
  [[ $(wert ITSAppUsesNonExemptEncryption) == false ]] || sterben "ITSAppUsesNonExemptEncryption fehlt in der Info.plist."
  for name in NSCameraUsageDescription NSMicrophoneUsageDescription NSSpeechRecognitionUsageDescription; do
    [[ -n $(wert $name) ]] || sterben "$name fehlt in der Info.plist."
  done
  [[ -f $app/PrivacyInfo.xcprivacy ]] || sterben "PrivacyInfo.xcprivacy fehlt in der App."
  [[ -d $1/dSYMs/KnappDaneben.app.dSYM ]] || sterben "Die Symbole für Absturzberichte fehlen."
  codesign --verify --strict "$app" || sterben "Die Signatur stimmt nicht."
  # Finger.swift reaches into AppKit by name. That is for the demo on the Mac and must never get to Apple.
  # Into a file first: with pipefail, grep -q would end strings early and hide what it found
  local worte=$(mktemp)
  strings -a "$app/KnappDaneben" > "$worte"
  if grep -q "mouseEventWithType" "$worte"; then rm -f "$worte"; sterben "Code der Mac-Demo steckt in der App."; fi
  rm -f "$worte"
  print "Geprüft: $(wert CFBundleDisplayName) $(wert CFBundleShortVersionString) ($(wert CFBundleVersion)), $(wert CFBundleIdentifier)"
}

schluessel=()
if [[ -n ${ASC_KEY_PATH:-} ]]; then
  schluessel=(-authenticationKeyPath "${ASC_KEY_PATH:A}" -authenticationKeyID "${ASC_KEY_ID:?fehlt}" -authenticationKeyIssuerID "${ASC_ISSUER_ID:?fehlt}")
fi

if [[ ${1:-} == --hochladen ]]; then
  [[ $# -eq 2 ]] || sterben "So geht es: $0 --hochladen <Archiv>"
  pruefen "${2:A}"
  xcodebuild -exportArchive -archivePath "${2:A}" -exportOptionsPlist "$wurzel/werkzeug/testflight.plist" -allowProvisioningUpdates $schluessel
  exit
fi
anmelden=()
if [[ ${1:-} == --profil ]]; then anmelden=(-allowProvisioningUpdates $schluessel); shift; fi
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
