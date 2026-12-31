const TRANSMISSION_SCENARIOS = (
    :flat, :monotonic, :monotonic_rainfall, :japan_baseline_change,
    :moderate_nonmonotonic, :temperature_humidity_interaction, :warm_humid_peak, :calendar,
)

function _check_transmission_scenario(scenario)
    scenario in TRANSMISSION_SCENARIOS || throw(ArgumentError("unknown transmission scenario: $scenario"))
end

function _log_increase(multiplier::Real)
    isfinite(multiplier) && multiplier > 1 ||
        throw(ArgumentError("a reproduction multiplier must be finite and greater than one"))
    return log(multiplier)
end

"""
    simulation_climate_effect(scenario, weather; multipliers...)
    simulation_climate_effect(scenario, member_weather, population_shares; multipliers...)

Uncentred daily log climate effects. Columns of `weather` are model days.
Rows are temperature, specific humidity and, for `:monotonic_rainfall`, rainfall.
Supply standardised weather on a single declared scale from the reference
period, including the weather used to compute the centre.

For an HHS region, pass one weather matrix per member and a matrix of
daily population shares (member by day, in the same order), as supplied
by the fitting bundle. Evaluate the response at each member's weather
before taking the weighted mean of log effects.
"""
function simulation_climate_effect(scenario::Symbol, weather::AbstractMatrix{<:Real};
                                   monotonic_multiplier::Real=1.20, rainfall_multiplier::Real=1.10,
                                   moderate_multiplier::Real=1.20, interaction_multiplier::Real=1.05,
                                   warm_peak_multiplier::Real=1.20)
    _check_transmission_scenario(scenario)
    size(weather, 1) in (2, 3) && size(weather, 2) > 0 ||
        throw(ArgumentError("supply temperature and specific humidity for at least one model day"))
    temperature, humidity = view(weather, 1, :), view(weather, 2, :)
    if scenario in (:flat, :calendar)
        return zero.(temperature)
    end
    all(isfinite, temperature) && all(isfinite, humidity) ||
        throw(ArgumentError("climate inputs must be finite"))
    if scenario in (:monotonic, :monotonic_rainfall, :japan_baseline_change)
        slope = -_log_increase(monotonic_multiplier) / 2
        monotonic = slope .* (temperature .+ humidity)
        if scenario == :monotonic_rainfall
            size(weather, 1) == 3 || throw(ArgumentError("the rainfall scenario requires standardised rainfall"))
            rainfall = view(weather, 3, :)
            all(isfinite, rainfall) || throw(ArgumentError("rainfall must be finite"))
            return monotonic .+ _log_increase(rainfall_multiplier) .* rainfall
        end
        return monotonic
    elseif scenario == :moderate_nonmonotonic
        distance = (temperature .* temperature .+ humidity .* humidity) ./ 2
        # Limit the rise at more extreme weather to twice the reference log contrast.
        return 2 .* _log_increase(moderate_multiplier) .* (distance ./ (1 .+ distance))
    elseif scenario == :temperature_humidity_interaction
        return _log_increase(interaction_multiplier) .* temperature .* humidity
    end

    # A localised peak one reference SD above the centre in both coordinates.
    # Normalise the peak-to-centre contrast to the specified multiplier.
    distance = ((temperature .- 1) .* (temperature .- 1) .+
                (humidity .- 1) .* (humidity .- 1)) ./ 2
    height = _log_increase(warm_peak_multiplier)
    return (height / -expm1(-one(height))) .* exp.(-distance)
end

