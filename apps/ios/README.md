# Nah? for iPhone

The native SwiftUI app, built as an interface prototype. Every person and moment in it is mocked and lives in `Nah/Circle.swift`; it makes no network request and keeps nothing. iOS 27, iPhone, portrait.

## Run it

On the Mac that has Xcode (cMBP), from this folder:

```sh
./run.sh            # standard: iPhone 18 Pro
./run.sh small      # iPhone 17e
./run.sh large      # iPhone 18 Pro Max
./run.sh standard -leftHand YES   # words after the size go to the app as launch arguments
./run.sh test       # unit tests
./run.sh uitest     # UI tests
```

It generates the Xcode project (`xcodegen`), builds into `build/`, and installs on its own simulators, `Nah standard`, `Nah small` and `Nah large`, which it creates on first use. It never touches another simulator.

## Stand-ins

- Faces are initials on Pomegranate Light, DESIGN.md's fallback.
- Photos and album artwork are drawn placeholders (a sky and sea, a night sky), varied by a seed.
- The five reactions are simple drawn faces and a heart, not the real illustrations.
- Time is a fixed 24-hour `HH:mm`.

## Not built yet

The clock (`TimelineClock.swift` is an empty seam), the + and its bloom (`Plus.swift` draws only the disc), reacting, focus, the composer, pull to refresh, a person's page, your circle, the first run, the app icon and TestFlight.
