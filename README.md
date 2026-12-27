# nwa-app-ios

An iOS app for the anglers of the [NWA](https://www.nwaev.de) and its waters.

It is at its start: the app shows one screen with its name. What it does comes with its first spec.

## Development

You need Xcode in the version `.xcode-version` names, and `jq`.

| Command      | Does                                                                                       |
| ------------ | ------------------------------------------------------------------------------------------ |
| `make check` | the format lint, the unit tests, the app's build with warnings as errors, the script tests |
| `make e2e`   | the UI tests on an iPhone simulator; their screenshots land in `artifacts/e2e/`            |
| `make run`   | builds the app and launches it on the simulator                                            |
| `make fmt`   | formats the Swift code                                                                     |

The app's logic is the Swift package in `Core/`; `App/` holds the Xcode project with the SwiftUI app and its UI tests. Open `App/NWA.xcodeproj` in Xcode. `docs/setup.md` has the steps to run the app on an iPhone.

## How the repo is worked on

A requirement becomes code through a pipeline of Claude Code skills and agents: an interview that settles the decisions, a spec, tickets, then one reviewed and simulator-verified pull request per ticket. `docs/agents/pipeline.md` describes it, and `CLAUDE.md` the conventions.

## License

No license: all rights reserved. You may read the code; it is not offered for reuse.