function simulation_climate_effect(scenario::Symbol, member_weather::AbstractVector{<:AbstractMatrix},
                                   population_shares::AbstractMatrix{<:Real}; multipliers...)
    members, days = size(population_shares)
    members == length(member_weather) && members > 0 && days > 0 &&
        all(weather -> size(weather, 2) == days, member_weather) ||
        throw(ArgumentError("population shares must align with the member weather matrices"))
    all(share -> isfinite(share) && share >= 0, population_shares) &&
        all(shares -> isapprox(sum(shares), 1), eachcol(population_shares)) ||
        throw(ArgumentError("daily population shares must be nonnegative and sum to one"))

    effects = [simulation_climate_effect(scenario, weather; multipliers...) for weather in member_weather]
    return [sum(effects[member][day] * population_shares[member, day] for member in 1:members)
            for day in 1:days]
end

"""
    simulation_climate_centre(reference_effects)

Average reference-period log effects with equal weights on locations and on
days within each location. Supply one vector per location after any state
aggregation. Reuse this centre for every simulated location and period.
"""
function simulation_climate_centre(reference_effects::AbstractVector{<:AbstractVector})
    !isempty(reference_effects) &&
        all(effect -> !isempty(effect) && all(isfinite, effect), reference_effects) ||
        throw(ArgumentError("each reference location needs finite climate effects over at least one day"))
    return sum(effect -> sum(effect) / length(effect), reference_effects) / length(reference_effects)
end

"""
    simulation_transmission(scenario, daily_climate; log_baseline, climate_centre, country_code,
                            baseline_change=nothing, calendar_phase=nothing,
                            calendar_amplitudes=(log(1.10), log(1.15)))

Construct daily log reproduction potential for `simulate_renewal`, using
the raw `daily_climate` and its common reference mean `climate_centre`.
Return the climate, baseline and calendar contributions and their sum.

For `:japan_baseline_change` in Japan, supply
`baseline_change=(first_day=..., multiplier=...)`, using the first changed
model-day index (day 1 is the first day of the vector). The change may fall
before or after the supplied window. For `:calendar`, supply annual phases in
radians, with phase zero in early January. Its amplitudes are the coefficients
of the annual and semiannual cosines. Use country codes `"JP"` or `"US"`.
"""
function simulation_transmission(scenario::Symbol, daily_climate::AbstractVector{<:Real};
                                 log_baseline::Real, climate_centre::Real, country_code::AbstractString,
                                 baseline_change=nothing, calendar_phase=nothing,
                                 calendar_amplitudes::Tuple{Real,Real}=(log(1.10), log(1.15)))
    _check_transmission_scenario(scenario)
    country_code in ("JP", "US") || throw(ArgumentError("country code must be JP or US"))
    !isempty(daily_climate) && isfinite(log_baseline) && isfinite(climate_centre) &&
        all(isfinite, daily_climate) || throw(ArgumentError("supply finite daily climate, centre and baseline"))
    climate_effect = if scenario in (:flat, :calendar)
        zero.(daily_climate)
    else
        daily_climate .- climate_centre
    end

    baseline = fill(log_baseline, length(climate_effect))
    if scenario == :japan_baseline_change && country_code == "JP"
        baseline_change isa NamedTuple && haskey(baseline_change, :first_day) &&
            haskey(baseline_change, :multiplier) && baseline_change.first_day isa Integer &&
            !(baseline_change.first_day isa Bool) && baseline_change.multiplier isa Real ||
            throw(ArgumentError("supply the first changed model day and a reproduction multiplier for Japan"))
        increment = _log_increase(baseline_change.multiplier)
        baseline = [day >= baseline_change.first_day ? log_baseline + increment : log_baseline + zero(increment)
                    for day in 1:length(climate_effect)]
    elseif baseline_change !== nothing
        throw(ArgumentError("a baseline change applies only to the Japan baseline-change scenario in Japan"))
    end

    calendar_effect = if scenario == :calendar
        calendar_phase isa AbstractVector{<:Real} &&
            length(calendar_phase) == length(climate_effect) && all(isfinite, calendar_phase) &&
            all(isfinite, calendar_amplitudes) || throw(ArgumentError("supply finite calendar phases and amplitudes"))
        annual, semiannual = calendar_amplitudes
        annual .* cos.(calendar_phase) .+ semiannual .* cos.(2 .* calendar_phase)
    else
        calendar_phase === nothing || throw(ArgumentError("calendar phase applies only to the calendar scenario"))
        zero.(climate_effect)
    end
    log_reproduction = baseline .+ climate_effect .+ calendar_effect
    return (; log_reproduction, climate_effect, baseline, calendar_effect)
