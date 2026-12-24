---
name: Nah
description: A private home for your closest people, designed as a walled garden.
colors:
  pomegranate: "#EE3423"
  pomegranate-hover: "#D42D1E"
  pomegranate-light: "#FF6B5B"
  pomegranate-tint: "#FFD9D4"
  surface-1: "#FFFFFF"
  surface-2: "#FDF9F7"
  surface-3: "#F9F4F2"
  surface-4: "#EFEAE7"
  surface-5: "#E4DFDC"
  text-1: "#1D1917"
  text-2: "#706A67"
  text-3: "#A39D99"
  text-4: "#C2BCB8"
  text-inverse: "#FFFFFF"
  surface-1-dark: "#201E1C"
  surface-2-dark: "#171514"
  surface-3-dark: "#292624"
  surface-4-dark: "#363230"
  text-1-dark: "#F2EEEB"
  text-2-dark: "#A7A19D"
  text-4-dark: "#5A5450"
  success: "#22C55E"
  warning: "#F59E0B"
  error: "#EF4444"
typography:
  display:
    fontFamily: "Nunito, -apple-system, BlinkMacSystemFont, sans-serif"
    fontSize: "1.875rem"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "-0.01em"
  headline:
    fontFamily: "Nunito, -apple-system, BlinkMacSystemFont, sans-serif"
    fontSize: "1.5rem"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "-0.01em"
  title:
    fontFamily: "Nunito, -apple-system, BlinkMacSystemFont, sans-serif"
    fontSize: "1.25rem"
    fontWeight: 600
    lineHeight: 1.3
    letterSpacing: "normal"
  name:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif"
    fontSize: "1rem"
    fontWeight: 600
    lineHeight: 1.375
    letterSpacing: "normal"
  moment:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif"
    fontSize: "1.0625rem"
    fontWeight: 400
    lineHeight: "25px"
    letterSpacing: "normal"
  body:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif"
    fontSize: "1rem"
    fontWeight: 400
    lineHeight: 1.5
    letterSpacing: "normal"
  label:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif"
    fontSize: "0.875rem"
    fontWeight: 500
    lineHeight: 1.4
    letterSpacing: "0.02em"
  caption:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif"
    fontSize: "0.8125rem"
    fontWeight: 500
    lineHeight: 1.4
    letterSpacing: "normal"
    fontFeature: "tnum"
rounded:
  sm: "6px"
  md: "8px"
  lg: "12px"
  full: "9999px"
spacing:
  "1": "4px"
  "2": "8px"
  "3": "12px"
  "4": "16px"
  "5": "20px"
  "6": "24px"
  "8": "32px"
  "10": "40px"
  "12": "48px"
  lane: "72px"
  fab-inset: "24px"
components:
  button-primary:
    backgroundColor: "{colors.pomegranate}"
    textColor: "{colors.text-inverse}"
    rounded: "{rounded.full}"
    size: "48px"
  button-primary-label:
    textColor: "{colors.text-1}"
    typography: "{typography.label}"
  button-primary-hover:
    backgroundColor: "{colors.pomegranate-hover}"
    textColor: "{colors.text-inverse}"
    rounded: "{rounded.full}"
  button-ghost:
    backgroundColor: "{colors.surface-1}"
    textColor: "{colors.text-1}"
    typography: "{typography.label}"
    rounded: "{rounded.full}"
    padding: "12px 24px"
  fab-radial:
    backgroundColor: "{colors.pomegranate}"
    textColor: "{colors.text-inverse}"
    rounded: "{rounded.full}"
    size: "56px"
  moment-row:
    backgroundColor: "{colors.surface-2}"
    textColor: "{colors.text-1}"
    typography: "{typography.moment}"
    padding: "16px 16px 20px"
  moment-lane:
    textColor: "{colors.text-2}"
    typography: "{typography.caption}"
    width: "{spacing.lane}"
    padding: "16px 12px 0 0"
  timeline-clock:
    backgroundColor: "{colors.surface-1}"
    textColor: "{colors.text-1}"
    rounded: "{rounded.full}"
    size: "48px"
  chip-default:
    backgroundColor: "{colors.surface-1}"
    textColor: "{colors.text-1}"
    typography: "{typography.label}"
    rounded: "{rounded.full}"
    padding: "8px 14px"
    height: "36px"
  chip-selected:
    backgroundColor: "{colors.pomegranate-tint}"
    textColor: "{colors.text-1}"
    typography: "{typography.label}"
    rounded: "{rounded.full}"
    padding: "8px 14px"
    height: "36px"
  reaction-button:
    backgroundColor: "{colors.surface-1}"
    textColor: "{colors.text-2}"
    rounded: "{rounded.full}"
    size: "32px"
  avatar-fallback:
    backgroundColor: "{colors.pomegranate-light}"
    textColor: "{colors.text-1}"
    rounded: "{rounded.full}"
  bottom-sheet:
    backgroundColor: "{colors.surface-1}"
    textColor: "{colors.text-1}"
    rounded: "{rounded.lg}"
    padding: "24px"
---

## 1. Overview

**Creative North Star: "The Private Garden"**

Nah is a walled garden. Mutual-entry only, hard-capped at 150 people, tended slowly over years rather than scrolled through in minutes. Every visual choice answers to that frame. Surfaces are warm and uncluttered, the way a garden is when you've just swept the path. Color is restrained, used the way a single flowering plant draws the eye in a green room. Motion is unhurried but alive, the way leaves move when you walk past. The system rejects the noise of public social media in its bones: no broadcast feeds, no algorithmic interleaving, no engagement-bait notification surfaces, no SaaS hero metrics. The garden is for the people already inside it.

The components are warm and considered. Soft 8–12px corners across the board, generous internal padding, handmade-adjacent rather than razor-precise. Spring physics on press and entrance, never sharp linear transitions. Every interactive surface should feel touched, not assembled. This is the antidote to dense product UI: nothing is crowded, nothing demands attention, everything earns it.

Color is Restrained: warm whites carry 90% of every screen, pomegranate red carries the remaining 10%. The light neutrals were warmed 2026-12-20 to match; the dark palette (set 2026-09-15) is the first to realize the long-standing direction of tinting neutrals toward the pomegranate hue, and never reaches pure black. Type is split between Nunito for moments of brand voice (logo, screen titles, onboarding) and the platform default sans for everything else (body, labels, data, controls). The platform body font matters: Nah should feel native on iOS and native on Android, not translated.

The feed (designed 2026-09-15) is a day read down a time axis, not a stack of posts. Time runs down a narrow left lane, people and their moments sit on the ground to its right, and the analog clock rides the lane as the cursor. There are no card boxes on the feed.

**Key Characteristics:**

- Light-primary identity, warm white surfaces, pomegranate accent ≤10% of pixels
- Dark mode is the same world inverted: warm-tinted dark neutrals, borders where light mode has shadows, the same red
- Soft corners (8–12px), generous padding, handmade-adjacent geometry
- Spring physics on motion, never bounce or elastic
- One display font (Nunito) for brand voice, platform default for everything else
- Glassmorphism scoped to one surface, the radial menu backdrop, and forbidden elsewhere
- Two-lane feed: a 64pt time lane with a 1pt rail, and four moment treatments set directly on the ground
- 44px analog timeline clock riding the time lane as a signature element

## 2. Colors

A restrained warm palette. The pomegranate carries the brand; the warm whites carry the room.

### Primary

- **Pomegranate** (`#EE3423`): the warm point in the room. Used for the radial FAB, primary action buttons and the analog clock's centre dot. It stays the + colour in dark mode too (2026-09-15): a white glyph on it measures 4.08:1, and it measures about 4.4:1 against the dark ground. Never used for content backgrounds, never as a gradient, never tinted onto more than 10% of any screen.
- **Pomegranate Hover** (`#D42D1E`): pressed/active state of Pomegranate. Used only as a momentary state, never at rest.
- **Pomegranate Light** (`#FF6B5B`): the avatar-fallback background, with initials in Text 1, in both modes. Retired as a dark-mode primary (2026-09-15): a white glyph on it measures about 2.8:1, under the 3:1 a glyph needs.
- **Pomegranate Tint** (`#FFD9D4`): the fill inside the reaction illustrations, and a selected chip's background, with Text 1 on it. Identical in light and dark.

