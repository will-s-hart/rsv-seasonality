# Persistent Japan reporting noise and the M4 score benchmark

This synthetic sensitivity tests the descriptive 6.14-log-unit benchmark in the M4 proposal under serial dependence in Japan reporting noise. It adds one stationary dependence contrast to the time-varying dispersion comparison in #462. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) · [Stack base](https://github.com/will-s-hart/rsv-seasonality/pull/462)

Nine of ten synthetic draws qualified in both arms. Harmonics led all 36 qualified location comparisons in each arm. The largest linear gains were −8.20 with independent noise and −7.89 with persistence, both in HHS Region 1 on draw 6. Neither arm crossed the descriptive 6.14-log-unit benchmark. In Japan, the paired change in linear gains ranged from −16.03 to +7.44 log units. Draw 3 appears in the table with its independent harmonic gradient flag.

| Japan noise | Location wins for linear | Draws with a linear win | Draws above 6.14 | Largest linear gain |
| --- | ---: | ---: | ---: | ---: |
| Independent | 0 of 36 | 0 of 9 | 0 of 9 | −8.20 (HHS Region 1) |
| Persistent | 0 of 36 | 0 of 9 | 0 of 9 | −7.89 (HHS Region 1) |

## Per-draw gains

Each cell gives the linear-minus-harmonics gain as independent / persistent. The last column identifies any selected fit whose gradient exceeded the cutoff.

| Draw | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 | Both arms qualify |
| --- | ---: | ---: | ---: | ---: | --- |
| 1 | −19.93 / −18.03 | −30.48 / −23.04 | −18.09 / −17.50 | −20.38 / −19.59 | Yes |
| 2 | −16.50 / −21.89 | −26.90 / −42.93 | −12.09 / −12.23 | −13.51 / −13.39 | Yes |
| 3 | −19.65 / −15.03 | −33.86 / −34.40 | −17.89 / −17.80 | −30.40 / −30.33 | control harmonic 2.17e-04 |
| 4 | −26.24 / −30.48 | −27.69 / −25.64 | −17.56 / −17.27 | −19.99 / −19.68 | Yes |
| 5 | −24.19 / −24.51 | −23.29 / −20.85 | −18.90 / −18.51 | −29.26 / −28.97 | Yes |
| 6 | −22.40 / −16.72 | −17.67 / −28.51 | −8.20 / −7.89 | −21.43 / −21.36 | Yes |
| 7 | −23.05 / −21.56 | −21.31 / −28.63 | −18.57 / −18.50 | −19.03 / −18.94 | Yes |
| 8 | −17.60 / −28.67 | −20.77 / −14.33 | −21.54 / −21.19 | −20.68 / −20.35 | Yes |
| 9 | −13.07 / −11.75 | −21.26 / −23.37 | −17.23 / −17.39 | −17.34 / −17.51 | Yes |
| 10 | −17.56 / −24.30 | −41.94 / −38.42 | −10.16 / −10.84 | −17.94 / −17.43 | Yes |

The paired change subtracts the independent-noise gain from the persistent-noise gain within each qualified draw.

| Location | Median paired change | Range |
| --- | ---: | ---: |
| Hokkaido | −0.32 | −11.07 to +5.68 |
| Okinawa | +2.05 | −16.03 to +7.44 |
| HHS Region 1 | +0.29 | −0.68 to +0.59 |
| HHS Region 5 | +0.29 | −0.16 to +0.79 |

## Model and sampler check

Both arms use the pinned four-location harmonic teacher from #432. For Japan, the expected count for week `t` is `μₜ` including the sentinel-site offset. The latent draw `Gₜ` starts at Gamma with shape `φ = 8.697809862578271` and unit scale. In the persistent arm, each transition across `k` native weeks keeps the previous value with probability `0.5^k` or refreshes it from the same Gamma law. Conditional on the chosen value, the count is Poisson with mean `μₜGₜ/φ`. The control refreshes every eligible week. Both arms have NB2 marginal mean `μₜ` and variance `μₜ + μₜ²/φ`. The one-week autocorrelation of the latent reporting-rate multiplier `Gₜ/φ` is 0.5. Over `k` native weeks it is `0.5^k`. Poisson sampling reduces the corresponding count correlations, with greater attenuation when expected reports are low. Both Japan series use the native Monday–Sunday order. The transition from the last complete training week to the first complete tuning week spans two weeks and has keep probability 0.25. [Generating fit](https://github.com/will-s-hart/rsv-seasonality/pull/432)

