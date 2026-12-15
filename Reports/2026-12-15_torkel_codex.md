**Ready for review**

# Four hidden units for the shared RSV climate response

15 December 2026 · M2 neural setting for matched sensitivities and M3 recovery · Base `main` at `9fc8392c7461c3249f860d63f1108ba320efb46d` · [Climate-response comparison #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

**Use four tanh units and L2 0.1 for the shared temperature–humidity response in the matched comparisons.** At L2 0.1, increasing the width from two to four improved the 2017 score in all four locations. At width four, L2 0.1 led in Hokkaido and Region 1, gained just 0.06 log units over L2 1 in Region 5, and lost to L2 1 in Okinawa. This choice fixes the neural setting across locations for the sensitivity and recovery runs. Selection for held-out scoring remains a joint decision. [M2 grid](2026-12-14_will_pilot_comparator_scores.md) · [Decision record](../notes/decisions.md#proposed)

**Empirical tuning evidence.** Each entry is the first fit’s 2017 log score minus the second fit’s, over the same 52 complete native weeks per location. Fits used 2013–2016 training observations, contemporaneous weather, Japanese NB2 counts with a sentinel-site offset, and US beta-binomial PCR counts with a common fitted concentration. The differences below use the published scores rounded to two decimals. [Location scores and convergence](2026-12-14_will_pilot_comparator_scores.md)

| Paired 2017 score difference | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 |
| --- | ---: | ---: | ---: | ---: |
| Four units minus two, both at L2 0.1 | +68.12 | +0.79 | +12.10 | +9.98 |
| L2 0.1 minus L2 1, both at four units | +48.18 | −52.16 | +27.18 | +0.06 |
| Selected shared neural minus linear weather | +62.61 | −67.75 | −11.04 | −2.56 |

Even Okinawa’s best shared neural setting in the grid (four units, L2 1) scored 15.59 below linear weather. The country-mixed readout recovered 65.73 of the 67.75 log units lost by the selected shared fit in Okinawa, but scored below linear in all four locations. The case for a more flexible response is therefore location-specific on these tuning data. [Shared and mixed fits](2026-12-14_will_pilot_comparator_scores.md)

**Optimisation and identifiability.** The selected fit’s maximum absolute penalised-objective gradient was `6.25e-5`, within the `1e-4` criterion. Its best three starts spanned 8.11 objective units, compared with 0.049 at L2 1. The gradient establishes local convergence. In the implemented network, permuting the four units or reversing the signs of one unit’s input weights, bias and readout preserves its centred response and L2 penalty exactly. With four distinct, non-degenerate units, these operations give 4! × 2⁴ = 384 equivalent parameter vectors. All have the same objective. The 8.11-unit spread therefore reflects differences beyond relabelling and sign. For neural-generated M3 draws, use the existing root mean square error between the fitted and generating responses, each centred on that location’s training weather. [Start diagnostics](https://github.com/will-s-hart/rsv-seasonality/pull/408) · [Centred response](../src/climate_response.jl) · [Fitted penalty](../scripts/pilot_training_fit.jl) · [Recovery metric](../scripts/pilot_recovery_null_refit.jl)

**Reproduction and next action.** I checked the displayed differences against the published empirical table and inspected the response and penalty definitions. This handoff includes no new fit or synthetic draw. To reproduce the underlying tuning scores, run the command below with the saved M2 fit directories, the pinned pilot bundle and regional weather, and a fresh output directory. Torkel can apply this setting to the remaining matched M3 draws alongside the linear and country-mixed comparators. The outstanding recovery branches already cover initial draws. The remaining evidence for promotion is location-level win frequency and recovery of the response on supported weather under each scenario. [Fit commands and full score table](2026-12-14_will_pilot_comparator_scores.md#reproduce-the-table) · [Paired recovery work](https://github.com/will-s-hart/rsv-seasonality/tree/will/m3-country-mixed-paired-refits) · [Joint freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

```sh
julia --startup-file=no --project=environments/pilot-profile scripts/pilot_tuning_score.jl \
  "$PILOT_BUNDLE" "$REGIONAL_WEATHER" "$OUTPUT" \
  "$FIT_ROOT/linear" "$FIT_ROOT/shared-neural-2-l2-0.1" "$FIT_ROOT/shared-neural-2-l2-1" \
  "$FIT_ROOT/shared-neural-4-l2-0.1" "$FIT_ROOT/shared-neural-4-l2-1" \
  "$FIT_ROOT/country-mixed-4-l2-0.1-deviation-0.4"
```

## Publication record

Starting commit `9fc8392c7461c3249f860d63f1108ba320efb46d`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-15-m2-shared-neural-setting` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-15-m2-shared-neural-setting?expand=1).

- Added `Reports/2026-12-15_torkel_codex.md`
- Edited `notes/analysis-plan.md`
- Edited `notes/decisions.md`
