using Dates
using RSVSeasonality
using RSVSeasonality: PROVISIONAL_OUTBREAK_RULE, remove_hot_humid_rise,
                      second_outbreak_scenarios, second_outbreak_surveillance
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
        seasonal = second_outbreak_scenarios(model, demography, initial, delay;
            kwargs..., calibration_start=9, monotonic_climate=missing)
        @test ismissing(seasonal.monotonic)
        seasonal_fraction = sum(explicit.susceptible[9:calibration_days] ./
                                population[9:calibration_days]) / (calibration_days - 8)
        @test seasonal.fixed_susceptibility.susceptible_fraction == fill(seasonal_fraction, days)
        @test seasonal.fitted == runs.fitted
        unavailable = second_outbreak_scenarios(model, demography, initial, delay;
            kwargs..., calibration_days=missing)
        @test ismissing(unavailable.fixed_susceptibility)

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

    native_week(t, sites) = GeographicWeek(start_date + Day(t - 1), start_date + Day(t + 5),
                                           t:(t + 6), sites)
    weeks = [native_week(t, 5 + mod(i, 4)) for (i, t) in enumerate(1:7:(days - 6))]
    years = [2014 => (day(Date(2014, 1, 1)):day(Date(2014, 12, 31)))]
    summary = only(second_outbreak_surveillance(runs, weeks, years; country_code="JP"))
    expected = (
        fitted=[Date(2014, 3, 20), Date(2014, 7, 31)],
        no_climate=Date[],
        monotonic=[Date(2014, 1, 2)],
        capped=[Date(2014, 2, 6)],
        fixed_susceptibility=[Date(2014, 3, 6), Date(2014, 9, 4)],
    )
    for (name, expected_dates) in pairs(expected)
        row = summary[name]
        peaks = row.peaks
        dates = [start_date + Day(peak.midpoint - 1) for peak in peaks]
        @test row.count == length(expected_dates)
        @test dates == expected_dates
        if abspath(PROGRAM_FILE) == @__FILE__
            heights = [round(peak.height; digits=2) for peak in peaks]
            println((; scenario=name, dates, expected_cases_per_sentinel=heights))
        end
    end
    indices = [week.days for week in weeks]
    weekly_per_sentinel = weekly_totals(runs.fitted.daily_reports, indices)
    @test summary.fitted == only(annual_outbreaks(first.(indices), weekly_per_sentinel, years;
                                                 PROVISIONAL_OUTBREAK_RULE...))
    seasonal_start = day(Date(2014, 1, 6))
    seasonal_years = [2014 => (seasonal_start:(seasonal_start + 363))]
    adopted = only(second_outbreak_surveillance(runs, weeks, seasonal_years;
                                                  country_code="JP", counter=seasonal_outbreaks))
    @test adopted.fitted == only(seasonal_outbreaks(first.(indices), weekly_per_sentinel, seasonal_years))
    @test runs.capped.log_reproduction ≈ log(1.7) .+ capped
    @test runs.fixed_susceptibility.log_baseline_adjustment ≈ 0.01350448 atol=1e-7

    gap = copy(weeks)
    gap_week = findfirst(w -> w.start_date == Date(2013, 12, 16), weeks)
    gap[gap_week] = native_week(first(gap[gap_week].days), missing)
    incomplete = only(second_outbreak_surveillance(runs, gap, years; country_code="JP"))
    @test ismissing(incomplete.fitted.count) && ismissing(incomplete.fitted.peaks)
    @test ismissing(incomplete.capped.count)
    @test ismissing(incomplete.no_climate.count)
    unavailable = merge(runs, (; capped=missing, fixed_susceptibility=missing))
    unsupported = only(second_outbreak_surveillance(unavailable, weeks, years; country_code="JP"))
    @test unsupported.fitted == summary.fitted
    @test ismissing(unsupported.capped) && ismissing(unsupported.fixed_susceptibility)

    key = ("JP-synthetic", summary.year)
    refits = (summary, incomplete, unsupported)
    paired = only(summarize_paired_outbreak_refits([Dict(key => row) for row in refits], [key]))
    @test (paired.pairs_available, paired.counts_unavailable, paired.cap_unavailable) == (1, 1, 1)
    @test paired.two_to_one == (; draws=1, frequency=1.0, all_draws_bounds=(1 / 3, 1.0))
    marginal = only(summarize_outbreak_refits([Dict(key => row.fitted) for row in refits], [key]))
    first_peak, second_peak = summary.fitted.peaks
    ratio = second_peak.height / first_peak.height
    @test marginal.counts_available == 2
    @test marginal.second_to_first.interval == (ratio, ratio)
end

@testset "Expected PCR positivity on native US weeks" begin
    start_date = Date(2013, 7, 1)  # Model starts on Monday before the first Sunday report week.
    day(date) = Dates.value(date - start_date) + 1
    weeks = [GeographicWeek(start_date + Day(t - 1), start_date + Day(t + 5),
                            t:(t + 6), 12 * (10 + i)) for (i, t) in enumerate(7:7:728)]
    daily = zeros(last(last(weeks).days))
    peak_weeks = (40, 64)
    for (peak, background_multiple) in zip(peak_weeks, (1, 3))
        for week in weeks[(peak - 1):(peak + 1)]
            daily[last(week.days)] = week.denominator / background_multiple
        end
    end
    fitted = (; daily_reports=daily)
    runs = (; fitted, no_climate=(; daily_reports=zero(daily)), monotonic=fitted,
            capped=missing, fixed_susceptibility=missing)
    years = [y => (day(Date(y, 1, 1)):day(Date(y, 12, 31))) for y in 2014:2015]
    complete, incomplete = second_outbreak_surveillance(runs, weeks, years; country_code="US")
    @test complete.year == 2014 && complete.fitted.count == 2
    @test complete.fitted.peaks == [
        (; midpoint=day(weeks[w].start_date + Day(3)), height) for (w, height) in zip(peak_weeks, (0.5, 0.25))
    ]
    @test complete.no_climate.count == 0 && isempty(complete.no_climate.peaks)
    @test incomplete.year == 2015 && ismissing(incomplete.fitted.count)

    untested = copy(weeks)
    week = untested[peak_weeks[1]]
    untested[peak_weeks[1]] = GeographicWeek(week.start_date, week.end_date, week.days, 0)
    row = first(second_outbreak_surveillance(runs, untested, years; country_code="US"))
    @test ismissing(row.fitted.count) && ismissing(row.no_climate.count)
end
