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

function polish_locations(f, fit; steps=4)
    gradient! = optimizer_gradient(f, fit.z)
    for _ in 1:steps
        fit.gradient_maximum <= TRAINING_GRADIENT_TOLERANCE && break
        z = fit.z
        g = gradient!(similar(z), z)
        H = location_curvature(f, z, gradient!)
        factor = cholesky(H; check=false)
        isposdef(factor) || break
        step = factor \ g
        # Only accept a refinement with a smaller exact gradient and no
        # material increase in negative penalised log likelihood.
        accepted = false
        for fraction in (1, 0.5, 0.25, 0.125)
            candidate = z - fraction * step
            score = -f(candidate)
            score >= fit.score - 1e-8 || continue
            magnitude = maximum(abs, gradient!(similar(z), candidate))
            magnitude < fit.gradient_maximum || continue
            fit = (; f.decode(candidate)..., score, z=candidate, iterations=fit.iterations + 1,
                   converged=magnitude <= TRAINING_GRADIENT_TOLERANCE, gradient_maximum=magnitude)
            accepted = true
            break
        end
        accepted || break
    end
    return fit
end
