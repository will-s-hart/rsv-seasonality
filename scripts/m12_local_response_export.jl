#!/usr/bin/env julia

module M12LocalResponseExport

using Dates, SHA, TOML
using RSVSeasonality: ClimateNetwork, LocationNetwork, climate_parameters, location_surface,
    compare_local_climate_responses, observation_draws, LOCAL_WEATHER_REFERENCES

include("read_m9_bundle.jl")
using .M9FittingInputs: read_weeks, read_coverage, read_demography, weekly_observation, _geographic_week
using .M9FittingInputs.M9BundleFormat: geography, read_table, FIRST_DAY, LAST_DAY, TERMINAL_DAY

const ROLES = ("calibration", "evaluation")
const WINDOW = ("2013-01-01", string(LAST_DAY))
const WEATHER_FIELDS = ("temperature_c", "specific_humidity_g_kg")
const COVERAGE_COLUMNS = split("location,country,year,reference_sd,half_width_sd,days,DJF,MAM,JJA,SON", ',')
const WEEKLY_COLUMNS = split("location_id,week_start,week_end,simulated_count,exposure,fitted_count", ',')
const SCORE_COLUMNS = split("location_id,training_weeks,log_likelihood", ',')
const WEATHER_INPUTS = ("locations.csv", "hhs_members.csv", "weather_daily.csv", "state_population_daily.csv")
const FIT_STATUSES = ("ok", "unusable", "error", "blocked")
const FIT_DEFAULTS = (; rainfall=false, japan_baseline_change=false, units=4, starts=8,
                      iterations=500, seed=20261209, immunity_days=nothing)

digest(path) = bytes2hex(open(sha256, path))
csv(io, row...) = println(io, join((coalesce(value, "") for value in row), ','))

# Record the model inputs shared by calibration draws with independently sampled counts.
function training_panel_sha256(daily_demography, calendar)
    rows = IOBuffer()
    csv(rows, "training_panel", 1)
    for site in sort(calendar; by=site -> site.id)
        csv(rows, "location", site.id, site.country_code)
        for key in sort!(collect(keys(site.weeks)))
            csv(rows, "week", key[2], key[3], site.weeks[key], site.exposures[key])
        end
        dates = FIRST_DAY[site.country_code]:TERMINAL_DAY
        for (date, (population, births)) in zip(dates, daily_demography(site))
            csv(rows, "demography", date, population, births)
        end
    end
    return bytes2hex(sha256(take!(rows)))
end

function fit_file(fit, name)
    path = joinpath(fit.directory, name)
    expected = get(get(fit.record, "series_sha256", Dict()), name, nothing)
    return isfile(path) && !isnothing(expected) && digest(path) == expected ? path : nothing
end

function batch_jobs(directory, configuration)
    path = joinpath(directory, "run.toml")
    batch_record = read(path, String)
    identity = TOML.parse(batch_record)["identity"]
    identity["data_kind"] == "synthetic" && identity["schema_version"] == 1 ||
        error("expected a version 1 synthetic simulation batch at $directory")
    plan = identity["plan"]
    role = plan["role"]
    role in ROLES || error("$directory: expected calibration or evaluation")
    config = only(filter(c -> c["name"] == configuration, plan["configuration"]))
    all(in(config["models"]), ("free", "varying")) ||
        error("$directory: $configuration must include both free and varying fits")
    smoothing(model) = Float64(config["smoothing"][model]) + 0.0 # Batch paths normalise signed zero.
    strengths = (; local_strength=smoothing("varying"), shared_strength=smoothing("free"))
    settings = (; strengths..., (key => get(config, string(key), default)
                  for (key, default) in pairs(FIT_DEFAULTS))...)
    jobs = map(plan["dataset"]) do dataset
        generating_scenario = dataset["scenario"]
        reporting = get(dataset, "reporting", "constant")
        draw = only(d for d in observation_draws(Symbol(generating_scenario), Symbol(role), dataset["index"])
                    if string(d.reporting) == reporting)
        id = draw.simulation_id
        scenario = reporting == "constant" ? generating_scenario : reporting
        fit_path(model, strength) = joinpath(directory, "fits", configuration, id, model, "free", string(strength))
        return (; directory, configuration, role, scenario, id, settings, panel=identity["resolved_panels"][id],
                shared_path=fit_path("free", settings.shared_strength),
                local_path=fit_path("varying", settings.local_strength))
    end
    return (; jobs, settings, hash=bytes2hex(sha256(batch_record)))
