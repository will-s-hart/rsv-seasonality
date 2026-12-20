# Persistent US PCR reporting noise and the M4 score benchmark

This synthetic sensitivity tests the descriptive 6.14-log-unit benchmark under within-location persistence in US reporting noise. It is the PCR counterpart to the Japan reporting persistence comparison in #468. It advances score interpretation for the first M4 freeze checklist item. [Benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/407) · [M4 freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) · [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Japan persistence](2026-12-18_will_japan_persistent_reporting_noise.md)

Ten paired draws completed and nine qualified in both arms. Linear weather won two of 36 location comparisons with persistence and zero of 36 with independent noise. The persistent wins were +0.43 in HHS Region 1 on draw 1 and +2.30 in HHS Region 5 on draw 10. Zero qualified draws in either arm crossed 6.14.

## Matched 2017-equivalent scores

The gain is the linear-weather score minus the harmonic score over the same 52 complete native weeks at a location. A draw qualifies when all four selected fits meet the maximum absolute gradient cutoff of `1e-4`. A gain strictly above zero counts as a linear win. A draw crosses 6.14 when at least one location's gain exceeds it.

| US PCR noise | Linear location wins | Draws with a linear win | Draws above 6.14 | Largest linear gain |
| --- | ---: | ---: | ---: | ---: |
| Independent | 0 of 36 | 0 of 9 | 0 of 9 | −5.44 (HHS Region 5, draw 10) |
| Persistent | 2 of 36 | 2 of 9 | 0 of 9 | +2.30 (HHS Region 5, draw 10) |

Each cell below gives the independent and persistent gains, in that order. The last column gives any selected fit that exceeded the gradient cutoff.

| Draw | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 | Both arms qualify |
| --- | ---: | ---: | ---: | ---: | --- |
| 1 | −6.67 / −7.08 | −31.30 / −31.41 | −15.04 / +0.43 | −13.92 / −12.30 | Yes |
| 2 | −18.96 / −19.07 | −37.49 / −38.37 | −12.82 / −8.19 | −30.12 / −37.83 | Yes |
| 3 | −14.85 / −14.24 | −21.37 / −26.34 | −19.78 / −20.63 | −28.18 / −29.38 | Yes |
| 4 | −15.54 / −15.64 | −24.26 / −24.21 | −13.84 / −13.46 | −30.99 / −31.76 | Yes |
| 5 | −20.47 / −20.61 | −24.68 / −24.76 | −14.03 / −17.70 | −30.43 / −33.47 | Yes |
| 6 | −23.97 / −23.57 | −21.23 / −21.05 | −13.47 / −10.84 | −29.56 / −26.52 | Yes |
| 7 | −18.09 / −21.43 | −28.13 / −27.30 | −21.41 / −16.74 | −10.43 / −1.05 | Yes |
| 8 | −12.53 / −12.23 | −31.34 / −31.27 | −20.06 / −18.72 | −13.48 / −11.96 | persistent linear `8.80e-4` |
| 9 | −15.12 / −14.65 | −26.98 / −26.83 | −18.20 / −22.96 | −14.38 / −11.36 | Yes |
| 10 | −11.45 / −11.44 | −21.61 / −21.50 | −18.93 / −25.00 | −5.44 / +2.30 | Yes |

The paired change subtracts the independent gain from the persistent gain within each qualified draw.

| Location | Median paired change | Range |
| --- | ---: | ---: |
| Hokkaido | −0.10 | −3.34 to +0.61 |
| Okinawa | +0.05 | −4.97 to +0.83 |
| HHS Region 1 | +0.38 | −6.06 to +15.47 |
| HHS Region 5 | +1.62 | −7.71 to +9.38 |

The largest selected gradients among qualified fits were `8.48e-5` in the independent arm and `9.10e-5` in the persistent arm. The table gives the median and range of the objective difference between the third-best and best recorded starts in those fits.

| US PCR noise | Harmonics median (range) | Linear median (range) |
| --- | ---: | ---: |
| Independent | 16.71 (`2.76e-10` to 28.46) | `2.73e-7` (`7.95e-8` to `7.39e-7`) |
| Persistent | 11.10 (`3.64e-12` to 27.52) | `3.90e-7` (`4.38e-8` to `8.86e-7`) |

