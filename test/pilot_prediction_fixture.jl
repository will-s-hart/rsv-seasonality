function write_prediction_fixture(directory)
    weather = Dict{String,Dict{Date,NTuple{2,Float64}}}()
    weather_path = joinpath(directory, "weather.csv")
    demography_pins = Dict()
    open(weather_path, "w") do weather_io
        println(weather_io, "location_id,date,temperature_c,specific_humidity_g_kg")
        for (j, id) in enumerate(IDS)
            days = Geo.opening(id):Day(1):last(PILOT_EVALUATION_PERIOD)
            weather[id] = Dict(day => (8 + j + sin(i / 50), 6 + cos(i / 60)) for (i, day) in enumerate(days))
            for day in days
                csv(weather_io, id, day, weather[id][day]...)
            end
            demo_path = joinpath(directory, "$id.csv")
            open(demo_path, "w") do io
                println(io, "date,population,births")
                for day in Geo.opening(id):Day(1):(last(PILOT_EVALUATION_PERIOD) + Day(1))
                    csv(io, day, 100_000 + 10_000j, 5)
                end
            end
            demography_pins[id] = digest(demo_path)
            country = Geo.is_japan(id) ? "jp" : "us"
            sidecar = Dict("output_sha256" => demography_pins[id])
            for kind in ("population", "births")
                sidecar[kind * "_sha256"] = digest(joinpath(ROOT, "data", "pilots", "demography", "$country-$kind.csv"))
            end
            open(io -> TOML.print(io, sidecar), demo_path * ".toml", "w")
        end
    end
    return (; weather, weather_path, demography_pins)
end

function prediction_fixture_fit(directory, variant, fixture; target="none")
    model = variant == "no_climate" ? "harmonic" : "linear"
    folder = Dict("none" => "temporal", "JP-01" => "hold-hokkaido", "JP-47" => "hold-okinawa",
                  "hhs1" => "hold-hhs1", "hhs5" => "hold-hhs5")[target]
    config_path = joinpath(ROOT, "configs", "m4", "$model-$folder.toml")
    config = TOML.parsefile(config_path)
    fit = mkdir(joinpath(directory, "$model-$folder"))
    run_path, parameters_path = joinpath.(fit, ("run.toml", "parameters.toml"))
    ids = Geo.retained_locations(target)
    reference = Geo.weather_reference(fixture.weather, ids)
    weights = variant == "no_climate" ? [0.2, -0.1, 0.04, -0.07] : [0.2, -0.1]
    locals = Dict(id => begin
        contrast = target == "none" ? 0 : findfirst(==(id), IDS)
        Dict("weights" => weights .* (1 + 0.05contrast), "log_intercept" => log(1.5 + 0.02contrast),
             "opening_susceptible_fraction" => 0.7 + 0.01contrast,
             "daily_prehistory_fraction" => 1e-4 * (1 + 0.1contrast),
             "reporting_scale" => 0.004 * (1 + 0.1contrast))
    end for id in ids)
    parameters = Dict("locations" => locals, "japan_nb2_shape" => 12.0, "pcr_concentration" => 75.0)
    record = merge(config, Dict(
        "training_only" => true, "synthetic" => true,
        "run_configuration_sha256" => digest(config_path),
        "training_bounds" => [string(first(Geo.REFERENCE)), string(last(Geo.REFERENCE))],
        "weather_sha256" => digest(fixture.weather_path), "demography_sha256" => Dict(id => fixture.demography_pins[id] for id in ids),
        "weather_mean" => vec(reference.centre), "weather_sd" => vec(reference.scale),
        "selected_fit" => Dict("converged" => true, "gradient_maximum" => 1e-6),
        "generation_mass" => MODEL.generation.mass, "recovery_mass" => MODEL.recovery.mass,
        "japan_delay_mass" => DELAYS.japan.mass, "us_delay_mass" => DELAYS.us.mass,
        "daily_waning" => WANING, "daily_importation_fraction" => IMPORTATION_FRACTION,
        "prehistory_days" => HISTORY_DAYS, "pcr_background" => "reported_tests",
    ))
    open(io -> TOML.print(io, record; sorted=true), run_path, "w")
    open(io -> TOML.print(io, parameters; sorted=true), parameters_path, "w")
    return (; config_path, fit, run_path, parameters_path, reference, record, parameters, weights)
end
