# Brand

- `nah-logo.svg`: the logo master, the wordmark "Nah?" in Text 1 with the dot of the question mark in Pomegranate.
- `nah-logo-dark.svg`: the same for dark grounds.
- `nah-icon.svg`: the app icon master, the wordmark in white on Pomegranate.
- The SVGs are the masters; every raster is exported from them (`export.sh` does the iOS icon PNGs), never drawn by hand.
- The glyph outlines are Nunito 700 (SIL OFL).
- `nah-wordmark-body.svg` and `nah-wordmark-dot.svg`: `nah-logo.svg` split in two, the question mark's dot in one and the other four glyphs in the other, same viewBox, one colour each (black, used as template images the app tints). Made by copying the path elements; re-split when the master changes.
