using Test

include("../scripts/m12_local_response_export.jl")
include("../scripts/simulation_detection_summary.jl")
using .M12LocalResponseExport: batch_jobs, export_responses, read_weather, compare_job, digest
using .M12LocalResponseExport.M9FittingInputs.M9BundleFormat:
    native_week_starts, WEEKLY_COLUMNS, COVERAGE_HEADER, DEMOGRAPHY_HEADER, FIRST_DAY, TERMINAL_DAY

const SITES = (("JP-01", "JP"), ("hhs1", "US"))

function synthetic_calendar(path, id, count; exposure=100)
    mkpath(path)
    write(joinpath(path, "locations.csv"),
        "location_id,country_code,location_name,source_region_id,source_calendar\n" *
        "JP-01,JP,Example,JP-01,japan_diagnosis\nhhs1,US,Region 1,hhs1,cdc_mmwr\n")
    write(joinpath(path, "hhs_members.csv"), "location_id,state_id,state_name\nhhs1,US-09,Example\n")
    write(joinpath(path, "coverage.csv"),
        COVERAGE_HEADER * "\nJP-01,2,2,0,0,0,0,0,20000,available,\nhhs1,2,2,0,0,0,0,0,900000,available,\n")
    write(joinpath(path, "weather_daily.csv"), "mock weather hash\n")
    write(joinpath(path, "state_population_daily.csv"), "mock population hash\n")
    open(joinpath(path, "demography_daily.csv"), "w") do io
        println(io, DEMOGRAPHY_HEADER)
        for (site, country) in SITES, date in FIRST_DAY[country]:TERMINAL_DAY
            println(io, join((site, date, 20_000, date == TERMINAL_DAY ? "" : 5), ','))
        end
    end
    open(joinpath(path, "manifest.toml"), "w") do io
        TOML.print(io, Dict("schema_version" => 1, "data_kind" => "synthetic", "simulation_id" => id))
    end
    fitted_rows = String[]
    open(joinpath(path, "weekly.csv"), "w") do io
        println(io, join(WEEKLY_COLUMNS, ','))
        for (site, country) in SITES, (index, start) in enumerate(native_week_starts(country))
            finish = start + Day(6)
            eligible = index in (2, 4)
            println(io, join((site, start, finish, year(start + Day(3)), "",
                              eligible ? count : "", eligible ? exposure : "", "", "synthetic", ""), ','))
            if eligible
                push!(fitted_rows, join((site, start, finish, count, exposure, 4.0), ','))
            end
        end
    end
    return fitted_rows, Dict(name => digest(joinpath(path, name)) for name in readdir(path))
end

function mock_fit(path, id, role, model, strength, rows; status="ok", change=false,
                  scores=(-5.0, -5.0), skip_week=false, local_input=-2.0)
    status == "pending" && return
    mkpath(path)
    record = Dict{String,Any}("status" => status, "data_kind" => "synthetic", "simulation_id" => id,
        "role" => role, "configuration" => "shared", "model" => model, "direction" => "free",
        "smoothing" => strength)
    if status == "ok"
        merge!(record, Dict("training_bounds" => ["2013-01-01", "2017-12-31"], "units" => 2,
            "rainfall" => false, "change" => change, "locations" => collect(first.(SITES)),
            "log_likelihood" => sum(scores), "objective" => 700.0,
            "weather_scale" => [Dict("centre" => 8.0, "sd" => 1.0), Dict("centre" => 7.0, "sd" => 1.0)]))
        used = skip_week ? rows[2:end] : rows
        write(joinpath(path, "weekly.csv"),
              "location_id,week_start,week_end,simulated_count,exposure,fitted_count\n" * join(used, '\n') * "\n")
        write(joinpath(path, "locations.csv"), "location_id,training_weeks,log_likelihood\n" *
              "JP-01,2,$(scores[1])\nhhs1,2,$(scores[2])\n")
        weights = [1.0, 0, 0, 0, 0, 0, 1, 0, 1, 0]
        open(joinpath(path, "parameters.toml"), "w") do io
            TOML.print(io, Dict("locations" => Dict(
                "JP-01" => Dict("weights" => vcat(weights, 0.0, 8.0)),
                "hhs1" => Dict("weights" => vcat(weights, local_input)))))
        end
        record["series_sha256"] = Dict(name => digest(joinpath(path, name)) for name in readdir(path))
    end
    open(io -> TOML.print(io, record), joinpath(path, "run.toml"), "w")
