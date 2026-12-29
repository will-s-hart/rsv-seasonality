"""
    climate_recovery(truth, estimates, years; rule...)

Compare one simulated panel and its refit. Each row has an id, day indices
(`days`), daily log climate effects (`effect`), native `week_starts` and
expected activity (`activity`, cases per sentinel or PCR positivity). Days
are the training reference, on the same integer calendar as the year ranges
in `annual_outbreaks`. Re-centre both panels over those days, giving each
location equal weight. There is no location-specific or annual re-centring.

Return a row per location and year. Missing weekly context leaves outbreak
errors missing. Incomplete years have no annual climate error. Match by id
and require identical calendars so omissions cannot change a comparison.
"""
function climate_recovery(truth, estimates, years; rule...)
    !isempty(truth) && length(truth) == length(estimates) &&
        allunique(r.id for r in truth) && allunique(r.id for r in estimates) ||
        throw(ArgumentError("expected matching panels of unique locations"))
    by_id = Dict(r.id => r for r in estimates)
    for r in truth
        haskey(by_id, r.id) || throw(ArgumentError("location missing from fit"))
        p = by_id[r.id]
        r.days == p.days && r.week_starts == p.week_starts ||
            throw(ArgumentError("calendar mismatch for $(r.id)"))
        !isempty(r.days) && all(t -> t isa Integer, r.days) && issorted(r.days) && allunique(r.days) &&
            length(r.days) == length(r.effect) == length(p.effect) &&
            all(isfinite, r.effect) && all(isfinite, p.effect) ||
            throw(ArgumentError("invalid daily effects for $(r.id)"))
    end
    centre(panel) = sum(r -> sum(r.effect) / length(r.effect), panel) / length(panel)
    offset = centre([by_id[r.id] for r in truth]) - centre(truth)
    return reduce(vcat, map(truth) do r
        p = by_id[r.id]
        counts(s) = annual_outbreaks(s.week_starts, s.activity, years; rule...)
        observed, fitted = counts(r), counts(p)
        map(eachindex(years)) do i
            year, days = years[i]
            idx = searchsortedfirst(r.days, first(days)):searchsortedlast(r.days, last(days))
            rmse = length(idx) == length(days) ?
                sqrt(sum(j -> abs2(p.effect[j] - r.effect[j] - offset), idx) / length(idx)) : missing
            generated_count, fitted_count = observed[i].count, fitted[i].count
            (; id=r.id, year, rmse, generated_count, fitted_count,
               absolute_count_error=abs(fitted_count - generated_count))
        end
    end)
end
