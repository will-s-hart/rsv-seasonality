module TestFigureTwo

using Dates, Test, TOML
include("../scripts/m13_figure_two.jl")
const F = FigureTwo
const R = F.R
module Fixture
include("m12_panel_fixture.jl")
end

# Construct endpoints and likelihoods, without optimising. Keep the actual
# decoder, regional weather, renewal dynamics and reporting conversions.
function mock_record(panel, settings, index; sample=false)
    h = settings["units"]
    function candidate(model, direction)
        problem = R.paired_regional_problem(panel, settings, model, direction)
        z = only(R.m10_starts(problem; starts=1))
        z[1:problem.nweights] .= 0
        z[1] = 0.29
        z[h+1] = 0.52
        z[3h+1] = (direction == :free ? 0.24 : 0.45) * (1 + 0.12(index-3))
        if h == 8
            z[2], z[h+2], z[3h+2] = 0.36, -0.12, 0.22
        end
        if model == :varying
            z[4h+1] = 0.5
            z[5h+1:5h+length(panel)] .= range(-1.0, 1.0; length=length(panel))
        end
        failure = sample && ((model == :varying && index == 2) ||
                             (direction == :increasing && index == 4))
        return Dict{String,Any}("coordinates"=>z, "status"=>failure ? "unusable" : "ok",
            "weighted_log_likelihood"=>-100.0 - (index-1))
    end
    fits = Dict("free"=>Dict("free"=>candidate(:free, :free)),
        "varying"=>Dict("free"=>candidate(:varying, :free)),
        "monotonic"=>Dict(string(d)=>candidate(:monotonic, d) for d in R.MONOTONIC_DIRECTIONS))
    direction = sample && index == 1 ? "increasing" :
                sample && index == 4 ? "unavailable" : "decreasing"
    return Dict("draw"=>index, "fits"=>fits, "selected_monotonic_direction"=>direction,
        "week_weights"=>Dict(r.id=>ones(Int, length(r.weeks)) for r in panel))
end

function mock_inputs(root)
    Fixture.recovery_fixture(root)
    bundle = joinpath(root, "example-constant")
    panel = R.m10_inputs(R.available_locations(R.read_m9_bundle(bundle))).panel
    strengths = joinpath(root, "strengths.toml")
    write(strengths, "[shared]\nfree = 1\nvarying = 1\nmonotonic = 1\n")
    settings = R.refit_settings(strengths; draws=6)
    run = R.paired_regional_run_record(bundle, "synthetic", panel, settings, strengths, now(UTC))
    original, absent, paired, wider, unsmoothed = map(("original", "absent", "paired", "wide", "starts")) do name
        dir = mkdir(joinpath(root, name))
        config = deepcopy(run)
        options = config["settings"]
        name == "wide" && (options["units"] = 8)
        if name == "starts"
            options["draws"] = 3
            options["smoothing"] = Dict("free"=>0, "varying"=>0, "monotonic"=>0)
        end
        R.write_refit_record(joinpath(dir, "run.toml"), config)
        if name in ("paired", "starts")
            draws = mkdir(joinpath(dir, "draws"))
            for i in 1:(name == "paired" ? 5 : 3)
                mock = mock_record(panel, options, i; sample=name == "paired")
                R.write_refit_record(joinpath(draws, "draw-00$i.toml"), mock)
            end
        else
            record = mock_record(panel, options, 3)
            if name == "absent"
                for model in ("free", "varying")
                    record["fits"][model]["free"]["status"] = "unusable"
                end
            end
            R.write_refit_record(joinpath(dir, "fit.toml"), record)
        end
        dir
    end
    return (; bundle, panel, original, absent, paired, wider, unsmoothed)
end

function panel_svg(svg, panel, id)
    marker = "<g id=\"$panel-$id\">"
    @test count(marker, svg) == 1
    return first(split(last(split(svg, marker)), "<g id="))
end

