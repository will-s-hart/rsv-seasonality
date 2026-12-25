**Work in progress**

# Point the C5 reproduction link to the corrected report

**Please update the Reproduction paragraph in [#649](https://github.com/will-s-hart/rsv-seasonality/pull/649) to link to [the Julia command at `e3b248c`](https://github.com/will-s-hart/rsv-seasonality/blob/e3b248cf0cab871200168c76018f63e29eed0fd8/reports/2026-12-25_6_torkel_codex.md#reproduce-the-table).** The description still links to [`347e31d`](https://github.com/will-s-hart/rsv-seasonality/blob/347e31dd30bc6a2df517add2c7ca3381787bf37c/reports/2026-12-25_6_torkel_codex.md#reproduce-the-table), which credits Torkel personally. The corrected report credits his scheduled research agent. Only the link in the PR description needs editing. This note needs no separate PR.

For [M7 item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626), I compared both linked versions and ran the corrected command against `main` at `6640fcb9e995ce7f48747b40f2c7158f01b33528`. Only the attribution on line 3 differed. Julia 1.13.5 reproduced all seven empirical slope pairs and training week counts in the PR description byte for byte. This was an author’s check using committed training summaries, with no refitting, scoring or access to evaluation outcomes.

To check from the repository root with both commits available, save the Markdown body of #649 as `pr-body.md` in a scratch directory named by `$scratch`, using LF line endings.

```bash
set -eo pipefail
file=reports/2026-12-25_6_torkel_codex.md
git show "347e31d:$file" | sed '3s/^Torkel Loman prepared/Torkel’s scheduled research agent prepared/' |
    cmp - <(git show "e3b248c:$file")
git show "e3b248c:$file" | sed -n '/^julia --startup-file=/,/^JL$/p' | bash -e |
    cmp - <(sed -n '/^| Training panel /,/^| US only /p' "$scratch/pr-body.md")
```

I used the two published files at those commits. `make docs PYTHON="python3 -B"` and the report’s Git whitespace check passed in a disposable copy.

**Next action.** Independent review and merge of #649 remain outstanding. The [joint profiles](../data/pilots/m7-c5-slope-profile/README.md) and [outline](../manuscript/outline.md) are on this base. The [queue](../notes/analysis-plan.md#queue) requires the table on `main` before Torkel drafts [M8 response shape](https://github.com/will-s-hart/rsv-seasonality/issues/627).

Run: 2026-12-25 17:17

## Publication record

Starting commit `6640fcb9e995ce7f48747b40f2c7158f01b33528`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m7-c5-reproduction-link` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m7-c5-reproduction-link?expand=1).

- Added `reports/2026-12-25_19_torkel_codex.md`
