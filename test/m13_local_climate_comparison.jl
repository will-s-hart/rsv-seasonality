using Test

include("m12_panel_fixture.jl")
include("../scripts/m13_local_climate_comparison.jl")
const LocalComparison = M13LocalClimateComparison

function comparison_weather(root, bundle, panel)
    directory = mkdir(joinpath(root, "weather"))
    coverage = joinpath(directory, "coverage.csv")
    open(coverage, "w") do io
        println(io, "location,country,year,reference_sd,half_width_sd,days,DJF,MAM,JJA,SON")
        for row in panel, year in 2013:2017, offset in -1:1
            supports = !(row.id == "JP-47" && offset == 1) && year <= 2015
            csv(io, row.id, row.country_code, year, offset, 0.25, 365, 3, 0, supports ? 4 : 0, 0)
        end
    end
    scales = first(panel).scale
    record = Dict("coverage_sha256" => digest(coverage), "primary_half_width_sd" => 0.25,
        "reference_pairs" => [[offset, offset] for offset in -1:1],
        "input_sha256" => Dict(name => digest(joinpath(bundle, name)) for name in LocalComparison.WEATHER_INPUTS),
        "temperature_c" => Dict("mean" => scales[1].centre + 0.3scales[1].sd, "sd" => 0.8scales[1].sd),
        "specific_humidity_g_kg" => Dict("mean" => scales[2].centre, "sd" => scales[2].sd))
    Sim.write_toml(joinpath(directory, "run.toml"), record)
    return directory
end

function mock_calibration(root, key, settings, weather, panel_hash)
    directory = mkdir(joinpath(root, key))
    table = joinpath(directory, "calibration.csv")
    open(table, "w") do io
        println(io, LocalComparison.Calibration.LOCAL_COMPARISON_HEADER)
        for (index, (id, scenario)) in enumerate(LocalComparison.PLANNED_CALIBRATION)
            csv(io, scenario, id, "ok", -1000 + index / 10, -1000, "")
        end
    end
    Sim.write_toml(joinpath(directory, "run.toml"),
        Dict("data_kind" => "synthetic", "configuration" => key,
             "weather_coverage_sha256" => weather.coverage_hash, "weather_run_sha256" => weather.record_hash,
             "fit_settings" => LocalComparison.settings_table(settings),
             "calibration_sha256" => digest(table), "training_panel_sha256" => panel_hash))
    return directory
end

function mock_endpoint(panel, settings; varying)
    network = ClimateNetwork(settings.units)
    surface = varying ? LocationNetwork(network) : network
    problem = LocalComparison.m10_problem(panel, surface; change=settings.japan_baseline_change,
                          smoothing=varying ? settings.local_strength : settings.shared_strength)
    coordinates = only(LocalComparison.m10_initial_points(problem; starts=1))
    n = climate_parameters(network)
    coordinates[1] = 1.2
    coordinates[settings.units + 1] = 0.2
    coordinates[3settings.units + 1] = 0.4
    if varying
        coordinates[n + 1] = 1.5
        coordinates[n + settings.units + 1:n + settings.units + length(panel)] .= (-1, 0, 1, 0)
    end
    if settings.japan_baseline_change
        for row in problem.panel
            isnothing(row.features.change) || (coordinates[last(row.weights)] = log(1.25))
        end
    end
    fit = problem.decode(coordinates)
    waning = fitted_waning(fit, problem.settings.waning)
    return (; problem, result=(; fit, waning, diagnostics=Dict("converged" => true)))
end

function change_bundle_week(root, name, bundle, transform)
    changed = joinpath(root, name)
    cp(bundle, changed)
    table = joinpath(changed, "weekly.csv")
    rows = readlines(table)
    index = findfirst(row -> startswith(row, "hhs1,2015-01-04,"), rows)
    fields = String.(split(rows[index], ','; keepempty=true))
    transform(fields)
    rows[index] = join(fields, ',')
    write(table, join(rows, '\n') * "\n")
    return changed
end

