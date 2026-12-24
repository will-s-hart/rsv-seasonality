using Test
include("../scripts/pilot_rainfall_comparison.jl")

@testset "Daily precipitation input and training reference" begin
    mktemp() do path, io
        csv(io, "location_id", "date", "precipitation_mm")
        for (i, id) in enumerate(IDS), day in Geo.opening(id):Day(1):last(TUNING_PERIOD)
            csv(io, id, day, day in Geo.REFERENCE ? i - 1 : 1000)
        end
        flush(io)
        rain, pin = read_pilot_precipitation(path)
        ref = precipitation_reference(rain)
        log_mm = log1p.(0:3)
        @test pin == digest(path)
        @test ref.centre ≈ mean(log_mm)
        @test ref.scale ≈ std(log_mm; corrected=false)
        @test rain["JP-01"][Date(2017, 1, 1)] == log1p(1000)
        csv(io, "JP-01", Geo.opening("JP-01"), 0)
        flush(io)
        @test_throws ArgumentError read_pilot_precipitation(path)
    end
end

@testset "Nested rainfall designs and renewal likelihood gradient" begin
    days = Date(2013, 1, 7):Day(1):Date(2013, 1, 27)
    weeks = [1:7, 8:14, 15:21]
    panel = map(enumerate(IDS)) do (i, id)
        demo = constant_demography(100_000, length(days); births_per_day=5)
        weather = [sin.(axes(days, 1) ./ 10 .+ i)'; cos.(axes(days, 1) ./ 3 .- i)']
        observations = if Geo.is_japan(id)
            [JapanObservation(w, SentinelSites(25 + w, ReportingUnknown)) for w in 2:4]
        else
            [USObservation(PCR, w, ReportedTests(PCR, 300 + 2w)) for w in 2:4]
        end
        constants = map(observations) do obs
            obs isa JapanObservation ? 0.0 :
                observation_loglikelihood(obs, BinomialPositivity(0.5)) + obs.denominator.tests * log(2)
        end
        (; id, days, weeks, demo, standardised_weather=weather, observations, constants)
    end
    rain = Dict(id => Dict(day => log1p((i + t) % 7) for (t, day) in enumerate(days)) for (i, id) in enumerate(IDS))
    reference = (; centre=0.75, scale=0.4)
    combined = rainfall_arm_panel(panel, RAINFALL_ARMS.all_weather, rain, reference)
    @test combined[1].weights == [1, 2, 3, 4, 17, 18, 19]
    @test combined[2].weights == [5, 6, 7, 8, 17, 18, 19]
    @test combined[1].features[5:6, :] == panel[1].standardised_weather
    @test combined[1].features[7, 1] ≈ (rain["JP-01"][first(days)] - reference.centre) / reference.scale

    decode_all = training_decoder(19, 4, true, true)
    combined_objective(z) = training_objective(combined, decode_all(z), true)
    for terms in (RAINFALL_ARMS.harmonic, RAINFALL_ARMS.temperature_humidity, RAINFALL_ARMS.precipitation)
        subset = rainfall_arm_panel(panel, terms, rain, reference)
        nweights = 16 + length(terms)
        start = training_starts(subset, nweights, true, true; starts=2, seed=42)[2]
        decode = training_decoder(nweights, 4, true, true)
        nested = rainfall_nested_start(start, terms, RAINFALL_ARMS.all_weather, 16)
        @test combined_objective(nested) ≈ training_objective(subset, decode(start), true) atol=1e-10
    end

    start = training_starts(combined, 19, true, true; starts=2, seed=42)[2]
    gradient = ForwardDiff.gradient(combined_objective, start)
    finite_difference = map(eachindex(start)) do i
        plus, minus = copy(start), copy(start)
        plus[i] += 1e-5
        minus[i] -= 1e-5
        (combined_objective(plus) - combined_objective(minus)) / 2e-5
    end
    @test gradient ≈ finite_difference atol=1e-6 rtol=1e-5
end
