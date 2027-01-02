function profile_history_bounds(value)
    recovery = mean_delay(MODEL.recovery)
    remaining(history) = 1 - exp(history) * recovery
    minimum_susceptible = LOCAL_LOWER[2] * remaining(LOCAL_UPPER[3])
    maximum_susceptible = LOCAL_UPPER[2] * remaining(LOCAL_LOWER[3])
    minimum_susceptible < value < maximum_susceptible ||
        throw(ArgumentError("susceptible fraction outside the feasible opening range"))
    lower = value < LOCAL_LOWER[2] * remaining(LOCAL_LOWER[3]) ?
        log((1 - value / LOCAL_LOWER[2]) / recovery) : LOCAL_LOWER[3]
    upper = value > LOCAL_UPPER[2] * remaining(LOCAL_UPPER[3]) ?
        log((1 - value / LOCAL_UPPER[2]) / recovery) : LOCAL_UPPER[3]
    return (lower, upper)
end

function nuisance_profile_coordinates(decode, nweights, target, parameter, value;
                                      restrict_history=false)
    local_index = findfirst(==(parameter), LOCAL_BOUND_PARAMETERS)
    local_index in (2, 4) || throw(ArgumentError("profile opening_fraction or log_reporting_scale"))
    value isa Real && !(value isa Bool) && isfinite(value) ||
        throw(ArgumentError("profile values must be finite numbers"))
    coordinate = nweights + 4(target - 1) + local_index
    history_bounds = (LOCAL_LOWER[3], LOCAL_UPPER[3])
    if local_index == 2
        feasible = profile_history_bounds(value)
        if restrict_history
            history_bounds = feasible
        else
            history_bounds == feasible ||
                throw(ArgumentError("susceptible fraction outside the range feasible for all histories"))
        end
    else
        exp(LOCAL_LOWER[4]) <= value <= exp(LOCAL_UPPER[4]) ||
            throw(ArgumentError("reporting coefficient outside the fitted range"))
    end
    drop(z) = vcat(z[1:coordinate-1], z[coordinate+1:end])
    # Give the standard decoder a placeholder for the removed coordinate.
    restore(z) = vcat(z[1:coordinate-1], zero(eltype(z)), z[coordinate:end])
    function pin(z)
        fit = decode(restore(z))
        nuisance = fit.locals[target]
        if local_index == 2
            # The history coordinate follows the feasible interval at this
            # total susceptible share. nuisance[2] conditions on not infected.
            nuisance[3] = bounded(z[coordinate], history_bounds...)
            nuisance[2] = value / (1 - exp(nuisance[3]) * mean_delay(MODEL.recovery))
        else
            nuisance[4] = log(value)
        end
        return fit
    end
    return (; drop, restore, pin, coordinate, history_bounds)
end

function profile_bound_diagnostics(panel, fit, target, parameter)
    diagnostics = training_bound_diagnostics(panel, fit, LOCAL_LOWER)
    return adjust_profile_bounds!(diagnostics, panel, fit, target, parameter)
end

function adjust_profile_bounds!(diagnostics, panel, fit, target, parameter;
                                history_bounds=(LOCAL_LOWER[3], LOCAL_UPPER[3]))
    parameter === nothing && return diagnostics
    id = panel[target].id
    if parameter == "opening_fraction"
        opening = only(d for d in diagnostics if get(d, "location_id", "") == id && d["parameter"] == parameter)
        # The history slope must keep S / N fixed. Account for the change in
        # the susceptible share among those not infected as history changes.
        nuisance = fit.locals[target]
        infected = exp(nuisance[3]) * mean_delay(MODEL.recovery)
        history = only(d for d in diagnostics if get(d, "location_id", "") == id &&
                       d["parameter"] == "log_prehistory_rate")
        slope = history["log_likelihood_derivative"] +
                opening["log_likelihood_derivative"] * nuisance[2] * infected / (1 - infected)
        # Replace the diagnostic so a bound flag from the original interval
        # cannot be carried into the new feasible interval.
        position = findfirst(d -> d === history, diagnostics)
        diagnostics[position] = training_bound_diagnostic("log_prehistory_rate", nuisance[3],
                                                           history_bounds..., slope; location=id)
    end
    return filter(d -> (get(d, "location_id", ""), d["parameter"]) != (id, parameter), diagnostics)
end
