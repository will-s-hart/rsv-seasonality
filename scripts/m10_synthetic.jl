# Numerical fitting examples only. No observed surveillance or weather.
include("m10_fit.jl")

function example_weather(rng, i, japan, dates)
    n = length(dates)
    members = japan ? 1 : 2
    shares = ones(members, n)
    if !japan
        shares[1, :] .= [0.65 + 0.05sin(t / 120) for t in 1:n]
        shares[2, :] .= 1 .- shares[1, :]
    end
    states = map(1:members) do m
        phase = [2π * (t - 205) / 365.25 + 0.1m for t in 1:n]
        temp = 13 .+ 3sin(i) .+ 10cos.(phase) .+ 2randn(rng, n) .+ 2m
        humidity = 9 .+ 2cos(i) .+ 4cos.(phase .- 0.3) .+ 0.8randn(rng, n)
        (; id="member-$m", temperature_c=temp, specific_humidity_g_kg=humidity,
           population_share=shares[m, :])
    end
    return (; id="synthetic-$i", members=states, dates)
end

function monotonic_example(; locations=4, prefectures=2, through=Date(2015, 12, 31), seed=20261229)
    rng = Xoshiro(seed)
    calendars = [(i <= prefectures ? Date(2012, 12, 31) : Date(2012, 12, 30)):Day(1):through
                 for i in 1:locations]
    raw = [example_weather(rng, i, i <= prefectures, days) for (i, days) in enumerate(calendars)]
    weather = prepare_climate_panel((_, date) -> date >= Date(2013, 1, 1), raw)
    effects = map(weather.rows) do row
        matrices = [reduce(hcat, collect.(member)) for member in eachrow(row.weather)]
        RSVSeasonality.simulation_climate_effect(:monotonic, matrices, row.shares)
    end
    centre = RSVSeasonality.simulation_climate_centre(
        [e[s.reference_days] for (e, s) in zip(effects, weather.rows)])
    return map(eachindex(calendars)) do i
        days, climate = calendars[i], weather.rows[i]
        truth = effects[i] .- centre
        japan = i <= prefectures
        weeks = [t:t+6 for t in 8:7:length(days)-6]
        demo = constant_demography(1_000_000, length(days); births_per_day=25)
        row = (; id="synthetic-$i", country_code=japan ? "JP" : "US", days, demo, weeks, climate, weather.scale, truth)
        nuisance = [log(1.8 + 0.12sin(i)), 0.55, log(0.0003), log(japan ? 0.002 : 0.025)]
        signals, _ = local_predictions(row, [1], nuisance, reshape(truth, 1, :); waning=-expm1(-1 / WANING_DAYS))
        if japan
            sites = SentinelSites(20, ReportingUnknown)
            observations = [JapanObservation(sample_reports(rng, NB2(20mu, 40)), sites) for mu in signals]
            constants = zeros(length(weeks))
        else
            tests = ReportedTests(PCR, 800)
            law(mu) = BetaBinomialPositivity(conditional_test_positivity(mu, 800), 400)
            observations = [USObservation(PCR, sample_positives(rng, 800, law(mu)), tests) for mu in signals]
            constants = [observation_loglikelihood(obs, BinomialPositivity(0.5)) + 800log(2)
                         for obs in observations]
        end
        true_expected = japan ? 20 .* signals : [800 * conditional_test_positivity(mu, 800) for mu in signals]
        (; row..., observations, constants, true_expected)
    end
end

function describe_fit(label, result, rows; details=true)
    (; diagnostics, fit, predictions, loglikelihood) = result
    observed(obs) = obs isa JapanObservation ? obs.cases : obs.positives
    errors = [mean(abs2, p.effect[row.climate.reference_days] - row.truth[row.climate.reference_days])
              for (row, p) in zip(rows, predictions)]
    println(label, " LL=", loglikelihood, " penalised=", fit.score, " gradient=", fit.gradient_maximum,
            " converged=", diagnostics["converged"], " immunity days=", result.immunity_days,
            " log effect RMSE=", sqrt(mean(errors)))
    for b in diagnostics["bound_diagnostics"]
        b["flagged"] && println(b)
    end
    for (row, p) in zip(rows, predictions)
        counts = observed.(row.observations)
        println(row.id, " observed/fitted totals ", sum(counts), " / ", round(sum(p.expected); digits=1),
                " peak weeks ", argmax(counts), " / ", argmax(p.expected),
                " weekly correlation ", round(cor(counts, p.expected); digits=3),
                " log effect range ", round.(extrema(p.effect); digits=3))
        if details
            # Consecutive four-week averages, retaining the final partial block.
            blocks(v) = round.([mean(block) for block in Iterators.partition(v, 4)]; digits=2)
            println("observed ", blocks(counts), "\nfitted   ", blocks(p.expected))
            println("log effect ", blocks([mean(p.effect[w]) for w in row.weeks]))
        end
    end
end

