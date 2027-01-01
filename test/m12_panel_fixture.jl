include("../scripts/m12_example_recovery.jl")
include("../scripts/m12_simulation_panel.jl")
const Sim = M12SimulationPanel
const Format = M9FittingInputs.M9BundleFormat

# Generate a small example in the simulator's format, outside all study
# streams. Placeholder counts specify eligibility only and are never fitted.
function recovery_fixture(root; scenario=:warm_humid_peak, role=:example, index=1,
                          draws=[(; simulation_id="example-seasonal", reporting=:seasonal_reporting, seed=20261231),
                                 (; simulation_id="example-constant", reporting=:constant, seed=20261232)])
    source = mkdir(joinpath(root, "source"))
    ids = ("JP-01", "JP-47", "hhs1", "hhs5")
    write(joinpath(source, "locations.csv"), """
        location_id,country_code,location_name,source_region_id,source_calendar
        JP-01,JP,A,01,japan_diagnosis
        JP-47,JP,B,47,japan_diagnosis
        hhs1,US,C,1,cdc_mmwr
        hhs5,US,D,5,cdc_mmwr
        """)
    write(joinpath(source, "hhs_members.csv"), """
        location_id,state_id,state_name
        hhs1,US-09,A
        hhs1,US-23,B
        hhs5,US-26,C
        hhs5,US-27,D
        """)
    tables = ("weather_daily.csv", "state_population_daily.csv", "demography_daily.csv",
              "coverage.csv", "weekly.csv")
    rng = Xoshiro(20261230)
    weather, states, demo, coverage, weekly = buffers = [IOBuffer() for _ in tables]
    csv(weather, Format.WEATHER_COLUMNS...)
    println(states, Format.STATE_POPULATION_HEADER)
    println(demo, Format.DEMOGRAPHY_HEADER)
    println(coverage, Format.COVERAGE_HEADER)
    csv(weekly, Format.WEEKLY_COLUMNS...)
    for (i, id) in enumerate(ids)
        japan = i <= 2
        country = japan ? "JP" : "US"
        dates = Format.FIRST_DAY[country]:Day(1):Format.LAST_DAY
        members = example_weather(rng, i, japan, dates).members
        names = japan ? (id,) : i == 3 ? ("US-09", "US-23") : ("US-26", "US-27")
        population = japan ? 2_000_000 : 12_000_000
        for (name, member) in zip(names, members)
            for (t, day) in enumerate(dates)
                csv(weather, name, day, member.temperature_c[t], member.specific_humidity_g_kg[t], t % 8)
                japan || csv(states, name, day, member.population_share[t] * population)
            end
            japan || csv(states, name, Format.TERMINAL_DAY, last(member.population_share) * population)
        end
        for day in dates
            csv(demo, id, day, population, population ÷ 40_000)
        end
        csv(demo, id, Format.TERMINAL_DAY, population, "")
        csv(coverage, id, 261 - (i == 3), 261, 0, 0, 0, 0, 0, population, "available", "")
        for (k, start) in enumerate(Format.native_week_starts(country))
            gap = i == 3 && k == 130
            exposure = (japan ? 40 : 800) + k % 20
            csv(weekly, id, start, start + Day(6), year(start + Day(3)), k, gap ? "" : 0,
                exposure, "", gap ? "suppressed" : "present", "")
        end
    end
    for (file, buffer) in zip(tables, buffers)
        write(joinpath(source, file), take!(buffer))
    end
    hashes = Dict(name => digest(joinpath(source, name)) for name in Sim.COPIED_TABLES)
    manifest = Dict("schema_version" => 1, "data_kind" => "synthetic", "files" => hashes)
    Sim.write_toml(joinpath(source, "manifest.toml"), manifest)
    pins = joinpath(ROOT, Sim.PILOT_PINS)
    parameters, settings = [TOML.parsefile(joinpath(pins, name)) for name in ("parameters.toml", "run.toml")]
    panel = Sim.generating_inputs(Sim.read_m9_bundle(source), scenario, parameters, settings)
    Sim.write_simulation(root, panel, draws)
    Sim.write_manifests(root, source, manifest, draws, "fixture", "test/m12_panel_recovery.jl")
    Sim.write_toml(joinpath(root, "run.toml"), Dict(
        "data_kind" => "synthetic", "scenario" => string(scenario), "role" => string(role),
        "replicate_index" => index, "locations" => collect(ids), "daily_waning" => panel.waning,
        "input_sha256" => Dict("m9/$name" => hash for (name, hash) in hashes),
        "truth_sha256" => Dict(name => digest(joinpath(root, name))
                              for name in ("daily_truth.csv", "weekly_truth.csv")),
        "draws" => [Dict("simulation_id" => d.simulation_id, "reporting" => string(d.reporting),
                         "seed" => d.seed, "weekly_sha256" => digest(joinpath(root, d.simulation_id, "weekly.csv")))
                    for d in draws]))
    return panel
end
