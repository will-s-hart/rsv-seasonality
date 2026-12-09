#!/usr/bin/env julia
# Draw conditional PCR outcomes for the opening-grid experiment at finite concentration.
include("synthetic_climate_pooling.jl")

function resample_opening_weeks(seed, concentration)
    isfinite(concentration) && concentration > 0 || error("Concentration must be finite and positive")
    panel = filter(row -> row.location.country == :us, synthetic_pooling_panel(seed))
    training = complete_weeks(:us, TRAIN_START, TRAIN_END)
    tuning = complete_weeks(:us, Date(2017, 1, 1), Date(2017, 12, 31))
    selected = vcat(training, tuning)
    rng = Xoshiro(seed + 1_000_000)
    rows = []
    for row in panel
        location = row.location
        inputs = pooling_inputs(location, row.truth)
        models = weekly_models(inputs; truth_parameters(location)...)
        for (index, week) in enumerate(selected)
            days = WEEKS[:us][week]
            trials = row.data[week].denominator.tests
            model = BetaBinomialPositivity(models[week].p, concentration)
            positives = sample_positives(rng, trials, model)
            push!(rows, (location.id, index <= length(training) ? "train" : "tune",
                         DATES[first(days)], DATES[last(days)], positives, trials))
        end
    end
    return rows
end

function resample_opening_weeks_main(args)
    length(args) == 3 || error("usage: resample_synthetic_pcr_opening_weeks.jl SEED CONCENTRATION NEW_WEEKS_CSV")
    seed, concentration = parse(Int, args[1]), parse(Float64, args[2])
    output = args[3]
    (ispath(output) || islink(output)) && error("Choose a new weeks CSV")
    rows = resample_opening_weeks(seed, concentration)
    fields = ["location", "split", "week_start", "week_end", "positives", "tests"]
    mktemp(dirname(abspath(output))) do temporary, stream
        close(stream)
        write_csv(temporary, fields, rows)
        mv(temporary, output)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    resample_opening_weeks_main(ARGS)
end