function m10_record(rows, started, starts, iterations)
    snapshot = get(ENV, "RSV_SOURCE_COMMIT", nothing)
    commit = isnothing(snapshot) ? readchomp(`git -C $ROOT rev-parse HEAD`) : snapshot
    occursin(r"^[0-9a-f]{40}$", commit) || error("invalid snapshot commit")
    dirty = !isnothing(snapshot) || !isempty(readchomp(`git -C $ROOT status --porcelain`))
    return Dict{String,Any}(
        "commit" => commit, "tracked_changes" => dirty, "julia" => string(VERSION),
        "environment_sha256" => digest(joinpath(dirname(Base.active_project()), "Manifest.toml")),
        "optimiser_seed" => SEED,
        "threads" => Threads.nthreads(), "blas_threads" => BLAS.get_num_threads(),
        "training_bounds" => ["2013-01-01", string(last(first(rows).days))],
        "locations" => [r.id for r in rows], "prefectures" => count(training_is_japan, rows),
        "weeks" => sum(r -> length(r.weeks), rows), "starts" => starts, "maximum_iterations" => iterations,
        "maximum_curvature_restarts" => length(rows) > 4 ? MAX_REGIONAL_RESTARTS : 0,
        "iterations_per_restart" => 500, "units" => 4, "rainfall" => false, "change" => false, "smoothing" => 1.0, "ridge" => 0.1,
        "lag_days" => 0, "daily_importation_fraction" => IMPORTATION_FRACTION,
        "generation_mass" => MODEL.generation.mass, "recovery_mass" => MODEL.recovery.mass,
        "japan_delay_mass" => DELAYS.japan.mass, "us_delay_mass" => DELAYS.us.mass,
        "prehistory_days" => HISTORY_DAYS, "lower" => training_local_lower_bounds(0.5),
        "upper" => LOCAL_UPPER, "gradient_tolerance" => TRAINING_GRADIENT_TOLERANCE,
        "japan_law" => "nb2_offset", "pcr_law" => "beta_binomial", "screen" => "all complete weeks",
        "japan_shape_bounds" => collect(JAPAN_SHAPE_BOUNDS), "pcr_concentration_bounds" => collect(KAPPA_BOUNDS),
        "started_at_utc" => started, "models" => Dict{String,Any}())
end

function example_record(rows, started, starts, iterations)
    data = IOBuffer()
    for r in rows
        print(data, r.id, r.days, r.weeks, r.observations, r.demo.population, r.demo.births,
              r.climate.weather, r.climate.shares)
    end
    return merge(m10_record(rows, started, starts, iterations), Dict{String,Any}(
        "inputs_sha256" => bytes2hex(sha256(take!(data))), "synthetic" => true,
        "generator" => "monotonic", "generator_seed" => 20261229,
        "generator_source_sha256" => digest(@__FILE__),
        "generating_model" => Dict("cold_dry_multiplier" => 1.2,
            "baseline" => "1.8 + 0.12 sin(location index)", "opening_share" => 0.55,
            "prehistory_rate" => 0.0003, "population" => 1_000_000, "births_per_day" => 25,
            "japan_reporting" => 0.002, "us_reporting" => 0.025, "sites" => 20, "tests" => 800,
            "japan_shape" => 40, "pcr_concentration" => 400, "members_per_us_region" => 2,
            "immunity_days" => WANING_DAYS, "daily_waning" => -expm1(-1 / WANING_DAYS))))
end

# Keep the original calendars, including the opening days used for
# propagation. Each column comes from the same selected fit as run.toml.
function write_comparison(output, rows, fits)
    open(joinpath(output, "weekly.csv"), "w") do weekly
        open(joinpath(output, "daily.csv"), "w") do daily
            csv(weekly, "location", "week_start", "week_end", "simulated_count",
                "generating_mean", keys(fits)...)
            csv(daily, "location", "date", "generating_log_effect", keys(fits)...)
            for (i, row) in enumerate(rows)
                predictions = map(fit -> fit.predictions[i], values(fits))
                all(p -> p.id == row.id, predictions) || error("location order changed")
                for (k, week) in enumerate(row.weeks)
                    obs = row.observations[k]
                    count = obs isa JapanObservation ? obs.cases : obs.positives
                    csv(weekly, row.id, row.days[first(week)], row.days[last(week)],
                        count, row.true_expected[k], (p.expected[k] for p in predictions)...)
                end
                for t in eachindex(row.days)
                    csv(daily, row.id, row.days[t], row.truth[t], (p.effect[t] for p in predictions)...)
                end
            end
        end
    end
end

function run_example(mode, output)
    mode in ("compare", "scale") || error("choose compare or scale")
    ispath(output) && error("choose a new output folder")
    started = now(UTC)
    scale = mode == "scale"
    starts, iterations = scale ? (1, 600) : (2, 500)
    rows = scale ? monotonic_example(; locations=57, prefectures=47, through=Date(2017, 12, 31)) :
                   monotonic_example()
    record = example_record(rows, started, starts, iterations)
    immunity_days = WANING_DAYS
    println("Synthetic, weeks=", record["weeks"])
    if scale
        # Time a complete fit including start construction, compilation and
        # diagnostics. Exclude generating the panel and printing results.
        elapsed = @elapsed free = m10_fit(m10_problem(rows, ClimateNetwork(); immunity_days); starts, iterations)
        fits = (; free)
    else
        elapsed = @elapsed comparison = compare_networks(rows; immunity_days, starts, iterations)
        println("Selected direction = ", comparison.selected)
        fits = (; comparison.free, comparison.increasing, comparison.decreasing)
    end
    println("Fit seconds = ", elapsed)
    record["elapsed_seconds"] = elapsed
    for (label, result) in pairs(fits)
        describe_fit(label, result, rows; details=!scale)
        d = result.diagnostics
        d["log_likelihood"] = result.loglikelihood
        d["coordinates"] = result.fit.z
        d["start_diagnostics"] = [Dict("objective" => -r.score, "gradient_maximum" => r.gradient_maximum,
                                       "iterations" => r.iterations) for r in result.runs]
        record["models"][string(label)] = d
    end
    record["finished_at_utc"] = now(UTC)
    mkdir(output)
    if !scale
        write_comparison(output, rows, fits)
        record["series_sha256"] = Dict(file => digest(joinpath(output, file))
                                        for file in ("weekly.csv", "daily.csv"))
    end
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 || error("usage: m10_synthetic.jl compare|scale NEW_OUTPUT")
    BLAS.set_num_threads(1)
    run_example(ARGS...)
end
