#!/bin/sh
# Runs ON cmbp, from the worktree. ./capture.sh build | ./capture.sh rec <MotionCapture test> <out.mov> | ./capture.sh look <light|dark>
# Films "Nah standard" (NAH_SIM="Nah small" for another of ours) while the XCUITest in NahUITests/MotionCapture.swift drives the drags.
set -eu
[ -n "${NAH_CAPTURED:-}" ] || NAH_CAPTURED=1 exec env NAH_CAPTURED=1 caffeinate -i "$0" "$@"
cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:$PATH"
udid=$(xcrun simctl list devices | sed -n "s/^ *${NAH_SIM:-Nah standard} (\([0-9A-F-]*\)).*/\1/p" | head -1)
case $1 in
  build)
    xcodegen generate --quiet
    xcrun simctl bootstatus "$udid" -b >/dev/null
    xcodebuild build-for-testing -quiet -project Nah.xcodeproj -scheme Nah -destination "id=$udid" -derivedDataPath build ;;
  look)  # a clean status bar, and the appearance
    xcrun simctl status_bar "$udid" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
    xcrun simctl ui "$udid" appearance "$2" ;;
  rec)
    rm -f "$3"
    xcrun simctl io "$udid" recordVideo --codec h264 --force "$3" 2>/dev/null &
    rec=$!
    sleep 2
    rc=0
    TEST_RUNNER_NAH_CAPTURE=1 xcodebuild test-without-building -project Nah.xcodeproj -scheme Nah -destination "id=$udid" -derivedDataPath build -collect-test-diagnostics never \
      -only-testing:NahUITests/MotionCapture/"$2" > build/capture.log 2>&1 || rc=$?
    kill -INT $rec; wait $rec 2>/dev/null || true
    grep -E "error:|TEST (SUCCEEDED|FAILED)|Executed" build/capture.log | tail -3
    exit $rc ;;
esac
