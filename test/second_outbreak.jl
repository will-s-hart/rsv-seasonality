using Dates
using RSVSeasonality
using RSVSeasonality: remove_hot_humid_rise, second_outbreak_scenarios
using Test

if !isdefined(@__MODULE__, :Dual)
    include("dual_number.jl")
end

@testset "Remove only the jointly hot and humid rise" begin
    temperature = [17.0, 20.0, 20.0, 20.0, 18.0]
    humidity = [9.0, 7.0, 8.5, 8.5, 8.0]
    reference = (; temperature=18.0, humidity=8.0, log_effect=-0.1)
    effect = [0.2, 0.3, 0.4, -0.2, 0.1]
    @test remove_hot_humid_rise(effect, temperature, humidity; reference) ==
          [0.2, 0.3, -0.1, -0.2, -0.1]
    @test ismissing(remove_hot_humid_rise(effect, temperature, humidity; reference=missing))
    @test_throws ArgumentError remove_hot_humid_rise(effect, temperature, humidity[1:3]; reference)

    state_effect = [0.4 0.5; 0.2 0.3]
    state_temperature = [20.0 20.0; 17.0 20.0]
    state_humidity = [9.0 7.0; 9.0 9.0]
    state_population = [3.0 1.0; 1.0 3.0]
    pooled(x) = sum(remove_hot_humid_rise(reshape(x, 2, 2),
                                        state_temperature, state_humidity, state_population;
                                        reference))
    capped = remove_hot_humid_rise(big.(state_effect), state_temperature, state_humidity,
                                  state_population; reference)
    @test eltype(capped) == BigFloat
    @test capped ≈ [-0.025, 0.05] rtol=1e-14
    @test dual_gradient(pooled, vec(state_effect)) ≈
          central_difference_gradient(pooled, vec(state_effect))
end

@testset "Balance fixed susceptibility through the renewal equation" begin
    days = 48
    calibration_days = 40
    generation = DiscreteDelay([0.3, 0.7]; first_lag=1)
    recovery = DiscreteDelay([1.0]; first_lag=3)
    delay = DiscreteDelay([0.25, 0.75]; first_lag=1)
    demography = Demography(collect(1000.0:(1000 + days)), ones(days))
    population = demography.population[1:days]
    initial = InitialState(650.0, [5.0, 6.0, 8.0])
    log_baseline = [t < 25 ? 0.3 : 0.44 for t in 1:days]
    climate = repeat([0.2, 0.2, -0.2, -0.2], days ÷ 4)
    importation = repeat([0.0, 0.5], days ÷ 2)
    ascertainment = repeat([0.2, 0.3], days ÷ 2)
    waning = 1 / 40
    kwargs = (; log_baseline, climate, monotonic_climate=-climate, capped_climate=missing,
                calibration_days, waning, importation, ascertainment)
    for incidence in (HazardIncidence(), LinearIncidence())
        model = RenewalModel(generation, recovery; incidence)
        runs = second_outbreak_scenarios(model, demography, initial, delay; kwargs...)
        explicit = simulate_renewal(model, log_baseline + climate, demography, initial;
                                    waning, importation)
        @test runs.fitted.daily_infections == daily_infections(explicit)
        @test runs.fitted.daily_reports == ascertainment .* delayed_infections(explicit, delay)
        @test runs.no_climate.log_reproduction == log_baseline
        @test runs.monotonic.log_reproduction == log_baseline - climate
        @test ismissing(runs.capped)

        fixed = runs.fixed_susceptibility
        expected_fraction = sum(explicit.susceptible[1:calibration_days] ./
                                population[1:calibration_days]) / calibration_days
        @test fixed.susceptible_fraction == fill(expected_fraction, days)
        @test fixed.effective_reproduction ≈ expected_fraction .* exp.(fixed.log_reproduction)
        @test !hasproperty(fixed, :recovered) && !hasproperty(fixed, :infected)
        @test fixed.log_reproduction ≈ log_baseline .+ climate .+ fixed.log_baseline_adjustment
        @test sum(fixed.daily_infections[(calibration_days - 1):calibration_days]) ≈
              sum(initial.prehistory[end-1:end]) rtol=1e-8
        @test abs(sum(log.(fixed.effective_reproduction[1:calibration_days])) / calibration_days) > 1e-3

        history = vcat(initial.prehistory, fixed.daily_infections)
        for t in (1, calibration_days, days)
            i = length(initial.prehistory) + t
            pressure = 0.3history[i-1] + 0.7history[i-2] + importation[t]
            hazard = exp(fixed.log_reproduction[t]) * pressure / population[t]
            proportion = incidence isa HazardIncidence ? -expm1(-hazard) : min(1, hazard)
            @test history[i] ≈ expected_fraction * population[t] * proportion
            @test fixed.daily_reports[t] ≈ ascertainment[t] *
                  (0.25history[i-1] + 0.75history[i-2])
        end
        zero_seed = InitialState(650.0, zeros(3))
        @test ismissing(second_outbreak_scenarios(model, demography, zero_seed, delay;
                                                 kwargs...).fixed_susceptibility)
    end
    # A large positive opening incidence cannot be sustained from this small susceptible pool.
    scarce = InitialState(0.01, [120.0, 120.0, 120.0])
    model = RenewalModel(generation, recovery)
    @test ismissing(second_outbreak_scenarios(model, demography, scarce, delay;
                                             kwargs..., waning=0).fixed_susceptibility)
