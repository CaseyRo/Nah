#!/bin/sh
# Runs ON cmbp, from the worktree. ./run.sh [standard|small|large|test|uitest] [launch arguments...]
# Uses only its own simulators ("Nah standard", "Nah small", "Nah large", or NAH_SIM="Nah ..."); never touches another one.
set -eu
# cMBP idles to sleep during a long xcodebuild over ssh and drops the connection: run the whole script under caffeinate.
[ -n "${NAH_CAFFEINATED:-}" ] || NAH_CAFFEINATED=1 exec caffeinate -i "$0" "$@"

cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:$PATH"

size=${1:-standard}
[ $# -gt 0 ] && shift
case $size in
  standard|test|uitest) type=com.apple.CoreSimulator.SimDeviceType.iPhone-18-Pro; name="Nah standard" ;;
  small) type=com.apple.CoreSimulator.SimDeviceType.iPhone-17e; name="Nah small" ;;
  large) type=com.apple.CoreSimulator.SimDeviceType.iPhone-18-Pro-Max; name="Nah large" ;;
  *) echo "usage: ./run.sh [standard|small|large|test|uitest] [launch arguments]" >&2; exit 2 ;;
esac

name=${NAH_SIM:-$name}  # a parallel run names a simulator of its own
udid=$(xcrun simctl list devices | sed -n "s/^ *$name (\([0-9A-F-]*\)).*/\1/p" | head -1)
if [ -z "$udid" ]; then
  runtime=$(xcrun simctl list runtimes | awk '$NF ~ /SimRuntime\.iOS-27-[0-9]+$/ {print $NF}' | tail -1)
  udid=$(xcrun simctl create "$name" "$type" "$runtime")
fi

./fetch-songs.sh
xcodegen generate --quiet
if [ "$size" = test ] || [ "$size" = uitest ]; then
  xcrun simctl bootstatus "$udid" -b >/dev/null
  rc=0
  if [ "$size" = test ]; then
    # The test of the real Apple Music permission call is skipped until the permission is answered.
    xcodebuild build -quiet -project Nah.xcodeproj -scheme Nah -destination "id=$udid" -derivedDataPath build
    xcrun simctl install "$udid" build/Build/Products/Debug-iphonesimulator/Nah.app
    xcrun simctl privacy "$udid" grant media-library berlin.casey.nah
  fi
  xcodebuild test -project Nah.xcodeproj -scheme Nah -destination "id=$udid" -derivedDataPath build \
    -collect-test-diagnostics never -only-testing:$([ "$size" = test ] && echo NahTests || echo NahUITests) > build/test.log 2>&1 || rc=$?
  grep -E "✔|✘|Test run|Test Case .*(passed|failed)|error:|Executed|TEST (SUCCEEDED|FAILED)" build/test.log || true
  exit $rc
fi

xcrun simctl bootstatus "$udid" -b >/dev/null
xcodebuild build -quiet -project Nah.xcodeproj -scheme Nah -destination "id=$udid" -derivedDataPath build
xcrun simctl install "$udid" build/Build/Products/Debug-iphonesimulator/Nah.app
xcrun simctl launch --terminate-running-process "$udid" berlin.casey.nah "$@"
echo "Running on $name ($udid)"