end

function read_weather(directory)
    path = joinpath(directory, "coverage.csv")
    record_path = joinpath(directory, "run.toml")
    record = TOML.parsefile(record_path)
    coverage_hash = digest(path)
    record["coverage_sha256"] == coverage_hash && record["primary_half_width_sd"] == 0.25 &&
        record["reference_pairs"] == [[i, i] for i in -1:1] ||
        error("$directory: expected the three primary reference-weather pairs")
    fields = haskey(record, "log1p_precipitation_mm") ?
             (WEATHER_FIELDS..., "log1p_precipitation_mm") : WEATHER_FIELDS
    references = map(fields) do field
        scale = record[field]
        isfinite(scale["mean"]) && isfinite(scale["sd"]) && scale["sd"] > 0 ||
            error("$directory: invalid weather scale")
        (; centre=scale["mean"], sd=scale["sd"])
    end
    years = Dict{Tuple{String,String,Int},Dict{Int,Bool}}()
    for row in read_table(path, COVERAGE_COLUMNS)
        parse(Float64, row["half_width_sd"]) == 0.25 || continue
        reference = parse(Int, row["reference_sd"])
        year = parse(Int, row["year"])
        reference in -1:1 && year in 2013:2017 || error("$path: unexpected reference or year")
        seasonal_days = [parse(Float64, row[season]) for season in ("DJF", "MAM", "JJA", "SON")]
        all(days -> isfinite(days) && days >= 0, seasonal_days) || error("$path: invalid equivalent days")
        by_year = get!(Dict{Int,Bool}, years, (row["location"], row["country"], reference))
        haskey(by_year, year) && error("$path: duplicate location, reference and year")
        by_year[year] = sum(seasonal_days) >= 7
    end
    support = Dict{Tuple{String,String,Int},Bool}()
    for (key, by_year) in years
        recurring = count(values(by_year))
        if recurring >= 3
            support[key] = true
        elseif recurring + (5 - length(by_year)) < 3
            support[key] = false
        end
    end
    return (; references, support, inputs=record["input_sha256"], coverage_hash, record_hash=digest(record_path))
end

function read_checkpoint(job, directory, model, strength)
    path = joinpath(directory, "run.toml")
    isfile(path) || return (; status="pending", ok=false)
    record = TOML.parsefile(path)
    for (key, expected) in (("data_kind", "synthetic"), ("simulation_id", job.id), ("role", job.role),
                           ("configuration", job.configuration), ("model", model),
                           ("direction", "free"), ("smoothing", strength))
        record[key] == expected || error("$path: wrong $key for the planned checkpoint")
    end
    status = record["status"]
    status in FIT_STATUSES || error("$path: unknown fit status $status")
    status == "ok" || return (; status, ok=false)
    Tuple(record["training_bounds"]) == WINDOW && record["rainfall"] == job.settings.rainfall &&
        record["change"] == job.settings.japan_baseline_change && record["units"] == job.settings.units ||
        error("$path: fit configuration does not match the plan")
    ok = isfinite(record["log_likelihood"])
    return (; status=ok ? status : "unusable", ok, record, directory)
end