end

@testset "Keep exact fixed-susceptibility solutions on incidence plateaus" begin
    days = 365
    delay = DiscreteDelay([1.0])
    one_day = DiscreteDelay([1.0]; first_lag=1)
    model = RenewalModel(one_day, one_day; incidence=LinearIncidence())
    demography = constant_demography(100, days; births_per_day=50)
    climate = zeros(days)
    kwargs = (; climate, monotonic_climate=climate, capped_climate=missing)
    initial = InitialState(50, [50])
    runs = second_outbreak_scenarios(model, demography, initial, delay;
                                    kwargs..., log_baseline=log(3), calibration_days=days)
    @test runs.fitted.susceptible_fraction == fill(0.5, days)
    @test runs.fitted.daily_infections == fill(50, days)
    @test runs.fixed_susceptibility.log_baseline_adjustment == 0
    @test runs.fixed_susceptibility.daily_infections == runs.fitted.daily_infections

    # Calibrate against day one, whose susceptible proportion is exactly one half.
    # The original baseline gives too few infections and the upper bound reaches the cap.
    fixed = second_outbreak_scenarios(model, demography, initial, delay;
                                     kwargs..., log_baseline=0.0, calibration_days=1).fixed_susceptibility
    @test fixed.log_baseline_adjustment == 10
    @test fixed.daily_infections[1] == 50

    # At the lower bound R = 1, with infection pressure 25 from each source.
    smaller_seed = InitialState(50, [25])
    fixed = second_outbreak_scenarios(model, demography, smaller_seed, delay;
                                     kwargs..., log_baseline=10.0, importation=25,
                                     calibration_days=1).fixed_susceptibility
    @test fixed.log_baseline_adjustment == -10
    @test fixed.daily_infections[1] == 25
end

@testset "Zero-probability generation lags leave calibration unchanged" begin
    days = 365
    recovery = DiscreteDelay([1.0]; first_lag=2)
    model = RenewalModel(DiscreteDelay([0.25, 0.75]; first_lag=1), recovery)
    # The additional lags extend past the calibration period and available prehistory.
    padded_generation = DiscreteDelay(vcat(model.generation.mass, zeros(days)); first_lag=1)
    padded = RenewalModel(padded_generation, recovery)
    demography = constant_demography(10_000, days; births_per_day=1)
    initial = InitialState(6000, [20, 5])
    delay = DiscreteDelay([1.0]; first_lag=0)
    climate = [0.3 * cospi(2 * t / days) for t in 1:days]
    kwargs = (; log_baseline=0.5, climate, monotonic_climate=-climate, capped_climate=missing,
                calibration_days=days, waning=1/300, importation=0.2)
    runs = second_outbreak_scenarios(model, demography, initial, delay; kwargs...)
    padded_runs = second_outbreak_scenarios(padded, demography, initial, delay; kwargs...)
    @test padded_runs.fitted == runs.fitted
    @test padded_runs.fixed_susceptibility == runs.fixed_susceptibility
    @test sum(runs.fixed_susceptibility.daily_infections[end-1:end]) ≈ 25 rtol=1e-8
end

