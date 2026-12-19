# US PCR dispersion with a fitted linear weather response

**Synthetic.** When fitted linear weather generated the expected reports, the July 2016 US PCR concentration decrease reduced the linear-weather gain in every qualified paired draw in both US regions. The median paired change was −3.26 log units in HHS Region 1 and −5.24 in Region 5. Region 1 lost two linear wins, bringing the overall total from 32 to 30 of 36 location–draw comparisons. All nine qualified draws still crossed 6.14 somewhere in the US in both arms. This advances the first M4 checklist item on score interpretation. [M4 tracking issue](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Paired tuning scores

Each gain subtracts the harmonic score from the linear score on 52 complete weeks at the same location. The paired change subtracts the control gain from the shifted gain within each draw before taking the median. Wins and crossings use unrounded gains.

| Location | Median control gain | Median shifted gain | Median paired change | Linear wins, control → shifted | Gains above 6.14, control → shifted |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | +0.27 | +0.27 | +0.03 | 6/9 → 6/9 | 0/9 → 0/9 |
| Okinawa | +4.55 | +4.51 | +0.04 | 8/9 → 8/9 | 3/9 → 3/9 |
| HHS Region 1 | +11.79 | +7.97 | −3.26 | 9/9 → 7/9 | 7/9 → 5/9 |
| HHS Region 5 | +13.80 | +9.27 | −5.24 | 9/9 → 9/9 | 9/9 → 6/9 |

Region 1's linear leads reversed on draws 1 and 9. Region 5 gave the largest gain in each arm, +59.65 on control draw 10 and +49.16 on shifted draw 4. At the same concentration settings under fitted harmonic means, the median paired changes were +6.57 in Region 1 and +7.30 in Region 5, with zero crossings in ten qualified pairs. The direction of the paired score change depends on the generating trajectory in these controls. [Harmonic-teacher comparison with draw 3 qualified](https://github.com/will-s-hart/rsv-seasonality/pull/490)

<details>
<summary>Location scores and per-draw gains</summary>

Median 52-week log scores over the nine qualifying paired draws.

| Location | Control harmonics | Control linear | Shifted harmonics | Shifted linear |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | −250.08 | −248.17 | −250.08 | −248.14 |
| Okinawa | −195.13 | −191.77 | −195.13 | −191.72 |
| HHS Region 1 | −171.87 | −157.89 | −174.65 | −166.59 |
| HHS Region 5 | −257.14 | −242.63 | −267.78 | −256.87 |

Each cell gives the control gain followed by the shifted gain.

| Draw | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 | Paired qualification |
| ---: | ---: | ---: | ---: | ---: | :---: |
| 1 | −0.07 / −0.06 | +4.55 / +4.51 | +0.12 / −6.49 | +10.49 / +9.27 | Yes |
| 2 | +0.22 / +0.26 | +9.92 / +9.93 | +16.09 / +13.91 | +7.02 / +5.36 | Yes |
| 3 | +3.00 / +3.24 | +8.30 / +8.24 | +10.94 / +5.86 | +37.30 / +59.35 | No |
| 4 | +1.90 / +1.93 | +3.36 / +3.41 | +16.54 / +3.92 | +55.88 / +49.16 | Yes |
| 5 | +0.27 / +0.27 | +11.31 / +11.39 | +15.57 / +13.55 | +9.76 / +4.52 | Yes |
| 6 | +2.25 / +2.33 | +4.69 / +4.86 | +14.90 / +12.05 | +13.80 / +6.37 | Yes |
| 7 | −0.27 / −0.25 | −0.39 / −0.45 | +9.90 / +7.97 | +9.85 / +1.75 | Yes |
| 8 | +3.18 / +3.26 | +1.51 / +1.58 | +11.41 / +8.15 | +52.78 / +48.76 | Yes |
| 9 | +2.27 / +2.24 | +6.22 / +6.30 | +3.15 / −2.01 | +15.01 / +13.23 | Yes |
| 10 | −1.18 / −1.25 | +4.18 / +4.09 | +11.79 / +2.00 | +59.65 / +34.53 | Yes |

</details>

## Design and checks

Both arms take their threshold, variance settings and dates from the [harmonic-teacher experiment](https://github.com/will-s-hart/rsv-seasonality/pull/488). The US beta-binomial concentration is `175.47405256654557` throughout in the control. The shifted arm stays at that value until the first native week starting on or after 1 July 2016, which began 3 July. It then uses `84.04402311493487` for 26 complete training weeks and 52 tuning weeks in each US region. The lower concentration increases the variance at fixed expected positivity and test count. Both arms use the fitted linear expected reports and retain the harmonic experiment's Japan NB2 shape of `8.697809862578271` and sentinel exposures. This isolates the paired concentration shift under a linear mean trajectory while preserving the variance settings across generating trajectories. The exact fitted-linear observation model would instead use the lower PCR concentration throughout and a Japan shape of `3.7188401909273883`. [Generating trajectory and dispersion anchors](https://github.com/will-s-hart/rsv-seasonality/pull/432)

The ten draws use seed `202612185` and restart the corresponding Xoshiro substream at each replicate-week in both arms. The complete week and exposure keys match byte for byte on all 10,380 rows. Counts also match on all 8,820 untreated rows, including 5,180 Japan rows and 3,640 pre-shift US rows. Of 1,560 treated US rows, 1,336 counts changed. The generator checks that expected positivity matches on every US week and that concentration changes only at the prescribed cutoff. Japan scores can change through joint refitting despite identical Japan counts.

Each arm and draw refits harmonics and linear weather on 830 complete synthetic training weeks. Both models fit time-constant dispersion, use zero weather lag, the baseline screen and a 0.02 opening prehistory cap. Each uses the original optimizer seed `20261209`, eight L-BFGS starts with an initial 1,000-iteration budget and conditional BFGS and Newton trust-region polish. The two models score the same 52 complete native 2017-equivalent weeks at each location. The location gain is the linear log predictive mass minus the harmonic log predictive mass, each summed over those weeks. A linear win needs a positive gain and a benchmark crossing needs a gain strictly above 6.14 at any of the four locations. A pair qualifies when all four selected fits, two models in each arm, have a maximum absolute training gradient of at most `1e-4`. The 6.14 benchmark comes from harmonic-null draws. Crossing it here describes sensitivity to the shift under the specified positive control. [Original null benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/407)

The control harmonic fit on draw 3 reached a maximum absolute gradient of `4.93e-4`, the sole flag among the 40 selected fits. Both arms of draw 3 were excluded. Across all ten draws, the median and maximum gaps between the third-best and best start objectives were 0.61 and 5.45 for control harmonics and 0.24 and 3.53 for shifted harmonics. Both linear fits had gaps below `6.1e-7` in every draw. All 40 fitted training likelihoods passed the existing fixed-fit replay check. The summary checked all location rows and their gradient diagnostics. The paired generation checks, shell syntax, `make check`, `make test-profile`, `make docs` and Git diff checks passed. Work stops at one fitted mean trajectory, one concentration shift and ten prespecified synthetic pairs. The result is conditional on this design and the paired convergence criterion. Only isolated pre-2018 observation exports were used.

## Reproduction

Use Julia 1.12.7 and the pinned pilot-profile environment at [4539b97](https://github.com/will-s-hart/rsv-seasonality/commit/4539b97e69cab783a2ae9b3dc885127afc3b7021). Set `DEMOGRAPHY_DIR` to the existing flat-extrapolation demography directory, `TRAINING_CSV` and `TUNING_CSV` to the isolated baseline 2013–2016 and 2017 temporal exports, and `REGIONAL_WEATHER` to the pinned regional weather. Set `HARMONIC_FIT` and `LINEAR_FIT` to the configured temporal fit directories from #432 and `OUTPUT` to a fresh absolute scratch path. The scratch copy of the refitter accepts the linear teacher label and otherwise uses the original optimization and scoring path. Four single-threaded batches reproduce the run. Summarizing the scores uses Python 3.11 or later. The generated scenario records pin the input fits, settings and count digest. The refit records give the objective and maximum absolute gradient at each start. [Producing fit and export commands](https://github.com/will-s-hart/rsv-seasonality/pull/432)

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
| Control `weeks.csv` | `3c0409c8abe07f6bc913a39d1bb890b3601352c2c1c32fdf0f6a4ae39ca9d4e2` |
| Shifted `weeks.csv` | `e3ab8125e0da99e5179b919a03eea534c897937934d07937ed411dccee75214d` |

<details>
<summary>Generate, check and refit the paired arms</summary>

```sh
set -euo pipefail
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
mkdir "$OUTPUT"
cat > "$OUTPUT/generate.jl" <<'JULIA'
include(joinpath(pwd(), "scripts", "pilot_recovery_scenarios.jl"))
using Random: Xoshiro
using .PilotRecoveryObservations: draw_observation, native_week

function fit_pin(directory, record)
    pin = Dict(key => record[key] for key in
               ("commit", "tracked_changes", "variant", "seed", "starts",
                "selected_fit", "start_diagnostics"))
    pin["run_sha256"] = digest(joinpath(directory, "run.toml"))
    pin["parameters_sha256"] = digest(joinpath(directory, "parameters.toml"))
    return pin
end

function generate(observations, weather, harmonic, linear, output)
    started = now(UTC)
    seed, replicates = 202612185, 10
    (; fit_record, parameters) = read_pilot_tuning_fit(linear)
    anchor = read_pilot_tuning_fit(harmonic)
    @assert fit_record["variant"] == "linear" && fit_record["starts"] == 8
    @assert anchor.fit_record["variant"] == "no_climate" && anchor.fit_record["starts"] == 24
    for fitted in (fit_record, anchor.fit_record)
        @assert fitted["selected_fit"]["gradient_maximum"] <= 1e-4
        @assert fitted["japan_law"] == "nb2_offset" && fitted["pcr_law"] == "beta_binomial"
        @assert Set(fitted["locations"]) == Set(IDS) && fitted["lag_days"] == 0
        @assert fitted["training_observations_sha256"] == fit_record["training_observations_sha256"]
    end
    (; panel, observation_digests) = load_pilot_tuning_fit(observations, weather, fit_record, parameters)
    design = fitted_recovery_design(panel, parameters, fit_record)
    @assert length(design) == 1038
    control_k = anchor.parameters["pcr_concentration"]
    shifted_k = parameters["pcr_concentration"]
    japan_shape = anchor.parameters["japan_nb2_shape"]
    @assert control_k == 175.47405256654557 && shifted_k == 84.04402311493487
    @assert japan_shape == 8.697809862578271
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
        affected = filter(week -> week.location_id == location && week.treated, layout)
        @assert count(week -> week.strict_period == "train", affected) == 26
        @assert count(week -> week.strict_period == "tune", affected) == 52
        @assert minimum(week -> week.week_start, affected) == Date(2016, 7, 3)
    end
    @assert count(week -> week.strict_period == "tune", layout) == 208
    rng = Xoshiro(seed)
    pairs = map(1:replicates) do _
        map(layout) do week
            (; location_id, week_start, week_end, strict_period, exposure, control, shifted, treated) = week
            substream = rand(rng, UInt64)
            control_draw = draw_observation(Xoshiro(substream), exposure, control)
            shifted_draw = draw_observation(Xoshiro(substream), exposure, shifted)
            @assert treated || control_draw == shifted_draw
            key = (; location_id, week_start, week_end, strict_period)
            ((; key..., observation=control_draw), (; key..., observation=shifted_draw))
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
    record["source_fit"] = fit_pin(linear, fit_record)
    record["observation_anchor_fit"] = fit_pin(harmonic, anchor.fit_record)
    for (arm, side) in (("control", first), ("shift", last))
        directory = mkpath(joinpath(output, arm, "scenario"))
        weeks = joinpath(directory, "weeks.csv")
        write_recovery_weeks(weeks, [side.(draw) for draw in pairs])
        arm_record = merge(record, Dict("arm" => arm, "weeks_sha256" => digest(weeks),
                                       "finished_at_utc" => now(UTC)))
        open(io -> TOML.print(io, arm_record; sorted=true), joinpath(directory, "run.toml"), "w")
    end
end

BLAS.set_num_threads(1)
observations, args = fit_observation_args(ARGS; tuning=true)
generate(observations, args...)
JULIA

sed -e 's|^include("pilot_tuning_score.jl")|include(joinpath(pwd(), "scripts", "pilot_tuning_score.jl"))|' \
    -e 's/teacher_variant = teacher_directory === nothing ? "no_climate" : "shared_neural"/teacher_variant = teacher_directory === nothing ? "linear" : "shared_neural"/' \
    scripts/pilot_recovery_null_refit.jl > "$OUTPUT/refit.jl"

retained=(--retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER")
profile=("${RSV_JULIA:-julia}" --startup-file=no --threads=1 --project=environments/pilot-profile)
"${profile[@]}" "$OUTPUT/generate.jl" "${retained[@]}" "$HARMONIC_FIT" "$LINEAR_FIT" "$OUTPUT"

for arm in control shift; do
  weeks="$OUTPUT/$arm/scenario/weeks.csv"
  cut -d, -f1-7 "$weeks" > "$OUTPUT/$arm/design.csv"
  awk -F, 'NR == 1 || $2 !~ /^hhs[15]$/ || $3 < "2016-07-01"' "$weeks" > "$OUTPUT/$arm/untreated.csv"
done
cmp "$OUTPUT/control/design.csv" "$OUTPUT/shift/design.csv"
cmp "$OUTPUT/control/untreated.csv" "$OUTPUT/shift/untreated.csv"
paste -d, "$OUTPUT/control/scenario/weeks.csv" "$OUTPUT/shift/scenario/weeks.csv" \
  | awk -F, 'NR > 1 && $8 != $16 { changed++ } END { print "Treated counts changed:", changed }'

pids=()
for arm in control shift; do
  for first in 1 6; do
    last=$((first + 4))
    "${profile[@]}" "$OUTPUT/refit.jl" "${retained[@]}" \
      "$OUTPUT/$arm/scenario" "$OUTPUT/$arm/refits-$first" "$first" "$last" \
      > "$OUTPUT/$arm/refits-$first.log" 2>&1 &
    pids+=("$!")
  done
done
status=0
for pid in "${pids[@]}"; do
  wait "$pid" || status=1
done
exit "$status"
```

</details>

<details>
<summary>Summarize location scores, convergence and benchmark crossings</summary>

```sh
python3 - "$OUTPUT" <<'PY'
import csv
import math
from pathlib import Path
from statistics import median
import sys
import tomllib

root = Path(sys.argv[1])
locations = ("JP-01", "JP-47", "hhs1", "hhs5")
variants = ("no_climate", "linear")
arms = ("control", "shift")
records, scores, diagnostics = {}, {}, {}
for arm in arms:
    records[arm] = tomllib.loads((root / arm / "scenario" / "run.toml").read_text())
    record = records[arm]
    for first in (1, 6):
        batch = root / arm / f"refits-{first}"
        refit = tomllib.loads((batch / "run.toml").read_text())
        assert refit["scenario_weeks_sha256"] == record["weeks_sha256"]
        assert refit["replicates"] == list(range(first, first + 5))
        assert (refit["starts"], refit["maximum_iterations"], refit["optimizer_seed"]) == (8, 1000, 20261209)
        assert refit["gradient_tolerance"] == 1e-4
        for fit in refit["fit_diagnostics"]:
            key = (arm, fit["replicate"], fit["variant"])
            assert key not in diagnostics and len(fit["starts"]) == 8
            assert fit["converged"] == (fit["gradient_maximum"] <= 1e-4)
            diagnostics[key] = fit
        with (batch / "locations.csv").open(newline="") as source:
            for row in csv.DictReader(source):
                draw, variant, loc = int(row["replicate"]), row["variant"], row["location_id"]
                assert row["tuning_weeks"] == "52"
                assert float(row["training_gradient_maximum"]) == diagnostics[arm, draw, variant]["gradient_maximum"]
                key = (arm, draw, loc, variant)
                assert key not in scores
                scores[key] = float(row["tuning_log_score"])
                assert math.isfinite(scores[key])
assert len(scores) == 160 and len(diagnostics) == 40

qualified = []
gains = {}
for draw in range(1, 11):
    flags = [(arm, var, diagnostics[arm, draw, var]["gradient_maximum"])
             for arm in arms for var in variants
             if not diagnostics[arm, draw, var]["converged"]]
    if not flags:
        qualified.append(draw)
    gains[draw] = {arm: {loc: scores[arm, draw, loc, "linear"] - scores[arm, draw, loc, "no_climate"]
                         for loc in locations} for arm in arms}
    table = [f"{gains[draw]['control'][loc]:+.2f} / {gains[draw]['shift'][loc]:+.2f}" for loc in locations]
    print("|", draw, "|", " | ".join(table), "|", "No" if flags else "Yes", "|")
    if flags:
        print("Flagged fit(s):", flags)
print("Qualified paired draws:", qualified)
print("Largest selected gradient:", max(fit["gradient_maximum"] for fit in diagnostics.values()))

for loc in locations:
    c, s = ([gains[draw][arm][loc] for draw in qualified] for arm in arms)
    print(loc, "median gains and paired change:", median(c), median(s),
          median(shift - control for control, shift in zip(c, s, strict=True)))
    print(loc, "linear wins, crossings and maximum gains:",
          [sum(x > 0 for x in values) for values in (c, s)],
          [sum(x > 6.14 for x in values) for values in (c, s)],
          [max(values) for values in (c, s)])
    print(loc, "median raw scores:",
          [median(scores[arm, draw, loc, var] for draw in qualified)
           for arm in arms for var in variants])
    print(loc, "crossing draws:",
          [[draw for draw in qualified if gains[draw][arm][loc] > 6.14] for arm in arms])
    print(loc, "gained and lost linear wins:",
          [draw for draw in qualified if gains[draw]["control"][loc] <= 0 < gains[draw]["shift"][loc]],
          [draw for draw in qualified if gains[draw]["shift"][loc] <= 0 < gains[draw]["control"][loc]])
    print(loc, "increased or decreased gain:",
          sum(shift > control for control, shift in zip(c, s, strict=True)),
          sum(shift < control for control, shift in zip(c, s, strict=True)))
for arm in arms:
    crossing = [draw for draw in qualified if max(gains[draw][arm].values()) > 6.14]
    print(arm, "any-location crossing draws:", crossing)
    print(arm, "location-draw wins:", sum(value > 0 for draw in qualified for value in gains[draw][arm].values()))
    print(arm, "maximum gain, draw, location:", max((value, draw, loc) for draw in qualified
          for loc, value in gains[draw][arm].items()))
    for var in variants:
        gaps = []
        for draw in range(1, 11):
            objectives = sorted(start["objective"] for start in diagnostics[arm, draw, var]["starts"])
            gaps.append(objectives[2] - objectives[0])
        print(arm, var, "third-best minus best start objective, median and maximum:", median(gaps), max(gaps))
PY
```

</details>

Run: 2026-12-19 01:00
