using Dates: Date, Day
using Test
using RSVSeasonality: geographic_sensitivity_omissions

include("../scripts/m12_geographic_climate_sensitivity.jl")
using .M12GeographicClimateSensitivity: compare_geographic_climate_effects

@testset "Climate effect after geographic omission" begin
    day1, day2 = Date(2015, 1, 1), Date(2015, 1, 2)
    hokkaido = ("JP-01", day1)
    okinawa1, okinawa2 = ("JP-47", day1), ("JP-47", day2)
    region1 = ("hhs1", day1)
    weather = [region1, okinawa2, hokkaido, okinawa1]
    full = Dict(hokkaido => 0.5, okinawa1 => -0.25, okinawa2 => 0.25, region1 => 0.5)
    shifted = Dict(day => full[day] + 2 for day in (okinawa1, okinawa2, region1))
    changed = Dict(hokkaido => 0.5, okinawa1 => -0.5, okinawa2 => 0.5)
    incomplete = merge(full, Dict(okinawa2 => Inf))
    refits = Dict(:hokkaido => shifted, :hhs_1 => changed, :okinawa => missing, :shikoku => incomplete)
    results = compare_geographic_climate_effects(weather, full, refits)
    @test getproperty.(results, :id) == getproperty.(geographic_sensitivity_omissions(), :id)
    by_id = Dict(result.id => result for result in results)

    first = by_id[:hokkaido]
    @test first.status === :ok
    @test first.planned_days == first.paired_days == 3
    @test getproperty.(first.daily, :location) == ["JP-47", "JP-47", "hhs1"]
    @test getproperty.(first.daily, :full_log_effect) == [-0.5, 0.0, 0.25]
    @test all(iszero, getproperty.(first.daily, :difference))

    second = by_id[:hhs_1]
    @test second.status === :ok
    @test getproperty.(second.daily, :difference) == [0.0, -0.25, 0.25]

    @test by_id[:shikoku].status === :incomplete_effects
    @test by_id[:shikoku].planned_days == 4 && by_id[:shikoku].paired_days == 3
    @test ismissing(by_id[:shikoku].daily)
    @test by_id[:okinawa].status === :unusable_refit
    @test by_id[:kyushu].status === :refit_not_supplied
    first_status(days, values) = compare_geographic_climate_effects(days, values, refits)[1].status
    @test first_status([hokkaido], full) === :no_retained_weather
    @test first_status(weather, missing) === :unusable_full_fit
    @test_throws ArgumentError compare_geographic_climate_effects([weather; [hokkaido]], full, refits)
    @test_throws ArgumentError compare_geographic_climate_effects(weather, full, Dict(:unplanned => full))
end

include("../scripts/m13_geographic_climate_refits.jl")
const GeographicRefits = M13GeographicClimateRefits
const FittingInputs = GeographicRefits.M13PairedRegionalRefits.M9FittingInputs

function mock_refit_location(id, country, offset)
    opening = country == "JP" ? Date(2012, 12, 31) : Date(2012, 12, 30)
    dates = opening:Day(1):Date(2017, 12, 31)
    n = length(dates)
    shares = country == "JP" ? (ones(n),) : ([isodd(i) ? 0.2 : 0.8 for i in 1:n],)
    shares = country == "JP" ? shares : (shares[1], 1 .- shares[1])
    members = map(collect(enumerate(shares))) do (i, share)
        temperature = [offset + 10i + sin(t / 17) + 8 * (dates[t] >= Date(2016, 1, 1)) for t in 1:n]
        humidity = [2i + cos(t / 23) for t in 1:n]
        FittingInputs.MemberWeather("$id-$i", temperature, humidity, zeros(n),
                                   100_000 .* vcat(share, last(share)), share)
    end
    weeks = [FittingInputs.NativeWeek(dates[i], dates[i+6], i:i+6, 2013, missing,
        dates[i] < Date(2016, 1, 1) ? 2 : 9, 100, missing, "present", missing) for i in 1:7:n-6]
    coverage = FittingInputs.LocationCoverage(0, 0, 0, 0, 0, 0, 0, missing, "available", "")
    return FittingInputs.FittingLocation(id, country, id, "", "", dates, weeks, fill(100_000, n+1),
                                         fill(5, n), members, coverage)
end

