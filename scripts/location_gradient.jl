const IMMUNITY_PRIOR_MEDIAN_DAYS = 300
const IMMUNITY_PRIOR_LOG_SD = 0.20

immunity_waning(log_days) = -expm1(-exp(-log_days))

fitted_waning(fit, fixed) =
    hasproperty(fit, :log_immunity_days) ? immunity_waning(fit.log_immunity_days) : fixed

# Use the density on the log-duration coordinate, where the prior is normal.
immunity_penalty(log_days) =
    abs2((log_days - log(IMMUNITY_PRIOR_MEDIAN_DAYS)) / IMMUNITY_PRIOR_LOG_SD) / 2

# The unrestricted decoder puts the coefficients first, then four parameters
# per location, then any shared observation dispersions and log immunity duration.
struct LocationObjective{P,D,S}
    panel::P
    decode::D
    offset::Bool
    settings::S
    estimate_immunity::Bool
    nweights::Int
    slots::Vector{Int}
    active::Vector{Vector{Int}}
end

function location_objective(panel, offset, beta; l2_penalty=0, deviation_l2_penalty=0,
                            waning=WANING, estimate_immunity=false,
                            reproduction_number_floor=DEFAULT_REPRODUCTION_NUMBER_FLOOR)
    isempty(panel) && throw(ArgumentError("a fit needs at least one location"))
    allunique(row.id for row in panel) || throw(ArgumentError("duplicate fitting location"))
    nweights = training_weight_count(panel)
    base_decode = training_decoder(nweights, length(panel), offset, beta; reproduction_number_floor)
    decode = estimate_immunity ?
        z -> (; base_decode(view(z, 1:length(z)-1))..., log_immunity_days=last(z)) : base_decode
    settings = (; l2_penalty, deviation_l2_penalty, waning)

    # Different locations can reuse the same derivative slots. No two inputs
    # of a single location's likelihood may share one. In particular, local
    # harmonics need only four slots however many locations there are.
    width = maximum(row -> length(row.weights), panel)
    slots = zeros(Int, nweights)
    for row in panel, (slot, j) in enumerate(row.weights)
        slots[j] in (0, slot) || throw(ArgumentError("inconsistent coefficient ordering"))
        slots[j] = slot
    end
    all(>(0), slots) || throw(ArgumentError("unused coefficient in fitting panel"))
    for _ in panel
        append!(slots, width+1:width+4)
    end
    shared = length(slots) .+ (1:(offset + beta + estimate_immunity))
    append!(slots, width+5:width+4+length(shared))
    active = [vcat(collect(row.weights), nweights+4i-3:nweights+4i, shared)
              for (i, row) in enumerate(panel)]
    return LocationObjective(panel, decode, offset, settings, estimate_immunity, nweights, slots, active)
end

(f::LocationObjective)(z) = training_objective(f.panel, f.decode(z), f.offset; f.settings...)

feature_penalty_required(features) = false

function add_fit_penalty!(storage, weights, features, l2, deviation_l2)
    penalty(w) = fit_penalty(w, features, l2, deviation_l2)
    storage .+= ForwardDiff.gradient(penalty, weights)
end

# Differentiate the vector of location scores before summing. A perturbation
# of local slot k changes parameter k in every location, but only location i's
# parameter can affect score i. Keeping the centre inside scores also carries
# its full derivative into each row. One chunk visits the training reference
# and each renewal trajectory once. Workspaces belong to one optimiser start.
function optimizer_gradient(f::LocationObjective, start)
    length(start) == length(f.slots) || throw(DimensionMismatch("wrong number of fitting parameters"))
    delta = zeros(eltype(start), maximum(f.slots))
    chunk = ForwardDiff.Chunk{length(delta)}()
    jac = similar(start, length(f.panel), length(delta))
    function gradient!(storage, z)
        fill!(storage, zero(eltype(storage)))
        weights = view(z, 1:f.nweights)
        # A rejected location invalidates the whole trial. Discard even the
        # valid rows' derivatives and differentiate rejected_trial instead.
        function reject!()
            storage[1:f.nweights] .= 2 .* weights
            return storage
        end
        maximum(abs, weights; init=0) > CLIMATE_GUARD && return reject!()
        invalid = Ref(false)
        function scores(d)
            values = training_scores(f.panel, f.decode(z .+ view(d, f.slots)), f.offset, f.settings.waning)
            invalid[] = !all(isfinite, values)
            return values
        end
        config = ForwardDiff.JacobianConfig(scores, delta, chunk)
        ForwardDiff.jacobian!(jac, scores, delta, config)
        invalid[] && return reject!()
        for (i, indices) in enumerate(f.active), j in indices
            storage[j] -= jac[i, f.slots[j]]
        end

        # The penalty belongs to the whole fit, even for shared coefficients.
        (; l2_penalty, deviation_l2_penalty) = f.settings
        if !isempty(weights) && (!iszero(l2_penalty) || !iszero(deviation_l2_penalty) ||
                                 feature_penalty_required(first(f.panel).features))
            add_fit_penalty!(view(storage, 1:f.nweights), weights, first(f.panel).features,
                             l2_penalty, deviation_l2_penalty)
        end
        if f.estimate_immunity
            storage[end] += ForwardDiff.derivative(immunity_penalty, last(z))
        end
        return storage
    end
    return gradient!
end