Each replicate-week uses a row substream from Xoshiro at seed `202612184`. For Japan, the arms share the independently seeded Gamma proposal, keep coin and Poisson stream. Each US draw is reused across both arms at the original teacher probability, PCR exposure and concentration of `175.47405256654557`. The sampled CSVs match on all 10,380 native-week, replicate and denominator keys, including 5,200 US observations that are byte-identical across arms. Japan counts differ in 2,426 of 5,180 rows.

A 30,000-draw fixture with mean 42 yielded marginal count means between 41.69 and 41.94 and variances between 237.80 and 245.55, with analytic variance 244.81. The latent correlations were 0.501, 0.252 and 0.129 over one, two and three elapsed native weeks, respectively. The corresponding one- and two-week correlations of the observed counts were 0.414 and 0.208. All seven sampler checks passed, including the first-week match and the two-week gap. The existing scenario-generation and null-refit tests passed 43 and 88 assertions, respectively.

Each completed scenario draw fits harmonics and linear weather at lag zero with eight starts from seed `20261209`, the beta-binomial PCR and sentinel-offset NB2 laws, and the same opening prehistory cap of 0.02. The fits estimate time-constant dispersion and use the same weekly marginal likelihood in both arms. Each location’s gain sums linear minus harmonics weekly log masses over the same 52 complete 2017-equivalent weeks. A draw enters the benchmark summary if all four fits across the two arms meet the `1e-4` cutoff. Gains strictly above zero count as wins. A draw crosses 6.14 if any location’s gain strictly exceeds it. Any score changes in the US locations arise through refitting, because they use identical simulated observations. The sensitivity stops at one harmonic trajectory, one persistence setting and the paired ten-draw design. [Original benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/407)

## Reproduction

Use Julia 1.12.6 and the pinned pilot-profile environment in a disposable checkout at #462 head `192b1fa7fea57d79abf246defb600eb1e672ca9f`. Set `REPORT` to the absolute path to this report and `OUTPUT` to a new scratch directory. Set `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` to the staged daily inputs, `TRAINING_CSV` and `TUNING_CSV` to the separate all-location baseline 2013–2016 and 2017 exports, and `HARMONIC_FIT` to the saved 24-start temporal harmonic fit from #432. The two refit processes checkpoint each completed replicate. [Input export and fitted teacher commands](https://github.com/will-s-hart/rsv-seasonality/pull/432)

<details>
<summary>Reproduction command</summary>

```sh
set -euo pipefail
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
mkdir -p "$OUTPUT"

extract() {
    awk -v section="<summary>$1</summary>" '
        $0 == section { selected = 1 }
        selected && /^```[a-z]+$/ { writing = 1; next }
        writing && /^```$/ { exit }
        writing { print }'
}
extract generate.jl < "$REPORT" > "$OUTPUT/generate.jl"
extract refit.jl < "$REPORT" > "$OUTPUT/refit.jl"
extract aggregate.py < "$REPORT" > "$OUTPUT/aggregate.py"

julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    "$OUTPUT/generate.jl" --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" \
    "$REGIONAL_WEATHER" "$HARMONIC_FIT" "$OUTPUT"

for arm in control persistent; do
    cut -d, -f1-7 "$OUTPUT/$arm/scenario/weeks.csv" > "$OUTPUT/$arm/design.csv"
    awk -F, 'NR == 1 || $2 ~ /^hhs[15]$/' "$OUTPUT/$arm/scenario/weeks.csv" > "$OUTPUT/$arm/us.csv"
done
cmp "$OUTPUT/control/design.csv" "$OUTPUT/persistent/design.csv"
cmp "$OUTPUT/control/us.csv" "$OUTPUT/persistent/us.csv"

pids=()
for arm in control persistent; do
    julia --startup-file=no --threads=1 --project=environments/pilot-profile \
        "$OUTPUT/refit.jl" --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" \
        "$REGIONAL_WEATHER" "$OUTPUT/$arm/scenario" "$OUTPUT/$arm/refits" 1 10 \
        > "$OUTPUT/$arm/refits.log" 2>&1 &
    pids+=("$!")
done
status=0
for pid in "${pids[@]}"; do
    if ! wait "$pid"; then status=1; fi
done
python3 "$OUTPUT/aggregate.py" "$OUTPUT" | tee "$OUTPUT/summary.txt"
exit "$status"
```

