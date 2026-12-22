## Purpose

The native iPhone app: what it runs on, how it shows Nah? with no server behind it, and what holds across phone and text sizes.

## ADDED Requirements

### Requirement: A native iPhone app

Nah? on iPhone SHALL be a native app that runs on iOS 27 and later, in portrait, and follows the system's light or dark appearance. Its screens SHALL follow the `feed`, `radial-menu`, `app-shell` and `design-system` capabilities and the values in `DESIGN.md`.

#### Scenario: Opening the app

- **WHEN** a person opens the app on an iPhone running iOS 27
- **THEN** the feed is the whole screen, with the header above it and the + in its corner

#### Scenario: Switching appearance

- **WHEN** the phone switches from light to dark while the app is open
- **THEN** the feed changes to the dark palette and the + keeps the same red

### Requirement: A mocked circle with no server

Until the app is joined to a server, it SHALL show a mocked circle built into the app: people with names, and moments of all four types across several days, including one of the reader's own with reactions, a long text, a deleted moment, and a gap of more than twelve hours. In this state the app SHALL make no network request and SHALL keep nothing after it closes.

#### Scenario: A day in the mocked feed

- **WHEN** the app opens with the mocked circle
- **THEN** the feed shows text, photo, voice and music moments, newest first, each with its time in the lane

#### Scenario: No network

- **WHEN** the app runs with the mocked circle and the phone is in flight mode
- **THEN** every screen looks and behaves the same as with a connection

### Requirement: Layout holds across phones and text sizes

The feed SHALL keep its two lanes on every iPhone that runs iOS 27, from the narrowest to the widest: the time lane stays 64 points, the content column takes the rest, and photos reach the right edge. The clock SHALL sit at the middle of the feed's visible area on each of them. Text SHALL follow the system text size, and at the largest sizes no name, time or control SHALL be cut off or overlap.

#### Scenario: A wider phone

- **WHEN** the feed is shown on the widest iPhone
- **THEN** the time lane is as wide as on the narrowest, and the content column and photos are wider

#### Scenario: Larger text

- **WHEN** the system text size is set to its largest standard size
- **THEN** moment text, names and times are larger, and nothing is cut off or overlaps the +
