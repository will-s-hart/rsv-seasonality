#!/usr/bin/env julia
# Produce the outcome-free temporal predictions approved in owner decision O1.
include("pilot_blind_predictions.jl")

module O1CalendarRegression
include("pilot_calendar_regression.jl")
end

const O1_ROOT = joinpath(ROOT, "data", "pilots", "m5-blind")
const O1_RENEWAL_FITS = (
    (name="c1-step-1", variant="no_climate", floor=1.05, check="M7 C1"),
    (name="c1-step-2", variant="no_climate", floor=0.5, check="M7 C1"),
    (name="c2-b", variant="shared_harmonics", floor=0.5, check="M7 C2"),
    (name="c2-c", variant="constant", floor=0.5, check="M7 C2"),
    (name="c2-d", variant="annual_harmonics", floor=0.5, check="M7 C2"),
)

o1_training_dispersion(parameters) =
    (shape=parameters["japan_nb2_shape"], concentration=parameters["pcr_concentration"])

function o1_renewal_predictions(arm, directory, weeks, weather, reference, demography, demography_pins)
    (; fit_record, parameters) = read_pilot_tuning_fit(directory)
    fit_record["sensitivity"] == arm.check && fit_record["fold"] == "temporal" &&
        fit_record["variant"] == arm.variant && fit_record["reproduction_number_floor"] == arm.floor ||
        error("expected the approved temporal fit for $(arm.name)")
    fit_record["weather_sha256"] == Geo.REGIONAL_SHA &&
        vec(reference.centre) ≈ fit_record["weather_mean"] && vec(reference.scale) ≈ fit_record["weather_sd"] ||
        error("the fit weather release or scaling differs for $(arm.name)")

    source = Dict("training_run_sha256" => digest(joinpath(directory, "run.toml")),
                  "training_parameters_sha256" => digest(joinpath(directory, "parameters.toml")),
                  "variant" => arm.variant, "reproduction_number_floor" => arm.floor,
                  "seed" => fit_record["seed"], "starts" => fit_record["starts"],
                  "selected_fit" => Dict(key => fit_record["selected_fit"][key]
                                         for key in ("converged", "gradient_maximum", "objective")))
    fit_record["selected_fit"]["converged"] || return (; lines=nothing, source)
    check_blind_fit_conventions(fit_record, IDS)
    lines = String[]
    for id in IDS
        location_weeks = filter(week -> week.id == id, weeks)
        rows = blind_distribution_rows("none", id, id, location_weeks, weather, reference, demography,
                                       fit_record, parameters, demography_pins)
        append!(lines, getproperty.(rows, :line))
    end
    return (; lines, source)
end

function o1_regression_predictions(directory, weeks, training_pin)
    path = joinpath(directory, "run.toml")
    fit = TOML.parsefile(path)
    fit["variant"] == "calendar_regression" && fit["screen"] == "baseline" &&
        fit["training_observations_sha256"] == training_pin &&
        fit["training_bounds"] == string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]) ||
        error("expected the approved C2(a) regression")
    country_fits = fit["fits"]
    selected = Dict(country => Dict(key => values[key] for key in
                                    ("gradient_maximum", "raw_gradient_maximum", "objective"))
                    for (country, values) in country_fits)
    source = Dict("training_run_sha256" => digest(path), "variant" => fit["variant"],
                  "seed" => fit["seed"], "starts_per_country" => fit["starts_per_country"],
                  "selected_fits" => selected)
    all(max(diagnostic["gradient_maximum"], diagnostic["raw_gradient_maximum"]) <=
            O1CalendarRegression.CALENDAR_GRADIENT_LIMIT for diagnostic in values(selected)) ||
        return (; lines=nothing, source)

    lines = map(weeks) do week
        japan = Geo.is_japan(week.id)
        country = country_fits[japan ? "japan" : "us"]
        predictor = dot(country["coefficients"][week.id], O1CalendarRegression.calendar_basis(week.start))
        dispersion = country["dispersion"]
        fields = if japan
            law = NB2(exp(predictor + log(week.denominator)), dispersion)
            ("nb2", law.mu, law.phi, "", "")
        else
            law = BetaBinomialPositivity(logistic(predictor), dispersion)
            ("beta_binomial", "", "", law.p, law.concentration)
        end
        return join(("none", week.id, week.start, week.stop, fields...), ',')
    end
    return (; lines, source)
end

function o1_write_distributions(path, lines, dispersion)
    open(path, "w") do io
        println(io, PREDICTION_DISTRIBUTIONS_HEADER)
        for line in lines
            if dispersion === nothing
                println(io, line)
            else
                fields = String.(split(line, ','))
                if fields[5] == "nb2"
                    fields[7] = string(dispersion.shape)
                else
                    fields[9] = string(dispersion.concentration)
                end
                println(io, join(fields, ','))
            end
        end
    end
