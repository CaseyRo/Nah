#!/bin/sh
# Exports the iOS app icon PNGs (1024x1024, no alpha) from nah-icon.svg. Needs rsvg-convert and magick.
set -eu
cd "$(dirname "$0")"
out=../apps/ios/Nah/Assets.xcassets/AppIcon.appiconset
rm -f "$out/AppIcon.png"
rsvg-convert -w 1024 -h 1024 nah-icon.svg | magick png:- -alpha off -define png:color-type=2 "$out/AppIcon.png"
cp "$out/AppIcon.png" "$out/AppIcon-dark.png"
# tinted: iOS applies the tint to this white-on-near-black image
sed 's/#EE3423/#171514/' nah-icon.svg | rsvg-convert -w 1024 -h 1024 | magick png:- -alpha off -define png:color-type=2 "$out/AppIcon-tinted.png"