## Generating model

Both arms use the same four-location temporal harmonic fit from #432 and the original daily weather and demography. Its maximum absolute gradient was `5.81e-5` from 24 starts on the isolated 2013–2016 training data. Japan counts use the fitted sentinel-offset NB2 law with shape `8.697809862578271` and are identical across arms. Each US week keeps its original number of reported PCR tests `nₜ`, its teacher expected positivity `pₜ` and the common teacher concentration `c = 175.47405256654557`. The weekly distribution is beta-binomial with beta shapes `pₜc` and `(1 − pₜ)c` in both arms. [Generating fit](https://github.com/will-s-hart/rsv-seasonality/pull/432)

Start the Gaussian state in each region at a fresh standard normal value. In the persistent arm, after `k` elapsed native weeks, the next state is `0.5ᵏ Zprev + √(1 − 0.5²ᵏ) εₜ`, where `εₜ` is an independent standard normal innovation. The independent arm uses `εₜ` directly. Each arm applies the standard normal CDF and then the week's beta quantile to its state, and draws positives from the binomial with that probability and the original `nₜ`. Both state sequences have a standard normal marginal at each week, so the positivity mixture has mean `pₜ` and the resulting count has the same beta-binomial marginal in both arms. The prespecified one-week correlation of 0.5 applies to the Gaussian driver. Correlations in the observed positives depend on the weekly means, concentration and denominators.

The Xoshiro master seed `2026121901` supplies a fresh row substream for each of ten draws and each eligible native week. Both US arms use the same innovations and conditional binomial seeds, with distinct substreams between locations and weeks. Dates determine elapsed weeks within each region across the training–tuning boundary. In both regions the last complete training week starts 25 December 2016 and the first complete tuning week starts 1 January 2017, so that transition advances one native week.

## Checks and scope

The paired panels matched all 10,380 native-week, replicate and denominator keys. The 5,180 Japan rows were byte-identical. There were 3,410 differing US counts among 5,200 rows, including 735 of the 1,040 tuning rows. All counts stayed within their original denominators. In a 30,000-draw fixture with three varying positivity and denominator pairs, all 12 sampler assertions passed. The largest difference in absolute terms from the analytic means was 0.124 positives and the largest relative variance difference was 0.81%. Persistent latent correlations over one, two and three native weeks were 0.492, 0.255 and 0.130. The corresponding count correlations were 0.375, 0.203 and 0.099. The fixture also checked the first-week match and the transition across a two-week gap. The existing scenario and null-refit suites passed 43 and 88 assertions, respectively.

Each model uses eight starts from seed `20261209`. The standard fitting path runs L-BFGS with BFGS polishing and a selected-fit Newton trust-region fallback. The fits retain zero weather lag, the baseline screen, the 0.02 opening prehistory ceiling and the provisional NB2 and beta-binomial laws. Both arms estimate the same time-constant dispersion parameters from the training weeks and score the weekly marginal log masses on their corresponding tuning observations. Japan score differences can arise through joint refitting with shared linear-weather coefficients even with identical Japan counts. The comparison examines one generating trajectory and one moderate persistence setting across ten paired draws. That scope supports a descriptive sensitivity for the freeze discussion. Estimating empirical PCR reporting autocorrelation and calibrating a false-positive rate would require evidence beyond these draws. The observation exports cover 2013–2016 and 2017 only.

## Reproduction

