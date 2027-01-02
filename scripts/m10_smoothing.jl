# Include after m10_fit.jl. Fit only on retained locations. Never give an
# omitted location to either the inner comparison or its final refit.
# A geographic target has no fitted location input. Its default is zero.
function m10_surface(f, result; index=nothing)
    (; surface, shared) = first(f.panel).features
    common = view(result.fit.weights, 1:shared)
    if surface isa LocationNetwork
        input = isnothing(index) ? zero(eltype(common)) : result.fit.weights[shared+index]
        curve = location_surface(surface, common, input)
        return (_, x) -> curve(x)
    end
    return (_, x) -> surface(common, x)
end

function tuning_logscore(f, result, locations; record_week=(id, week, score) -> nothing,
                         allow_training_only=false)
    length(locations) == length(f.panel) || throw(ArgumentError("retained set changed"))
    fit = result.fit
    waning = fitted_waning(fit, f.settings.waning)
    total = zero(result.loglikelihood)
    scored_weeks = 0
    for (i, site) in enumerate(locations)
        row = f.panel[i]
        row.id == site.id || throw(ArgumentError("retained locations changed order"))
        last(row.days) == Date(2016, 12, 31) || throw(ArgumentError("expected training through 2016"))
        full = m10_row(site, Date(2017, 12, 31))
        held = findall(w -> full.days[first(w)] >= Date(2017, 1, 1), full.weeks)
        # Geographic fits may include training-only locations. The pooled
        # simulation comparison requires tuning scores at every location.
        if isempty(held)
            allow_training_only || return missing
            continue
        end
        scored_weeks += length(held)
        change = row.features.change
        curve = m10_surface(f, result; index=i)
        # Continue through every day, including the unscored week across New
        # Year. A change not present before the cut has no fitted increment.
        window = m10_weather_window(site, full.days)
        effect = RSVSeasonality._apply_climate_reference(curve, window, result.reference)
        isnothing(change) || (effect[change:end] .+= fit.weights[last(row.weights)])
        means, _ = local_predictions(full, [1], fit.locals[i], reshape(effect, 1, :);
                                     waning)
        dispersion = (; shape=training_location_shape(fit.shape, row), fit.concentration)
        for t in held
            obs = full.observations[t]
            mu = training_is_japan(row) ? means[t] * obs.sites.network_sites : means[t]
            score = exact_training_mass(obs, mu, dispersion)
            record_week(row.id, full.days[first(full.weeks[t])], score)
            total += score
        end
    end
    return iszero(scored_weeks) ? missing : total
end

function smoothing_choice(trials)
    isempty(trials) && throw(ArgumentError("empty smoothing grid"))
    all(t -> !ismissing(t.score) && isfinite(t.score), trials) || return missing
    return argmax(t -> (t.score, -t.smoothing), trials).smoothing
end

"""
    tune_network(locations, model; grid=(0, 1, 10, 100), ...)

Select smoothing on complete 2017 weeks of locations fitted through 2016.
The final refit can also include retained locations first observed in 2017.
Use :free, :monotonic or :varying. At each strength choose the monotonic
direction by penalised training likelihood before predicting. Reconsider
direction in the full refit. Return all diagnostics and withhold selection
if any required fit or score is unavailable.
"""
function tune_network(locations, model; grid=(0, 1, 10, 100), units=4, rainfall=false,
                      change=false, starts=8, seed=SEED, iterations=500, immunity_days=nothing,
                      fit_problem=m10_fit, score_problem=tuning_logscore, refit_locations=locations)
    model in (:free, :monotonic, :varying) || throw(ArgumentError("unknown network comparison"))
    !isempty(grid) && allunique(grid) && all(x -> isfinite(x) && x >= 0, grid) ||
        throw(ArgumentError("invalid smoothing grid"))
    function estimate(inputs, smoothing)
        directions = model === :monotonic ? (:increasing, :decreasing) : (:free,)
        candidates = map(directions) do direction
            base = ClimateNetwork(units; direction, rainfall)
            net = model === :varying ? LocationNetwork(base) : base
            problem = m10_problem(inputs.panel, net; smoothing, change, immunity_days)
            result = fit_problem(problem; starts, seed, iterations)
            (; direction, problem, result)
        end
        qualified = all(c -> !ismissing(c.result) && c.result.diagnostics["converged"], candidates)
        selected = qualified ? argmax(c -> c.result.fit.score, candidates) : missing
        return (; candidates, selected)
    end
    training = m10_inputs(locations; through=Date(2016, 12, 31), rainfall)
    trials = map(grid) do smoothing
        (; candidates, selected) = estimate(training, smoothing)
        score = ismissing(selected) ? missing :
            score_problem(selected.problem, selected.result, locations)
        (; smoothing, score, candidates, selected)
    end
    smoothing = smoothing_choice(trials)
    ismissing(smoothing) && return (; trials, smoothing, refit=missing, reference=missing)
    retained = m10_inputs(refit_locations; rainfall)
    return (; trials, smoothing, refit=estimate(retained, smoothing), retained.reference)
end
