#!/usr/bin/env julia
# D13 rainfall comparison and its M7 lower-floor follow-up on 2013–2017 weeks.
include("pilot_tuning_score.jl")

const RAINFALL_ARMS = (harmonic=(), temperature_humidity=(1, 2), precipitation=(3,), all_weather=(1, 2, 3))
const RAINFALL_WEATHER_TERMS = ("temperature_c", "specific_humidity_g_kg", "log1p_precipitation_mm")
const RAINFALL_TEMPORAL_FITS = joinpath(ROOT, "data", "pilots", "m5-blind", "fits", "temporal")
const RAINFALL_HARMONIC_FIT = joinpath(RAINFALL_TEMPORAL_FITS, "harmonic")

function read_pilot_precipitation(path)
    series = Dict(id => Dict{Date,Float64}() for id in IDS)
    bytes = read(path)
    stream = IOBuffer(bytes)
    readline(stream) == "location_id,date,precipitation_mm" ||
        throw(ArgumentError("expected location_id,date,precipitation_mm"))
    for line in eachline(stream)
        id, date, mm = split(line, ',')
        day, value = Date(date), parse(Float64, mm)
        haskey(series, id) && Geo.opening(id) <= day <= last(TUNING_PERIOD) ||
            throw(ArgumentError("unexpected precipitation location or date: $id $day"))
        isfinite(value) && value >= 0 ||
            throw(ArgumentError("invalid precipitation in millimetres: $id $day"))
        haskey(series[id], day) && throw(ArgumentError("duplicate precipitation: $id $day"))
        series[id][day] = log1p(value)
    end
    for id in IDS, day in Geo.opening(id):Day(1):last(TUNING_PERIOD)
        haskey(series[id], day) || throw(ArgumentError("missing precipitation: $id $day"))
    end
    return series, bytes2hex(sha256(bytes))
end

function precipitation_reference(series)
    values = [series[id][day] for id in IDS for day in Geo.REFERENCE]
    centre, scale = mean(values), std(values; corrected=false)
    scale > 0 || throw(ArgumentError("precipitation has zero variance in the training period"))
    return (; centre, scale)
end

function rainfall_arm_panel(panel, terms, rain, ref)
    harmonics = training_fit_panel(panel, "no_climate")
    nlocal = 4length(panel)
    return map(harmonics) do row
        weather = row.standardised_weather
        if 3 in terms
            log_rain = [(rain[row.id][day] - ref.centre) / ref.scale for day in row.days]
            weather = vcat(weather, permutedims(log_rain))
        end
        features = vcat(row.features, weather[Int[terms...], :])
        return (; row..., features, weights=vcat(row.weights, nlocal .+ Int[1:length(terms)...]))
    end
end

function rainfall_harmonic_start(panel, inputs, reproduction_number_floor)
    (; parameters, fit_record) = read_pilot_tuning_fit(RAINFALL_HARMONIC_FIT)
    check_tuning_training_input(fit_record, inputs.digests)
    all(row -> row.demography_sha256 == fit_record["demography_sha256"][row.id], panel) ||
        throw(ArgumentError("harmonic warm start requires the original pilot demography"))
    z = copy(parameters["weights"])
    lower = training_local_lower_bounds(reproduction_number_floor)
    for row in panel
        p = parameters["locations"][row.id]
        history = p["daily_prehistory_fraction"]
        opening = p["opening_susceptible_fraction"] / (1 - history * mean_delay(MODEL.recovery))
        append!(z, encode_local([p["log_intercept"], opening, log(history), log(p["reporting_scale"])], lower))
    end
    push!(z, unbound(log(parameters["japan_nb2_shape"]), log.(JAPAN_SHAPE_BOUNDS)...))
    push!(z, unbound(log(parameters["pcr_concentration"]), log.(KAPPA_BOUNDS)...))
    return z
end

function rainfall_nested_start(z, from_terms, to_terms, nlocal)
    from_weights = Dict(term => z[nlocal+i] for (i, term) in enumerate(from_terms))
    weights = [get(from_weights, term, zero(eltype(z))) for term in to_terms]
    return vcat(z[1:nlocal], weights, z[nlocal+length(from_terms)+1:end])
end

