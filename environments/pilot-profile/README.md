# Training-only pilot profiles

This optional Julia 1.12 environment pins Optim 2.3.2, ForwardDiff 1.5.0 and
SpecialFunctions 2.9.2. The repository package remains dependency-free. Its
relative `../..` development path in `Manifest.toml` resolves to this checkout.

```sh
julia --startup-file=no --project=environments/pilot-profile -e 'using Pkg; Pkg.instantiate()'
julia --startup-file=no --threads=4 --project=environments/pilot-profile test/pilot_training_profile.jl
julia --startup-file=no --threads=4 --project=environments/pilot-profile \
  scripts/pilot_training_fit.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
  results/pilot_training_fit/linear-baseline --config configs/m4/linear-temporal.toml
```

The [provisional fit configuration](../../configs/m4/linear-temporal.toml)
sets the model, observation laws, lag, retained locations, baseline screen,
opening prehistory cap, optimizer seed, starts and maximum iterations. Supply
data paths and the new output directory on the command line. For neural fits,
also set `hidden_units` and `l2_penalty` and, for a country-mixed fit,
`deviation_l2_penalty`. The configured opening cap must match the active cap
controlled by `RSV_PROFILE_HISTORY_MAX`, which defaults to `0.02`.
The optional TOML field `reproduction_number_floor` sets the lower bound on
each location's reproduction number before seasonal forcing. It defaults to
`1.05` and must be positive and below `6`.
`run.toml` embeds the settings as `run_configuration` and records the supplied
file's digest as `run_configuration_sha256`. The positional commands used in
earlier reports still work and embed their resolved settings.

The unrestricted fit uses only baseline complete native weeks in 2013–2016.
Select `linear` for one shared linear temperature–humidity response, `no_climate`
for annual and semiannual harmonics fitted per location, or `fixed_mixed` for
the historical two-feature weather response with a joint-feature weight per
country. Weather scaling uses 2013–2016 days from the retained locations only.

Select `shared_neural` for the shared one-layer tanh response with equal
location weight in its training reference. Supply the start count and iteration
budget, then the hidden unit count (2–8) and the positive L2 coefficient.
The objective adds the L2 coefficient times the sum of squared network parameters
to the negative training log likelihood. Each hidden unit has a temperature
weight, humidity weight, bias and readout weight. The penalty includes those
four parameters per unit and excludes nuisance and observation parameters.
Neural starts use the same seed with nonzero random weights.

```sh
julia --startup-file=no --threads=4 --project=environments/pilot-profile \
  scripts/pilot_training_fit.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
  results/pilot_training_fit/shared-neural-2-l2-1 shared_neural nb2_offset beta_binomial \
  0 JP-01,JP-47,hhs1,hhs5 8 1000 2 1
```

Select `country_mixed_neural` for the secondary comparator with shared hidden
units and symmetric country readouts. Japan uses the common readout plus a
deviation vector, and the US uses the common readout minus that deviation.
Both responses use the same training reference for scaling and centering.
Supply a deviation L2 coefficient greater than the common L2 coefficient.
The additional coefficient penalizes only the squared deviation weights.
The mixed fit requires a retained location from each country. Its starts use
the same common initial weights as the shared model and zero deviations.
For a provisional four-unit fit with common L2 of 0.1 and deviation L2 of 0.4,
run the following command and pass its output alongside the matching
`shared_neural` fit to the tuning scorer below.

```sh
julia --startup-file=no --threads=2 --project=environments/pilot-profile \
  scripts/pilot_training_fit.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
  results/pilot_training_fit/country-mixed-4-l2-0.1 country_mixed_neural nb2_offset beta_binomial \
  0 JP-01,JP-47,hhs1,hhs5 8 1000 4 0.1 0.4
```

Select `nb2_offset` to fit a common Japan NB2 shape and multiply the case mean by
the weekly sentinel-site count. `nb2_legacy` uses shape 15 without a site offset.
`beta_binomial` fits one concentration across retained US locations. `binomial`
uses the same conditional positivity link and reported-test background. The
remaining arguments are the weather lag (zero to seven days), the comma-separated
retained location IDs, and the optional start count and iteration budget (eight
and 1000 by default). Use a new output directory for each run.

