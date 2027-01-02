module TestFigureThreeScenarios

using Dates, Statistics, Test, TOML, RSVSeasonality

include("../scripts/m13_figure_three_scenarios.jl")
const Figure = M13FigureThreeScenarios
const Refits = Figure.Refits
const Format = Refits.M9FittingInputs.M9BundleFormat

function write_table(rows, directory, filename, header)
    open(joinpath(directory, filename), "w") do io
        println(io, join(header, ','))
        rows(io)
    end
end

function mock_bundle(directory)
    ids = ("JP-02", "hhs2")
    countries = ("JP", "US")
    states = ("US-34", "US-36")
    jp, us = ids
    write(joinpath(directory, "manifest.toml"), "schema_version = 1\ndata_kind = \"synthetic\"\n")
    write_table(directory, "locations.csv", Format.LOCATION_COLUMNS) do io
        Figure.csv_row(io, jp, "JP", "Synthetic prefecture", jp, "japan_diagnosis")
        Figure.csv_row(io, us, "US", "Synthetic HHS region", us, "cdc_mmwr")
    end
    write_table(directory, "hhs_members.csv", Format.MEMBER_COLUMNS) do io
        for state in states
            Figure.csv_row(io, us, state, state)
        end
    end
    write_table(directory, "coverage.csv", Refits.M9FittingInputs.COVERAGE_COLUMNS) do io
        for id in ids
            Figure.csv_row(io, id, 261, 260, 0, 0, 0, 0, 0, 1_000_000, "available", "")
        end
    end
    write_table(directory, "weather_daily.csv", Format.WEATHER_COLUMNS) do io
        for (j, id) in enumerate((jp, states...))
            opening = Format.FIRST_DAY[j == 1 ? "JP" : "US"]
            for day in opening:Day(1):Format.LAST_DAY
                seasonal = cospi(2 * dayofyear(day) / 365.25)
                offset = (j - 2) * 0.08
                # Different weather in each state, including days on opposite sides of the cap.
                Figure.csv_row(io, id, day, 15 + 10 * (seasonal + offset),
                    9 + 4 * (seasonal + offset), 0)
            end
        end
    end
    write_table(directory, "demography_daily.csv", split(Format.DEMOGRAPHY_HEADER, ',')) do io
        for (id, country) in zip(ids, countries), day in Format.FIRST_DAY[country]:Day(1):Format.TERMINAL_DAY
            Figure.csv_row(io, id, day, 1_000_000, day == Format.TERMINAL_DAY ? missing : 25)
        end
    end
    write_table(directory, "state_population_daily.csv", split(Format.STATE_POPULATION_HEADER, ',')) do io
        for (state, pop) in zip(states, (250_000, 750_000)), day in Format.FIRST_DAY["US"]:Day(1):Format.TERMINAL_DAY
            Figure.csv_row(io, state, day, pop)
        end
    end
    write_table(directory, "weekly.csv", Format.WEEKLY_COLUMNS) do io
        for (id, country) in zip(ids, countries), start in Format.native_week_starts(country)
            midpoint = start + Day(3)
            count = round(Int, (1 + cospi(4 * dayofyear(midpoint) / 365.25))^2 * 14 + 2)
            denominator = country == "JP" ? 20 : 800
            # A native week with no tests is unavailable in every scenario.
            id == us && start == Date(2013, 9, 1) && (count = denominator = 0)
            Figure.csv_row(io, id, start, start + Day(6), year(midpoint), missing,
                           count, denominator, false, "complete", missing)
        end
    end
end

function mock_endpoint(panel, settings, model, direction; perturbation=0.0)
    problem = Refits.paired_regional_problem(panel, settings, model, direction)
    z = only(Refits.m10_starts(problem; starts=1))
    z[1:problem.nweights] .= 0
    if model === :monotonic
        z[[1, 5, 9, 13]] .= [0.42, 0.35, 0.35, 0.8]
    else
        z[[1, 3, 5, 7, 9, 11, 13, 15]] .= [1.2, -1.2, 0.9, -0.9, -1.5, -1.5, 0.65 + perturbation, 0.65]
        model === :varying && (z[[17, 21, 22]] .= [0.6, -0.9, 0.8])
    end
    lower = Refits.training_local_lower_bounds(0.5)
    for (i, row) in enumerate(panel)
        monotonic = model === :monotonic
        nuisance = [log(monotonic ? 2.7 : 1.45), monotonic ? 0.75 : 0.59,
                    log(monotonic ? 0.001 : 0.0002),
                    log(monotonic ? 0.1 : (row.country_code == "JP" ? 0.002 : 0.03))]
        z[problem.nweights + 4i - 3:problem.nweights + 4i] .= Refits.encode_local(nuisance, lower)
    end
    z[end] = log(model === :monotonic ? 180 : 325)
    return Dict("status" => "ok", "coordinates" => z)
