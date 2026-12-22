# Native iOS app

## Purpose [coverage: high -- 6 sources]

Sources span 2026-12-19. The app is the interface prototype for Nah?: a native SwiftUI app for iPhone in `apps/ios`, built first so that the feed, the clock and the + can be felt on a phone before an MVP is built on them. Casey chose this after building several native iOS apps, and the reasoning is in the amendment to [ADR-0001](../../decisions/0001-flutter-over-pwa.md) and in [`PRODUCT.md`](../../../PRODUCT.md), Platform.

It does not replace the Flutter [app](mobile.md), which stays as the M1 walking skeleton and is not extended. Whether the MVP is native, and what that means for Android, is decided once the prototype has been used. Until then both exist, and only the Flutter app talks to the [server](server.md).

What is built is the feed, the + with its bloom, and the text, photo, music and voice composers. A person's page, your circle, the first run, the app icon and TestFlight are not. The [app README](../../../apps/ios/README.md) keeps that list current.

## Architecture [coverage: medium -- 3 sources]

The views take plain people and moments, so a real client can replace the mocked circle later without touching them. The code:

- [`Nah/Circle.swift`](../../../apps/ios/Nah/Circle.swift): every mocked person and moment. Nothing else holds data.
- [`Nah/FeedView.swift`](../../../apps/ios/Nah/FeedView.swift) and [`Nah/MomentRow.swift`](../../../apps/ios/Nah/MomentRow.swift): the feed and one moment in it.
- [`Nah/Voice.swift`](../../../apps/ios/Nah/Voice.swift): the voice recorder. One `AVAudioEngine` tap feeds the m4a, the on-device `SpeechTranscriber` and the live waveform; without on-device recognition the take has no transcript and nothing is sent anywhere. `-demoVoice YES` stands in for the microphone in tests.
- [`Nah/Composer.swift`](../../../apps/ios/Nah/Composer.swift): the composer sheet and its `Draft` (limits, when Post is on). Swiping down with something entered cannot dismiss the sheet; a pan watcher on the window asks to discard instead, because UIKit does not report the attempt for this sheet.
- [`Nah/Place.swift`](../../../apps/ios/Nah/Place.swift): where the person is, as words, for the composer's place. One location, one MapKit lookup, and the coordinate is dropped there. `-demoPlace` stands in for it in tests.
- [`Nah/Plus.swift`](../../../apps/ios/Nah/Plus.swift): the + and its bloom.
- [`Nah/TimelineClock.swift`](../../../apps/ios/Nah/TimelineClock.swift): an empty seam for the clock.
- [`Nah/StandIns.swift`](../../../apps/ios/Nah/StandIns.swift) and [`Nah/Theme.swift`](../../../apps/ios/Nah/Theme.swift): the drawn stand-ins and the design tokens from [`DESIGN.md`](../../../DESIGN.md).
- [`project.yml`](../../../apps/ios/project.yml): the xcodegen definition. The Xcode project is generated and never edited by hand.

## Talks To [coverage: medium -- 2 sources]

- **Apple's place lookup**, once each time a composer opens with location access allowed. Nothing else leaves the phone, and the app keeps nothing.
- **cmbp**, the Mac with Xcode, which is the only place it builds (Xcode 27, xcodegen and the iOS 27 simulators). cc1 has no Xcode.
- **TestFlight**, later, under the bundle id `berlin.casey.nah`. The Flutter app's `works.cdit.nah` is a placeholder.

## Key Decisions [coverage: medium -- 3 sources]

Newest first.

- **2026-12-22:** the composer's place fills itself in from the phone's location, and the person changes or removes it (Casey, COS-829; the amendment to [ADR-0006](../../decisions/0006-three-moment-types.md)).
- **2026-12-19:** the interface is built first as a native SwiftUI app for iPhone on mocked data, with the Flutter app left as it is and not yet replaced (CDI-2444, the amendment to [ADR-0001](../../decisions/0001-flutter-over-pwa.md)).

## Running It [coverage: medium -- 2 sources]

On cmbp, from a worktree of the branch and from `apps/ios`, the [app README](../../../apps/ios/README.md) has the commands: `./run.sh` generates the project, builds and installs on a simulator, and takes `small`, `large`, `test` and `uitest`. The script creates and uses only its own simulators, named `Nah standard`, `Nah small` and `Nah large`, and never touches another one. Words after the size reach the app as launch arguments.

## Gotchas [coverage: medium -- 3 sources]

- **It builds only on cmbp.** On any other machine there is nothing to run.
- **The circle is mocked.** Nothing in it is a real person, and nothing you do survives a relaunch.
- **Photos, faces, artwork and reactions are drawn stand-ins.** Faces are initials on Pomegranate Light, the `DESIGN.md` fallback; the five reactions are simple drawn faces and a heart, not the real illustrations. Time is a fixed 24-hour `HH:mm`.
- **The build uses a generic simulator destination** because Xcode's own device lookup fails when its CoreSimulator component is out of date (a comment in `run.sh`).

## Sources

- [apps/ios/README.md](../../../apps/ios/README.md)
- [apps/ios/project.yml](../../../apps/ios/project.yml)
- [apps/ios/run.sh](../../../apps/ios/run.sh)
- [docs/decisions/0001-flutter-over-pwa.md](../../decisions/0001-flutter-over-pwa.md)
- [PRODUCT.md](../../../PRODUCT.md)
- [DESIGN.md](../../../DESIGN.md)