`locations.csv` gives the normalized training log likelihood and number of weeks
by location. `parameters.toml` records the fitted weights and observation and
opening parameters. `run.toml` records the objective and maximum absolute gradient
of every start after its initial polish, the selected fit's gradient and convergence,
the input digests and the run settings. Each endpoint's `bound_diagnostics` reports
a relative position from 0 at the lower bound to 1 at the upper bound, along with
the unpenalized log-likelihood derivative in the coordinate before the bounding
transform. Those coordinates are log reproduction number, the opening susceptible
fraction of the population outside the opening infected pool, log prehistory rate,
log reporting scale and log fitted dispersion. For positions within 0.1%
of either bound, an absolute derivative of at most `1e-4` is stationary. A larger
derivative that points out of the range indicates an active bound, and one that
points into the range indicates a saturated transform. Convergence requires a
maximum absolute optimization gradient of at most `1e-4` and no saturated transform.
Optimization uses the same seeded L-BFGS, BFGS and selected-fit Newton polish as
the historical profile.
Neural run records include the hidden unit count, L2 coefficient and selected
fit's penalty. Mixed run records also include the deviation L2 coefficient.
The published training log likelihood and tuning scores are
unpenalized. The recorded optimization gradient includes the penalty.

## Score saved training fits on 2017

Pass one or more directories produced by `pilot_training_fit.jl`. Each must
contain `parameters.toml` and `run.toml` from a complete training fit. The
combined table requires the same retained locations and eligible tuning weeks
for every fit.

```sh
julia --startup-file=no --project=environments/pilot-profile \
  scripts/pilot_tuning_score.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
  results/pilot_tuning_score/comparators --config configs/m4/score-temporal.toml \
  results/pilot_training_fit/harmonic-baseline results/pilot_training_fit/linear-baseline
```

The [provisional tuning configuration](../../configs/m4/score-temporal.toml)
lists the expected training configurations relative to its own directory.
Pass the fit directories in the listed order. The scorer checks the complete
ordered list of saved settings before reading the tuning observations. The
score run record embeds the scoring TOML and its digest. In each `fits` entry,
`run_configuration` and `run_configuration_sha256` describe the expected
training TOML. Use the producing fit's `run.toml`, pinned by `run_sha256`, for
its original training TOML digest. That producing digest is absent for a
positional fit and can differ for a TOML with equivalent settings.

The scorer propagates each fixed fitted state from the native opening to
31 December 2017 using its original lag, training weather scaling and
observation laws. Daily propagation includes weeks that cross a split.
Scores cover eligible complete training or tuning weeks within their
respective periods. The scorer reproduces the saved training log likelihood
before reporting the summed 2017 predictive log mass and number of weeks for
each location in `locations.csv`. The table also records the selected fit's
gradient and convergence. `weeks.csv` gives each contributing tuning score,
and `run.toml` records the fit identities, input digests and settings.

## Use isolated retained observations

For a named fold, supply the baseline training and tuning CSVs from
`export_pilot_fit_observations.py` and the retained locations' daily demography
CSV files and sidecars. Supply the same pinned regional weather as for a staged
bundle. Both commands read the retained observation exports directly from the
paths given. Use the same training CSV for fitting and tuning.

```sh
julia --startup-file=no --project=environments/pilot-profile \
  scripts/pilot_training_fit.jl --retained-observations \
  "$DEMOGRAPHY_DIR" "$RETAINED_TRAINING_CSV" "$REGIONAL_WEATHER" \
  results/pilot_training_fit/without-hokkaido no_climate nb2_offset beta_binomial \
  0 JP-47,hhs1,hhs5 8 1000

julia --startup-file=no --project=environments/pilot-profile \
  scripts/pilot_tuning_score.jl --retained-observations \
  "$DEMOGRAPHY_DIR" "$RETAINED_TRAINING_CSV" "$RETAINED_TUNING_CSV" "$REGIONAL_WEATHER" \
  results/pilot_tuning_score/without-hokkaido results/pilot_training_fit/without-hokkaido
```

