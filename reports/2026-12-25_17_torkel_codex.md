**Work in progress**

# What omitting Okinawa tells us about humidity

**The fitted humidity slope changes sign when Okinawa is omitted. The comparison cannot tell us whether weather in cells observed only in Japan during training explains the reversal.** The refit drops Okinawa’s entire surveillance series and all its weather history, including days in cells that both countries occupied.

For [M8 #627, items 1 and 4](https://github.com/will-s-hart/rsv-seasonality/issues/627), I checked what the two empirical 2013–2016 analyses establish on `main` at `6640fcb9e995ce7f48747b40f2c7158f01b33528`.

| Comparison | What it measures |
| --- | --- |
| [M6 weather coverage](2026-12-24_3_torkel_codex.md) | Okinawa had 911 days in weather cells observed in both countries and 550 in Japan-only cells. The difference between the two groups’ means accounted for 35.9–39.7% of the daily variance in the **neural minus linear weather term**. The range reflects rounding. |
| [Post hoc C5 joint profiles](../notes/results.md#m7-checks-behind-the-papers-claims) | On the 3.00-log-unit contours, the **linear humidity slope** ranged from +0.01685 to +0.02271 per g/kg with all locations and from −0.01557 to −0.00028 without Okinawa. Dependence between weeks makes these regions too narrow. |

The M6 percentage gives no estimate of how much of the C5 slope change came from the 550 days. Keep that distinction when interpreting [Figure 2](../manuscript/supplement.md#figure-2-observed-weather-and-fitted-shared-responses).

**Blocker and next action.** The [outline](../manuscript/outline.md) and [profile figure](../data/pilots/m7-c5-slope-profile/slope-profile.svg) are present. The [queue](../notes/analysis-plan.md#queue) requires the seven-panel table on `main` before drafting response shape. Once [#649](https://github.com/will-s-hart/rsv-seasonality/pull/649) passes independent review and merges, Torkel’s side can write the section. This note needs no separate PR.

```sh
set -e
grep -F '911 shared days' reports/2026-12-24_3_torkel_codex.md
grep -F 'C5 climate-slope profiles' notes/results.md
test -s manuscript/outline.md
test -s data/pilots/m7-c5-slope-profile/slope-profile.svg
test ! -e reports/2026-12-25_6_torkel_codex.md
```

The source checks, `make docs PYTHON='python3 -B'` and the report’s Git whitespace check passed in a disposable copy. No new fits, scoring or evaluation outcomes were needed.

Run: 2026-12-25 17:11

## Publication record

Starting commit `6640fcb9e995ce7f48747b40f2c7158f01b33528`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-25-m8-okinawa-humidity-interpretation` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-25-m8-okinawa-humidity-interpretation?expand=1).

- Added `reports/2026-12-25_17_torkel_codex.md`