### Neutral

- **Surface 1** (`#FFFFFF`): sheet and modal surfaces, the clock face, the reaction button, chips at rest. The room's white walls.
- **Surface 2** (`#FDF9F7`): page background and the feed's ground. Subtle warmth distinguishes from Surface 1.
- **Surface 3** (`#F9F4F2`): inset surfaces, search input backgrounds, skeleton bases, the voice moment's play disc.
- **Surface 4** (`#EFEAE7`): dividers, chip borders, the feed rail and the header hairline, skeleton shimmer highlight.
- **Surface 5** (`#E4DFDC`): disabled control backgrounds.
- **Text 1** (`#1D1917`): primary content text. Never pure black.
- **Text 2** (`#706A67`): timestamps, places, metadata, secondary captions, the waveform.
- **Text 3** (`#A39D99`): placeholder text, disabled labels.
- **Text 4** (`#C2BCB8`): hint text, decorative dividers, the clock's four ticks.

Warmed 2026-12-20 toward the dark palette's hue, OKLCH chroma 0.005 to 0.009 (Surface 1 stays `#FFFFFF`).

### Dark palette

Set 2026-09-15 from the feed frames. Warm-tinted toward the pomegranate hue, never pure black. The status bar content is light. Each role keeps its light-mode job.

- **Surface 2 (dark)** (`#171514`): the ground.
- **Surface 1 (dark)** (`#201E1C`): the clock face, the reaction button, sheets and modals.
- **Surface 3 (dark)** (`#292624`): inset surfaces, the play disc.
- **Surface 4 (dark)** (`#363230`): rails, borders, the header hairline, and every place that was a shadow in light mode.
- **Text 1 (dark)** (`#F2EEEB`): primary content text.
- **Text 2 (dark)** (`#A7A19D`): about 7.1:1 on the ground.
- **Text 4 (dark)** (`#5A5450`): the clock's ticks and hint text.

Pomegranate, Pomegranate Light and Pomegranate Tint do not change in dark mode.

### Semantic

- **Success** (`#22C55E`): post-success toast accent.
- **Warning** (`#F59E0B`): soft-warning toast accent.
- **Error** (`#EF4444`): destructive confirm buttons, error toast accent, validation messages.

### Named Rules (Colors)

**The One Voice Rule.** Pomegranate appears on ≤10% of any rendered surface. Its rarity is the point. When two pomegranate elements are visible at once (e.g., the FAB and a primary button), neither is decorative — both are doing work.

**The No-Black Rule.** Pure black (`#000000`) is forbidden. Text uses `#1D1917`. Future palette refinements should tint neutrals toward the pomegranate hue (chroma 0.005–0.01 in OKLCH) rather than expanding the grey scale.

**The Same Red Rule.** *(Added 2026-09-15.)* Pomegranate `#EE3423` is the one red in both modes. Dark mode does not lighten it; it would fail the glyph's 3:1 and the light-mode red already passes on the dark ground.

**The No-Counts Rule.** *(Added 2026-04-26; see [ADR-0004](docs/decisions/0004-no-counts-anywhere.md).)* No numeric counts appear anywhere in the rendered UI. No like count, no view count, no follower count, no read count, no reaction count, no comment count. Where we need to communicate "someone did this," we render names and avatars: *Maya*, never *3 people*. The limit of 150 is communicated in words, never as a meter or progress bar. This rule is universal across surfaces; there is no exception screen.

## 3. Typography

**Display Font:** Nunito (fallback: `-apple-system, BlinkMacSystemFont, sans-serif`)
**Body Font:** Platform default sans (`-apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif`)

**Character:** Nunito is rounded, friendly, warm — the visual equivalent of the brand voice. It carries the logo and screen titles, where Nah wants to say "this is a place, not an app." Everything functional (body, labels, buttons, data, timestamps) uses the platform's own sans, so the app feels native on iOS and native on Android. The split is intentional: brand surfaces breathe with Nunito, working surfaces disappear into the OS.

In the Paper frames Inter stands in for SF Pro; the app uses the platform sans.

### Hierarchy

- **Display** (Nunito, 30px, 700, 1.2, letter-spacing -0.01em): onboarding titles, the slow beat. Maximum two uses per screen.
- **Headline** (Nunito, 24px, 700, 1.2, letter-spacing -0.01em): screen titles, the wordmark in the feed header, a person's name at the top of their page only.
- **Title** (Nunito, 20px, 600, 1.3): section headers within a screen.
- **Name** (platform sans, 16px, 600, 22px): a person's name on a moment, a song title. Corrected 2026-09-15: names were recorded as Nunito Title, but Nunito is limited to the wordmark, screen titles and onboarding.
- **Moment** (platform sans, 17px, 400, 25px): the text of a text moment.
- **Moment Title** (platform sans, 20px, 600, 26px, Text 1): the optional title of a text moment, on the feed and in focus. *(Ruled 2026-09-23.)* Platform sans rather than Nunito, under the Wordmark-Only Rule.
- **Body** (platform sans, 16px, 400, 1.5): prose, the short line under a photo or voice moment (16px/22px). Cap line length at 65–75ch where prose is long-form.
- **Label** (platform sans, 14px, 500, 1.4, letter-spacing 0.02em): button text, chip text, navigation, a song's artist (14px, Text 2).
- **Caption** (platform sans, 13px, 500, 1.4, tabular figures): the time in the feed lane, a voice moment's duration, the place under a moment, the names beside reactions on your own moment. The clock's date drops to 12px/500. Changed 2026-09-15 from 12px/400.
- **Marker** (platform sans, 15px, 400, Text 2): the deleted marker and the end of the feed.

### Named Rules (Typography)

**The Display-Off Rule.** Nunito never appears on functional UI elements. Buttons use Label. Form labels use Label. Data uses Body or smaller. Display fonts on buttons read as marketing copy, which Nah is not.

**The System-Body Rule.** Body text always uses the platform default sans, never Nunito. The trade is intentional: a small loss of cross-platform pixel-identity, a large gain in feeling-like-the-OS.

**The Wordmark-Only Rule.** *(Added 2026-09-15.)* On the feed the wordmark is the logo drawing (2026-12-20) and no Nunito text appears. Names, times, places and moment text are the platform sans.

## 4. Layout

*(Section added 2026-09-15 from the feed frames, 390x844 at 2x.)*

The feed is two lanes on the Surface 2 ground, with no card boxes. Moments sit directly on the ground.

- **Time lane:** 72pt wide on the left *(was 64, 2026-12-20)*. A 1pt Surface 4 rail runs along the lane's right edge for the length of the feed. Each moment's time sits on the name line in Caption, Text 2, tabular figures, right-aligned with its right edge 22pt left of the rail.
- **The face on the rail** *(2026-12-20)*: each moment carries its poster's 28pt face, centred on the rail and on the name line, with a 3pt ring in the ground colour so the rail passes behind it like a bead on a thread. A deleted moment has no face: a hollow 8pt bead on the rail (1.5pt Surface 4 stroke, ground fill), its time kept.
- **Content column:** everything to the right of the face, starting 12pt from its edge (26pt from the rail) *(2026-12-20)* and padded 16pt on the right. Rows are padded 16pt above and 48pt below, with 10pt between name and body and 14pt above the foot; see Room *(2026-12-24)*.
- **Row order:** name, then the moment's body, then the foot line. The foot line starts with the 32pt reaction button, then the place, 12pt apart. The right end of the foot stays free so the + never covers a control.
- **Photos** ignore the right padding and bleed to the right screen edge.
- **Markers keep their place in the lane.** A deleted moment keeps its time in the lane and reads "Maya deleted this moment." in Marker type in the content column, beside its bead.
- **The end of the feed** sits outside the lane structure: a 40pt line drawing in the Private Garden spirit (a short stem and two leaves in Text 2 at 1.5pt, round caps, one 7pt Pomegranate fruit with a tiny crown; a Shape, decorative, hidden from accessibility) above "You're all caught up." in Marker type, at the content column's left edge, with no rail beside it (2026-12-20). The rail ends with the last moment.
- **Header:** three overlapping 24pt faces on the left (opens your circle; photos and initials mixed), the logo centred, drawn as two vectors, the body in Text 1 and the question mark's dot in Pomegranate (2026-12-20), your 32pt avatar on the right, and a 1pt Surface 4 hairline below. Nothing else sits above the feed.
- **Chrome:** the timeline clock in the lane and the + at bottom-right are the only chrome over the feed. There is no tab bar.

