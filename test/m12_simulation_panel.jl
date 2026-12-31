using Dates, Random, RSVSeasonality, Statistics, TOML, Test
using RSVSeasonality: TRANSMISSION_SCENARIOS

include("dual_number.jl")
include("../scripts/m12_simulation_panel.jl")
const SimulationPanel = M12SimulationPanel
const SimulationInputs = SimulationPanel.M9FittingInputs
const SimulationFormat = SimulationInputs.M9BundleFormat

@testset "Distinct simulation datasets for smoothing, calibration and evaluation" begin
    smoothing = [only(SimulationPanel.observation_draws(scenario, :smoothing, index))
                 for scenario in TRANSMISSION_SCENARIOS for index in 1:10]
    calibration = [only(SimulationPanel.observation_draws(:monotonic, :calibration, index))
                   for index in 1:100]
    evaluation = [draw for scenario in TRANSMISSION_SCENARIOS
                  for index in 1:(scenario in (:monotonic, :moderate_nonmonotonic) ? 100 : 20)
                  for draw in SimulationPanel.observation_draws(scenario, :evaluation, index)]
    draws = vcat(smoothing, calibration, evaluation)
    @test allunique(getproperty.(draws, :simulation_id))
    @test allunique([SimulationPanel.REPORTING_OFFSET_SEED; getproperty.(draws, :seed)])
    @test all(draw -> draw.reporting == :constant, smoothing)
    @test all(draw -> draw.reporting == :constant, calibration)
    process_seeds = [SimulationPanel.transmission_seed(draw.seed) for draw in draws]
    @test allunique(process_seeds)
    @test isempty(intersect(process_seeds, getproperty.(draws, :seed)))

    max_block = typemax(Int) ÷ 16
    last_variants = SimulationPanel.observation_draws(:monotonic, :evaluation, max_block)
    @test getproperty.(last_variants, :simulation_id) ==
          ["evaluation-monotonic-$max_block",
           "evaluation-monotonic-seasonal-reporting-$max_block",
           "evaluation-monotonic-between-location-reporting-$max_block"]
    @test getproperty.(last_variants, :seed) == 16 * max_block .+ [2, 9, 10]
end

@testset "Stationary daily local transmission residual" begin
    rng = Xoshiro(42)
    innovations = randn(rng, 2)
    effect = RSVSeasonality.local_log_transmission(Xoshiro(42), 2; sd=0.1, correlation_days=28)
    correlation = exp(-1 / 28)
    @test effect[1] ≈ 0.1 * innovations[1]
    @test effect[2] ≈ correlation * effect[1] + 0.1 * sqrt(1 - correlation^2) * innovations[2]
    draw(time) = RSVSeasonality.local_log_transmission(Xoshiro(42), 2; sd=0.1, correlation_days=time)
    mixed = draw(Dual(28.0, 1.0))
    @test value.(mixed) ≈ effect
    @test derivative(mixed[2]) ≈ only(central_difference_gradient(x -> draw(only(x))[2], [28.0]))
    @test_throws ArgumentError RSVSeasonality.local_log_transmission(rng, 2; sd=0.1, correlation_days=0)
end

function simulation_panel_week(start, i, denominator, count; split=:train)
    return SimulationInputs.NativeWeek(start, start + Day(6), (7i - 6):7i, year(start + Day(3)),
        string(i), count, denominator, true, ismissing(count) ? "suppressed" : "present", split)
end

function simulation_panel_location(id, country, location_index)
    dates = SimulationFormat.FIRST_DAY[country]:Day(1):SimulationFormat.LAST_DAY
    n = length(dates)
    vector(values) = SimulationInputs.DailyValues(values)
    population = vector(1_000_000 * location_index .+ (0:n))
    births = vector(fill(50, n))
    days = 1:n
    start = SimulationFormat.day_index(SimulationPanel.REFERENCE_START, first(dates))
    temperature = 6 .+ location_index .+ days ./ 300
    temperature[1:(start - 1)] .= 1000 # Drives the mean if opening days leak into the reference.
    humidity = 2 .+ location_index .+ days ./ 1000
    precipitation = location_index .+ days ./ 100
    jp = country == "JP"
    function member(member_id, shift, shares)
        return SimulationInputs.MemberWeather(member_id, vector(temperature .+ shift),
            vector(humidity .- shift / 2), vector(precipitation .+ shift),
            vector(vcat(population[1:n] .* shares, population[end] * shares[end])), vector(shares))
    end
    shares = 0.7 .- days ./ 10_000
    members = jp ? [member(id, 0, ones(n))] : [member("US-09", 0, shares), member("US-23", 2, 1 .- shares)]
    exposure = jp ? 200 : 100 * location_index
    weeks = [simulation_panel_week(day, i, exposure, jp ? 987_654 : 1;
                                   split=i == 1 ? missing : :train)
             for (i, day) in enumerate(SimulationFormat.native_week_starts(country))]
    if !jp
        weeks[2] = simulation_panel_week(weeks[2].start_date, 2, 0, 0)
        weeks[3] = simulation_panel_week(weeks[3].start_date, 3, 2 * exposure, missing)
        weeks[4] = simulation_panel_week(weeks[4].start_date, 4, missing, missing)
    end
    coverage = SimulationInputs.LocationCoverage(261, 261, 0, 0, 0, 0, 0,
                                                 population[end], "available", "")
    return SimulationInputs.FittingLocation(id, country, id, id,
        jp ? "japan_diagnosis" : "cdc_mmwr", dates, weeks, population, births, members, coverage)
