**Ready for review**

# Compare neural and linear responses on shared and country-specific weather

**In Okinawa, the mean gap between the neural and linear weather terms differed by 0.267–0.280 log units between shared and Japan-only weather.** This shift accounted for 35.9–39.7% of the local variance in that gap. The upper bound was below 6% elsewhere.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft manuscript figure for the shared response surfaces · Base `main` at `9ba62243c41acd8dab73e5fac7d69579f6f91a25`. This analysis stops at the saved 2013–2016 training responses. It uses no held outcomes and changes no fits.

## Empirical results

For each location, take the four-unit shared neural weather term minus the linear term in daily log reproduction potential. Subtract its mean over all 1,461 days. The [figure and caption](../scripts/README.md#how-weather-coverage-divides-response-disagreement-m6) divide the resulting sum of squares into three shares. Each day has equal weight. A shared 2 °C by 1 g/kg cell contains at least one training day from each country.

| Location | Shared / one-country days | Within shared group | Within one-country group | Between group means |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | 1,448 / 13 | 98.2–100.0% | 0–1.8% | 0–1.8% |
| Okinawa | 911 / 550 | 42.9–45.5% | 16.3–19.8% | 35.9–39.7% |
| HHS Region 1 | 1,373 / 88 | 87.8–89.5% | 5.7–11.9% | 0–5.2% |
| HHS Region 5 | 1,402 / 59 | 94.1–96.0% | 0–5.6% | 0–5.9% |

**In Okinawa, the gap varied less around its group mean on Japan-only days** (standard deviation 0.142–0.157) than on shared days (0.178–0.185). The [earlier comparison](https://github.com/will-s-hart/rsv-seasonality/pull/552) found little change in shape RMSE when restricting to shared days (0.216 to 0.209). It retained the full local mean, so the shared-day RMSE still includes the shift in level. The rounded summaries give the shift’s magnitude only. Both groups contributed to training, and neither provides a test of predictive accuracy.

**How much does the number of days matter?** Giving each group half the weight put Okinawa’s between-group share at 37.9–43.0% and Region 1’s at 0–19.5%. Hokkaido and Region 5 had just 13 and 59 one-country days respectively. Their conservative bounds (0–50.3% and 0–43.6%) overlap Okinawa’s under equal weights. The figure keeps the observed day weights.

## Reproduce the draft

```sh
julia --startup-file=no --project=. scripts/pilot_response_partition.jl \
  results/pilot_response_partition/"$RUN_ID"
```

Choose a fresh `RUN_ID`. Outside Git, set `RSV_SOURCE_COMMIT` to the base above. The [calculation](../scripts/pilot_response_partition.jl) allows ±0.0005 for each rounded RMSE in #552. Each range encloses its own share, so endpoints need not sum to 100%. They describe rounding alone and give no confidence limits.

Let A and B be the squared fit-centred RMSEs for all and shared days, and C and D their locally centred counterparts. The squared local mean is M = A − C. For shared fraction p, the between-group variance is p/(1 − p) times the squared displacement of the shared mean from the local mean. That displacement squared is (M + D − B)²/(4M) when M is positive. When rounding permits zero M, as in Hokkaido, the calculation uses non-negative within-group variances to bound the contribution without dividing by M.

**Checks.** I matched the four rows to #552 and inspected the rendered SVG. The [83 focused checks](../test/pilot_response_partition.jl) include a separate least-squares fit on constructed daily responses, equal weighting by replication, zero local offsets and finite differences. The daily input check was synthetic. In a disposable Git copy, `make check`, `make -j2 test-profile`, `make docs PYTHON="python3 -B"` and `git diff --cached --check` passed. Julia was 1.13.5 with the fitting manifest for 1.12.6.

**Next action.** Anyone with the three [pinned training exports](../scripts/pilot_shared_response_agreement.jl) can append `"$ARCHIVE_DIR"` to the command with a fresh output name to plot direct estimates for typesetting. The original daily responses and cell counts were unavailable together.

**M5 access.** To unblock [#426](https://github.com/will-s-hart/rsv-seasonality/issues/426), please run the [blind producers](../scripts/README.md#produce-the-temporal-distributions) with the [ten saved fits](../configs/frozen/README.md#select-the-fits-and-pin-blind-distributions), daily temperature (°C), specific humidity (g/kg) and flat demography from the four December 2012 openings through 2019, and the five outcome-free weekly site or PCR test exports. These inputs were unavailable together. Share distributions privately and publish dated producer and file digests before release. The temporal pair enables common dispersion. Geographic folds need both full and evaluation-only files.

Run: 2026-12-21 07:19

## Publication record

Starting commit `9ba62243c41acd8dab73e5fac7d69579f6f91a25`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-21-m6-weather-response-partition` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-21-m6-weather-response-partition?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-21_2_torkel_codex.md`
- Edited `scripts/README.md`
- Added `scripts/pilot_response_partition.jl`
- Added `scripts/pilot_response_partition_svg.jl`
- Edited `scripts/pilot_shared_response_agreement.jl`
- Added `test/pilot_response_partition.jl`
- Edited `test/runtests.jl`
