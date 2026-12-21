**Ready for review**

# Reproduce the selected neural weather cells in #569

**The first synthetic contrast changed across runs even though both fits passed the gradient check.** On Julia 1.13.5 the fitted log Japan-to-US weather multiplier ratio differed by +0.697 between its highest and lowest cells. The generating difference on that pair was −0.009. In the [review on Julia 1.12.7](https://github.com/will-s-hart/rsv-seasonality/pull/569#issuecomment-7913430092) the same seeds gave +0.541 and +0.342 (maximum absolute gradient `2.08e-6`). The review did not report the cell coordinates or simulated input digests. I could not separate changes in the simulated inputs from changes in optimisation.

[M6 #427](https://github.com/will-s-hart/rsv-seasonality/issues/427) · Draft country-contrast figure · [#569](https://github.com/will-s-hart/rsv-seasonality/pull/569) on `torkel/2026-12-21-m6-neural-weather-cell-profile`, starting at `bcc517210fa0ef854ba021b4127a4e257ce3f21c` with `main` at `c2f70db`. I reran the [example](2026-12-21_3_torkel_codex.md#synthetic-result) on 830 synthetic 2013–2016 training weeks and added the PR citation and version caveat to [M6 results](../notes/results.md#m6-interpretation). The combined branch retains the [#556 instructions](../scripts/README.md#country-contrast-agreement-on-common-weather-m6) and the #565 result. The earlier revision already removed the request for private sharing under [#426](https://github.com/will-s-hart/rsv-seasonality/issues/426#issuecomment-7907131256).

## Selected fits on Julia 1.13.5

The [fixture](../test/neural_cell_fixture.jl) selects the smallest penalised negative log likelihood among eight starts and polishes that solution. The draft figure profiles draw 1. Draw 2 changes only the weekly counts. Cells are given by their lower edges in °C and g/kg, ordered by fitted Japan-minus-US log ratio.

| Synthetic draw | Best start | Final objective | Maximum absolute gradient | Spread of best three | High cell | Low cell |
| --- | ---: | ---: | ---: | ---: | --- | --- |
| 1 | 1 | 2929.889864 | 6.85e−10 | 0.861 | (24, 13) | (28, 18) |
| 2 | 5 | 2952.901307 | 1.48e−6 | 0.843 | (26, 15) | (−10, 1) |

The spread is the range of the three lowest objectives before final polishing. None of the 16 starts met the `1e-4` gradient threshold at that stage. Polishing reduced the selected gradient from 0.00354 on draw 1 and 55.1 on draw 2 to the values above.

The [original fitting commands](2026-12-21_3_torkel_codex.md#reproduction-and-limits) use weather seed 2026122101, count seeds 2026122102 and 2026122103, and optimiser seed 20261209. Use Julia 1.13.5 with four threads, one BLAS thread and the [committed manifest](../environments/pilot-profile/Manifest.toml) resolved under 1.12.6 (Optim 2.3.2, ForwardDiff 1.5.0). Compare `selected_fit` and `start_diagnostics` in each `run.toml`. I obtained these SHA-256 values for `parameters.toml` in draw order.

```text
4bf85d1069602dd7958c4955b2ce92ce12a497e35e94c2ed57cd1e50d259aaa8
32f86a6cc57285d458035c2b00bfa018e5df3fd5e9f215dbe21381cba3df5b97
```

## Recalculate the contrasts without optimising

These rounded coefficients are sufficient to check which cells the two fitted responses select on the same synthetic weather. Columns give standardised temperature and humidity weights, bias and Japan’s signed deviation. The common readout cancels from the paired difference, so the calculation sets it to zero. Use the full fits for likelihoods.

```sh
julia --startup-file=no --threads=4 --project=environments/pilot-profile - <<'JL'
include("test/neural_cell_fixture.jl")
BLAS.set_num_threads(1)
panel, grid = cell_fixture()
weather = hcat(grid.ref.standardised, (r.standardised_weather for r in panel)...)
counts(o) = o isa JapanObservation ? (o.cases, o.sites.network_sites) :
                                     (o.positives, o.denominator.tests)
weeks = [counts(o) for r in panel for o in r.observations]
println(bytes2hex(sha256(join(bitstring.(vec(weather))))))
println(bytes2hex(sha256(join((join(w, ',') for w in weeks), '\n'))))
weights(a) = vec(hcat(a[:, 1:3], zeros(4), a[:, 4]))
first_fit = weights([
  0.79482040  -1.17887230  -0.54883725  -0.27805066
 -1.75612432   1.43686511  -0.11705276  -0.68957561
  0.98794029   0.30374579   0.84678517  -0.40718883
 -1.69541122   2.23470755   0.35994034   0.22346344
])
second_fit = weights([
  0.32415447   1.65526841  -0.74378267  -0.49425203
 -1.34274296  -0.11557599   1.03847408  -0.73542738
  0.49615001  -0.96684165   1.95320370   0.80431157
  0.52599076   0.21731894  -0.73439169   0.03985808
])
for row in compare_cell_draws(grid, first_fit, second_fit)
    println(row["high_cell"], " minus ", row["low_cell"])
end
JL
```

The first two lines identify the standardised weather (reference and model days, including run-in) and draw 1 weekly counts with exposures, respectively. The weather digest is sensitive even to rounding. Compare both before attributing a discrepancy to the optimiser.

```text
7f0e3bfa1960881d42982c316432195c30634b969f8ae30159e3ea7f8840de3a
2b1dba84ad4111e1bd53b7bf2a5c8a492288c731cae15612f2e7a026578ae887
```

On Julia 1.13.5 the calculation selected both original pairs. Across the six [cross-draw contrasts](2026-12-21_3_torkel_codex.md#synthetic-result), the largest difference from the full-precision fits was `2.83e-8` log units. Draw 2 estimated +0.257 on the draw 1 pair, against +0.552 on its own pair (generating difference +0.408).

**Profile replay.** The six initial four-start profiles passed (largest absolute gradient `2.98e-5`, widest spread of the best three objectives 1.01). Requiring equal log ratios on the draw 1 pair cost 4.75 penalised log units with fixed hidden features and 3.06 with refitted features. I completed the [restart sequence](2026-12-21_3_torkel_codex.md#reproduction-and-limits) that previously timed out. After restarting and refining the fit with adjustable features, the penalised loss at equality fell to 2.79 (final gradient `1.27e-8`). At the generating difference the penalised loss was 2.87 and the unpenalised log-likelihood loss was 0.68 (gradient `4.55e-10`). The fitted span across 43 cells was then 0.859, compared with 0.409 in the generating model.

`make -j2 check test-profile` passed, including the 56 [cell-profile assertions](../test/pilot_neural_cell_profile.jl) and finite differences. `make docs PYTHON="python3 -B"` and `git diff --check` passed in a disposable Git copy. No held outcomes entered this work.

**Next action.** Please re-review the [caption](../scripts/README.md#can-the-neural-fit-distinguish-two-weather-cells-m6) against the selected pair. Compare profile losses only for the same cells, targets and data. An empirical profile still requires the [saved four-unit mixed fit](2026-12-14_will_pilot_comparator_scores.md#reproduce-the-table), isolated weekly counts and site or PCR denominators for 2013–2016, flat daily demography and [daily temperature and specific humidity](../data/analysis-inputs.toml) from the native December 2012 openings through 2016 for Hokkaido, Okinawa and HHS Regions 1 and 5. Those inputs were unavailable together.

Run: 2026-12-21 17:00

## Publication record

Starting commit `bcc517210fa0ef854ba021b4127a4e257ce3f21c`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-21-m6-neural-weather-cell-profile` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-21-m6-neural-weather-cell-profile?expand=1).

- Edited `notes/results.md`
- Edited `reports/2026-12-21_3_torkel_codex.md`
- Edited `reports/2026-12-21_7_torkel_codex.md`
- Added `reports/2026-12-21_8_torkel_codex.md`
- Edited `scripts/README.md`
