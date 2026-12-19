# The M4 benchmark under a US PCR variance shift

With harmonic forcing and matched untreated counts, lowering the US PCR concentration increased the linear-minus-harmonic gain by a paired median of +6.17 log units in HHS Region 1 and +6.04 in Region 5. Of nine qualifying draws, none crossed 6.14 in either arm. Linear weather won one of 36 comparisons after the shift, by +1.33 in Region 5, and zero with constant concentration. This synthetic result advances the score interpretation in the first M4 checklist item. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Paired gains on 52 tuning weeks per location

| Location | Constant concentration median gain | Lower concentration median gain | Paired median change | Marginal 96.1% interval for median change |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | −19.84 | −19.45 | +0.33 | +0.05 to +0.39 |
| Okinawa | −25.29 | −25.72 | −0.12 | −1.17 to −0.07 |
| HHS Region 1 | −18.37 | −11.63 | +6.17 | +2.95 to +9.96 |
| HHS Region 5 | −19.05 | −13.67 | +6.04 | +5.37 to +11.59 |

The gain increased in all nine qualified Region 1 comparisons and in eight of nine in Region 5. The largest constant-concentration gain was −5.84 in Hokkaido on draw 10. Across draws, the exact 95% binomial interval for a crossing in each arm was 0–33.6%. The median-change intervals use the second and eighth ordered paired differences, with 96.1% sign-test coverage. These intervals describe Monte Carlo uncertainty for this one scenario, conditional on paired convergence.

The shifted harmonic fit in draw 3 reached a maximum absolute gradient of `1.3283`. It was the sole flag among 40 selected fits. Draw 3 appears below and was excluded from the benchmark summary in both arms. Among the eight starts of each fit, the median and maximum gaps between the third-best and best objectives were `3.97` and `28.98` for control harmonics, `1.67e-8` and `20.39` for shifted harmonics, `3.82e-7` and `6.43e-7` for control linear weather, and `2.46e-7` and `6.86e-7` for shifted linear weather.

| Draw | Hokkaido change | Okinawa change | Region 1 change | Region 5 change | Constant max gain | Shifted max gain | Both arms qualify |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | :---: |
| 1 | +0.39 | −0.16 | +2.95 | +8.57 | −17.39 | −8.82 | Yes |
| 2 | +0.29 | −0.07 | +4.34 | +5.46 | −18.37 | −14.03 | Yes |
| 3 | +0.49 | −0.23 | +7.01 | +14.06 | −9.27 | −0.10 | No |
| 4 | −0.15 | −3.76 | +6.17 | +11.59 | −10.26 | +1.33 | Yes |
| 5 | +0.33 | −0.09 | +1.82 | +5.61 | −19.67 | −18.94 | Yes |
| 6 | +0.87 | −1.17 | +9.96 | +5.37 | −10.17 | −0.21 | Yes |
| 7 | +0.39 | −0.11 | +8.05 | +9.36 | −11.80 | −3.75 | Yes |
| 8 | +0.36 | −0.15 | +12.77 | +13.46 | −19.05 | −5.59 | Yes |
| 9 | +0.05 | +0.06 | +4.03 | −0.57 | −13.77 | −11.63 | Yes |
| 10 | +0.31 | −0.12 | +9.88 | +6.04 | −5.84 | −3.19 | Yes |

## Design

Both arms use the same four trajectories from the #432 temporal harmonic fit. The harmonic fit used 24 starts and the linear fit used eight. Their selected maximum absolute gradients were `5.81e-5` and `2.82e-7`, respectively. The control draws US PCR positives at concentration `175.47405256654557`. The shifted arm uses `84.04402311493487`, the concentration from the #432 temporal linear fit, starting with the first native week on or after 1 July 2016. That week began 3 July. The change applies to 26 training weeks and 52 tuning weeks in each US region. The lower concentration increases beta-binomial variance at each fixed expected positivity and test denominator. Japan uses the original NB2 shape `8.697809862578271` and sentinel exposures. [Generating and concentration-source fits](https://github.com/will-s-hart/rsv-seasonality/pull/432)

