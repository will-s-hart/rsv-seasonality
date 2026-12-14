# Compare shared and country-specific neural climate responses

2 December 2026 · Source commit `1c12d8c57f96e5c9898887b272c49446321777e8`

**Task and result.** I connected a centred neural climate response to the synthetic Japan–US renewal experiment and added a reproducible fit for each of Torkel’s three sharing assumptions. The experiment estimates two output weights on a finite grid. It keeps the hidden features, location intercepts, immunity and observation parameters fixed to isolate what pooling can recover. Julia execution is pending, so there are no fitted scores or empirical estimates to report. [Julia experiment](../scripts/synthetic_climate_pooling.jl) · [Climate response](../src/climate_response.jl)

| Fit | Weights estimated from synthetic training weeks | Free output weights |
| --- | --- | ---: |
| Shared | Both weights common to Japan and the US | 2 |
| Mixed | Common temperature-feature weight, country-specific joint-feature weight | 3 |
| Separate | One pair per country | 4 |

**What can be identified.** Let the two hidden features be `tanh(T)` and `tanh((T + q)/2)`, with temperature and specific humidity on their training scales. If `q = T` over the reference and each simulated history, the features have the same value on every day and the same training mean. Only their weight sum enters each country's daily response. In the mixed fit, adding any increment to the shared weight and subtracting it from both country weights leaves both weekly likelihoods unchanged. More weeks along that same line cannot distinguish those weights. Weather away from the line can break this equality. The training grids and the error in the daily response on 2017 weather give separate ways to inspect weak identification when the inputs are correlated. This is an algebraic result for the synthetic design. [Method and run instructions](../notes/modelling-methodology.md#synthetic-comparison-of-shared-and-country-specific-neural-weights) · [Synthetic fixtures](../test/climate_pooling.jl)

**Evidence and scope.** All fits use the same four synthetic locations, diagnosis or reporting weeks, and source-specific likelihoods. The script estimates weights using complete local weeks in 2013–2016, freezes them, then scores 2017 by country. It also compares each fitted daily response with the known synthetic response. The 2018–2019 outcomes play no part in selection or scoring. I checked the supplied branch and PR summaries for overlap. The existing cutoff branch supplies the week rule, and the ERA5 inventory branch already documents the missing holdings for issue 22. Neither the supplied summaries nor the starting tree showed a neural pooling fit. [Original synthetic experiment](../notes/synthetic/synthetic-two-country-renewal.md) · [Cutoff decision](https://github.com/will-s-hart/rsv-seasonality/blob/9d1f0ee/Reports/2026-12-02_2_torkel_codex.md) · [ERA5 inventory report](https://github.com/will-s-hart/rsv-seasonality/blob/752c812/Reports/2026-12-02_torkel_codex.md)

**Blockers and next action.** This run provided filesystem tools only. Torkel can run the commands below in the project environment, then compare the country likelihood grids, 2017 scores and daily response errors across seeds before estimating hidden weights. The empirical fit still needs verified climate inputs for both countries. The staged manifest lists climate as missing. No tracking issue was supplied for this modelling task. Will or Torkel can supply one and open the review PR from the runner’s branch record. [Manifest](../data/analysis-inputs.toml) · [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#decision-gates-and-immediate-actions)

```sh
julia --startup-file=no --project=. scripts/check_setup.jl
julia --startup-file=no --project=. test/runtests.jl
julia --startup-file=no --project=. scripts/synthetic_climate_pooling.jl 20261202
```

## Publication record

Starting commit `1c12d8c57f96e5c9898887b272c49446321777e8`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-02-synthetic-neural-climate-pooling` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-02-synthetic-neural-climate-pooling?expand=1).

- Added `Reports/2026-12-02_3_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Edited `notes/modelling-methodology.md`
- Added `scripts/synthetic_climate_pooling.jl`
- Edited `scripts/synthetic_two_country.jl`
- Edited `src/RSVSeasonality.jl`
- Added `src/climate_response.jl`
- Added `test/climate_pooling.jl`
- Edited `test/dual_number.jl`
- Edited `test/runtests.jl`