**The Two-Lane Rule.** Time on the left, people on the right. The lane, the rail and the clock are what make it the feed; every moment treatment fits inside the content column and never draws a box around itself.

## 5. Elevation

Nah is flat by default. Nothing rests on the page with a shadow. Depth is conveyed through surface tonality (Surface 1 over Surface 2) and 1px borders in `Surface 4`, not through ambient drop shadows. This is the garden's quiet: nothing floats unless it's doing something.

Shadows appear only as a response to state: an active radial FAB carries a subtle elevation, a bottom sheet casts a soft drop, a toast lifts slightly above the feed. None of these are decorative; each marks a thing that is happening *now*.

In dark mode, shadows are invisible on dark surfaces. Sheets and the clock switch to 1px borders in `Surface 4` (dark variant) and rely entirely on tonal stepping between surface levels. This is the same architecture inverted, not a separate visual language.

### Shadow Vocabulary

- **FAB ambient** (`box-shadow: 0 4px 12px rgba(238, 52, 35, 0.15)`): the radial FAB's at-rest elevation. Tinted toward pomegranate so the shadow extends the warm point rather than darkening it.
- **Bottom sheet** (`box-shadow: 0 -4px 24px rgba(0, 0, 0, 0.08)`): the soft lift of the composer above the page.
- **Toast** (`box-shadow: 0 4px 16px rgba(0, 0, 0, 0.10)`): the brief lift of a toast notification above the feed.
- **Clock** (`box-shadow: 0 4px 12px rgba(0, 0, 0, 0.10)`): the timeline clock's lift off the lane in light mode. In dark mode there is no shadow; its 1pt Surface 4 stroke is the border. *(Added 2026-09-15.)*

### Named Rules (Elevation)

**The Flat-By-Default Rule.** Surfaces are flat at rest. Shadows appear only on active or transient elements (FAB, bottom sheet, toast, modal, the clock while it rides). A moment never has a shadow. A button never has a shadow.

**The Border-Replaces-Shadow Rule.** In dark mode, every place that uses a shadow in light mode uses a 1px border instead. The rule cascades automatically; widgets check the theme brightness and swap.

## 6. Components

Warm and considered. Soft corners, generous padding, handmade-adjacent geometry. Spring physics on motion.

### Buttons

- **Shape:** pill (`rounded-full`, 9999px) for text buttons, circle for glyph buttons. Pill rather than rectangle because Nah? is a place, not a console.
- **Primary:** a 48px Pomegranate circle carrying a white 20px glyph, with its label beside it in Label typography and Text 1. No text is ever set on Pomegranate: white on `#EE3423` measures 4.08:1, under WCAG AA's 4.5:1 for text, while a glyph needs only 3:1. Pressed swaps the circle to Pomegranate Hover with a 150ms ease-out transition. The radial FAB and the send button are this component at their own sizes. The composer's Post is the one exception to the order: the word, then the circle, whose trailing edge sits on the sheet's content margin, under the thumb; other primary buttons keep the circle first (2026-12-22).
- **Ghost:** Surface 1 background, Text 1 text, same shape and padding. Used for secondary actions in composer and onboarding. Pressed state shifts background to Surface 2.
- **Destructive:** the primary shape with an Error circle, because white on `#EF4444` measures 3.76:1 and the same rule applies. Used only for the "Discard", "End connection" (2026-12-22) and "Leave Nah?" confirmations. At accessibility text sizes the composer's "Discard" and "Keep writing" take a line each (2026-12-22).
- **Focus:** 2px Pomegranate outline at 4px offset from the button edge. Visible only on keyboard focus.

### Floating Action Button (Radial FAB)

- **Size:** 56px circle.
- **Color:** Pomegranate background, white "+" glyph at 24px. The same Pomegranate in dark mode (The Same Red Rule).
- **Position:** fixed bottom-right, 24pt from the right edge and 24pt above the safe-area bottom, which is 58pt from the screen edge on a home-indicator phone. Corrected 2026-09-15 from "24px inset from screen edges". Left-hand mode mirrors to bottom-left.
- **At rest:** carries the FAB ambient shadow (pomegranate-tinted).
- **Active (menu open):** the "+" rotates 45° to "×" over 300ms, menu items fan outward with 36ms stagger on a spring of response 0.48 (2026-12-22, opening 20% slower; closing and choosing as they were, the "+" back over 250ms). Each label is part of its button, and turns around its own disc with its place on the arc, 12pt off the disc: Text straight out to the side, Voice a little higher, Photo higher and above its disc, Music above (2026-12-22). The app allows 120Hz on ProMotion phones. The four items are Text, Image, Spot and Audio, in that order from straight out to straight up (2026-12-24; were text, voice, photo, music).

### Moments in the feed

