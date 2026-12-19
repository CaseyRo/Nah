# Native iOS interface prototype

Linear: [CDI-2444](https://linear.app/cdit/issue/CDI-2444)

## Why

The feed, the clock, the + and focus are settled in `DESIGN.md` and on the Paper boards, and none of it has ever run on a phone. The M1 app is one plain Flutter screen that uses neither. Casey has since built several native iOS apps and wants to feel Nah?'s interface before an MVP is built on it, so the interface comes first, with every person and moment mocked.

## What Changes

- A native SwiftUI app for iOS 27 in `apps/ios`, iPhone only, built and run on cMBP.
- Every person and moment is mocked inside the app. Nothing talks to the server, and nothing is stored.
- First slice: the two-lane feed with its four moment types, the timeline clock riding the lane, and the + with its bloom, to the values in `DESIGN.md` and boards 01, 02 and 04.
- Later slices, in this same change once the first one feels right: focus, the composer, your circle, a person's page, the first run.
- The mocked app reaches Casey's own phone through TestFlight, under the bundle id `berlin.casey.nah`.
- Layout is checked on the current iPhone sizes, not only the 390 by 844 frame the feed was drawn at.
- **BREAKING** for ADR-0001: Casey chose SwiftUI over Flutter for this on 2026-12-19. The ADR gets a dated note. `apps/mobile` stays where it is and is not extended; Android has no path until Casey decides again.

## Capabilities

### New Capabilities

- `ios-app`: the native iPhone app: what it runs on, that it can show a whole mocked circle with no server, and that its layout holds across phone and text sizes.

### Modified Capabilities

None. The app implements `feed` (cdi-1884-moments) and `radial-menu`, `app-shell` and `design-system` (cdi-1882-core-identity) as they stand. Those changes are still open, so their requirements are read there, not restated here.

## Impact

- New: `apps/ios` (a generated Xcode project, Swift sources, the Nunito font file).
- Docs: a dated note on ADR-0001, the Platform line in `PRODUCT.md`, and the wiki's mobile topic.
- No change to `apps/server`, `apps/mobile` or the deploy.
- No new service and no dependency beyond the font. No analytics, as `app-shell` requires.