@testset "Fixed-susceptibility balance at Float32 precision" begin
    model = RenewalModel(DiscreteDelay(Float32[0.25, 0.75]; first_lag=1),
                         DiscreteDelay(Float32[1]; first_lag=3))
    demography = constant_demography(10_000f0, 365; births_per_day=1f0)
    initial = InitialState(6000f0, fill(5f0, 4))
    delay = DiscreteDelay(Float32[0.25, 0.75]; first_lag=1)
    climate = [0.3f0 * cospi(2f0 * t / 365f0) for t in 1:365]
    fixed = second_outbreak_scenarios(model, demography, initial, delay;
                                     log_baseline=0.5f0, climate, monotonic_climate=-climate,
                                     capped_climate=missing, calibration_days=365, waning=1f0/300,
                                     importation=0.2f0, ascertainment=0.1f0).fixed_susceptibility
    @test fixed.log_baseline_adjustment isa Float32
    @test eltype(fixed.daily_infections) == Float32
    @test sum(fixed.daily_infections[end-1:end]) ≈ 10f0 rtol=1e-5
end

@testset "Expected outbreaks in a synthetic Japanese location" begin
    start_date = Date(2012, 7, 2)  # Monday
    day(date) = Dates.value(date - start_date) + 1
    days = day(Date(2015, 8, 2))
    calibration_days = day(Date(2015, 7, 2)) - 1
    wave = [cospi(2 * (t - 22) / 365) for t in 1:days]
    temperature = 18 .+ 10 .* wave
    humidity = 8 .+ 3 .* wave
    response = 0.37 .* wave.^2 .+ 0.025 .* wave
    centre = sum(response[1:calibration_days]) / calibration_days
    climate = response .- centre
    monotonic = -0.30 .* wave
    monotonic .-= sum(monotonic[1:calibration_days]) / calibration_days
    reference = (; temperature=18, humidity=8, log_effect=-centre)
    capped = remove_hot_humid_rise(climate, temperature, humidity; reference)

    model = RenewalModel(DiscreteDelay([0.15, 0.35, 0.35, 0.15]; first_lag=3),
                         DiscreteDelay([1.0]; first_lag=9))
    delay = DiscreteDelay([0.2, 0.5, 0.3]; first_lag=1)
    demography = constant_demography(100_000, days; births_per_day=3)
    initial = InitialState(65_000, fill(25.0, 12))
    runs = second_outbreak_scenarios(model, demography, initial, delay;
                                    log_baseline=log(1.7), climate,
                                    monotonic_climate=monotonic, capped_climate=capped,
                                    calibration_days, waning=1 / 300, importation=0.5,
                                    ascertainment=0.1)

    starts = collect(1:7:(days - 6))
    weeks = [t:(t + 6) for t in starts]
    sites = SentinelSites(5, ReportingComplete)
    observations = [JapanObservation(missing, sites) for _ in weeks]
    years = [2014 => (day(Date(2014, 1, 1)):day(Date(2014, 12, 31)))]
    rule = (; smooth_weeks=3, trough_weeks=8, min_separation_weeks=8, min_trough_drop=1//4)
    expected = (
        fitted=[Date(2014, 3, 20), Date(2014, 7, 31)],
        no_climate=Date[],
        monotonic=[Date(2014, 1, 2)],
        capped=[Date(2014, 2, 6)],
        fixed_susceptibility=[Date(2014, 3, 6), Date(2014, 9, 4)],
    )
    for (name, run) in pairs(runs)
        means = weekly_totals(run.daily_reports, weeks)
        models = [NB2(mu, 8) for mu in means]
        summary = only(RSVSeasonality.annual_surveillance_outbreaks(starts, observations,
                                                                   starts, models, years; rule...))
        peaks = filter(!isnothing, [summary.expected.first_peak, summary.expected.second_peak])
        dates = [start_date + Day(peak.midpoint - 1) for peak in peaks]
        @test summary.expected.count == length(expected[name])
        @test dates == expected[name]
        if abspath(PROGRAM_FILE) == @__FILE__
            heights = [round(peak.height; digits=2) for peak in peaks]
            println((; scenario=name, dates, expected_cases_per_sentinel=heights))
        end
    end
    @test runs.capped.log_reproduction ≈ log(1.7) .+ capped
    @test runs.fixed_susceptibility.log_baseline_adjustment ≈ 0.01350448 atol=1e-7
end
