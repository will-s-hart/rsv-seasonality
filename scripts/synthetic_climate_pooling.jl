#!/usr/bin/env julia
# Run from the repository root with Julia --project=. and an optional integer seed.
# The retrospective experiment uses synthetic weather and observations throughout.
include("synthetic_two_country.jl")

const READOUT_GRID = [-0.25, -0.125, 0.0, 0.125, 0.25]
const COUNTRIES = (:japan, :us)
const TRAIN_DAYS = model_day(TRAIN_START):model_day(TRAIN_END)

function synthetic_features(rng)
    draws = [synthetic_weather(rng, location) for location in LOCATIONS]
    weather = [permutedims(hcat(w.temperature, w.humidity)) for w in draws]
    reference = reduce(hcat, (w[:, TRAIN_DAYS] for w in weather))
    n = size(reference, 2)
    centre = sum(reference; dims=2) ./ n
    scale = sqrt.(sum(abs2, reference .- centre; dims=2) ./ n)
    standardise(w) = (w .- centre) ./ scale
    ref = standardise(reference)
    # Fix the two hidden directions for this conditional readout experiment.
    # With q = T on the standardised scale these features coincide exactly.
    return map(weather) do w
        z = standardise(w)
        temperature = climate_response([1 0 0 1], z, ref)
        joint = climate_response([0.5 0.5 0 1], z, ref)
        (; temperature, joint)
    end
end

readout(f, a, b) = a .* f.temperature .+ b .* f.joint
true_weights(country) = (-0.125, country == :japan ? 0.125 : -0.125)

function pooling_inputs(location, response)
    return LocationInputs(location, response, demography(location), initial_state(location),
                          location.country == :us ? other_tests(location) : Float64[])
end

function complete_weeks(country, start_date, end_date)
    return findall(WEEKS[country]) do days
        start_date <= DATES[first(days)] && DATES[last(days)] <= end_date
    end
end

function score_readout(panel, country, a, b, start_date, end_date)
    selected = complete_weeks(country, start_date, end_date)
    score = 0.0
    count = 0
    for row in panel
        row.location.country == country || continue
        inputs = pooling_inputs(row.location, readout(row.features, a, b))
        models = weekly_models(inputs; truth_parameters(row.location)...)
        score += total_loglikelihood(view(row.data, selected), view(models, selected))
        count += length(selected)
    end
    return (; score, count)
end

# The joint log likelihood is additive across countries. Profile the second
# coefficient separately within each row when only the first is shared.
function pooling_maxima(japan, us)
    shared = argmax(japan .+ us)
    a = argmax(vec(maximum(japan; dims=2) .+ maximum(us; dims=2)))
    mixed_jp = CartesianIndex(a, argmax(view(japan, a, :)))
    mixed_us = CartesianIndex(a, argmax(view(us, a, :)))
    return (; shared=(shared, shared), mixed=(mixed_jp, mixed_us),
            separate=(argmax(japan), argmax(us)))
end

function synthetic_pooling_panel(seed)
    rng = Xoshiro(seed)
    features = synthetic_features(rng)
    return map(LOCATIONS, features) do location, f
        truth = readout(f, true_weights(location.country)...)
        data = simulate_data(rng, pooling_inputs(location, truth))
        (; location, features=f, truth, data)
    end
end

function fit_synthetic_pooling(seed; results_root=joinpath(dirname(@__DIR__), "results"))
    panel = synthetic_pooling_panel(seed)
    scores = map(COUNTRIES) do country
        [score_readout(panel, country, a, b, TRAIN_START, TRAIN_END).score
         for a in READOUT_GRID, b in READOUT_GRID]
    end
    fits = pooling_maxima(scores...)
    rows = []
    for (fit, indices) in pairs(fits), (k, country) in enumerate(COUNTRIES)
        index = indices[k]
        a, b = READOUT_GRID[index[1]], READOUT_GRID[index[2]]
        tuning = score_readout(panel, country, a, b, Date(2017, 1, 1), Date(2017, 12, 31))
        tune_days = model_day(Date(2017, 1, 1)):model_day(Date(2017, 12, 31))
        errors = [readout(row.features, a, b)[tune_days] .- row.truth[tune_days]
                  for row in panel if row.location.country == country]
        rmse = sqrt(sum(e -> sum(abs2, e), errors) / sum(length, errors))
        push!(rows, (fit, country, true_weights(country)..., a, b, scores[k][index],
                     tuning.score, tuning.count, rmse))
    end
    output = joinpath(results_root, "synthetic-climate-pooling", "seed-$seed")
    mkpath(output)
    write_csv(joinpath(output, "fits.csv"),
              ["fit", "country", "true_temperature_weight", "true_joint_weight",
               "fitted_temperature_weight", "fitted_joint_weight", "training_loglikelihood",
               "tuning_loglikelihood", "tuning_location_weeks", "tuning_daily_response_rmse"], rows)
    grid_rows = ((country, a, b, scores[k][i, j]) for (k, country) in enumerate(COUNTRIES)
                 for (i, a) in enumerate(READOUT_GRID) for (j, b) in enumerate(READOUT_GRID))
    write_csv(joinpath(output, "training_grid.csv"),
              ["country", "temperature_weight", "joint_weight", "training_loglikelihood"], grid_rows)
    open(joinpath(output, "run.toml"), "w") do io
        println(io, "script = \"scripts/synthetic_climate_pooling.jl\"")
        println(io, "synthetic = true")
        println(io, "commit = \"$(git_commit())\"")
        println(io, "tracked_changes = $(git_dirty())")
        println(io, "julia = \"$(VERSION)\"")
        println(io, "seed = $seed")
        println(io, "readout_grid = $READOUT_GRID")
        println(io, "training_years = [2013, 2014, 2015, 2016]")
        println(io, "tuning_year = 2017")
    end
    return output
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) <= 1 || error("usage: synthetic_climate_pooling.jl [integer-seed]")
    println("wrote ", fit_synthetic_pooling(isempty(ARGS) ? 20261202 : parse(Int, only(ARGS))))
end