end

function mock_fit_set(panel, settings; perturbation=0.0)
    endpoint(model, direction) = mock_endpoint(panel, settings, model, direction; perturbation)
    return Dict{String,Any}("selected_monotonic_direction" => "decreasing", "fits" => Dict(
        "free" => Dict("free" => endpoint(:free, :free)),
        "varying" => Dict("free" => endpoint(:varying, :free)),
        "monotonic" => Dict("increasing" => endpoint(:monotonic, :increasing),
                            "decreasing" => endpoint(:monotonic, :decreasing))))
end

function mock_records(directory)
    bundle_dir = mkdir(joinpath(directory, "bundle"))
    mock_bundle(bundle_dir)
    bundle = Refits.read_m9_bundle(bundle_dir)
    panel = Refits.m10_inputs(bundle.locations).panel
    strengths_path = joinpath(directory, "strengths.toml")
    write(strengths_path, "[shared]\nfree = 1\nvarying = 1\nmonotonic = 1\n")
    settings = Refits.refit_settings(strengths_path; draws=5)
    run = Refits.paired_regional_run_record(bundle_dir, "synthetic", panel, settings, strengths_path, now(UTC))
    refits_dir = mkdir(joinpath(directory, "refits"))
    draw_dir = mkdir(joinpath(refits_dir, "draws"))
    Refits.write_refit_record(joinpath(refits_dir, "run.toml"), run)
    point_path = joinpath(directory, "point.toml")
    point = merge(run, mock_fit_set(panel, settings))
    Refits.write_refit_record(point_path, point)
    for (i, shift) in enumerate((-0.1, 0.08, 0.21, 0.26))
        draw = mock_fit_set(panel, settings; perturbation=shift)
        draw["draw"] = i
        if i == 3
            draw["selected_monotonic_direction"] = "unavailable"
            draw["fits"]["monotonic"]["decreasing"] = Dict("status" => "unusable", "failure" => "fit_checks_failed")
        elseif i == 4
            draw["fits"]["varying"]["free"] = Dict("status" => "blocked", "failure" => "shared_fit_unavailable")
            draw["fits"]["free"]["free"] = Dict("status" => "unusable", "failure" => "fit_checks_failed")
        end
        Refits.write_refit_record(joinpath(draw_dir, "draw-00$i.toml"), draw)
    end
    return (; bundle, bundle_dir, panel, run, refits_dir, point, point_path)
end

@testset "Paired chronological peak dates" begin
    calendar = (; id="JP-02", country_code="JP", day_one=Date(2013, 1, 1), years=[2013 => 1:364])
    series(midpoints...) = (; annual=[(; count=length(midpoints),
                                    peaks=[(; midpoint) for midpoint in midpoints])])
    draw(fitted, no_climate) = (; fitted, no_climate, monotonic=missing, capped=missing,
                               fixed_susceptibility=missing)
    draws = [draw(series(8, 22, 36), series(15, missing)),
             draw(series(22), series(15, 36)),
             draw((; annual=[(; count=missing, peaks=missing)]), missing)]
    out = IOBuffer()
    Figure.write_peak_date_pairs(out, calendar, draws)
    lines = split(String(take!(out)), '\n'; keepempty=false)
    @test count(line -> startswith(line, "JP-02,JP,no_climate,"), lines) == 9
    @test "JP-02,JP,no_climate,2013,1,1,dated,2013-01-08,dated,2013-01-15,7" in lines
    @test "JP-02,JP,no_climate,2013,1,2,dated,2013-01-22,date_unavailable,," in lines
    @test "JP-02,JP,no_climate,2013,1,3,dated,2013-02-05,absent,," in lines
    @test "JP-02,JP,no_climate,2013,2,1,dated,2013-01-22,dated,2013-01-15,-7" in lines
    @test "JP-02,JP,no_climate,2013,2,2,absent,,dated,2013-02-05," in lines
    @test "JP-02,JP,no_climate,2013,2,3,absent,,absent,," in lines
    @test "JP-02,JP,no_climate,2013,3,3,count_unavailable,,trajectory_unavailable,," in lines
end

