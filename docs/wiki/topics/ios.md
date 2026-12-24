# Native iOS app

## Purpose [coverage: high -- 6 sources]

Sources span 2026-12-19 to 2026-12-24. The app is the interface prototype for Nah?: a native SwiftUI app for iPhone in `apps/ios`, built first so that the feed, the clock and the + can be felt on a phone before an MVP is built on them. Casey chose this after building several native iOS apps, and the reasoning is in the amendment to [ADR-0001](../../decisions/0001-flutter-over-pwa.md) and in [`PRODUCT.md`](../../../PRODUCT.md), Platform.

It does not replace the Flutter [app](mobile.md), which stays as the M1 walking skeleton and is not extended. Whether the MVP is native, and what that means for Android, is decided once the prototype has been used. Until then both exist, and only the Flutter app talks to the [server](server.md).

What is built is the first run and the opening screen, the feed with its days and clock, the +, focus, the composers for text, image, spot and audio, a person's page and Edit on your own, your circle, and ending a connection. It reaches phones through TestFlight. The [app README](../../../apps/ios/README.md) keeps that list current.

## Architecture [coverage: medium -- 3 sources]

The views take plain people and moments, so a real client can replace the mocked circle later without touching them. The code:

- [`Nah/Circle.swift`](../../../apps/ios/Nah/Circle.swift): every mocked person and moment. Nothing else holds moments or people.
- [`Nah/FeedView.swift`](../../../apps/ios/Nah/FeedView.swift) and [`Nah/MomentRow.swift`](../../../apps/ios/Nah/MomentRow.swift): the feed and one moment in it. [`Nah/Days.swift`](../../../apps/ios/Nah/Days.swift): the names of the days between them.
- [`Nah/FirstRun.swift`](../../../apps/ios/Nah/FirstRun.swift) and [`Nah/EditPage.swift`](../../../apps/ios/Nah/EditPage.swift): the questions a newcomer answers, and the same screens from Edit. [`Nah/Profile.swift`](../../../apps/ios/Nah/Profile.swift) keeps the answers, the only thing the app keeps, and puts you as you are now into the mocked circle.
- [`Nah/Voice.swift`](../../../apps/ios/Nah/Voice.swift): the voice recorder. One `AVAudioEngine` tap feeds the m4a, the on-device `SpeechTranscriber` and the live waveform; without on-device recognition the take has no transcript and nothing is sent anywhere. `-demoVoice YES` stands in for the microphone in tests.
- [`Nah/Composer.swift`](../../../apps/ios/Nah/Composer.swift): the composer, a sheet for image, spot and audio and the full screen for text, and its `Draft` (limits, when Post is on). Swiping down with something entered cannot dismiss the sheet; a pan watcher on the window asks to discard instead, because UIKit does not report the attempt for this sheet.
- [`Nah/Place.swift`](../../../apps/ios/Nah/Place.swift): where the person is, as words, for the composer's place and for a spot's list. One location per composer, and the coordinate never leaves this file. `-demoPlace` and `-demoSpots` stand in for it in tests.
- [`Nah/Plus.swift`](../../../apps/ios/Nah/Plus.swift): the + and its bloom.
- [`Nah/TimelineClock.swift`](../../../apps/ios/Nah/TimelineClock.swift): the clock in the lane, and the one that jumps ahead on a pull.
- [`Nah/Focus.swift`](../../../apps/ios/Nah/Focus.swift): a moment opened on its own, with [`FocusSong.swift`](../../../apps/ios/Nah/FocusSong.swift) for songs and [`FocusAudio.swift`](../../../apps/ios/Nah/FocusAudio.swift), the one player behind focus and the composers. [`Orientation.swift`](../../../apps/ios/Nah/Orientation.swift) lets only a landscape photo turn.
- [`Nah/Crop.swift`](../../../apps/ios/Nah/Crop.swift) and [`Nah/AppleMusic.swift`](../../../apps/ios/Nah/AppleMusic.swift): cropping a picked photo, and the one song Apple Music offers.
- [`Nah/PersonPage.swift`](../../../apps/ios/Nah/PersonPage.swift): one person's moments in the feed's own rows, and the question that ends a connection. [`Nah/CirclePage.swift`](../../../apps/ios/Nah/CirclePage.swift): your circle, whose places come from pure functions the unit tests check. Both are pushed from the feed, which owns the mocked circle, so an ended connection leaves every screen at once.
- [`Nah/Splash.swift`](../../../apps/ios/Nah/Splash.swift): the opening screen, on a fresh start only.
- [`Nah/StandIns.swift`](../../../apps/ios/Nah/StandIns.swift) and [`Nah/Theme.swift`](../../../apps/ios/Nah/Theme.swift): the drawn stand-ins and the design tokens from [`DESIGN.md`](../../../DESIGN.md).
- [`project.yml`](../../../apps/ios/project.yml): the xcodegen definition. The Xcode project is generated and never edited by hand.

