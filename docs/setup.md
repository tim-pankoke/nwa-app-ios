# Setup and release

The steps only the User can do, or approve. Each says when it is due.

## 1. Branch protection and labels

Done, and nothing is due here unless one of them changes:

- `main` is the default branch, and protected: a PR, with the checks `make check` and `make e2e` green, no force push, and no exception for admins.
- The labels of `docs/agents/triage-labels.md` are in place.

When a CI job is renamed, the required checks in the repo's settings (Branches → `main`) need the new name, or no PR can merge.

## 2. Xcode

Install the Xcode that `.xcode-version` names, and an iOS simulator runtime with the device the Makefile's `DEVICE` names. To move to a newer Xcode, change `.xcode-version` in a PR, and with it `runs-on` in `.github/workflows/ci.yml` where the runner image does not hold that version.

## 3. Building to the iPhone

Due whenever the User runs the app on their iPhone. Agents never run the app on a device.

1. **The team**: create `App/Local.xcconfig` with one line, your team ID in place of the invented one:

   ```
   DEVELOPMENT_TEAM = A1B2C3D4E5
   ```

   Git ignores the file, and `App/Project.xcconfig` includes it where it exists, so the ID stays out of the public repo. The ID is the ten characters on developer.apple.com, under Account in the membership details. Leave the team in the target's Signing & Capabilities in Xcode as the file sets it: a team chosen there goes into `project.pbxproj`, and `make check` fails while that holds one.

2. **The iPhone**: connect it to the Mac, unlock it, and trust the Mac when it asks. Turn on Developer Mode in Settings → Privacy & Security → Developer Mode.

3. **The build**: open `App/NWA.xcodeproj` in Xcode, signed in with the team's Apple ID. Choose the iPhone as the run destination, and run (⌘R).

## 4. The weekly check of the club's pages

Every Monday, the workflow `.github/workflows/club-pages.yml` compares the club's pages with their last known fingerprints, and opens an issue labelled `needs-triage` where one differs. It needs no setup. Two cases need the User:

- **It no longer runs.** GitHub switches a scheduled workflow off in a public repo after 60 days without activity in it. To switch it on again, open Actions → The club's pages on GitHub and choose "Enable workflow", or run `gh workflow enable club-pages.yml`. Then run it once by hand, with "Run workflow" on the same page or `gh workflow run club-pages.yml`, for the weeks it missed.
- **A run failed.** The club's site could not be reached, or answered with something else than its pages. The run's log names the page. Nothing was compared, so run it again by hand once the site is back. If it is back in a new form, the scripts need a change.

## 5. The User's Check of a Water

Agents enter the Rules of the Waters, and the app says "Noch nicht geprüft" at each Water until the User has compared them with the club's sources. Due once the Rules of a Water are entered, and again each time they change: its Check then no longer counts, without anybody taking it back.

1. **The sheet for the Check**: on an up-to-date `main`, run `make sheet-for-check WATERS=unchecked`. It writes `artifacts/sheet-for-check.md`, which git ignores, and is best read rendered, such as in the preview of an editor. It has what the app states about each Water that is not checked: its Status through the year, its Stretches, Rules, Predator Rules and fish, with the links to the club's page and to the source of each Rule. `WATERS='505 720'` limits it to these Waters, and without `WATERS` it has all.
2. **The comparison**: compare everything the sheet says about a Water with its page and the sources, and also look there for a Rule that the sheet lacks. Where something is wrong, open an issue that names the Water and the source, and leave the Water out of the next step. It is due again once the correction is merged.
3. **The Check**: on a branch of its own, enter the Waters you have compared, by their numbers:

   ```
   git switch -c check/505-720
   make enter-check WATERS='505 720'
   ```

   It writes today's date and the fingerprint of their Rules into the document, raises its version, and changes nothing else. It takes the Rules as they are in your working tree, so they have to be the ones on the sheet.
4. **The PR**: renew the fingerprints of the club's pages you have compared these Waters with, or the weekly check reports a page you have already seen. Leave out a page you did not look at. The names of the pages are in `.github/club-pages.tsv`. Then commit both files, push the branch, open the PR, and merge it once its checks are green. No agent merges it.

   ```
   make fingerprints PAGES='still/505 still/720'
   git commit -am 'chore(rules): enter the Check of 505 and 720'
   git push -u origin check/505-720
   gh pr create --fill
   ```

The document may hold the Rule books of several Seasons. Both commands are for the newest one. A Check covers neither the General Rules nor the course of a river's line on the map.

## 6. Releasing: not set up yet

A release will be a tag on `main` that the User pushes (ADR 0001). Everything behind it is open and gets a grilling session of its own, once there is an app to ship:

- the Apple Developer team, and how the app is signed;
- the bundle ID, now the placeholder `de.tim-pankoke.NWA`, which is final once the app is on App Store Connect;
- who archives and uploads to TestFlight: the User in Xcode, or CI;
- the version scheme behind `MARKETING_VERSION` and the build number.
