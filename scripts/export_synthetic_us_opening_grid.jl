#!/usr/bin/env julia
# Export synthetic candidate trajectories over the opening grid.
length(ARGS) >= 4 || error("usage: export_synthetic_us_opening_grid.jl READOUT_CHECKOUT OPENING_CHECKOUT OUTPUT INTERCEPT_POINTS [--full-readout] [seed ...]")
const GRID_READOUT_CHECKOUT = abspath(ARGS[1])
const GRID_OPENING_CHECKOUT = abspath(ARGS[2])
include(joinpath(GRID_READOUT_CHECKOUT, "scripts", "synthetic_us_readout_profile.jl"))

module OpeningGridInputs
    include(joinpath(Main.GRID_OPENING_CHECKOUT, "scripts", "synthetic_opening_nuisance_profile.jl"))
end
const OpeningGrid = OpeningGridInputs
const GRID_RULES = ("reference", "native_fit")
const GRID_WEIGHT_PAIRS = ((-0.125, -0.125), (-0.25, 0.0), (0.0, -0.25))

function grid_trajectories(row, pair, selected, tuning_days, intercepts)
    response = readout(row.features, pair...)
    inputs = pooling_inputs(row.location, response)
    error = sqrt(sum(abs2, response[tuning_days] .- row.truth[tuning_days]) / length(tuning_days))
    return (begin
        mean = OpeningGrid.profile_means(row.location, window, state.initial, intercept, TRUE_CLIMATE_SCALE)
        probability = conditional_test_positivity.(mean, inputs.other_tests[selected])
        (row.location.id, pair..., rule, state.susceptible, state.prehistory, intercept, error, probability...)
    end for (rule, window, states) in windows_and_states(inputs, selected)
             for state in states for intercept in intercepts)
end

function windows_and_states(inputs, selected)
    weeks = WEEKS[:us]
    return map(GRID_RULES) do rule
        start = rule == "reference" ? 1 : first(first(weeks))
        (rule, OpeningGrid.simulation_window(inputs, start, weeks[selected]), OpeningGrid.state_options(inputs, start, rule))
    end
end

function export_opening_grid(output, seed, intercepts, full_readout)
    panel = filter(row -> row.location.country == :us, synthetic_pooling_panel(seed))
    training = complete_weeks(:us, TRAIN_START, TRAIN_END)
    weight_pairs = if full_readout
        design = us_readout_design(panel, training)
        [(candidate.a, candidate.b) for candidate in us_profile_candidates(design.direction)]
    else
        collect(GRID_WEIGHT_PAIRS)
    end
    tuning = complete_weeks(:us, Date(2017, 1, 1), Date(2017, 12, 31))
    selected = vcat(training, tuning)
    tuning_days = model_day(Date(2017, 1, 1)):model_day(Date(2017, 12, 31))
    output = joinpath(output, string(seed))
    mkpath(output)
    dates = [(DATES[first(WEEKS[:us][w])], DATES[last(WEEKS[:us][w])]) for w in selected]
    write_csv(joinpath(output, "weeks.csv"), ["location", "split", "week_start", "week_end", "positives", "tests"],
              ((row.location.id, i <= length(training) ? "train" : "tune", dates[i]...,
                row.data[w].positives, row.data[w].denominator.tests) for row in panel for (i, w) in enumerate(selected)))
    fields = ["location", "temperature_weight", "joint_weight", "opening_rule", "susceptible_fraction",
              "prehistory_daily_fraction", "intercept", "tuning_daily_rmse", (string.(first.(dates)))...]
    trajectories = (trajectory for row in panel for pair in weight_pairs
                    for trajectory in grid_trajectories(row, pair, selected, tuning_days, intercepts))
    write_csv(joinpath(output, "grid.csv"), fields, trajectories)
    println("completed ", seed)
    return weight_pairs
end

function export_opening_grid_main(args)
    points = parse(Int, args[4])
    points >= 2 || error("the intercept grid needs at least two points")
    intercepts = range(first(OpeningGrid.INTERCEPT_GRID), last(OpeningGrid.INTERCEPT_GRID); length=points)
    full_readout = "--full-readout" in args[5:end]
    seed_args = filter(!=("--full-readout"), args[5:end])
    seeds = isempty(seed_args) ? collect(20261202:20261213) : unique(parse.(Int, seed_args))
    weight_pairs = Vector{Vector{Tuple{Float64,Float64}}}(undef, length(seeds))
    Threads.@threads for index in eachindex(seeds)
        weight_pairs[index] = export_opening_grid(args[3], seeds[index], intercepts, full_readout)
    end
    run = Dict("synthetic" => true, "julia" => string(VERSION), "seeds" => seeds,
               "intercept_grid" => collect(intercepts),
               "readout_commit" => readchomp(`git -C $GRID_READOUT_CHECKOUT rev-parse HEAD`),
               "opening_fit_commit" => readchomp(`git -C $GRID_OPENING_CHECKOUT rev-parse HEAD`))
    if full_readout
        run["seed_weight_pairs"] = Dict(string(seed) => collect.(pairs) for (seed, pairs) in zip(seeds, weight_pairs))
    end
    open(io -> TOML.print(io, run; sorted=true), joinpath(args[3], "run.toml"), "w")
end

if abspath(PROGRAM_FILE) == @__FILE__
    export_opening_grid_main(ARGS)
end