end

"""
    local_log_transmission(rng, days; sd, correlation_days)

Draw a stationary daily Gaussian process for an additive term in log
reproduction potential. `sd` is the marginal standard deviation and
`correlation_days` is the lag at which the autocorrelation is `exp(-1)`.
"""
function local_log_transmission(rng, days::Integer; sd::Real, correlation_days::Real)
    days > 0 && isfinite(sd) && sd >= 0 && isfinite(correlation_days) && correlation_days > 0 ||
        throw(ArgumentError("require positive days and correlation time, and nonnegative finite SD"))
    persistence = exp(-inv(correlation_days))
    innovation_sd = sd * sqrt(-expm1(-2 / correlation_days))
    initial = sd * randn(rng)
    T = promote_type(typeof(initial), typeof(persistence), typeof(innovation_sd))
    effect = Vector{T}(undef, days)
    effect[1] = initial
    for day in 2:days
        effect[day] = persistence * effect[day - 1] + innovation_sd * randn(rng)
    end
    return effect
end

"""
    simulation_replicate(scenario, role, index)

A stable identifier and RNG seed for a simulation replicate. Use distinct RNG
instances seeded independently from these values. The `:smoothing` and
`:evaluation` roles support every scenario. Only the plain monotonic scenario
may use `:calibration` to calibrate the detection cutoff. `index` starts at one
within each scenario and role. Replicate counts are set separately.
"""
function simulation_replicate(scenario::Symbol, role::Symbol, index::Integer)
    _check_transmission_scenario(scenario)
    role in (:smoothing, :calibration, :evaluation) ||
        throw(ArgumentError("unknown simulation role: $role"))
    (role != :calibration || scenario == :monotonic) ||
        throw(ArgumentError("only the plain monotonic scenario can be used for calibration"))

    # Each block of 16 seeds reserves 0–10 for calibration and evaluation,
    # including both evaluation reporting variants. Assign residue 11 to
    # smoothing, with one block per scenario and index. Block zero is unused
    # by replicates (seed 11 is already used for fixed reporting offsets).
    scenario_ordinal = findfirst(==(scenario), TRANSMISSION_SCENARIOS)
    max_block = typemax(Int) ÷ 16
    max_index = role == :smoothing ?
        (max_block - scenario_ordinal) ÷ length(TRANSMISSION_SCENARIOS) + 1 : max_block
    !(index isa Bool) && 0 < index <= max_index ||
        throw(ArgumentError("replicate index must be a positive integer in the supported seed range"))

    seed = if role == :smoothing
        block = length(TRANSMISSION_SCENARIOS) * (Int(index) - 1) + scenario_ordinal
        16 * block + 11
    else
        stream = role == :calibration ? 0 : scenario_ordinal
        16 * Int(index) + stream
    end
    return (; simulation_id="$role-$scenario-$index", seed)
end

"""
    observation_draws(scenario, role, index)

Identifiers and independent seeds for the surveillance draws of one transmission
replicate. Monotonic evaluation also draws both alternative reporting variants
from the same underlying infection history.
"""
function observation_draws(scenario, role, index)
    replicate = simulation_replicate(scenario, role, index)
    draws = [(; replicate..., reporting=:constant)]
    if scenario == :monotonic && role == :evaluation
        for (variant, stream) in ((:seasonal_reporting, 9), (:between_location_reporting, 10))
            label = replace(string(variant), '_' => '-')
            push!(draws, (; simulation_id="$role-$scenario-$label-$index",
                           seed=16 * Int(index) + stream, reporting=variant))
        end
    end
    return draws
end
