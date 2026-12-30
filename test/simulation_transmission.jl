using RSVSeasonality: TRANSMISSION_SCENARIOS, simulation_climate_effect, simulation_climate_centre,
    simulation_transmission, simulation_replicate

@testset "Synthetic daily transmission scenarios" begin
    weather = [-1.0 0 1 -1 1 3;
               -1.0 0 1  1 -1 1;
                 0.0 0 0  1 -1 0]
    effects = Dict(scenario => simulation_climate_effect(scenario, weather)
                   for scenario in TRANSMISSION_SCENARIOS)

    @test all(iszero, effects[:flat])
    @test all(iszero, effects[:calendar])
    @test exp.(effects[:monotonic][1:3]) ≈ [1.20, 1, 1 / 1.20]
    @test effects[:japan_baseline_change] == effects[:monotonic]
    @test exp.(effects[:monotonic_rainfall] .- effects[:monotonic]) ≈
          [1, 1, 1, 1.10, 1 / 1.10, 1]
    @test exp.(effects[:moderate_nonmonotonic][1:3]) ≈ [1.20, 1, 1.20]
    @test 1.20 < exp(effects[:moderate_nonmonotonic][6]) < 1.20^2
    @test effects[:temperature_humidity_interaction][1] > effects[:temperature_humidity_interaction][4]
    @test effects[:temperature_humidity_interaction][3] > effects[:temperature_humidity_interaction][5]
    @test exp(effects[:temperature_humidity_interaction][3]) ≈ 1.05
    @test argmax(effects[:warm_humid_peak]) == 3
    @test exp(effects[:warm_humid_peak][3] - effects[:warm_humid_peak][2]) ≈ 1.20
    # At fixed humidity even a quadratic with a temperature-by-humidity term
    # has zero third differences on equally spaced temperatures.
    slice = simulation_climate_effect(:warm_humid_peak, [-1.0 0 1 2; 1.0 1 1 1])
    @test abs(only(diff(diff(diff(slice))))) > 0.01

    @test_throws ArgumentError simulation_climate_effect(:unknown, weather)
    @test_throws ArgumentError simulation_climate_effect(:monotonic_rainfall, weather[1:2, :])
    @test simulation_climate_effect(:monotonic, [weather[1:2, :]; fill(NaN, 1, 6)]) ==
          effects[:monotonic]
    @test_throws ArgumentError simulation_climate_effect(:monotonic, [NaN; 0.0;;])
    @test_throws ArgumentError simulation_climate_effect(:moderate_nonmonotonic, weather; moderate_multiplier=1)
end

@testset "Centred climate, regional effects and baseline change" begin
    weather = [-1.0 0 1; -1.0 0 1]
    mild = zeros(2, 3)
    shares = [0.25 0.5 0.75; 0.75 0.5 0.25]
    regional = simulation_climate_effect(:moderate_nonmonotonic, [weather, mild], shares)
    @test regional ≈ log(1.20) .* [0.25, 0, 0.75]
    averaged_weather = weather .* shares[1:1, :]
    @test regional[1] > simulation_climate_effect(:moderate_nonmonotonic, averaged_weather)[1]
    @test_throws ArgumentError simulation_climate_effect(:moderate_nonmonotonic, [weather, mild], ones(2, 3))

    # The reference contains a shorter series for a second location. Equal
    # site weights are needed even when the numbers of days differ.
    local_reference = simulation_climate_effect(:moderate_nonmonotonic, weather[:, [1]])
    centre = simulation_climate_centre([regional, local_reference])
    @test centre ≈ (sum(regional) / length(regional) + only(local_reference)) / 2
    @test_throws ArgumentError simulation_climate_centre([Float64[]])

    log_baseline = log(1.6)
    centred = simulation_transmission(:moderate_nonmonotonic, regional;
        country_code="US", log_baseline, climate_centre=centre)
    @test centred.climate_effect ≈ regional .- centre
    @test centred.log_reproduction ≈ log_baseline .+ centred.climate_effect

    monotonic = simulation_climate_effect(:monotonic, weather)
    climate_centre = simulation_climate_centre([monotonic])
    change = (first_day=2, multiplier=1.18)
    baseline = simulation_transmission(:monotonic, monotonic; country_code="JP", log_baseline, climate_centre)
    japan = simulation_transmission(:japan_baseline_change, monotonic;
        country_code="JP", log_baseline, climate_centre, baseline_change=change)
    us = simulation_transmission(:japan_baseline_change, monotonic; country_code="US", log_baseline, climate_centre)
    @test japan.climate_effect == us.climate_effect == baseline.climate_effect
    @test us.log_reproduction == baseline.log_reproduction
    @test exp.(japan.log_reproduction .- baseline.log_reproduction) ≈ [1, 1.18, 1.18]
    for (first_day, ratio) in ((-1, 1.18), (4, 1.0))
        shifted = simulation_transmission(:japan_baseline_change, monotonic; country_code="JP", log_baseline,
            climate_centre, baseline_change=(first_day=first_day, multiplier=1.18))
        @test exp.(shifted.log_reproduction .- baseline.log_reproduction) ≈ fill(ratio, 3)
    end
    @test_throws ArgumentError simulation_transmission(:japan_baseline_change, monotonic;
        country_code="JP", log_baseline, climate_centre)
    @test_throws ArgumentError simulation_transmission(:japan_baseline_change, monotonic;
        country_code="US", log_baseline, climate_centre, baseline_change=change)
    @test_throws ArgumentError simulation_transmission(:monotonic, monotonic;
        country_code="JP", log_baseline, climate_centre, baseline_change=change)

    # The true climate effect is zero in both scenarios regardless of weather.
    constant = simulation_transmission(:flat, monotonic; country_code="JP", log_baseline, climate_centre)
    calendar = simulation_transmission(:calendar, monotonic; country_code="JP", log_baseline, climate_centre,
        calendar_phase=[0, pi / 2, pi])
    @test exp.(constant.log_reproduction) ≈ fill(1.6, 3)
    @test all(iszero, calendar.climate_effect)
    @test exp.(calendar.log_reproduction .- log_baseline) ≈ [1.10 * 1.15, 1 / 1.15, 1.15 / 1.10]
    @test_throws ArgumentError simulation_transmission(:calendar, monotonic; country_code="JP", log_baseline,
        climate_centre, calendar_phase=[0.0])

    model = RenewalModel(DiscreteDelay([1.0]; first_lag=1), DiscreteDelay([1.0]; first_lag=2))
    demography = constant_demography(1000, 3)
    initial = InitialState(800, [1.0, 1.0])
    unchanged = daily_infections(simulate_renewal(model, baseline.log_reproduction, demography, initial))
    shifted = daily_infections(simulate_renewal(model, japan.log_reproduction, demography, initial))
    @test shifted[1] == unchanged[1]
    @test shifted[2] > unchanged[2]
