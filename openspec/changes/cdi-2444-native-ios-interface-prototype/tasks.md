# Tasks

## 1. Ground

- [x] 1.1 Add a dated note to ADR-0001 and update the Platform line in `PRODUCT.md`, then recompile the wiki; verify `docs/wiki/topics/mobile.md` names the native app and markdownlint passes
- [x] 1.2 Scaffold `apps/ios` (`project.yml`, app entry, `.gitignore` for the generated project); verify `xcodegen generate` succeeds on cMBP
- [x] 1.3 Clone the repo on cMBP, add a worktree for this branch, and add `apps/ios/run.sh` that builds, installs and launches on this change's own simulators; verify the app opens on an empty Surface 2 ground and a screenshot lands in `~/Desktop`

## 2. Design values

- [x] 2.1 Add the colours, type styles and spacing from `DESIGN.md` in one file, light and dark; verify no view file contains a literal colour (grep)
- [x] 2.2 Bundle Nunito with its licence; verify the wordmark renders in Nunito in a simulator screenshot

## 3. The mocked circle

- [x] 3.1 Add `Person`, `Moment` and the mocked circle: all four types across several days, one of the reader's own with reactions, a long text with a title, a deleted moment, a gap over twelve hours; verify a unit test finds every type and newest-first order

## 4. The feed

- [x] 4.1 Build the header (three faces, wordmark, own avatar, hairline) and the two lanes with the rail; verify against `.impeccable/review/phone-light.png`
- [x] 4.2 Build the four moment treatments, the own-moment reaction foot, the deleted marker and the end of the feed; verify screenshots in light and dark
- [x] 4.3 Check the feed on the smallest, standard and largest simulator and at the largest standard text size; verify nothing is cut off or overlaps the + (the `ios-app` layout scenarios)

## 5. The clock

- [x] 5.1 Write the reading function (time at the middle line, second-hand turn, date, the long-gap rule); verify unit tests for on-a-label, between two moments, across midnight and across a gap over twelve hours
- [x] 5.2 Draw the face to board 04 and place it in the lane; fade in on scroll start, out two seconds after rest, never on a still feed; verify with a simulator recording
- [x] 5.3 Reduce Motion: no face, the nearest lane label emphasised with the date under it; verify a screenshot with Reduce Motion on

## 6. The +

- [x] 6.1 Build the disc: size, place, shadow, pressed state; verify against board 01
- [x] 6.2 Build the bloom: rotation to a close mark, four items on the arc with stagger and the bloom spring, labels, dim and blur, the feed held still and the clock hidden while open; verify with a recording against board 02
- [x] 6.3 Choosing an item opens a sheet naming the type; the close mark, the dim and a swipe close without starting anything; verify a UI test opens the +, finds four items, chooses one and closes
- [x] 6.4 Left-hand placement, VoiceOver labels and states, Reduce Motion; verify the UI test's accessibility audit passes

## 7. On Casey's phone

- [x] 7.1 Add signing settings and a stand-in app icon; verify a Release archive for a generic iOS device builds on cMBP
- [x] 7.2 Add `apps/ios/testflight.sh` after Hauswetter's recipe and upload the first build; verify the build shows in TestFlight for `berlin.casey.nah`

## 8. Feel round

- [ ] 8.1 Put a recording and screenshots of the first slice on `~/Desktop`, on the simulator and in TestFlight; verify Casey's notes are recorded as new tasks in this file

## 9. Polish: feed flow and details

Casey, 2026-12-20: the feed feels too static, too clean, too SaaS; Path's beauty was the attention to each posted item and the flow of the feed. He chose Unsplash photos for the mock moments, a mix of photo faces and initials, and this round's scope: feed flow and details (reacting and focus wait).

