# Scripts

Julia entry points. Run them from the repository root. The model, fitting, scoring and recovery code is Julia; Python is only for data staging and the M5 independent score check ([python/](../python/README.md)).

- Package scripts use `julia --startup-file=no --project=. scripts/<name>.jl`.
- Fitting scripts use the pinned environment: `julia --startup-file=no --project=environments/pilot-profile scripts/<name>.jl`. Its [README](../environments/pilot-profile/README.md) gives the arguments.

## Fitting the climate response

Use [m10_fit.jl](m10_fit.jl) with the [fitting bundle](../data/m9/README.md#reading-the-bundle-for-fitting). Supply only retained locations. Before model approval, use synthetic data outside the four pilot locations. The examples below generate all their weather, demography and surveillance in Julia. From a checkout, run

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile --threads=2 scripts/m10_synthetic.jl compare "$out/compare"
julia --startup-file=no --project=environments/pilot-profile --threads=4 scripts/m10_synthetic.jl scale "$out/scale"
```

`compare` fits free, increasing and decreasing responses to the same decreasing climate effect. `scale` times one shared fit to 47 synthetic prefectures and ten synthetic regions, each region with two members. Each command writes a run record. The generator and the fitted models use a fixed immunity duration of 300 days. These are numerical examples, outside the detection study.

Both commands write weekly fitted counts and daily log climate effects alongside their generating values. Each fitted column uses the selected fit in `run.toml`, which also gives convergence diagnostics and file digests. The [saved four-location comparison](../data/pilots/m10-monotonic/README.md) describes the CSV columns. Reproduce those saved series at [aa24cdb](https://github.com/will-s-hart/rsv-seasonality/tree/aa24cdbf166c41449378bbaa690db0016a2196bc), which uses daily waning of `1/300`.

The squared weights can produce extreme daily effects within the raw coefficient bounds. Before running the renewal model, the optimiser checks the daily log reproduction number including the local baseline and any change. It reserves half the floating-point exponent range for subsequent products and derivatives. If any location exceeds this limit or the proposed duration gives a non-finite duration or a daily waning probability rounded to zero or one, the whole trial takes the existing coefficient penalty of \(10^{12}+\sum_j w_j^2\), with gradient \(2w\) on the raw coefficients and zero elsewhere. The optimiser can then shorten its step. This check leaves the daily effects of accepted trials unchanged.

If a large fit (more than four locations) still exceeds the gradient tolerance and a Newton step fails, [the optimiser](m10_polish.jl) restarts BFGS at the current solution. It uses the absolute eigenvalues of the estimated Hessian, floored at 0.001, to scale the search. Only a lower penalised objective can replace the previous solution on a restart. The limit is five restarts of up to 500 iterations each. The final gradient and parameter-bound checks are unchanged. The timing includes these steps, compilation of the fit and diagnostics, and excludes the construction of the synthetic panel.

To fit a retained set of locations from a synthetic bundle in the fitting environment, use

```julia
include("scripts/m10_fit.jl")
bundle = read_m9_bundle(ENV["M9_BUNDLE"])
@assert bundle.data_kind == "synthetic"
locations = available_locations(bundle)
inputs = m10_inputs(locations)
shared = ClimateNetwork(4)
problem = m10_problem(inputs.panel, shared)
result = m10_fit(problem)
println(result.diagnostics)
```

Each fit estimates one mean duration of immunity shared by all locations. The fitted coordinate is log duration in days, with a proposed normal prior of mean `log(300)` and standard deviation 0.20. This gives a lognormal prior on days with median 300. The joint objective includes the prior's quadratic penalty once. `result.loglikelihood` gives the surveillance log likelihood without penalties. For comparisons at fixed durations, run `m10_fit(m10_problem(inputs.panel, shared; immunity_days=days))` with 200, 300 and 400 days. The same keyword works with `compare_networks` and `tune_network`. Fixed-duration fits omit the prior. Both types of fit use daily waning probability `-expm1(-1 / days)`. Use `result.immunity_days` for the fitted or fixed duration and `result.waning` to continue the renewal dynamics in a prediction.

Supply `LocationNetwork(shared)` for a penalised location input. Give `m10_problem` the keyword `change=true` for a separate baseline step in each eligible prefecture. Use `compare_networks(inputs.panel)` to fit both monotonic directions and the free network. For rainfall, use `rainfall=true` in location selection, input preparation and network construction or comparison. Set `through` to the last training date when preparing inputs, or `japan_through` for a shorter Japanese history. The fit stores the training scale and log-effect centre together. For an outcome-free geographic target from `geographic_fold_inputs`, use `target_climate_effect(m10_surface(problem, result), target, result.reference)`. This sets any local input to zero. For temporal prediction at retained site `i`, `m10_surface(problem, result; index=i)` uses its fitted input. The climate effect excludes any baseline change.

`ClimateFormula(:linear)` and `ClimateFormula(:quadratic)` each accept `interaction=true`. `ClimateFormula(:minimum)` has its minimum at mean training weather. Use `training_fit_panel(inputs.panel, variant)` and `unrestricted_training_fit` for the existing constant and harmonic models. For the [proposed smoothing comparison](../notes/decisions.md#proposed), call `tune_network(locations, model)` on the retained set for each of `:free`, `:monotonic` and `:varying`. It fits through 2016, scores complete 2017 weeks and refits through 2017. It returns the candidates and flags an unavailable choice if a required fit fails. In the tuning year a baseline change absent from the training window has zero increment.

## Fit the climate networks on original weeks

After Methods approval, supply the 2013–2017 [fitting bundle](../data/m9/README.md)
and the [pooled smoothing strengths](#select-smoothing-from-saved-simulation-fits).
Run from a checkout with the fitting environment.

```sh
julia --startup-file=no --project=environments/pilot-profile --threads=8 \
  scripts/m13_original_regional_fits.jl "$M9_BUNDLE" "$STRENGTHS" "$OUT"
```

The [command](m13_original_regional_fits.jl) writes a directory per setting.
Append one table name to run just that setting. Each directory must be new.

| Table in the strengths file | Hidden units | Models |
| --- | ---: | --- |
| `shared`, `japan_baseline_change` | 4 | Shared, local, increasing and decreasing |
| `rainfall` | 4 | Shared, increasing and decreasing |
| `shared_8`, `japan_baseline_change_8`, `rainfall_8` | 8 | Shared, increasing and decreasing |

Each network uses its own selected strength in that table. Both directions
use the same `monotonic` strength. A missing entry leaves the corresponding
fit unavailable. All fits estimate mean immunity duration. The local
network adds a ninth start at the shared solution, retaining any fitted
Japanese baseline changes. Without that solution the local fit is blocked.
Both monotonic directions must qualify before the higher penalised
likelihood selects a direction. An exact tie favours increasing.

Each `run.toml` lists the locations, excluded locations, eligible weeks,
weather scale and settings. Only the rainfall fits require complete rainfall.
The [paired refit format](../paper/figure-two-three-refits.md) also applies
to `original.toml`. Draw zero denotes the original weeks with unit weights.
Keep it outside the resampled draws when calculating intervals. Use the
status of each model, including when the overall status is `partial`.
A finished run has a `finished_at_utc` field.

For Figure 2, read `shared/run.toml` and `shared/original.toml` together,
and use the corresponding files in `shared_8` for the wider network.
The following Julia example also prepares the fit inputs for the
[Figure 5 summary](../paper/figure-five-fit-and-climate.md).

```julia
include("scripts/m13_original_regional_fits.jl")
const Original = M13OriginalRegionalFits
load_setting(name) = Original.load_original_fits(ENV["M9_BUNDLE"], joinpath(ENV["OUT"], name))
primary = load_setting("shared")
fits = Dict(name => Original.figure_five_pair(load_setting(name))
            for name in ("shared", "rainfall", "japan_baseline_change"))
```

The loader returns `free`, `varying` and `monotonic` as fitted problems and
results or `missing`, together with the original panel and both records.
Figure 5 compares the exact unpenalised log masses on its common calendar.
Keep that calendar fixed if some locations lack rainfall. The missing
weeks then remain visible in the comparison.

## Score prediction for locations left out of fitting

[Fit and predict one group](m13_geographic_fits.jl) at a time. Use the
same 2013–2017 [bundle](../data/m9/README.md#reading-the-bundle-for-fitting)
and output root throughout. Use a new root for each simulated dataset.
The main fits and simulation study await Methods approval.

```sh
for group in hokkaido tohoku kanto chubu kinki chugoku shikoku kyushu okinawa \
             hhs_1_2 hhs_3_4 hhs_5_7 hhs_6_8 hhs_9_10
do
  julia --startup-file=no --project=environments/pilot-profile --threads=4 \
    scripts/m13_geographic_fits.jl "$BUNDLE" "$group" "$OUT"
done
julia --startup-file=no --project=environments/pilot-profile \
  scripts/m13_geographic_fits.jl "$BUNDLE" summary "$OUT"
```

Each group directory contains `run.toml` and `weekly.csv`. Both networks
estimate the weather scale, centre the response and fit using retained
locations with at least one eligible week in 2013–2016. Each model's
`training` list names these locations. Its `tuning_weeks` table counts
their eligible 2017 weeks. Each week must lie wholly within its period
and have a count and positive exposure. All candidates predict the same
2017 weeks. A location with no such weeks still contributes to training.
If none of the training locations has an eligible 2017 week, smoothing
remains unresolved.

All four strengths (0, 1, 10, 100) must qualify. Ties favour less smoothing.
The final refit uses all eligible retained locations in 2013–2017, including
those first observed in 2017. Both monotonic directions must qualify at
each strength and again in the final refit. The direction with the higher
penalised likelihood wins at each fit. The
[transfer rule](../src/geographic_validation.jl) uses same-country donors
and the target's population and testing volume.

The weekly file gives the mean case count and negative-binomial shape in
Japan, or the positivity probability and beta-binomial concentration in
the US, for each model. It contains no target counts. The
[collector](m13_geographic_runs.jl) reads these distributions by group,
location and week, checks the bundle and settings, then supplies
`prediction_pairs` below. It writes the Figure 5 files under `$OUT/summary`.
A simulated bundle with a simulation ID also yields one row in
`geographic-pass.csv`. Absent groups and unusable fits leave gaps. Run
the summary once all intended groups have finished. It creates the
`summary` directory.

### Separate simulated omission

For one simulated draw use its bundle directory, for example
`SIM_BUNDLE="$PANEL/$SIMULATION_ID"`. This command omits Yamaguchi and
all seven Kyushu prefectures together. It rejects empirical bundles.

```sh
julia --startup-file=no --project=environments/pilot-profile --threads=4 \
  scripts/m13_geographic_fits.jl "$SIM_BUNDLE" kyushu_yamaguchi "$OUT"
```

`kyushu_yamaguchi/outbreaks.csv` compares outbreaks in simulated reports
and each model's expected cases per sentinel. The simulated reports set
the quietest week before the series are restricted to common weeks for
peak detection. A failed fit leaves its own counts blank. A gap in an
available series leaves the season blank for all comparisons. The summary
reads only the 14 groups above, so this omission never contributes to
either country's score.

### Using weekly distributions directly

Use [m13_geographic_prediction.jl](m13_geographic_prediction.jl) after both
retained fits have predicted weekly surveillance in each group. Set `bundle`
to the analysis bundle. Set `prediction_pairs` to a dictionary keyed by
`geographic_folds()` IDs. Each value has `unconstrained` and `monotonic`
fields holding the `.predictions` returned by `predict_geographic_fold`.
Supply `missing` or omit predictions when a fit or prediction is unavailable.

```julia
using RSVSeasonality: geographic_folds
using .M9FittingInputs: geographic_fold_inputs, geographic_observations
include("scripts/m13_geographic_prediction.jl")
using .M13GeographicPrediction

targets = [target for fold in geographic_folds()
           for target in geographic_fold_inputs(bundle, fold).targets]
observations = Dict(target.id => geographic_observations(bundle[target.id])
                    for target in targets)
comparison = summarize_geographic_predictions(targets, observations, prediction_pairs)
write_geographic_gains(ENV["SUMMARY_DIR"], comparison)
```

Supply all 57 scheduled targets, including locations with unavailable weather,
demography or reports. The summary checks both the target and surveillance
dates against every complete native week in 2013–2017 for that country.
Represent each unavailable report with `missing` at that week's key. The
simulated omission of Kyushu and Yamaguchi is a separate comparison. Keep
the retained fitting and prediction records with the summaries.

`geographic-gains.csv` supplies [Figure 5](../paper/figure-five.md).
`geographic-coverage.csv` gives counts by location for expected weeks, weeks
with sentinel sites or PCR tests, weeks with an eligible observation and weeks
with both predictions. It also counts observed weeks missing each model's
prediction and paired weeks where both models give zero probability to the
observed count. Incomplete or undefined comparisons have a blank gain. Each
country total requires complete comparisons in all its scheduled locations.

For the [planned moderate-effect omissions](#plan-geographic-omissions-for-simulated-surveillance),
collect one `simulation_id => comparison.geographic_pass` pair per scheduled
dataset. Use
`write_geographic_pass(io, decisions)` to write these as the
`--geographic` input to the [detection summary](#simulation-study-detection-frequencies).
A complete comparison passes when the unconstrained model ties or leads in
each country. An incomplete comparison in either country leaves the
decision unresolved.

## Preliminary four-location figure

Run [the preliminary fit](m10_preliminary.jl) on the [prepared bundle](../data/m9/README.md#reading-the-bundle-for-fitting). It selects only the four IDs in the [pilot demography manifest](../data/analysis-inputs.toml), even when other locations are available. Replace the bundle path with `--synthetic` to generate a separate four-location example with a known decreasing climate effect.

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile --threads=4 \
  scripts/m10_preliminary.jl "$M9_BUNDLE" "$out/fit"
```

The shared four-unit network uses eight seeded starts, smoothing 1, coefficient penalty 0.1 and mean immunity fixed at 300 days for this preliminary illustration. All usable weeks wholly within 2013–2017 contribute, including weeks across the former training boundary. The command writes the run record, parameters and location likelihoods. On convergence, `preliminary.svg` shows weekly cases per sentinel or PCR positivity beside the geometric mean of the seven daily climate multipliers. Only weeks with a count and positive exposure are drawn. A multiplier of one corresponds to the fitted geometric mean across training days with equal weight per location. The figure shows one fit without uncertainty intervals.

## Comparing known and estimated climate effects

Run a single constructed example with a decreasing climate effect and five fits on the same draw.

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile --threads=2 scripts/m12_example_recovery.jl "$out/example"
```

To compare the five models on a draw from [the panel simulator](#generate-one-simulation-replicate-on-the-study-panel), give the directory of that draw, a fresh output directory, the network smoothing strength, the number of starts and the model. This example constructs four synthetic locations, with a localised peak in warm, humid weather, varying exposures and one suppressed report. It uses separate seeds from the planned study and fixes smoothing at 1.

```sh
out=$(mktemp -d)
julia --startup-file=no --project=environments/pilot-profile \
  test/m12_panel_recovery.jl "$out/draws"
julia --startup-file=no --project=environments/pilot-profile --threads=4 \
  scripts/m12_example_recovery.jl --panel "$out/draws/example-constant" "$out/fit" 1 2 all
```

For separate fits replace `all` with `network`, `linear`, `linear_product`, `quadratic` or `quadratic_product`. The product is temperature times specific humidity. Only the network uses the supplied smoothing strength. For the study, use the value selected on the independent smoothing datasets. The command fixes fitted immunity at 300 days, with daily waning probability `-expm1(-1 / 300)`. Reproduce the original five-model comparison at [86164a5](https://github.com/will-s-hart/rsv-seasonality/tree/86164a59469d295ef8e08659c766e54ac32477d7), where the fitter used `1/300`. It requires a synthetic bundle and the [matching simulation record and truth tables](m12_recovery_inputs.jl) in the parent directory.

The [recovery calculation](../src/climate_recovery.jl) centres the generating and fitted daily log effects separately, giving each location equal weight. It excludes the opening days before 2013. It compares outbreaks in expected cases per sentinel or PCR positivity, dividing both weekly means by the same exposure. Only weeks entering the fit are eligible, even if the simulator gives a mean for a suppressed report.

- `recovery.csv` gives root mean squared log effect error and absolute outbreak count error by location and year. For converged fits a blank count means insufficient weekly coverage, including the 16 weeks either side. A zero means complete coverage and no qualifying outbreak. Unconverged fits retain all location-years with blank errors.
- `weekly.csv` gives sampled counts and generating and fitted mean counts. `daily.csv` gives log climate effects, including opening days. Both retain unqualified fits for inspection. Check convergence in `run.toml` before using either series. The record includes start diagnostics, settings and file digests.

For a shared fit, call `climate_rises(x -> net(result.fit.weights[1:climate_parameters(net)], x), [row.climate for row in inputs.panel])`. Check convergence first. The [support rule](../src/climate_contrasts.jl) tests the paired means and one standard deviation above and below, with log rainfall at its mean if included. Use the returned `supported_interior_minimum` for the detection summary. A missing value leaves the field blank.

## Compare regional fits without weather for Figure 5

After Methods approval, fit the alternatives on the same staged bundle and
available locations used for the baseline monotonic fit. Use the reference
direction selected after both monotonic searches qualify. In that Julia
session, include [the alternatives script](m13_regional_alternatives.jl) and
call `write_regional_reference_scores(path, problem, result)` with the selected
direction's fitting problem and result from `m10_fit`. This saves
`location_id,week_start,week_end,log_mass,surveillance_sha256`. The digest
checks that the complete observations and exposures match the alternatives'
bundle. Pass `missing` for the result if the reference direction or fit is
unresolved. Keep the score file with the reference fit's run record.

```sh
julia --threads=8 --startup-file=no --project=environments/pilot-profile \
  scripts/m13_regional_alternatives.jl "$M9_BUNDLE" "$MONOTONIC_WEEKLY_SCORES" \
  "results/m13_regional_alternatives/$RUN_ID"
```

The four renewal models estimate a common duration of immunity using the
same prior, daily inputs and country observation models as the monotonic
fit. Annual seasonality is local. The two models with annual and six-monthly
cycles each use either shared or local coefficients. The calendar regression
fits both cycles directly to weekly surveillance at each location, with
separate Japanese NB2 dispersion and US beta-binomial concentration fitted
across locations in each country.

`alternative-scores.csv` supplies the five rows without weather in the
[Figure 5 format](../paper/figure-five.md). Each gain is the alternative's
unpenalised fitted log likelihood minus the monotonic likelihood on all
eligible native weeks in 2013–2017. A missing or non-finite score on any
eligible week leaves the joint gain blank. `weekly-scores.csv` retains the
score or blank for each alternative and week. `run.toml` records the fit
checks, input digests and eligible and paired weeks by country.

## Refit the constant-transmission comparator

Use the baseline-screened four-location observation exports from 2013–2016 and 2017, the matching demography and weather, and `run.toml` from the [original simple-model comparison](https://github.com/will-s-hart/rsv-seasonality/pull/678). Choose a fresh output directory.

```sh
julia --threads=6 --startup-file=no --project=environments/pilot-profile scripts/m12_simple_comparator_cv.jl \
  --constant-refits --retained-observations "$DEMOGRAPHY_DIR" "$PILOT_2013_2016_CSV" "$PILOT_2017_CSV" \
  "$REGIONAL_WEATHER" "$SOURCE_RUN_TOML" "results/m12_simple_comparator_cv/$RUN_ID"
```

This mode refits the constant-transmission model with 2013, 2014 or 2016 omitted in turn. With dispersion fixed at the original estimate for that omission, it searches separately at each location from the original parameters, the best point on the opening-state grid, and twelve deterministic starts that use only retained weeks. It then fits all parameters jointly from the assembled estimates and from the original estimate. The model keeps the original observation laws, immunity duration and parameter bounds.

After fitting, the command checks the retained-week likelihood at the original constant-transmission estimates from the other omissions and repeats the opening-state grid around the new estimate. The training check passes if the refit meets the gradient and bound checks and neither diagnostic improves its likelihood beyond numerical tolerance. This check covers the parameter values tested.

`scores.csv` gives each constant-transmission fit's omitted-year log score relative to the original calendar regression on the same weeks. A positive difference favours the constant-transmission model. If the refit passes its convergence checks but the broader training check fails, its score is provisional. `weekly.csv` gives fitted and predicted weekly surveillance, with omitted weeks marked. `run.toml` records the inputs, likelihoods and optimisation checks.

## Generate one simulation replicate on the study panel

Use the full [M9 analysis bundle](../data/m9/README.md) to generate one synthetic replicate for the [simulation study](../notes/decisions.md#simulation-study). The command keeps the study weather, population, births, surveillance exposures and native week dates. The four-location pilot fit supplies the starting fractions, country baselines and reporting scales.

```sh
julia --startup-file=no --project=. scripts/m12_simulation_panel.jl \
  "$M9_BUNDLE" "$OUTPUT" monotonic smoothing 1
```

Choose a fresh output directory and a positive replicate index. The `smoothing` and `evaluation` roles support all eight scenarios. These are `flat`, `monotonic`, `monotonic_rainfall`, `japan_baseline_change`, `moderate_nonmonotonic`, `temperature_humidity_interaction`, `warm_humid_peak` and `calendar`. Each smoothing replicate produces one constant-reporting dataset, with its own identifier and random seed for choosing the smoothing strength. Use `monotonic calibration` for separate constant-reporting datasets to set the detection cutoff. The `monotonic evaluation` run produces constant, seasonal and between-location reporting draws from the same daily infections. The fixed between-location offset assignment uses the M9 order of prefectures and HHS regions within country.

Each simulation ID has its own version 1 M9 bundle. Pass `"$OUTPUT/<simulation-id>"` to [the fitting reader](../data/m9/README.md#reading-the-bundle-for-fitting). Weeks retain the source exposure, calendar split and eligibility under the default likelihood. The PCR outlier field is blank for synthetic counts.

The parent directory holds `daily_truth.csv` with infections, susceptible counts at the start of each day, and the contributions to log reproduction potential. `weekly_truth.csv` gives generating expectations for each reporting draw wherever exposure is known, including weeks withheld by the source eligibility mask. `run.toml` records the generating settings, weather scales, reporting offsets, replicate seeds and input digests. Temperature, humidity and raw rainfall in millimetres are scaled on 2013–2017 weather, weighting locations and their dates equally, with daily state population shares within HHS regions. The generator also uses the December 2012 weather to advance the opening days of each native calendar.

## Generate the simulation study plans

[Generate batch plans](m12_simulation_study_plans.jl) using the working
settings in the [draft Methods](https://github.com/will-s-hart/rsv-seasonality/blob/d15c33649666f14b061722d4912879897f34bc79/paper/methods-supplement.tex#L234).
Use the approved settings before running the study. The planner writes
TOML and a workload table without reading simulation inputs.

```sh
julia --startup-file=no --project=. scripts/m12_simulation_study_plans.jl \
  "$PANELS" "$PLANS"
```

Set `PANELS` to the parent of the simulator output directories. Use
`$PANELS/<role>-<scenario>-<index>` as the simulator output for each
replicate. The plan retains every planned dataset, including those still
awaiting generation. The batch fitter leaves a dataset pending until its
simulator record and draw manifest are available.

The first command writes `smoothing.toml` for the 80 separate
constant-reporting draws, with all four candidate strengths for each
network. After fitting it, supply the pooled selections in a TOML file
with a table per configuration and one scalar per network. The following
values illustrate the file format for the reference configuration.

```toml
[shared]
free = 1
monotonic = 10
varying = 0
```

Use `[rainfall]` with `free` and `monotonic`, and
`[japan_baseline_change]` with `free`, `monotonic` and `varying`. Omit a
value when smoothing is unresolved. Each full-period plan includes the
comparisons whose network strengths are available. Detection needs
`free` and `monotonic`, formula recovery needs `free`, and the
location-specific comparison needs `free` and `varying`. Comparisons
awaiting strengths remain in the planned workload. The command lists
the unresolved selections and writes a plan only when at least one
comparison can run.

Keep the plan directory when supplying selections that only add files.
If a selection would change the contents or availability of a previously
written plan, the command rejects the rerun. Use a fresh plan directory
for those selections, and a fresh batch output directory for each changed
plan.

```sh
julia --startup-file=no --project=. scripts/m12_simulation_study_plans.jl \
  "$PANELS" "$PLANS" "$STRENGTHS"
```

The calibration plans reuse the same 100 independent constant-reporting
monotonic datasets to compare the networks under each fitting configuration.
The four evaluation plans group fits by the surveillance draws they use.
With all required selections supplied, they include the following fits.

- `evaluation-monotonic.toml` fits both shared networks, the
  location-specific network and the four formulas to the 100 constant-reporting
  monotonic draws.
- `evaluation-other-constant.toml` fits both shared networks and the four
  formulas to the remaining 220 constant-reporting draws, including 100
  under moderate non-monotonicity.
- `evaluation-seasonal-reporting.toml` compares the shared networks on the
  100 seasonal-reporting monotonic draws.
- `evaluation-between-location-reporting.toml` compares local and shared
  responses on the 100 monotonic draws with varying reporting levels.

Pair every alternate reporting draw with the constant-reporting evaluation
draw at the same monotonic replicate index. They share the simulator output
directory and infection history and have distinct surveillance IDs. The
shared-network detection comparison uses the batch comparison CSVs from
`evaluation-monotonic`, `evaluation-other-constant` and
`evaluation-seasonal-reporting`. For the local-response comparison, use
paired `free` and `varying` fits from `calibration-shared`,
`evaluation-monotonic` and `evaluation-between-location-reporting` after
the local-response strength is available.

After approval and once the necessary inputs are available, pass each named
plan to the batch fitter with its own output directory. For example, set
`NAME=smoothing` for smoothing or `NAME=calibration-shared` for the reference
cutoffs.

```sh
julia --startup-file=no --project=environments/pilot-profile --threads=4 \
  scripts/m12_simulation_batch.jl "$PLANS/$NAME.toml" "$BATCHES/$NAME"
```

The planned workload counts each monotonic direction as a fit and the
shared-fit start as a ninth start for the local-response model. The local
and formula rows count the extra fits after reusing the shared network
wherever the comparisons use the same reports and settings.

| Comparison | Smoothing fits | Calibration fits | Evaluation fits | Starts |
| --- | ---: | ---: | ---: | ---: |
| Shared unconstrained versus monotonic | 960 | 300 | 1,260 | 20,160 |
| Shared networks with rainfall | 960 | 300 | 0 | 10,080 |
| Shared networks with Japan's baseline change | 960 | 300 | 0 | 10,080 |
| Local responses versus shared, reference | 320 | 100 | 300 | 6,380 |
| Local response cutoff with Japan's baseline change | 320 | 100 | 0 | 3,780 |
| Four climate formulas versus the shared network | 0 | 0 | 1,280 | 10,240 |
| Total | 3,520 | 1,100 | 2,840 | 60,720 |

Add `--eight-units` at the end of both planner commands to include the
wider shared-network checks. These add 2,880 smoothing fits and 900
calibration fits across the reference, rainfall and Japan baseline-change
settings, for 30,240 additional starts. Supply selected strengths in
`[shared_8]`, `[rainfall_8]` and `[japan_baseline_change_8]`.
`workload.csv` gives the counts by plan, configuration and model, including
plans awaiting smoothing. These counts cover full-panel batch fits.
Geographic prediction, resampling and fits to observed surveillance use
separate commands.

## Save and resume simulation fits

Run [the batch fitter](m12_simulation_batch.jl) on saved outputs from the
[panel simulator](#generate-one-simulation-replicate-on-the-study-panel).
Each plan specifies one role and uses its own output directory. After
Methods approval, a calibration plan could start as follows.

```toml
role = "calibration"

[[dataset]]
scenario = "monotonic"
index = 1
panel = "simulated/panel-1"

[[configuration]]
name = "shared"
models = ["free", "monotonic"]
starts = 8

[configuration.smoothing]
free = 1
monotonic = 10
```

```sh
julia --startup-file=no --project=environments/pilot-profile --threads=4 \
  scripts/m12_simulation_batch.jl "$PLAN" "results/m12_simulation_batch/$RUN_ID"
```

List every planned dataset in its own `[[dataset]]` table, including datasets
that are still to be generated. Point `panel` at the directory containing that
replicate's simulator `run.toml`. Relative paths are resolved from the plan.
Use `reporting = "seasonal_reporting"` or `"between_location_reporting"` to
select the corresponding monotonic evaluation draw. The default is
`"constant"`. The fitter uses the simulator's dataset IDs and verifies the
saved input hashes before fitting.

Add a configuration for each set of fitting assumptions. Use `rainfall = true`
or `japan_baseline_change = true` for those sensitivities and `units = 8` for a
larger network. List `varying` to fit a location input and `linear`,
`linear_product`, `quadratic`, `quadratic_product` or `minimum` for the
two-weather-variable formulas. A monotonic entry always fits both directions.
The regional fitter defaults to four units, eight starts, seed 20261209 and
500 iterations. Pair `varying` with `free` in the same configuration and use
the same candidate grid during smoothing. The local fit adds a start from the
saved free fit with zero location inputs, alongside the configured starts.
An unusable free fit leaves the paired local fit blocked. The fitter estimates shared immunity duration unless `immunity_days`
is supplied. Use a separate configuration for each fixed duration.

For the `smoothing` role, list only network models and supply a grid such as
`free = [0, 1, 10, 100]` for each listed model. Training ends in 2016 and
qualified fits with a finite score across all retained locations save their
native 2017 weekly scores in `tuning.csv`. The scores and the
direction-specific training diagnostics supply the
[pooled selection](m12_pooled_smoothing.jl). The `calibration` and
`evaluation` roles fit through 2017 with the scalar strengths selected for
each configuration. The values in the example are illustrative.

Run the same command after an interruption. Each fit is saved to
`fits/<configuration>/<simulation-id>/<model>/<direction>/<smoothing>/` with
a run record, fitted parameters and native weekly fitted counts and daily
climate effects. Unqualified fits retain their diagnostics and series when
the fitter returns them. Ordinary optimiser failures record their errors. The
command skips saved attempts and restarts the fit that was interrupted, including
an interruption inside an optimiser task. It also checks for newly
available planned datasets. Use a fresh output directory
for a changed plan or fitting environment. The output directory uses a Unix
file lock so that one process can write to it at a time.

`fits.csv` shows each planned fit and its status. Configurations with both
shared networks also write a comparison CSV for the
[detection summary](#simulation-study-detection-frequencies). A monotonic
direction is usable when both searches qualify. The larger penalised
likelihood wins, with ties going to the increasing fit. The comparison gives
unpenalised likelihoods and the shared fit's supported shape flag for
evaluation. Pending and unusable fits have blank scores. The separate
local-response comparison can use the saved `varying` and `free` fits.
The batch command runs the fits. Pooled smoothing selection, recovery
errors and detection frequencies use their saved outputs in separate steps.

## Select smoothing from saved simulation fits

```sh
julia --startup-file=no --project=environments/pilot-profile \
  scripts/m12_pooled_smoothing_export.jl "$PLAN" "$BATCH_OUTPUT" \
  "$ELIGIBLE_WEEKS" "$STRENGTHS"
```

Use the smoothing batch's original plan and output directory. Supply an
eligible-week CSV with columns `configuration,location_id,week_start`.
Fix the keys independently of the fitted scores using the simulation panel's
surveillance calendar and observation availability. Include only complete
2017 weeks with an available count and positive exposure in each retained
location. Use the same keys for every candidate and dataset in a configuration.
For rainfall configurations, use the locations that also have complete rainfall.

The exporter reads the saved training objectives and 2017 scores. Both
monotonic directions must qualify, and the larger penalised training
likelihood takes precedence, with ties going to the increasing direction.
For every model and configuration, the plan must list exactly the four study
strengths 0, 1, 10 and 100 before the exporter can write the strengths file.
The strength with the highest total 2017 log predictive score across all
80 smoothing simulations wins, with ties going to the smaller strength.
A missing dataset, unqualified competitor or incomplete set of finite
weekly scores leaves the corresponding model and configuration unresolved.

The command writes one scalar per resolved model to the TOML table for its
configuration, such as `[shared]`, `[rainfall]` or `[japan_baseline_change]`.
Use these same configuration names with an `_8` suffix for the eight-unit
comparisons. The exporter lists unresolved models and omits their entries.
Rerun the command after more fits finish to refresh the strengths file.

## Count outbreaks in simulated surveillance

Use an output directory from `m12_simulation_panel.jl` and choose one of its simulation IDs.

```sh
julia --startup-file=no --project=. scripts/m12_simulation_outbreaks.jl \
  "$PANEL_OUTPUT" evaluation-monotonic-1 "$COUNTS_OUTPUT"
```

The command uses the [adopted outbreak rule](../notes/decisions.md#counting-outbreaks-30-december-2026). It finds each location's quietest recurring native week from that draw's sampled reports, then counts outbreaks in the reports and generating expectations on those same four seasonal years. It divides the matching expected counts by sentinel sites in Japan or by PCR tests in the US. A suppressed report with known positive exposure can still contribute to the expected series. A week without expected counts or positive exposure makes that seasonal year's expected count unavailable.

Choose a fresh output directory. `annual-outbreaks.csv` gives the seasonal dates and both counts for each location and year. A blank count means unavailable. `peaks.csv` lists every qualifying peak for each available count, with its native week midpoint and three-week mean. `run.toml` records the inputs, simulation seed and count settings. The command uses the saved simulation outputs without regenerating them or fitting a model.

## Profile opening susceptibility and reporting on simulated surveillance

```sh
julia --startup-file=no --threads=4 --project=environments/pilot-profile \
  scripts/m12_nuisance_profiles.jl "results/m12_nuisance_profiles/$RUN_ID"
```

The command generates two years of surveillance in two synthetic locations and
fits one shared neural climate response. Choose a fresh output directory. At
each preset grid point, it holds either the opening susceptible fraction or
the reporting coefficient fixed in the simulated Japanese location and refits
all other free parameters jointly. The reporting coefficient multiplies
delayed infections before applying the sentinel-site offset. The opening
fraction is a share of all residents at the start of the first week. All fits
use the same observations and no climate penalty. Mean immunity duration is
fixed at 300 days.

`profile.csv` reports unpenalised weekly surveillance log likelihoods and
changes in the centred daily log climate effect relative to the unrestricted
fit. Each point selects the highest likelihood fit that passes the free gradient
and bound checks, or the highest likelihood fit overall if every candidate
fails. The table flags the highest likelihood candidate and qualification
separately, and records the start for each candidate. Each fixed point starts
from the same seeds and the first unrestricted fit. A second pass uses the
best interior endpoint at each point and the closest qualifying neighbour
from the first pass, where available. The unrestricted fit uses the highest
qualifying fixed fit in place of a neighbour. `weekly.csv` and `daily.csv` save all
candidate curves, including unsuccessful fits. `run.toml` records the generating
settings, fitted parameters and convergence diagnostics. This demonstration
uses the dense training fitter. The study profiles still need the regional
fitter.

## Weather support for humidity contrasts

Use the full [M9 analysis bundle](../data/m9/README.md) to find where the same
location had weather near two adjacent specific humidity levels at a fixed
temperature in 2013–2017. The command reads weather and HHS state populations,
along with the tables that identify locations and state membership.

```sh
julia --startup-file=no --project=. scripts/m12_humidity_contrast_support.jl \
  "$M9_BUNDLE" "$OUTPUT"
```

Choose a fresh output directory. The command records its settings and inputs in
`run.toml` and writes three tables. `location_year.csv` gives the equivalent days
near each endpoint and whether both meet the seven-day threshold in that year.
`location_support.csv` marks an increment as supported in a location if at
least three years meet the threshold at both endpoints. `country_support.csv`
gives the number of supported locations and the total in each country for every
increment. Each prefecture contributes one equivalent day when its weather lies
inside the bin. An HHS region contributes the sum of the daily population shares
of the states whose weather lies inside it. Different states can contribute
to the two endpoints within the same region.

The fixed temperatures are 5, 15 and 25 °C with 1 °C half-widths. Humidity bins
are 1 g/kg wide, centred at integers from 1 to 25 g/kg, and include the lower
edge. For the shared response, show each supported increment with the Japanese
and US coverage counts. For the location-specific response, use the increments
supported in that location. Each mark represents the difference in log climate
effect between the bin centres at the exact fixed temperature. Display
increments separately to preserve gaps and changes in the contributing locations.

## Plan geographic omissions for simulated surveillance

Use the [omission planner](m12_geographic_omission_plans.jl) on the reference
temperature and humidity comparison. Supply the same calibration and
evaluation tables used for the detection summary.

```sh
julia --startup-file=no --project=environments/pilot-profile scripts/m12_geographic_omission_plans.jl \
  "$CALIBRATION_CSV" "$EVALUATION_CSV" 0.05 "$PANELS" "$OMISSION_PLAN"
```

The TOML lists all 100 constant-reporting moderate-effect draws. A draw with
a supported interior minimum and a positive gain strictly above the cutoff
has status `planned` and gets all 14 geographic folds. A draw with a known
failure of either criterion is `skipped`. A draw whose eligibility cannot be
determined is `eligibility_unresolved`. Both have empty fold lists, and no
draw is scheduled while the calibration cutoff is unavailable.

Each fold ID refers to a table under `fold` giving the country and omitted
location IDs. For each scheduled draw, the synthetic bundle is at
`<panel>/<simulation_id>`, using the same parent directory convention as
the full-panel simulation plans. Select smoothing within the retained
locations of each fold, using both monotonic directions, and refit on those
locations before predicting the omitted ones. The plan records the grid and
fit settings. Planning reads only the comparison CSVs and leaves fitting
and prediction to the study workflow after Methods approval.

## Simulation study detection frequencies

Summarise how often the fitted climate effect has a supported interior minimum and the unconstrained model fits better than the monotonic model.

```sh
julia --startup-file=no --project=environments/pilot-profile scripts/simulation_detection_summary.jl \
  --planned-study "$CALIBRATION_CSV" "$EVALUATION_CSV" "$ALPHA" results/simulation_detection_summary/"$RUN_ID"
```

Both files use this header. Include each fit's status when available.

```csv
scenario,simulation_id,fit_status,unconstrained_loglik,monotonic_loglik,supported_interior_minimum
```

- Use one monotonic generating scenario for calibration and separate simulations for evaluation. Use a different simulation ID for every dataset across both files. Scenario and simulation IDs use letters, digits, underscores, dots and hyphens, starting with a letter or digit. These CSVs use unquoted fields.
- Use `ok` for a usable pair, or `unconstrained_unusable`, `monotonic_unusable`, or `both_unusable`. For a usable pair, give the unpenalised log likelihood of each selected fit on the same observations. Choose smoothing and the monotonic direction in the same way as in the analysis. Leave the scores blank for unusable fits.
- The fitting workflow provides `true` or `false` for a supported interior minimum in each unconstrained evaluation fit, or leaves the field blank if support is unresolved. Calibration uses the log-likelihood gains of all usable pairs and can leave the minimum field blank.

`--planned-study` uses the [proposed replicate counts](../notes/decisions.md#proposed)
and the dataset IDs written by `m12_simulation_panel.jl`. It expects 100 monotonic
calibration datasets and evaluates 100 datasets each for `monotonic`,
`moderate_nonmonotonic` and `seasonal_reporting`, plus 20 for each of the other
six transmission scenarios. Use the simulator's scenario name for constant
reporting and `seasonal_reporting` for that reporting variant. A file can contain
just the header. An absent row contributes an unusable comparison with unknown
shape. An absent calibration row makes the cutoff unavailable. The run record
gives the number of omitted rows in each file. For other simulation sets, omit
the flag and provide one row for every dataset, including unfinished fits.

To measure how much geographic prediction reduces detection of the moderate
non-monotonic effect, add `--geographic="$GEOGRAPHIC_CSV"` before the positional
arguments. Use `--planned-study` for the unconstrained versus monotonic
comparison. Give `simulation_id,geographic_pass` for the same moderate-effect
evaluation datasets, using the [geographic prediction summary](#score-prediction-for-locations-left-out-of-fitting).
It is true when the unconstrained model predicts at least as well in both
countries, false when a complete comparison favours the monotonic model in
either country, and blank when geographic prediction is unresolved.

`geographic_detection_summary.csv` reports detection with geographic prediction
required and the share of simulations detected before this requirement but
excluded by it. Both use all 100 planned moderate-effect datasets. The summary
counts known non-detections whose prediction was skipped, draws with unresolved
eligibility and eligible draws with missing predictions separately. An absent
row or blank decision for an eligible draw counts as missing. The per-draw
`geographic_detection_draws.csv` also identifies eligible draws whose prediction
passed or failed the criterion. The frequency bounds cover all unresolved
decisions when the calibration cutoff is available.

The proposed calibration uses the upper-tail rank among the independent monotonic simulations. With *n* calibration gains, the rank probability for a new gain is (1 + the number of calibration gains at least as large) / (*n* + 1). The command computes the equivalent cutoff for the supplied `ALPHA` and requires the new gain to strictly exceed it. Ties at the cutoff fail to clear it. The rank statement applies to an exchangeable draw from the same generating scenario and fitting procedure. If any calibration pair is unusable or `ALPHA` is below 1/(*n* + 1), the cutoff and detection frequencies are blank.

The output directory contains `detection_summary.csv` and `run.toml`. For each evaluation scenario, the summary gives the detected and undetected counts, the number of unusable comparisons, and the number of usable comparisons whose minimum is unresolved. When the cutoff is available, a known absence of a supported interior minimum counts as a non-detection even if the monotonic fit is unusable. That comparison still counts as unusable. A gain at or below the cutoff also counts as a non-detection even if the minimum is unresolved. When all simulations can be classified, the denominator is the number of evaluation simulations and the 95% Clopper–Pearson interval assumes independent evaluation draws within the scenario, conditional on the chosen cutoff. If the cutoff is available and any detection outcome is unresolved, the frequency and interval are blank. The possible frequency runs from counting every unresolved simulation as undetected to counting them all as detected. These bounds use all planned datasets in study mode and all supplied evaluation rows otherwise. Retain the fitting run records.

To summarise spurious differences between locations, run the same command with
`--local-responses` before the calibration path. Use a separate pair of files
with the header below and the proposed `ALPHA` of 0.05.

```csv
scenario,simulation_id,fit_status,local_loglik,shared_loglik,supported_shape_difference
```

Use `compare_local_climate_responses` with the planned native weeks and
the three joint weather reference points from the
[local-response proposal](../notes/decisions.md#other-proposals). Mark a
reference as covered when the sum of its four season columns in
`m12_simulation_weather.jl`'s `coverage.csv` is at least seven equivalent
days in three or more years, using the 0.25 standard deviation rows.
Use the comparison's unpenalised likelihoods and shape flag. Leave the
shape field blank when unavailable or for calibration. Use `ok` for
complete paired likelihoods from qualified fits. Use `local_unusable`,
`shared_unusable`, `both_unusable` or `incomplete_coverage` and leave the
likelihoods blank when the paired likelihoods are unavailable.

Calibrate on the independent shared monotonic datasets and summarise the
constant-reporting and between-location reporting evaluation scenarios
separately. With `--planned-study --local-responses`, use the same 100 calibration
IDs, and use `monotonic` for the 100 constant-reporting evaluation datasets and
`between_location_reporting` for the 100 alternative draws. Each evaluation row requires usable paired likelihoods and a
known shape flag. This gives one panel-wide decision per dataset. A
missing fit or shape stays unresolved even when the other criterion
fails. The same interval and possible-frequency calculations apply.

### Export the local-response comparisons from saved simulation fits

Set `WEATHER_COVERAGE` to the directory written by
[`m12_simulation_weather.jl`](m12_simulation_weather.jl) for the same
2013–2017 weather as the simulations. Pass the three batch output directories
for the reference configuration from the [simulation fitter in #742](https://github.com/will-s-hart/rsv-seasonality/pull/742).

```sh
julia --startup-file=no --project=. scripts/m12_local_response_export.jl \
  "$WEATHER_COVERAGE" shared "$PAIRS" \
  "$CALIBRATION_BATCH" "$MONOTONIC_EVALUATION_BATCH" "$REPORTING_EVALUATION_BATCH"
julia --startup-file=no --project=environments/pilot-profile scripts/simulation_detection_summary.jl \
  --planned-study --local-responses "$PAIRS/calibration.csv" "$PAIRS/evaluation.csv" 0.05 "$SUMMARY"
```

Use fresh output directories. The exporter reads the planned datasets from
the batch run records and the selected fits from their checkpoints. It pairs
the saved unpenalised likelihoods only when both fits cover the same eligible
native weeks, with at least one week per retained location. It keeps pending,
failed and blocked fits on the roster. `fit_coverage.csv` gives the two fit
statuses, weeks and available gains for Japan and the US.

The evaluation file labels the reference and between-location reporting
draws separately. `weather_contrasts.csv` gives each covered location's
change in log transmission for the three reference transitions and the range
across locations. The exporter evaluates each reference point on the fitted
weather scale and uses the fitted location input. A range of at least
`log(1.10)` supplies shape evidence when the comparable transitions are
complete. Missing coverage or fitted effects leave the shape field blank
while retaining any usable gain. Calibration uses only the paired likelihoods.

For the Japan baseline-change sensitivity, run the exporter separately with
configuration `japan_baseline_change` and its calibration batch. The planned
batches supply a separate calibration file for that configuration. Its
evaluation file has only a header because the study plans no evaluation
draws fitted with that configuration.

## Export reported outbreaks by seasonal year

Set `M9_BUNDLE` to the staged 2013–2017 study bundle and choose a new output
directory. The command reads the weekly surveillance and location tables.

```sh
julia --startup-file=no --project=. scripts/observed_outbreaks.jl "$M9_BUNDLE" "$OUTPUT"
```

`annual-outbreaks.csv` gives four rows per location, labelled by the year the
season starts (2013–2016). The two seasonal-year date columns give the inclusive
bounds. A blank count marks an unavailable year, and zero marks a complete year
with no qualifying peak. The table includes the first two peak dates and their
height ratio. `peaks.csv` includes every qualifying peak in a countable year,
with its native week midpoint and smoothed height. US heights are fractions.
`run.toml` records the inputs and settings.

Use [`outbreak_years` and `seasonal_outbreaks`](../src/seasonal_outbreaks.jl)
to apply the same rule to expected cases per sentinel site or PCR positivity.
Derive the year ranges once from the matched reports and pass them to the
counter for every expected series. Each simulated dataset gets its own ranges
from its sampled reports. The counter accepts changes to the two peak thresholds
for the sensitivity comparisons in the [adopted rule](../notes/decisions.md#counting-outbreaks-30-december-2026).

## Pilot pipeline (M1–M5)

| Step | Script | Environment |
| --- | --- | --- |
| Fit a model variant to the 2013–2016 training weeks | `pilot_training_fit.jl` (wraps `pilot_training_profile.jl`) | pilot-profile |
| Score saved fits on 2017 | `pilot_tuning_score.jl` | pilot-profile |
| Generate synthetic observations from a saved fit | `pilot_recovery_scenarios.jl`, `pilot_recovery_observations.jl` | pilot-profile |
| Refit the comparators to synthetic replicates | `pilot_recovery_null_refit.jl` | pilot-profile |
| Summarise the recovery grid | `pilot_recovery_grid_summary.jl` | pilot-profile |
| Produce a fixed temporal distribution | `pilot_temporal_predictions.jl` | pilot-profile |
| Produce a fixed same-country blind distribution | `pilot_same_country_predictions.jl` | pilot-profile |
| Test the neural promotion rule on constructed linear responses | [`synthetic_linear_promotion.jl`](synthetic_linear_promotion.jl) ([example](../notes/synthetic/synthetic-linear-promotion.md)) | pilot-profile |
| Calibrate both pinned blind models for one same-country target | `pilot_target_calibration.jl` | root |

Each run writes a run record ([results conventions](../results/README.md)).

### Reproduce a frozen blind handoff

The pinned fits, the original producer records and every distribution CSV are committed in [data/pilots/m5-blind](../data/pilots/m5-blind/README.md), with their digests in `SHA256SUMS`. For a replay, set `FIT_DIRECTORY` to `fits/<fold>/<model>` there, and take the configuration and the two fit digests from the [frozen fold and fit-pin table](../configs/frozen/README.md#select-the-fits-and-pin-blind-distributions).

The commands below reproduced the CSVs byte for byte on the original machine with Julia 1.12.7. A rerun writes new timestamps in `run.toml`, so its digest never matches a pin. Always pass the committed producer TOML, with its published digest, to
[common-dispersion prediction](pilot_temporal_common_dispersion.jl),
[calibration](#produce-a-calibrated-pair) and
[scoring](../configs/frozen/README.md#score-the-released-outcomes).

### Produce the temporal distributions

After the freeze configurations are tagged, run one producer per comparator using the selected, saved 2013–2016 fit. Supply that role's frozen training configuration and the independently published SHA-256 values of the fit's `run.toml` and `parameters.toml`. The training record must pin the exact configuration bytes. Obtain the outcome-free exposure for `--target none` with the [release exporter](../notes/pilot/pilot-geographic-holdouts.md#recorded-exposure-for-target-predictions). Run in a prediction workspace containing the released exposure, demography and regional weather.

```sh
julia --startup-file=no --project=environments/pilot-profile scripts/pilot_temporal_predictions.jl \
    "$FROZEN_TRAINING_CONFIG" "$FIT_DIRECTORY" "$FIT_RUN_SHA256" "$FIT_PARAMETERS_SHA256" \
    "$DEMOGRAPHY_DIR" "$REGIONAL_WEATHER" "$EXPOSURE_CSV" \
    results/pilot_temporal_predictions/"$RUN_ID"
```

The command maps harmonic forcing to the baseline role and linear weather to the comparison role. It uses the fitted opening state, dynamics and reporting scale at each location, and the fitted training-weather reference. It propagates every native day from the opening through the last complete evaluation week. Japan's predicted NB2 mean uses the released number of sentinel sites. US beta-binomial positivity uses the released number of PCR tests. Both likelihoods use their fitted dispersion.

Publish the date and separate SHA-256 values for each role's `run.toml` and `distributions.csv` before the evaluation outcome release. The run record binds the distribution to the role, exposure, frozen recipe and saved fit. Pass these two files and pins to the corresponding blind temporal configuration in the [evaluation scorer](https://github.com/will-s-hart/rsv-seasonality/pull/434). The two prediction runs use the same baseline exposure release.

### Plot score accrual within the temporal hold-out years

Set `TEMPORAL_SCORES_DIR` to the `temporal/` directory in the private
`m5-evaluation-20261222-2200` handoff for the [published M5 report](../reports/2026-12-22_will_m5_held_out_evaluation.md).
The [figure command](pilot_held_out_accrual_figure.jl) pairs saved log masses
using the complete native weeks listed by each scoring role. The sum resets at
the start of each midpoint year. It checks annual and combined endpoints
against the published table.

```sh
julia --startup-file=no --project=. scripts/pilot_held_out_accrual_figure.jl \
    "$TEMPORAL_SCORES_DIR" results/pilot_held_out_accrual_figure/"$RUN_ID"
```

The output directory holds a draft `figure.svg`, `caption.md` and `run.toml`.

### Produce the same-country blind distributions

After the freeze configurations are tagged, run one producer per model and held location. Supply the frozen training configuration for that fold and comparator, plus the independently published SHA-256 values of the saved fit's `run.toml` and `parameters.toml`. Set `TARGET` to `JP-01`, `JP-47`, `hhs1` or `hhs5` and use the [outcome-free exposure export](../notes/pilot/pilot-geographic-holdouts.md#recorded-exposure-for-target-predictions) for the same target.

```sh
julia --startup-file=no --project=environments/pilot-profile scripts/pilot_same_country_predictions.jl \
    "$TARGET" "$FROZEN_TRAINING_CONFIG" "$FIT_DIRECTORY" "$FIT_RUN_SHA256" "$FIT_PARAMETERS_SHA256" \
    "$DEMOGRAPHY_DIR" "$REGIONAL_WEATHER" "$EXPOSURE_CSV" \
    results/pilot_same_country_predictions/"$RUN_ID"
```

Hokkaido and Okinawa donate to each other, as do HHS Regions 1 and 5. Both models carry the donor's intercept, opening fractions and reporting scale onto the target's daily demography. Harmonics use the target dates on the fitted calendar phase. Linear weather uses the training reference from the three retained locations. The target's released sentinel-site count or reported PCR tests enter its observation link with the fitted dispersion. The trajectory advances continuously from the native opening through the final evaluation week.

Publish each role's `run.toml` and both CSV digests before the calibration outcome release. Use `distributions.csv`, containing 2013–2016 calibration and 2018–2019 evaluation rows, with the calibration command below. Give `evaluation-distributions.csv` and the same `run.toml` to the appropriate [configured blind scorer](https://github.com/will-s-hart/rsv-seasonality/pull/434) after the evaluation outcome release. Both paths use the same evaluation rows and exact numeric text.

### Produce a calibrated pair

After the freeze is tagged and both blind roles are pinned, use the released baseline-screened `--purpose calibration` export from `python/export_pilot_fit_observations.py`. For each model, supply the fixed blind distribution CSV, its producer TOML and their independently published SHA-256 values. Each blind CSV contains the released 2013–2016 calibration keys and common complete 2018–2019 evaluation keys. Evaluation rows carry only distribution parameters. [Weekly distribution schema](../notes/pilot/pilot-geographic-holdouts.md#recompute-individual-weekly-log-masses)

```sh
julia --startup-file=no --project=. scripts/pilot_target_calibration.jl \
    "$CALIBRATION_CSV" \
    "$BASELINE_BLIND_CSV" "$BASELINE_BLIND_SHA256" \
    "$BASELINE_BLIND_PRODUCER" "$BASELINE_BLIND_PRODUCER_SHA256" \
    "$COMPARISON_BLIND_CSV" "$COMPARISON_BLIND_SHA256" \
    "$COMPARISON_BLIND_PRODUCER" "$COMPARISON_BLIND_PRODUCER_SHA256" \
    results/pilot_target_calibration/"$RUN_ID" --config "$CALIBRATION_CONFIG"
```

Set `CALIBRATION_CONFIG` to the file for the target from the approved freeze tag’s `configs/frozen/` directory. [Frozen calibration configurations](../configs/frozen/README.md#calibrate-the-target-pair) Each gives the target, baseline screen and log multiplier bounds. Japan NB2 requires an interior score root. US beta-binomial searches the closed bounds and uses the configured absolute log-likelihood tolerance. The run record embeds the settings in `run_configuration` and the supplied TOML's SHA-256 in `run_configuration_sha256`. The positional command accepts the target as the first argument and records the resolved defaults.

The command checks both blind producer records and distribution pins before opening calibration observations. Each record gives `target`, `weekly_sha256`, `prediction_exposure_sha256` and `prediction_sha256`. The last field pins the full blind CSV with calibration and evaluation weeks. For a configured run, each producer must declare the `role` matching its `baseline` or `comparison` argument position and the `screen` in the TOML. The positional command accepts older records that omit these fields and checks either field when present.

A configured run also requires `evaluation_score_inputs_sha256` to pin the separate evaluation-only CSV used for blind scoring. Use the original header and evaluation field text, sort by `week_start`, and end every line with LF. The command reconstructs those bytes from the full CSV and checks both producer pins. A positional run checks the evaluation digest when supplied. Use `--synthetic` with synthetic inputs and mark both producer records with `synthetic = true`.

Both fits must succeed before the command publishes the pair. Each fit changes one multiplier while holding the dispersion fixed. Exact evaluation boundaries are allowed. A decimal that falls outside the supported float range or rounds to a different boundary stops calibration.

Each role in the pair's `run.toml` records the original evaluation slice digest as `blind_evaluation_score_inputs_sha256` and the adjusted evaluation CSV digest as `evaluation_score_inputs_sha256`. Publish the pair record digest and the digests of the two producer TOMLs and their adjusted CSVs before the evaluation outcome release. Each `<role>-producer.toml` pins the pair record and the matching evaluation-only `<role>-distributions.csv`. Give the scorer those two files and their published digests for the same role and the `baseline` screen. [Evaluation scorer](https://github.com/will-s-hart/rsv-seasonality/pull/420)

## Inputs and diagnostics

| Script | Purpose |
| --- | --- |
| `check_setup.jl` | Package load check. Run it after any code or environment change. |
| `build_daily_demography.jl` | Turns annual population and monthly births into daily renewal inputs; `python/stage_first_panel.py` calls it. |
| `check_era5_pilot.jl` | Reads the frozen ERA5 ingestion boxes ([ERA5 pilot](../data/pilots/era5/)). |
| `pilot_weather_directions.jl`, `pilot_pooling_contrast_grid.jl` | Support and contrasts in the pilot training weather. |
| `pilot_training_weather_support.jl` | Daily temperature and specific-humidity coverage for the four pilot locations. |
| [`pilot_harmonic_starts.jl`](pilot_harmonic_starts.jl) | [M4 synthetic start sensitivity](../reports/2026-12-17_2_torkel_codex.md) in the pilot-profile environment. |

```sh
julia --startup-file=no --project=. scripts/pilot_training_weather_support.jl \
  "$REGIONAL_CSV" results/pilot_training_weather_support/"$RUN_ID"
```

Supply the pinned regional weather CSV. The command writes a run record and
`training_weather_support.csv` for 1 January 2013 through 31 December 2016.
The default cell widths are 2 °C and 1 g/kg. To change them, pass both widths
as positive integers after the output directory. Bin edges are multiples of the
width from zero, with the lower edge included and the upper edge excluded.
The table includes all cells in the occupied grid's rectangular extent,
with counts for each location and country totals in location-days. A cell is
marked as occupied in both countries if each contributes at least one day.
This rule describes weather coverage at the chosen resolution.

## Country contrasts and the shared neural comparator (M6)

The [draft figure](pilot_country_profile_figure.jl) uses the published
aggregate training tables from [#408](https://github.com/will-s-hart/rsv-seasonality/pull/408),
[#410](../reports/2026-12-14_will_pilot_comparator_scores.md),
[#544](https://github.com/will-s-hart/rsv-seasonality/pull/544) and
[#551](https://github.com/will-s-hart/rsv-seasonality/pull/551).
The command needs only the root Julia project and a fresh output directory.
It writes `figure.svg`, the plotted profile and weather summaries in
`contrasts.csv`, and `run.toml` with the transcribed tables and their sources.
The tables use the precision printed in the original reports.

```sh
julia --startup-file=no --project=. scripts/pilot_country_profile_figure.jl \
  results/pilot_country_profile_figure/"$RUN_ID"
```

For full precision, supply the original [#408 shared fit](https://github.com/will-s-hart/rsv-seasonality/pull/408)
(`run.toml`, `locations.csv`), [#551 profile](pilot_fixed_hidden_country_profile.jl)
(`run.toml`, `profile.csv`, `locations.csv`) and [#544 map](pilot_mixed_weather_map.jl)
(`run.toml`, `cells.csv`). The profile and map must use the same mixed weights.
This mode uses the scale-one profile rows for the mixed fit, checks agreement
with the published precision and retains the unrounded inputs in the run record.

```sh
julia --startup-file=no --project=. scripts/pilot_country_profile_figure.jl \
  "$SHARED_FIT" "$FIXED_HIDDEN_PROFILE" "$MIXED_MAP" \
  results/pilot_country_profile_figure/"$RUN_ID"
```

**Draft caption.** Country differences in the fitted RSV weather response,
2013–2016. A compares four fits on the mixed network’s fixed hidden features
with a shared four-unit network that learnt its own features. Zero removes
the country deviation and one restores its fitted value. At each scale the
profile refits the common output weights, local parameters and both dispersions.
Positive gains favour the profile point. B shows the median and full range
of the Japan-to-US weather multiplier ratio across shared 2 °C by 1 g/kg
cells. Each country supplies half the weather weight within each cell.
The second series requires ten location-days per country. The bars describe
variation across weather, with no sampling uncertainty estimated.
C shows how the mixed model’s unpenalised training gain at scale one changes
with the choice of shared comparator. Each Japanese location supplies 207
complete weeks and each US location 208. The comparison uses the saved fits
that met the maximum absolute gradient cutoff of `1e-4`. In the
[restart check](https://github.com/will-s-hart/rsv-seasonality/pull/559),
a shared fit with a lower penalised objective reached the weight limit and
missed that cutoff. The gains describe the selected fits.

**Calculation.** The shared fit’s log likelihood is its penalty minus its
minimised objective. The penalised gain is the shared objective minus the
profile objective. The joint calculations use these published totals to
avoid summing rounded local values. For a fixed hidden response vector
`h`, the two readouts have weights `w + s d` and `w − s d` at scale `s`.
At a common weather pair `x`, relative to the [same reference](#reading-the-maps)
`r`, the log ratio is `2s dᵀ(h(x) − h(r))`. The refitted common weights
cancel. Averaging log ratios in each cell preserves this identity, so each
cell ratio at scale `s` is the scale-one ratio raised to `s`. The same
transformation applies to the extrema and the middle observation of each
odd-sized set of cells. It cannot recover either country's absolute curve.

## Shared climate response and training-weather support (M6)

Use the default [training-weather support export](pilot_training_weather_support.jl)
and the [fitted-response exports](pilot_fitted_weather_response.jl) for the saved
four-location, zero-lag linear and four-unit shared-neural fits (L2 penalty 0.1).
Pass the three producer directories, each containing its CSV and `run.toml`.
The [figure command](pilot_primary_weather_figure.jl) matches the daily weather
pairs across models and checks their cell counts against the support table.

```sh
julia --startup-file=no --project=. scripts/pilot_primary_weather_figure.jl \
  "$SUPPORT_DIR" "$LINEAR_RESPONSE_DIR" "$SHARED_NEURAL_RESPONSE_DIR" \
  results/pilot_primary_weather_figure/"$RUN_ID"
```

The new directory contains `figure.svg` and a `run.toml` with input digests,
producer records and the response scale.

**Draft caption.** A–B count observed location-days in Japan (Hokkaido and
Okinawa) and the United States (HHS Regions 1 and 5) over 2013–2016. Each
location contributes 1,461 days. A country occupies a cell when at least one
of its locations contributes a day. C–D show the mean fitted weather term in
log daily reproduction potential at the observed temperature and specific
humidity pairs. Each observed location-day in a cell receives equal weight
across the pooled panel. The linear fit uses pooled training-standardised
weather, and the neural fit centres its features on the same pooled training
weather. A value of zero is the fit-centred weather contribution, with the
location intercept and susceptible fraction outside this term. All panels
use 2 °C by 1 g/kg cells with lower-inclusive edges. Blank cells have no
observed days for the country in A–B or the pooled panel in C–D. C–D use the
same colour scale and show training-fit point estimates.

## Shared weather terms across the training calendar (M6)

Use the indexed **Training weather and saved responses** directory from the
20 December 16:00 run. The [calendar figure](pilot_shared_seasonal_response.jl)
pairs the daily zero-lag model exports by location and local date and checks
that both fits use the same observed temperature and specific humidity.

```sh
julia --startup-file=no --project=. scripts/pilot_shared_seasonal_response.jl \
  "$ARCHIVE_DIR" results/pilot_shared_seasonal_response/"$RUN_ID"
```

The new directory contains `figure.svg`, `monthly.csv` and `run.toml`. The
table lists the mean log terms on their original fit scale, the full-calendar
local reference for each model and the means after subtracting that reference.
It also lists the total and shared-cell day counts. Blank subset means indicate
months with zero days in shared cells.

**Draft caption.** Monthly mean weather terms from the saved shared linear
and four-unit neural fits on observed local days in 2013–2016. Each model’s
curve at a location is expressed in natural-log units of daily reproduction
potential relative to its own mean across all 1,461 local days. Solid curves
average every observed day in the calendar month across the four years.
Dashed curves average only days in weather cells occupied at least once in
each country anywhere in the training period, using the same full-calendar
reference. Bars give the percentage of all days in each location and month
in these cells. Cells are 2 °C by 1 g/kg with zero-origin, lower-inclusive
edges. Okinawa contributes one shared-cell day in each of July and August.
The panels describe fitted weather terms and historical support.

## Fitted weather response signs on shared training weather (M6)

The [figure command](pilot_shared_response_sign_figure.jl) combines the reported
location counts for [partial slopes](https://github.com/will-s-hart/rsv-seasonality/pull/579)
and [day-to-day changes](https://github.com/will-s-hart/rsv-seasonality/pull/582).
It takes only a new output directory.

```sh
julia --startup-file=no --project=. scripts/pilot_shared_response_sign_figure.jl \
  results/pilot_shared_response_sign_figure/"$RUN_ID"
```

The directory contains `figure.svg`, a draft manuscript `caption.md` and
`run.toml` with the published counts, settings and source links. Partial slope
signs are compared at single days in shared cells. Day-to-day signs require
both endpoints in shared cells and apply either of two minimum absolute change
thresholds to both fits. Each bar uses the corresponding eligible day or
transition count. The figure describes the saved training-fit point estimates.

## Separate fixed-feature country profiles (M6)

Use the [saved separate fit](https://github.com/will-s-hart/rsv-seasonality/pull/555)
as `SOURCE_FIT`, including the parent run record and its `unrestricted/` fit.
Supply the isolated 2013–2016 temporal training observations, their released
daily demography and the [pinned regional weather CSV](../data/analysis-inputs.toml).
Choose a new output directory.

```sh
RSV_PROFILE_HISTORY_MAX=0.02 julia --startup-file=no --threads=4 \
  --project=environments/pilot-profile scripts/pilot_joint_country_profile.jl \
  --simultaneous --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" \
  "$SOURCE_FIT" "$REGIONAL_WEATHER" results/pilot_joint_country_profile/"$RUN_ID"
```

The command fits all four sign combinations at 0.010 signed daily RMS per
axis. The strong and weak axes describe the US-minus-Japan contrast in the
fixed temperature and temperature–humidity weights. The design centers
within location and projects out the mean-weight span, so the minimum RMS
change across the two axes is `sqrt(2) * 0.010`. Each fit fixes both contrast
projections and refits the mean weights, local intercepts, opening states,
reporting scales and both dispersions. Omit `--simultaneous` to fix one
projection per fit and refit the other. An optional final argument sets a
positive RMS radius per constrained axis.

The output contains the saved center and each constrained fit with native
location likelihoods, parameters and per-start diagnostics. The top-level
`run.toml` records the input digests, coordinates and likelihood changes.
These are local diagnostics on the training likelihood conditional on the
features and observation laws.

### Two-log-unit directional brackets

Use the same inputs to generate the eight-direction radius figure.

```sh
RSV_PROFILE_HISTORY_MAX=0.02 julia --startup-file=no --threads=4 \
  --project=environments/pilot-profile scripts/pilot_country_profile_radius.jl \
  --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" \
  "$SOURCE_FIT" "$REGIONAL_WEATHER" results/pilot_country_profile_radius/"$RUN_ID"
```

Each ray fixes both projections, including a zero displacement on the other
axis for a signed-axis ray. The diagonal rays have equal absolute signed RMS
on each axis. The search starts at 0.008 daily RMS from the center, steps
out by 0.004 as needed up to 0.032, and bisects a pair bracketing a loss of
two training log-likelihood units to a width of at most 0.001 RMS. The two deterministic
starts and gradient and native-score checks are the same as for the four
corners. The individual fits and top-level `run.toml` record every probe.
`radius-brackets.svg` marks the two fitted endpoints for each ray. The
brackets describe the qualified local training profiles along those rays.

## Recurrence of training weather across years (M6)

Use `linear-weather-response.csv` from the indexed M6 training-weather figure
exports. The [recurrence command](pilot_recurrent_weather_support.jl) uses
the location, local date, temperature and specific humidity columns from that
export. Choose a new output directory.

```sh
julia --startup-file=no --project=. scripts/pilot_recurrent_weather_support.jl \
  "$WEATHER_RESPONSE_CSV" results/pilot_recurrent_weather_support/"$RUN_ID"
```

`cells.csv` lists the two country year counts for each occupied cell.
`cell_summary.csv` groups occupied cells by the smaller count.
`location_summary.csv` gives the share of the full local training calendar in
pooled shared cells (at least one year in each country) and in cells occupied in
all four years in each country. `run.toml` records the input digest and settings.

**Draft supplement caption for `figure.svg`.** Each 2 °C by 1 g/kg cell shows
the smaller of the numbers of calendar years with at least one local day in
Japan (Hokkaido and Okinawa) and in the United States (HHS Regions 1 and 5)
from 2013 through 2016. Cell edges start at multiples of the bin widths and
include the lower edge. Grey cells were occupied in one country and white
cells were unoccupied. For counts of one to three, the contributing years
can differ between countries. A single day can establish occupancy for a
country in a year. The panel describes historical weather coverage.

## How weather coverage divides response disagreement (M6)

The [partition figure](pilot_response_partition.jl) uses the rounded empirical
[comparison table](https://github.com/will-s-hart/rsv-seasonality/pull/552)
by default. To estimate the shares directly, give it the directory containing
`training-weather-support.csv`, `linear-weather-response.csv` and
`shared-neural-weather-response.csv` from that comparison. The
[paired reader](pilot_shared_response_agreement.jl) uses the original file
digests and matches local dates and zero-lag weather. Choose fresh outputs.

```sh
julia --startup-file=no --project=. scripts/pilot_response_partition.jl \
  results/pilot_response_partition/"$RUN_ID"-published
julia --startup-file=no --project=. scripts/pilot_response_partition.jl \
  results/pilot_response_partition/"$RUN_ID"-daily "$ARCHIVE_DIR"
```

**Draft caption.** Each row divides the variance of the difference between
the shared four-unit neural and linear weather terms on 1,461 local days
in 2013–2016. A day belongs to the shared group if both countries occupied
its 2 °C by 1 g/kg cell. All other days at that location form the second
group. The first two columns measure variation around each group's own
mean difference, weighted by its share of days. The third measures how
much the group means differ, relative to the total variance. The three
shares sum to 100% before rounding. Intervals bound each share separately
given the printed precision of the inputs. Points in the daily version
use the original fitted curves. Neither version measures sampling uncertainty.

Alongside `figure.svg` and `run.toml`, `partition.csv` gives the three shares
as fractions, the absolute difference in group means and the two population
standard deviations within groups. The latter three use natural-log units
of daily reproduction potential. The extra `balanced_between` row gives each
group half the total weight and recalculates the fraction of variance between
group means. The figure keeps the observed day weights. The daily calculation
returns identical lower and upper values. See the [derivation and limitations](https://github.com/will-s-hart/rsv-seasonality/blob/caa1a42ddbb9c2ece72cfe9d50d473053a906a49/reports/2026-12-21_2_torkel_codex.md#reproduce-the-draft).

## Country-mixed climate response on common weather (M6)

Use the [saved country-mixed fit](../reports/2026-12-14_will_pilot_comparator_scores.md#reproduce-the-table)
(`run.toml` and `parameters.toml`) and the [pinned regional weather CSV](../data/analysis-inputs.toml).
The [map command](pilot_mixed_weather_map.jl) takes a converged all-location training fit at lag zero.
It needs no surveillance file. Choose a new output directory.

```sh
julia --startup-file=no --project=environments/pilot-profile scripts/pilot_mixed_weather_map.jl \
  "$MIXED_FIT_DIRECTORY" "$REGIONAL_WEATHER" results/pilot_mixed_weather_map/"$RUN_ID"
```

- `map.svg` shows the Japanese and US climate multipliers, their ratio and the smaller of the two country counts. Hover over a cell for both counts. Each location supplies its 1,461 local days in 2013–2016. Cells are 2 °C by 1 g/kg, starting at multiples of those widths and including the lower edge. One-country cells show coverage only.
- `cells.csv` gives one row per occupied cell, with the lower edges, counts by location and natural log contrasts. Empty fields indicate no comparison. The colour scale in the first three panels applies the exponential function to the mean log values.
- `run.toml` records the source fit, input digests, settings and exact reference weather pair.

### Reading the maps

For the [daily climate multiplier](../notes/modelling-methodology.md#central-hypothesis-and-estimand),
each curve uses its own value at the **same observed reference point**. Choose the cell with the largest
minimum country count, breaking ties by lower temperature then lower humidity. Within it, choose the
observed point nearest the average of the two country mean coordinates in training-standardised units.
Ties use location order (`JP-01`, `JP-47`, `hhs1`, `hhs5`), then date. Only weather enters this choice.

Within a shared cell, evaluate both curves on every observed pair of temperature and specific humidity.
Subtract each curve's value at the reference point. Average the resulting log multipliers over each
country's location-days separately, then give the two samples equal weight. Panels A and B show
these geometric mean multipliers. Panel C divides A by B. A ratio above one means a larger relative
climate multiplier in the Japanese curve at the same weather.

The [paired comparison](../src/climate_response.jl) separates the difference between curves from
differences in weather *within* a cell. In `cells.csv`, `own_weather_log_ratio` compares the Japanese
curve on Japanese days with the US curve on US days. It equals `paired_log_ratio` plus
`composition_log_difference`. The latter measures the change in the average of the two log curves
between the two weather samples. The last two columns show the paired contrast on each sample separately.

### Can the neural fit distinguish two weather cells? (M6)

The [cell profile](pilot_neural_cell_profile.jl) measures how much penalised
training log likelihood the model loses when two weather cells must have the
same Japan–US contrast. Use the four-unit [M2 fit](../reports/2026-12-14_will_pilot_comparator_scores.md#reproduce-the-table)
with L2 penalties 0.1 and 0.4. Keep `run.toml`, `parameters.toml` and
`locations.csv` together. Supply the isolated baseline temporal training
export, flat daily demography and the same pinned regional weather as for
the [fixed readout profile](pilot_fixed_hidden_country_profile.jl).

```sh
julia --startup-file=no --threads=4 --project=environments/pilot-profile \
  scripts/pilot_neural_cell_profile.jl "$MIXED_FIT_DIRECTORY" "$TRAINING_CSV" \
  "$DEMOGRAPHY_DIR" "$REGIONAL_WEATHER" results/pilot_neural_cell_profile/"$RUN_ID"
```

Use a fresh output name. The command first reproduces the saved training
likelihood by location. It writes `profile.csv`, `profile.svg` and `run.toml`.
The record includes the two cells’ lower edges and location counts, start
diagnostics and the selected coordinates. The CSV includes unpenalised
log likelihoods at the penalised optima. Retain the gradient flags.

Add `--common-support` before the fit directory to select a pair using only
2013–2016 weather and fit the equality endpoint with hidden features free.
Require at least ten days at every location in each cell. Rank cells by the
smallest of their four location counts, then by total days, both descending.
Break remaining ties by ascending temperature then humidity lower edge.
Take the first-ranked cell and the first-ranked cell whose lower edges are
at least 4 °C and 2 g/kg away. Report the warmer cell’s paired contrast
minus the cooler cell’s. The displayed response span still uses the
original grid of cells with at least ten location-days per country.

The [synthetic example](../reports/2026-12-21_3_torkel_codex.md#reproduction-and-limits)
produces the figure from the initial four-start profiles. The published
example used Julia 1.13.5. With the same seeds, a [Julia 1.12.7 replay](https://github.com/will-s-hart/rsv-seasonality/pull/569#issuecomment-7913430092)
gave a different contrast. Compare the selected cells and generating
difference with the [reference fit](../reports/2026-12-21_8_torkel_codex.md)
before comparing losses. If the pair changes, the profile answers a
different question. The [restarts](../reports/2026-12-21_3_torkel_codex.md#synthetic-result)
keep the original pair fixed.

To check whether the starting point changes the selected cells, run the
[synthetic fixture](../test/neural_cell_fixture.jl) on the first draw with
a fresh output name.

```sh
julia --startup-file=no --threads=4 --project=environments/pilot-profile \
  test/neural_cell_fixture.jl --by-start results/pilot_neural_cell_profile/"$RUN_ID"/fit
```

Compare the SHA-256 values in `run.toml` for standardised weather (including
run-in), counts with exposures and initial coordinates before comparing
fits across versions. The usual fit chooses the lowest penalised objective
before final refinement. This command also refines the other seven starts
without changing that choice. In `polished_starts`, compare each fit’s
`selection` with `on_selected_pair`, its signed estimate on the original
winner’s high and low cells. Use only rows with `qualified = true` for
the comparison. The [same-input replay](../reports/2026-12-21_9_torkel_codex.md)
also gives the continuation commands for two flagged starts. After further
refinement, start 6 matched the reviewer’s rounded contrasts on Julia 1.13.5.
The standard fit and figure still use start 1 on the documented run.

**Draft caption.** Among 2 °C by 1 g/kg cells containing at least ten 2013–2016
location-days from each country, select the highest and lowest [paired log
ratios](#reading-the-maps) in the saved fit. Hold these cells fixed. High minus
low gives the difference between their log ratios. The common reference
cancels. The first row shows the saved fit. The next three pairs of rows
fix the difference at half its original value, zero or half its original value
with the sign reversed. Fixed retains the saved hidden features. Refitted
allows all four hidden units to change. Both re-estimate the common readout,
the other three country-deviation coordinates, local intercepts, openings,
reporting scales and both dispersions. Loss is the increase in negative training log likelihood
plus the change in weight penalties. The last column measures the largest
minus smallest log ratio across the eligible cells **after** each fit. The
largest contrast can move to a different cell pair. The weather cells were
chosen with the fitted model, so this exploratory profile gives no confidence
limits or test of a national difference.

**Constraint.** For each hidden unit, take the mean activation on Japanese
days plus the mean on US days in the high cell, then subtract the same sum
for the low cell. Call the four differences `g`. Each country supplies half
the weather weight, and the two readouts differ by twice the deviation `d`.
The target is therefore `dot(g, d)`. The [decoder](pilot_neural_cell_profile.jl)
sets the component parallel to `g` and fits three perpendicular components,
recomputing the basis whenever the hidden weights change. It excludes trials
with `norm(g) ≤ 1e-10`, where this parametrisation becomes singular. Equality
on this pair still permits a country difference on other weather.

### Cold and warm weather relative to mild weather (M6)

Use the same four-unit mixed fit and isolated training inputs as for the
[two-cell profile](#can-the-neural-fit-distinguish-two-weather-cells-m6).
The [band profile](pilot_neural_band_profile.jl) selects weather using
temperature and coverage alone. The cut points at 10 and 20 °C coincide
with cell edges and describe broad weather bands. They have no assumed
biological significance.

```sh
for band in cold warm; do
  julia --startup-file=no --threads=4 --project=environments/pilot-profile \
    scripts/pilot_neural_band_profile.jl "$MIXED_FIT_DIRECTORY" "$TRAINING_CSV" \
    "$DEMOGRAPHY_DIR" "$REGIONAL_WEATHER" "$band" \
    results/pilot_neural_band_profile/"$RUN_ID"/"$band"
done
```

Choose a fresh run ID. Check the cell counts in each `support.csv`
and the saved likelihood by location in `profile.csv`. That table gives
both band contrasts after every refit. The original fit, input digests,
settings, start diagnostics and selected coordinates are in `run.toml`.
The [synthetic handoff](../reports/2026-12-23_4_torkel_codex.md) gives
the draw 1 replay commands and the numerical limits of that comparison.
The [replay](../test/neural_band_replay.jl) also accepts a final argument
after the band in `--refit` mode. With `next` or `prev`, each coordinate of
all eight starts moves to the adjacent floating-point value above or below
it. With `next8`, only start 8 moves upwards. Omit the argument to use the
original starts. These checks leave the production profile unchanged.

**Comparing runs.** Check the weather, counts with exposures and initial
coordinate digests in `source_fit` for the synthetic example. Check the
saved gaps and objective in the first row of `profile.csv` before comparing
losses. Compare `saved_seed_sha256` for the reconstructed reference and
`fits[i].starts[j].initial_sha256` for each constrained start. Both hash
the concatenated Julia bit strings in coordinate order, before optimisation.
For each target, `selected_start` indexes the lowest objective
among the eight starts before refinement. The final objective and gradient
refer to that start after refinement. Compare only qualified endpoints.
Two converged fits can give different gaps even with the same weather cells.

**Draft caption for `figure.svg`.** Points show the change in the fitted
daily log weather multiplier from mild (10 to below 20 °C) to cold (below
10 °C) or warm (at least 20 °C) conditions. Each 2 °C by 1 g/kg cell
contains at least ten location-days per country in 2013–2016. Within a cell,
average each curve over the observed temperature and specific humidity
pairs from each country and give the two samples equal weight. Average
cells equally within a band. Subtracting the mild mean cancels the map
reference. The country gap is Japan’s change minus the US change.

Both panels show the same fits. Each refit sets the named gap to −0.15,
zero or +0.15 log units. The other gap remains free. The four hidden
features, common readout, three remaining deviation coordinates, local
intercepts, opening states, reporting scales and both dispersions can
change. Loss is the increase in the penalised negative log likelihood on
the same 830 weeks relative to the saved fit. A failed gradient check
removes the points from that row. These local fits on joint weather
support give neither confidence limits nor a temperature effect at
fixed humidity.

### Limits of the weather maps

Shared occupancy can rest on a single day or one location per country. It does not establish exact
matches or identify the fitted difference from weekly surveillance. The curves exclude local
intercepts, susceptible depletion and reporting effects. Use the [training likelihood profiles](../notes/modelling-methodology.md#what-the-training-weather-can-identify-in-the-two-feature-ude)
to investigate which differences the observations can resolve.

## Changes in the shared responses along observed weather (M6)

Set `ARCHIVE_DIR` to the indexed **Training weather and saved responses**
directory from the 20 December 16:00 run. The
[comparison](pilot_shared_response_changes.jl) joins the two saved zero-lag
weather terms by location and local date, then subtracts each day's value
from the next calendar day's value. It uses the shared linear and four-unit
shared neural training responses from #549.

```sh
julia --startup-file=no --project=. scripts/pilot_shared_response_changes.jl \
  "$ARCHIVE_DIR" results/pilot_shared_response_changes/"$RUN_ID"
```

`changes.csv` reports all paired 2013–2016 transitions and the subset in
which both endpoints lie in cells occupied by each country, using the
2 °C by 1 g/kg cells from #535. Each transition counts once per location
and subset. A pair is counted separately if either model's absolute
change is at or below the displayed threshold. The sign comparison uses
a numerical threshold of 10⁻⁷ log units and a sensitivity threshold of
0.01 log units. The median and 90th percentile of absolute changes use
all transitions in the row's subset. `run.toml` records the settings and
input digests.

## Local Japan dispersion in the country contrast (M6)

Use the isolated 2013–2016 temporal training CSV, released demography and
pinned regional weather from [#550](https://github.com/will-s-hart/rsv-seasonality/pull/550).

```sh
julia --startup-file=no --threads=4 --project=environments/pilot-profile \
  scripts/pilot_training_country_contrast.jl --retained-observations \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$REGIONAL_WEATHER" "$NEW_OUTPUT" \
  8 1000 --local-japan-shapes
```

The two endpoints fit a separate NB2 shape for Hokkaido and Okinawa with the
same sentinel-site offset in each mean. Both refit the shared US
beta-binomial concentration and the location nuisance parameters. Equality pools
the joint temperature–specific-humidity weight. The unrestricted endpoint
fits one joint-feature weight per country. The temperature weight is shared
in both endpoints. Each endpoint writes exact training likelihoods in
`locations.csv` and `location_years.csv`. The year is the calendar year of
the complete native week's midpoint.

## Country contrast agreement on common weather (M6)

Use the indexed 2013–2016 weather exports from #535 and #536, the country-mixed
neural map from #544, and the unrestricted fixed-mixed profile fit from #550.
Give the [comparison command](pilot_country_response_agreement.jl) the three
artifact directories and a new output directory.

```sh
julia --startup-file=no --project=. scripts/pilot_country_response_agreement.jl \
  "$WEATHER_EXPORT_DIR" "$NEURAL_MAP_DIR" "$FIXED_PROFILE_DIR" \
  results/pilot_country_response_agreement/"$RUN_ID"
```

The command keeps the neural map's observed reference and evaluates the
fixed-mixed contrast on the same archived daily weather pairs. Each country
supplies half the weight within a cell. Each cell receives equal weight in
the summary. The two rows of `agreement.csv` cover all shared cells and the
subset with at least ten location-days from each country. `cells.csv` gives
each model's Japan-minus-US log contrast and the two day counts in each shared
cell. `run.toml` records the input digests, reference and settings. Contrasts
describe fitted weather response shape relative to the reference.

Pass `--four-location-support` before the directory arguments to also write
`location-agreement.csv`. It summarizes cells with at least one or at least
ten days from each of the four locations. The same country-balanced cell
contrasts enter both summaries. The supplement adds the range for each
fit and counts all days in qualifying cells by location. Each location
has 1,461 days in the archived calendar.

For a seasonal table, join the indexed `cells.csv` from #556 to the same
zero-lag daily weather export. Each 2013–2016 calendar day counts once within
its location and season. The four seasons pool their calendar months across
years, with December, January and February counted together. `seasonal_counts.csv`
uses all calendar days as the denominator. Days in cells with fewer than ten
location-days from either country have no sign comparison and are counted
separately according to whether both countries occupy the cell.

```sh
julia --startup-file=no --project=. scripts/pilot_country_contrast_calendar.jl \
  "$WEATHER_EXPORT_DIR" "$CONTRAST_DIR" \
  results/pilot_country_contrast_calendar/"$RUN_ID"
```

`CONTRAST_DIR` is the indexed #556 output directory. The command reads no
weekly outcomes. The table counts occurrences of cell-average contrast signs
and does not estimate signs separately for each day.

## Calendar of the training country-contrast gain (M6)

Use the indexed [#578](https://github.com/will-s-hart/rsv-seasonality/pull/578)
weekly-gains directory from the 22 December 01:00 run. The
[figure command](pilot_country_weekly_gain_figure.jl) reads only its
`weekly_gains.csv` and `run.toml`.

```sh
julia --startup-file=no --project=. scripts/pilot_country_weekly_gain_figure.jl \
  "$WEEKLY_GAINS_DIR" results/pilot_country_weekly_gain_figure/"$RUN_ID"
```

The command writes `figure.svg`, `caption.md`, `calendar_year_gains.csv` and
`run.toml` to a new directory. Each complete native week contributes its
paired log-likelihood gain at the week midpoint. The figure shows cumulative
paths and signed calendar-year subtotals on common scales across locations.
The CSV gives positive, negative and net contributions by location and
midpoint year, plus all-year totals. Each endpoint retains its saved opening
states and observation parameters. The comparison uses 2013–2016 training fits.

## Fixed-mixed country contrast by location omission (M6)

The [figure command](pilot_country_location_omission_figure.jl) uses the
reported 2013–2016 training summaries for the full panel and all four
single-location omissions. It needs no saved fits or surveillance files.
[Full panel](https://github.com/will-s-hart/rsv-seasonality/pull/550) ·
[Hokkaido omission](https://github.com/will-s-hart/rsv-seasonality/pull/557) ·
[Okinawa omission](https://github.com/will-s-hart/rsv-seasonality/pull/562) ·
[US region omissions](https://github.com/will-s-hart/rsv-seasonality/pull/591)

```sh
julia --startup-file=no --project=. scripts/pilot_country_location_omission_figure.jl \
  results/pilot_country_location_omission_figure/"$RUN_ID"
```

The new directory contains `figure.svg`, a draft manuscript `caption.md` and
`run.toml` with source provenance. Each figure row shows the retained week
count, the location and joint training log-likelihood gains from freeing the
country contrast, and the fitted coefficient and signed daily RMS within
that row's training-weather geometry.

## Fixed-mixed country contrast by training-year omission (M6)

Use the same isolated temporal training export, released demography and
pinned regional weather as the original fixed-mixed profile.
Each run drops one year's complete surveillance weeks at all four locations,
using the calendar year of the native week midpoint. It retains the complete
daily propagation histories, 2013–2016 weather reference and contrast geometry.
[#550](https://github.com/will-s-hart/rsv-seasonality/pull/550)

```sh
for year in 2013 2014 2015 2016; do
  julia --startup-file=no --threads=4 --project=environments/pilot-profile \
    scripts/pilot_training_country_contrast.jl \
    --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" \
    "$REGIONAL_WEATHER" "results/pilot_training_country_contrast/$RUN_ID/omit-$year" \
    8 1000 --omit-year "$year"
done
```

Each output records the omitted year and common settings in `run.toml` and
the US-minus-Japan joint-feature weight, signed daily RMS and convergence
in `profiles.csv`. Compare `unrestricted/locations.csv` with
`equality/locations.csv` for the paired retained-week counts and likelihood
gains. The two endpoint directories contain fitted parameters and all start
diagnostics. The comparison describes sensitivity to the training window.

## Rainfall comparison (M6)

Use the retained temporal baseline training and tuning exports, released daily
demography, pinned regional temperature and humidity, and the
[D13 precipitation series](../notes/decisions.md#precipitation-as-a-rival-weather-driver-23-december-2026).
The precipitation CSV provides `location_id,date,precipitation_mm` from each
native opening through 31 December 2017.

```sh
julia --startup-file=no --threads=20 --project=environments/pilot-profile \
    scripts/pilot_rainfall_comparison.jl configs/m6/rainfall-comparison.toml \
    "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
    "$DAILY_PRECIPITATION" "results/pilot_rainfall_comparison/$RUN_ID"
```

Each of the four arms fits the location-specific annual and semiannual
harmonics and the same observation and renewal nuisance parameters. The
weather arms add shared zero-lag terms. Each term uses its pooled 2013–2016
location-day mean and population standard deviation. The rain term models
`log1p(precipitation_mm)`, where ERA5 total precipitation can include snow
in liquid water equivalent.

Each arm's directory holds fitted parameters and seeded and warm start
diagnostics. The top-level `locations.csv` and `weeks.csv` give the training
and 2017 scores, and `paired_gains.csv` gives the two additions to the nested
models on the same complete native 2017 weeks. Compare the shared humidity
weight in `temperature_humidity/parameters.toml` and
`all_weather/parameters.toml` at global weight index 18.

## Synthetic experiments (completed)

`synthetic_two_country.jl` and the other `synthetic_*.jl` scripts, with `compare_synthetic_generation_scores.jl`, reproduce the synthetic experiments recorded in [notes/synthetic](../notes/synthetic/). M3 uses the `pilot_recovery_*` scripts instead.

Older diagnostics were removed at the reset and are kept at the [archive tag](../notes/archive.md).

### Assemble the 57-location analysis bundle

Run `stage_m9_bundle.jl` with the staged daily weather, the historical CDC
PCR export filtered to 2013–2017, and the directory of final 2013–2017
NESID workbooks. Install the [Python staging dependencies](../python/requirements-demography.txt)
for the weekly surveillance step. Set `PYTHON` to the interpreter path if
these are installed outside the default `python3` environment.

```sh
julia --startup-file=no --project=. scripts/stage_m9_bundle.jl \
    --weather "$M9_WEATHER" --cdc-pcr "$CDC_PCR_2013_2017" --nesid-dir "$NESID_DIR" \
    --jp-population "$JP_POPULATION" --jp-births "$JP_BIRTHS" \
    --us-population "$US_POPULATION" --us-births "$US_BIRTHS" \
    --opening-2012 "$OPENING_2012" --sources "$M9_SOURCES" --output "$M9_BUNDLE"
```

This command stages the [native surveillance weeks](../data/m9/README.md#weekly-surveillance)
as part of assembly. If weekly surveillance has already been staged, pass
`--weekly "$M9_WEEKLY"` in place of the CDC and NESID options. The weather
table must retain one row per prefecture or US state and day. The geography
tables default to `data/m9/`. To supply them from another directory, use
`--format-dir`.

Use the annual resident population and monthly residence births in the
[normalized demography schemas](../data/pilots/demography/README.md).
The committed subset supports a partial bundle. Supply the comprehensive e-Stat
and Census population tables and e-Stat and CDC natality tables in those schemas
when available. Population IDs include the country prefix, and birth IDs are
two-digit prefecture or state codes without a prefix. Monthly birth rows carry an
integer month, and annual totals are ignored. The optional `--opening-2012`
takes a table with the 2012 anchors and December totals and can cover a subset
of locations. Opening values are applied per prefecture or state. Use
`--data-kind synthetic` for generated inputs.

The script interpolates day-start population between consecutive annual
anchors, with October 1 for Japan and July 1 for the US. It expects 2013–2017
anchors and includes 2018 when a supplied country series extends into 2018 or
later. It holds the first and last expected anchors flat at the ends and
spreads recorded births by the number of days in each month. In the absence of
December 2012 births for a prefecture or state, it uses the December 2013 rate.
Missing anchors leave the intervals that depend on them empty. A missing
monthly birth count leaves its days empty. Regional totals use every member
listed in `hhs_members.csv`.

Set `M9_SOURCES` to a TOML file with a `[[sources]]` entry for each documented
source. Use the corresponding option name without the leading dashes as
`input` (for example, `weather` or `jp-population`). Each entry specifies
`version`, `url`, `download_date`, `attribution`, `coverage` and
`transformation`. Include the ERA5 snapshot, gridded resident counts,
boundaries and civil clocks in weather provenance, and link to the upstream
pins or record their checksums when available. The command adds the checksum
of each assembled input and checksums for all output CSVs. Use separate
`weekly` entries for the CDC export and NESID workbooks, including the
upstream pins for both. The US weekly surveillance source is the published region, including reports from outside
the modeled state footprint where applicable.

Choose a new output directory. The bundle includes a run record and
`coverage.csv` with complete and positive-exposure week counts, missing days,
the 1 July 2017 resident population and the reason when a model location
is unavailable.