@testset "Figure 2 local climate comparison on original weeks" begin
    mktempdir() do root
        recovery_fixture(root)
        bundle_path = joinpath(root, "example-constant")
        bundle = LocalComparison.read_m9_bundle(bundle_path)
        locations = LocalComparison.available_locations(bundle)
        panel = LocalComparison.m10_inputs(locations).panel
        weather_path = comparison_weather(root, bundle_path, panel)
        weather = LocalComparison.read_weather(weather_path)
        fits = Dict(key => begin
            settings = LocalComparison.fit_settings(1, 10; units=2,
                        japan_baseline_change=key == "japan_baseline_change")
            (; settings, shared=mock_endpoint(panel, settings; varying=false),
               varying=mock_endpoint(panel, settings; varying=true))
        end for key in LocalComparison.CONFIGURATIONS)
        panel_hash_for(locs) = LocalComparison.comparison_panel_sha256(
            LocalComparison.comparison_calendar(locs, weather))
        panel_hash = panel_hash_for(locations)
        batch = mkdir(joinpath(root, "saved-batch"))
        pins = mkdir(joinpath(batch, "inputs"))
        export_module = LocalComparison.M12LocalResponseExport
        for id in ("example-constant", "example-seasonal")
            dir = joinpath(root, id)
            inputs = Dict(name => digest(joinpath(dir, name)) for name in readdir(dir))
            Sim.write_toml(joinpath(pins, id * ".toml"), Dict("panel" => root, "input_sha256" => inputs))
            job = (; directory=batch, id, panel=root, settings=fits["shared"].settings)
            native = export_module.native_calendar(job, weather)
            @test export_module.calibration_panel_sha256(native) == panel_hash
        end
        calibrations = Dict(key => mock_calibration(root, key, pair.settings, weather, panel_hash)
                            for (key, pair) in fits)
        baseline_table = joinpath(calibrations["japan_baseline_change"], "calibration.csv")
        write(baseline_table, replace(read(baseline_table, String), "-1000," => "-1001,"))
        baseline_run = joinpath(dirname(baseline_table), "run.toml")
        baseline_record = TOML.parsefile(baseline_run)
        baseline_record["calibration_sha256"] = digest(baseline_table)
        Sim.write_toml(baseline_run, baseline_record)

        output = joinpath(root, "comparison")
        standard, changed = LocalComparison.write_local_climate_comparison(
            output, bundle_path, weather_path, fits, calibrations)
        @test standard.joint.cutoff ≈ 9.6
        @test changed.joint.cutoff ≈ 10.6
        @test standard.joint.calibration_usable == changed.joint.calibration_usable == 100
        for result in (standard, changed)
            @test result.joint.gain ≈ sum(c -> c.gain, result.countries)
            @test result.joint.gain ≈ sum(row -> row.local_mass - row.shared_mass,
                                         filter(row -> row.paired, result.weekly))
            @test all(c -> c.complete && c.paired_weeks == c.eligible_weeks, result.countries)
            @test only(c for c in result.countries if c.country == :US).unavailable_weeks == 1
            @test all(row -> row.week_end <= Date(2017, 12, 31), result.weekly)
            @test result.joint.supported_shape_difference
            cold_hot = only(t for t in result.transitions if (t.summary.from, t.summary.to) == (:cold_dry, :hot_humid))
            @test cold_hot.summary.supported_locations == 3
            covered = only(r for r in cold_hot.rows if r.id == "hhs1")
            @test covered.shared_log_change ≈ 0.4 * (tanh(1.2 * 1.1 + 0.2) - tanh(1.2 * -0.5 - 0.2))
            unsupported = only(r for r in cold_hot.rows if r.id == "JP-47")
            @test unsupported.supported === false
            @test ismissing(unsupported.local_log_change)
        end
        @test standard.joint.gain != changed.joint.gain
        relabeled = map(changed.transitions) do transition
            (; summary=(; transition.summary..., setting="shared"),
               rows=[(; row..., setting="shared") for row in transition.rows])
        end
        @test isequal(standard.transitions, relabeled)
        record = TOML.parsefile(joinpath(output, "run.toml"))
        @test record["data_kind"] == "synthetic"
        @test record["training_panel_sha256"] == panel_hash
        @test Set(readdir(output)) == Set(["fit_gains.csv", "country_scores.csv", "native_weeks.csv",
                                          "weather_transitions.csv", "weather_contrasts.csv", "run.toml"])

        missing_report = change_bundle_week(root, "missing-report", bundle_path, f -> (f[6] = ""))
        changed_locations = LocalComparison.available_locations(LocalComparison.read_m9_bundle(missing_report))
        shortened_panel = LocalComparison.m10_inputs(changed_locations).panel
        shorter_fits = Dict(key => (; pair.settings,
                        shared=mock_endpoint(shortened_panel, pair.settings; varying=false),
                        varying=mock_endpoint(shortened_panel, pair.settings; varying=true))
                        for (key, pair) in fits)
        shorter_output = joinpath(root, "shorter-comparison")
        shorter, _ = LocalComparison.write_local_climate_comparison(
            shorter_output, missing_report, weather_path, shorter_fits, calibrations)
        @test shorter.joint.calibration_status == "mismatched"
        @test all(ismissing, (shorter.joint.cutoff, shorter.joint.gain_passes, shorter.joint.criteria_met))
        @test isfinite(shorter.joint.gain) && shorter.joint.gain != standard.joint.gain
        @test shorter.countries[2].paired_weeks == standard.countries[2].paired_weeks - 1
        @test TOML.parsefile(joinpath(shorter_output, "run.toml"))["training_panel_sha256"] != panel_hash

        new_counts = change_bundle_week(root, "new-counts", bundle_path, f -> (f[6] = string(parse(Int, f[6]) + 1)))
        new_exposure = change_bundle_week(root, "new-exposure", bundle_path, f -> (f[7] = string(parse(Int, f[7]) + 1)))
        @test panel_hash_for(LocalComparison.read_m9_bundle(new_counts).locations) == panel_hash
        @test panel_hash_for(LocalComparison.read_m9_bundle(new_exposure).locations) != panel_hash
        @test panel_hash_for(locations[2:end]) != panel_hash
        no_week = copy(locations)
        site = first(no_week)
        no_week[1] = typeof(site)(site.id, site.country_code, site.name, site.source_region_id, site.source_calendar,
                                site.dates, site.weeks[3:end], site.population, site.births, site.members, site.coverage)
        @test panel_hash_for(no_week) != panel_hash
        site.births[1] += 1
        @test panel_hash_for(locations) != panel_hash
        site.births[1] -= 1

        pair = fits["shared"]
        compare(fit, cal, w=weather) = LocalComparison.summarize_setting(
            "shared", LocalComparison.comparison_calendar(locations, w),
            fit, cal, w, panel_hash)
        mismatched = compare(pair, calibrations["japan_baseline_change"])
        @test mismatched.joint.calibration_status == "mismatched"
        @test ismissing(mismatched.joint.cutoff)
        @test mismatched.joint.gain == standard.joint.gain
        @test compare(pair, nothing).joint.calibration_status == "missing"

        failed = (; pair.varying..., result=(; pair.varying.result..., diagnostics=Dict("converged" => false)))
        unqualified = compare((; pair..., varying=failed), calibrations["shared"])
        @test unqualified.joint.local_status == "unqualified"
        @test ismissing(unqualified.joint.gain)
        @test ismissing(unqualified.joint.supported_shape_difference)
        @test unqualified.joint.cutoff ≈ standard.joint.cutoff
        @test all(c -> c.paired_weeks == 0 && !c.complete, unqualified.countries)

        shortened = copy(panel)
        first_row = first(shortened)
        shortened[1] = (; first_row..., weeks=first_row.weeks[2:end],
                          observations=first_row.observations[2:end], constants=first_row.constants[2:end])
        incomplete = compare((; pair..., shared=mock_endpoint(shortened, pair.settings; varying=false)),
                             calibrations["shared"])
        @test incomplete.countries[1].paired_weeks == standard.countries[1].paired_weeks - 1
        @test incomplete.countries[2].gain ≈ standard.countries[2].gain
        @test ismissing(incomplete.joint.gain)
        @test incomplete.joint.calibration_status == "mismatched"

        altered_demography = copy(panel)
        demo = first(panel).demo
        pop = copy(demo.population)
        pop[end] += 1
        altered_demography[1] = (; first(panel)..., demo=LocalComparison.Demography(pop, demo.births))
        inconsistent = compare((; pair..., shared=mock_endpoint(altered_demography, pair.settings; varying=false)),
                               calibrations["shared"])
        @test isfinite(inconsistent.joint.gain)
        @test inconsistent.joint.calibration_status == "mismatched"
        @test all(ismissing, (inconsistent.joint.cutoff, inconsistent.joint.criteria_met))

        unknown_support = copy(weather.support)
        delete!(unknown_support, ("hhs1", "US", 1))
        unknown = compare(pair, calibrations["shared"], (; weather..., support=unknown_support))
        @test ismissing(unknown.joint.supported_shape_difference)
        @test unknown.joint.gain == standard.joint.gain
        @test any(t -> t.summary.status == "weather_unavailable", unknown.transitions)

        cal = calibrations["shared"]
        path = joinpath(cal, "run.toml")
        record = TOML.parsefile(path)
        wrong_strength = copy(record["fit_settings"])
        wrong_strength["local_strength"] = 100
        Sim.write_toml(path, merge(record, Dict("fit_settings" => wrong_strength)))
        @test compare(pair, cal).joint.calibration_status == "mismatched"
        old_record = copy(record)
        delete!(old_record, "training_panel_sha256")
        Sim.write_toml(path, old_record)
        legacy = compare(pair, cal)
        @test legacy.joint.calibration_status == "metadata_unavailable"
        @test legacy.joint.gain == standard.joint.gain
        @test all(ismissing, (legacy.joint.cutoff, legacy.joint.gain_passes, legacy.joint.criteria_met))
        table = joinpath(cal, "calibration.csv")
        write(table, join(readlines(table)[1:end-1], '\n') * "\n")
        Sim.write_toml(path, merge(record, Dict("calibration_sha256" => digest(table))))
        partial = compare(pair, cal)
        @test partial.joint.calibration_status == "incomplete"
        @test partial.joint.calibration_usable == 99
        @test ismissing(partial.joint.criteria_met)
    end
end