*(Rewritten 2026-09-15. The feed has no card boxes; see Layout for the lane structure every moment sits in. A person's page uses the same treatments, ruled 2026-09-23.)*

Every moment is name, body, foot inside the content column. The four types differ only in the body ([ADR-0006](docs/decisions/0006-three-moment-types.md)):

1. **Text:** the text in Moment type (17px/25px), Text 1. Foot: reaction button, place; on your own moment, the place and under it who reacted *(2026-12-22)*. A text with a title shows it above the text in Moment Title. A text longer than six lines shows its first six, ending in an ellipsis at the line's end rather than a fade, and then "Read on" in Label, Text 2, plain words with no chevron, which opens it in focus *(ruled 2026-09-23)*.
2. **Photo:** the photo (an image filling and cropped, never stretched, in a reserved frame) bleeds from the content column's left edge to the right screen edge, 4:3 shown at 206pt tall, with an 8px radius on the left corners only and square corners at the screen edge (at rest, pressed and through the zoom into focus, 2026-12-22), with a 0.5pt inner hairline (Text 1 at 8% in light, white at 8% in dark) on the rounded edge, top and bottom so a pale photo never melts into the ground (2026-12-20). A short line in Body (16px/22px) below, then the foot with the place.
3. **Voice:** a 40pt Surface 3 disc carrying a Text 1 play glyph on the left, a waveform of 2pt bars in Text 2 across the middle, shaped like speech: bars from a seeded envelope that swells and falls in phrases with short pauses, varied per moment and the same every launch (2026-12-20), the duration in Caption on the right. A short line in Body and the foot below. Nothing plays on the feed: the disc opens the moment in focus and starts it there (see Focus). *(Designed 2026-09-15; playback moved to focus 2026-09-16.)*
4. **Music:** 64pt artwork with a 6px radius on the left, and behind it a 58pt record peeking 22pt out to its right: a Text 1 disc (never pure black), three faint grooves (white at 10%), a 20pt centre label cut from the cover itself and a 3pt hole in the ground colour (2026-12-20; static for now); song title in Name and artist in 14px Text 2 stacked on the right. Tapping opens the moment in focus, where a sample plays and the one action opens the song in the reader's own service.

**Room** *(2026-12-24, Casey and Emma: it felt too busy)*: 64pt from the last line of one moment to the name of the next, 10pt between a moment's own parts, 14pt above its foot, on the feed and on a person's page. A standard phone shows about three ordinary moments at a time.

**Days** *(2026-12-24)*: every day on the feed starts with a 1pt Surface 4 hairline across the whole width, the rail included, and 20pt under it, at the content column's left edge, the day in 15px/600 Text 1: "Today", "Yesterday", the weekday within the last week, and before that "Wednesday 9 December", with the year when it is another one. Beside "Today", "Yesterday" and a weekday the date in Caption Text 2 ("23 Dec"). The rail starts again under it. The first moment of the day follows 24pt below, and 48pt of room stands above the line. It scrolls with the feed and does not stick: while scrolling the clock tells the date. The first day has its name but no line, as the header's stands above it. A person's page keeps its dates under the times instead. VoiceOver reads it as a heading. The clock takes the line as midnight: its hands reach 12 on it and its date turns there, also across a gap of several days (2026-12-24).

**Feed motion** *(2026-12-20)*: the thread. As the day scrolls into view each person lands on the rail first and what they shared follows; all of it is tied to scroll position (interactive, reversible, no timers) and lives only at the bottom edge, so rows leaving under the header just scroll away. Distances are measured above the scroll view's bottom edge with visual effects only, never layout. The face (ring included) goes from scale 0.55 and opacity 0 to 1 over the first 64pt of entry on an ease-out curve. The content column (name, body, foot) and the time label rise from 14pt below and fade from 25% to 1 over 140pt, starting 16pt of scroll after the face. A photo's image is drawn 12% taller than its frame and offset up to 6% of the frame height either way by the frame's position in the visible feed, so it moves slower than the page; the frame, corners and hairline stay put. The record starts tucked fully behind the cover and slides out to its 22pt peek, turning 140 degrees, by the time the row's top is 35% of the visible height above the bottom edge, and tucks back as the row leaves. In dark mode the disc is #2E2926 with a 1pt Surface 4 rim and grooves at white 12%. Two authored moments: a pulled-in moment (Timeline Clock) lands its face on the bloom spring (response 0.4, scale without overshoot) 80ms after the load resolves and its words rise 10pt and fade in 120ms after that (2026-12-21); the sprig draws itself the first time the end of the feed comes into view in a launch (stroke traced from the stem up, 900ms ease-out, then the fruit scales in from 0 on the bloom spring's response). Under Reduce Motion none of it moves: rows, record and photos sit in place and the sprig is drawn.

**Press:** the photo, the voice disc, the music row and the reaction button scale to 0.97 over 150ms ease-out on press and return on a spring (response 0.25, damping 1.0) (2026-12-20).

**Your own moment** shows no reaction button. Its foot is the reactions it received. Up to three people: each as a 24pt face, the 22pt reaction illustration, and the name in Caption, in a row.

*(2026-12-23.)* From the fourth person on it is one line: up to five 24pt faces overlapping by 8pt, each on a 1.5pt ring of the ground, then 12pt further each kind of reaction they gave once, 22pt, 1pt apart, in the order of the reaction row. It grows with the text only as far as one line allows, and shrinks a little where five faces and five kinds need it (the small phone) (2026-12-23). No name, no number, no "and more": the line ends where it ends. The whole line is one 44pt button; VoiceOver says "Reactions from Ana, Jonas, Lotte and others" and "Shows everyone". A tap opens a sheet on Surface 1 with "Reactions" in Label, the close mark, and everyone in the order they reacted: 40pt face, name in 16px/600, their reaction 22pt at the trailing edge, rows of 60pt. It opens at half height and can be pulled to full; it never says how many.

**Deleted marker:** "Maya deleted this moment." in Marker type, in the lane structure, with its time kept in the lane.

**Spot** *(2026-12-24, board 17C, chosen by Casey)*: a 24pt Pomegranate pin (`mappin` filled, white centre), 8pt beside it the name in Moment Title (20px/26px 600) Text 1 and under the name the area in Label Text 2 ("Wedding, Berlin"), nothing when there is none. No map. With people: under it, at the name's left edge, their 24pt faces overlapping by 8pt and "with Maya and Jonas" in Label Text 2; up to three names, then "with Maya, Jonas, Lotte and others", never a number, and "you" when it is you. The optional short line in Body under that, then the foot, without a place of its own. A spot does not open in focus: everything is there already. A long name wraps, two lines at most on the feed.

### Focus (a moment on its own)

*(Ruled 2026-09-16.)* Where other feeds lean into the next thing, Nah? spends time on this one. Tapping a photo, a voice moment or a music moment opens it in focus: the bare ground (Surface 2 in light, the dark ground in dark) with no chrome, no handle and no sheet. A photo shows only its reactions beside it (2026-12-22, was nothing else at all); voice and music show only what listening needs, as below. A long text opens in focus from "Read on" (2026-09-23); a short text does not focus, because it is already read in full on the feed.

- **Photo:** grows from its row to the full width of the screen in 350ms on the standard push curve while the feed fades behind it, and sits centred on the ground like one work on a gallery wall, with no name and no line; the reactions are at the foot of the screen (2026-12-22). Pinch to look closer. Tap or drag down to leave, 250ms; the feed returns still, where it was, with no clock until the next scroll.
- **Voice:** the person's face at 80pt, their name in 20px/600, the short line in Moment type, and a waveform of 3pt bars on a 292pt line that fills left to right in Pomegranate as the clip plays, the rest in Text 3; the elapsed time in Caption Text 1 and the length in Text 2; a 56pt Surface 3 pause disc with a Text 1 glyph; the place in Caption. Playback starts on entering and stops on leaving; paused, the waveform returns to Text 3.
- **Music** *(rewritten 2026-12-24, Casey and Emma)*: the screen in two equal halves, measured over its whole height. The upper half is the artwork, from the very top edge behind the status bar and Dynamic Island to exactly the middle, filling it and cropped only at the sides as far as that needs, never stretched, from a 1200x1200 file. The lower half, on the ground, holds the title in 20px/600 and the artist in 15px Text 2, the 30 second sample under the Pomegranate waveform with its times, and the 56pt play disc, together in the middle of the room above the two actions. At the foot, 16pt above the safe area and between the 24pt margins, two actions side by side, the same width and 56pt high, 12pt apart, each a Surface 1 pill with a 1pt Surface 4 edge: on the left the reaction, a 22pt heart and "React", or the reaction you gave with its name; on the right a 32pt Pomegranate disc with the white arrow and "Apple Music", or the reader's own service, chosen the first time and changed by a long press. The row of five reactions opens out of the left pill over the full width of both. On your own song the left pill holds who reacted, and while nobody has, the right one takes the whole width. From the accessibility text sizes on, the lower half scrolls and the two actions stand under each other at its end.
- **Status bar** *(2026-12-22)*: hidden in music focus and while listening to a voice moment, shown when reading and in a long text (HIG hides it for media only). A tap on the cover or the bare ground shows it, another hides it; it is always back on the feed. It fades and nothing moves. Shown over a cover it has a solid Surface 2 strip the height of the top safe area behind it, which fades with it, so it reads over any picture. A tap that folds an open reaction row does only that. The home indicator is the system's.
- **Long text:** *(Added 2026-09-23.)* the poster's name in Name, the title in Moment Title, then the whole text in Moment type (17px/25px) held to 65–75 characters a line, on the bare ground and scrolling as one column; the time and place in Caption at the end, then the reaction row (2026-12-21, was none). Leaving is the same drag down or back as a photo.
- **Opening and leaving** *(2026-12-21)*: the system zoom transition, so the moment grows from the row's photo, disc, music row or, for a long text, its whole text column (title, excerpt and "Read on" together) and a drag down leaves interactively. Leaving returns the feed where it was, still, an open reaction row having folded as focus opened. Under Reduce Motion focus is the 250ms crossfade and a drag down still leaves.
- **Leaving, always reachable** *(2026-12-21, from TestFlight)*: every focus type carries a quiet close mark, an `xmark` in Text 2 with no fill on a 44pt hit area, top-trailing under the safe area, and the scrolling layouts start below it. Over a cover, a turned photo and a zoomed one it sits on a solid 32pt Surface 1 disc, with no glass or blur, so it reads on any picture (2026-12-22). A drag down that starts while the column is scrolled to its top leaves too, in both paths, because on the phone the scroll view caught the zoom's own drag.
- **Reacting in focus** *(2026-12-21)*: photo, voice, music and long text carry the feed's reaction disc and five-reaction row at their foot, with the same motion and haptic and the same state, so the feed row shows a reaction made in focus. On your own moment the foot shows who reacted as the feed does, one line from the fourth person on (2026-12-23), and is absent while nobody has (2026-12-22). A voice moment's playing time keeps one line at every text size; the waveform gives way (2026-12-22). In portrait the foot never lies over the photo, and it steps aside while the photo is zoomed (2026-12-22, was: a photo stays bare). There is no commenting.
- **Turn your phone** *(2026-12-22)*: under a photo wider than it is tall, in portrait only, one quiet line: the SF Symbol `rectangle.landscape.rotate` and "Turn your phone" in Marker, Text 2, fading in half a second after the photo has settled (under Reduce Motion it simply appears). It is a button (44pt) that turns the interface itself, for a phone with the rotation lock on. No hint on portrait or square photos. At large text sizes the line wraps inside 24pt margins (2026-12-22).
- **Landscape** *(2026-12-22)*: only while a landscape photo is in focus does the interface turn, left or right; everything else stays portrait. Turned, the photo is as large as it can be uncropped, centred on the ground; a tap shows the status bar as on a song's cover instead of leaving (iPhone itself shows none in landscape); the close mark and the reaction disc sit in the safe areas on solid Surface 1. Turning back to portrait closes the photo once the turn has finished, never over a feed still sideways, and lands on the feed where it was. The close mark and a drag down turn back to portrait and close the same way. Leaving the app is not turning back: on return the photo is still open.
- **Photo, looking closer** *(2026-12-21)*: pinch up to 4x, pan only while zoomed and only as far as the photo's edges, double tap to fit again; a tap leaves (turned, it does not).
- **Read it** *(2026-12-21; reading-first 2026-12-21)*: a voice moment carries a plain "Read it" (Label, Text 2, no chevron) under its line on the feed. A voice moment in focus has two layouts. **Listening**, opened from the disc, is the centred player above, with the same "Read it" under it. **Reading**, opened from "Read it" on the feed or by tapping "Read it" while listening, is the long text's layout: a top-aligned column held to 65-75 characters a line and scrolling as one, the face at 40pt and the name in Name on one line, the short line in Moment Title, a compact player row exactly like the feed's voice treatment (40pt Surface 3 disc, 2pt bars, the time in Caption) which plays here and fills in Pomegranate, then the transcript in Moment type, then the time and place in Caption. A bracketed part such as "[a blackbird sings]" is Text 2 italic. Opened from "Read it", nothing plays; switching from listening keeps the clip playing and never shows both layouts: the listening layout fades out over 100ms ease-in, then the reading layout fades in over 150ms ease-out (the same sequence under Reduce Motion).
- **The music service** *(2026-12-21)*: the first tap on the listen action asks once, with a system confirmation dialog, which service the reader uses (Apple Music, Spotify, YouTube Music, Tidal, Deezer), remembers it and opens the song there: Apple Music at the song itself, the others at a search for its title and artist. A long press on the action, or a VoiceOver action on it, offers the services again, with no text for it on screen (2026-12-24, was a "Change" under the button). A song with no preview shows no waveform and no disc; the action still works.
- **Text 3 in dark** *(2026-12-21)*: `#7B7571`, for the waveform that is not playing.
- **Pomegranate on a waveform only while it plays in focus.** On the feed a waveform is Text 2 and never plays; paused in focus it is Text 3.
- **Reduce Motion:** focus opens and closes with a 250ms crossfade in place of the growth; a waveform fills once a second instead of sweeping.

### A person's page

*(Rewritten 2026-09-23.)* A person's page reads exactly like the feed: the same time lane (72pt now), the 1pt rail, and every moment treatment from Moments in the feed, with no card boxes. Nah? has no card shell and no text tint anywhere.

- **Head:** a 44pt back control, then, aligned to the content column's left edge, the xl avatar, the name in Headline, and, when the person chose to show them, their gender, pronouns and orientation in Caption, Text 2, joined by middle dots in that order. "Rather not tell" drops that part; with all three declined the line is gone.
- **Header photo** *(2026-12-23, Casey; reverses "no cover photo" of 15 September)*: a photo the person chose, full-bleed from the very top edge of the screen, behind the status bar, down to the foot of the head, filling and cropped, never stretched. The avatar, the name, the caption line and the quoted first moment stand on it, at the same left edge as without one, 24pt above its foot; the head is at least 400pt tall with a photo, so the picture has room above the avatar, and grows with the text. An Ink fade carries the words: nothing at the avatar's top, 70% from the name's first line down, so light text (`#F2EEEB`, both modes) keeps 4.5:1 on a white photo; a second, weaker one (62%, `HeaderFade` in `Theme.swift`) under the status bar, whose text is light there (`toolbarColorScheme` on the status bar, this page alone); once the head's words reach the status bar that strip is solid Ink, so they pass under it (2026-12-23). The timeline clock waits until the head's foot is above its dial (2026-12-23). The foot is a straight edge and takes the hairline's place. Back and More stand on the solid 32pt Surface 1 disc that focus uses on photos until the foot has passed them; Back's lane ground covers only what is below the foot (2026-12-23). Pulled down, the photo grows from its foot and shows no ground above it (not under Reduce Motion). Scrolled away, the status bar is on Surface 2 again. Someone without a photo has the head as it was: no stand-in, no hint.
- **First moment:** the answer they gave on arriving, quoted under the caption line in Moment type, from their second moment on: while it is their only one it stands in the timeline alone (2026-12-23). It also stands in the timeline at its date, like any other moment.
- **Close:** a 1pt Surface 4 hairline under the head, where the lane begins.
- **End of a page:** "Show earlier moments" in Label; nothing loads by scrolling alone. A page is five moments, newest first; the button adds five below and is gone when there are none. *(2026-12-22)*
- **Opening it** *(2026-12-22)*: a name or a face on the feed, or your avatar in the header (a 44pt button, "You"). A push from the trailing side; back by the control or a swipe from the left edge, to the feed as it was. The deleted marker's name opens nothing.
- **Rows** *(2026-12-22)*: no name and no face, which would repeat the head (a deleted moment keeps its bead). The time is level with the content's first line, and the first moment of each day carries its date under it as a footnote: "21 Dec" on one line, 11px/400 in Text Note (`#77716D`, dark `#857F7B`, 4.6:1 on the ground, the lightest text there is), right-aligned with the time, the year below when it is another one (2026-12-23; was three lines as strong as the time). A short row does not grow for it: the date hangs into the room below (2026-12-24). VoiceOver hears it with the time, weekday included. The scrolling clock runs here as on the feed; no pull to refresh and no +.
- **Back control** *(2026-12-22)*: a chevron in Text 1 on solid Surface 2 as wide as the time lane, pinned while the head scrolls away; the status bar stands on Surface 2 too.

### The first run

*(2026-12-23, boards 14 and 15, approved by Casey; words and answers ruled in September, boards 09 and 10.)* One question at a time, alone on Surface 2, about a minute and a half. No progress mark, no counter, nothing to skip.

- **Every screen:** the question in Nunito 28px/34px 700 (-0.01em) at the 32pt margins, its first line always at the same height, 74pt below the status bar; a hint in 14px/20px Text 2 under it, then the answer, then the primary button, 24pt apart. A back chevron as on a person's page, from the second screen on, not on the slow beat and not after it. The next screen fades in over 250ms as the last one fades out, the question rising 8pt (a plain fade under Reduce Motion). The button is there only once there is an answer, and fades in. At large text sizes the screen scrolls and the button stays above the keyboard.
- **1 Invited:** "Someone invited you to Nah?", "A private home for the people closest to you. You will see who it was as soon as you join." in 16px/24px, "Join".
- **2 Name:** "What do the people closest to you call you?" A 22px field on a 1.5pt Text 1 line, the caret in Pomegranate, the keyboard already up, at most 50 characters and no counter. "Only your circle sees it. You can change it later." under the field (as on board 14). "Continue".
- **3 Gender, 4 pronouns, 5 sexuality:** chips as ruled, one choice, "In my own words" opens the same field with 40 characters, "Rather not tell" is equal and never preselected. Pronouns come suggested from the gender, under "We suggested one from your answer. Change it if it isn't right."; with nothing to suggest the hint is the one about who sees it (2026-12-23). "Continue".
- **6 The slow beat:** "Hey Kim, great to have you here." alone in the middle of the screen, fading in over 3.5s, gone after about five. No button, no skip, no way back. At once under Reduce Motion, and it still holds.
- **7 The one real question:** "What do you want to share with the ones closest to you right now?", written in Moment type, keyboard up, "Share".
- **8 A photo:** "A photo, so they see it's you?", "Only your circle sees it. You can add or change it later.", a 160pt circle with the initial on Pomegranate Light, "Choose a photo" and, equally easy, "Not now" as a pill. Once chosen the photo fills the circle, with "Use this one" and "Choose another".
- **Arriving:** the question fades, the circle shrinks on the bloom spring (0.6s) and lands on the rail as your 28pt bead, the rail draws itself, your words come up beside it 120ms later, and then the header, the others' moments and the + fade in over 400ms. One soft haptic tap as it lands. No "welcome", no confetti. Under Reduce Motion a 500ms crossfade to the feed, with the tap.
- **Quiet:** when nobody has posted, your moment is followed by "Maya invited you. It's quiet here for now." in Marker, never by an example.

### Edit your page

*(2026-12-23, board 16, approved by Casey.)* "Edit" in Label on a solid Surface 1 pill (32pt high, 44pt target) where someone else's page has More; on a page without a header photo it stands on the ground without a pill. A full screen on Surface 2: "Cancel" and "Done" at the 24pt margins, "Your page" between them. Then the header photo as a 150pt strip with 8px corners and a pill "Header photo", or an empty Surface 3 strip with a 1pt Surface 4 edge and "Add a header photo"; your face, 80pt on a 4pt ring of the ground, over its lower left edge; each opens "Choose a photo" and "Remove". Then Name, Gender, Pronouns and Sexuality as 56pt rows, label in Caption Text 2 over the answer in Moment type, a chevron, 1pt Surface 4 between them; each opens the first run's own screen with the answer in place, and going back keeps it. "Only your circle sees this." under them. "Done" changes your name, face and answers everywhere at once; "Cancel" asks first when something changed. Your first moment is not in it: what was said stays said.

### Your circle

*(2026-12-22, board 13D, chosen by Casey from four.)* Everyone close to you, opened from the three faces in the header: a ring around you while everyone fits on one screen, a wall of faces from then on. By first name, with no number, no ranking, no last seen and no search. "Your circle" in Headline at the 24pt margin under the back control of a person's page.

- **Ring, up to twelve people:** you in the middle (96pt, "You"), everyone else on one single ring, so nobody stands further away than anybody else; clockwise from the top. Up to six it is a circle with 80pt faces; with more it stretches to an oval as tall as the screen allows with 68pt faces, spaced evenly along its length. The ring is a 1pt Surface 4 line behind the faces, each on a 4pt ring of the ground. Names in 14px/600 under the faces, on the ground, never crossed by the line.
- **Wall, from the thirteenth:** three across, 98pt faces flush with the 24pt margins, the middle column 34pt lower, names in 16px/600 centred below, 22pt between rows; it scrolls, going out under the title on an 18pt fade of the ground *(2026-12-22)*. You are not on it. At the largest standard text size and above, two across. When the ring does not fit (a small phone, large text), it is the wall whatever the number.
- **The one move:** the first time it opens as a wall after having been a ring, it opens as the ring and people leave it one by one, in order of name, on the bloom spring for their places on the wall, once ever. Whoever has landed is drawn over whoever still waits, and names are away until their face has arrived *(2026-12-22)*. A crossfade under Reduce Motion.
- **Tap:** a face with its name is one button and opens the person's page; you in the middle opens yours.
- **Arriving** *(2026-12-22)*: the faces grow in by name, all within about 400ms, a fade alone under Reduce Motion; initials keep their share of the face.

### Ending a connection

*(2026-12-22.)* On someone else's page, an ellipsis in Text 1 (44pt, "More") top trailing, level with the back control, opens a menu with one item, "End connection". It asks once, in the composer's discard question style: "End your connection with Sam?", under it "You leave each other's circle, and neither of you sees the other's moments. Nah? doesn't tell Sam.", then "End connection" (Destructive) and "Stay connected", a line each at every size, as side by side they do not fit (2026-12-22). The question is in Marker Text 1, the sentence under it in Marker Text 2, on a Surface 1 sheet as high as they are. On the feed the rows close up on the settle spring and what you were looking at stays put (a fade under Reduce Motion); VoiceOver hears "Connection ended." (2026-12-22). Then you are back where you came from, and their moments, reactions and face are gone. No toast, no undo: connecting again is the way back.

### Chips

- **Style:** pill shape, 36px height, 14px horizontal padding, Label typography, wrapping with an 8px gap so each chip is a 44pt target. *(Changed 2026-09-23 from 32px.)*
- **Default state:** Surface 1 background, a 1px Surface 4 border and Text 1 text, because a Surface 2 chip vanishes on the Surface 2 ground. *(Changed 2026-09-23.)*
- **Selected state:** Pomegranate Tint background, Text 1 text, in both modes. Smooth 200ms transition between states. Corrected 2026-09-23: it was Pomegranate with white text, which breaks the rule that no text is set on Pomegranate.
- **Where:** the answers to the first run's gender, pronoun and orientation questions, one chip per answer with "Rather not tell" the same size and weight as the rest, and the composer's place. The composer's place fills itself in with the neighbourhood the person is in, takes the selected state when it does, and holds a 12px "×" at its trailing end, in a 44px tap area, that removes it; tapping the words edits them *(2026-12-22)*. Below them it takes the room beside Post, up to 220pt that grow with the text (2026-12-22). At accessibility text sizes the composer's place takes its own full-width line above Post, grows with the text up to the first accessibility size and wraps (18px radius) *(2026-12-22)*.
- **Disabled state:** Surface 5 background, Text 3 text.

### Reaction Button

- **Size:** 32px circle, inside a 44px tap area.
- **At rest:** Surface 1 background with a 1px Surface 4 border, Text 2 outline-heart icon. The border was added 2026-09-15 because the button sits on the ground, not on a card; without it Surface 1 on Surface 2 disappears.
- **Reacted:** the reaction the person gave replaces the outline heart, in full colour. Only the poster sees other people's reactions, by name and face, never as a count ([ADR-0018](docs/decisions/0018-reactions-the-poster-sees.md)).
- **Tap:** one deliberate tap. On press the disc scales to 0.94 and fills Surface 2 over 150ms ease-out, the 44px hit zone never moves and nothing happens. On release a Surface 1 pill grows out of the disc along the foot line on the bloom spring (400ms), opaque from its first frame so nothing shows through it, and the five reactions, Smile, Wink, Sad, Wow and Love, travel out from the disc along it, 30ms apart, Smile first, overshooting on position only; the place label fades out over 100ms as it opens and back in as it folds. The pill carries with the Toast shadow in light and a 1px Surface 4 border in dark; the pill may cover the place, never anything above the foot (2026-12-21, board 06; replaces a picker above the button on a 250ms spring). Each reaction is a 44px target drawn at 26px, no labels on screen; names exist for screen readers only. Tap anywhere else, scrolling included, and it folds back in 250ms, nothing chosen; only one row is open in the whole feed.
- **Choose:** the tapped reaction slides along the line into the disc, growing to 1.2 on the way and settling to 22px, while the pill folds and the four others fade together over one 150ms animation; the arriving reaction is drawn above the disc for the whole travel; the disc's own glyph (the heart, or the reaction it showed) fades out over 80ms starting 90ms in, so it is never drawn under the arriving one, and the disc takes the new reaction as it settles; one soft haptic as it lands, which is the moment the reaction is sent (2026-12-21, board 06). Tap the disc again and the same row opens with the current reaction marked on a Surface 3 disc; another swaps it, the same one takes it back, the disc returning to the outline heart on the settle spring with no haptic. Under Reduce Motion the row appears in place and the choice swaps into the disc without travelling; the haptic stays.
- **Illustrations:** Nah?'s own, not system emoji. One drawn hand, 22px in the disc and 26px in the row (2026-12-21, board 06), a Text 1 outline at 1.5, fills in Pomegranate Tint, Pomegranate as the accent, and Love filled in Pomegranate (2026-12-21, board 06). Identical in light and dark.

### Bottom Sheet (Composer)

- **Shape:** rounded only at the top (`rounded-t-lg`, 12px), flat at the bottom edge of the screen.
- **Background:** Surface 1. Semi-transparent dim backdrop (not blur) behind the sheet.
- **Drag handle:** 36×4px pill in Surface 4, centered, 12px from the top edge.
- **Animation:** slides up from below with 400ms spring entrance, drag-to-dismiss past 1/3 swipe threshold.
- **Max height:** 90vh. Content scrolls internally if it exceeds.
- **Writing is full screen** *(2026-12-22)*: the text composer alone is no sheet but the full screen on Surface 2, no card, handle or kind label. The status bar stays (the HIG hides it only for media). Close mark top leading; place and Post at the foot above the keyboard. The keyboard is up on arrival; the optional title, then the text in Moment type, held to 65–75 characters a line. Scrolled lines fade into Surface 2 above the first line, over 8pt that grow with the text size (the top third already bare), so none is cut under the title and text at rest is never dimmed (2026-12-22). Dragging the text down lowers the keyboard. No drag closes it: the close mark does, asking first when something is written. At accessibility sizes "Post" stops growing at the second and the title at the first, so three lines of writing stay in view on the small phone.
- **Cropping a photo** *(2026-12-22)*: a 36pt solid Surface 1 disc with a crop glyph, 48pt tap area, in the photo's bottom trailing corner. It opens a full-screen cropper on Surface 2: "Cancel" and "Done" in Label at the top, the photo under a fixed frame with a 1pt white edge, Ink at 60% outside it, pinch to zoom up to 5x, drag to place, double tap for the whole photo, a rule-of-thirds grid only while touching. Past an edge it follows at a third and settles back (no spring under Reduce Motion). Chips below: Original, Square, 3:2. Cancel changes nothing; reopening starts from the original with the last crop. The composer then shows the crop in its own shape, at most 320pt tall; the feed keeps its frame. A picked photo is shown and posted at up to 3000px on its long side; a crop is cut from the original, so a deep zoom stays sharp, and is at most 3000px too. While it loads a spinner on a Surface 1 disc sits on the frame and Post waits; if it fails, "That photo did not load." in Marker under the frame (2026-12-22).
- **Recording a voice moment** *(2026-12-22)*: from the tap until the microphone is on, the record disc is off (Surface 5) with a spinner; closing the sheet or leaving the app then drops the start. The session is given back as soon as the recording stops, so other apps' audio may resume. A recording stopped before any sound arrived is no take: the sheet goes back to Record with "Recording did not start." A take's time stays on one line at every text size; its waveform gives way.
- **Hearing a song before posting** *(2026-12-22)*: the chosen song's cover is a button for its 30 second preview, the row around it still only chooses. On the cover a 28pt solid Surface 1 disc with a Text 1 play or pause glyph (a spinner while it loads), and while it plays a 3pt Pomegranate progress along the cover's lower edge. It never starts by itself, and stops on closing, posting, choosing another song, leaving the app and unplugging headphones. Paused or finished, other apps' audio may resume (2026-12-22). No preview: no disc, no button. Post during the look-up of an Apple Music song waits for it, at most 2 seconds (2026-12-22).
- **What Apple Music plays** *(2026-12-22)*: above the songs, under a Caption "Playing in Apple Music" or "Last played in Apple Music", one row like the others, chosen with one tap (a note on Surface 3 when there is no artwork). Before permission, one quiet row in its place, a note and "Use what's playing in Apple Music" in Label Text 2, which alone asks. Refused, or nothing played: no row. Coming back to the app reads it again. Once a song is chosen, its line field sits directly above Post, outside the list, never below the fold (2026-12-22).

### Spot and Audio (composers)

*(2026-12-24, board 18, chosen by Casey.)* Both are composer sheets with the usual head, close mark and Post.

- **Spot:** *(a chosen spot leaves the list alone on the sheet, so With and the line are in sight; a tap on it brings the others back, 2026-12-23)* a field "Search or type a place" (44pt pill on Surface 3, with a Clear button while it holds words, 2026-12-24), under it "Around you" in Caption and the neighbourhood first, then up to eight places close by, 64pt rows: a 40pt Surface 3 disc with a pin, the name in 16px/600, the area in 13px Text 2; the chosen one on Pomegranate Tint. Typing filters and looks further; what is typed can always be taken as it stands, as the first row. Without location access the field is simply there. Once a spot is chosen: "With" in Caption and your circle's faces in one row that scrolls sideways, 48pt with the name under each, those who are there on a 2pt Pomegranate ring with a check; then "Add a line". Post is on once there is a spot.
- **Audio:** the 72pt record disc with "Record your voice" and "Up to a minute" on top, a hairline, then what Apple Music plays and the songs, as in the music composer. Recording puts the songs aside and the sheet becomes the voice composer; "Record again" and discarding a take bring them back. Choosing a song puts the record row aside in the same way, and tapping the song again brings it back.

### Timeline Clock (signature component)

*(Rewritten 2026-09-16.)* A 44px analog clock face (2026-12-21; was 48, hands, ticks, dot and strokes scaled by 44/48) fixed in the feed's time lane, centred at x 30 so it clears the faces' rings on the rail by at least 3pt (2026-12-21), its vertical centre on the midpoint of the feed's visible area between the header's hairline and the safe area (460pt from the top of a 390 by 844 phone; proposed, the screen's own middle at 422pt being the alternative), so it runs with you as you scroll and the lane's labels pass underneath it; it never floats over content, only over the lane. While it is visible, each lane time label fades by its distance from the clock's band (the dial and the date under it): hidden inside the band, back to full opacity over 16pt outside it, by visual effect only; labels are untouched while the clock is hidden (2026-12-21). Its hands read the time at that line, interpolated between the moment just above and the moment just below, so scrolling through the space between two moments turns the hands through the time between them; on a label they read that moment exactly. Across a gap of up to twelve hours the hands turn through the true time between the two moments; across a longer gap they turn once round the dial and the date changes at the midpoint of the gap (proposed). The face is Surface 1 with a 1px Surface 4 stroke, four ticks in Text 4 at 1.5px, the hour hand 3px and 11px long and the minute hand 1.5px and 16px long in Text 1 (the weight difference is what tells them apart at this size), and a 3.5px centre dot in Pomegranate. There is no second hand *(2026-12-24, Casey and Emma: it gets annoying very quickly)*. The date ("Sat 13 Sep") sits centred below the face on x 30, at most 50pt wide (it scales down to fit, to 0.6, rather than reach the faces; 2026-12-22) in 12px/500 Text 2 and crossfades in 150ms when the time the hands read crosses midnight. In light mode the face carries the Clock shadow; in dark mode there is no shadow and the stroke is the border. Fades in over 150ms on scroll-start, fades out over 250ms after 2 seconds of scroll inactivity, and is never shown on a still feed. On pull to refresh the clock appears at the top of the lane inside the gap that opens above the first moment, centred in the lane, its opacity following the pull from 0 at rest to 1 at 72pt, reading now in real time, and one light haptic fires on crossing 72pt (2026-12-20). Today's date sits under it. On release its hands race forward through a day in 1.2s, easing in and out (the hour hand twice round, the minute hand eight times so it never seems to run backwards), and the date steps to tomorrow; then they are back on now and today (2026-12-22). This date is 52pt wide, 4pt clear of the screen's edge, and scales to 0.6 so the month is never cut (2026-12-22). A pull that finds nothing says so in one Marker line in the content column beside the clock, "Tomorrow isn't here yet.", for 1.6s; the third pull within 60 seconds, and each further one, does not jump and says "Hey, relax. There's nothing new here to find." for 2.2s. A new moment still waiting wins over that line, however many pulls were ended early (2026-12-22). The gap grows with a wrapped line; line, clock and gap leave together. Scrolling up ends the hold at once. Under Reduce Motion the line fades in at the top of the feed after the spinner, and out again (2026-12-22). Released past 72pt a `holding` state pins the gap at 72pt for a mocked load of 1.2s with the clock running, without a jump on release and whatever the scroll physics do; the refresh clock shows only while `holding` or the pull is past 0, so it never outlives the gap (2026-12-21); released short it springs back and nothing happens. The scrolling clock stays hidden during the pull and the hold. When a moment arrives the clock's 250ms fade starts at the instant the load resolves, the feed makes room on the settle spring and the new face's spring starts 80ms later (its words 120ms after that), so the two never share pixels (2026-12-21); it lands at the top, above anything posted since launch, timed at the pull (2026-12-22); when nothing new arrived the clock fades and the gap closes together in one 250ms ease-out. Under `prefers-reduced-motion` there is no face: the lane label of the moment nearest the middle is restyled to 13px/600 Text 1 with the date under it on one line, right-aligned to the same edge, scaling down to 0.7 before it would truncate, since at 0.85 or 0.75 it still does not fit the 50pt left of the rail edge (2026-12-21), by opacity alone, nothing ticks and nothing is interpolated; pull to refresh shows the system spinner, and a new moment crossfades in over 250ms.

This is the single most distinctive Nah component. It is not optional.

### Opening screen

*(2026-12-22.)* The system launch screen is the bare Surface 2 ground, light and dark, no logo. On a fresh start of the app, never on a return from the background, the header's wordmark stands alone in the middle of that ground at 2.2 times its header size for 1.5s, then glides and shrinks into its place on the settle spring while the feed fades in around it. A tap anywhere goes straight there. With no connection, one Marker line 16pt under the wordmark, growing downwards at large text sizes, "No connection. You can still read."; it blocks nothing and adds no time. Under Reduce Motion a 500ms crossfade, no glide.

### No Tab Bar

There is no tab bar. The feed is the whole screen, and your circle and you open from its header. The timeline clock and the radial FAB are the only chrome over the feed, and nothing carries a badge.

### Avatar

- **Sizes:** xs 24px (the header's circle faces, reactions on your own moment), sm 32px (the header's own avatar), md 40px (your circle), lg 56px, xl 80px (the top of a person's page).
- **Shape:** circular.
- **Rail size** *(2026-12-20)*: 28pt, on every moment. A mix of photos and initials: Maya, Sam, Jonas, Lotte and you have photos; Ana and Bram show initials.
- **Fallback:** initials in Text 1 on a Pomegranate Light background, in both modes. White measures about 2.8:1 there, under WCAG AA; Text 1 measures about 6.2:1.

## 7. Do's and Don'ts

### Do

- **Do** keep Pomegranate at ≤10% of any rendered screen. It is a focal point, not a fill.
- **Do** keep Pomegranate `#EE3423` as the one red in both modes. Dark mode changes the neutrals, never the red.
- **Do** use Nunito for the logo, screen titles, and onboarding headings. Use the platform default sans everywhere else, names included.
- **Do** set feed moments directly on the ground in the two-lane structure: 72pt time lane, 1pt rail, a 28pt face on the rail, content column padded 16pt on the right. No box around a moment on the feed.
- **Do** use 8px corner radius on the left corners of feed photos, 6px on album artwork, 12px on bottom sheets, full-radius pills on buttons and chips. Never sharp 90° corners on touchable surfaces.
- **Do** ship spring physics on every entrance, press, and dismiss. 400ms with overshoot for entrances, 250ms ease-out for exits.
- **Do** use the 44px timeline clock fixed at the middle of the time lane as the signature scroll companion, its hands turning through the time between moments as the feed moves under it. It is the single most recognizable Nah element.
- **Do** put Pomegranate on a waveform only while it plays in focus. On the feed nothing plays and no waveform is red.
- **Do** treat the limit of 150 as a designed boundary, never a limitation. If it is ever drawn, draw faces, never something that fills towards a number.
- **Do** keep the Feed chronological, full stop. The visual hierarchy must never imply algorithmic ranking, suggestions, or "you might like."
- **Do** show empty states with warm illustrations, never blank screens. "Welcome home" framing on first run, "You're all caught up" framing at end of feed, in Marker type outside the lane.

### Don't

- **Don't** look like Instagram, TikTok, or X. No Stories rail at the top. No suggested-content interleaving. No infinite-scroll engagement bait. No algorithmic feed under any circumstance.
- **Don't** look like LinkedIn or Threads. No follower counts. No public profiles. No professional-self-curation chrome. No mutual-connection paths shown publicly.
- **Don't** display numeric counts of anything, anywhere. No like count, no view count, no follower count, no read count, no reaction count, no comment count. Names and avatars instead. The No-Counts Rule is universal; there is no exception screen.
- **Don't** look like Discord or Slack. No aggressive unread counts as the primary navigation signal. No multi-server sidebars. No "typing" indicators: Nah? has no chat.
- **Don't** look like a VC-SaaS landing page. No gradient hero text. No three-feature card grids on any product surface. No hero-metric templates. No "X is faster than Y" comparison tables. No glassmorphism dashboards.
- **Don't** use side-stripe borders (colored `border-left` or `border-right` greater than 1px). Never. On any card, list item, callout, or alert.
- **Don't** use gradient text (`background-clip: text` with a gradient background). Solid colors only. Emphasis through weight or size.
- **Don't** use glassmorphism anywhere but the radial menu backdrop. Forbidden everywhere else, including a person's page, modals, sheets, and notification toasts.
- **Don't** use display fonts (Nunito) on buttons, form labels, data, timestamps, names, or any other functional UI element. Display fonts on buttons read as marketing copy.
- **Don't** use pure black (`#000000`) or pure white (`#FFFFFF`) for text, in either mode. Text uses `#1A1A1A` in light and `#F2EEEB` in dark; the dark ground is `#171514`, never black.
- **Don't** put a reaction button on your own moment. It shows the reactions it received, by face and name, and from the fourth person by face, with the names one tap away.
- **Don't** use bounce or elastic easing curves. Spring physics are warm; bounce and elastic are loud.
- **Don't** add card grids of identical-size feature blocks. Each moment type has its own treatment; the Feed is varied by design.
- **Don't** introduce a modal as a first-thought solution. Exhaust inline, progressive, and bottom-sheet alternatives first. Bottom sheets are the Nah default for any "secondary surface" need.
