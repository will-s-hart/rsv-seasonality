"""
    training_reports(weights, features, demography, model, delay;
                     intercept, susceptible_fraction, prehistory_daily_fraction,
                     log_reporting, waning, importation_fraction, prehistory_days=40,
                     reject_excess_exits=false)

Expected daily reported infections for a native-start training trajectory.
`features` has one row per fixed climate feature and one column per model day;
it must already use the frozen training transformation and reference centring.
The opening fractions use the first resident population, with constant daily
infection prehistory (oldest first). Reporting is a local multiplicative scale.
Advance every day; select likelihood weeks separately, without resetting state.
Returns daily reports and the trajectory so callers can audit its opening and
population balance. All fitted numerical arguments retain their element type.
Pass `reject_excess_exits=true` to propagate an infeasible renewal trial as `nothing`.
"""
function training_reports(weights::AbstractVector{<:Real}, features::AbstractMatrix{<:Real},
                          demography::Demography, model::RenewalModel, delay::DiscreteDelay;
                          intercept, susceptible_fraction, prehistory_daily_fraction,
                          log_reporting, waning, importation_fraction, prehistory_days=40,
                          reject_excess_exits=false)
    size(features) == (length(weights), model_days(demography)) ||
        throw(ArgumentError("features must cover every native model day"))
    0 <= susceptible_fraction <= 1 || throw(ArgumentError("invalid susceptible fraction"))
    prehistory_daily_fraction >= 0 || throw(ArgumentError("invalid prehistory fraction"))
    population = first(demography.population)
    initial = InitialState(susceptible_fraction * population,
                          fill(prehistory_daily_fraction * population, prehistory_days))
    log_reproduction = if isempty(weights)
        fill(intercept, size(features, 2))
    else
        [intercept + sum(weights[k] * features[k, t] for k in eachindex(weights))
         for t in axes(features, 2)]
    end
    trajectory = simulate_renewal(model, log_reproduction, demography, initial;
                                 waning, importation=importation_fraction * population, reject_excess_exits)
    isnothing(trajectory) && return nothing
    daily = exp(log_reporting) .* delayed_infections(trajectory, delay)
    return (; daily, trajectory)
end