end

function mock_batch(root, name, role, reporting, attempts; change=false, exposures=fill(100, length(attempts)))
    directory = mkdir(joinpath(root, name))
    pins = mkdir(joinpath(directory, "inputs"))
    datasets = Dict[]
    panels = Dict{String,String}()
    inputs = Dict{String,String}()
    for (index, attempt) in enumerate(attempts)
        draw = only(d for d in observation_draws(:monotonic, Symbol(role), index)
                    if string(d.reporting) == reporting)
        id = draw.simulation_id
        panel = joinpath(root, "draws", id)
        rows, inputs = synthetic_calendar(joinpath(panel, id), id, index + 2; exposure=exposures[index])
        panels[id] = panel
        push!(datasets, Dict("scenario" => "monotonic", "index" => index,
                             "reporting" => reporting, "panel" => panel))
        open(joinpath(pins, id * ".toml"), "w") do io
            TOML.print(io, Dict("panel" => panel, "input_sha256" => inputs))
        end
        fit(model, strength) = joinpath(directory, "fits", "shared", id, model, "free", string(strength))
        mock_fit(fit("free", 10.0), id, role, "free", 10.0, rows; change)
        mock_fit(fit("varying", 1.0), id, role, "varying", 1.0, rows; change, attempt...)
    end
    config = Dict("name" => "shared", "models" => ["free", "varying"], "units" => 2,
                  "japan_baseline_change" => change, "smoothing" => Dict("free" => 10, "varying" => 1))
    plan = Dict("role" => role, "dataset" => datasets, "configuration" => [config])
    identity = Dict("data_kind" => "synthetic", "schema_version" => 1,
                    "plan" => plan, "resolved_panels" => panels)
    open(io -> TOML.print(io, Dict("identity" => identity)), joinpath(directory, "run.toml"), "w")
    return directory, inputs
end

function mock_weather(root, inputs; complete=true)
    directory = mkdir(joinpath(root, complete ? "weather" : "partial-weather"))
    coverage = joinpath(directory, "coverage.csv")
    open(coverage, "w") do io
        println(io, "location,country,year,reference_sd,half_width_sd,days,DJF,MAM,JJA,SON")
        for (site, country) in SITES, year in 2013:2017, point in -1:1
            !complete && site == "hhs1" && year == 2015 && point == 1 && continue
            # The point passes at exactly seven equivalent days in three years.
            println(io, join((site, country, year, point, 0.25, 365, 3, 0,
                              year <= 2015 ? 4 : 0, 0), ','))
        end
    end
    record = Dict("coverage_sha256" => digest(coverage), "primary_half_width_sd" => 0.25,
                  "reference_pairs" => [[p, p] for p in -1:1], "input_sha256" => inputs,
                  "temperature_c" => Dict("mean" => 10, "sd" => 2),
                  "specific_humidity_g_kg" => Dict("mean" => 7, "sd" => 2))
    open(io -> TOML.print(io, record), joinpath(directory, "run.toml"), "w")
    return directory
end

