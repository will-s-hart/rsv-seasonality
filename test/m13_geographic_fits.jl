module TestGeographicFits

using Dates, RSVSeasonality, Test, TOML
include("../scripts/m13_geographic_fits.jl")
const G = M13GeographicFits
const R = G.R
const Inputs = R.M9FittingInputs
module Fixture
include("m12_panel_fixture.jl")
end

# Keep the real weather transformation, smoothing scores, prediction and
# scoring. Only the optimiser endpoints and their diagnostics are constructed.
function mock_fit(problem; initial, starts, iterations, kwargs...)
    row = first(problem.panel)
    direction = row.features.surface.direction
    training = last(row.days) == Date(2016, 12, 31)
    preferred = training ? :increasing : :decreasing
    score = direction == preferred ? -10.0 : -12.0
    z = copy(first(initial))
    z[end] = log(250.0)
    fit = (; problem.decode(z)..., score, z, iterations, gradient_maximum=1e-6)
    response = R.training_response(fit.weights, row.features)
    reference = (; row.scale, response.centre)
    return (; fit, reference, loglikelihood=-9.0, waning=R.fitted_waning(fit, problem.settings.waning),
            diagnostics=Dict("converged" => true), runs=fill(fit, starts))
end

# Copy four simulated series under the planned IDs. Use two mock state
# series per HHS region. This tests the file interface and grouping only.
function expanded_fixture(source, panel)
    mkdir(panel)
    paths = joinpath.(Ref(joinpath(R.ROOT, "data", "m9")), ("locations.csv", "hhs_members.csv"))
    geo = Inputs.M9BundleFormat.geography(paths...)
    cp(first(paths), joinpath(panel, "locations.csv"))
    japan = [id => (id == "JP-47" ? id : "JP-01") for id in geo.ids if geo.countries[id] == "JP"]
    usa = [id => (id == "hhs1" ? id : "hhs5") for id in geo.ids if geo.countries[id] == "US"]
    states = Pair{String,String}[]
    open(joinpath(panel, "hhs_members.csv"), "w") do io
        println(io, "location_id,state_id,state_name")
        for (id, donor) in usa
            originals = donor == "hhs1" ? ("US-09", "US-23") : ("US-26", "US-27")
            for (state, original) in zip(geo.members[id], originals)
                push!(states, state => original)
                println(io, id, ",", state, ",example")
            end
        end
    end
    sort!(states; by=first)
    function copy_series(file, mapping)
        rows = readlines(joinpath(source, file))
        series = Dict{String,Vector{String}}()
        for line in Iterators.drop(rows, 1)
            id, values = split(line, ','; limit=2)
            push!(get!(series, id, String[]), values)
        end
        open(joinpath(panel, file), "w") do io
            println(io, first(rows))
            for (id, original) in mapping, values in series[original]
                println(io, id, ",", values)
            end
        end
    end
    for file in ("coverage.csv", "demography_daily.csv", "weekly.csv")
        copy_series(file, [japan; usa])
    end
    copy_series("state_population_daily.csv", states)
    copy_series("weather_daily.csv", [japan; states])
    manifest = TOML.parsefile(joinpath(source, "manifest.toml"))
    manifest["files"] = Dict(file => G.digest(joinpath(panel, file)) for file in readdir(panel))
    R.write_refit_record(joinpath(panel, "manifest.toml"), manifest)
    return panel
end

# Preserve the native calendar, exposure and any week across New Year.
function mask_reports!(site, period)
    for (i, w) in enumerate(site.weeks)
        training = w.end_date <= Date(2016, 12, 31)
        tuning = w.start_date >= Date(2017, 1, 1)
        (period == :training ? training : tuning) || continue
        site.weeks[i] = Inputs.NativeWeek(w.start_date, w.end_date, w.days, w.source_week_year,
            w.source_week_code, missing, w.denominator, w.source_outlier, "suppressed", w.split)
    end
end

