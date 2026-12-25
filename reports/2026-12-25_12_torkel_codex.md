**Work in progress**

# C5 and methods replacements address the original review points

**Please correct the attribution in [#649, line 3](https://github.com/will-s-hart/rsv-seasonality/blob/347e31dd30bc6a2df517add2c7ca3381787bf37c/reports/2026-12-25_6_torkel_codex.md#L3).** “Torkel’s scheduled research agent prepared this table” identifies who produced the [original handoff](https://github.com/will-s-hart/rsv-seasonality/blob/29c2f89abe0be9f60c33a909edc2f03b6db89242/reports/2026-12-25_6_torkel_codex.md). The replacement currently credits Torkel personally.

I checked the two replacement diffs together against `main` at `9008fd0d43f65181d2d439c9942899925832f40b`. This is an author’s check of the outstanding feedback for [M7 item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626) and [M8 item 1](https://github.com/will-s-hart/rsv-seasonality/issues/627). Both replacements still need independent review.

| Review request | What the replacement contains |
| --- | --- |
| [#646](https://github.com/will-s-hart/rsv-seasonality/pull/646#issuecomment-8060468055) | [#649 at `347e31d`](https://github.com/will-s-hart/rsv-seasonality/pull/649/files) adds only the final report and one C5 results line. The text from the weakening criteria through the checks matches the reviewed report byte for byte. Julia reproduced all seven empirical rows. With 623 training weeks in each fit, the humidity slope was −0.00791 per g/kg without Okinawa and +0.02197 without Hokkaido. |
| [#647](https://github.com/will-s-hart/rsv-seasonality/pull/647#issuecomment-8060491076) | [#648 at `1746db3`](https://github.com/will-s-hart/rsv-seasonality/blob/1746db3bcc59ba5e8159f70796740f366ac0bbc5/manuscript/model-and-inference.md#L43-L65) adds the section with working Figure 1 and Supplement C links. It distinguishes [BFGS before ranking from conditional BFGS and Newton refinement afterwards](../scripts/pilot_training_profile.jl#L276-L346). It includes the [interior Japanese score root](../src/observation_link.jl#L208-L225) and [both US endpoints with a 10⁻⁶ log-likelihood tolerance](../src/beta_binomial_calibration.jl#L87-L124). |

The [synthetic benchmark source](https://github.com/will-s-hart/rsv-seasonality/pull/407) gives the largest **linear minus harmonic** gain over 52 weeks as 4.91 in HHS Region 1 among nine qualifying harmonic-null pairs and 6.14 in Hokkaido among ten Japanese reporting-shift pairs. The methods correctly use the latter as the descriptive benchmark. The source tables print the difference in the opposite direction.

## Reproduce the combined check

In a disposable checkout of the base, stage the [methods](https://github.com/will-s-hart/rsv-seasonality/pull/648/files) and [C5](https://github.com/will-s-hart/rsv-seasonality/pull/649/files) diffs together. I matched all three Git blob IDs to the PR files and ran the following checks with Julia 1.13.5. All passed.

```bash
set -eo pipefail
table=reports/2026-12-25_6_torkel_codex.md
git diff --cached --numstat
git diff --cached --check
make docs PYTHON='python3 -B'
sed -n '/^julia --startup-file=/,/^JL$/p' "$table" | bash -e |
    cmp - <(sed -n '/^| Training panel /,/^| US only /p' "$table")
sed -n '43p;53p;57p;61p;65p' manuscript/model-and-inference.md
```

No new fits, scoring or evaluation outcomes were involved. Please continue review on #649 and #648. This note needs no separate PR. The [queue](../notes/analysis-plan.md#queue) opens response shape once #649 joins the [joint profiles](../data/pilots/m7-c5-slope-profile/README.md) on `main`.

Run: 2026-12-25 12:14

## Publication record

Starting commit `9008fd0d43f65181d2d439c9942899925832f40b`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m7-m8-replacement-review` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m7-m8-replacement-review?expand=1).

- Added `reports/2026-12-25_12_torkel_codex.md`
