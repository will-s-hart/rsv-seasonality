# Include after m10_fit.jl to use the regional fitter's exact observation likelihood.
# See paper/figure-five-fit-and-climate.md for the producer invocation.

"""
    figure_five_weekly_masses(problem, result)

Evaluate exact unpenalised observation log masses for a qualified regional
fit. Key masses by `(location_id, week_start, week_end)`. An unusable fit
returns `missing`. Keep the independent surveillance calendar for checking
which observed weeks should have been scored.
"""
function figure_five_weekly_masses(problem, result)
    ismissing(result) && return missing
    get(result.diagnostics, "converged", false) === true || return missing
    fit = result.fit
    response = training_response(fit.weights, first(problem.panel).features)
    return merge(map(eachindex(problem.panel)) do i
        row = problem.panel[i]
        means, _ = fit_expected_reports(row, fit.weights, fit.locals[i], problem.offset;
                                        response, waning=result.waning)
        dispersion = (; shape=training_location_shape(fit.shape, row), fit.concentration)
        Dict((row.id, row.days[first(week)], row.days[last(week)]) =>
             exact_training_mass(obs, mean, dispersion)
             for (week, obs, mean) in zip(row.weeks, row.observations, means))
    end...)
end

"""
    figure_five_training_pair(free_problem, free_result, monotonic_problem, monotonic_result)

Prepare one configuration for `figure_five_summary`. Pass `missing` for
an unavailable result, including an unresolved monotonic direction. The
gain requires both fits. The curve requires only the unconstrained fit.
"""
function figure_five_training_pair(free_problem, free_result, monotonic_problem, monotonic_result)
    unconstrained = figure_five_weekly_masses(free_problem, free_result)
    monotonic = figure_five_weekly_masses(monotonic_problem, monotonic_result)
    climate = if ismissing(unconstrained)
        missing
    else
        surface = m10_surface(free_problem, free_result)
        (; surface=x -> surface(nothing, x), scale=free_result.reference.scale)
    end
    return (; unconstrained, monotonic, climate)
end