end

@testset "M12 generating inputs and synthetic surveillance" begin
    pins = joinpath(SimulationPanel.ROOT, SimulationPanel.PILOT_PINS)
    settings = TOML.parsefile(joinpath(pins, "run.toml"))
    parameters = TOML.parsefile(joinpath(pins, "parameters.toml"))
    locations = [simulation_panel_location(id, country, i) for (i, (id, country)) in
                 enumerate((("JP-01", "JP"), ("JP-36", "JP"), ("JP-47", "JP"),
                            ("hhs1", "US"), ("hhs5", "US")))]
    input_bundle = SimulationInputs.FittingBundle("synthetic", locations)
    panel = SimulationPanel.generating_inputs(input_bundle, :monotonic, parameters, settings)
    @test length(panel.inputs) == 5
    @test panel.waning ≈ 1 - exp(-1 / 300)
    for input in panel.inputs
        @test length(input.initial.prehistory) == 40
        @test input.importation ≈ 2e-6 * first(input.demography.population)
        @test input.dispersion == parameters[input.loc.country_code == "JP" ?
                                             "japan_nb2_shape" : "pcr_concentration"]
        @test !hasproperty(input.transmission, :local_log_residual)
    end
    @test SimulationPanel.calendar_phase(Date(2013, 1, 1)) == 0
    # Scaling and centring use the same common dates and daily state shares.
    refday = SimulationFormat.day_index(Date(2013, 1, 1), first(locations[1].dates))
    means = [mean(sum(member.temperature_c[day] * member.population_share[day]
                      for member in loc.members) for day in eachindex(loc.dates)
                  if loc.dates[day] >= Date(2013, 1, 1))
             for loc in locations]
    @test panel.reference.temperature_c.centre ≈ mean(means)
    centred_means = map(panel.inputs) do input
        start = SimulationFormat.day_index(Date(2013, 1, 1), first(input.loc.dates))
        mean(input.transmission.climate_effect[start:end])
    end
    @test abs(mean(centred_means)) < 1e-13
    @test abs(panel.inputs[1].transmission.climate_effect[refday - 1]) > 1
    rainfall = SimulationPanel.generating_inputs(input_bundle, :monotonic_rainfall, parameters, settings)
    mm = first(first(locations).members).precipitation_mm
    rainfall_effect = first(rainfall.inputs).transmission.climate_effect
    monotonic_effect = first(panel.inputs).transmission.climate_effect
    @test (rainfall_effect[end] - monotonic_effect[end]) -
          (rainfall_effect[refday] - monotonic_effect[refday]) ≈
          log(1.10) * (mm[end] - mm[refday]) / rainfall.reference.precipitation_mm.sd

    change = SimulationPanel.generating_inputs(input_bundle, :japan_baseline_change, parameters, settings)
    for (input, expected) in zip(change.inputs[1:3],
                                  (Date(2016, 7, 4), Date(2017, 7, 3), Date(2016, 7, 4)))
        @test input.change_date == expected
        day = SimulationFormat.day_index(expected, first(input.loc.dates))
        @test exp(input.transmission.baseline[day] - input.transmission.baseline[day - 1]) ≈ 1.18
    end
    @test all(input -> isnothing(input.change_date) && all(==(input.transmission.baseline[1]),
              input.transmission.baseline), change.inputs[4:5])

    native_exposures = [simulation_panel_week(start, i, tests, 0; split=missing)
                        for (i, (start, tests)) in enumerate(((Date(2012, 12, 30), 9000),
                            (Date(2015, 12, 27), 200), (Date(2016, 1, 3), 600),
                            (Date(2016, 1, 10), 0), (Date(2017, 12, 31), 9000)))]
    @test SimulationPanel.pcr_median((; id="fixture", weeks=native_exposures)) == 400
    for (country, ids) in SimulationPanel.DONORS
        group = [input for input in panel.inputs if input.loc.country_code == country]
        offsets = [input.reporting_offset for input in group]
        @test maximum(offsets) - minimum(offsets) ≈ log(2)
        donor_rates = [parameters["locations"][id]["reporting_scale"] *
                       first(input_bundle[id].population) / get(panel.pcr_medians, id, 1) for id in ids]
        for input in group
            @test input.rate * first(input.loc.population) / get(panel.pcr_medians, input.loc.id, 1) ≈
                  sqrt(prod(donor_rates))
        end
    end

    draws = SimulationPanel.observation_draws(:monotonic, :evaluation, 1)
    calibration = only(SimulationPanel.observation_draws(:monotonic, :calibration, 1))
    @test [draw.seed for draw in draws] == [18, 25, 26]
    @test calibration.seed == 16
    @test allunique([draw.simulation_id for draw in [draws; calibration]])
    @test_throws ArgumentError SimulationPanel.observation_draws(:flat, :calibration, 1)

    noisy_panel(draw) = SimulationPanel.generating_inputs(input_bundle, :monotonic, parameters, settings;
        process_seed=SimulationPanel.transmission_seed(draw.seed))
    study_panel = noisy_panel(first(draws))
    calibration_panel = noisy_panel(calibration)
    repeated_panel = noisy_panel(first(draws))
    for (legacy, noisy, fresh, repeated) in zip(panel.inputs, study_panel.inputs, calibration_panel.inputs,
                                                repeated_panel.inputs)
        @test noisy.dispersion == fresh.dispersion ==
            (noisy.loc.country_code == "JP" ? SimulationPanel.WEEKLY_REPORT_DISPERSION.japan :
             SimulationPanel.WEEKLY_REPORT_DISPERSION.us)
        @test noisy.transmission.local_log_residual != fresh.transmission.local_log_residual
        @test noisy.transmission.local_log_residual == repeated.transmission.local_log_residual
        @test noisy.transmission.climate_effect == legacy.transmission.climate_effect
        @test noisy.transmission.log_reproduction ≈
            legacy.transmission.log_reproduction .+ noisy.transmission.local_log_residual
    end
    @test study_panel.inputs[1].transmission.local_log_residual != study_panel.inputs[2].transmission.local_log_residual

    panel = study_panel
    loc = panel.inputs[4]
    simulate() = SimulationPanel.simulate_location(panel, loc, draws, [Xoshiro(draw.seed) for draw in draws])
    result = simulate()
    main, seasonal, varying = result.surveillance
    @test result.trajectory === main.trajectory === seasonal.trajectory === varying.trajectory
    @test population_balance_error(result.trajectory, loc.demography) < 1e-12
    @test main.weekly[1].reporting_signal < seasonal.weekly[1].reporting_signal
    @test main.weekly[14].reporting_signal > seasonal.weekly[14].reporting_signal
    @test varying.weekly[1].reporting_signal ≈ main.weekly[1].reporting_signal * exp(loc.reporting_offset)
    @test main.weekly[2].observation.positives == 0
    @test isequal(getproperty.(main.weekly, :observation), getproperty.(first(simulate().surveillance).weekly, :observation))

    mktempdir() do directory
        path = joinpath(directory, "weekly.csv")
        open(path, "w") do io
            SimulationPanel.csv_row(io, SimulationFormat.WEEKLY_COLUMNS...)
            for (week, row) in zip(loc.loc.weeks, main.weekly)
                SimulationPanel.write_week(io, loc.loc, week, row)
            end
        end
        weeks = SimulationInputs.read_weeks(path, ["hhs1"], Dict("hhs1" => "US"))["hhs1"]
        @test isequal(getproperty.(weeks, :denominator), getproperty.(loc.loc.weeks, :denominator))
        @test isequal(getproperty.(weeks, :split), getproperty.(loc.loc.weeks, :split))
        @test ismissing(weeks[1].source_outlier)
        @test weeks[2].count === 0
        @test ismissing(weeks[3].count) && weeks[3].denominator > 0
        @test ismissing(weeks[4].count) && ismissing(weeks[4].denominator)
        @test all(zip(loc.loc.weeks, weeks)) do (original, synthetic)
            ismissing(SimulationInputs.weekly_observation(loc.loc, original)) ==
            ismissing(SimulationInputs.weekly_observation(loc.loc, synthetic))
        end
    end
end
