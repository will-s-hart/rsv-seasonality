# Calibration profiles for the Okinawa and Region 1 tuning reversals

Empirical. Linear weather led harmonics at every sampled pairing of the two role-specific reporting-multiplier profiles. Its 2017 gain dropped as low as +125.00 log units in Okinawa and +0.26 in HHS Region 1, from +141.26 and +15.26 at the fitted multipliers. Harmonics led both targets before calibration. The Region 1 conclusion is close to a tie at the least favorable sampled pair. This advances the M4 same-country eligibility and scoring checklist by testing the reversals against local variation in the fitted multipliers. [Original reversals](https://github.com/will-s-hart/rsv-seasonality/pull/448) · [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Paired tuning scores

The gap is linear minus harmonic log predictive mass on 52 complete 2017 weeks within each target.

| Target | Blind gap | Calibrated gap at fitted multipliers | Smallest profiled gap | Largest profiled gap |
| --- | ---: | ---: | ---: | ---: |
| Okinawa | −109.59 | +141.26 | +125.00 | +157.56 |
| HHS Region 1 | −18.72 | +15.26 | +0.26 | +30.21 |

The smallest gap in both targets occurs at the upper harmonic log-multiplier edge and the lower linear edge. In Region 1 those multipliers are 0.45387 and 0.35734. Every reported extremum lies at a profile edge. Using every other point (257 per role) gives exactly the same gap ranges as the 513-point grids. The largest fine-grid spacing is 0.000341 log units.

| Target | Role | Fitted log multiplier | Nearest profile edges in log units | Multiplier range | 2017 log score range |
| --- | --- | ---: | ---: | ---: | ---: |
| Okinawa | Harmonics | 2.34390 | 2.28853 to 2.39984 | 9.86039 to 11.02141 | −636.46 to −616.08 |
| Okinawa | Linear weather | 2.96885 | 2.90040 to 3.03837 | 18.18142 to 20.87117 | −491.08 to −478.90 |
| HHS Region 1 | Harmonics | −0.86459 | −0.94166 to −0.78994 | 0.38998 to 0.45387 | −250.62 to −233.50 |
| HHS Region 1 | Linear weather | −0.94031 | −1.02908 to −0.85477 | 0.35734 to 0.42538 | −233.24 to −220.41 |

## Profile design

For each role, fit the reporting multiplier to target observations on complete 2013–2016 weeks, with fixed donor fit and dispersion. The sample is 207 weeks in Okinawa and 208 in Region 1. Okinawa scales the NB2 expectation and Region 1 scales beta-binomial PCR odds. Accept a log multiplier when its calibration log likelihood is within the prespecified 1.92 log units of that role's fitted value. Intersect with the approved log bounds of −4 to +4. The two roles vary separately. [Approved target rules](https://github.com/will-s-hart/rsv-seasonality/pull/411) · [Full-calibration comparison](https://github.com/will-s-hart/rsv-seasonality/pull/448)

Scan those bounds at 0.04 log-unit spacing with the fitted point included. The supported scan points formed one contiguous group in each role. Refine the nearest threshold crossings by bisection to a log-multiplier bracket width of `1e-10`. Score 513 equally spaced points between the retained sides of those brackets on the same 52 complete 2017 weeks. For the smallest linear-minus-harmonic gap subtract the greatest scored harmonic value from the smallest scored linear value. For the largest gap subtract the smallest harmonic value from the greatest linear value. Those differences give the extrema over the Cartesian product of the two role grids. The role ranges are numerical likelihood-profile sets conditional on the donor fits. Coverage and continuous global bounds are outside this calculation.

The fitted multipliers, calibration objectives and both tuning scores agree exactly with the full-sample rows in #452. Each refined edge is within `3.2e-9` log units of the 1.92-drop threshold. The diagnostic ends at these two targets and the tuning year. [Original full-sample calibration and omitted-year result](https://github.com/will-s-hart/rsv-seasonality/pull/452)

## Reproduction

Run in a checkout at `6e95e31518a4534535db093591b65af12aad0b23` with Julia 1.12.6. Set `DEMOGRAPHY` and `WEATHER` to the pinned daily inputs and use the isolated baseline `TRAINING` and `TUNING` exports for `--target none`. Set `FITS` to the directory with #432's saved `hold-okinawa/` and `hold-hhs1/` fit pairs, and use a new `OUTPUT` directory. The driver reconstructs the fixed target predictions exactly as in #448 and writes `profiles.csv`, `gaps.csv`, `grid.csv` and a run record with the input, fit and score digests. [Original calibration and reproduction](2026-12-17_will_same_country_calibration_tuning.md) · [Configured fits and exports](https://github.com/will-s-hart/rsv-seasonality/pull/432)

<details>
<summary>Julia command</summary>

```sh
OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02 julia --startup-file=no --threads=1 \
  --project=environments/pilot-profile - "$DEMOGRAPHY" "$TRAINING" "$TUNING" "$WEATHER" "$FITS" "$OUTPUT" <<'JULIA'
include(joinpath(pwd(), "scripts/pilot_blind_predictions.jl"))
include(joinpath(pwd(), "scripts/pilot_target_calibration.jl"))
const Cal = PilotTargetCalibration
BLAS.set_num_threads(1)

const PROFILE_DROP = 1.92
const FULL_SCAN_NODES = 201
const FINE_SCAN_NODES = 513
const PROFILE_EDGE_TOLERANCE = 1e-10

function supported_edge(score, cutoff, outside, inside)
    @assert score(outside) < cutoff <= score(inside)
    while abs(inside - outside) > PROFILE_EDGE_TOLERANCE
        midpoint = (outside + inside) / 2
        if score(midpoint) >= cutoff
            inside = midpoint
        else
            outside = midpoint
        end
    end
    return inside
end

function profile_calibration(fit, bounds, train_score, tune_score)
    cutoff = fit.log_likelihood - PROFILE_DROP
    whole_grid = sort!(unique!(vcat(collect(range(bounds...; length=FULL_SCAN_NODES)), fit.log_multiplier)))
    support = findall(>=(cutoff), train_score.(whole_grid))
    @assert !isempty(support) && support == collect(first(support):last(support))
    first_supported, last_supported = first(support), last(support)
    lower = first_supported == 1 ? first(bounds) :
        supported_edge(train_score, cutoff, whole_grid[first_supported-1], whole_grid[first_supported])
    upper = last_supported == length(whole_grid) ? last(bounds) :
        supported_edge(train_score, cutoff, whole_grid[last_supported+1], whole_grid[last_supported])
    @assert lower <= fit.log_multiplier <= upper
    subdivisions = collect(range(lower, upper; length=FINE_SCAN_NODES))
    training = train_score.(subdivisions)
    tuning = tune_score.(subdivisions)
    @assert minimum(training) + 1e-8 >= cutoff
    worst, best = argmin(tuning), argmax(tuning)
    coarse = tuning[1:2:end]
    result = (
        lower_log_multiplier=lower, upper_log_multiplier=upper,
        lower_multiplier=exp(lower), upper_multiplier=exp(upper),
        lower_calibration_drop=fit.log_likelihood - first(training),
        upper_calibration_drop=fit.log_likelihood - last(training),
        lower_tuning_score=first(tuning), upper_tuning_score=last(tuning),
        minimum_tuning_score=tuning[worst], maximum_tuning_score=tuning[best],
        minimum_tuning_score_log_multiplier=subdivisions[worst],
        maximum_tuning_score_log_multiplier=subdivisions[best],
        minimum_tuning_score_calibration_drop=fit.log_likelihood - training[worst],
        maximum_tuning_score_calibration_drop=fit.log_likelihood - training[best],
        coarse_minimum_tuning_score=minimum(coarse), coarse_maximum_tuning_score=maximum(coarse),
        profile_grid_spacing=(upper-lower)/(FINE_SCAN_NODES-1),
    )
    return (; result, nodes=subdivisions, calibration_drops=fit.log_likelihood .- training, tuning)
end

function gap_summary(record)
    harmonic, linear = record.scores
    h, l = harmonic.profile.result, linear.profile.result
    return (target=record.target, blind=linear.table.blind - harmonic.table.blind,
        optimum=linear.table.calibrated - harmonic.table.calibrated,
        min_gap=l.minimum_tuning_score - h.maximum_tuning_score,
        max_gap=l.maximum_tuning_score - h.minimum_tuning_score,
        coarse_min_gap=l.coarse_minimum_tuning_score - h.coarse_maximum_tuning_score,
        coarse_max_gap=l.coarse_maximum_tuning_score - h.coarse_minimum_tuning_score,
        min_gap_harmonic_log_multiplier=h.maximum_tuning_score_log_multiplier,
        min_gap_linear_log_multiplier=l.minimum_tuning_score_log_multiplier,
        max_gap_harmonic_log_multiplier=h.minimum_tuning_score_log_multiplier,
        max_gap_linear_log_multiplier=l.maximum_tuning_score_log_multiplier,
    )
end

function target_observation(id, row)
    count = parse(Int, row["count"])
    exposure = parse(Int, row["denominator"])
    return Geo.is_japan(id) ? JapanObservation(count, SentinelSites(exposure, ReportingUnknown)) :
                              USObservation(PCR, count, ReportedTests(PCR, exposure))
end

function score_target(rows, target, donor, predictor, fitdir, config_path, calibration)
    configuration = read_training_fit_configuration(config_path)
    (; fit_record, parameters) = read_pilot_tuning_fit(fitdir; expected_config=configuration)
    role = blind_fit_role(fit_record, Geo.retained_locations(target))
    @assert fit_record["run_configuration_sha256"] == configuration.sha256
    @assert fit_record["weather_sha256"] == Geo.REGIONAL_SHA
    reference = predictor.reference
    @assert vec(reference.centre) ≈ fit_record["weather_mean"] && vec(reference.scale) ≈ fit_record["weather_sd"]
    @assert fit_record["history_max"] == HISTORY_MAX
    model_row = only(training_fit_panel([predictor.row], fit_record["variant"]))
    exposure = [parse(Int, row["denominator"]) for row in rows]
    prediction = fixed_fit_predictions(model_row, parameters, fit_record;
                                       site_counts=exposure, fitted_location=donor)
    @assert population_balance_error(prediction.trajectory, model_row.demo) < 1e-10
    observations = [target_observation(target, row) for row in rows]
    training = findall(row -> row["strict_period"] == "train", rows)
    tuning = findall(row -> row["strict_period"] == "tune", rows)
    @assert length(training) == (Geo.is_japan(target) ? 207 : 208) && length(tuning) == 52
    if Geo.is_japan(target)
        dispersion = parameters["japan_nb2_shape"]
        models = NB2.(prediction.means, dispersion)
        adjusted_model = (model, logm) -> scale_observation(model, exp(logm))
    else
        dispersion = parameters["pcr_concentration"]
        probabilities = conditional_test_positivity.(prediction.means, exposure)
        models = BetaBinomialPositivity.(probabilities, dispersion)
        adjusted_model = scale_beta_binomial_odds
    end
    bounds = Tuple(calibration["log_bounds"])
    tolerance = calibration["score_atol"]
    fit = Cal.fit_multiplier(observations[training], models[training]; log_bounds=bounds, score_atol=tolerance)
    logm = fit.log_multiplier
    adjusted = adjusted_model.(models, logm)
    train_blind = total_loglikelihood(observations[training], models[training])
    train_calibrated = total_loglikelihood(observations[training], adjusted[training])
    @assert train_calibrated >= train_blind
    @assert isapprox(train_calibrated, fit.log_likelihood; atol=tolerance, rtol=0)
    @assert (!hasproperty(fit, :log_likelihood_upper_bound) ||
             0 <= fit.log_likelihood_upper_bound - fit.log_likelihood <= tolerance)
    at_bound = logm in bounds
    @assert !Geo.is_japan(target) || !at_bound
    blind = total_loglikelihood(observations[tuning], models[tuning])
    calibrated = total_loglikelihood(observations[tuning], adjusted[tuning])
    train_score(logm) = total_loglikelihood(observations[training], adjusted_model.(models[training], logm))
    tune_score(logm) = total_loglikelihood(observations[tuning], adjusted_model.(models[tuning], logm))
    profile = profile_calibration(fit, bounds, train_score, tune_score)
    table = (; target, donor, role, training_weeks=length(training), tuning_weeks=length(tuning),
             dispersion, log_multiplier=logm, multiplier=exp(logm), at_bound,
             train_blind, train_calibrated, blind, calibrated, change=calibrated-blind)
    fit_pins = Dict(key => fit_record[key] for key in
        ("commit", "variant", "locations", "seed", "starts", "selected_fit", "start_diagnostics"))
    fit_pins["run_sha256"] = digest(joinpath(fitdir, "run.toml"))
    fit_pins["parameters_sha256"] = digest(joinpath(fitdir, "parameters.toml"))
    fit_pins["configuration_sha256"] = configuration.sha256
    return (; table, fit_pins, calibration_fit=fit, profile)
end

demography, training_csv, tuning_csv, weather_csv, saved_fits, output = ARGS
@assert !ispath(output)
started = now(UTC)
obs = fit_observations(RetainedObservationFiles(demography, training_csv, tuning_csv), "baseline", IDS;
                       tuning=true)
weather = Geo.read_weather(weather_csv)
inventory = TOML.parsefile(joinpath(ROOT, "data", "analysis-inputs.toml"))
folds = (("JP-47", "okinawa"), ("hhs1", "hhs1"))
records = map(folds) do (target, name)
    retained = Geo.retained_locations(target)
    donor = only(filter(id -> Geo.is_japan(id) == Geo.is_japan(target), retained))
    rows = filter(row -> row["location_id"] == target, obs.rows)
    weeks = [parse(Int, row["first_model_day"]):parse(Int, row["last_model_day"]) for row in rows]
    days = Geo.opening(target):Day(1):Date(last(rows)["week_end"])
    @assert last(days) <= last(TUNING_PERIOD)
    reference = Geo.weather_reference(weather, retained)
    row = pilot_predictor_row(target, days, weeks, weather, reference, 0, demography)
    @assert row.demography_sha256 == inventory["pilot_demography"]["sha256"][target]
    calibration_file = joinpath(ROOT, "configs", "frozen", "calibration-$name.toml")
    calibration = TOML.parsefile(calibration_file)
    @assert calibration["target"] == target && calibration["screen"] == "baseline"
    scores = map(("harmonic", "linear")) do model
        fitdir = joinpath(saved_fits, "hold-$name", model)
        config_path = joinpath(ROOT, "configs", "frozen", "$model-hold-$name.toml")
        score_target(rows, target, donor, (; row, reference), fitdir, config_path, calibration)
    end
    @assert [score.table.role for score in scores] == ["baseline", "comparison"]
    return (; scores, target, donor, demography_sha256=row.demography_sha256, calibration,
            calibration_sha256=digest(calibration_file))
end

mkpath(output)
tables = [merge(score.table, score.profile.result) for record in records for score in record.scores]
gaps = gap_summary.(records)
for (filename, rows) in (("profiles.csv", tables), ("gaps.csv", gaps))
    open(joinpath(output, filename), "w") do io
        csv(io, keys(first(rows))...)
        for row in rows
            csv(io, values(row)...)
        end
    end
end
open(joinpath(output, "grid.csv"), "w") do io
    csv(io, "target", "role", "log_multiplier", "calibration_drop", "tuning_score")
    for record in records, score in record.scores
        result = score.profile
        for (logm, drop, value) in zip(result.nodes, result.calibration_drops, result.tuning)
            csv(io, record.target, score.table.role, logm, drop, value)
        end
    end
end
run = Dict(
    "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
    "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
    "julia" => string(VERSION), "blas_threads" => BLAS.get_num_threads(), "synthetic" => false,
    "environment_sha256" => digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml")),
    "weather_sha256" => Geo.REGIONAL_SHA, obs.digests...,
    "started_at_utc" => started, "finished_at_utc" => now(UTC), "screen" => "baseline",
    "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
    "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
    "calibration_profile_drop" => PROFILE_DROP,
    "full_scan_nodes" => FULL_SCAN_NODES, "fine_scan_nodes" => FINE_SCAN_NODES,
    "profile_edge_tolerance" => PROFILE_EDGE_TOLERANCE,
    "profiles_sha256" => digest(joinpath(output, "profiles.csv")),
    "gaps_sha256" => digest(joinpath(output, "gaps.csv")),
    "grid_sha256" => digest(joinpath(output, "grid.csv")),
    "folds" => [Dict("target" => record.target, "donor" => record.donor,
                     "demography_sha256" => record.demography_sha256,
                     "calibration_configuration" => record.calibration,
                     "calibration_configuration_sha256" => record.calibration_sha256,
                     "roles" => [Dict("scores" => Dict(pairs(score.table)), "profile" => Dict(pairs(score.profile.result)), "fit" => score.fit_pins,
                                      "calibration_fit" => Dict(pairs(score.calibration_fit)))
                                 for score in record.scores]) for record in records],
)
open(io -> TOML.print(io, run; sorted=true), joinpath(output, "run.toml"), "w")
JULIA
```

</details>