- [x] 9.1 Unsplash photos for the three photo moments, the three album covers and five faces, with credits in `apps/ios/MOCK-PHOTOS.md`; verify every file is under 500 KB and every credit links a free Unsplash photo
- [x] 9.2 A face on the rail at every moment, the lane widened to 72pt, a hollow bead for a deleted moment; verify screenshots on all three phones in light and dark and at the largest text size
- [x] 9.3 Details: warm light neutrals, the logo's red dot in the header wordmark, a hairline on photos, speech-shaped waveforms, the record in the music sleeve, a drawing at the end of the feed, press states; verify screenshots and DESIGN.md updated with dated notes
- [x] 9.4 Feed flow: faces land on the rail and moments settle as they scroll into view, photos drift inside their frames, the record slides out of its sleeve; verify a recording, and Reduce Motion turns all of it off
- [x] 9.5 Pull to refresh as DESIGN.md describes, with a mocked new moment arriving on the first pull; verify a recording of both the arriving and the nothing-new case
- [x] 9.6 Motion review of the recordings and a new TestFlight build; verify the reviewer's verdict and the build number

## 10. Touching a moment: reacting and focus

Casey, 2026-12-21: the next slice is focus and reacting, so every tap on the feed does something. Boards 06 (reacting), 07 (focus) and 08 (voice and music in focus) are the spec; where board 06 proposes against DESIGN.md (the row on the foot line, 26pt in the row, Love in Pomegranate), the board is built and DESIGN.md follows.

