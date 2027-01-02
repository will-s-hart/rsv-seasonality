# Include after m10_fit.jl. See paper/figure-two-outbreak-counts.md.

"""
    figure_two_weekly_activity(reference, problem, result; model)

Evaluate a selected primary full-period fit on the reference native weeks
using its own renewal and reporting parameters. Include the opening week
and any weeks with known exposure whose observation was unavailable. Select the qualified fit
upstream and pass `missing` for an unresolved selection. Use
`model=:unconstrained` for the shared network and `model=:monotonic` for the
independently fitted monotonic network. The returned dictionary contains
cases per sentinel site or expected PCR positivity.
"""
function figure_two_weekly_activity(reference, problem, result; model)
    model in (:unconstrained, :monotonic) || throw(ArgumentError("unknown primary model $model"))
    ismissing(result) && return missing
    get(result.diagnostics, "converged", false) === true || return missing
    features = first(problem.panel).features
    surface = features.surface
    surface isa ClimateNetwork && !surface.rainfall &&
        (surface.direction === :free) == (model === :unconstrained) &&
        all(row -> isnothing(row.features.change), problem.panel) ||
        throw(ArgumentError("expected a primary shared $model fit"))
    fit = result.fit
    response = training_response(fit.weights, features)
    sites = Dict(site.id => site for site in reference.sites)
    series = map(eachindex(problem.panel)) do i
        row = problem.panel[i]
        site = get(sites, row.id, nothing)
        !isnothing(site) && site.country_code == row.country_code &&
            first(row.days) == first(site.keys)[2] && last(row.days) == Date(2017, 12, 31) ||
            throw(ArgumentError("expected a primary 2013–2017 fit in the reference locations"))
        complete = [(key, n) for (key, n) in zip(site.keys, site.denominators)
                    if !ismissing(n) && n > 0]
        weeks = [(Dates.value(start - first(row.days)) + 1):(Dates.value(stop - first(row.days)) + 1)
                 for ((_, start, stop), _) in complete]
        weights, inputs = prepared_features(view(fit.weights, row.weights), row.features, response)
        signals, _ = local_predictions((; row..., weeks), weights, fit.locals[i], inputs; waning=result.waning)
        return Dict(key => (training_is_japan(row) ? signal : conditional_test_positivity(signal, n))
                    for ((key, n), signal) in zip(complete, signals))
    end
    return merge(series...)
end
