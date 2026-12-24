# Nah? for iPhone

The native SwiftUI app, built as an interface prototype. Every person and moment in it is mocked and lives in `Nah/Circle.swift`; it sends nothing, and keeps nothing but what the first run asks you (see The first run). It asks Apple three things and nobody else anything: the name of the place you are in, places around you or matching what you type for a spot, and the preview of a song chosen from Apple Music (see Composer). iOS 27, iPhone, portrait; only a landscape photo in focus turns with the phone (`Orientation.swift`).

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

A fresh start of the app opens on the wordmark for about two seconds (`Splash.swift`); a tap skips it. DEBUG launch arguments: `-noSplash YES` starts on the feed (the UI tests and `capture.sh` use it), `-splashSeconds 30` keeps it up, `-demoOffline YES` shows the no-connection line, `-axDump <path>` writes the labels VoiceOver can reach to that file (the UI tests read it: XCUITest itself lists hidden elements too). `-demoCircle 13` starts the circle and its feed with that many people (6, 9, 12, 13, 40 or 100), and `-openCircle YES` opens it. `-demoPerson 1` opens that person's page (0 is yours); with it, `-demoScrollTo 107` shows every moment and puts that one in the middle.

## The first run

On a new installation, in place of the opening screen (`FirstRun.swift`, `Profile.swift`): the invitation, your name, gender, pronouns and sexuality, the slow beat, the one real question and a photo, then your face lands on the thread. Someone who updates the app never sees it: an installation counts as new when its data is no more than ten minutes older than the app's bundle. Leaving halfway resumes at the same question; from the slow beat on, at the real question. The answers, two JPEGs (face 600px, header 2000px at most) and your first moment are one profile in Application Support, with complete file protection and left out of backups; nothing is sent or logged. From the next start on the mock shows you as that profile says. It is read when the window appears; on a locked phone, where the file cannot be read, the app waits for the unlock.

DEBUG builds show it, and apply a saved profile, **only with `-firstRun YES`**, so no test, still or recording meets it by accident: `./run.sh standard -firstRun YES -firstRunReset YES` starts it afresh. For stills and films: `-firstRunStep 0...7` opens that screen with a sample profile (0 invited, 1 name, 2 gender, 3 pronouns, 4 sexuality, 6 the real question, 7 photo), `-demoFace face-maya` is the photo "Choose a photo" picks, `-demoPick broken` a pick that does not load, `-demoArrive YES` leaves the photo screen by itself, `-demoQuiet YES` arrives where nobody has posted, with Maya as the inviter.

## Days

Every day on the feed starts with its name (`Days.swift`, DESIGN.md, Days), named again at midnight and when the app comes back. A person's page has dates under the times instead.

## A person's page

A tap on a name or a face, or on your avatar in the header, pushes the page (`PersonPage.swift`). Its navigation bar is hidden, so `EdgeSwipeBack` turns the swipe from the left edge back on. You, Maya, Sam and Jonas have a header photo behind their head; Ana, Bram and Lotte have none. Older moments than the feed's are in `Circle.earlier` and show on pages only. "End connection" (the ellipsis on someone else's page) takes them out of the mock with `Circle.without` until the next launch. The name is set in Nunito Bold, bundled with its licence (`Nah/Nunito-OFL.txt`).

## Your circle

The three faces in the header push it (`CirclePage.swift`): a ring around you up to twelve people, a wall of faces from then on or when the ring does not fit. The mock has six people; in every build a long press on the title "Your circle" steps through 6, 9, 12, 13, 40 and 100 and back, to try it until real circles arrive. From 12 to 13 the ring's one move to the wall plays. The feed follows: whoever is in the circle also posts and reacts (`Nah/Hundred.swift`, the same every launch; six is the feed as it was), and after a change of size it is read from the top again.

## TestFlight

Xcode Cloud does the uploads (since 2026-12-23, COS-873). A merge to `main` that changes `apps/ios` is archived and sent to the internal testers, and a weekly run on Monday keeps a build in TestFlight that has not expired. A pull request into `main` that changes `apps/ios` gets the unit and UI tests on an iPhone 18 Pro. The tests of the microphone, speech and Apple Music permissions skip there, because nobody has answered the alerts; `./run.sh test` on cMBP runs them. `ci_scripts/ci_post_clone.sh` makes what is not committed: the Xcode project, the mock songs and their covers. The workflows live in App Store Connect, under the app's Xcode Cloud tab.

