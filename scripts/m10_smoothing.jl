# Include after m10_fit.jl. Fit only on retained locations. Never give an
# omitted location to either the inner comparison or its final refit.
function tuning_logscore(f, result, reference, locations; rainfall=false)
    length(locations) == length(f.panel) || throw(ArgumentError("retained set changed"))
    total = zero(result.loglikelihood)
    for (i, site) in enumerate(locations)
        row = f.panel[i]
        row.id == site.id || throw(ArgumentError("retained locations changed order"))
        last(row.days) == Date(2016, 12, 31) || throw(ArgumentError("expected training through 2016"))
        full = m10_row(site, Date(2017, 12, 31); rainfall)
        held = findall(w -> full.days[first(w)] >= Date(2017, 1, 1), full.weeks)
        isempty(held) && return missing
        climate = standardise_members(full.climate, reference)
        (; fit, centre) = result
        (; surface, shared, change) = row.features
        w = view(fit.weights, row.weights)
        common = view(w, 1:shared)
        curve = surface isa LocationNetwork ? location_surface(surface, common, w[shared+1]) :
                                              x -> surface(common, x)
        # Continue through every day, including the unscored week across New
        # Year. A change not present before the cut has no fitted increment.
        effect = member_log_effect(curve, climate) .- centre
        isnothing(change) || (effect[change:end] .+= last(w))
        means, _ = local_predictions(full, [1], fit.locals[i], reshape(effect, 1, :);
                                     waning=f.settings.waning)
        for t in held
            obs = full.observations[t]
            mu = training_is_japan(row) ? means[t] * obs.sites.network_sites : means[t]
            total += exact_training_mass(obs, mu, fit)
        end
    end
    return total
end

function smoothing_choice(trials)
    isempty(trials) && throw(ArgumentError("empty smoothing grid"))
    all(t -> !ismissing(t.score) && isfinite(t.score), trials) || return missing
    return argmax(t -> (t.score, -t.smoothing), trials).smoothing
end

"""
    tune_network(locations, model; grid=(0, 1, 10, 100), ...)

Select smoothing on complete 2017 weeks within a geographic training set.
Use :free, :monotonic or :varying. At each strength choose the monotonic
direction by penalised training likelihood before predicting. Reconsider
direction in the full refit. Return all diagnostics and withhold selection
if any required fit or score is unavailable.
"""
function tune_network(locations, model; grid=(0, 1, 10, 100), units=4, rainfall=false,
                      change=false, starts=8, seed=SEED, iterations=500)
    model in (:free, :monotonic, :varying) || throw(ArgumentError("unknown network comparison"))
    !isempty(grid) && allunique(grid) && all(x -> isfinite(x) && x >= 0, grid) ||
        throw(ArgumentError("invalid smoothing grid"))
    function estimate(inputs, smoothing)
        directions = model === :monotonic ? (:increasing, :decreasing) : (:free,)
        candidates = map(directions) do direction
            base = ClimateNetwork(units; direction, rainfall)
            net = model === :varying ? LocationNetwork(base) : base
            problem = m10_problem(inputs.panel, net; smoothing, change)
            result = m10_fit(problem; starts, seed, iterations)
            (; direction, problem, result)
        end
        qualified = all(c -> c.result.diagnostics["converged"], candidates)
        selected = qualified ? argmax(c -> c.result.fit.score, candidates) : missing
        return (; candidates, selected)
    end
    training = m10_inputs(locations; through=Date(2016, 12, 31), rainfall)
    trials = map(grid) do smoothing
        (; candidates, selected) = estimate(training, smoothing)
        score = ismissing(selected) ? missing :
            tuning_logscore(selected.problem, selected.result, training.reference, locations; rainfall)
        (; smoothing, score, candidates, selected)
    end
    smoothing = smoothing_choice(trials)
    ismissing(smoothing) && return (; trials, smoothing, refit=missing, reference=missing)
    retained = m10_inputs(locations; rainfall)
    return (; trials, smoothing, refit=estimate(retained, smoothing), retained.reference)
end
