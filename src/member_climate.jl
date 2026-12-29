"""
    MemberClimate(weather, shares, reference)

Daily weather for one fitted location. Each member (one prefecture, or a
state or DC) has a variables-by-days matrix. Each column of `shares` gives
the corresponding daily population fractions. `reference` indexes the days
used for scaling and centring, excluding any opening or prediction days.
"""
struct MemberClimate{W,S,R}
    weather::W
    shares::S
    reference::R

    function MemberClimate(weather, shares, reference)
        members, days = size(shares)
        length(weather) == members > 0 && days > 0 ||
            throw(ArgumentError("expected one weather matrix per member"))
        variables = size(first(weather), 1)
        variables in (2, 3) && all(w -> size(w) == (variables, days), weather) ||
            throw(ArgumentError("weather and population shares must cover the same days"))
        all(w -> all(x -> x isa Real && isfinite(x), w), weather) ||
            throw(ArgumentError("missing or non-finite member weather"))
        all(p -> p isa Real && isfinite(p) && p > 0, shares) &&
            all(p -> isapprox(sum(p), 1), eachcol(shares)) ||
            throw(ArgumentError("daily member shares must be positive and sum to one"))
        !isempty(reference) && allunique(reference) &&
            all(t -> t isa Integer && 1 <= t <= days, reference) ||
            throw(ArgumentError("invalid reference days"))
        new{typeof(weather),typeof(shares),typeof(reference)}(weather, shares, reference)
    end
end

"""Average over members within days, days within locations, then locations."""
function climate_average(f, panel)
    isempty(panel) && throw(ArgumentError("empty weather panel"))
    return sum(panel) do site
        sum(site.reference) do t
            sum(site.shares[m, t] * f(view(site.weather[m], :, t))
                for m in eachindex(site.weather))
        end / length(site.reference)
    end / length(panel)
end

"""Population-weighted first and second central moments on retained days only."""
function member_climate_scale(panel)
    isempty(panel) && throw(ArgumentError("empty weather panel"))
    n = size(first(first(panel).weather), 1)
    all(site -> size(first(site.weather), 1) == n, panel) ||
        throw(ArgumentError("use the same weather variables throughout a fold"))
    centre = [climate_average(x -> x[j], panel) for j in 1:n]
    scale = [sqrt(climate_average(x -> abs2(x[j] - centre[j]), panel)) for j in 1:n]
    all(s -> isfinite(s) && s > 0, scale) ||
        throw(ArgumentError("weather must vary in the training reference"))
    return (; centre, scale)
end

function standardise_members(site::MemberClimate, reference)
    weather = [(w .- reference.centre) ./ reference.scale for w in site.weather]
    return MemberClimate(weather, site.shares, site.reference)
end

"""Apply a log response at member weather before taking daily population means."""
function member_log_effect(f, site::MemberClimate)
    return [sum(site.shares[m, t] * f(view(site.weather[m], :, t))
                for m in eachindex(site.weather)) for t in axes(site.shares, 2)]
end

"""One differentiable training mean from precomputed daily log effects."""
function climate_intercept(effects, panel)
    length(effects) == length(panel) > 0 || throw(ArgumentError("expected one series per location"))
    return sum(eachindex(panel)) do i
        days = panel[i].reference
        sum(view(effects[i], days)) / length(days)
    end / length(panel)
end
