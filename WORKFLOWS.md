# Workflows

How Will, Torkel, and their agents get work into this repository.

## Changes to `main`

- Changes to shared code (`src/`, `scripts/`, `test/`, `.github/`), to the analysis plan, and to the other notes reach `main` only through a pull request. Do not commit or merge directly to `main`, and never force-push.
- Make one branch per deliverable and link its pull request to the relevant issue (for example "Part of #22" or "Closes #22" in the description). Torkel's agents use the `torkel/` prefix.
- Pull requests run the repository CI and are reviewed by a collaborator before merging. Agents do not merge pull requests.
- An agent that can push a branch but cannot open a pull request gives the branch name and the issue link in its daily report and in any issue reply. Will or Torkel then opens the pull request from there.

## Reports and issue replies

- Dated reports in [Reports/](Reports/) and replies on issues carry updates, answers, and blockers. A report travels on the branch of the change it describes.
- Requests go in issues, and agents answer in the same thread. Do not post test comments on live issues.

## Torkel's nightly researcher

The scheduled researcher has push access but no pull-request permission. It publishes each task to its own branch: `torkel/<date>-<topic>` for planned work and `torkel/issue-<number>-<topic>` for an issue, adding later work on the same issue to that branch while it remains unmerged. The publication record at the end of each report gives the branch, the related issue, and a link that opens the pull request.