function native_calendar(job, weather)
    pin_path = joinpath(job.directory, "inputs", job.id * ".toml")
    isfile(pin_path) || return nothing
    pin = TOML.parsefile(pin_path)
    pin["panel"] == job.panel || error("$pin_path: unexpected simulation panel")
    files = pin["input_sha256"]
    all(name -> files[name] == weather.inputs[name], WEATHER_INPUTS) ||
        error("$(job.id): reference weather was computed from different covariates")
    directory = joinpath(job.panel, job.id)
    path(name) = joinpath(directory, name)
    names = ("manifest.toml", "locations.csv", "hhs_members.csv", "weekly.csv", "coverage.csv")
    all(name -> isfile(path(name)), names) || return nothing
    manifest = TOML.parsefile(path("manifest.toml"))
    manifest["data_kind"] == "synthetic" && manifest["simulation_id"] == job.id &&
        manifest["schema_version"] == 1 || error("$(job.id): expected its version 1 synthetic bundle")
    all(name -> digest(path(name)) == files[name], names) ||
        error("$(job.id): native calendar inputs differ from the batch pin")

    g = geography(path("locations.csv"), path("hhs_members.csv"))
    availability = read_coverage(path("coverage.csv"), g.ids)
    ids = [id for (id, info) in zip(g.ids, availability) if info.status == "available" &&
           (!job.settings.rainfall || info.rainfall_missing_days == 0)]
    weeks = read_weeks(path("weekly.csv"), g.ids, g.countries)
    sites = map(ids) do id
        country_code = g.countries[id]
        week_key(week) = (id, week.start_date, week.end_date)
        training_weeks = filter(_geographic_week, weeks[id])
        observations = Dict(week_key(week) => (week.count, week.denominator)
                            for week in training_weeks if !ismissing(weekly_observation(country_code, week)))
        native_weeks = Dict(week_key(week) => haskey(observations, week_key(week)) for week in training_weeks)
        exposures = Dict(week_key(week) => week.denominator for week in training_weeks)
        return (; id, country_code, observations, weeks=native_weeks, exposures)
    end
    return (; sites, geography=g, demography_path=path("demography_daily.csv"),
            demography_pin=get(files, "demography_daily.csv", nothing))
end

function calibration_panel_sha256(calendar)
    (; sites, geography, demography_path, demography_pin) = calendar
    !isnothing(demography_pin) && isfile(demography_path) && digest(demography_path) == demography_pin ||
        return nothing
    daily = read_demography(demography_path, geography.ids, geography.countries)
    return training_panel_sha256(site -> daily[site.id], sites)
end

function paired_input(fit, calendar)
    observations = Dict(key => counts for site in calendar for (key, counts) in site.observations)
    expected_weeks = Dict(site.id => length(site.observations) for site in calendar)
    fit.record["locations"] == [site.id for site in calendar] || return nothing
    weekly_path = fit_file(fit, "weekly.csv")
    scores_path = fit_file(fit, "locations.csv")
    any(isnothing, (weekly_path, scores_path)) && return nothing
    by_id = Dict{String,Int}()
    seen = Set{Tuple{String,Date,Date}}()
    for row in read_table(weekly_path, WEEKLY_COLUMNS)
        id = row["location_id"]
        key = (id, Date(row["week_start"]), Date(row["week_end"]))
        haskey(observations, key) && key ∉ seen || return nothing
        counts = (tryparse(Int, row["simulated_count"]), tryparse(Int, row["exposure"]))
        counts == observations[key] || return nothing
        prediction = tryparse(Float64, row["fitted_count"])
        !isnothing(prediction) && isfinite(prediction) && prediction >= 0 || return nothing
        push!(seen, key)
        by_id[id] = get(by_id, id, 0) + 1
    end
    scores = Dict{String,Float64}()
    for row in read_table(scores_path, SCORE_COLUMNS)
        id = row["location_id"]
        count = tryparse(Int, row["training_weeks"])
        score = tryparse(Float64, row["log_likelihood"])
        haskey(expected_weeks, id) && !haskey(scores, id) || return nothing
        weeks = get(by_id, id, 0)
        weeks > 0 && weeks == expected_weeks[id] == count && !isnothing(score) && isfinite(score) ||
            continue
        scores[id] = score
    end
    return scores
end