@testset "Exact empirical Figure 3 intervals" begin
    day_one = Date(2013, 1, 1)
    calendar = (; id="JP-02", name="Synthetic prefecture", country_code="JP", day_one,
                days=[day_one], weeks=[(; start_date=day_one)], reported=[missing],
                starts=[1], years=[2013 => 1:364])
    function series(rank)
        midpoint = 4 + 7 * (rank - 1)
        peaks = [(; midpoint, height=float(rank))]
        rank > 1 && push!(peaks, (; midpoint=midpoint + 56, height=float(rank^2)))
        annual = [(; count=length(peaks), peaks)]
        return (; annual, effective_reproduction=[rank / 10], susceptible_fraction=[rank / 100],
                weekly=[rank + 0.5])
    end
    draw(fitted) = (; fitted, no_climate=missing, monotonic=missing, capped=missing,
                    fixed_susceptibility=missing)
    draws = vcat(draw.(series.(40:-1:1)), [draw(missing)])
    files = (; locations=IOBuffer(), daily=IOBuffer(), weekly=IOBuffer(), annual=IOBuffer(),
             peaks=IOBuffer(), count_transitions=IOBuffer(), peak_intervals=IOBuffer(),
             peak_date_pairs=IOBuffer())
    Figure.write_location(files, calendar, draw(series(20)), draws)
    @test String(take!(files.daily)) == "JP-02,fitted,2013-01-01,2.0,0.2,0.1,3.9,0.01,0.39,40\n"
    @test "JP-02,JP,fitted,2013-01-04,20.5,1.5,39.5,40" in readlines(seekstart(files.weekly))
    @test "JP-02,JP,fitted,2013,2013-01-01,2013-12-30,2,1,2,40" in readlines(seekstart(files.annual))
    @test "JP-02,JP,fitted,2013,1,2013-05-17,20.0,2013-01-04,2013-09-27,1.0,39.0,40" in
          readlines(seekstart(files.peaks))

    endpoints = [(; endpoint=sample.fitted) for sample in draws]
    Figure.write_location_supplement(files, calendar, draws, endpoints, fill((; endpoint=missing), 41))
    @test "JP-02,2013,2013-01-01,2013-12-30,fitted,41,1,0,0,40,0,0.95,first_peak_date,0,40,0,2013-01-04,2013-09-27" in
          readlines(seekstart(files.peak_intervals))
end