end

o1_week_key(line) = Tuple(split(line, ','; limit=5)[1:4])

function run_o1_predictions(demography, weather_path, exposure_path, c1, regression, renewal, constant, output)
    ispath(output) && throw(ArgumentError("choose a new O1 prediction output directory"))
    inventory = TOML.parsefile(joinpath(ROOT, "data", "analysis-inputs.toml"))
    exposure_pin = inventory["pilot_prediction_exposure"]["sha256"]["none"]
    demography_pins = inventory["pilot_demography"]["sha256"]
    started = now(UTC)
    weeks = blind_prediction_weeks(read_prediction_pinned(exposure_path, exposure_pin), IDS)
    weather = Geo.read_weather(weather_path)
    reference = Geo.weather_reference(weather, IDS)

    m5_fits = (harmonic=TOML.parsefile(joinpath(O1_ROOT, "fits", "temporal", "harmonic", "parameters.toml")),
               linear=read_pilot_tuning_fit(joinpath(O1_ROOT, "fits", "temporal", "linear")))
    settings = (own=nothing, common_harmonic=o1_training_dispersion(m5_fits.harmonic),
                common_linear=o1_training_dispersion(m5_fits.linear.parameters))
    linear_distributions = joinpath(O1_ROOT, "predictions", "temporal", "linear", "distributions.csv")
    linear_keys = o1_week_key.(readlines(linear_distributions)[2:end])
    length(linear_keys) == length(weeks) == 414 || error("O1 requires M5's 414 native weeks")
    training_pin = m5_fits.linear.fit_record["training_observations_sha256"]
    fit_directories = (joinpath(c1, "harmonic-1.05"), joinpath(c1, "harmonic-0.5"), joinpath(renewal, "b"),
                       constant, joinpath(renewal, "d"))
    renewals = map(O1_RENEWAL_FITS, fit_directories) do arm, directory
        arm.name => o1_renewal_predictions(arm, directory, weeks, weather, reference, demography, demography_pins)
    end
    arms = (renewals..., "c2-a" => o1_regression_predictions(regression, weeks, training_pin))
    record = Dict{String,Any}(
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`), "julia" => string(VERSION),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
        "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        "owner_decision" => "O1", "post_hoc" => true, "synthetic" => false,
        "target" => "none", "role" => "baseline", "screen" => "baseline",
        "started_at_utc" => started,
        "training_bounds" => string.([first(Geo.REFERENCE), last(Geo.REFERENCE)]),
        "evaluation_bounds" => string.([first(PILOT_EVALUATION_PERIOD), last(PILOT_EVALUATION_PERIOD)]),
        "weekly_sha256" => inventory["unresolved"]["climate"]["weekly_panel_sha256"],
        "prediction_exposure_sha256" => exposure_pin, "demography_sha256" => demography_pins,
        "weather_sha256" => Geo.REGIONAL_SHA, "training_observations_sha256" => training_pin,
        "m5_linear_distributions_sha256" => digest(linear_distributions), "evaluation_weeks" => length(linear_keys),
    )
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do scratch
        result = mkdir(joinpath(scratch, "o1-predictions"))
        statuses = Dict{String,Any}()
        for (arm, (; lines, source)) in arms
            statuses[arm] = merge(source, Dict("status" => isnothing(lines) ? "not run" : "predicted"))
            isnothing(lines) && continue
            o1_week_key.(lines) == linear_keys || error("$arm and M5 linear have different native weeks")
            for (setting, dispersion) in pairs(settings)
                directory = mkpath(joinpath(result, arm, string(setting)))
                path = joinpath(directory, "distributions.csv")
                o1_write_distributions(path, lines, dispersion)
                pin = digest(path)
                producer = merge(record, source, Dict(
                    "arm" => arm, "dispersion_setting" => string(setting),
                    "prediction_sha256" => pin, "evaluation_score_inputs_sha256" => pin,
                    "finished_at_utc" => now(UTC),
                ))
                open(io -> TOML.print(io, producer; sorted=true), joinpath(directory, "run.toml"), "w")
            end
        end
        record["arms"] = statuses
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
    return destination
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 8 || error("usage: pilot_o1_predictions.jl DEMOGRAPHY WEATHER EXPOSURE " *
                               "C1_TEMPORAL C2_REGRESSION C2_RENEWAL C2_CONSTANT NEW_OUTPUT")
    run_o1_predictions(ARGS...)
end
