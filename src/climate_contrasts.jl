# A region-day contributes at most one day of evidence, split across
# members by population. A large number of states cannot establish recurrence
# across multiple fitted locations. Require joint, not marginal, coverage.
function _climate_coverage(panel, point, radius, minimum_days, minimum_locations)
    days = map(panel) do site
        total = zero(eltype(site.shares))
        for t in site.reference_days, m in axes(site.weather, 1)
            if all(j -> abs(site.weather[m, t][j] - point[j]) <= radius, eachindex(point))
                total += site.shares[m, t]
            end
        end
        total
    end
    locations = count(>=(minimum_days), days)
    return (; point, days, locations, supported=locations >= minimum_locations)
end

"""
    climate_rises(surface, panel; radius=0.25, minimum_days=14, minimum_locations=2)

Evaluate a shared log climate effect at the paired training means and one
standard deviation below and above both. Hold optional standardised rainfall
at zero. Each point requires enough nearby reference weather in all input
dimensions. Pass the standardised `rows` from `prepare_climate_panel` as `panel`.
Return proportional changes in reproduction potential and the three support
summaries. A missing estimate or inadequate coverage leaves detection
unresolved. This three-point comparison does not locate a global minimum.
"""
function climate_rises(surface, panel; radius=0.25, minimum_days=14, minimum_locations=2)
    isempty(panel) && throw(ArgumentError("no retained locations"))
    0 < radius < 0.5 && isfinite(minimum_days) && minimum_days > 0 &&
        minimum_locations isa Integer && minimum_locations > 0 ||
        throw(ArgumentError("invalid joint weather coverage rule"))
    n = length(first(first(panel).weather))
    all(s -> length(first(s.weather)) == n, panel) ||
        throw(ArgumentError("all locations must supply the same weather variables"))
    coverage = map((-1, 0, 1)) do level
        point = n == 3 ? [level, level, 0] : [level, level]
        _climate_coverage(panel, point, radius, minimum_days, minimum_locations)
    end
    estimates = map(c -> c.supported ? surface(c.point) : missing, coverage)
    cold, middle, hot = estimates
    valid(x) = !ismissing(x) && isfinite(x)
    rise(x) = valid(middle) && valid(x) ? expm1(x - middle) : missing
    cold_rise, hot_rise = rise(cold), rise(hot)
    detected = valid(cold_rise) && valid(hot_rise) ? cold_rise > 0 && hot_rise > 0 : missing
    return (; coverage, estimates, cold_rise, hot_rise, supported_interior_minimum=detected)
end