## Talks To [coverage: medium -- 2 sources]

- **Apple**, for three things: the place lookup, once each time a composer opens with location access allowed; for a spot also the places around that position and those matching what is typed; and the preview of a song chosen from Apple Music, by its store id. Song previews are streamed from Apple too. Nothing else a person writes, and nothing they record or photograph, leaves the phone. The app keeps only the profile from the first run: encrypted while the phone is locked, left out of backups.
- **cmbp**, the Mac with Xcode, where it is built and tried by hand (Xcode 27, xcodegen and the iOS 27 simulators). cc1 has no Xcode.
- **TestFlight**, through Xcode Cloud on every merge to `main` that changes `apps/ios` (`./testflight.sh` on cmbp is the way by hand), under the bundle id `berlin.casey.nah`. The Flutter app's `works.cdit.nah` is a placeholder.

## Key Decisions [coverage: medium -- 3 sources]

Newest first.

- **2026-12-24:** where you are is a moment of its own, a spot, in words only and with who is there (Casey and Emma, after using the build). Naming people is a try-out: a reader sees only names from their own circle, and whether someone should be asked before being named is open (CDI-2482, the amendment to [ADR-0006](../../decisions/0006-three-moment-types.md)). To stay at four items in the +, voice and song share one, Audio.
- **2026-12-24:** the clock lost its second hand, moments got room, and every day on the feed starts with its name (Casey and Emma: the hand annoys quickly, the feed was too busy, and it was unclear which day one was in; CDI-2479 to CDI-2481).
- **2026-12-24:** a song in focus is half cover and half player, with its two actions the same size at the foot (Casey and Emma, CDI-2483).
- **2026-12-24:** from the fourth reaction on, your own moment shows one line of faces and kinds that opens everyone, and nothing counts them (CDI-2477, from the hundred friends).
- **2026-12-24:** the first answer stands only in the timeline until a second moment follows it, and then also under the name (Casey, CDI-2478). In Edit the prototype offers the first run again, which goes with the prototype.
- **2026-12-23:** a person can have a header photo behind their name (Casey, after using the page). It reverses "no cover photo" of September; a page without one shows no stand-in, so it asks nothing of anyone (CDI-2475).
- **2026-12-23:** a hundred friends was simulated before designing for it, and nothing was redesigned yet. What stops working is in CDI-2476: a day of 13 screens, reactions as a guest list, a wall with no way to find a name.
- **2026-12-22:** your circle is a ring around you up to twelve people and a wall of faces after that (Casey, from four drawn directions, board 13D). One single ring, because a second one would read as "less close"; a wall after that, because a ring of 150 has to be dragged to find anyone (CDI-2468).
- **2026-12-22:** ending a connection asks once and offers no undo, and the other person is not told: connecting again is the way back (CDI-2468, the `your-circle` spec of CDI-1883).
- **2026-12-22:** the status bar steps aside only for listening (a song, a voice moment) and a tap brings it back; it stays while writing, because Apple's guidelines hide it for media only (CDI-2453, CDI-2459).
- **2026-12-22:** the opening screen is the app's own, after a plain launch screen, and a tap skips it, because Apple's guidelines want no logo on the launch screen and nobody kept waiting (CDI-2452).
- **2026-12-22:** Apple Music permission is asked only on a tap on its own row, and only the one song is kept, so opening the composer never raises an alert (CDI-2456).
- **2026-12-22:** the composer's place fills itself in from the phone's location, and the person changes or removes it (Casey, COS-829; the amendment to [ADR-0006](../../decisions/0006-three-moment-types.md)).
- **2026-12-19:** the interface is built first as a native SwiftUI app for iPhone on mocked data, with the Flutter app left as it is and not yet replaced (CDI-2444, the amendment to [ADR-0001](../../decisions/0001-flutter-over-pwa.md)).

