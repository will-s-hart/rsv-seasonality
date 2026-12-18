using Test
include(joinpath(@__DIR__, "..", "scripts", "pilot_transfer_restarts.jl"))

@testset "Source scaling and target weather support" begin
    panel = linear_draw(linear_fixture(PROFILE_WEATHER_SEED), 1)
    for target in ("japan", "us")
        data = source_inputs(panel, target)
        @test Tuple(row.id for row in data.rows) == Geo.retained_locations(target)
        @test size(data.reference) == (2, 2922)
        @test vec(mean(data.reference; dims=2)) ≈ zeros(2) atol=1e-12
        @test vec(std(data.reference; dims=2, corrected=false)) ≈ ones(2)
        @test sum(length(recovery_training_row(r).weeks) for r in data.rows) ==
              (target == "japan" ? 416 : 414)
        @test all(count(w -> w["strict_period"] == "tune", r.rows) == 52 for r in data.rows)
        @test Set(keys(data.targets)) == setdiff(Set(IDS), Set(Geo.retained_locations(target)))
        for (id, weather) in data.targets
            groups = temperature_groups(weather)
            @test length(groups.warm) == length(groups.mild) == 146
            @test minimum(weather[1, groups.warm]) > maximum(weather[1, groups.mild])
            @test isempty(intersect(groups.warm, groups.mild))
            row = only(filter(r -> r.id == id, panel))
            original = row.standardised_weather[:, findall(in(Geo.REFERENCE), row.days)]
            contrast = (warm=weather[:, groups.warm], mild=weather[:, groups.mild])
            truth = LINEAR_TRUTH' * original
            @test response_difference(LINEAR_TRUTH .* vec(data.scale), contrast) ≈
                  mean(truth[groups.warm]) - mean(truth[groups.mild])
        end
        # The target can be supplied with no observation fields at all.
        stripped = [haskey(data.targets, r.id) ?
                    (; r.id, r.days, r.standardised_weather) : r for r in panel]
        @test source_inputs(stripped, target).reference == data.reference
        @test source_inputs(stripped, target).targets == data.targets
    end
    dates = Geo.REFERENCE
    ref = repeat(permutedims(hcat(year.(dates) .- 2013, zeros(length(dates)))), 1, 2)
    @test nearest_distance(0.0, 0.0, ref) == 0
    @test nearest_distance(0.0, 0.0, ref, 2013) == 1
    @test support_cutoff(ref) == 1
    @test_throws ArgumentError temperature_groups(zeros(2, 365))
end

@testset "Exact warm-minus-mild constraint and profiled gradient" begin
    data = synthetic_inputs("japan", 1)
    contrast = target_contrast(data.targets["JP-47"], data.reference, Inf)
    @test contrast.warm_outside == contrast.mild_outside == 0
    @test isnothing(constrain_response(zeros(16), contrast, 0.1))
    @test isnothing(profile_decode(zeros(25), false, contrast, 0.1))
    for value in PROFILE_GRID
        line = linear_line(data.reference, contrast, value)
        slope(x) = first(model_features([x], line))
        @test norm(line.direction) ≈ 1
        @test response_difference(slope(0.2), contrast) ≈ value atol=1e-12
        @test slope(0.2) ≈ constrain_response(0.2 .* line.direction, contrast, value)
        @test ForwardDiff.derivative(x -> sum(slope(x)), 0.2) ≈
              (sum(slope(0.2 + 1e-6)) - sum(slope(0.2 - 1e-6))) / 2e-6 atol=1e-9
    end
    for variant in ("linear", "shared_neural")
        neural = variant == "shared_neural"
        w = neural ? 0.3 .* randn(Xoshiro(612), 16) : [-0.1, -0.05]
        for value in PROFILE_GRID
            projected = constrain_response(w, contrast, value)
            @test constrain_response(projected, contrast, value) ≈ projected atol=1e-12
            evaluate(x) = neural ? climate_response(reshape(projected, 4, 4), x, data.reference) :
                                   vec(projected' * x)
            @test mean(evaluate(contrast.warm)) - mean(evaluate(contrast.mild)) ≈ value atol=1e-12
        end
        training = training_fit_panel(recovery_training_row.(data.rows), variant;
                                      hidden_units=neural ? 4 : nothing, reference=data.reference)
        z = vcat(w, repeat(encode_local([log(1.8), 0.45, log(1e-5), -9.0]), 2),
                 unbound(log(350.0), log.(KAPPA_BOUNDS)...))
        f(x) = training_objective(training, profile_decode(x, false, contrast, -0.1), false;
                                  l2_penalty=neural ? 0.1 : 0.0)
        h = 1e-5
        delta(i) = h .* (eachindex(z) .== i)
        finite = [(f(z + delta(i)) - f(z - delta(i))) / (2h) for i in eachindex(z)]
        @test ForwardDiff.gradient(f, z) ≈ finite rtol=1e-5
        @test profile_decode(z, false, contrast, -0.1).concentration ≈ 350.0
        @test profile_decode(z, true, contrast, -0.1).concentration === nothing
    end
end

# Exercise the isolated-file path with invented weather and source weeks.
struct ProfileWeatherFixture{T}
    values::T
end
Geo.read_weather(w::ProfileWeatherFixture) = w.values

@testset "Isolated inputs keep target observations out of the country profile" begin
    weather = ProfileWeatherFixture(Dict(id =>
        Dict(d => (sin(i / 30), cos(i / 37)) for (i, d) in enumerate(Geo.opening(id):Day(1):last(TUNING_PERIOD)))
        for id in IDS))
    mktempdir() do dir
        for id in Geo.retained_locations("us")
            path = joinpath(dir, "$id.csv")
            open(path, "w") do io
                csv(io, "date", "population", "births")
                for date in Geo.opening(id):Day(1):(last(TUNING_PERIOD) + Day(1))
                    csv(io, date, 100_000, 0)
                end
            end
            sidecar = Dict("output_sha256" => digest(path))
            for kind in ("population", "births")
                sidecar[kind * "_sha256"] = digest(joinpath(ROOT, "data", "pilots", "demography", "jp-$kind.csv"))
            end
            open(io -> TOML.print(io, sidecar), path * ".toml", "w")
        end
        train, tune = joinpath.(dir, ("train.csv", "tune.csv"))
        for (path, role, start) in ((train, "train", Date(2013, 1, 7)), (tune, "tune", Date(2017, 1, 2)))
            open(path, "w") do io
                csv(io, "location_id", "source_id", "week_start", "week_end", "first_model_day",
                    "last_model_day", "strict_period", "denominator_kind", "denominator", "count")
                for id in Geo.retained_locations("us")
                    k = Dates.value(start - Geo.opening(id)) + 1
                    csv(io, id, "NESID", start, start + Day(6), k, k + 6, role, "paediatric_sentinel_sites", 20, 4)
                end
            end
        end
        inputs = retained_inputs("us", dir, train, tune, weather)
        @test inputs.truth === nothing
        @test Set(keys(inputs.targets)) == Set(("hhs1", "hhs5"))
        @test inputs.metadata["training_observations_sha256"] == digest(train)
        @test inputs.metadata["tuning_observations_sha256"] == digest(tune)
        @test all(length(recovery_training_row(r).weeks) == 1 for r in inputs.rows)
        @test_throws ArgumentError retained_inputs("us", dir, tune, train, weather)
        @test_throws ArgumentError retained_inputs("japan", dir, train, tune, weather)
    end
end
