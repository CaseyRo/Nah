#!/bin/sh
# Xcode Cloud runs this after cloning. The Xcode project, the mock songs and their covers are not committed,
# so they are made here before Xcode Cloud looks for the Nah scheme.
set -eu
brew install xcodegen jq
cd "$(dirname "$0")/.."
./fetch-songs.sh
xcodegen generate
