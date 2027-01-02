# Visit the grid outward from the prior median. Only qualified neighbours
# can supply warm starts, and distance is measured on the fitted log scale.
function refit_immunity_grid(fit_duration, grid)
    days = collect(grid)
    !isempty(days) && allunique(days) &&
        all(d -> d isa Real && !(d isa Bool) && isfinite(d) && d > 0, days) ||
        throw(ArgumentError("supply distinct, positive and finite durations"))
    sort!(days; by=d -> (abs(log(d) - log(IMMUNITY_PRIOR_MEDIAN_DAYS)), d))
    fits = NamedTuple[]
    previous = NamedTuple[]
    for duration in days
        nearest = isempty(previous) ? nothing :
                  argmin(p -> abs(log(p.duration) - log(duration)), previous)
        point = fit_duration(duration, nearest)
        push!(fits, point)
        point.qualified && push!(previous, point)
    end
    return sort!(fits; by=p -> p.duration)
end
