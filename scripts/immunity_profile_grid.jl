# Visit the grid outward from the prior median. Only qualified neighbours
# can supply warm starts, and distance is measured on the fitted log scale.
function ordered_immunity_durations(grid)
    days = collect(grid)
    !isempty(days) && allunique(days) &&
        all(d -> d isa Real && !(d isa Bool) && isfinite(d) && d > 0, days) ||
        throw(ArgumentError("supply distinct, positive and finite durations"))
    return sort!(days; by=d -> (abs(log(d) - log(IMMUNITY_PRIOR_MEDIAN_DAYS)), d))
end

nearest_immunity_fit(previous, duration) =
    isempty(previous) ? nothing : argmin(p -> abs(log(p.duration) - log(duration)), previous)

function refit_immunity_grid(fit_duration, grid)
    fits = NamedTuple[]
    previous = NamedTuple[]
    for duration in ordered_immunity_durations(grid)
        point = fit_duration(duration, nearest_immunity_fit(previous, duration))
        push!(fits, point)
        point.qualified && push!(previous, point)
    end
    return sort!(fits; by=p -> p.duration)
end