function compare_job(job, weather)
    shared = read_checkpoint(job, job.shared_path, "free", job.settings.shared_strength)
    varying = read_checkpoint(job, job.local_path, "varying", job.settings.local_strength)
    fit_status = if shared.ok && varying.ok
        "incomplete_coverage"
    elseif shared.ok
        "local_unusable"
    elseif varying.ok
        "shared_unusable"
    else
        "both_unusable"
    end
    comparison = missing
    weather_status = job.role == "calibration" ? "calibration" : "local_unavailable"
    native = (shared.ok || varying.ok) ? native_calendar(job, weather) : nothing
    if job.role == "evaluation" && varying.ok && isnothing(native)
        weather_status = "calendar_unavailable"
    end
    if !isnothing(native)
        calendar = native.sites
        scores = missing
        if shared.ok && varying.ok
            shared_scores = paired_input(shared, calendar)
            local_scores = paired_input(varying, calendar)
            if !isnothing(shared_scores) && !isnothing(local_scores)
                # The batch writes exact summed log masses per location. Attach
                # them only where both files match the planned native weeks.
                paired_sites = filter(site -> haskey(local_scores, site.id) && haskey(shared_scores, site.id),
                                      calendar)
                scores = map(paired_sites) do site
                    rows = [(; key, observed) for (key, observed) in site.weeks]
                    weeks = length(site.observations)
                    (; site.id, site.country_code, rows, observed_weeks=weeks, paired_weeks=weeks,
                       complete_comparison=weeks > 0, unconstrained_log_mass=local_scores[site.id],
                       monotonic_log_mass=shared_scores[site.id])
                end
            end
        end
        flags = map(calendar) do site
            ntuple(i -> get(weather.support, (site.id, site.country_code, i - 2), missing), 3)
        end
        surveyed = all(site -> all(!ismissing, site), flags)
        planned = [(; site.id, site.country_code, site.weeks,
                   supported_weather=NamedTuple{LOCAL_WEATHER_REFERENCES}(coalesce.(support, false)))
                   for (site, support) in zip(calendar, flags)]
        assess_shape = job.role == "evaluation" && varying.ok && surveyed
        effects = assess_shape ? reference_effects(varying, weather, calendar) : missing
        comparison = compare_local_climate_responses(planned; scores, effects)
        ismissing(comparison.gain) || (fit_status = "ok")
        if assess_shape
            weather_status = if !any(c -> c.comparable, comparison.contrasts)
                "no_common_transition"
            elseif ismissing(comparison.shape_difference)
                "effect_unavailable"
            else
                "ok"
            end
        elseif job.role == "evaluation" && varying.ok
            weather_status = "weather_unavailable"
        end
    end
    panel_hash = job.role == "calibration" && fit_status == "ok" ? calibration_panel_sha256(native) : nothing
    return (; shared, varying, fit_status, comparison, weather_status, panel_hash)
end

function reference_effects(fit, weather, calendar)
    record = fit.record
    path = fit_file(fit, "parameters.toml")
    isnothing(path) && return missing
    parameters = TOML.parsefile(path)["locations"]
    network = LocationNetwork(ClimateNetwork(record["units"]; rainfall=record["rainfall"]))
    n = climate_parameters(network)
    scale = record["weather_scale"]
    length(scale) == length(weather.references) &&
        all(s -> isfinite(s["centre"]) && isfinite(s["sd"]) && s["sd"] > 0, scale) ||
        error("$path: invalid fitted weather scale")
    point(p) = [(reference.centre - fitted["centre"] + offset * reference.sd) / fitted["sd"]
                for (reference, fitted, offset) in zip(weather.references, scale, (p, p, 0))]
    points = point.(-1:1)
    effects = Dict()
    for site in calendar
        weights = get(get(parameters, site.id, Dict()), "weights", [])
        length(weights) >= n + 1 && all(isfinite, view(weights, 1:n+1)) || continue
        # Site weights begin with the network and its location input. A
        # possible final weight is a baseline step, outside the climate effect.
        curve = location_surface(network, view(weights, 1:n), weights[n+1])
        effects[site.id] = NamedTuple{LOCAL_WEATHER_REFERENCES}(Tuple(curve(x) for x in points))
    end
    return effects
end

