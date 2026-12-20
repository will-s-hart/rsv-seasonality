#!/usr/bin/env julia
# Summarise paired synthetic runs. Keep log scores separate by location.
using TOML, Statistics

function timing_comparison(dir)
    record = TOML.parsefile(joinpath(dir, "run.toml"))
    record["synthetic"] || error("a known timing teacher is required")
    fits = record["fit_diagnostics"]
    model, teacher = record["variant"], record["teacher"]
    rows = map(readlines(joinpath(dir, "scores.csv"))[2:end]) do line
        timing, variant, id, n, train, early, k, tune, rmse, gradient = split(line, ',')
        variant == model && k == "52" || error("unexpected model or tuning count")
        (; timing, id, n, train=parse(Float64, train), early=parse(Float64, early),
           tune=parse(Float64, tune), rmse=parse(Float64, rmse), gradient=parse(Float64, gradient))
    end
    comparisons = map(("JP-01", "JP-47", "hhs1", "hhs5")) do location
        getrow(t) = only(r for r in rows if r.id == location && r.timing == t)
        b, w, r = getrow.(("baseline", "weather", "report"))
        b.n == w.n == r.n || error("mismatched training dates")
        qualified = max(b.gradient, w.gradient, r.gradient) <= record["gradient_tolerance"]
        (; teacher, model, location, draw=record["draw"], qualified,
           weather_gain=w.tune-b.tune, report_gain=r.tune-b.tune,
           difference=r.tune-w.tune, training_difference=r.train-w.train,
           opening_difference=r.early-w.early, weather_rmse=w.rmse, report_rmse=r.rmse)
    end
    return (; comparisons, fits)
end

function timing_summary(dirs)
    runs = timing_comparison.(dirs)
    rows = [r for run in runs for r in run.comparisons]
    fits = reduce(vcat, getproperty.(runs, :fits))
    keys = [(r.teacher, r.model, r.location, r.draw) for r in rows]
    allunique(keys) || error("repeated comparison")
    println("teacher,model,location,eligible,total,weather_wins_over_baseline,report_wins_over_baseline,report_wins_over_weather,median_weather_gain,median_report_gain,median_report_minus_weather,median_training_difference,median_first13_difference,median_weather_rmse,median_report_rmse")
    for key in sort(unique(k[1:3] for k in keys))
        selected = [r for r in rows if (r.teacher, r.model, r.location) == key]
        paired = filter(r -> r.qualified, selected)
        above(field) = count(r -> getproperty(r, field) > 0, paired)
        midpoint(field) = isempty(paired) ? missing : median(getproperty.(paired, field))
        fields = (:weather_gain, :report_gain, :difference, :training_difference,
                  :opening_difference, :weather_rmse, :report_rmse)
        println(join((key..., length(paired), length(selected), above.(fields[1:3])...,
                      midpoint.(fields)...), ','))
    end
    println(stderr, count(f -> f["converged"], fits), "/", length(fits), " selected fits passed")
    println(stderr, "Best-three spread range ", extrema(f["best_three_spread"] for f in fits))
    println(stderr, "Largest passing gradient ", maximum((f["gradient_maximum"] for f in fits
            if f["converged"]); init=0.0))
    for run in runs, f in run.fits
        f["converged"] && continue
        r = first(run.comparisons)
        println(stderr, (r.teacher, r.draw, r.model, f["locations"], f["timing"], f["gradient_maximum"]))
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    isempty(ARGS) && error("supply one or more synthetic timing result directories")
    timing_summary(ARGS)
end
