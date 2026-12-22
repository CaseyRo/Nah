#!/bin/sh
# Archive and upload a build to TestFlight. Run on cMBP (Xcode work never runs
# on cc1). Same recipe as ~/dev/hauswetter/apple/testflight.sh, without entitlements.
# Signing comes from 1Password: "App Store Connect API key" in "terminal access".
set -eu
# cMBP idles to sleep during a long xcodebuild over ssh and drops the connection: run the whole script under caffeinate.
[ -n "${NAH_CAFFEINATED:-}" ] || NAH_CAFFEINATED=1 exec caffeinate -i "$0" "$@"

cd "$(dirname "$0")"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
export PATH="/opt/homebrew/bin:$PATH"
item="op://terminal access/App Store Connect API key"
key=$(mktemp); trap 'rm -f "$key"' EXIT
op read --out-file "$key" --force "$item/authkey" >/dev/null
auth="-allowProvisioningUpdates -authenticationKeyPath $key -authenticationKeyID $(op read "$item/key id") -authenticationKeyIssuerID $(op read "$item/issuer id")"
./fetch-songs.sh
xcodegen generate
# The build number is the time, so every upload is newer than the last.
xcodebuild -project Nah.xcodeproj -scheme Nah -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath build -archivePath build/Nah.xcarchive \
  CURRENT_PROJECT_VERSION="$(date +%Y%m%d%H%M)" CODE_SIGNING_ALLOWED=NO archive
xcodebuild -exportArchive -archivePath build/Nah.xcarchive \
  -exportOptionsPlist ExportOptions.plist -exportPath build/export $auth