function fit_rainfall_arm(panel, arm, rain, ref, output, record, warm_starts, reproduction_number_floor)
    started_at = now(UTC)
    terms = RAINFALL_ARMS[arm]
    nlocal = 4length(panel)
    fit_panel = rainfall_arm_panel(panel, terms, rain, ref)
    nweights = nlocal + length(terms)
    configuration = record["run_configuration"]
    starts, seed = configuration["starts"], configuration["seed"]
    initial = training_starts(fit_panel, nweights, true, true; starts, seed, reproduction_number_floor)
    for (from, z) in pairs(warm_starts)
        from_terms = from === :pinned_harmonic ? () : RAINFALL_ARMS[from]
        push!(initial, rainfall_nested_start(z, from_terms, terms, nlocal))
    end
    decode = training_decoder(nweights, length(panel), true, true; reproduction_number_floor)
    objective(z) = training_objective(fit_panel, decode(z), true)
    fit, runs = fit_model(objective, decode, initial; iterations=configuration["maximum_iterations"])
    minimum(objective, initial) >= -fit.score - 1e-6 || error("lost a feasible starting fit in $arm")

    directory = mkdir(joinpath(output, string(arm)))
    arm_record = merge(record, Dict(
        "variant" => string(arm), "training_only" => true,
        "weather_terms" => [RAINFALL_WEATHER_TERMS[i] for i in terms],
        "started_at_utc" => started_at, "finished_at_utc" => now(UTC),
        "seeded_starts" => starts, "warm_start_sources" => string.(collect(keys(warm_starts))),
    ))
    score = write_training_fit(directory, fit_panel, fit, runs, arm_record; reproduction_number_floor)
    println(arm, " training log likelihood = ", score, ", maximum gradient = ", fit.gradient_maximum)
    flush(stdout)
    return fit.z
end

function rainfall_comparison_scores(panel, rain, ref, output; dispersion=nothing, suffix="")
    arms = keys(RAINFALL_ARMS)
    scores = map(arms) do arm
        directory = joinpath(output, string(arm))
        record = TOML.parsefile(joinpath(directory, "run.toml"))
        parameters = TOML.parsefile(joinpath(directory, "parameters.toml"))
        scored = tuning_score_rows(rainfall_arm_panel(panel, RAINFALL_ARMS[arm], rain, ref),
                                   parameters, record; dispersion)
        if isnothing(dispersion)
            isapprox(sum(row.training_log_likelihood for row in scored), record["selected_fit"]["log_likelihood"];
                     atol=1e-6, rtol=0) || error("training scores disagree for $arm")
        end
        all(row -> length(row.tuning) == 52, scored) || error("expected 52 tuning weeks for $arm")
        return scored
    end
    weeks_key(week) = (week.location_id, week.week_start, week.week_end)
    keys_by_arm = [[weeks_key(week) for row in arm for week in row.tuning] for arm in scores]
    all(==(first(keys_by_arm)), keys_by_arm) || error("comparison requires identical native weeks")
    open(joinpath(output, "locations$suffix.csv"), "w") do totals
        open(joinpath(output, "weeks$suffix.csv"), "w") do weeks
            csv(totals, "arm", "location_id", "training_weeks", "training_log_likelihood", "tuning_weeks", "tuning_log_score")
            csv(weeks, "arm", "location_id", "week_start", "week_end", "log_score")
            for (arm, arm_scores) in zip(arms, scores), row in arm_scores
                csv(totals, arm, row.location_id, row.training_weeks, row.training_log_likelihood,
                    length(row.tuning), sum(week -> week.log_score, row.tuning))
                for week in row.tuning
                    csv(weeks, arm, weeks_key(week)..., week.log_score)
                end
            end
        end
    end
    open(joinpath(output, "paired_gains$suffix.csv"), "w") do io
        csv(io, "location_id", "tuning_weeks", "add_precipitation", "add_temperature_humidity")
        for (tq, rain_only, both) in zip(scores[2:end]...)
            gain(base) = sum(a.log_score - b.log_score for (a, b) in zip(both.tuning, base.tuning))
            csv(io, both.location_id, length(both.tuning), gain(tq), gain(rain_only))
        end
    end
    return nothing
end

