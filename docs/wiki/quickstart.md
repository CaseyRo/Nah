# Nah? codebase wiki

Nah? is a private social network in which each person has one network of up to 150 people, which the app calls their circle. Phones run a Flutter app (a native iPhone prototype is under way) that talks to one small Go server, and the server stores what it does not read. The product is described in the [root README](../../README.md) and the [decision records](../decisions/index.md); this wiki explains how the code fits together and how to run it.

## Run it

The native iPhone prototype builds only on cmbp, by `./run.sh` in `apps/ios` ([how](topics/ios.md)). The server and the Flutter app, in two terminals, from the repository root:

```bash
cd apps/server && go run ./cmd/server
cd apps/mobile && flutter run
```

The server listens on `:8080`, which is where the app looks by default. Nah? is by invitation, so the app first asks for one: `go run ./cmd/server invite` in `apps/server` prints a single-use invitation for the first person on the server. The checks are `go vet ./... && go test -race ./...` in `apps/server` and `flutter analyze && flutter test` in `apps/mobile`.

## Where things are

- `apps/server`: the [server](topics/server.md).
- `apps/mobile`: the Flutter [app](topics/mobile.md).
- `apps/ios`: the [native iPhone prototype](topics/ios.md), mocked data, built on the Mac cmbp only.
- `spike`: the [measurements](topics/spike.md) that decided the server's shape. None of it ships.
- `docs`: the published site, the decision records, and this wiki, which the site does not publish.
- `.github`, `.pre-commit-config.yaml` and `mise.toml`: [delivery](topics/delivery.md).

## Where it stands, 2026-09-23

M1, the walking skeleton, works on one machine: two people can join by invitation, post and read each other's moments, through the real app and the real server. Since CDI-1896 a person gives their name first and every moment carries it, and every invitation works once. The server has run at `nah.casey.berlin` since 2026-09-25 and redeploys on every push to `main`. What remains of M1 is two physical phones against it. Since 2026-12-19 the interface is also being prototyped as a native SwiftUI iPhone app in `apps/ios`, on a mocked circle with no server (CDI-2444); the Flutter app stays and is not extended. The design for the feed, focus and the timeline clock is settled in [`DESIGN.md`](../../DESIGN.md); the native prototype has built the feed and the +, and the clock is next.

## Reading this wiki

Every section heading carries a coverage tag. `high` means the section can be trusted on its own, `medium` means the linked sources hold more detail, and `low` means read the sources. For exact behaviour, types or syntax, read the code: this wiki explains why things are the way they are and how to operate them, and it never restates what the code says.

## Map

- [quickstart.md](quickstart.md): this page.
- [topics/server.md](topics/server.md): the Go server, person files, sign-in and the feed.
- [topics/mobile.md](topics/mobile.md): the Flutter app, the device identity, moments and connecting.
- [topics/ios.md](topics/ios.md): the native SwiftUI iPhone prototype, its mocked circle and how it is built on cmbp.
- [topics/spike.md](topics/spike.md): the measurement harness, its thresholds and its results.
- [topics/delivery.md](topics/delivery.md): hooks, workflows, the container, the toolchain pin and the deploy.
- [concepts/invisible-deploys.md](concepts/invisible-deploys.md): why a deploy must never be noticed, and everything that shapes.
- [concepts/opaque-moments.md](concepts/opaque-moments.md): why the server never reads a moment, and what that costs.
- [schema.md](schema.md): topics, sections and conventions, for whoever edits or recompiles this wiki.
- [log.md](log.md): what each compile changed.
