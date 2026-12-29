"""
    ClimateFormula(order; interaction=false)

A shared linear or quadratic effect of standardised temperature and specific
humidity. Optionally append their product. The :minimum alternative is a
convex bowl with two nonnegative curvatures and its minimum at the training
means. A location intercept absorbs constants. Use two weather rows.
"""
struct ClimateFormula
    order::Symbol
    interaction::Bool
    function ClimateFormula(order; interaction=false)
        order in (:linear, :quadratic, :minimum) || throw(ArgumentError("unknown climate formula"))
        order === :minimum && interaction && throw(ArgumentError("no interaction in the convex bowl"))
        new(order, interaction)
    end
end

climate_parameters(f::ClimateFormula) = (f.order === :quadratic ? 4 : 2) + f.interaction

function (f::ClimateFormula)(w, x)
    length(w) == climate_parameters(f) && length(x) == 2 ||
        throw(DimensionMismatch("expected formula coefficients, temperature and humidity"))
    t, q = x
    f.order === :minimum && return (w[1]*t)^2 + (w[2]*q)^2
    result = w[1]*t + w[2]*q
    f.order === :quadratic && (result += w[3]*t^2 + w[4]*q^2)
    f.interaction && (result += last(w)*t*q)
    return result
end