end

@testset "Generic scenario arithmetic" begin
    weather = Float32[-1 0 1; -1 0 1]
    effects = simulation_climate_effect(:moderate_nonmonotonic, weather; moderate_multiplier=1.20f0)
    @test eltype(effects) == Float32
    @test simulation_climate_centre([effects]) isa Float32
    @test simulation_climate_effect(:warm_humid_peak, BigFloat.(weather);
        warm_peak_multiplier=big"1.20") isa Vector{BigFloat}

    function loss(parameters)
        weather = [-1.0 0 1; -1.0 0 1]
        effects = simulation_climate_effect(:moderate_nonmonotonic, [weather, reverse(weather; dims=2)],
            [0.25 0.5 0.75; 0.75 0.5 0.25]; moderate_multiplier=parameters[1])
        centre = simulation_climate_centre([effects[1:2]])
        daily = simulation_transmission(:moderate_nonmonotonic, effects; country_code="US",
            log_baseline=parameters[2], climate_centre=centre)
        return sum(exp, daily.log_reproduction)
    end
    parameters = [1.20, log(1.6)]
    @test dual_gradient(loss, parameters) ≈ central_difference_gradient(loss, parameters) rtol=1e-6
end

@testset "Replicate seed bounds and stable calibration and evaluation IDs" begin
    max_block = typemax(Int) ÷ 16
    @test simulation_replicate(:monotonic, :calibration, max_block) ==
          (simulation_id="calibration-monotonic-$max_block", seed=16 * max_block)
    legacy_scenarios = (:flat, :monotonic, :monotonic_rainfall, :japan_baseline_change,
                        :moderate_nonmonotonic, :temperature_humidity_interaction, :warm_humid_peak, :calendar)
    for (ordinal, scenario) in enumerate(legacy_scenarios)
        @test simulation_replicate(scenario, :evaluation, max_block) ==
              (simulation_id="evaluation-$scenario-$max_block", seed=16 * max_block + ordinal)
        max_index = (max_block - ordinal) ÷ length(legacy_scenarios) + 1
        first_draw = simulation_replicate(scenario, :smoothing, 1)
        @test first_draw == (simulation_id="smoothing-$scenario-1", seed=16 * ordinal + 11)
        last_seed = simulation_replicate(scenario, :smoothing, big(max_index)).seed
        @test 16 * (max_block - 7) <= last_seed <= typemax(Int)
        @test mod(last_seed, 16) == 11
        @test_throws ArgumentError simulation_replicate(scenario, :smoothing, max_index + 1)
    end
    for role in (:calibration, :evaluation)
        @test_throws ArgumentError simulation_replicate(:monotonic, role, max_block + 1)
    end
    for role in (:smoothing, :calibration, :evaluation), index in (0, -1, true, typemax(UInt128))
        @test_throws ArgumentError simulation_replicate(:monotonic, role, index)
    end
    @test_throws ArgumentError simulation_replicate(:flat, :calibration, 1)
    @test_throws ArgumentError simulation_replicate(:monotonic, :other, 1)
    @test_throws ArgumentError simulation_replicate(:other, :smoothing, 1)
end
