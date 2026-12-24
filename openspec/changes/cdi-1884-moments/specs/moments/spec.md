## Purpose

What a moment is: a text, a photo, a voice recording, a song or a spot (2026-12-24, ADR-0006), with an optional short line and place, prepared and sealed on the phone, never edited, and deletable by the person who posted it.

## ADDED Requirements

### Requirement: Four types of moment

A moment SHALL be exactly one of text, voice, photo or music (ADR-0006, amended 2026-09-15). A text moment SHALL be words, from a single line to a full written post of up to 10,000 characters, with no visible counter (ADR-0004, ruled 2026-09-23). A voice moment SHALL be one recording of up to sixty seconds. A photo moment SHALL be one photo. A music moment SHALL be one song. There SHALL be no drafts: a moment is either posted or discarded (ADR-0008).

#### Scenario: Recording a voice moment

- **WHEN** a person records a voice moment and keeps talking
- **THEN** recording stops at sixty seconds, and what was recorded can be posted or discarded

#### Scenario: A long text

- **WHEN** a person types past the length a text moment allows
- **THEN** the text stops growing, and no counter or number is shown

#### Scenario: Leaving without posting

- **WHEN** a person leaves a composer without posting
- **THEN** nothing they composed is kept for later

### Requirement: A text can be a full post, with an optional title

The text composer SHALL offer an optional title of at most 100 characters, with no counter, above the text (ruled 2026-09-23). The title SHALL travel inside the moment, and an app that does not know it SHALL show the moment's fallback sentence or its text, never an error (ADR-0016).

#### Scenario: Writing a post

- **WHEN** a person gives a text moment a title and several paragraphs, and posts it
- **THEN** the posted moment carries the title and every paragraph

#### Scenario: A line with no title

- **WHEN** a person writes one line and no title
- **THEN** it posts as a text moment exactly as before

#### Scenario: An older app

- **WHEN** a long text with a title reaches an app that predates titles
- **THEN** that app shows the text, or the fallback sentence its author's app wrote, and keeps running

### Requirement: A voice moment can be read

A voice moment SHALL carry a transcript of what was said, made while recording by the operating system's on-device speech recognition on the poster's phone, never by a server or another model, and sealed inside the moment with the recording (ruled 2026-12-21, CDI-2447; the dated exception in the no-AI requirement). The transcript SHALL NOT be edited by anyone. When on-device recognition is not available on the phone, the voice moment SHALL post without a transcript.

#### Scenario: Posting a voice moment

- **WHEN** a person records a voice moment and posts it
- **THEN** the moment carries what they said as text, made on their phone, and it can be read in their circle

#### Scenario: No on-device recognition

- **WHEN** the phone cannot transcribe on the device
- **THEN** the voice moment posts without a transcript, and nothing is sent elsewhere to make one

### Requirement: A song comes from the music apps people already use

A person SHALL be able to start a music moment from any music app's own share action, or by pasting a link to a song. The phone SHALL look the song up through a song-link lookup service, which returns its title, artist, artwork and its links on other music services. The lookup SHALL run from the phone and never through a Nah? server, and SHALL send the service nothing but the song's link. The artwork SHALL be fetched once on the posting phone and sealed with the moment, and the title, artist and links SHALL travel sealed inside it (ADR-0012, ADR-0016). When the lookup cannot be reached, the person SHALL be able to type the title and artist and post with the link they shared (ruled 2026-09-15).

#### Scenario: Sharing from a music app

- **WHEN** a person taps Share on a song in their music app and chooses Nah?
- **THEN** the music composer opens with the song's title, artist and artwork filled in

#### Scenario: Pasting a link

- **WHEN** a person pastes a link to a song into the music composer
- **THEN** the song's title, artist and artwork are filled in the same way

#### Scenario: The lookup is unavailable

- **WHEN** the song-link lookup cannot be reached
- **THEN** the person can type the title and artist, and post the song with the link they shared

#### Scenario: What the lookup learns

- **WHEN** a song is looked up
- **THEN** the service receives the song's link and no name, identifier or circle of the person, and no Nah? server receives anything about the song

### Requirement: An optional short line on photo, voice and music

The composer for a photo, voice or music moment SHALL offer one optional short line of at most 140 characters, with no counter, which travels inside the moment. A text moment SHALL NOT offer one; its title is the only thing it carries above its words (ruled 2026-09-15 and 2026-09-23).

#### Scenario: A photo with a line

- **WHEN** a person adds a short line to a photo and posts it
- **THEN** the posted moment carries the photo and that line

#### Scenario: A text moment

- **WHEN** a person composes a text moment
- **THEN** no separate short line is offered, only the optional title

#### Scenario: A long line

- **WHEN** a person types past 140 characters in the short line
- **THEN** the line stops growing, and no counter or number is shown

### Requirement: An optional place, and no location kept