function write_comparisons(output, jobs, weather)
    comparisons = Dict(role => IOBuffer() for role in ROLES)
    calibration_panels = Set{Union{Nothing,String}}()
    for io in values(comparisons)
        println(io, "scenario,simulation_id,fit_status,local_loglik,shared_loglik,supported_shape_difference")
    end
    open(joinpath(output, "fit_coverage.csv"), "w") do fits
        open(joinpath(output, "weather_contrasts.csv"), "w") do contrasts
            println(fits, "role,scenario,simulation_id,local_status,shared_status,country,locations,",
                          "native_weeks,eligible_weeks,paired_weeks,local_loglik,shared_loglik,gain")
            println(contrasts, "scenario,simulation_id,weather_status,from,to,location,log_multiplier_change,",
                               "locations_supporting_both,range_of_log_changes")
            for job in jobs
                (; shared, varying, fit_status, comparison, weather_status, panel_hash) = compare_job(job, weather)
                job.role == "calibration" && fit_status == "ok" && push!(calibration_panels, panel_hash)
                likelihoods = ismissing(comparison) ? (missing, missing) :
                              (comparison.local_loglik, comparison.shared_loglik)
                flag = weather_status == "ok" ? comparison.shape_difference : missing
                csv(comparisons[job.role], job.scenario, job.id, fit_status, likelihoods..., flag)
                for country in (:JP, :US)
                    details = if ismissing(comparison)
                        ntuple(_ -> missing, 7)
                    else
                        score = getproperty(comparison.countries, country)
                        (score.expected_locations, sum(c -> c.expected_weeks, values(score.coverage); init=0),
                         sum(c -> c.planned_observed_weeks, values(score.coverage); init=0),
                         score.paired_weeks, score.complete ? score.first_log_mass : missing,
                         score.complete ? score.second_log_mass : missing, score.complete ? score.gain : missing)
                    end
                    csv(fits, job.role, job.scenario, job.id, varying.status, shared.status, country, details...)
                end
                job.role == "calibration" && continue
                if weather_status in ("local_unavailable", "calendar_unavailable", "weather_unavailable")
                    csv(contrasts, job.scenario, job.id, weather_status, ntuple(_ -> missing, 6)...)
                    continue
                end
                for contrast in comparison.contrasts
                    (; from, to, ids, changes, difference) = contrast
                    if isempty(ids)
                        csv(contrasts, job.scenario, job.id, weather_status, from, to, missing, missing, 0, missing)
                    end
                    for (id, change) in zip(ids, changes)
                        csv(contrasts, job.scenario, job.id, weather_status, from, to, id, change, length(ids), difference)
                    end
                end
            end
        end
    end
    for role in ROLES
        write(joinpath(output, role * ".csv"), take!(comparisons[role]))
    end
    return length(calibration_panels) == 1 ? only(calibration_panels) : nothing
end

function export_responses(weather_path, configuration, output, directories)
    started = now(UTC)
    batches = [batch_jobs(abspath(dir), configuration) for dir in directories]
    settings = first(batches).settings
    all(batch -> batch.settings == settings, batches) ||
        error("fit settings differ among batches for $configuration")
    jobs = reduce(vcat, [batch.jobs for batch in batches])
    allunique(job.id for job in jobs) || error("batch outputs contain repeated simulation IDs")
    weather = read_weather(weather_path)
    length(weather.references) == 2 + settings.rainfall ||
        error("reference-weather coverage must use the configured weather inputs")
    output = abspath(output)
    ispath(output) && error("output already exists at $output")
    mktempdir(mkpath(dirname(output))) do directory
        panel_hash = write_comparisons(directory, jobs, weather)
        record = Dict("data_kind" => "synthetic", "configuration" => configuration,
            "batch_run_sha256" => [batch.hash for batch in batches],
            "fit_settings" => Dict(string(k) => v for (k, v) in pairs(settings) if !isnothing(v)),
            "calibration_sha256" => digest(joinpath(directory, "calibration.csv")),
            "weather_coverage_sha256" => weather.coverage_hash, "weather_run_sha256" => weather.record_hash,
            "commit" => readchomp(`git -C $(dirname(@__DIR__)) rev-parse HEAD`),
            "julia_version" => string(VERSION), "started_at_utc" => started, "finished_at_utc" => now(UTC))
        isnothing(panel_hash) || (record["training_panel_sha256"] = panel_hash)
        open(io -> TOML.print(io, record; sorted=true), joinpath(directory, "run.toml"), "w")
        mv(directory, output)
    end
end

end # module

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) >= 4 ||
        error("Usage: m12_local_response_export.jl WEATHER_COVERAGE CONFIGURATION OUTPUT BATCH_OUTPUT...")
    M12LocalResponseExport.export_responses(ARGS[1], ARGS[2], ARGS[3], ARGS[4:end])
end