Both CSVs must cover exactly the fitted locations on their native weeks.
The training file supplies complete 2013–2016 weeks and the tuning file
supplies complete 2017 weeks. The training run records
`training_observations_sha256`. Tuning verifies that digest against the fit
and records both observation digests. Historical fits produced before the
training digest was recorded can be scored with their original pinned bundle.

## Generate and refit synthetic recovery draws

These provisional configurations use ten draws for each of the three M3
scenarios. Use a baseline fit covering all four locations at zero weather lag,
with the NB2 sentinel offset and beta-binomial PCR observation laws. The shared
neural teacher must be marked converged with a maximum absolute gradient of at
most `1e-4`.

| Scenario | Configuration | Generating fit |
| --- | --- | --- |
| Harmonic null | [Harmonic null](../../configs/m4/recovery-harmonic-scenario.toml) | Harmonics |
| Japan reporting shift | [Reporting shift](../../configs/m4/recovery-reporting-shift-scenario.toml) | Harmonics |
| Shared-neural positive control | [Shared teacher](../../configs/m4/recovery-shared-teacher-scenario.toml) | Shared neural, width 4 and L2 0.1 |

Use the fit's exact training export. Generation records both export digests,
and refitting a scenario generated this way requires both exports to match.
You can refit the saved synthetic draws from historical fits that predate
retained training digests using the same native weeks and exposures.

```sh
julia --startup-file=no --project=environments/pilot-profile \
  scripts/pilot_recovery_scenarios.jl --retained-observations \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
  "$HARMONIC_FIT" "$SCENARIO_DIR" --config configs/m4/recovery-harmonic-scenario.toml

julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_recovery_null_refit.jl --retained-observations \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
  "$SCENARIO_DIR" "$REFIT_DIR" --config configs/m4/recovery-simple-refits.toml
```

| Refit | Configuration | Scenarios |
| --- | --- | --- |
| Harmonics and linear weather | [Simple pair](../../configs/m4/recovery-simple-refits.toml) | Both nulls |
| Shared-neural grid | [Width 2, L2 0.1](../../configs/m4/recovery-shared-width-2-l2-0.1-refits.toml), [width 2, L2 1.0](../../configs/m4/recovery-shared-width-2-l2-1.0-refits.toml), [width 4, L2 0.1](../../configs/m4/recovery-shared-width-4-l2-0.1-refits.toml), [width 4, L2 1.0](../../configs/m4/recovery-shared-width-4-l2-1.0-refits.toml) | Both nulls |
| Harmonics, linear and shared neural at the teacher setting | [Teacher ladder](../../configs/m4/recovery-teacher-ladder-refits.toml) | Positive control |
| Country-mixed neural, width 4, common L2 0.1 and deviation L2 0.4 | [Country-mixed readout](../../configs/m4/recovery-country-mixed-refits.toml) | Both nulls and positive control |

