module PilotCountryProfileFigureTests

using Test
using RSVSeasonality: climate_response, paired_climate_contrast
include("dual_number.jl")
include("../scripts/pilot_country_profile_figure.jl")

@testset "Scaling the country contrast on paired weather" begin
    # Two Japanese points and one US point in a cell, plus a common anchor.
    weather = [0.7 0.6 0.5 -0.3; 0.4 0.2 0.3 -0.8]
    hidden = [0.5 -0.9 0.3; -1.0 0.8 0.1]
    deviation = [0.3, -0.2]
    function direct(m, common)
        function curve(sign)
            w = hcat(hidden, common .+ sign .* m .* deviation)
            f = climate_response(w, weather, weather)
            return f .- last(f)
        end
        curves = permutedims(hcat(curve(1), curve(-1)))
        return paired_climate_contrast(curves[:, 1:2], curves[:, 3:3])
    end
    base = direct(1, [0.5, -0.3])
    @test abs(base.paired) > 0.01
    for m in (0.0, 0.5, 1.0, 1.5)
        # The shared readout can change at each profile point. The paired
        # contrast must be invariant to those changes, unlike the own sample.
        moved = direct(m, [m + 0.1, -2.0])
        @test scaled_ratio(exp(base.paired), m) ≈ exp(moved.paired)
        @test abs(moved.own - moved.paired) > 1e-5
    end
    f(x) = scaled_ratio(x[1], x[2])
    x = [0.7, 1.5]
    @test dual_gradient(f, x) ≈ central_difference_gradient(f, x) atol=1e-8
    @test_throws ArgumentError scaled_ratio(0, 1)
    @test_throws ArgumentError scaled_ratio(1, -1)
end

@testset "Country profile figure from published training tables" begin
    tables = TOML.parse(TRAINING_TABLES)
    p = country_profile(tables)
    @test sum(tables["weeks"]) == 830
    @test p.free_gain ≈ sum(p.gains) atol=0.04
    @test p.fixed_gain ≈ sum(p.conditional) atol=0.02
    @test p.free_gain - p.rows[1].gain ≈ p.fixed_gain
    @test p.gains[2] < 0 < p.conditional[2]
    @test p.rows[2].gain < 0 < p.rows[2].penalised_gain
    @test p.rows[4].gain < 0 < p.rows[4].penalised_gain
    @test p.rows[2].ratios[1] ≈ sqrt.([0.36, 0.70, 2.19])
    @test all(r -> all(isone, r), p.rows[1].ratios)
    tables["support"][1]["cells"] = 86
    @test_throws ErrorException country_profile(tables)

    mktempdir() do dir
        output = joinpath(dir, "result")
        country_profile_figure(output)
        @test_throws ArgumentError country_profile_figure(output)
        @test length(readlines(joinpath(output, "contrasts.csv"))) == 9
        record = TOML.parsefile(joinpath(output, "run.toml"))
        @test record["training_only"] && !record["synthetic"]
        @test record["tables"] == TOML.parse(TRAINING_TABLES)
        figure = read(joinpath(output, "figure.svg"), String)
        @test occursin("−1.19", figure)
        @test occursin("+40.71", figure)
        @test occursin("59 cells", figure)
    end
end

@testset "Saved table input on a constructed fixture" begin
    mktempdir() do dir
        shared, profile, weather = [mkdir(joinpath(dir, d)) for d in ("shared", "profile", "map")]
        t = TOML.parse(TRAINING_TABLES)
        p = t["profile"]
        common = Dict{String,Any}("synthetic" => true, "weather_sha256" => "fixture")
        selected = Dict("objective" => 3152.3622531, "penalty" => 22.009574, "gradient_maximum" => 6e-5)
        net = merge(common, Dict("selected_fit" => selected, "variant" => "shared_neural",
            "hidden_units" => 4, "l2_penalty" => 0.1, "lag_days" => 0,
            "training_bounds" => ["2013-01-01", "2016-12-31"]))
        mixed = merge(common, Dict("source_fit_parameters_sha256" => "mixed"))
        save(d, r) = open(io -> TOML.print(io, r), joinpath(d, "run.toml"), "w")
        save(shared, net)
        save(profile, mixed)
        save(weather, mixed)
        open(joinpath(profile, "profile.csv"), "w") do io
            println(io, "multiplier,objective,training_log_likelihood,penalty,max_abs_gradient")
            for i in 4:-1:1
                println(io, join((p["multiplier"][i], p["objective"][i], p["log_likelihood"][i],
                                  p["objective"][i] + p["log_likelihood"][i], p["gradient"][i]), ','))
            end
        end
        ids = ("JP-01", "JP-47", "hhs1", "hhs5")
        open(joinpath(shared, "locations.csv"), "w") do io
            println(io, "location_id,training_weeks,log_likelihood")
            for i in reverse(eachindex(ids))
                println(io, join((ids[i], t["weeks"][i], t["by_location"]["shared"][i]), ','))
            end
        end
        open(joinpath(profile, "locations.csv"), "w") do io
            println(io, "multiplier,location_id,training_weeks,training_log_likelihood")
            for i in eachindex(ids), m in (0, 1)
                ll = t["by_location"]["mixed"][i] - (1-m) * p["gain_one_over_zero"][i]
                println(io, join((m, ids[i], t["weeks"][i], ll), ','))
            end
        end
        # Construct odd samples with the reported order statistics. A cell
        # occupied in one country only has no paired ratio.
        open(joinpath(weather, "cells.csv"), "w") do io
            println(io, "t,q,j1,j2,u1,u2,min_country_days,japan,us,paired_log_ratio")
            for (n, ratios) in ((10, [0.4; fill(0.70, 28); fill(0.71, 29); 1.89]),
                                (1, [0.36; fill(0.70, 26); 2.19]))
                for r in ratios
                    println(io, "0,0,$n,0,$n,0,$n,0,0,", log(r))
                end
            end
            println(io, "0,0,1,0,0,0,0,,,")
        end
        @test_throws ErrorException saved_country_tables(shared, profile, weather)
        read_fixture() = saved_country_tables(shared, profile, weather; synthetic=true)
        tables, pins = read_fixture()
        @test length(pins) == 7
        @test tables["shared"]["objective"] == selected["objective"]
        @test country_profile(tables).rows[3].ratios[2] ≈ [0.4, 0.71, 1.89]
        @test tables["by_location"] == t["by_location"]
        save(weather, merge(mixed, Dict("source_fit_parameters_sha256" => "different")))
        @test_throws ErrorException read_fixture()
    end
end

end