@testset "Regional climate and susceptibility scenarios" begin
    mktempdir() do directory
        (; bundle, bundle_dir, panel, run, refits_dir, point, point_path) = mock_records(directory)
        recovered(model) = Figure.recover_endpoint(panel, run, point, model)
        monotonic = recovered(:monotonic)
        @test monotonic.endpoint.direction === :decreasing
        for model in Figure.MODELS, i in eachindex(panel)
            neural = recovered(model)
            endpoint = neural.endpoint
            row = endpoint.problem.panel[i]
            cal = Figure.model_calendar(bundle.locations[i], row)
            @test length(cal.weeks) == length(bundle.locations[i].weeks)
            @test first(cal.weeks).start_date == first(row.days) < Date(2013, 1, 1)
            runs = Figure.scenario_trajectories(neural, monotonic, i, (0, 0))
            @test all(r -> r.status == "ok", runs)
            (; fitted, no_climate, capped, fixed_susceptibility) = map(r -> r.trajectory, runs)
            alternative = runs.monotonic.trajectory
            nuisance = endpoint.fit.locals[i]
            @test alternative.log_reproduction ≈ nuisance[1] .+ Figure.daily_climate(monotonic.endpoint, i)
            @test no_climate.log_reproduction == fill(nuisance[1], length(row.days))
            @test fitted.susceptible_fraction[1] ≈ alternative.susceptible_fraction[1] ≈
                Refits.opening_susceptible_fraction(nuisance)
            @test endpoint.waning != monotonic.endpoint.waning

            for (trajectory, effect) in ((fitted, Figure.daily_climate(endpoint, i)),
                                         (alternative, Figure.daily_climate(monotonic.endpoint, i)))
                predictions, manual = Refits.local_predictions(row, [1], nuisance, reshape(effect, 1, :);
                                                               endpoint.waning)
                @test weekly_totals(trajectory.daily_reports, row.weeks) ≈ predictions
                @test trajectory.susceptible_fraction ≈ manual.susceptible[1:end-1] ./ row.demo.population[1:end-1]
                @test trajectory.effective_reproduction ≈ trajectory.susceptible_fraction .* exp.(nuisance[1] .+ effect)
            end
            # A state's cap uses its own weather before averaging the log effects.
            features = row.features
            weather = row.climate.weather
            weights = endpoint.fit.weights
            global_weights = weights[1:features.shared]
            surface = model === :free ? x -> features.surface(global_weights, x) :
                location_surface(features.surface, global_weights, weights[features.shared+i])
            value(x) = surface(x) - endpoint.response.centre
            manual_cap(day) = sum(axes(weather, 1)) do state
                x = weather[state, day]
                changed = all(>=(0), x) ? min(value(x), value((0, 0))) : value(x)
                changed * row.climate.shares[state, day]
            end
            @test capped.log_reproduction ≈ nuisance[1] .+ manual_cap.(eachindex(row.days))
            @test any(capped.log_reproduction .< fitted.log_reproduction)

            n = Dates.value(first(cal.days) + Year(4) - first(cal.days))
            @test n == 1461
            @test all(==(first(fixed_susceptibility.susceptible_fraction)), fixed_susceptibility.susceptible_fraction)
            @test first(fixed_susceptibility.susceptible_fraction) ≈ mean(fitted.susceptible_fraction[1:n])
            @test mean(fixed_susceptibility.daily_infections[n-20:n]) ≈
                row.demo.population[1] * exp(nuisance[3]) rtol=1e-8
            @test fixed_susceptibility.log_reproduction .- fitted.log_reproduction ≈
                fill(fixed_susceptibility.log_baseline_adjustment, length(row.days))
            @test Figure.scenario_trajectories(neural, monotonic, i, missing).capped.status ==
                "intermediate_weather_unsupported"
            @test Figure.run_scenario(() -> missing; missing_reason="incidence_balance_unavailable").status ==
                "incidence_balance_unavailable"
        end

        output = joinpath(directory, "output")
        Figure.run_figure_three(bundle_dir, point_path, refits_dir, output)
        record = TOML.parsefile(joinpath(output, "run.toml"))
        @test record["cap_reference_supported"]
        @test record["data_kind"] == "synthetic"
        @test record["interval_level"] === 0.95
        @test record["missing_draw_records"] == [5]
        @test length(record["refit_draw_sha256"]) == 4
        @test haskey(record, "finished_at_utc")
        for model in ("free", "varying")
            dir = joinpath(output, model)
            daily = readlines(joinpath(dir, "daily.csv"))
            @test length(daily) == 1 + 2 * 1826 * 5
            @test endswith(daily[2], ",3")
            @test all(line -> endswith(line, ",2"), filter(line -> occursin(",monotonic,", line), daily))
            weekly = readlines(joinpath(dir, "weekly.csv"))
            @test "hhs2,US,monotonic,2013-09-04,,,,0" in weekly
            status = readlines(joinpath(dir, "scenarios.csv"))
            @test "JP-02,3,monotonic,monotonic_fit_unavailable,monotonic_direction_unavailable," in status
            @test "JP-02,5,fitted,neural_fit_unavailable,draw_record_missing," in status
            annual = readlines(joinpath(dir, "annual.csv"))
            @test any(line -> occursin("hhs2,US,fitted,2013,", line), annual)
            @test any(line -> occursin("JP-02,JP,reported,2014", line), annual)
            peaks = readlines(joinpath(dir, "peaks.csv"))
            @test any(line -> startswith(line, "JP-02,JP,fitted,"), peaks)
            transitions = readlines(joinpath(dir, "count_transitions.csv"))
            @test any(line -> occursin(",monotonic,2,1,5,2,1,", line), transitions)
            intervals = readlines(joinpath(dir, "peak_intervals.csv"))
            @test any(line -> occursin(",monotonic,5,2,1,", line), intervals)
            pairs = readlines(joinpath(dir, "peak_date_pairs.csv"))
            @test first(pairs) == Figure.HEADERS.peak_date_pairs
            @test "hhs2,US,monotonic,2013,1,1,count_unavailable,,count_unavailable,," in pairs
            @test "JP-02,JP,capped,2014,5,2,trajectory_unavailable,,trajectory_unavailable,," in pairs
            @test any(line -> occursin(r"^JP-02,JP,monotonic,2014,3,1,dated,.*?,trajectory_unavailable,,$", line), pairs)
        end
        @test_throws ArgumentError Figure.run_figure_three(bundle_dir, point_path, refits_dir, output)
        @test_throws ErrorException Figure.run_scenario(() -> error("unexpected failure"))

        if haskey(ENV, "RSV_FIGURE_THREE_SMOKE")
            cp(output, ENV["RSV_FIGURE_THREE_SMOKE"])
        end
    end
end

end