@testset "Refits use retained weeks and compare physical weather" begin
    sites = [mock_refit_location("JP-01", "JP", -5), mock_refit_location("JP-12", "JP", 5),
             mock_refit_location("JP-40", "JP", 10), mock_refit_location("JP-47", "JP", 15),
             mock_refit_location("hhs1", "US", 0)]
    mktempdir() do output
        path = joinpath(output, "strengths.toml")
        write(path, "[shared]\nfree = false\n")
        @test_throws ArgumentError GeographicRefits.geographic_refit_settings(path)
        write(path, "[shared]\nfree = 10\n")
        settings = GeographicRefits.geographic_refit_settings(path)
        records = Dict{Symbol,Any}()
        fit_calls = Ref(0)
        function mock_fit(problem; starts, seed, iterations, initial, search_starts)
            fit_calls[] += 1
            ids = [row.id for row in problem.panel]
            @test starts == length(initial) == 8
            @test (seed, iterations) == (GeographicRefits.SEED, 500)
            @test all(row -> row.features.smoothing == 10, problem.panel)
            @test problem.estimate_immunity
            "JP-01" ∉ ids && throw(DomainError(0, "mock optimiser failure"))
            z = copy(first(initial))
            z[1:problem.nweights] .= 0
            z[1] = z[13] = 1
            fit = (; problem.decode(z)..., z, score=-1.0)
            scale = first(problem.panel).scale
            # An arbitrary fit-specific offset must cancel in the matched centring.
            reference = (; scale, centre=length(ids) + scale[1].centre)
            if last(first(problem.panel).days) == Date(2015, 12, 31)
                for row in problem.panel
                    if row.country_code == "JP"
                        @test all(obs -> obs.cases == 2, row.observations)
                        @test last(last(row.weeks)) <= length(row.days)
                    else
                        @test last(row.days) == Date(2017, 12, 31)
                        @test last(row.observations).positives == 9
                    end
                end
            end
            gradient_maximum = "hhs1" in ids ? 0.0 : 1.0
            runs = [(; fit.score, gradient_maximum, iterations=1) for _ in initial]
            return (; fit, reference, loglikelihood=-1.0, runs,
                    diagnostics=Dict("converged" => iszero(gradient_maximum)))
        end
        save_fit(id, record) = (records[id] = record)
        comparisons = GeographicRefits.compare_regional_refits(sites, settings;
                                                                fit_problem=mock_fit, save_fit)
        by_id = Dict(x.id => x for x in comparisons.geography)
        @test length(by_id) == length(geographic_sensitivity_omissions()) == 16
        @test length(records) == 18
        @test fit_calls[] == 8
        @test records[:honshu]["retained_locations"] == ["JP-01", "JP-40", "JP-47", "hhs1"]
        @test records[:honshu]["removed_locations"] == by_id[:honshu].removed_locations == ["JP-12"]
        @test records[:kyushu_okinawa]["retained_locations"] == ["JP-01", "JP-12", "hhs1"]
        @test records[:kyushu_okinawa]["removed_locations"] == ["JP-40", "JP-47"]
        @test records[:hhs_2]["failure"] == "no_locations_removed"
        @test records[:hhs_2]["retained_locations"] == records[:full]["retained_locations"]
        @test isempty(records[:hhs_2]["removed_locations"]) && isempty(by_id[:hhs_2].removed_locations)
        @test by_id[:hhs_2].status == :no_locations_removed
        @test by_id[:hhs_2].planned_days == 5 * 1826 && by_id[:hhs_2].paired_days == 0
        @test ismissing(by_id[:hhs_2].daily)
        @test records[:hokkaido]["failure"] == "numerical_fit_error"
        @test records[:hhs_1]["failure"] == "fit_checks_failed"
        @test length(records[:hhs_1]["starts"]) == 8
        @test by_id[:hokkaido].status == by_id[:hhs_1].status == :unusable_refit
        @test ismissing(by_id[:hokkaido].daily) && by_id[:hokkaido].paired_days == 0
        @test by_id[:honshu].status == :ok
        @test Set(x.location for x in by_id[:honshu].daily) == Set(records[:honshu]["retained_locations"])

        shorter = comparisons.shorter_japan
        @test shorter.status == :ok
        @test shorter.planned_days == shorter.paired_days == 4 * 1095 + 1826
        @test all(row -> Date(2013, 1, 1) <= row.date <=
                  (row.location == "hhs1" ? Date(2017, 12, 31) : Date(2015, 12, 31)), shorter.daily)
        @test last(shorter.daily).date == Date(2017, 12, 31)
        @test records[:japan_2013_2015]["n_weeks"]["JP-01"] < records[:full]["n_weeks"]["JP-01"]
        @test records[:japan_2013_2015]["n_weeks"]["hhs1"] == records[:full]["n_weeks"]["hhs1"]
        @test records[:japan_2013_2015]["weather_scale"] != records[:full]["weather_scale"]

        # Verify the nonlinear state average and the common location/date mean independently.
        function raw(site, date, scale)
            i = findfirst(==(date), site.dates)
            return sum(member.population_share[i] *
                       tanh((member.temperature_c[i] - scale["mean"]) / scale["sd"])
                       for member in site.members)
        end
        function check_matched_effects(comparison, id)
            weather = Dict(site.id => site for site in sites)
            dates = Dict(location => [row.date for row in comparison.daily if row.location == location]
                         for location in records[id]["retained_locations"])
            for (fit_id, column) in ((:full, :full_log_effect), (id, :refit_log_effect))
                scale = first(records[fit_id]["weather_scale"])
                centre = sum(sum(raw(weather[loc], day, scale) for day in days) / length(days)
                             for (loc, days) in dates) / length(dates)
                for row in (first(comparison.daily), last(comparison.daily))
                    @test getproperty(row, column) ≈ raw(weather[row.location], row.date, scale) - centre
                end
            end
        end
        check_matched_effects(shorter, :japan_2013_2015)
        check_matched_effects(by_id[:honshu], :honshu)
        @test any(row -> abs(row.difference) > 0.01, shorter.daily)

        GeographicRefits.write_matched_effects(output, comparisons)
        coverage = readlines(joinpath(output, "coverage.csv"))
        @test length(coverage) == 18
        @test any(line -> startswith(line, "hokkaido,JP-01,unusable_refit,"), coverage)
        @test "hhs_2,hhs2,no_locations_removed,9130,0," in coverage
        @test endswith(only(filter(line -> startswith(line, "honshu,"), coverage)), ",JP-12")
        @test startswith(last(coverage), "japan_2013_2015,,ok,")
        daily = readlines(joinpath(output, "daily.csv"))
        @test !any(line -> startswith(line, "hokkaido,") || startswith(line, "hhs_1,") ||
                          startswith(line, "hhs_2,"), daily)
        @test count(line -> startswith(line, "japan_2013_2015,"), daily) == shorter.paired_days
    end
end