Every composer SHALL offer an optional place. When a composer opens, the place SHALL be filled in with where the person is, and the person SHALL be able to change or remove it before posting (ruled by Casey 2026-12-22, COS-829; replaces the 2026-09-15 ruling that the person first asks for it). The app SHALL ask for location permission the first time a composer opens and never before, with one sentence saying what it is for. It SHALL ask the phone for its location once per composer, and turn it into a place name through the operating system's place lookup: the neighbourhood, or else the district or the city, and never a street or a house number. A place the person has typed, changed or removed SHALL NOT be filled in again. The person SHALL always be able to type a place instead, and SHALL be offered typing when location access is refused or the lookup fails. The moment SHALL carry the place as words only, sealed inside it, and neither the app nor any Nah? server SHALL keep coordinates (ruled 2026-09-15).

#### Scenario: Using the phone's location

- **WHEN** a person opens a composer and location access is allowed
- **THEN** the name of the neighbourhood they are in appears as the place, they can change or remove it, and the posted moment carries only that name

#### Scenario: Removing the filled-in place

- **WHEN** a person removes the place the phone filled in
- **THEN** it stays empty, and the moment posts without a place

#### Scenario: Location refused or unavailable

- **WHEN** location access is refused, or the lookup fails
- **THEN** the person can type the place, and the moment posts as normal

#### Scenario: What is kept

- **WHEN** a moment with a place has been posted
- **THEN** no coordinates exist in the moment, in the app's storage or on any Nah? server

### Requirement: Media is prepared and sealed on the phone

A photo SHALL be resized and re-encoded, and its thumbnail made, on the phone (CDI-1843). A voice recording SHALL be encoded on the phone (CDI-1845). Every moment and every piece of media, including a song's artwork, SHALL be sealed on the phone before it is uploaded (ADR-0012), and SHALL travel in the versioned envelope with a plain-text fallback written by the posting app (ADR-0016).

#### Scenario: Posting a photo

- **WHEN** a person posts a photo taken at the camera's full resolution
- **THEN** what leaves the phone is a sealed, resized photo and a sealed thumbnail

#### Scenario: A call during a recording

- **WHEN** a call arrives while a person is recording a voice moment
- **THEN** recording stops cleanly, and the person can post or discard what was recorded once they return

### Requirement: No editing, and deleting leaves a marker

A posted moment SHALL NOT be edited (ADR-0008). The person who posted a moment SHALL be able to delete it. The server SHALL then discard its content and media and keep only who posted it and when, and wherever the moment appeared SHALL show that it was deleted (ruled 2026-09-15). Phones that already hold the moment SHALL be told at once to drop it and its media, and a phone that cannot be reached SHALL drop them at its next load.

#### Scenario: Deleting

- **WHEN** Maya deletes a moment she posted
- **THEN** everyone whose feed or page held it sees, from their next load, that Maya's moment was deleted, at the time it was posted, and nothing of what it held

#### Scenario: A phone that already showed it

- **WHEN** Maya deletes a moment that Sam's phone had already loaded
- **THEN** Sam's phone is told at once to drop the moment and its media, or drops them at its next load if it could not be reached

#### Scenario: Someone else's moment

- **WHEN** a person looks at a moment someone else posted
- **THEN** they have no way to edit or delete it

### Requirement: A moment without signal waits, and is never lost

A moment posted without a connection SHALL be kept on the phone and sent when a connection returns, and SHALL show as waiting until it is sent (CDI-1847). It SHALL survive the app being closed while it waits.

#### Scenario: No signal

- **WHEN** a person posts a voice moment with no signal
- **THEN** it shows in their feed as waiting to send, and goes out by itself once the phone is online

#### Scenario: Closed while waiting

- **WHEN** the app is closed and reopened before a waiting moment is sent
- **THEN** the moment is still waiting, and is sent once the phone is online

### Requirement: A spot says where somebody is

A person SHALL be able to share where they are as a moment of its own: the name of a place and the area around it, as words, with an optional line (ruled 2026-12-24, ADR-0006). The app SHALL offer places close by from the operating system's lookup and SHALL always let the person type a place instead, also without location access. The moment SHALL carry no coordinates and no map. The person MAY name people from their own circle who are there too; a reader SHALL see a name only when that person is in the reader's circle as well.

#### Scenario: Picking a place close by

- **WHEN** a person shares a spot and picks Plötzensee
- **THEN** their circle reads the name and the area, and nothing in the moment says where exactly

#### Scenario: Without location access

- **WHEN** a person has refused location access
- **THEN** they type the place, and it posts like any other

#### Scenario: Somebody the reader does not know

- **WHEN** Sam names Maya and Kim, and Lotte has only Maya in her circle
- **THEN** Lotte reads that Sam is there with Maya, and nothing tells her that somebody else was named
