# One protected main, and releases as tags

The repo keeps one long-lived branch, `main`. Ticket PRs are squash-merged into it, and a release is a tag on it that only the User pushes. We chose this, as in `photo-dup-cleaner-ios`, where the pipeline comes from, because an iOS app has no deploy on push: nothing reaches anyone until an archive is uploaded to App Store Connect, so a second branch would hold finished work back from nothing.

## Considered Options

- **`develop` and `master`**, with finished work collecting on `develop` before the User releases it: rejected. Here a merge into `main` reaches no user, and the release step the User wants is the tag.

## Consequences

- The pipeline targets `main`: the merge gate, `/ship-spec`, the workflow `ship-tickets`, the permission rules in `.claude/settings.json` and the spec check that runs after a spec's last ticket.
- The repo is public, so GitHub can protect `main`: a PR with green checks, no force push. The merge gate and the permission rules stay on top of it, since the gate also refuses drafts, `needs-human` PRs and every PR that is no ticket PR.
- Should a release ever need a fix while `main` holds unreleased work, the fix branches off the release's tag. That is the case a second branch would have covered, and it is rare enough to handle when it comes.