## Running It [coverage: medium -- 2 sources]

On cmbp, from a worktree of the branch and from `apps/ios`, the [app README](../../../apps/ios/README.md) has the commands: `./run.sh` generates the project, builds and installs on a simulator, and takes `small`, `large`, `test` and `uitest`. The script creates and uses only its own simulators, named `Nah standard`, `Nah small` and `Nah large`, and never touches another one. Words after the size reach the app as launch arguments.

## Gotchas [coverage: medium -- 3 sources]

- **It builds only on cmbp and in Xcode Cloud.** On any other machine there is nothing to run.
- **The circle is mocked.** Nothing in it is a real person, and of what you do only your profile survives a relaunch. DEBUG builds apply it only with `-firstRun YES`, so a test never meets it by accident.
- **The first run is for new installations only.** Someone who updates never sees it by itself; Edit on your own page is the way to it (2026-12-24).
- **A MapKit search region is only a hint.** "cafe" typed in Prenzlauer Berg found Potsdam until the region was made required (2026-12-24).
- **What was posted or pulled since launch is a list of its own** (`added` in `FeedView.swift`), beside the circle. Whatever changes the circle, such as ending a connection or an edited profile, must change it too (2026-12-24).
- **Faces, photos and covers are stand-ins**, and the five reactions are simple drawings, not the real illustrations; the [app README](../../../apps/ios/README.md) lists them.
- **Never put `accessibilityHidden(condition)` on an ancestor of something hidden.** While the condition is false it un-hides everything hidden inside, and the clock's invisible date then covers the feed for VoiceOver. What lies on top is made modal instead. XCUITest lists hidden elements too, so the UI tests read the app's own list, `-axDump` (2026-12-22).
- **System callbacks arrive on background queues.** A closure that belongs to the main actor crashes there, on the phone and not in the simulator: that was the first crash of the voice composer (CDI-2448, 2026-12-22).
- **Hiding the navigation bar switches off the swipe back** from the left edge; `EdgeSwipeBack` in `PersonPage.swift` turns it on again (2026-12-22).
- **Your circle has a hidden way to try other sizes:** a long press on its title steps through 6, 9, 12, 13, 40 and 100 people, in Release builds too, and the feed follows (`Nah/Hundred.swift`). It goes when real circles arrive.
- **What changes on every scroll frame may not be `@State` of the feed:** it makes every row again, which a hundred friends turned into frames of 200 ms. The scroll position lives in an observable only the clock reads (`Scrolled` in `FeedView.swift`, 2026-12-23). A person's page still does it the old way, five moments at a time.
- **Only a phone proves** on-device speech, Apple Music, other apps' audio resuming and 120Hz.
- **2026-12-23: Apple's API does not show everything about a cloud workflow.** The post-action "TestFlight Internal Testing", which gives each build to the test group, exists only in App Store Connect and Xcode. Without it a build arrives in TestFlight as "ready to test" and no phone gets it, also when the group takes all builds. Make a new TestFlight workflow there, or copy it by hand.
- **2026-12-23: a push can get no cloud run.** A pull request without a check on its last commit is not green; start the run in App Store Connect.
- **2026-12-23: in the cloud, `tap()` can miss a round button.** With large text on the screen it picked a corner of the +'s square frame, so the composer tests tap its centre. On cmbp it does not happen; why is not known.
- **The permission tests skip themselves** until the simulator has answered the permission, so read the skipped lines before calling a run complete.

## Sources

- [apps/ios/README.md](../../../apps/ios/README.md)
- [apps/ios/project.yml](../../../apps/ios/project.yml)
- [apps/ios/run.sh](../../../apps/ios/run.sh)
- [docs/decisions/0001-flutter-over-pwa.md](../../decisions/0001-flutter-over-pwa.md)
- [PRODUCT.md](../../../PRODUCT.md)
- [DESIGN.md](../../../DESIGN.md)