The prespecified Xoshiro seed `202612185` provides one substream per replicate-week. Each arm restarts the corresponding substream before sampling that row. This fixes untreated counts even if a treated row uses different numbers of random variates. All 10,380 week and exposure keys match byte for byte. So do all 8,820 untreated rows, including 5,180 Japan rows and 3,640 pre-shift US rows. Direct assertions checked identical expected US positivity in the two laws at every week and the prescribed concentration at the cutoff. Counts changed in 1,036 of 1,560 treated rows.

Each model refits on 830 complete synthetic training weeks using optimizer seed `20261209`, eight L-BFGS starts with an initial 1,000-iteration budget and conditional BFGS and Newton trust-region polish. The refits use zero weather lag, the baseline screen and a 0.02 opening prehistory cap. Each fit estimates time-constant dispersion. Each location gain subtracts the harmonic log predictive mass from the linear log predictive mass, each summed over the same 52 complete 2017-equivalent weeks. Both models in both arms must meet the `1e-4` maximum absolute gradient cutoff. A draw crosses the benchmark if any of its four gains is strictly greater than 6.14. The paired change subtracts the control gain from the shifted gain on the same draw. Japan score changes can arise through joint refitting because its weekly observations were identical. [Earlier US reporting-odds sensitivity](https://github.com/will-s-hart/rsv-seasonality/pull/453) · [Paired Japan variance sensitivity](https://github.com/will-s-hart/rsv-seasonality/pull/462)

This work stops at one generating fit, one shift magnitude and date, and ten paired draws. The design uses only retained training and tuning exports. Use the result to interpret the existing M4 benchmark for this US variance change. [Benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/407) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Reproduction

Use the pinned pilot-profile project at `4539b97e69cab783a2ae9b3dc885127afc3b7021` with Julia 1.12.7. The environment manifest was resolved with Julia 1.12.6. The two #432 input fits were produced with Julia 1.12.6 at `6726f98b4eb7ab76e55c85014921fcd8260d1055`. Set `DEMOGRAPHY_DIR`, `TRAINING_CSV`, `TUNING_CSV` and `REGIONAL_WEATHER` to the existing flat-extrapolation demography, isolated baseline-screened observation exports for the temporal fold, and pinned regional weather. Set `HARMONIC_FIT` and `LINEAR_FIT` to the configured #432 temporal fit directories and `OUTPUT` to a new scratch directory. The harmonic fit supplies the generating trajectory and the linear fit supplies the lower concentration. [Fit and export commands](https://github.com/will-s-hart/rsv-seasonality/pull/432)

| Input or generated file | SHA-256 |
| --- | --- |
| Harmonic fit `run.toml` | `a746091ac8ac5f7a9638fc25c4a013cacbfde2851b7186386d4823cb96099adc` |
| Harmonic fit `parameters.toml` | `9da07a3a05105c14a56d8f14a0789e9aba3c8bf6fa6a5deace181d374dabc3a2` |
| Linear fit `run.toml` | `62b47a0487a01424f3b0e05eb99fae4dfdca8c1ed6abe520361b19781ffda28d` |
| Linear fit `parameters.toml` | `9224e28d1494da122950a0fb9b546323d288bed4114ffb7a9856461c9ca19821` |
| Training export | `5492a9dfd3a95920f1c30e285c700fe51eb44b30e9d5b6d6aa5638540ecabdae` |
| Tuning export | `582eff6c2df2f93f0093fad6c29592219becc75138f24b5763725aca6c3407e9` |
| Regional weather | `5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3` |
| Pilot-profile manifest | `ac20653977175c2b06d2b7fa648e1a40a00e496060e2a4851687b4cfad3cdad0` |
| Control `weeks.csv` | `a195cc48e8d902122354d00ceabdd1e52caf792587364e0b2226989716a04420` |
| Shifted `weeks.csv` | `cfa18814a0cde436db095181cce8f6f46d1df30e6f22b2884d3cd79871974479` |

<details>
<summary>Generate, check and refit the paired scenarios</summary>

```sh
set -euo pipefail
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
mkdir "$OUTPUT"
cat > "$OUTPUT/generate.jl" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_recovery_scenarios.jl"))
using Random: Xoshiro
using .PilotRecoveryObservations: draw_observation, native_week

function write_arm(output, arm, draws, common)
    path = mkpath(joinpath(output, arm, "scenario"))
    weeks = joinpath(path, "weeks.csv")
    write_recovery_weeks(weeks, draws)
    record = merge(common, Dict("arm" => arm, "weeks_sha256" => digest(weeks),
                                "finished_at_utc" => now(UTC)))
    open(io -> TOML.print(io, record; sorted=true), joinpath(path, "run.toml"), "w")
end

function generate(observations, weather, harmonic, linear, output)
    started = now(UTC)
    seed, replicates = 202612185, 10
    (; fit_record, parameters) = read_pilot_tuning_fit(harmonic)
    lower = read_pilot_tuning_fit(linear)
    @assert fit_record["variant"] == "no_climate" && fit_record["starts"] == 24
    @assert lower.fit_record["variant"] == "linear" && lower.fit_record["starts"] == 8
    for fitted in (fit_record, lower.fit_record)
        @assert fitted["selected_fit"]["gradient_maximum"] <= 1e-4
        @assert fitted["japan_law"] == "nb2_offset" && fitted["pcr_law"] == "beta_binomial"
        @assert Set(fitted["locations"]) == Set(IDS) && fitted["lag_days"] == 0
        @assert fitted["training_observations_sha256"] == fit_record["training_observations_sha256"]
    end
    (; panel, observation_digests) = load_pilot_tuning_fit(observations, weather, fit_record, parameters)
    design = fitted_recovery_design(panel, parameters, fit_record)
    @assert length(design) == 1038
    control_k = parameters["pcr_concentration"]
    shifted_k = lower.parameters["pcr_concentration"]
    @assert control_k > shifted_k
    japan_shape = parameters["japan_nb2_shape"]
    layout = map(design) do week
        (; location_id, week_start, exposure, expected) = week
        week_end, strict_period = native_week(location_id, week_start, exposure)
        treated = exposure isa ReportedTests && week_start >= REPORTING_SHIFT_START
        if exposure isa ReportedTests
            control = BetaBinomialPositivity(expected, control_k)
            shifted = BetaBinomialPositivity(expected, treated ? shifted_k : control_k)
            @assert isequal(control.p, shifted.p) && isequal(control.p, expected)
            @assert shifted.concentration == (treated ? shifted_k : control.concentration)
        else
            control = shifted = NB2(expected, japan_shape)
        end
        (; location_id, week_start, week_end, strict_period, exposure, control, shifted, treated)
    end
    for location in ("hhs1", "hhs5")
        @assert count(week -> week.location_id == location && week.treated && week.strict_period == "train", layout) == 26
        @assert count(week -> week.location_id == location && week.treated && week.strict_period == "tune", layout) == 52
    end
    @assert count(week -> week.strict_period == "tune", layout) == 208
    master = Xoshiro(seed)
    pairs = map(1:replicates) do _
        map(layout) do week
            (; location_id, week_start, week_end, strict_period, exposure, control, shifted, treated) = week
            substream = rand(master, UInt64)
            first_draw = draw_observation(Xoshiro(substream), exposure, control)
            second_draw = draw_observation(Xoshiro(substream), exposure, shifted)
            @assert treated || first_draw == second_draw
            key = (; location_id, week_start, week_end, strict_period)
            ((; key..., observation=first_draw), (; key..., observation=second_draw))
        end
    end
    record = Dict{String,Any}(observation_digests...,
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "synthetic" => true, "scenario" => "fitted", "paired_experiment" => "us_pcr_concentration_shift",
        "seed" => seed, "replicates" => replicates, "weeks_per_replicate" => length(layout),
        "rng_pairing" => "ordered per-replicate row substreams from seeded Xoshiro",
        "cutoff" => string(REPORTING_SHIFT_START), "control_concentration" => control_k,
        "shifted_concentration" => shifted_k, "japan_nb2_shape" => japan_shape,
        "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]), "started_at_utc" => started)
    for key in ("training_bounds", "locations", "screen", "lag_days", "japan_law", "pcr_law",
                "weather_sha256", "demography_sha256")
        record[key] = fit_record[key]
    end
    for (key, path, fitted) in (("source_fit", harmonic, fit_record), ("concentration_source_fit", linear, lower.fit_record))
        pin = Dict(field => fitted[field] for field in
                   ("commit", "tracked_changes", "variant", "seed", "starts", "selected_fit", "start_diagnostics"))
        pin["run_sha256"] = digest(joinpath(path, "run.toml"))
        pin["parameters_sha256"] = digest(joinpath(path, "parameters.toml"))
        record[key] = pin
    end
    for (arm, side) in (("control", first), ("shift", last))
        write_arm(output, arm, [side.(draw) for draw in pairs], record)
    end
end

BLAS.set_num_threads(1)
observations, args = fit_observation_args(ARGS; tuning=true)
generate(observations, args...)
JULIA

retained=(--retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER")
profile=(julia --startup-file=no --threads=1 --project=environments/pilot-profile)
"${profile[@]}" "$OUTPUT/generate.jl" "${retained[@]}" "$HARMONIC_FIT" "$LINEAR_FIT" "$OUTPUT"

for arm in control shift; do
  weeks="$OUTPUT/$arm/scenario/weeks.csv"
  cut -d, -f1-7 "$weeks" > "$OUTPUT/$arm/design.csv"
  awk -F, 'NR == 1 || $2 !~ /^hhs[15]$/ || $3 < "2016-07-01"' "$weeks" > "$OUTPUT/$arm/untreated.csv"
done
cmp "$OUTPUT/control/design.csv" "$OUTPUT/shift/design.csv"
cmp "$OUTPUT/control/untreated.csv" "$OUTPUT/shift/untreated.csv"

for arm in control shift; do
  for first in 1 6; do
    last=$((first + 4))
    "${profile[@]}" scripts/pilot_recovery_null_refit.jl "${retained[@]}" \
      "$OUTPUT/$arm/scenario" "$OUTPUT/$arm/refits-$first" "$first" "$last"
  done
done
```

</details>

The scenario `run.toml` records the generating fit and the concentration source, observation and demography pins, paired seed, settings and synthetic count digest. The four refit records give the objective and maximum absolute gradient for all eight starts of each draw and comparator. The refitter checks that fitted training likelihoods equal those replayed for scoring.

<details>
<summary>Summarize matched gains and gradient flags</summary>

```sh
python3 - "$OUTPUT" <<'PY'
import csv
from pathlib import Path
import sys

root = Path(sys.argv[1])
locations = ("JP-01", "JP-47", "hhs1", "hhs5")
arms = {}
for arm in ("control", "shift"):
    arms[arm] = {}
    for first in (1, 6):
        path = root / arm / f"refits-{first}" / "locations.csv"
        with path.open(newline="") as source:
            for row in csv.DictReader(source):
                assert row["tuning_weeks"] == "52"
                key = (int(row["replicate"]), row["location_id"], row["variant"])
                assert key not in arms[arm]
                arms[arm][key] = (float(row["tuning_log_score"]), float(row["training_gradient_maximum"]))
    assert len(arms[arm]) == 80
for draw in range(1, 11):
    gains, flagged = {}, []
    for arm, table in arms.items():
        for loc in locations:
            linear, linear_grad = table[draw, loc, "linear"]
            harmonic, harmonic_grad = table[draw, loc, "no_climate"]
            gains[arm, loc] = linear - harmonic
            for model, grad in (("harmonics", harmonic_grad), ("linear", linear_grad)):
                if grad > 1e-4 and loc == locations[0]:
                    flagged.append((arm, model, grad))
    print(draw, "qualified" if not flagged else flagged)
    for loc in locations:
        c, s = gains["control", loc], gains["shift", loc]
        print(loc, f"{c:+.6f}", f"{s:+.6f}", f"{s-c:+.6f}")
    if not flagged:
        print("strict crossings", *(any(gains[arm, loc] > 6.14 for loc in locations) for arm in arms))
PY
```

</details>

The checks passed for documentation, the Git diff, shell syntax, the matching count keys and the report's score and gradient summary on all 40 fits.

Run: 2026-12-18 22:00
