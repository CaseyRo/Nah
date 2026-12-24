---
title: "ADR-0006 — Three moment types"
permalink: /decisions/0006-three-moment-types/
layout: page
status: Accepted
date: 2026-04-26
---

## Status

Accepted (2026-04-26). Acknowledged most-expensive MVP option.

**Amended 2026-09-15.** Music returns as a fourth moment type in the MVP: a song shared from any music app, sent to the circle like any other moment, with its links to other music services found on the phone by a song-link lookup. A photo or voice moment may carry one optional short line of text, and any moment may carry an optional place. The place comes from the phone's own place lookup when the person chooses to add their location, or is typed by hand, which is always possible and is the way in when location access is refused or unavailable. Nah? keeps no location of its own: no coordinates are stored, and the place travels as words sealed inside the moment, for the person who added it. Location as a moment type of its own stays out, and so does a map. The detail is in the `cdi-1884-moments` OpenSpec change.

**Amended 2026-09-23.** A text moment can be a full written post, not only a line: up to 10,000 characters, with an optional title, and no counter on either. People were reflective on Path, and a line is not enough room for that. It stays the text type, so there are still four types and four items in the +. On the feed a long text shows its title and opening lines, and reading on opens it on its own. The detail is in the `cdi-1884-moments` OpenSpec change (CDI-1899).

**Amended 2026-12-22.** The place is filled in with where the person is when a composer opens, and they can change or remove it, instead of asking for it first (Casey, after posting from the iPhone prototype, COS-829). It names the neighbourhood, or else the district or the city, never a street. Everything else about a place stands: no coordinates are kept, typing is always possible, and refusing location access leaves the place to be typed. The detail is in the `cdi-1884-moments` OpenSpec change.

**Amended 2026-12-24.** Where somebody is becomes a moment of its own, a *spot*, after Casey and Emma used the prototype. It is words only: the name of a place and the area around it, picked from what is close by or typed, with an optional line and, as an experiment, the people from the poster's circle who are there too. Still no map and no coordinates: the phone asks Apple's lookup what is around it, and only the chosen words travel. To stay at four items in the +, music and voice share one, *audio*; they remain two kinds of moment inside. The items are text, image, spot and audio. Naming who is with you touches circles that differ from person to person, so a reader sees a name only when that person is in their own circle too, and otherwise nothing in its place. Whether somebody can be named without being asked is open until the experiment has been used.

## Context

A moment is the fundamental unit of Nah?. What types of moments can a user share? The earlier nah-vision spec listed five (photo/video, text, music, location, sleep/wake). The April session re-cut this down to MVP scale.

The question: which compose flows ship for MVP? Each type is a separate UX surface (composer, card variant, edit/delete affordances, edge cases), so each type is a real cost.

## Decision

Three moment types for MVP: **text, voice, photo**. User picks which to compose. Each type has a distinct composer flow and a distinct card variant.

- **Text.** Padded typographic card. Casual prose, not posts-with-headlines.
- **Voice.** Audio recording with a waveform render. Up to ~60 seconds. Plays inline with a tap-to-play.
- **Photo.** Edge-to-edge media card. Single photo (not carousel) in MVP. Aspect-ratio preserving.

Video, music share, location, and status are explicitly not in MVP.

## Considered alternatives

- **Voice-only MVP.** Rejected. The most opinionated cut, the most distinctive choice (no one else has voice as the primary medium). Strong philosophy fit because voice is hard to fake, hard to perform, hard to dash off. Rejected because Casey wanted three options to test which his actual circle would reach for; locking voice-only is a strong opinion masquerading as scope discipline.
- **Text-only MVP.** Rejected. Too austere. Doesn't differentiate from a group chat. Photo is the lowest-friction option for non-writers in the circle.
- **Five moment types (text, voice, photo, music share, location).** Rejected as scope. Music-share and location each carry meaningful implementation cost (Spotify/Apple Music integration for music; map tile rendering, geocoding, privacy precision controls for location). Both deferred without prejudice.
- **Rich-post (text + photo + voice attachments in a single moment).** Rejected. Mixes mediums and creates a "create-a-post" mental model identical to Instagram/Facebook. We want each moment to be one thing, said in one medium.

## Consequences

Positive:

- Three composer flows is enough variety to learn what the actual circle reaches for in real usage. Casey's circle of 5-10 friends provides real data.
- Each type can have a distinct visual treatment, which makes the feed feel varied (anti-card-grid-disease).
- Voice as a co-equal medium is a real departure from Instagram-shaped apps. Worth shipping for the differentiation even if usage skews to photo and text.

Negative / acknowledged cost:

- Triples the surface area vs. picking one type. Three composer designs, three card variants, three edge-case sets, three sets of error states.
- Voice has hard implementation problems: background recording on iOS without jank, waveform rendering at 60fps, offline-queue with audio blobs, transcript for accessibility.
- Three options up-front splits attention. A simpler "one composer, one medium" might land cleaner.

## What would prove this wrong

- Casey's MVP circle reaches for one type ≥80% of the time and barely uses the other two. (We learn what to cut for v2.)
- The voice composer ships at 60% polish because it carried the most implementation weight, and friends bounce off it specifically.
- A friend describes Nah? as "yet another text + photo app," which means the three-type cut didn't communicate variety even though it was technically present.
