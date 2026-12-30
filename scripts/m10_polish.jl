# Keep the reduction in panel order. Each task reads the same already
# centred response and owns its renewal trajectory.
function map_location_scores(score, panel, ::RegionalWeather)
    (length(panel) < 16 || Threads.nthreads() == 1) && return map(score, eachindex(panel))
    first_score = score(1)
    values = Vector{typeof(first_score)}(undef, length(panel))
    values[1] = first_score
    Threads.@threads for i in 2:length(panel)
        values[i] = score(i)
    end
    return values
end

# Differentiate the exact gradient by central differences. Shared columns
# include their local cross derivatives. Each remaining column only needs
# its own location's rows, so perturb the same local slot everywhere at once.
# This requires two gradient calls per slot, independent of the location count.
function location_curvature(f::LocationObjective, z, gradient!; step=1e-6)
    H = zeros(eltype(z), length(z), length(z))
    shared = intersect(f.active...)
    for slot in 1:maximum(f.slots)
        indices = findall(==(slot), f.slots)
        delta = zeros(eltype(z), length(z))
        delta[indices] .= step
        column = (gradient!(similar(z), z + delta) - gradient!(similar(z), z - delta)) / (2step)
        if length(indices) == 1
            j = only(indices)
            H[:, j] .= column
            H[j, :] .= column
        else
            for active in f.active
                j = findfirst(k -> f.slots[k] == slot, active)
                isnothing(j) && continue
                for k in active
                    k in shared || (H[k, active[j]] = column[k])
                end
            end
        end
    end
    return Symmetric((H + H') / 2)
end

# Away from a local minimum the curvature can be indefinite. Use its
# magnitudes to scale a fresh BFGS search in descent directions. Bound
# inverse curvature in nearly flat directions, without changing the loss.
function curvature_restart(f, z, gradient!, H; iterations=500)
    decomposition = eigen(H)
    basis = decomposition.vectors
    scales = inv.(max.(abs.(decomposition.values), 1e-3))
    metric = basis * Diagonal(scales) * basis'
    method = Optim.BFGS(initial_invH=point -> copy(metric))
    result = Optim.optimize(f, gradient!, z, method,
        Optim.Options(; iterations, g_abstol=1e-5, f_reltol=0.0, f_abstol=0.0,
                      allow_f_increases=false))
    return Optim.minimizer(result), Optim.iterations(result)
end

function newton_refinement(f, fit, gradient!, H)
    factor = cholesky(H; check=false)
    isposdef(factor) || return nothing
    z = fit.z
    step = factor \ gradient!(similar(z), z)
    # Only accept a refinement with a smaller exact gradient and no
    # material increase in negative penalised log likelihood.
    for fraction in (1, 0.5, 0.25, 0.125)
        candidate = z - fraction * step
        score = -f(candidate)
        score >= fit.score - 1e-8 || continue
        magnitude = maximum(abs, gradient!(similar(z), candidate))
        magnitude < fit.gradient_maximum || continue
        return (; f.decode(candidate)..., score, z=candidate, iterations=fit.iterations + 1,
                 converged=magnitude <= TRAINING_GRADIENT_TOLERANCE, gradient_maximum=magnitude)
    end
    return nothing
end

# The smaller fits already use a dense trust-region search. For larger
# fits, reuse the location-wise curvature if a Newton step cannot help.
const MAX_REGIONAL_RESTARTS = 5
function polish_locations(f, fit; steps=4, restarts=length(f.panel) > 4 ? MAX_REGIONAL_RESTARTS : 0)
    gradient! = optimizer_gradient(f, fit.z)
    while steps > 0 && fit.gradient_maximum > TRAINING_GRADIENT_TOLERANCE
        H = location_curvature(f, fit.z, gradient!)
        all(isfinite, H) || break
        refined = newton_refinement(f, fit, gradient!, H)
        if !isnothing(refined)
            fit = refined
            steps -= 1
            continue
        end
        restarts > 0 || break
        z, iterations = curvature_restart(f, fit.z, gradient!, H)
        score = -f(z)
        score > fit.score || break
        magnitude = maximum(abs, gradient!(similar(z), z))
        isfinite(magnitude) || break
        fit = (; f.decode(z)..., score, z, iterations=fit.iterations + iterations,
               converged=magnitude <= TRAINING_GRADIENT_TOLERANCE, gradient_maximum=magnitude)
        restarts -= 1
    end
    return fit
end
