**Ready for review**

# Show how the shared neural comparator changes the Japan–US contrast

**The mixed network gained 40.71 training log-likelihood units over a shared network that learnt its own weather features.** It gained 186.05 over a shared model restricted to the mixed network’s features. The difference between the two shared fits accounts for 145.34 units, or 78% of the larger gap.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft manuscript figure for the [country contrasts](https://github.com/will-s-hart/rsv-seasonality/issues/65) · Base `main` at `9ba62243c41acd8dab73e5fac7d69579f6f91a25`.

## Empirical training results

The [figure and caption](../scripts/README.md#country-contrasts-and-the-shared-neural-comparator-m6) combine the [shared fit](https://github.com/will-s-hart/rsv-seasonality/pull/408), [location scores](2026-12-14_will_pilot_comparator_scores.md), [weather map](https://github.com/will-s-hart/rsv-seasonality/pull/544) and [fixed-feature profile](https://github.com/will-s-hart/rsv-seasonality/pull/551). Both networks used four tanh units, zero lag and the same 830 complete weeks in 2013–2016. Japan used NB2 with a sentinel-site offset and the US used beta-binomial PCR counts given tests. Each gain below compares a profile point with the separately trained shared network. Positive values favour the profile point.

| Scale of fitted country deviation | Log likelihood gain | Gain after penalties | Median Japan/US weather multiplier ratio (range across 87 cells) |
| ---: | ---: | ---: | ---: |
| 0 | −145.34 | −129.20 | 1.00 (1.00–1.00) |
| 0.5 | −13.10 | +1.88 | 0.84 (0.60–1.48) |
| 1 | +40.71 | +51.58 | 0.70 (0.36–2.19) |
| 1.5 | −1.48 | +2.54 | 0.59 (0.22–3.24) |

At half and one-and-a-half times the fitted deviation, smaller penalties reversed the comparison with the shared fit. The mixed model’s **unpenalised** gains at the fitted deviation were +11.63 in Hokkaido, −1.19 in Okinawa, +16.53 in HHS Region 1 and +13.75 in Region 5. With the hidden features fixed, all four gains were positive, including +26.28 in Okinawa.

The two curves use identical weather points and a common reference, so the shared output weights cancel from their log ratio. Scaling the country deviation by half therefore takes the square root of each cell ratio. The ranges describe variation across weather cells. They give no confidence limits. All selected fits passed the gradient threshold, but the profile fixes a direction learnt from the same outcomes. Before final refinement, the best three starts spanned 8.11 objective units for shared and 16.1 for mixed. These local optima cannot establish a national difference in transmission.

## Reproduce and review

```sh
julia --startup-file=no --project=. scripts/pilot_country_profile_figure.jl \
  results/pilot_country_profile_figure/"$RUN_ID"
```

Set `RUN_ID` to a fresh name. In a snapshot without Git, set `RSV_SOURCE_COMMIT` to the base commit above. The [script](../scripts/pilot_country_profile_figure.jl) uses rounded public tables. The shared log likelihood is the penalty minus the objective (22.009574 − 3152.362253). Joint estimates use the more precise totals. The last decimal can change with rounding. I ran no new fit and used no held outcomes.

**Checks.** I matched the inputs to the four published tables and inspected the rendered SVG. In a disposable Git copy, `make check`, `make test-profile`, `make docs PYTHON="python3 -B"` and the whitespace checks passed. Julia was 1.13.5 with the fitting manifest for 1.12.6. The [35 figure checks](../test/pilot_country_profile_figure.jl) include direct paired neural responses, finite differences and a constructed fixture for the unrounded inputs. The original files for that mode were unavailable.

**Next action.** Use the separately trained shared network as the comparator in the draft and label the fixed-feature result as conditional. Before final typesetting, use the [second command](../scripts/README.md#country-contrasts-and-the-shared-neural-comparator-m6) with the original shared fit, profile and weather map directories.

**M5 access.** The [freeze tag](https://github.com/will-s-hart/rsv-seasonality/tree/pilot-freeze) and [ten fit pins](../configs/frozen/README.md#select-the-fits-and-pin-blind-distributions) are available. To unblock [#426](https://github.com/will-s-hart/rsv-seasonality/issues/426), anyone with private access can run the [blind producers](../scripts/README.md#produce-the-temporal-distributions) on the saved fit files, daily temperature (°C), specific humidity (g/kg) and flat demography from the native December 2012 openings through 2019 for all four locations, with the five outcome-free exports of weekly sentinel sites or PCR tests. These inputs were unavailable together. Please share the distributions privately and publish dated producer and file digests. The temporal pair enables common dispersion. Each geographic pair needs full and evaluation-only files before calibration release.

Run: 2026-12-21 07:00

## Publication record

Starting commit `9ba62243c41acd8dab73e5fac7d69579f6f91a25`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-21-m6-neural-country-contrast-figure` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-21-m6-neural-country-contrast-figure?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-21_torkel_codex.md`
- Edited `scripts/README.md`
- Added `scripts/pilot_country_profile_figure.jl`
- Added `test/pilot_country_profile_figure.jl`
- Edited `test/runtests.jl`
