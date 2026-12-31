"""
    climate_response(parameters, weather, reference)

Daily contribution to log reproduction from a single tanh hidden layer. Each
row of `parameters` holds a temperature weight, specific-humidity weight,
hidden bias and output weight. Columns of the two weather matrices are days,
with temperature and specific humidity in rows 1 and 2. Supply both matrices
on the same training-derived scale. The response has zero mean over the
equally weighted columns of the fixed training reference at every parameter
value. Add a location intercept in the renewal model.
"""
function climate_response(parameters::AbstractMatrix{<:Real}, weather::AbstractMatrix{<:Real},
                          reference::AbstractMatrix{<:Real})
    return centred_climate_response(parameters, reference)(weather)
end

"""
    centred_climate_response(parameters, reference)

Prepare the neural response once for a panel. The returned function evaluates
any location's weather against this training mean. Build it inside the
differentiated objective so the mean retains its dependence on the weights.
"""
function centred_climate_response(parameters::AbstractMatrix{<:Real}, reference::AbstractMatrix{<:Real})
    size(parameters, 2) == 4 && size(parameters, 1) > 0 ||
        throw(ArgumentError("each hidden unit needs four parameters"))
    size(reference, 1) == 2 && size(reference, 2) > 0 ||
        throw(ArgumentError("the training reference needs temperature and humidity for at least one day"))
    all(isfinite, parameters) && all(isfinite, reference) ||
        throw(ArgumentError("parameters and standardised weather must be finite"))

    function surface(day)
        return sum(row[4] * tanh(row[1] * day[1] + row[2] * day[2] + row[3])
                   for row in eachrow(parameters))
    end
    centre = sum(surface, eachcol(reference)) / size(reference, 2)
    function response(weather::AbstractMatrix{<:Real})
        size(weather, 1) == 2 && all(isfinite, weather) ||
            throw(ArgumentError("weather needs finite temperature and humidity rows"))
        return [surface(day) - centre for day in eachcol(weather)]
    end
    return response
end

"""
    paired_climate_contrast(on_japan, on_us)

Compare two fitted climate responses on a common weather distribution.
Each matrix contains log multipliers relative to the same weather pair.
Rows are the Japanese and US curves, in that order. Columns are the weather
points observed in the country named by the argument, within one cell.

Weight the two samples equally, with equal weights on days within each.
The difference between each curve on its own sample (`own`) splits into
the mean paired response difference (`paired`) and the change in the mean
of the two curves due to different weather samples (`composition`).
All differences use Japan minus US and are on the log scale.
"""
function paired_climate_contrast(on_japan::AbstractMatrix, on_us::AbstractMatrix)
    for sample in (on_japan, on_us)
        size(sample, 1) == 2 && size(sample, 2) > 0 ||
            throw(ArgumentError("both weather samples need two curves and at least one day"))
        all(isfinite, sample) || throw(ArgumentError("log multipliers must be finite"))
    end
    averages(sample) = map(row -> sum(row) / length(row), eachrow(sample))
    jj, uj = averages(on_japan)
    ju, uu = averages(on_us)
    japan, us = (jj + ju) / 2, (uj + uu) / 2
    return (; japan, us, paired=japan - us, own=jj - uu,
            composition=((jj - ju) + (uj - uu)) / 2,
            paired_on_japan=jj - uj, paired_on_us=ju - uu)
end
