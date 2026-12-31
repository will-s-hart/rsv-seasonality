module ClimatePoolingTests
using Test
include("../scripts/synthetic_us_readout_profile.jl")
include("dual_number.jl")
using RSVSeasonality: paired_climate_contrast, centred_climate_response

@testset "Pair curves at the same weather before comparing countries" begin
    # The Japanese curve is higher at every point but sees cooler days.
    j = [0.5 0.7; 0.4 0.6]
    u = reshape([1.6, 1.5], 2, 1)
    c = paired_climate_contrast(j, u)
    @test c.japan ≈ 1.1
    @test c.us ≈ 1
    @test c.paired ≈ 0.1
    @test c.own ≈ -0.9
    @test c.composition ≈ -1
    @test c.own ≈ c.paired + c.composition
    @test c.paired ≈ (c.paired_on_japan + c.paired_on_us) / 2
    @test paired_climate_contrast(j, hcat(u, u, u)).paired ≈ c.paired
    @test paired_climate_contrast(reverse(u; dims=1), reverse(j; dims=1)).paired ≈ -c.paired
    @test paired_climate_contrast(j, j).composition == 0
    @test paired_climate_contrast(j[[1, 1], :], u[[1, 1], :]).paired == 0
    @test_throws ArgumentError paired_climate_contrast(j, zeros(2, 0))
    @test_throws ArgumentError paired_climate_contrast(j[1:1, :], u)
    @test_throws ArgumentError paired_climate_contrast(j, u .* NaN)
    contrast(x) = paired_climate_contrast(reshape(x, 2, 2), u).paired
    @test dual_gradient(contrast, vec(j)) ≈ central_difference_gradient(contrast, vec(j)) atol=1e-9
end

@testset "Centred neural response and its likelihood gradient" begin
    weather = [sin(i / 4) + row * cos(i / 7) for row in 1:2, i in 1:28]
    reference = weather[:, 1:14]
    weights = [0.4 -0.2 0.1 0.3; -0.7 0.8 0.4 -0.25]
    response = climate_response(weights, weather, reference)
    prepared = centred_climate_response(weights, reference)
    @test vcat(prepared(weather[:, 1:11]), prepared(weather[:, 12:end])) == response
    @test abs(sum(response[1:14])) < 1e-12
    @test response[15:end] ≈ climate_response(weights, weather[:, 15:end], reference)
    @test_throws ArgumentError climate_response(weights, weather, zeros(2, 0))
    @test_throws ArgumentError climate_response(weights[:, 1:3], weather, reference)
    @test_throws ArgumentError climate_response(weights, weather[1:1, :], reference)

    location = first(LOCATIONS)
    demo = constant_demography(location.population, size(weather, 2))
    weeks = [1:7, 8:14, 15:21, 22:28]
    obs = [JapanObservation(n, SentinelSites(100, ReportingUnknown)) for n in (5, 9, 4, 12)]
    function likelihood(p)
        response = climate_response(reshape(p, size(weights)), weather, reference)
        trajectory = simulate_renewal(MODEL, location.intercept .+ response, demo,
                                      initial_state(location); importation=importation(location))
        means = expected_weekly_reports(trajectory, REPORTING_DELAY[:japan], weeks;
                                       ascertainment=location.ascertainment)
        return total_loglikelihood(obs, NB2.(means, JAPAN_DISPERSION))
    end
    p = vec(weights)
    @test dual_gradient(likelihood, p) ≈ central_difference_gradient(likelihood, p) rtol=1e-5 atol=1e-7
end

@testset "Climate support and parameter sharing" begin
    # When q = T over the reference and evaluation days, a + b is identifiable
    # at most. Changing the two weights in opposite directions leaves f fixed.
    diagonal = [-1.0 0.0 1.0; -1.0 0.0 1.0]
    p = [1.0 0.0 0.0 -0.125; 0.5 0.5 0.0 0.25]
    shifted = copy(p)
    shifted[:, 4] .+= [0.125, -0.125]
    @test climate_response(p, diagonal, diagonal) ≈ climate_response(shifted, diagonal, diagonal)
    off = reshape([1.0, -1.0], 2, 1)
    @test !isapprox(climate_response(p, off, diagonal), climate_response(shifted, off, diagonal))

    japan = [4 1; 0 3]
    us = [0 2; 5 0]
    fits = pooling_maxima(japan, us)
    score((j, u)) = japan[j] + us[u]
    indices = CartesianIndices(japan)
    @test score(fits.shared) == maximum(japan[i] + us[i] for i in indices)
    @test score(fits.mixed) == maximum(japan[i] + us[j] for i in indices for j in indices if i[1] == j[1])
    @test score(fits.separate) == maximum(japan) + maximum(us)
    @test score(fits.separate) > score(fits.mixed) > score(fits.shared)
    @test fits.mixed[1][1] == fits.mixed[2][1]
    @test first(complete_weeks(:japan, TRAIN_START, TRAIN_END)) == 2
    @test first(complete_weeks(:us, TRAIN_START, TRAIN_END)) == 2