Use Julia 1.12.7 and the pinned pilot-profile environment. The simulation and refit entry points come from main at `4539b97`. Set `REPORT` to the absolute path of this report and `OUTPUT` to a new scratch path. Set `DEMOGRAPHY_DIR` and `REGIONAL_WEATHER` to the staged daily inputs, `TRAINING_CSV` and `TUNING_CSV` to the isolated all-location baseline exports for 2013–2016 and 2017, and `HARMONIC_FIT` to the saved temporal harmonic fit. The generator records the exact fit files and recipe. Each refit writes location scores and per-start diagnostics at the end of its replicate. [Export and teacher-fit commands](https://github.com/will-s-hart/rsv-seasonality/pull/432)

Save the reproduction command as `reproduce.sh` and run `bash reproduce.sh` from the repository root. The four single-threaded refit processes run independently in disjoint draw ranges. The summary counts completed matches even if a refit fails.

<details>
<summary>Reproduction command</summary>

```sh
set -euo pipefail
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
RSV_JULIA="${RSV_JULIA:-julia}"
mkdir "$OUTPUT"

extract() {
    awk -v section="<summary>$1</summary>" '
        $0 == section { selected = 1 }
        selected && /^```[a-z]+$/ { writing = 1; next }
        writing && /^```$/ { exit }
        writing { print }'
}
for file in generate.jl refit.jl summarize.jl; do
    extract "$file" < "$REPORT" > "$OUTPUT/$file"
done

"$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile \
    "$OUTPUT/generate.jl" --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" \
    "$REGIONAL_WEATHER" "$HARMONIC_FIT" "$OUTPUT"

for arm in control persistent; do
    scenario="$OUTPUT/$arm/scenario/weeks.csv"
    cut -d, -f1-7 "$scenario" > "$OUTPUT/$arm/design.csv"
    awk -F, 'NR == 1 || $2 ~ /^JP-/' "$scenario" > "$OUTPUT/$arm/japan.csv"
done
cmp "$OUTPUT/control/design.csv" "$OUTPUT/persistent/design.csv"
cmp "$OUTPUT/control/japan.csv" "$OUTPUT/persistent/japan.csv"
awk -F, '
    FNR == 1 { next }
    NR == FNR {
        if ($2 ~ /^hhs[15]$/ && ($8 < 0 || $8 > $7)) exit 1
        count[FNR] = $8
        next
    }
    $2 ~ /^hhs[15]$/ {
        if ($8 < 0 || $8 > $7) exit 1
        ++total
        if ($8 != count[FNR]) {
            ++different
            if ($5 == "tune") ++tuning
        }
    }
    END {
        print total, "US observations;", different, "changed;", tuning, "tuning changes"
        if (total != 5200 || different <= 0) exit 1
    }' "$OUTPUT/control/scenario/weeks.csv" "$OUTPUT/persistent/scenario/weeks.csv"

pids=()
for arm in control persistent; do
    for first in 1 6; do
        last=$((first + 4))
        "$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile \
            "$OUTPUT/refit.jl" --retained-observations "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" \
            "$REGIONAL_WEATHER" "$OUTPUT/$arm/scenario" "$OUTPUT/$arm/refits" "$first" "$last" \
            > "$OUTPUT/$arm/refits-$first-$last.log" 2>&1 &
        pids+=("$!")
    done
done
status=0
for pid in "${pids[@]}"; do
    if ! wait "$pid"; then status=1; fi
done
"$RSV_JULIA" --startup-file=no --threads=1 --project=environments/pilot-profile \
    "$OUTPUT/summarize.jl" "$OUTPUT" | tee "$OUTPUT/summary.txt"
exit "$status"
```

</details>

<details>
<summary>generate.jl</summary>

```julia
include(joinpath(pwd(), "scripts", "pilot_recovery_scenarios.jl"))
using Random: Xoshiro, randn
using SpecialFunctions: beta_inc_inv, erfc
using Test

const RHO = 0.5
const PAIRED_SEED = 2026121901
const REPLICATES = 10

function serial_gaussian(innovation, week_start, previous)
    previous === nothing && return innovation
    previous_week, previous_value = previous
    days = Dates.value(week_start - previous_week)
    days > 0 && days % 7 == 0 ||
        throw(ArgumentError("PCR rows must be in increasing native week order"))
    dependence = RHO^(days ÷ 7)
    return dependence * previous_value + sqrt(1 - dependence^2) * innovation
end

function conditional_pcr_probability(positivity, concentration, latent)
    0 < positivity < 1 || return positivity
    lower = erfc(-latent / sqrt(2)) / 2
    upper = erfc(latent / sqrt(2)) / 2
    probability, _ = beta_inc_inv(positivity * concentration, (1 - positivity) * concentration,
                                  lower, upper)
    return probability
end

function paired_pcr_counts(rng, tests, positivity, concentration, week_start, previous)
    innovation = randn(rng)
    latent = serial_gaussian(innovation, week_start, previous)
    binomial_seed = rand(rng, UInt64)
    independent_prob = conditional_pcr_probability(positivity, concentration, innovation)
    persistent_prob = conditional_pcr_probability(positivity, concentration, latent)
    independent = sample_positives(Xoshiro(binomial_seed), tests, BinomialPositivity(independent_prob))
    persistent = sample_positives(Xoshiro(binomial_seed), tests, BinomialPositivity(persistent_prob))
    return (; innovation, latent, independent, persistent)
end

function sampler_fixture(concentration)
    rng = Xoshiro(393947)
    dates = Date.(2017, 1, (1, 8, 22))
    denominators = (500, 750, 900)
    positivities = (0.07, 0.14, 0.03)
    draws = 30_000
    independent = Matrix{Int}(undef, draws, 3)
    persistent = similar(independent)
    independent_latent = Matrix{Float64}(undef, draws, 3)
    persistent_latent = similar(independent_latent)
    for draw in 1:draws
        previous = nothing
        for (column, (date, n, p)) in enumerate(zip(dates, denominators, positivities))
            sampled = paired_pcr_counts(rng, n, p, concentration, date, previous)
            independent[draw, column], persistent[draw, column] = sampled.independent, sampled.persistent
            independent_latent[draw, column] = sampled.innovation
            persistent_latent[draw, column] = sampled.latent
            previous = (date, sampled.latent)
        end
    end
    expected_means = collect(denominators .* positivities)
    expected_variances = [n * p * (1 - p) * (n + concentration) / (1 + concentration)
                          for (n, p) in zip(denominators, positivities)]
    means = [vec(mean(counts; dims=1)) for counts in (independent, persistent)]
    variances = [vec(var(counts; dims=1)) for counts in (independent, persistent)]
    function lag_correlations(values)
        return [cor(values[:, a], values[:, b]) for (a, b) in ((1, 2), (2, 3), (1, 3))]
    end
    persistent_latent_correlations = lag_correlations(persistent_latent)
    independent_latent_correlations = lag_correlations(independent_latent)
    count_correlations = [lag_correlations(counts) for counts in (independent, persistent)]
    @testset "PCR reporting persistence sampler" begin
        @test serial_gaussian(0.0, dates[3], (dates[2], 1.0)) == 0.25
        @test_throws ArgumentError serial_gaussian(0.0, dates[3] - Day(1), (dates[2], 1.0))
        @test independent[:, 1] == persistent[:, 1]
        @test all(0 <= counts[i, j] <= denominators[j] for counts in (independent, persistent)
                  for j in 1:3 for i in 1:draws)
        @test conditional_pcr_probability(0.0, concentration, 0.0) == 0.0
        @test conditional_pcr_probability(1.0, concentration, 0.0) == 1.0
        @test all(values -> all(abs.(values .- expected_means) .< 5 .* sqrt.(expected_variances ./ draws)), means)
        @test all(values -> all(abs.(values ./ expected_variances .- 1) .< 0.05), variances)
        @test maximum(abs, independent_latent_correlations) < 0.02
        @test maximum(abs, count_correlations[1]) < 0.02
        @test maximum(abs, persistent_latent_correlations .- RHO .^ (1, 2, 3)) < 0.02
        @test all(0 .< count_correlations[2] .< persistent_latent_correlations)
    end
    return (; draws, expected_means, expected_variances, means, variances, persistent_latent_correlations,
            independent_latent_correlations, count_correlations)
end

function paired_design_draws(design, shape, concentration)
    rng = Xoshiro(PAIRED_SEED)
    return map(1:REPLICATES) do _
        previous = Dict{String,Tuple{Date,Float64}}()
        map(design) do week
            (; location_id, week_start, exposure, expected) = week
            week_end, strict_period = PilotRecoveryObservations.native_week(location_id, week_start, exposure)
            row_rng = Xoshiro(rand(rng, UInt64))
            if exposure isa SentinelSites
                control = persistent = PilotRecoveryObservations.draw_observation(
                    row_rng, exposure, NB2(expected, shape))
            else
                sampled = paired_pcr_counts(row_rng, exposure.tests, expected, concentration, week_start,
                                            get(previous, location_id, nothing))
                previous[location_id] = (week_start, sampled.latent)
                control = USObservation(PCR, sampled.independent, exposure)
                persistent = USObservation(PCR, sampled.persistent, exposure)
            end
            keys = (; location_id, week_start, week_end, strict_period)
            return (; control=(; keys..., observation=control), persistent=(; keys..., observation=persistent))
        end
    end
end

function generate_paired_scenarios(observations, weather, teacher, output)
    started = now(UTC)
    configuration = read_training_fit_configuration(joinpath(ROOT, "configs", "frozen", "harmonic-temporal.toml"))
    (; fit_record, parameters) = read_pilot_tuning_fit(teacher; expected_config=configuration)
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
    fixture = sampler_fixture(concentration)
    open(io -> TOML.print(io, Dict(string(key) => value for (key, value) in pairs(fixture)); sorted=true),
         joinpath(output, "fixture.toml"), "w")
    draws = paired_design_draws(design, shape, concentration)
    for arm in (:control, :persistent)
        destination = joinpath(output, string(arm), "scenario")
        ispath(destination) && error("choose a new scenario output directory")
        mkpath(destination)
        weeks = joinpath(destination, "weeks.csv")
        write_recovery_weeks(weeks, [getproperty.(draw, arm) for draw in draws])
        record = Dict{String,Any}(observation_digests..., "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
            "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
            "julia" => string(VERSION), "environment_sha256" => digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml")),
            "synthetic" => true, "scenario" => "fitted", "source_fit" => source_fit,
            "seed" => PAIRED_SEED, "replicates" => REPLICATES, "weeks_per_replicate" => length(design),
            "japan_nb2_shape" => shape, "pcr_concentration" => concentration,
            "generator_sha256" => digest(@__FILE__), "fixture_sha256" => digest(joinpath(output, "fixture.toml")),
            "weeks_sha256" => digest(weeks), "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
            "started_at_utc" => started, "finished_at_utc" => now(UTC))
        for key in ("training_bounds", "locations", "screen", "lag_days", "japan_law", "pcr_law",
                    "weather_sha256", "demography_sha256")
            record[key] = fit_record[key]
        end
        record["run_configuration"] = Dict("scenario" => "fitted", "arm" => string(arm),
            "pcr_latent_gaussian_native_week_rho" => arm == :control ? 0.0 : RHO,
            "substreams" => "per-row Gaussian innovation and binomial seed shared between US arms; identical Japan draw",
            "seed" => PAIRED_SEED, "replicates" => REPLICATES, "source_variant" => "no_climate")
        open(io -> TOML.print(io, record; sorted=true), joinpath(destination, "run.toml"), "w")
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
weather, scenario, output, first_draw, last_draw = args
mkpath(output)
for draw in parse(Int, first_draw):parse(Int, last_draw)
    run_null_refit(observations, weather, scenario, joinpath(output, "replicate-$draw"), draw:draw)
end
```

</details>

<details>
<summary>summarize.jl</summary>

```julia
using Printf
using Statistics
using TOML

const ARMS = ("control", "persistent")
const LOCATIONS = ("JP-01", "JP-47", "hhs1", "hhs5")
const VARIANTS = ("no_climate", "linear")
const BENCHMARK = 6.14
const GRADIENT_TOLERANCE = 1e-4

function arm_fit(output, arm, draw)
    directory = joinpath(output, arm, "refits", "replicate-$draw")
    isdir(directory) || return nothing
    configuration = TOML.parsefile(joinpath(directory, "run.toml"))
    @assert configuration["synthetic"] && configuration["replicates"] == [draw]
    @assert configuration["optimizer_seed"] == 20261209 && configuration["starts"] == 8
    @assert configuration["lag_days"] == 0 && configuration["history_max"] == 0.02
    @assert configuration["japan_law"] == "nb2_offset" && configuration["pcr_law"] == "beta_binomial"
    diagnostics = Dict(fit["variant"] => fit for fit in configuration["fit_diagnostics"])
    @assert Set(keys(diagnostics)) == Set(VARIANTS)
    @assert all(fit -> length(fit["starts"]) == 8, values(diagnostics))
    gradients = Dict(variant => diagnostics[variant]["gradient_maximum"] for variant in VARIANTS)
    @assert all(isfinite, values(gradients))
    @assert all(variant -> diagnostics[variant]["converged"] == (gradients[variant] <= GRADIENT_TOLERANCE),
                VARIANTS)
    lines = readlines(joinpath(directory, "locations.csv"))
    @assert length(lines) == 9
    header = split(first(lines), ',')
    scores = Dict{Tuple{String,String},Float64}()
    for line in lines[2:end]
        row = Dict(zip(header, split(line, ',')))
        @assert parse(Int, row["replicate"]) == draw && parse(Int, row["tuning_weeks"]) == 52
        variant, location = row["variant"], row["location_id"]
        @assert variant in VARIANTS && location in LOCATIONS && !haskey(scores, (variant, location))
        @assert parse(Float64, row["training_gradient_maximum"]) == gradients[variant]
        @assert (row["training_converged"] == "true") == diagnostics[variant]["converged"]
        score = parse(Float64, row["tuning_log_score"])
        @assert isfinite(score)
        scores[(variant, location)] = score
    end
    gains = [scores[("linear", location)] - scores[("no_climate", location)] for location in LOCATIONS]
    spreads = Dict(variant => begin
        objectives = sort([start["objective"] for start in diagnostics[variant]["starts"]
                           if isfinite(start["objective"])])
        length(objectives) >= 3 ? objectives[3] - objectives[1] : missing
    end for variant in VARIANTS)
    return (; gains, gradients, spreads)
end

function summarize(output)
    pairs = []
    for draw in 1:10
        control, persistent = (arm_fit(output, arm, draw) for arm in ARMS)
        if control !== nothing && persistent !== nothing
            push!(pairs, (; draw, control, persistent))
        end
    end
    println("Matched complete draws: ", length(pairs))
    println("| Draw | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 | Both arms qualify |")
    println("| --- | ---: | ---: | ---: | ---: | --- |")
    qualified = []
    for pair in pairs
        flags = String[]
        for (arm, fit) in zip(ARMS, (pair.control, pair.persistent)), variant in VARIANTS
            gradient = fit.gradients[variant]
            gradient <= GRADIENT_TOLERANCE || push!(flags, @sprintf("%s %s %.3g", arm, variant, gradient))
        end
        isempty(flags) && push!(qualified, pair)
        gains = [@sprintf("%+.2f / %+.2f", a, b) for (a, b) in zip(pair.control.gains, pair.persistent.gains)]
        println("| ", join([pair.draw, gains..., isempty(flags) ? "Yes" : join(flags, ", ")], " | "), " |")
    end
    isempty(qualified) && return
    println("Qualified draws: ", length(qualified))
    for (arm, field) in zip(ARMS, (:control, :persistent))
        comparisons = [(; gain, draw=pair.draw, location) for pair in qualified
                       for (gain, location) in zip(getproperty(pair, field).gains, LOCATIONS)]
        largest = argmax(row -> row.gain, comparisons)
        gain_counts = count(row -> row.gain > 0, comparisons)
        win_draws = length(Set(row.draw for row in comparisons if row.gain > 0))
        above = [row for row in comparisons if row.gain > BENCHMARK]
        above_draws = length(Set(row.draw for row in above))
        max_gradient = maximum(maximum(values(getproperty(pair, field).gradients)) for pair in qualified)
        @printf("%s: %d/%d location wins, %d/%d draws win, %d/%d draws above %.2f, largest %+.6f (%s draw %d), max selected gradient %.6g\n",
                arm, gain_counts, length(comparisons), win_draws, length(qualified), above_draws, length(qualified),
                BENCHMARK, largest.gain, largest.location, largest.draw, max_gradient)
        isempty(above) || println("Gains above benchmark: ", above)
        for variant in VARIANTS
            spreads = collect(skipmissing([getproperty(pair, field).spreads[variant] for pair in qualified]))
            isempty(spreads) && continue
            @printf("%s %s best-three objective spread: median %.6g, range %.6g to %.6g (%d fits)\n",
                    arm, variant, median(spreads), extrema(spreads)..., length(spreads))
        end
    end
    for (i, location) in enumerate(LOCATIONS)
        changes = [pair.persistent.gains[i] - pair.control.gains[i] for pair in qualified]
        @printf("%s paired change: median %+.6f, range %+.6f to %+.6f\n",
                location, median(changes), extrema(changes)...)
    end
end

summarize(only(ARGS))
```

</details>