</details>

<details>
<summary>generate.jl</summary>

```julia
include(joinpath(pwd(), "scripts", "pilot_recovery_scenarios.jl"))
using Random: Xoshiro
using Test

const KEEP = 0.5
const PAIRED_SEED = 202612184
const REPLICATES = 10

function paired_japan_counts(row_rng, mean, shape, previous, elapsed_weeks)
    proposal_seed, keep_seed, poisson_seed = ntuple(_ -> rand(row_rng, UInt64), 3)
    proposal = RSVSeasonality._rand_gamma(Xoshiro(proposal_seed), shape)
    keep = rand(Xoshiro(keep_seed)) < KEEP^elapsed_weeks
    latent = previous !== nothing && keep ? previous : proposal
    independent = sample_poisson(Xoshiro(poisson_seed), mean * proposal / shape)
    persistent = sample_poisson(Xoshiro(poisson_seed), mean * latent / shape)
    return (; independent, persistent, latent)
end

function elapsed_native_weeks(start, previous_start)
    span = Dates.value(start - previous_start)
    span > 0 && span % 7 == 0 || throw(ArgumentError("Japan rows must be in native week order"))
    return span ÷ 7
end

function sampler_fixture(shape)
    rng = Xoshiro(942273)
    draws = 30_000
    mean_count = 42.0
    independent = Matrix{Int}(undef, draws, 3)
    persistent = similar(independent)
    latent = Matrix{Float64}(undef, draws, 3)
    for draw in 1:draws
        previous = nothing
        for (column, lag) in enumerate((0, 1, 2))
            row_rng = Xoshiro(rand(rng, UInt64))
            pair = paired_japan_counts(row_rng, mean_count, shape, previous, lag)
            independent[draw, column], persistent[draw, column] = pair.independent, pair.persistent
            latent[draw, column] = previous = pair.latent
        end
    end
    theoretical_variance = mean_count + mean_count^2 / shape
    means = [mean(column) for counts in (independent, persistent) for column in eachcol(counts)]
    variances = [var(column) for counts in (independent, persistent) for column in eachcol(counts)]
    latent_correlations = [cor(latent[:, 1], latent[:, 2]), cor(latent[:, 2], latent[:, 3]),
                           cor(latent[:, 1], latent[:, 3])]
    count_correlations = [cor(persistent[:, 1], persistent[:, 2]), cor(persistent[:, 2], persistent[:, 3])]
    @testset "Persistent reporting sampler" begin
        @test elapsed_native_weeks(Date(2017, 1, 16), Date(2017, 1, 2)) == 2
        @test independent[:, 1] == persistent[:, 1]
        @test all(abs.(means .- mean_count) .<= 0.4)
        @test all(abs.(variances .- theoretical_variance) .<= 12)
        @test abs(cor(independent[:, 1], independent[:, 2])) <= 0.02
        @test all(abs.(latent_correlations .- KEEP .^ [1, 2, 3]) .<= 0.025)
        @test all(abs.(count_correlations .- KEEP .^ [1, 2] .* mean_count / (shape + mean_count)) .<= 0.025)
    end
    return (; fixture_seed=942273, draws, mean_count, theoretical_variance,
            means, variances, latent_correlations, count_correlations)
end

function paired_design_draws(design, shape, concentration)
    rng = Xoshiro(PAIRED_SEED)
    return map(1:REPLICATES) do _
        states = Dict{String,Tuple{Date,Float64}}()
        map(design) do week
            (; location_id, week_start, exposure, expected) = week
            row = Xoshiro(rand(rng, UInt64))
            week_end, strict_period = PilotRecoveryObservations.native_week(location_id, week_start, exposure)
            if exposure isa SentinelSites
                previous_week = get(states, location_id, nothing)
                previous, elapsed_weeks = previous_week === nothing ? (nothing, 0) :
                    (last(previous_week), elapsed_native_weeks(week_start, first(previous_week)))
                sampled = paired_japan_counts(row, expected, shape, previous, elapsed_weeks)
                states[location_id] = (week_start, sampled.latent)
                observation_control = JapanObservation(sampled.independent, exposure)
                observation_persistent = JapanObservation(sampled.persistent, exposure)
            else
                law = BetaBinomialPositivity(expected, concentration)
                observation_control = PilotRecoveryObservations.draw_observation(row, exposure, law)
                observation_persistent = observation_control
            end
            keys = (; location_id, week_start, week_end, strict_period)
            return (; control=(; keys..., observation=observation_control),
                      persistent=(; keys..., observation=observation_persistent))
        end
    end
end

function generate_paired_scenarios(observations, weather, teacher, output)
    started = now(UTC)
    expected = read_training_fit_configuration(joinpath(ROOT, "configs", "frozen", "harmonic-temporal.toml"))
    (; fit_record, parameters) = read_pilot_tuning_fit(teacher; expected_config=expected)
    @assert fit_record["selected_fit"]["gradient_maximum"] <= 1e-4
    source_fit = Dict(key => fit_record[key] for key in
                     ("commit", "tracked_changes", "variant", "seed", "starts", "selected_fit", "start_diagnostics"))
    source_fit["run_sha256"] = digest(joinpath(teacher, "run.toml"))
    source_fit["parameters_sha256"] = digest(joinpath(teacher, "parameters.toml"))
    @assert source_fit["run_sha256"] == "a746091ac8ac5f7a9638fc25c4a013cacbfde2851b7186386d4823cb96099adc"
    @assert source_fit["parameters_sha256"] == "9da07a3a05105c14a56d8f14a0789e9aba3c8bf6fa6a5deace181d374dabc3a2"
    (; panel, observation_digests) = load_pilot_tuning_fit(observations, weather, fit_record, parameters)
    design = fitted_recovery_design(panel, parameters, fit_record)
    @assert length(design) == 1038
    shape, concentration = parameters["japan_nb2_shape"], parameters["pcr_concentration"]
    fixture = sampler_fixture(shape)
    open(io -> TOML.print(io, Dict(string(key) => val for (key, val) in pairs(fixture)); sorted=true),
         joinpath(output, "fixture.toml"), "w")
    draws = paired_design_draws(design, shape, concentration)
    for arm in (:control, :persistent)
        destination = mkpath(joinpath(output, string(arm), "scenario"))
        weeks = joinpath(destination, "weeks.csv")
        write_recovery_weeks(weeks, [getproperty.(draw, arm) for draw in draws])
        run = Dict{String,Any}(observation_digests..., "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
            "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
            "julia" => string(VERSION), "environment_sha256" => digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml")),
            "synthetic" => true, "scenario" => "fitted", "source_fit" => source_fit,
            "seed" => PAIRED_SEED, "replicates" => REPLICATES, "weeks_per_replicate" => length(design),
            "japan_nb2_shape" => shape, "pcr_concentration" => concentration, "generator_sha256" => digest(@__FILE__),
            "fixture_sha256" => digest(joinpath(output, "fixture.toml")), "weeks_sha256" => digest(weeks),
            "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
            "started_at_utc" => started, "finished_at_utc" => now(UTC))
        for key in ("training_bounds", "locations", "screen", "lag_days", "japan_law", "pcr_law",
                    "weather_sha256", "demography_sha256")
            run[key] = fit_record[key]
        end
        run["run_configuration"] = Dict("scenario" => "fitted", "arm" => string(arm),
            "japan_keep_probability_per_native_week" => arm == :control ? 0.0 : KEEP,
            "substreams" => "per-row gamma, keep, and Poisson seeds shared between Japan arms; identical US draw",
            "seed" => PAIRED_SEED, "replicates" => REPLICATES, "source_variant" => "no_climate")
        open(io -> TOML.print(io, run; sorted=true), joinpath(destination, "run.toml"), "w")
    end
end

BLAS.set_num_threads(1)
observations, args = fit_observation_args(ARGS; tuning=true)
generate_paired_scenarios(observations, args...)
```