end

@testset "Seeded fit on complete synthetic observation weeks" begin
    mktempdir() do dir
        output = fit_synthetic_pooling(20261202; results_root=dir)
        rows = [split(line, ',') for line in readlines(joinpath(output, "fits.csv"))[2:end]]
        @test length(rows) == 6
        @test all(row -> parse(Int, row[9]) == 104, rows) # two locations × 52 weeks
        @test all(row -> all(isfinite, parse.(Float64, row[3:10])), rows)
        totals = [sum(parse(Float64, row[7]) for row in rows if row[1] == fit)
                  for fit in ("shared", "mixed", "separate")]
        @test issorted(totals)
        @test length(readlines(joinpath(output, "training_grid.csv"))) == 1 + 2 * length(READOUT_GRID)^2
        @test isfile(joinpath(output, "run.toml"))
    end
end

@testset "Conditional separate-US readout profile" begin
    mktempdir() do dir
        output = fit_us_readout_profile(20261206; results_root=dir)
        run = TOML.parsefile(joinpath(output, "run.toml"))
        @test run["design_days_per_location"] == 2953
        @test sum(abs2, run["weak_unit_direction"]) ≈ 1
        @test run["weak_unit_direction"][1] < 0
        rows = [split(line, ',') for line in readlines(joinpath(output, "profile.csv"))[2:end]]
        @test length(rows) == 23
        weights(r) = parse.(Float64, r[3:4])
        planted = only(filter(r -> weights(r) == [-0.125, -0.125], rows))
        left = only(filter(r -> weights(r) == [-0.25, 0], rows))
        right = only(filter(r -> weights(r) == [0, -0.25], rows))
        # Compare both scorers on the same draw under the running Julia version.
        panel = synthetic_pooling_panel(20261206)
        for row in (left, planted, right)
            a, b = weights(row)
            training = score_readout(panel, :us, a, b, TRAIN_START, TRAIN_END)
            tuning = score_readout(panel, :us, a, b, Date(2017, 1, 1), Date(2017, 12, 31))
            @test parse(Float64, row[5]) ≈ training.score atol=1e-9 rtol=0
            @test parse(Float64, row[6]) ≈ tuning.score atol=1e-9 rtol=0
        end
        @test parse(Float64, planted[7]) == 0
        @test parse(Float64, left[7]) ≈ parse(Float64, right[7])

        support = Dict((r[1], r[2]) => Set{Tuple{String,String,String,String}}() for r in rows)
        totals = Dict{Tuple{String,String,String},Float64}()
        weekly = readlines(joinpath(output, "weekly.csv"))[2:end]
        @test length(weekly) == 23 * 520
        for line in weekly
            r = split(line, ',')
            push!(support[(r[1], r[2])], (r[5], r[6], r[8], r[9]))
            obs = USObservation(PCR, parse(Int, r[10]), ReportedTests(PCR, parse(Int, r[11])))
            ll = observation_loglikelihood(obs, BinomialPositivity(parse(Float64, r[12])))
            @test ll == parse(Float64, r[13])
            key = (r[1], r[2], r[6])
            totals[key] = get(totals, key, 0.0) + ll
        end
        indices = complete_weeks(:us, TRAIN_START, TRAIN_END)
        tune = complete_weeks(:us, Date(2017, 1, 1), Date(2017, 12, 31))
        expected = Set{Tuple{String,String,String,String}}()
        for loc in filter(l -> l.country == :us, LOCATIONS)
            for (split_name, weeks) in (("train", indices), ("tune", tune)), w in weeks
                interval = WEEKS[:us][w]
                push!(expected, (loc.id, split_name, string(DATES[first(interval)]),
                                 string(DATES[last(interval)])))
            end
        end
        @test length(expected) == 520
        @test all(==(expected), values(support))
        for r in rows
            @test totals[(r[1], r[2], "train")] == parse(Float64, r[5])
            @test totals[(r[1], r[2], "tune")] == parse(Float64, r[6])
        end
    end
end
end
