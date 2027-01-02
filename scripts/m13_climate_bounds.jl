# Included by m10_fit.jl. The guard covers the raw coordinates, before
# squaring any weights for monotonic networks or the intermediate minimum.
function raw_coefficient_bound(panel, j, value, derivative)
    features = first(panel).features
    parameter, location = if j <= features.shared
        "climate_coefficient_$j", nothing
    elseif features.surface isa LocationNetwork && j <= features.shared + length(panel)
        "location_input", panel[j - features.shared].id
    else
        row = only(r for r in panel if !isnothing(r.features.change) && last(r.weights) == j)
        "log_baseline_change", row.id
    end
    bound = training_bound_diagnostic(parameter, value, -CLIMATE_GUARD, CLIMATE_GUARD,
                                      derivative; location)
    bound["coordinate"] = j
    bound["value"] = value
    if !isfinite(value) || abs(value) > CLIMATE_GUARD
        bound["status"] = "outside_guard"
    elseif !isfinite(derivative)
        bound["status"] = "nonfinite_derivative"
    elseif bound["status"] == "saturated_transform"
        # Raw coefficients have no logistic transform.
        bound["status"] = "inward"
    end
    return bound
end

function climate_bound_diagnostics(f, fit)
    limit = (1 - 2BOUND_POSITION_TOLERANCE) * CLIMATE_GUARD
    indices = findall(w -> !isfinite(w) || abs(w) >= limit, fit.weights)
    isempty(indices) && return Dict{String,Any}[]

    # Vary only the flagged coordinates. Recompute the training centre
    # and preserve any weekly multiplicities, with no ridge, roughness,
    # location shrinkage or immunity prior in the differentiated score.
    valid = Ref(true)
    function likelihood(x)
        weights = copyto!(similar(fit.weights, eltype(x)), fit.weights)
        weights[indices] .= x
        scores = training_scores(f.panel, (; fit..., weights), f.offset, f.settings.waning)
        total = sum(scores)
        valid[] &= isfinite(total)
        return total
    end
    point = fit.weights[indices]
    derivatives = if all(w -> isfinite(w) && abs(w) <= CLIMATE_GUARD, point)
        gradient = ForwardDiff.gradient(likelihood, point)
        # A rejected trajectory can return constant -Inf with zero partials.
        valid[] ? gradient : fill!(gradient, NaN)
    else
        fill(NaN, length(point))
    end
    return [raw_coefficient_bound(f.panel, j, fit.weights[j], d)
            for (j, d) in zip(indices, derivatives)]
end

# Profiles reapply the same rule after adjusting the nuisance diagnostics
# for a fixed reporting coefficient or opening susceptible fraction.
function regional_bounds_pass(bounds)
    return all(bounds) do bound
        isfinite(bound["log_likelihood_derivative"]) &&
            bound["status"] in ("interior", "stationary", "active_bound")
    end
end

function check_climate_bounds!(diagnostics, f, fit)
    bounds = climate_bound_diagnostics(f, fit)
    append!(diagnostics["bound_diagnostics"], bounds)
    diagnostics["climate_coefficient_guard"] = CLIMATE_GUARD
    diagnostics["bound_position_tolerance"] = BOUND_POSITION_TOLERANCE
    diagnostics["bound_derivative_tolerance"] = TRAINING_GRADIENT_TOLERANCE
    diagnostics["converged"] &= isfinite(fit.score) && regional_bounds_pass(bounds)
    return diagnostics
end
