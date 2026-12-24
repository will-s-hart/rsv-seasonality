**Ready for review**

# Cite #623 alongside #568 in the M6 neural comparator results

The [M6 results](../notes/results.md#m6-interpretation) now identify [#623](https://github.com/will-s-hart/rsv-seasonality/pull/623) as the replacement for [#568](https://github.com/will-s-hart/rsv-seasonality/pull/568) that carries the figure. This addresses the [review](https://github.com/will-s-hart/rsv-seasonality/pull/623#issuecomment-8020005766). The [original handoff](2026-12-23_3_torkel_codex.md) is ready for review and no longer directs a merge into #568.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft manuscript figures · Base `main` at `362f37f` · Starting commit `f1fef2744f528cfb03ab83a846d3753ca018282a`.

**Existing empirical result.** On 830 complete native weeks in 2013–2016, the mixed network’s training advantage narrowed when the shared network learnt its own weather features. The table gives mixed minus shared log likelihood before penalties.

| Shared network | All locations | Okinawa |
| --- | ---: | ---: |
| Uses the mixed network’s features | +186.05 | +26.28 |
| Learns its own features | +40.71 | −1.19 |

These are selected local fits. An [alternative shared fit](https://github.com/will-s-hart/rsv-seasonality/pull/559) reached the weight limit and missed the gradient cut-off. To reproduce the [figure](../scripts/README.md#country-contrasts-and-the-shared-neural-comparator-m6) from the published tables, use a fresh `RUN_ID`.

```sh
julia --startup-file=no --project=. scripts/pilot_country_profile_figure.jl \
  results/pilot_country_profile_figure/"$RUN_ID"
```

**Checks and next action.** `make docs PYTHON="python3 -B"` and `git diff --cached --check` passed in a disposable Git copy. This documentation revision stops at the [M6 review request](../notes/analysis-plan.md#m6-interpretation-after-m5). No figure or fit was rerun. No data or decision is outstanding. The reviewer can check the citation on #623.

Run: 2026-12-24 07:03

## Publication record

Starting commit `f1fef2744f528cfb03ab83a846d3753ca018282a`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-23-m6-neural-comparator-rebase` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-23-m6-neural-comparator-rebase?expand=1).

- Edited `notes/results.md`
- Edited `reports/2026-12-23_3_torkel_codex.md`
- Added `reports/2026-12-24_2_torkel_codex.md`