</details>

<details>
<summary>refit.jl</summary>

```julia
include(joinpath(pwd(), "scripts", "pilot_recovery_null_refit.jl"))
BLAS.set_num_threads(1)
observations, args = fit_observation_args(ARGS; tuning=true)
weather, scenario, output, start, stop = args
mkpath(output)
for draw in parse(Int, start):parse(Int, stop)
    run_null_refit(observations, weather, scenario, joinpath(output, "replicate-$draw"), draw:draw)
end
```

</details>

<details>
<summary>aggregate.py</summary>

```python
import csv
from pathlib import Path
from statistics import median
import sys
import tomllib

ROOT = Path(sys.argv[1])
ARMS = ('control', 'persistent')
LOCATIONS = ('JP-01', 'JP-47', 'hhs1', 'hhs5')
MODELS = ('no_climate', 'linear')
BENCHMARK = 6.14
CUTOFF = 1e-4


def read_fit(arm, replicate):
    path = ROOT / arm / 'refits' / f'replicate-{replicate}'
    csv_path, run_path = path / 'locations.csv', path / 'run.toml'
    if not csv_path.exists() or not run_path.exists():
        return None
    with csv_path.open(newline='') as stream:
        rows = list(csv.DictReader(stream))
    with run_path.open('rb') as stream:
        record = tomllib.load(stream)
    assert record['replicates'] == [replicate]
    assert record['optimizer_seed'] == 20261209 and record['starts'] == 8
    assert all(len(fit['starts']) == 8 for fit in record['fit_diagnostics'])
    gradients = {fit['variant']: fit['gradient_maximum'] for fit in record['fit_diagnostics']}
    assert gradients.keys() == set(MODELS)
    by_key = {(row['location_id'], row['variant']): row for row in rows}
    assert len(rows) == len(by_key) == 8
    assert all(row['tuning_weeks'] == '52' and int(row['replicate']) == replicate for row in rows)
    assert all(float(row['training_gradient_maximum']) == gradients[row['variant']] for row in rows)
    gains = {location: float(by_key[location, 'linear']['tuning_log_score']) -
                        float(by_key[location, 'no_climate']['tuning_log_score'])
             for location in LOCATIONS}
    return gains, gradients


paired = []
rows = []
for replicate in range(1, 11):
    fits = {arm: read_fit(arm, replicate) for arm in ARMS}
    if all(fits.values()):
        pairs_qualify = all(value <= CUTOFF for _, gradients in fits.values() for value in gradients.values())
        paired.append((replicate, fits, pairs_qualify))
        for location in LOCATIONS:
            gains = {arm: fits[arm][0][location] for arm in ARMS}
            row = {'replicate': replicate, 'location': location, 'control_gain': gains['control'],
                   'persistent_gain': gains['persistent'], 'paired_change': gains['persistent'] - gains['control'],
                   'paired_qualified': pairs_qualify}
            for arm in ARMS:
                row[f'{arm}_harmonic_gradient'] = fits[arm][1]['no_climate']
                row[f'{arm}_linear_gradient'] = fits[arm][1]['linear']
            rows.append(row)
missing = sorted(set(range(1, 11)).difference(draw for draw, _, _ in paired))
qualified = [(replicate, fits) for replicate, fits, eligible in paired if eligible]
print(f'Completed {len(paired)}, paired qualified {len(qualified)}, missing {missing}')
for arm in ARMS:
    arm_qualified = sum(all(value <= CUTOFF for value in fits[arm][1].values()) for _, fits, _ in paired)
    print(f'{arm}: {arm_qualified} converged pairs out of {len(paired)} completed paired draws')
for replicate, fits, eligible in paired:
    gains = ' '.join(f'{fits["control"][0][loc]:+.5f}/{fits["persistent"][0][loc]:+.5f}' for loc in LOCATIONS)
    problems = ', '.join(f'{arm}/{model} {gradient:.4g}' for arm, (_, gradients) in fits.items()
                         for model, gradient in gradients.items() if gradient > CUTOFF)
    print(replicate, gains, 'qualified' if eligible else problems)

if qualified:
    for arm in ARMS:
        draw_gains = [fits[arm][0] for _, fits in qualified]
        all_gains = [gain for locations in draw_gains for gain in locations.values()]
        largest = max((gain, replicate, location) for replicate, fits in qualified
                      for location, gain in fits[arm][0].items())
        print(arm, 'location wins', sum(gain > 0 for gain in all_gains), 'draw wins',
              sum(max(gains.values()) > 0 for gains in draw_gains), 'draw crossing',
              sum(max(gains.values()) > BENCHMARK for gains in draw_gains), 'largest', largest)
    for location in LOCATIONS:
        changes = [fits['persistent'][0][location] - fits['control'][0][location] for _, fits in qualified]
        print(location, 'median/min/max paired gain change', median(changes), min(changes), max(changes))

if rows:
    with (ROOT / 'paired.csv').open('w', newline='') as stream:
        writer = csv.DictWriter(stream, list(rows[0]), lineterminator='\n')
        writer.writeheader()
        writer.writerows(rows)
```

</details>

The command writes the paired synthetic week tables, per-replicate fit records, all paired gains and the summary. The records give the source fit, generator and input digests.