By hand, only when Xcode Cloud cannot: raise `MARKETING_VERSION` in `project.yml` afterwards, because Xcode Cloud counts its builds from 1 and an upload by hand carries a far higher number. On cMBP, from this folder: `./testflight.sh`. It archives a Release build unsigned, then `xcodebuild -exportArchive` signs it and uploads it, with the App Store Connect API key read from 1Password. The build number is the time. It needs an app record for `berlin.casey.nah` in App Store Connect, which only the web interface can create.

## Stand-ins

- Faces, photos and album covers are Unsplash images (`MOCK-PHOTOS.md`); Ana and Bram keep initials on Pomegranate Light, DESIGN.md's fallback.
- The five reactions are simple drawn faces and a heart, not the real illustrations.
- Time is a fixed 24-hour `HH:mm`.

## Composer

The + offers Text, Image, Spot and Audio: a sheet for the last three and the full screen for text (`Composer.swift`); a picked photo can be cropped before posting (`Crop.swift`); posting is mocked and lands the moment at the top of the feed. Songs come from `Songs.json` (eight, made by `fetch-songs.sh`); the chosen song's cover plays its preview. Above them the song composer offers what Apple Music is playing, or played last (`AppleMusic.swift`): permission is asked only on that row's tap, only that one song is kept (finding the last played one compares every song's play date), and its store id is sent to Apple for the preview only once chosen. `-demoMusic playing|changes|played|ask|refused|none` (DEBUG) stands in for the system player, `-demoStoreID` gives the mocked song a real id to look up; the simulator has no Apple Music, so the real player, artwork and permission alert need a phone. The photo comes from the library.

Audio is one sheet: record on top, songs under it. A recording puts the songs aside and the sheet is the voice composer; a chosen song puts the record row aside, and a tap on it again brings it back.

A spot is words only: a name, an area, who is with you and an optional line (`Place.swift`). Its sheet asks for the position once, lists the neighbourhood and MapKit's points of interest within 400 m, and what is typed searches further; the typed words are always the first choice, so it works without location access or network. The coordinate stays in `Place.swift`, is not stored or logged, and only name and area leave that file. `-demoSpots YES` (DEBUG) stands in for the lookup with six places in Berlin.

DEBUG launch arguments for tests and stills: `-demoPhoto YES` (photo preselected; `portrait` cuts it upright), `-demoComposer text|image|spot|audio`, `-demoText "..."`, `-demoSong cover-dreams`, `-demoPosted YES`, `-demoPick broken` (a photo that will not load). `-demoStoreID slow` answers the Apple Music look-up late.

The place (`Place.swift`) fills itself in when a text, image or audio composer opens: the phone is asked once where it is, Apple's MapKit lookup names the neighbourhood, or else the district or the city, and the coordinate is dropped. The person can change or remove it. Location permission is asked the first time a composer opens; refused, the place is typed. `-demoPlace "Prenzlauer Berg"` (DEBUG) stands in for the location, and `-demoPlace ""` finds none, which is how the UI tests avoid the permission alert. To try the real lookup in the simulator: `xcrun simctl location "Nah standard" set 52.5400,13.4240`.

Voice (`Voice.swift`) records up to 60 seconds with a live waveform and the time, to an m4a in the temporary directory. The words are made while recording by Apple's on-device `SpeechTranscriber` and sealed with the moment; they show live and before posting and are not editable. Audio never leaves the phone: with no on-device recognition (speech permission denied, unsupported language, assets not installable) the moment posts with no transcript, quietly, and focus has no "Read it". Microphone permission is asked on the first tap of record. `-demoVoice YES` (DEBUG) plays "recording" out from `voice-sam.m4a` with its transcript word by word, no microphone and no Speech, for the UI tests. The real microphone and on-device Speech cannot be tried in the simulator; check them on a phone.

## Edit your page

"Edit" on your own page (tap your face in the header) opens one full screen (`EditPage.swift`) with your header photo, face, name, gender, pronouns and sexuality; the four rows open the first run's question screens. Nothing changes outside before "Done". Under it, "See the first run again" (prototype only, in Release too) starts the first run with your answers in place; your profile is replaced only when you arrive, and the close mark on the invitation leaves it. Without a first run, Edit starts from the mock's own you, and "Done" keeps that as your profile. A DEBUG build applies a kept profile at launch only with `-firstRun YES`: `./run.sh standard -firstRun YES -firstRunReset YES -firstRunStep 8 -demoEdit YES` opens Edit as Kim (add `-demoFace face-maya -demoHeader header-you` for pictures), and `-demoPhoto YES` / `-demoFace face-maya` are the photos "Choose a photo" picks.