- [x] 10.1 Reacting: the five reactions unfold along the foot line from the button, the chosen one slides into the disc and lands with a soft haptic, tap again to change or take back, tap outside to fold; verify a recording against board 06 and a UI test that reacts, changes and takes back
- [x] 10.2 Focus for a photo: it grows from its row to the full width on the bare ground and leaves by tap or drag down, the feed returning where it was; pinch to look closer; verify a recording against board 07
- [x] 10.3 Focus for voice and music: the person, the line and a waveform that fills in Pomegranate as it plays (ElevenLabs mock audio), pause, the place; a song's cover, title and artist, its 30s preview after the tap, and the one action to the reader's own service, chosen once (real songs, covers fetched at build time, not committed); verify a recording against board 08
- [x] 10.7 A voice moment can be read (Casey, 2026-12-21: "not that different from a textual update"): a plain "Read it" under a voice moment on the feed opens focus with its transcript shown as text and nothing playing; in focus the transcript reads under the player in Moment type; verify a screenshot of both. The transcript is mock text; how a real one is made (on the poster's phone and sealed, or elsewhere) is Casey's decision with the voice composer, because it touches ADR-0012 and the no-AI rule
- [x] 10.4 Focus for a long text: "Read on" opens the title and the whole text on the bare ground, time and place at the end, no reactions; verify a screenshot and that a short text does not open
- [x] 10.5 Reduce Motion and VoiceOver for reacting and focus; verify the UI test's accessibility audit and a Reduce Motion recording
- [x] 10.6 A new TestFlight build; verify the build number

## 11. The composer

Casey, 2026-12-21 (CDI-2447): the + opens a real composer for each type, mocked: a posted moment lands at the top of your own feed and nothing is sent. Decided with Casey the same day: a voice moment's transcript is made on the phone by on-device speech recognition and sealed with it (the dated exception in the no-AI requirement); a song is picked from the prototype's songs fetched at build time (pasting a link and sharing in come later); swiping down a sheet with something in it asks to discard; a photo comes from the library only. The place is typed in this slice; using the phone's location comes later (it came in group 13).

- [x] 11.1 The composer sheet: Bottom Sheet (Composer) from DESIGN.md for each type, an optional typed place on every type, a Post button that is on only when there is something to post, and Discard asked for when the sheet is swiped down or closed with something in it; verify a UI test that discards and a screenshot of each type
- [x] 11.2 Text, photo and music: a text with an optional title (100) and up to 10,000 characters, a photo from the library, a song picked from the fetched songs, each with its optional short line (140) where the spec offers one, no counters anywhere; verify a UI test that posts each and the moment at the top of the feed
- [x] 11.3 Voice: record up to sixty seconds with a waveform and the time, the transcript made on the phone while recording and shown before posting, post or discard; verify a recording on the simulator and that a posted voice moment plays and reads in focus
- [x] 11.4 Posting: the sheet leaves, the new moment lands at the top of the feed with the arrival motion, and Reduce Motion crossfades it; verify a recording and the motion review. Reviewed 2026-12-21 in two rounds with the focus fixes of group 12 (COS-829): the reaction row in focus ran off screen, text focus zoomed from its "Read on" label and a posted face started late; all three fixed. Two can wait, both system zoom: on leaving a long text about 200ms of the row's text column shows over the shrinking focus text at another size, and about 70ms of doubled title in the music zoom
- [x] 11.5 A new TestFlight build; verify the build number and that Casey posted each type on his phone

## 12. Focus fixes from TestFlight

Casey, 2026-12-21 (COS-829), from the first TestFlight build: music and long-text focus could not be closed on the phone, because the scroll view caught the zoom's drag and there was no control; the album cover was small; and focus gave no way to react.

- [x] 12.1 Leaving focus: every focus type has a quiet 44pt close mark at the top, and a drag down from the top of the scroll closes it, with and without Reduce Motion; verify a UI test that closes music, text and voice focus by the mark and by a drag
- [x] 12.2 The album cover in focus: a square to the 24pt column margins (about 342pt on a standard phone), radius 6, with the waveform, play disc and Listen scrolling below it; verify a screenshot on the small and large simulators
- [x] 12.3 Reacting in focus: the feed's reaction disc and five-reaction row (10.1, same motion and haptic) at the foot of music, text and voice focus, photo focus bare; on your own moment focus shows who reacted, by face and name, as the feed does; a reaction made in focus is the feed's state, so the feed row shows it after focus closes. This replaces 10.4's "no reactions" for long text; verify a UI test that reacts in focus and finds the reaction on the feed row

## 13. The place fills itself in

Casey, 2026-12-22 (COS-829), from TestFlight build 202612211958: "'place' should be automatically the location of the person, they should be able to change it manually." This changes the 2026-09-15 ruling that a person first asks for their location; the specs of `cdi-1881-nah-vision`, `cdi-1882-core-identity` and `cdi-1884-moments` and ADR-0006 carry the dated change.

- [x] 13.1 Every composer fills in the place with the neighbourhood the person is in, asks for location permission the first time a composer opens, keeps no coordinates, and never replaces a place the person typed, changed or removed; a filled-in place alone does not make closing ask to discard; verify unit tests of the name and the draft, and the real lookup on the simulator with a set location
- [x] 13.2 The chip holds a mark that removes the place, and your own moment shows its place on the feed; verify UI tests that post the filled-in place and a changed one, and a screenshot

## 14. Feedback of 22 December

Casey, 2026-12-22, from his [App Prototype Feedback](https://supercut.ai/share/4JP4rSynursm6cBECKaT7I) video on TestFlight. Each finding is its own issue under CDI-2444, built and checked in its own workflow, and follows Apple's Human Interface Guidelines. Skin tones for the reactions wait in the backlog (CDI-2460); commenting on a photo belongs to CDI-1888.

- [x] 14.1 The voice composer no longer crashes on the phone (CDI-2448); verify a test of the real permission path and a recording on Casey's phone
- [x] 14.2 Feed photos are square on the right (CDI-2449); verify screenshots at rest and after focus
- [x] 14.3 The + menu's labels climb in even steps, it opens 20% slower and at up to 120Hz (CDI-2450); verify a recording and the built Info.plist
- [x] 14.4 Pull to refresh plays a jump in time, and a third pull within a minute says to relax (CDI-2451); verify a unit test of the rule and recordings
- [x] 14.5 A short opening screen on a fresh start, skipped by a tap (CDI-2452); verify a recording and a UI test
- [x] 14.6 Song and voice in focus fill the screen, the status bar hidden until a tap (CDI-2453); verify screenshots on the small and large phones
- [x] 14.7 A photo in focus can be reacted to, invites turning the phone, and closes when it is turned back (CDI-2454); verify a UI test that rotates
- [x] 14.8 The song composer plays a preview from the cover (CDI-2455); verify a UI test
- [x] 14.9 The song composer offers what Apple Music plays (CDI-2456); verify a unit test and the refused permission
- [x] 14.10 A photo can be cropped before posting (CDI-2457); verify a UI test and a unit test of the crop
- [x] 14.11 Post comes before its button (CDI-2458); verify a screenshot of each composer
- [x] 14.12 Text is written on the full screen (CDI-2459); verify a UI test and screenshots with the keyboard
- [x] 14.13 The merged app checked as a whole, three independent views (a person; every phone, text size and VoiceOver; the code and Apple's guidelines), their 21 findings fixed and checked again; verify the full unit and UI suites on the merged branch
- [x] 14.14 A new TestFlight build with all of it; verify the build number (0.1.0, build 202612221839, uploaded 2026-12-22)

## 15. The people

Your circle and a person's page (CDI-2468), to board 11, `DESIGN.md` (A person's page), and the `person-page` and `your-circle` specs of CDI-1884 and CDI-1883.

- [x] 15.1 A person's page: opened from a name or face on the feed and from your avatar in the header, with the head, their first moment quoted, their moments in the feed's two lanes and "Show earlier moments"; verify UI tests for opening, going back, earlier moments and your own page, and stills in light, dark and the largest text size
- [x] 15.2 Your circle drawn on a board and chosen by Casey; verify the choice stands in `DESIGN.md` with its date
- [x] 15.3 Your circle: opened from the faces in the header, everyone by name, no count and no ranking, each opening their page; verify a UI test and an accessibility dump
- [x] 15.4 Ending a connection from a person's page, confirmed once and told to nobody; verify a UI test that the person leaves the feed and the circle
- [x] 15.5 The slice checked as a whole and the full suites run; verify Casey has it on his phone

## 16. Round of 23 December

- [x] 16.1 The date under a time is a footnote to it (CDI-2475); verify stills at normal and the largest standard text, 4.5:1 in light and dark, and that VoiceOver still says the weekday
- [x] 16.2 A header photo behind the name on a person's page (CDI-2475); verify the words keep 4.5:1 on a white photo, stills in light, dark and the largest text sizes, and a page without one unchanged
- [x] 16.3 A hundred friends (CDI-2476): your circle and the feed follow a long press on "Your circle"; verify scrolling stays smooth and write the findings in the issue
- [x] 16.4 Both together, the full suites, and a build on Casey's phone

## 17. Reactions that do not take over

- [x] 17.1 From the fourth person on, reactions under your moment are one line, with everyone in a sheet after a tap (CDI-2477); verify unit and UI tests at 3, 4 and 25, no number anywhere, and stills on the feed, in focus and over a turned photo

## 18. The first run

To boards 14 to 16, the `joining` and `who-you-are` specs and `DESIGN.md` (The first run, Edit your page) (CDI-2478).

- [x] 18.1 The missing screens drawn and approved by Casey; verify the rulings stand in `DESIGN.md`
- [ ] 18.2 The first run from the invitation to the arrival on the feed; verify UI tests through all of it with answers, with "Rather not tell" everywhere and without a photo, a film of the arrival, and stills at every text size
- [ ] 18.3 Edit on your own page, header photo and face included, and "See the first run again"; verify UI tests that a change shows on the feed, the page and your circle, and survives a restart
- [ ] 18.4 The slice checked as a whole with the reactions, the full suites run, and a build on Casey's phone

## 19. Feedback of Casey and Emma, 23 December

One test build with all of it, the reactions (17) and the first run (18).

- [x] 19.1 The clock without a second hand (CDI-2479); verify stills of both clocks and that nothing still turns with the seconds
- [ ] 19.2 More room around every moment (CDI-2480); verify stills before and after, and the tests that depend on where rows stand
- [ ] 19.3 A separator between the days (CDI-2481); verify unit tests for the names around midnight and UI tests for posting, pulling and ending a connection
- [ ] 19.4 Place as a moment, sound as one type (CDI-2482); verify Casey chose the look, ADR-0006 says it, and UI tests share each kind
- [ ] 19.5 A song in focus in two equal halves with both actions at the foot (CDI-2483); verify the halves by measurement on three phones
- [ ] 19.6 Everything together: each definition of done checked, a ponytail review, the full suites, one pull request, and a build on both phones

## Workflow follow-up

- Archive the change when Casey accepts the prototype as the base for the MVP; CDI-2444 moves to In Review then.