@testset "Local-response simulation exports" begin
    mktempdir() do root
        cal, inputs = mock_batch(root, "calibration", "calibration", "constant",
                                 [(; scores=(-4.0, -3.0)), (; scores=(-3.0, -3.0))])
        eval, _ = mock_batch(root, "evaluation", "evaluation", "constant",
            [(; scores=(-2.0, -3.0)), (; status="error"), (; skip_week=true)])
        alternative, _ = mock_batch(root, "reporting", "evaluation", "between_location_reporting",
            [(; scores=(-4.0, -5.0), local_input=0.0), (; status="pending")])
        weather = mock_weather(root, inputs)
        output = joinpath(root, "export")
        export_responses(weather, "shared", output, [cal, eval, alternative])
        paths = joinpath.(output, ("calibration.csv", "evaluation.csv"))
        cals, evaluations = [first(read_comparisons(read(path, String), path; local_responses=true)) for path in paths]
        @test getproperty.(cals, :gain) == [3, 4]
        @test all(c -> ismissing(c.supported_shape), cals)
        cal_jobs = batch_jobs(cal, "shared").jobs
        @test all(job -> compare_job(job, read_weather(weather)).panel_hash ==
                         TOML.parsefile(joinpath(output, "run.toml"))["training_panel_sha256"], cal_jobs)
        @test length(unique(digest(joinpath(job.shared_path, "weekly.csv")) for job in cal_jobs)) == 2
        @test evaluations[1].gain == 5
        @test evaluations[1].supported_shape === true
        @test all(ismissing, [evaluations[i].gain for i in (2, 3, 5)])
        @test evaluations[4].gain == 1
        @test evaluations[4].scenario == "between_location_reporting"
        @test evaluations[4].supported_shape === false
        @test occursin(",incomplete_coverage,,,true", read(paths[2], String))
        fit_csv = read(joinpath(output, "fit_coverage.csv"), String)
        @test occursin(",ok,ok,JP,1,260,2,2,-2.0,-5.0,3.0", fit_csv)
        @test occursin(",ok,ok,US,1,260,2,2,-5.0,-5.0,0.0", fit_csv)
        @test occursin(",error,ok,US,", fit_csv)
        @test occursin(",pending,ok,US,", fit_csv)

        job = first(batch_jobs(eval, "shared").jobs)
        result = compare_job(job, read_weather(weather))
        transition = only(c for c in result.comparison.contrasts if c.from == :intermediate && c.to == :hot_humid)
        @test transition.ids == ["JP-01", "hhs1"]
        @test transition.changes ≈ [tanh(4.0) - tanh(2.0), tanh(2.0)]
        partial = compare_job(job, read_weather(mock_weather(root, inputs; complete=false)))
        @test partial.fit_status == "ok"
        @test partial.weather_status == "weather_unavailable"
        write(joinpath(job.local_path, "locations.csv"),
              "location_id,training_weeks,log_likelihood\nJP-01,2,-1.0\nhhs1,2,-1.0\n")
        @test compare_job(job, read_weather(weather)).fit_status == "incomplete_coverage"

        summary = joinpath(root, "summary")
        run_detection_summary(paths..., 0.5, summary; local_responses=true)
        @test length(readlines(joinpath(summary, "detection_summary.csv"))) == 3
        planned = joinpath(root, "planned")
        run_detection_summary(paths..., 0.05, planned; planned_study=true, local_responses=true)
        @test occursin(",100,98,0.05,incomplete,", read(joinpath(planned, "detection_summary.csv"), String))

        baseline, _ = mock_batch(root, "baseline", "calibration", "constant",
                                 [(; scores=(-4.0, -3.0))]; change=true)
        @test_throws ErrorException export_responses(weather, "shared", joinpath(root, "mixed"), [baseline, eval])
        cutoff_inputs = joinpath(root, "baseline-export")
        export_responses(weather, "shared", cutoff_inputs, [baseline])
        @test length(readlines(joinpath(cutoff_inputs, "calibration.csv"))) == 2
        @test readlines(joinpath(cutoff_inputs, "evaluation.csv")) == [LOCAL_COMPARISON_HEADER]

        mixed, _ = mock_batch(root, "mixed-panel", "calibration", "constant",
                              [(; scores=(-4.0, -3.0)), (; scores=(-3.0, -3.0))]; exposures=[100, 101])
        mixed_output = joinpath(root, "mixed-panel-export")
        export_responses(weather, "shared", mixed_output, [mixed])
        @test !haskey(TOML.parsefile(joinpath(mixed_output, "run.toml")), "training_panel_sha256")
        @test length(readlines(joinpath(mixed_output, "calibration.csv"))) == 3

        job = first(batch_jobs(mixed, "shared").jobs)
        write(joinpath(job.panel, job.id, "demography_daily.csv"), "unmatched demography")
        unverified = compare_job(job, read_weather(weather))
        @test unverified.comparison.gain == 3
        @test isnothing(unverified.panel_hash)
    end
end