function run_rainfall_comparison(config_path, files, weather_path, precipitation_path, output)
    ispath(output) && throw(ArgumentError("choose a new output directory"))
    started_at = now(UTC)
    config = read_pilot_run_config(config_path, (seed=Int, starts=Int, maximum_iterations=Int);
                                   optional=(reproduction_number_floor=Real, common_dispersion=Bool))
    config.config["seed"] >= 0 && config.config["starts"] >= 8 && config.config["maximum_iterations"] > 0 ||
        throw(ArgumentError("D13 expects a nonnegative seed, at least eight seeded starts and positive iterations"))
    HISTORY_MAX == 0.02 || throw(ArgumentError("D13 uses the default 0.02 prehistory ceiling"))

    reproduction_number_floor = get(config.config, "reproduction_number_floor", DEFAULT_REPRODUCTION_NUMBER_FLOOR)

    rain, rain_digest = read_pilot_precipitation(precipitation_path)
    ref = precipitation_reference(rain)
    weather = Geo.read_weather(weather_path)
    inputs = fit_observations(files, "baseline", IDS)
    panel, weather_ref = build_pilot_panel(inputs, weather, 0, IDS)
    pinned = rainfall_harmonic_start(panel, inputs, reproduction_number_floor)
    record = Dict(
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`), "julia" => string(VERSION),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
        "environment_sha256" => digest(joinpath(ROOT, "environments", "pilot-profile", "Manifest.toml")),
        "run_configuration" => config.config, "run_configuration_sha256" => config.sha256,
        "synthetic" => false, inputs.digests..., "locations" => collect(IDS),
        "demography_sha256" => Dict(row.id => row.demography_sha256 for row in panel),
        "weather_sha256" => Geo.REGIONAL_SHA, "precipitation_sha256" => rain_digest,
        "weather_terms_reference" => collect(RAINFALL_WEATHER_TERMS),
        "weather_mean" => [vec(weather_ref.centre); ref.centre], "weather_sd" => [vec(weather_ref.scale); ref.scale],
        "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "tuning_bounds" => string.([first(TUNING_PERIOD), last(TUNING_PERIOD)]),
        "screen" => "baseline", "lag_days" => 0, "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial",
        "harmonic_origin" => string(SEASONAL_ORIGIN), "harmonic_period_days" => 365.25,
        "daily_waning" => WANING, "daily_importation_fraction" => IMPORTATION_FRACTION,
        "prehistory_days" => HISTORY_DAYS, "history_max" => HISTORY_MAX, "threads" => Threads.nthreads(),
        "gradient_tolerance" => 1e-4, "optimizer" => "L-BFGS, BFGS and Newton trust-region polish with ForwardDiff",
        "harmonic_start_run_sha256" => digest(joinpath(RAINFALL_HARMONIC_FIT, "run.toml")),
        "harmonic_start_parameters_sha256" => digest(joinpath(RAINFALL_HARMONIC_FIT, "parameters.toml")),
    )

    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "comparison"))
        fit(arm, starts) = fit_rainfall_arm(panel, arm, rain, ref, result, record, starts, reproduction_number_floor)
        harmonic = fit(:harmonic, (; pinned_harmonic=pinned))
        weather_task = Threads.@spawn fit(:temperature_humidity, (; harmonic))
        rain_task = Threads.@spawn fit(:precipitation, (; harmonic))
        temperature_humidity, precipitation = fetch(weather_task), fetch(rain_task)
        fit(:all_weather, (; temperature_humidity, precipitation))

        tuning_inputs = fit_observations(files, "baseline", IDS; tuning=true)
        check_tuning_training_input(record, tuning_inputs.digests)
        tuning, _ = build_pilot_panel(tuning_inputs, weather, 0, IDS; tuning=true, ref=weather_ref)
        all(row -> row.demography_sha256 == record["demography_sha256"][row.id], tuning) ||
            error("training and tuning demography disagree")
        println("Scoring the selected rainfall fits on matched 2017 weeks")
        flush(stdout)
        rainfall_comparison_scores(tuning, rain, ref, result)
        if get(config.config, "common_dispersion", false)
            anchors = Dict{String,Any}()
            for model in ("harmonic", "linear")
                directory = joinpath(RAINFALL_TEMPORAL_FITS, model)
                (; parameters) = read_pilot_tuning_fit(directory)
                dispersion = (shape=parameters["japan_nb2_shape"], concentration=parameters["pcr_concentration"])
                rainfall_comparison_scores(tuning, rain, ref, result; dispersion, suffix="-common-$model")
                anchors[model] = Dict("japan_nb2_shape" => dispersion.shape,
                                      "pcr_concentration" => dispersion.concentration,
                                      "parameters_sha256" => digest(joinpath(directory, "parameters.toml")))
            end
            record["common_dispersion"] = anchors
        end
        merge!(record, tuning_inputs.digests)
        record["started_at_utc"], record["finished_at_utc"] = started_at, now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
    return destination
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    length(ARGS) == 7 || error("usage: pilot_rainfall_comparison.jl CONFIG DEMOGRAPHY TRAINING_CSV TUNING_CSV WEATHER PRECIPITATION NEW_OUTPUT")
    config, demography, training, tuning, weather, rain, output = ARGS
    run_rainfall_comparison(config, RetainedObservationFiles(demography, training, tuning), weather, rain, output)
end
