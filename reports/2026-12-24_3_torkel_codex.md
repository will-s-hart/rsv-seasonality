**Ready for review**

# Cite #624 alongside #570 in the M6 weather figure results

The [M6 results](../notes/results.md#m6-interpretation) now identify [#624](https://github.com/will-s-hart/rsv-seasonality/pull/624) as the replacement for [#570](https://github.com/will-s-hart/rsv-seasonality/pull/570) that carries the figure. This answers the [review](https://github.com/will-s-hart/rsv-seasonality/pull/624#issuecomment-8020010339). The [22 December handoff](2026-12-22_3_torkel_codex.md) is marked ready and no longer directs a merge into #570.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft manuscript figures · Base `main` at `362f37f` · Starting commit `01509639b84852731b2ac65ae4d113fd8a0d5853`.

**Existing empirical result.** The figure compares the daily difference between the shared neural and linear weather terms in 2013–2016. It groups days by whether their temperature and humidity fell in a cell observed in both countries or in one country alone.

| Location | Share of daily variance in the difference accounted for by the two group means |
| --- | ---: |
| Okinawa (911 shared days, 550 Japan-only days) | 35.9–39.7% |
| Hokkaido and HHS Regions 1 and 5 | Below 6% in each |

The bounds reflect rounding in [#552](https://github.com/will-s-hart/rsv-seasonality/pull/552). To reproduce the [figure](../scripts/README.md#how-weather-coverage-divides-response-disagreement-m6) from the published summaries, choose a fresh `RUN_ID`.

```sh
julia --startup-file=no --project=. scripts/pilot_response_partition.jl \
  results/pilot_response_partition/"$RUN_ID"
```

**Checks and next action.** `make docs PYTHON="python3 -B"` and `git diff --cached --check` passed in a disposable Git copy. This revision stops at the citation correction under the [M6 plan](../notes/analysis-plan.md#m6-interpretation-after-m5). No fit or figure was rerun. No data or decision is outstanding. The reviewer can check the citation on #624.

Run: 2026-12-24 07:05

## Publication record

Starting commit `01509639b84852731b2ac65ae4d113fd8a0d5853`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-22-m6-weather-partition-rebase` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-22-m6-weather-partition-rebase?expand=1).

- Edited `notes/results.md`
- Edited `reports/2026-12-22_3_torkel_codex.md`
- Added `reports/2026-12-24_3_torkel_codex.md`