function example(root)
    (; bundle, panel, original, absent, paired, wider, unsmoothed) = mock_inputs(root)
    @testset "Pair only fits with matching penalties and immunity" begin
        run = TOML.parsefile(joinpath(paired, "run.toml"))
        other = mkdir(joinpath(root, "other"))
        out = joinpath(root, "mismatched")
        for (key, value) in (("coefficient_penalty", 0.001), ("location_input_penalty", 0.0),
                             ("smoothing", Dict("free"=>0, "varying"=>1, "monotonic"=>1)),
                             ("immunity_estimated", false), ("immunity_prior_median_days", 200),
                             ("immunity_prior_log_sd", 0.8))
            changed = deepcopy(run)
            fields = haskey(changed, key) ? changed : changed["settings"]
            fields[key] = value
            R.write_refit_record(joinpath(other, "run.toml"), changed)
            @test_throws key F.export_figure(bundle, original, other, out, "JP-01", "hhs1")
            @test !ispath(out)
        end
        incomplete = deepcopy(run)
        delete!(incomplete["settings"], "coefficient_penalty")
        @test_throws ArgumentError F.check_refit_settings(incomplete, run)
        fixed = deepcopy(run)
        fixed["settings"]["immunity_estimated"] = false
        @test_throws ArgumentError F.check_refit_settings(fixed, fixed)
    end
    for (source, name) in ((original, "figure"), (absent, "bands"))
        out = joinpath(root, name)
        s = F.export_figure(bundle, source, paired, out, "JP-01", "hhs1"; wider, unsmoothed)
        svg = read(joinpath(out, "figure-two.svg"), String)
        @test occursin("Shared band (B and D)", svg) && occursin("Local band (C)", svg)
        record = TOML.parsefile(joinpath(out, "run.toml"))
        @test record["absent_draws"] == [6]
        @test record["interval_level"] == 0.95
        @test !occursin("NaN", svg)
        @test Set(r.index for r in s.similar) == Set([1,2])
        @test all(r -> r.temperature_c != 15, s.humidity)
        findchange(m) = only(r for r in s.humidity if r.series == m && r.temperature_c == 25 &&
                             r.lower_humidity_g_kg == 10)
        mono = findchange(:monotonic)
        @test mono.lower < mono.change_percent < 0 < mono.upper
        @test (mono.usable, mono.planned) == (4,6)
        @test findchange(:varying).location_id == "hhs1"
        @test findchange(:free8).planned == 0 && ismissing(findchange(:free8).lower)
        shared = findchange(:free)
        @test shared.usable == 5 && shared.lower < shared.upper
        @test ismissing(shared.change_percent) == (source == absent)
        @test count("class=\"humidity-interval\" data-series=\"free\"", svg) ==
              count(r -> r.series == :free, s.humidity)
        for (letter, model, key, lo, hi, n) in
            (("B", :free, :multiplier, :climate_lower, :climate_upper, 5),
             ("C", :varying, :multiplier, :climate_lower, :climate_upper, 4),
             ("D", :free, :activity, :activity_lower, :activity_upper, 5))
            for id in ("JP-01", "hhs1")
                rows = filter(r -> r.location_id == id && r.series == model, s.weekly)
                @test length(rows) == (id == "JP-01" ? 260 : 259)
                @test all(r -> ismissing(r[key]) == (source == absent), rows)
                @test all(r -> r[lo] <= r[hi] && r.usable == n && r.planned == 6, rows)
                @test any(r -> r[lo] < r[hi], rows)
                part = panel_svg(svg, letter, id)
                segments = collect(eachmatch(r"""<g class="band" data-start="(.*?)" data-end="(.*?)" data-weeks="(\d+)">""", part))
                @test length(segments) == (id == "JP-01" ? 1 : 2)
                @test sum(parse(Int, m[3]) for m in segments) == length(rows)
                @test all(m -> Date(m[2])-Date(m[1]) == Day(7*(parse(Int, m[3])-1)), segments)
                @test count("<polygon ", part) == length(segments)
            end
        end
        if source == original
            fit = F.endpoint(panel, TOML.parsefile(joinpath(source, "run.toml")),
                             TOML.parsefile(joinpath(source, "fit.toml")), :free)
            row = first(fit.problem.panel)
            effects = fit.response.effects[row.id]
            @test first(s.weekly).multiplier ≈ exp(sum(effects[first(row.weeks)]) / 7)
            @test first(s.weekly).reported ≈ first(row.observations).cases / first(row.observations).sites.network_sites
            @test all(r -> 0 <= r.activity <= 1, filter(r -> r.country_code == "US", s.weekly))
        end
    end
end

@testset "Exact empirical ranks among usable Figure 2 refits" begin
    for (n, lo, hi) in ((39, 1, 39), (40, 1, 39), (41, 2, 40), (80, 2, 78), (100, 3, 98))
        # Reverse the values and include a failed draw outside the denominator.
        result = F.interval(identity, missing, [missing; n:-1:1])
        @test (result.lower, result.upper) == (lo, hi)
        @test (result.usable, result.planned) == (n, n+1)
    end
end

@testset "Humidity bars use both refit bounds without a point" begin
    function bars(width)
        point = (; temperature_c=5, lower_humidity_g_kg=3, change_percent=missing)
        rows = [(; point..., series=:free, lower=-width, upper=width),
                (; point..., series=:monotonic, lower=-20, upper=20)]
        return sprint(io -> F.humidity_panel(io, rows))
    end
    @test occursin("M204.0 178.0 L204.0 114.0", bars(10))
    @test occursin("M204.0 171.6 L204.0 120.4", bars(8))
    @test !occursin("<circle", bars(10))
end

@testset "Independent weekly bounds, including single weeks and missing bounds" begin
    rows = [(; date=Date(2013,1,1)+Week(i), estimate=missing, lower=i == 1 ? missing : 1,
             upper=i == 3 ? missing : 2) for i in 0:5]
    svg = sprint(io -> F.band(io, rows, :lower, :upper, day, identity, "blue"))
    @test count("data-weeks=\"1\"", svg) == 2
    @test count("data-weeks=\"2\"", svg) == 1
    @test count("<path ", svg) == 2
    @test occursin("points=\"29,2 5,2 5,1 29,1\"", svg)
    @test isempty(sprint(io -> F.band(io, rows, :lower, :estimate, day, identity, "blue")))
    @test ismissing(F.interval(identity, 1, [missing]).lower)
end

@testset "Figure 2 on four synthetic reporting calendars" begin
    if !isempty(ARGS) && abspath(PROGRAM_FILE) == @__FILE__
        example(mkdir(only(ARGS)))
    else
        mktempdir(example)
    end
end
end # module
