module M12ClimateFitAgreement

export compare_climate_fits

const NEAR_BEST_LIKELIHOOD_DROP = 192 // 100

_finite_value(x) = x isa Real && !(x isa Bool) && isfinite(x) ? x : missing
_at(values, key) = _finite_value(get(values, key, missing))

function _coverage(fit, role, weeks, days)
    likelihoods = [_at(fit.weekly_loglikelihood, key) for key in weeks]
    scored_weeks = count(!ismissing, likelihoods)
    extra_weeks = length(fit.weekly_loglikelihood) - count(key -> haskey(fit.weekly_loglikelihood, key), weeks)
    total = if scored_weeks == length(weeks) && extra_weeks == 0
        _finite_value(sum(likelihoods))
    else
        missing
    end
    available_days = count(key -> !ismissing(_at(fit.centred_log_effect, key)), days)
    return (; fit.id, role, fit.qualified, scored_weeks, extra_weeks, available_days,
            loglikelihood=total)
end

function _day_spread(key, near_best, qualified_scores_complete)
    location, date = key
    effects = [_at(fit.centred_log_effect, key) for fit in near_best]
    available_starts = count(!ismissing, effects)
    spread = if qualified_scores_complete && available_starts == length(near_best) && available_starts >= 2
        lo, hi = extrema(effects)
        _finite_value(hi - lo)
    else
        missing
    end
    return (; location, date, available_starts, spread)
end

"""
    compare_climate_fits(weekly_keys, observed_days, candidates; smoothed=nothing)

Compare exports from one main network analysis on a fixed surveillance and
weather panel. Supply calendar keys `(location, week_start)` for all eligible
native weeks and `(location, date)` for all observed weather days to plot.
Choose both calendars before inspecting the candidate fits.

Supply one record per attempted weakly smoothed or unsmoothed start with
fields `id`, `qualified` (Boolean from the fit's convergence checks),
`weekly_loglikelihood` (dictionary of unpenalised surveillance log likelihood
terms), and `centred_log_effect` (dictionary of daily climate effects on log R).
All exports must use the same outcomes, exposures, model specification apart
from smoothing, and observed weather. Use the fitter's common training
reference to centre each trajectory, for example with `regional_climate_effects`.
Keep that centring when exporting a subset of the training days. Supply the
regular smoothed fit separately in the same record format, if available.

Return fit summaries and lazy iterators of plot rows and observed-day spreads.
Include every qualified start with finite scores on exactly the required weeks
and a total within 1.92 of the best such start (the D16 working rule). Every
selected trajectory has a row for every requested day, with missing effects
shown as gaps. Days outside the requested weather calendar are ignored. Show
the smoothed fit separately when it qualifies on the same weeks.

A day's spread is the maximum minus minimum across the selected starts.
Return a missing spread if fewer than two starts qualify within 1.92, any
selected effect is unavailable that day, or a qualified candidate has
incomplete or mismatched weekly scores. The spread describes the alternatives
the search found. Agreement within that set cannot establish identifiability.
`unqualified_higher_likelihood` flags an unresolved search benchmark when an
unqualified candidate has a higher total on the full weekly calendar.
"""
function compare_climate_fits(weekly_keys, observed_days, candidates; smoothed=nothing)
    weeks, days, weak_fits = collect(weekly_keys), collect(observed_days), collect(candidates)
    for (label, keys) in (("eligible weeks", weeks), ("observed weather days", days))
        !isempty(keys) && allunique(keys) ||
            throw(ArgumentError("supply a nonempty, unique calendar of $label"))
    end
    fits = isnothing(smoothed) ? weak_fits : [weak_fits; [smoothed]]
    allunique(fit.id for fit in fits) || throw(ArgumentError("fit IDs must be unique"))

    summaries = map(enumerate(fits)) do (i, fit)
        _coverage(fit, i <= length(weak_fits) ? :candidate : :smoothed, weeks, days)
    end
    ranked = [row.loglikelihood for row in summaries if row.role == :candidate &&
              row.qualified && !ismissing(row.loglikelihood)]
    best = isempty(ranked) ? missing : maximum(ranked)
    fit_summaries = map(summaries) do row
        eligible = row.qualified && !ismissing(row.loglikelihood)
        ranked_candidate = eligible && row.role == :candidate
        drop = ranked_candidate ? best - row.loglikelihood : missing
        near_best = ranked_candidate && row.loglikelihood >= best - NEAR_BEST_LIKELIHOOD_DROP
        (; row..., eligible, loglikelihood_drop=drop, near_best)
    end
    qualified_scores_complete = all(fit_summaries) do row
        row.role == :smoothed || !row.qualified || row.eligible
    end
    unqualified_higher_likelihood = !ismissing(best) && any(fit_summaries) do row
        row.role == :candidate && !row.qualified &&
            !ismissing(row.loglikelihood) && row.loglikelihood > best
    end
    near_best = [fit for (fit, row) in zip(fits, fit_summaries) if row.near_best]
    plot_fits = [(fit, row.role) for (fit, row) in zip(fits, fit_summaries)
                 if row.near_best || (row.role == :smoothed && row.eligible)]
    trajectories = ((; fit_id=fit.id, role, location, date,
                      centred_log_effect=_at(fit.centred_log_effect, (location, date)))
                    for (fit, role) in plot_fits for (location, date) in days)
    daily_spreads = (_day_spread(key, near_best, qualified_scores_complete) for key in days)
    return (; expected_weeks=length(weeks), expected_weather_days=length(days),
            attempted_starts=length(weak_fits), ranked_starts=length(ranked),
            near_best_starts=length(near_best), best_loglikelihood=best,
            qualified_scores_complete, unqualified_higher_likelihood,
            fits=fit_summaries, trajectories, daily_spreads)
end

end