For positive-control refits, append `--teacher "$TEACHER_FIT"` with the
same fit used for generation. The standard configurations use eight starts
and cover the full draw range. To retry a single draw or generate shards for
the [existing grid summary](../../reports/2026-12-15_will_pilot_neural_promotion.md#reproduction),
set both `first_replicate` and `last_replicate` to its number in a copy of the
refit configuration. Write each shard to the directory layout in that
report.

Both commands embed their supplied settings as `run_configuration` and
the file digest as `run_configuration_sha256` in `run.toml`. Earlier
positional commands still work.

## Refit the country-mixed model on synthetic recovery draws

Use a fitted harmonic null, a Japan reporting-shift scenario, or a fitted
shared-neural scenario. This command fits only the country-mixed model on
the specified draw. Use the same draw for each comparator.

```sh
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/pilot_recovery_null_refit.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
  "$SCENARIO_DIR" "$NEW_OUTPUT" 1 --country-mixed 4 0.1 0.4
```

For shared-neural truth, append `--teacher "$TEACHER_FIT"` with the exact
training fit that generated the scenario. The run records the two penalties
and seeded-start diagnostics. The location table gives scores on complete
2017-equivalent weeks and centered response error on supported training weather.

To refit without opening the staged weekly panel, replace `"$PILOT_BUNDLE"` with
`--retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV"`. Supply
baseline exports covering all four locations. For a scenario generated from
the staged panel, the refit checks the original panel digest against the
inventory pin. Its retained exports can also carry synthetic counts in the
same native weeks. For a scenario generated from retained exports, supply
the exact exports used to generate it. In both cases the refit matches each
draw to the supplied native weeks and exposures and fits the draw's synthetic
counts. The run records the export digests and includes the original panel
digest for scenarios generated from the staged panel.

## Historical profile reproduction

```sh
julia --startup-file=no --threads=4 --project=environments/pilot-profile \
  scripts/pilot_training_profile.jl "$PILOT_BUNDLE" "$REGIONAL_WEATHER" \
  results/pilot_training_profile/legacy-baseline baseline 0 8 1000
```

The final four arguments are the observation screen, fixed weather lag, number
of seeded unrestricted starts and iteration budget per start. Outputs need a
new directory. Only complete 2013–2016 retained weeks enter the objective.
The script verifies the pinned weekly and regional weather files, the
demography output sidecars and the committed demographic source digests.

To use an isolated training export, replace `"$PILOT_BUNDLE"` with
`--retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV"`. Supply the
baseline training export for all four locations. The same regional weather
and demography checks apply. The run record gives the SHA-256 of the training
export and includes the broader weekly panel digest when run from the bundle.
Both input forms use the historical profile model and nuisance settings below.

The first implementation fits the all-location mixed two-feature model. It
profiles the weakest centred daily weather direction in signed RMS units
around the binomial training fit, and the direct US-minus-Japan joint-feature
coefficient difference, including equality. Every constrained fit refits the
remaining climate coefficients and each location's transmission intercept,
opening susceptible fraction, constant daily prehistory fraction and reporting
scale. Multiple starts run in parallel. An unconverged L-BFGS start receives a
BFGS polish. ForwardDiff differentiates the full daily renewal likelihood.
The selected fit also receives a BFGS gradient polish, with objective-change
stopping disabled, if its maximum absolute gradient exceeds `1e-4`.
If needed, a final Newton trust-region step uses the ForwardDiff Hessian to
resolve a stiff direction whose remaining score change is below floating
precision. The same gradient threshold determines convergence.

The susceptible parameter is a share of the population remaining after the
opening infected pool implied by the constant history. Outputs also record its
actual fraction of the total population. This keeps the enlarged history
search compartment-balanced. The default history ceiling is 0.02 per resident
per day. Set `RSV_PROFILE_HISTORY_MAX=0.005` for the narrower-bound sensitivity;
the value and both sets of bounds enter the run record.

Both PCR laws use reported tests as the background shape and conditioning
denominator. Beta-binomial fits profile a common concentration and include the
binomial limit explicitly. Japan uses count NB2 with fixed shape 15 and no
sentinel-size adjustment. The generation, recovery, reporting delays,
300-day immunity time and import pressure are specified in the script and run
record. These are provisional diagnostic assumptions requiring sensitivity
checks; this run does not establish an analysis-wide or scoring freeze.

Generated CSVs retain the exact likelihood keys, parameters, every start's
score and convergence diagnostic, and normalized weekly PCR scores for both
laws at every coordinate. The run TOML records input/source/environment
digests, native propagation dates, the signed direction, reference scaling,
parameter bounds and settings. Report convergence failures and boundary fits
before interpreting a profile. All generated outputs remain ignored.

See [the original diagnostic](https://github.com/will-s-hart/rsv-seasonality/blob/07bca164a5f9bc36e8a0a685e7e514f387d9a3df/Reports/2026-12-09_department_training_likelihood_profiles.md)
for the historical baseline settings, results and verification.
