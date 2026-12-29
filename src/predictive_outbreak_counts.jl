function _draw_outbreak_activity(rng, observation::JapanObservation, model::NB2)
    sampled = JapanObservation(sample_reports(rng, model), observation.sites)
    return _outbreak_observed_activity(sampled)
end

function _draw_outbreak_activity(rng, observation::USObservation,
                                 model::Union{BinomialPositivity,BetaBinomialPositivity})
    positives = sample_positives(rng, observation.denominator.tests, model)
    sampled = USObservation(observation.method, positives, observation.denominator)
    return _outbreak_observed_activity(sampled)
end

function _fair_outbreak_count_score(observed, predictive_counts, draws)
    last_threshold = max(observed, maximum(keys(predictive_counts))) - 1
    at_most = 0
    score = 0.0
    for threshold in 0:last_threshold
        at_most += get(predictive_counts, threshold, 0)
        errors = observed <= threshold ? draws - at_most : at_most
        # Estimate the squared threshold error using pairs of distinct draws.
        score += (errors / draws) * ((errors - 1) / (draws - 1))
    end
    return score
end

"""
    predictive_outbreak_counts(rng, week_starts, observations, models, years;
                               draws, rule...)

Compare annual outbreak counts in reported surveillance with the distribution
from independent replicate weekly reports at fixed model parameters. Supply
one observation and model per start in the same native calendar, and the
settings and year ranges for [`annual_outbreaks`](@ref). Use Japan observations
with NB2 models, or US PCR observations with binomial or beta-binomial models.

Each replicate uses the supplied model on each usable week, with the original
sentinel sites or PCR tests. Sampling is independent across weeks conditional
on the models. Cases per sentinel and PCR positivity use the same denominators
and outbreak rule as the original reports. Missing observations or unusable
exposure are unavailable in every replicate. A missing model on a usable week
makes that week unavailable for the prediction alone. Supply already excluded
weeks as missing observations, or omit them. The same full year and surrounding
weeks are required for an annual count in each series.

Return one row per requested year with `observed_count`, `draws` and
`draws_available`. The dictionary `predictive_counts` gives the number of
replicates with each outbreak count, including zero if drawn. Divide each
frequency by `draws_available` to obtain the estimated probability. An
unavailable year has an empty dictionary and no available draws. The observed
count is missing if the observed year lacks coverage.

The `ranked_probability_score` is lower for better predictions. It sums
squared errors in the cumulative probability at each integer threshold. Use
at least two draws so that each squared error can be estimated without
finite-sample bias by multiplying the threshold errors from distinct draws.
The score is missing if either annual count is unavailable. For model
comparisons, pair scores on the same location-years. The score describes
counts in sampled surveillance conditional on fixed parameters.
"""
function predictive_outbreak_counts(rng, week_starts::AbstractVector{<:Integer},
                                    observations::AbstractVector{<:Union{Missing,JapanObservation,
                                                                         USObservation}},
                                    models::AbstractVector{<:Union{Missing,NB2,BinomialPositivity,
                                                                   BetaBinomialPositivity}},
                                    years::AbstractVector{<:Pair}; draws::Integer, rule...)
    Base.require_one_based_indexing(week_starts, observations, models)
    length(week_starts) == length(observations) == length(models) ||
        throw(ArgumentError("supply one observation and model per week start"))
    draws >= 2 && !(draws isa Bool) || throw(ArgumentError("need at least two draws"))

    observed_activity = map(observations) do observation
        ismissing(observation) ? missing : _outbreak_observed_activity(observation)
    end
    observed = annual_outbreaks(week_starts, observed_activity, years; rule...)
    count_histograms = [Dict{Int,Int}() for _ in observed]
    for _ in 1:draws
        sampled_activity = map(observations, models, observed_activity) do observation, model, activity
            (ismissing(activity) || ismissing(model)) && return missing
            return _draw_outbreak_activity(rng, observation, model)
        end
        sampled = annual_outbreaks(week_starts, sampled_activity, years; rule...)
        for (row, histogram) in zip(sampled, count_histograms)
            ismissing(row.count) && continue
            histogram[row.count] = get(histogram, row.count, 0) + 1
        end
    end
    return map(observed, count_histograms) do row, predictive_counts
        draws_available = sum(values(predictive_counts); init=0)
        score = ismissing(row.count) || draws_available < 2 ? missing :
                _fair_outbreak_count_score(row.count, predictive_counts, draws_available)
        return (; row.year, observed_count=row.count, predictive_counts, draws, draws_available,
                ranked_probability_score=score)
    end
end
