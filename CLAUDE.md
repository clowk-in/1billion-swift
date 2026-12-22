# 1billion-swift — guide for AI agents

Read this file first. It tells you what this repo is, how to test it, and its rules.

## What it is

The push SDK of [1billion](https://1billion.clowk.in) for iOS: the Swift package `OneBillionPush`, with no dependency. It
gives the APNs token, the pushes and the taps. It never calls the API of 1billion: the backend of the app does that.
`1billion-tauri` uses this package, so a change of a public name breaks it.

| Path | What |
|---|---|
| `Sources/OneBillionPush/Types.swift` | what has no UIKit, so `swift test` covers it on a Mac |
| `Sources/OneBillionPush/OneBillionPush.swift` | the SDK, and `AppDelegateHook`, which adds the two token methods to the app delegate of the app |
| `Example/` | the smallest app, and the UI tests. XcodeGen makes the project |
| `scripts/simulator.sh` | runs them in a simulator, with pushes of `simctl`. `BUNDLE_ID` tests another installed app |

## Run and test

```bash
make test        # some seconds
make simulator   # one minute: the token, a push, a tap in the background, a tap that opens the app
```

## Rules

- **Test first.** After a change of the token, the pushes or the taps, run `make simulator`: a unit test can not see them.
- **No dependencies.** iOS 14, because it is the minimum of Tauri.
- **A "no" of the person is `nil`**, never an error.
- **The tap that opened the app is never lost:** `Mailbox` keeps it until somebody listens.
- Do not set `UIApplication.delegate` to `nil`, not even for a moment: iOS frees the delegate and the app stops.
- **Blank lines:** one before `return`, `if`, `guard`, `for` and `switch`, after a `}`, and between groups of lines that do
  different jobs.
- **Docs change with behavior**, in the same commit (`README.md`, `Unreleased` of `CHANGELOG.md`). Simple English.

## Release

- **Bump with a tag commit, always:** a commit on `main` whose subject is `tag(patch|minor|major): ...`.
  When CI passes, `tag.yml` runs `scripts/release.sh`, which makes the commit `release: X.Y.Z` and the tag.
  Do not run `make tag` from an agent session: the session can not push the tag (403), and a release commit
  without its tag leaves the version and `CHANGELOG.md` out of step. Bump only when the maintainer asks.
- `make tag patch|minor|major` (`scripts/release.sh`) bumps the version in `Sources/OneBillionPush/Types.swift`, closes the `Unreleased` section of `CHANGELOG.md`, commits `release: X.Y.Z`, tags `vX.Y.Z` and
  asks before the push. `YES=1` pushes without asking. `make tag X.Y.Z` sets an exact version (higher than the latest tag), when needed. `make -n tag minor` is a dry run.
- A commit `tag(patch|minor|major): ...` on `main` does the same through `tag.yml`, after CI passes.
- The CI runs only `swift test`, on Linux, so it does not see the code with UIKit. Run `make simulator` before a release.
- CI tests the release commit, then `release.yml` makes the GitHub release.
- Never push a `v*` tag by hand: the version in the code must match it.

## Git

- **Conventional Commits** for every commit and PR title: `type(scope): summary`, lower case type, summary in
  the imperative, no period at the end. Types: `feat`, `fix`, `docs`, `refactor`, `perf`, `test`, `build`,
  `ci`, `chore`.
- Commit only when the maintainer asks. Do not watch CI: the maintainer follows it.
- Never credit Claude in a commit or a PR: no `Co-Authored-By: Claude` trailer, no "Generated with Claude Code"
  line. The author is always the maintainer.