function example(root)
    Fixture.recovery_fixture(root)
    directory = joinpath(root, "example-constant")
    bundle = Inputs.read_m9_bundle(directory)
    output = joinpath(root, "four-location-check")
    fold = first(geographic_folds())
    group_dir = G.run_geographic(directory, fold.id, output; fit_problem=mock_fit, starts=1)
    run = TOML.parsefile(joinpath(group_dir, "run.toml"))
    @test run["retained"] == ["JP-47", "hhs1", "hhs5"]
    @test run["free"]["donors"] == ["JP-47"]
    @test run["monotonic"]["direction"] == "decreasing"
    @test all(t -> t["direction"] == "increasing", run["monotonic"]["tuning"])
    for (model, n) in (("free", 5), ("monotonic", 10))
        @test run[model]["smoothing"] == 0 # tied candidates
        candidates = run[model]["candidates"]
        @test length(candidates) == n
        @test count(c -> c["through"] == Date(2017, 12, 31), candidates) == n ÷ 5
    end
    pairs = G.collect_predictions(output, run)
    @test Set(keys(pairs)) == Set([:hokkaido])
    @test_throws ErrorException G.collect_predictions(output, merge(run, Dict("inputs_sha256" => Dict())))
    inputs = Inputs.geographic_fold_inputs(bundle, fold)
    target = only(inputs.targets)
    function score(source, pair)
        score_geographic_predictions(target, Inputs.geographic_observations(source[target.id]),
            pair.unconstrained[target.id], pair.monotonic[target.id])
    end
    original = score(bundle, pairs[fold.id])
    @test original.paired_weeks == 260

    changed = deepcopy(bundle)
    weeks = changed[target.id].weeks
    w = weeks[100]
    weeks[100] = Inputs.NativeWeek(w.start_date, w.end_date, w.days, w.source_week_year,
        w.source_week_code, w.count + 10, w.denominator, w.source_outlier, w.coverage, w.split)
    other = G.predict_pair(Inputs.geographic_fold_inputs(changed, fold), fold, Dict();
                           fit_problem=mock_fit, starts=1)
    @test isequal(other, pairs[fold.id])
    @test score(changed, other).unconstrained_log_mass != original.unconstrained_log_mass

    # One failed direction at one strength invalidates monotonic selection.
    function fail_trial(problem; kwargs...)
        f = first(problem.panel).features
        f.surface.direction == :decreasing && f.smoothing == 10 && throw(DomainError(10))
        return mock_fit(problem; kwargs...)
    end
    detail = Dict()
    failed = G.predict_pair(inputs, fold, detail; fit_problem=fail_trial, starts=1)
    @test detail["monotonic"]["status"] == "unresolved_tuning"
    @test ismissing(failed.monotonic[target.id])
    @test score(bundle, failed).missing_monotonic == 260
    @test score(bundle, failed).missing_unconstrained == 0
    @test_throws ArgumentError G.predict_or_missing(() -> throw(ArgumentError("bad calendar")))
    @testset "Surveillance in only one period" begin
        for period in (:training, :tuning)
            masked = deepcopy(bundle)
            mask_reports!(masked["hhs1"], period)
            sites = Inputs.geographic_fold_inputs(masked, fold)
            training_ids = period == :training ? ["JP-47", "hhs5"] : run["retained"]
            # Check the actual panels of all four strengths and three directions,
            # including the refits, independently of the saved coverage counts.
            panels = Dict(2016 => Vector{String}[], 2017 => Vector{String}[])
            function track_fit(problem; kwargs...)
                through = year(last(first(problem.panel).days))
                push!(panels[through], [row.id for row in problem.panel])
                return mock_fit(problem; kwargs...)
            end
            record = Dict()
            pair = G.predict_pair(sites, fold, record; fit_problem=track_fit, starts=1)
            @test panels[2016] == fill(training_ids, 12)
            @test panels[2017] == fill(run["retained"], 3)
            @test score(bundle, pair).paired_weeks == 260
            for model in ("free", "monotonic")
                @test record[model]["training"] == training_ids
                @test record[model]["tuning_weeks"] ==
                    Dict(id => id == "hhs1" ? 0 : 52 for id in training_ids)
                @test all(t -> isfinite(t["log_score"]), record[model]["tuning"])
            end
        end

        # No location contributes to both periods. The reports from the late
        # starter cannot select smoothing for the two training-only locations.
        disjoint = deepcopy(inputs)
        mask_reports!(first(disjoint.retained), :training)
        for site in disjoint.retained[2:end]
            mask_reports!(site, :tuning)
        end
        record = Dict()
        pair = G.predict_pair(disjoint, fold, record; fit_problem=mock_fit, starts=1)
        @test score(bundle, pair).paired_weeks == 0
        for model in ("free", "monotonic")
            @test record[model]["status"] == "unresolved_tuning"
            @test !haskey(record[model], "smoothing")
        end
        status = Dict()
        @test ismissing(G.fit_retained(disjoint.retained[1:1], :free, status; fit_problem=mock_fit))
        @test status["status"] == "no_training_weeks"
    end

    # Collect two saved groups through the study entry point. The extra
    # omission shares the output root but must never enter the comparison.
    panel = expanded_fixture(directory, joinpath(root, "expanded"))
    full = Inputs.read_m9_bundle(panel)
    output = joinpath(root, "predictions")
    us = G.omission(:hhs_1_2, "synthetic")
    extra = G.omission(:kyushu_yamaguchi, "synthetic")
    for id in (fold.id, us.id, extra.id, :summary)
        G.run_geographic(panel, id, output; fit_problem=mock_fit, starts=1)
    end
    summary_dir = joinpath(output, "summary")
    summary_run = TOML.parsefile(joinpath(summary_dir, "run.toml"))
    @test Set(keys(summary_run["group_records_sha256"])) == Set(["hokkaido", "hhs_1_2"])
    pairs = G.collect_predictions(output, summary_run)
    @test Set(keys(pairs)) == Set([fold.id, us.id])
    direct = Dict(f.id => G.predict_pair(Inputs.geographic_fold_inputs(full, f), f, Dict();
                                        fit_problem=mock_fit, starts=1) for f in (fold, us, extra))
    @test all(isequal(pairs[id], direct[id]) for id in keys(pairs))
    reference = joinpath(root, "direct")
    comparison = G.export_summary(reference, full, Dict(id => direct[id] for id in keys(pairs)),
                                  "example-constant")
    for name in ("geographic-coverage.csv", "geographic-gains.csv", "geographic-pass.csv")
        @test read(joinpath(summary_dir, name)) == read(joinpath(reference, name))
    end
    @test length(comparison.scores) == 57
    @test length(comparison.groups) == 14
    @test ismissing(comparison.geographic_pass)
    @test comparison.groups[1].totals.gain ≈ score(full, pairs[fold.id]).gain
    @test comparison.groups[10].totals.complete
    @test !comparison.groups[11].totals.complete
    @test [s.paired_weeks for s in comparison.scores if s.id in us.targets] == [259, 260]
    @test length(readlines(joinpath(summary_dir, "geographic-gains.csv"))) == 17
    @test length(readlines(joinpath(summary_dir, "geographic-coverage.csv"))) == 58
    @test last(readlines(joinpath(summary_dir, "geographic-pass.csv"))) == "example-constant,"
    incomplete = deepcopy(full)
    pop!(incomplete["JP-47"].weeks)
    @test_throws ArgumentError G.export_summary(reference, incomplete, pairs, nothing)

    @test_throws ArgumentError G.omission(extra.id, "empirical")
    @test !(extra.id in keys(pairs))
    regional = Inputs.geographic_fold_inputs(full, extra)
    @test length(regional.retained) == 49
    extra_pair = direct[extra.id]
    path = joinpath(output, string(extra.id), "outbreaks.csv")
    stream = IOBuffer()
    G.write_outbreaks(stream, full, extra_pair)
    @test read(path) == take!(stream)
    annual = split.(readlines(path)[2:end], ',')
    @test length(annual) == 32
    @test Set(first.(annual)) == Set(("JP-35", ("JP-$i" for i in 40:46)...))
    @test all(r -> !isempty(r[5]) && !isempty(r[6]), annual)
    # Neither a failed fit nor an unavailable target is a prediction of zero outbreaks.
    unavailable = (; extra_pair.unconstrained, monotonic=Dict(id => missing for id in extra.targets))
    G.write_outbreaks(stream, full, unavailable)
    partial = split.(split(chomp(String(take!(stream))), '\n')[2:end], ',')
    @test all(r -> !isempty(r[5]) && isempty(r[6]), partial)
    @test getindex.(partial, 3) == getindex.(annual, 3)
    gap = Date(annual[1][3]) + Week(4)
    delete!(extra_pair.monotonic["JP-35"], ("JP-35", gap, gap + Day(6)))
    G.write_outbreaks(stream, full, extra_pair)
    masked = split.(split(chomp(String(take!(stream))), '\n')[2:end], ',')
    @test masked[1][1:3] == annual[1][1:3]
    @test all(isempty, masked[1][4:6])
    @test_throws ArgumentError G.export_summary(reference, full, merge(pairs, Dict(extra.id => extra_pair)), nothing)
end

@testset "Retained geographic fits supply Figure 5 and the separate simulated omission" begin
    isempty(ARGS) ? mktempdir(example) : example(mkpath(only(ARGS)))
end

end
