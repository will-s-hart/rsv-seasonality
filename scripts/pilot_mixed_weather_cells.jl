# Same zero-origin, half-open cells as the training-weather support map.
weather_cell(t, q) = (2 * floor(Int, t / 2), floor(Int, q))

function mixed_weather_cells(weather)
    points = reduce(hcat, [Geo.weather_matrix(weather[id], Geo.REFERENCE) for id in IDS])
    ref = Geo.weather_reference(weather, IDS)
    locations = repeat(collect(IDS); inner=length(Geo.REFERENCE))
    members = Dict{Tuple{Int,Int},Vector{Int}}()
    for (i, point) in enumerate(eachcol(points))
        push!(get!(Vector{Int}, members, weather_cell(point...)), i)
    end
    cells = map(sort!(collect(keys(members)))) do key
        indices = members[key]
        jp = filter(i -> Geo.is_japan(locations[i]), indices)
        us = filter(i -> !Geo.is_japan(locations[i]), indices)
        counts = map(id -> count(i -> locations[i] == id, indices), IDS)
        (; key, jp, us, counts, support=min(length(jp), length(us)))
    end
    # Select the reference using weather alone. Ties go to the first sorted
    # cell, then the first observed point in location and calendar order.
    best = argmax(c -> c.support, cells)
    best.support > 0 || throw(ArgumentError("no weather cell contains both countries"))
    z = ref.standardised
    centre = vec(mean(z[:, best.jp]; dims=2) + mean(z[:, best.us]; dims=2)) / 2
    anchor = argmin(i -> sum(abs2, z[:, i] .- centre), members[best.key])
    return (; ref, cells, anchor, reference=Tuple(points[:, anchor]))
end

function mixed_weather_map(grid, weights)
    z = grid.ref.standardised
    # Use the same training transform and signed readouts as the fit. Both
    # curves see every point in exactly the same order before stratification.
    raw = [(; id, standardised_weather=z) for id in ("JP-01", "hhs1")]
    panel = training_fit_panel(raw, "country_mixed_neural";
                               hidden_units=length(weights) ÷ 5, reference=z)
    curves = map(panel) do row
        coefficients, features = model_features(weights, row.features)
        f = features' * coefficients
        f .- f[grid.anchor]
    end
    responses = permutedims(hcat(curves...))
    return map(grid.cells) do cell
        contrast = cell.support == 0 ? nothing :
            paired_climate_contrast(view(responses, :, cell.jp), view(responses, :, cell.us))
        (; cell.key, cell.counts, cell.support, contrast)
    end
end
