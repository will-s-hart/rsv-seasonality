#!/usr/bin/env julia
# Attribute the saved fixed-mixed country-profile gain on isolated training weeks.
include("pilot_tuning_score.jl")

const COUNTRY_GAIN_SEASONS = ("DJF", "MAM", "JJA", "SON")
const COUNTRY_GAIN_TOL = 1e-6

function country_endpoint_logmasses(row, parameters, record)
    prediction = fixed_fit_predictions(row, parameters, record)
    population_balance_error(prediction.trajectory, row.demo) < 1e-10 || error("Population balance failed")
    dispersion = (shape=parameters["japan_nb2_shape"], concentration=parameters["pcr_concentration"])
    return exact_training_mass.(row.observations, prediction.means, Ref(dispersion))
end

function country_weekly_gains(row, unrestricted, equality, record)
    split_mass = country_endpoint_logmasses(row, unrestricted, record)
    equal_mass = country_endpoint_logmasses(row, equality, record)
    return map(row.weeks, split_mass, equal_mass) do week, split, equal
        week_start, week_end = row.days[first(week)], row.days[last(week)]
        midpoint = week_start + Day(3)
        season = COUNTRY_GAIN_SEASONS[mod(month(midpoint), 12) ÷ 3 + 1]
        (; location_id=row.id, week_start, week_end, midpoint, season,
           unrestricted=split, equality=equal, gain=split - equal)
    end
end

function country_gain_summary(rows, location_id, season)
    gain = sum(row.gain for row in rows)
    return (; location_id, season, weeks=length(rows), improved_weeks=count(row -> row.gain > 0, rows),
            unrestricted=sum(row.unrestricted for row in rows), equality=sum(row.equality for row in rows),
            gain, gain_per_week=gain / length(rows))
end

function country_gain_endpoint(directory, fit, record, panel)
    filenames = ("run.toml", "parameters.toml", "locations.csv")
    run, params, locations = (read(joinpath(directory, fit, file), String) for file in filenames)
    fit_record = TOML.parse(run)
    parameters = TOML.parse(params)
    check_pilot_tuning_fit(directory, record, parameters)
    weights = parameters["weights"]
    difference = weights[3] - weights[2]
    fit_record["us_minus_japan"] == difference && iszero(difference) == (fit == "profile-3") ||
        error("Unexpected country coefficient difference for $fit")
    for row in panel
        parameters["locations"][row.id]["weights"] == weights[row.weights] ||
            error("Saved local weights disagree for $(row.id)")
    end
    rows = plain_csv(locations)
    scores = Dict(row["location_id"] => (weeks=parse(Int, row["training_weeks"]),
                                        likelihood=parse(Float64, row["log_likelihood"])) for row in rows)
    length(rows) == length(panel) && length(scores) == length(panel) &&
        all(scores[row.id].weeks == length(row.weeks) for row in panel) ||
        error("Saved $fit likelihoods must cover the same native training weeks")
    input_sha256 = Dict(file => bytes2hex(sha256(content))
                       for (file, content) in zip(filenames, (run, params, locations)))
    return (; parameters, scores, difference, input_sha256, selected_fit=fit_record["selected_fit"])
end

function run_country_weekly_gains(observations::RetainedObservationFiles, weather, directory, output)
    destination = abspath(output)
    ispath(destination) && throw(ArgumentError("choose a new output directory"))
    started_at = now(UTC)
    source_text = read(joinpath(directory, "run.toml"), String)
    source = TOML.parse(source_text)
    expected = (variant="fixed_mixed", lag_days=0, screen="baseline",
                locations=collect(IDS), japan_law="nb2_offset", pcr_law="beta_binomial")
    all(source[string(key)] == value for (key, value) in pairs(expected)) ||
        throw(ArgumentError("expected the four-location baseline fixed-mixed country profile"))
    inputs = fit_observations(observations, expected.screen, IDS)
    check_tuning_training_input(source, inputs.digests)
    raw, ref = build_pilot_panel(inputs, Geo.read_weather(weather), expected.lag_days, IDS)
    source["weather_sha256"] == Geo.REGIONAL_SHA &&
        all(source["demography_sha256"][row.id] == row.demography_sha256 for row in raw) &&
        vec(ref.centre) ≈ source["weather_mean"] && vec(ref.scale) ≈ source["weather_sd"] ||
        error("Profile and scorer use different weather or demography")
    panel = training_fit_panel(raw, expected.variant)
    split = country_gain_endpoint(directory, "unrestricted", source, panel)
    equal = country_gain_endpoint(directory, "profile-3", source, panel)

    weekly = map(panel) do row
        country_weekly_gains(row, split.parameters, equal.parameters, source)
    end
    seasonal = NamedTuple[]
    max_endpoint_error = 0.0
    max_gain_error = 0.0
    for (row, weeks) in zip(panel, weekly)
        all_weeks = country_gain_summary(weeks, row.id, "all")
        split_score, equal_score = split.scores[row.id].likelihood, equal.scores[row.id].likelihood
        max_endpoint_error = max(max_endpoint_error, abs(all_weeks.unrestricted - split_score),
                                 abs(all_weeks.equality - equal_score))
        max_gain_error = max(max_gain_error, abs(all_weeks.gain - (split_score - equal_score)))
        for season in COUNTRY_GAIN_SEASONS
            selected = filter(w -> w.season == season, weeks)
            isempty(selected) || push!(seasonal, country_gain_summary(selected, row.id, season))
        end
        push!(seasonal, all_weeks)
    end
    max_endpoint_error <= COUNTRY_GAIN_TOL && max_gain_error <= COUNTRY_GAIN_TOL ||
        error("Saved endpoints did not reproduce the location likelihoods and gains to $COUNTRY_GAIN_TOL")

    record = Dict(
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT --no-optional-locks status --porcelain --untracked-files=no`)),
        "julia" => string(VERSION), "script_sha256" => digest(@__FILE__),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "started_at_utc" => started_at, "synthetic" => false, "training_only" => true,
        "source_pr" => 550, "source_profile_sha256" => bytes2hex(sha256(source_text)), "source_profile" => source,
        "season_assignment" => "month of native week midpoint, pooled across 2013–2016",
        "season_months" => Dict("DJF" => [12, 1, 2], "MAM" => [3, 4, 5],
                                "JJA" => [6, 7, 8], "SON" => [9, 10, 11]),
        "location_log_likelihood_absolute_tolerance" => COUNTRY_GAIN_TOL,
        "maximum_location_endpoint_error" => max_endpoint_error, "maximum_location_gain_error" => max_gain_error,
        "endpoints" => Dict(name => Dict("input_sha256" => fit.input_sha256, "us_minus_japan" => fit.difference,
                                        "selected_fit" => fit.selected_fit)
                            for (name, fit) in (("unrestricted", split), ("profile-3", equal))),
    )
    return mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "weekly-gains"))
        for (filename, rows) in (("weekly_gains.csv", Iterators.flatten(weekly)), ("seasonal_gains.csv", seasonal))
            open(joinpath(result, filename), "w") do io
                csv(io, keys(first(rows))...)
                foreach(row -> csv(io, values(row)...), rows)
            end
        end
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    observations, args = fit_observation_args(ARGS)
    observations isa RetainedObservationFiles && length(args) == 3 ||
        throw(ArgumentError("usage: pilot_country_weekly_gains.jl --retained-observations DEMOGRAPHY TRAINING_CSV WEATHER COUNTRY_PROFILE NEW_OUTPUT"))
    run_country_weekly_gains(observations, args...)
end
