#!/usr/bin/env julia
# Run with --project=environments/pilot-profile. Only complete training weeks enter.
using RSVSeasonality, Optim, ForwardDiff, SpecialFunctions
using Dates, LinearAlgebra, Statistics, SHA, TOML, Random

module WeatherGeometry
include("pilot_weather_directions.jl")
end
const Geo = WeatherGeometry
const ROOT = dirname(@__DIR__)
const IDS = Geo.LOCATIONS
const JAPAN_SHAPE = 15.0
const HISTORY_DAYS = 40
const WANING_DAYS = 300
const WANING = 1 - exp(-1 / WANING_DAYS)
const IMPORTATION_FRACTION = 2e-6
const RMS_GRID = [-0.020, -0.010, 0.0, 0.010, 0.020]
const HISTORY_MAX = parse(Float64, get(ENV, "RSV_PROFILE_HISTORY_MAX", "0.02"))
const DEFAULT_REPRODUCTION_NUMBER_FLOOR = 1.05
const LOCAL_LOWER = [log(DEFAULT_REPRODUCTION_NUMBER_FLOOR), 0.05, log(1e-8), -20.0]
const LOCAL_UPPER = [log(6.0), 0.95, log(HISTORY_MAX), 0.0]
const KAPPA_BOUNDS = (0.05, 1e6)
const CLIMATE_GUARD = 10.0
const SEED = 20261209
const TUNING_PERIOD = Date(2017, 1, 1):Day(1):Date(2017, 12, 31)

erlang_cdf(shape, mean) = x -> x <= 0 ? 0.0 :
    1 - exp(-shape * x / mean) * sum((shape * x / mean)^n / factorial(n) for n in 0:shape-1)
const MODEL = RenewalModel(discretize_delay(erlang_cdf(8, 7.0), 21; first_lag=1),
                           discretize_delay(erlang_cdf(4, 10.0), 35; first_lag=1))
const DELAYS = (japan=discretize_delay(erlang_cdf(4, 5.5), 25),
                us=discretize_delay(erlang_cdf(4, 6.5), 30))

digest(path) = bytes2hex(sha256(read(path)))
csv(io, row...) = println(io, join(row, ','))
logistic(x) = (1 + tanh(x / 2)) / 2
bounded(x, lo, hi) = lo + (hi - lo) * logistic(x)
unbound(x, lo, hi) = (p = clamp((x - lo) / (hi - lo), 1e-8, 1 - 1e-8); log(p / (1 - p)))
decode_local(z, lower=LOCAL_LOWER) = [bounded(z[k], lower[k], LOCAL_UPPER[k]) for k in 1:4]
encode_local(p, lower=LOCAL_LOWER) = [unbound(p[k], lower[k], LOCAL_UPPER[k]) for k in 1:4]

function plain_csv(text)
    lines = split(chomp(text), '\n')
    header = split(first(lines), ',')
    length(unique(header)) == length(header) || error("Duplicate CSV header")
    return map(lines[2:end]) do line
        # The checked inputs below have no quoted or embedded CSV separators.
        occursin('"', line) && error("Unexpected quoting in numeric pilot export")
        fields = split(line, ',')
        length(fields) == length(header) || error("Wrong CSV field count")
        Dict(zip(header, fields))
    end
end

function observation_export_target(locations)
    held = setdiff(IDS, locations)
    length(held) == 1 && return only(held)
    Set(held) == Set(filter(Geo.is_japan, IDS)) && return "japan"
    Set(held) == Set(filter(!Geo.is_japan, IDS)) && return "us"
    return "none"
end

struct RetainedObservationFiles
    demography::String
    training::String
    tuning::Union{String,Nothing}
end

function fit_observation_args(args; tuning=false)
    isempty(args) && throw(ArgumentError("supply a bundle or --retained-observations"))
    first(args) == "--retained-observations" || return first(args), args[2:end]
    last_file = tuning ? 4 : 3
    length(args) >= last_file ||
        throw(ArgumentError("--retained-observations requires a demography directory and retained observation CSVs"))
    files = RetainedObservationFiles(args[2], args[3], tuning ? args[4] : nothing)
    return files, args[last_file+1:end]
end

function fit_observations(bundle::AbstractString, screen, locations; tuning=false)
    pins = TOML.parsefile(joinpath(ROOT, "data", "analysis-inputs.toml"))["unresolved"]["climate"]
    weekly_sha = pins["weekly_panel_sha256"]
    digest(joinpath(bundle, "weekly.csv")) == weekly_sha || error("Weekly digest mismatch")
    exporter = joinpath(ROOT, "python", "export_pilot_fit_observations.py")
    target = observation_export_target(locations)
    command = `python3 -B $exporter $bundle --target $target --purpose training --screen $screen`
    training = read(command, String)
    rows = plain_csv(training)
    digests = Dict("weekly_sha256" => weekly_sha, "training_observations_sha256" => bytes2hex(sha256(training)))
    if tuning
        tuning_command = `python3 -B $exporter $bundle --target $target --purpose tuning --screen $screen`
        tuning_text = read(tuning_command, String)
        append!(rows, plain_csv(tuning_text))
        digests["tuning_observations_sha256"] = bytes2hex(sha256(tuning_text))
    end
    return (; rows, training, digests, demography=joinpath(bundle, "demography"))
end

function retained_observation_rows(text, locations, role, period)
    rows = plain_csv(text)
    seen = Set{Tuple{String,Date}}()
    for row in rows
        id = row["location_id"]
        id in locations || throw(ArgumentError("unexpected location $id in retained $role observations"))
        start, finish = Date(row["week_start"]), Date(row["week_end"])
        row["strict_period"] == role && first(period) <= start <= finish <= last(period) ||
            throw(ArgumentError("ineligible $role week for $id on $start"))
        first_day = Dates.value(start - Geo.opening(id)) + 1
        mod(first_day - 1, 7) == 0 && finish == start + Day(6) &&
            parse(Int, row["first_model_day"]) == first_day && parse(Int, row["last_model_day"]) == first_day + 6 ||
            throw(ArgumentError("invalid native week or model days for $id on $start"))
        (id, start) in seen && throw(ArgumentError("duplicate retained week for $id on $start"))
        push!(seen, (id, start))
        source, denominator = Geo.is_japan(id) ? ("NESID", "paediatric_sentinel_sites") :
                                                ("NREVSS:52kb-ccu2", "reported_tests")
        row["source_id"] == source && row["denominator_kind"] == denominator ||
            throw(ArgumentError("unexpected observation stream for $id on $start"))
        parse(Int, row["denominator"]) > 0 ||
            throw(ArgumentError("retained baseline observation for $id on $start needs a positive exposure"))
    end
    Set(row["location_id"] for row in rows) == Set(locations) ||
        throw(ArgumentError("retained $role observations must cover every fitted location"))
    return sort!(rows; by=row -> (row["location_id"], Date(row["week_start"])))
end

function fit_observations(files::RetainedObservationFiles, screen, locations; tuning=false)
    screen == "baseline" || throw(ArgumentError("retained observation files require the baseline screen"))
    training = read(files.training, String)
    rows = retained_observation_rows(training, locations, "train", Geo.REFERENCE)
    digests = Dict("training_observations_sha256" => bytes2hex(sha256(training)))
    if tuning
        files.tuning === nothing && throw(ArgumentError("retained tuning observations are required"))
        tuning_text = read(files.tuning, String)
        append!(rows, retained_observation_rows(tuning_text, locations, "tune", TUNING_PERIOD))
        digests["tuning_observations_sha256"] = bytes2hex(sha256(tuning_text))
    end
    return (; rows, training, digests, demography=files.demography)
end

function pilot_daily_demography(id, days, demography)
    demography_path = joinpath(demography, "$id.csv")
    demography_rows = plain_csv(read(demography_path, String))
    # Rebuild the deterministic demographic output from its committed pins.
    sidecar = TOML.parsefile(demography_path * ".toml")
    digest(demography_path) == sidecar["output_sha256"] || error("Demography digest mismatch")
    country = Geo.is_japan(id) ? "jp" : "us"
    for kind in ("population", "births")
        digest(joinpath(ROOT, "data", "pilots", "demography", "$country-$kind.csv")) ==
            sidecar[kind * "_sha256"] || error("Demography source digest mismatch")
    end
    length(demography_rows) > length(days) || error("Missing terminal population")
    all(Date(demography_rows[i]["date"]) == first(days) + Day(i - 1)
        for i in 1:length(days)+1) || error("Demography native dates disagree")
    demo = Demography([parse(Float64, r["population"]) for r in demography_rows[1:length(days)+1]],
                      [parse(Float64, r["births"]) for r in demography_rows[1:length(days)]])
    return (; demo, demography_sha256=digest(demography_path))
end

function pilot_predictor_row(id, days, weeks, weather, ref, lag, demography)
    predicted_days = days .- Day(lag)
    z = (Geo.weather_matrix(weather[id], predicted_days) .- ref.centre) ./ ref.scale
    x = climate_response([1 0 0 1], z, ref.standardised)
    joint = climate_response([0.5 0.5 0 1], z, ref.standardised)
    features = permutedims(hcat(x, joint))
    daily = pilot_daily_demography(id, days, demography)
    return (; id, days, weeks, features, standardised_weather=z, daily...)
end

function build_pilot_panel(inputs, weather, lag, locations; tuning=false, ref=Geo.weather_reference(weather, locations))
    (; rows, demography) = inputs
    panel = map(locations) do id
        selected = filter(r -> r["location_id"] == id, rows)
        isempty(selected) && error("No training observations for $id")
        weeks = [parse(Int, r["first_model_day"]):parse(Int, r["last_model_day"]) for r in selected]
        through = tuning ? last(TUNING_PERIOD) : Date(last(selected)["week_end"])
        days = Geo.opening(id):Day(1):through
        for r in selected
            period = if r["strict_period"] == "train"
                Geo.REFERENCE
            elseif tuning && r["strict_period"] == "tune"
                TUNING_PERIOD
            else
                error("Export contains an ineligible period for $id")
            end
            first(period) <= Date(r["week_start"]) <= Date(r["week_end"]) <= last(period) ||
                error("Export contains a week outside its complete-interval period for $id")
        end
        predictor = pilot_predictor_row(id, days, weeks, weather, ref, lag, demography)
        observations = if Geo.is_japan(id)
            [JapanObservation(parse(Int, r["count"]), SentinelSites(parse(Int, r["denominator"]), ReportingUnknown))
             for r in selected]
        else
            [USObservation(PCR, parse(Int, r["count"]), ReportedTests(PCR, parse(Int, r["denominator"])))
             for r in selected]
        end
        constants = if Geo.is_japan(id)
            [observation_loglikelihood(obs, NB2(1., JAPAN_SHAPE)) -
             (obs.cases * log(1 / JAPAN_SHAPE) - (obs.cases + JAPAN_SHAPE) * log1p(1 / JAPAN_SHAPE))
             for obs in observations]
        else
            [observation_loglikelihood(obs, BinomialPositivity(0.5)) + obs.denominator.tests * log(2)
             for obs in observations]
        end
        (; predictor..., observations, constants, rows=selected)
    end
    return panel, ref
end

function load_panel(bundle, weather_file, screen, lag; locations=IDS, tuning=false)
    inputs = fit_observations(bundle, screen, locations; tuning)
    panel, ref = build_pilot_panel(inputs, Geo.read_weather(weather_file), lag, locations; tuning)
    return panel, ref, inputs.training
end

# New panels supply country_code. Older pilot rows encode the stream in the ID.
function training_is_japan(row)
    hasproperty(row, :country_code) || return Geo.is_japan(row.id)
    row.country_code in ("JP", "US") || throw(ArgumentError("unknown surveillance country"))
    return row.country_code == "JP"
end

function local_predictions(row, weights, nuisance)
    coefficients = training_is_japan(row) ? weights[[1, 2]] : weights[[1, 3]]
    return local_predictions(row, coefficients, nuisance, row.features)
end

function local_predictions(row, coefficients, nuisance, features; waning=WANING, reject_excess_exits=false)
    delay = training_is_japan(row) ? DELAYS.japan : DELAYS.us
    result = training_reports(coefficients, features, row.demo, MODEL, delay;
                              intercept=nuisance[1], susceptible_fraction=opening_susceptible_fraction(nuisance),
                              prehistory_daily_fraction=exp(nuisance[3]), log_reporting=nuisance[4],
                              waning, importation_fraction=IMPORTATION_FRACTION,
                              prehistory_days=HISTORY_DAYS, reject_excess_exits)
    isnothing(result) && return nothing
    return weekly_totals(result.daily, row.weeks), result.trajectory
end

# A constant prehistory gives opening infected fraction h * E[recovery lag].
# Parameterise S inside its remaining population so the enlarged history search
# cannot create a negative recovered pool.
opening_susceptible_fraction(nuisance) = nuisance[2] * (1 - exp(nuisance[3]) * mean_delay(MODEL.recovery))

# Fast differentiable masses for optimization; saved contributions use the package's
# independent stable recurrence, and the full score discrepancy is recorded.
function fast_mass(obs::JapanObservation, mean, constant, concentration)
    obs.cases * log(mean / JAPAN_SHAPE) - (obs.cases + JAPAN_SHAPE) * log1p(mean / JAPAN_SHAPE) + constant
end
function fast_mass(obs::USObservation, mean, constant, concentration)
    n, y = obs.denominator.tests, obs.positives
    p = conditional_test_positivity(mean, n)
    if concentration === nothing
        return constant + y * log(p) + (n - y) * log1p(-p)
    end
    a, b = p * concentration, (1 - p) * concentration
    return constant + logbeta(a + y, b + n - y) - logbeta(a, b)
end

function objective(panel, weights, locals, concentration)
    if maximum(abs, weights) > CLIMATE_GUARD
        return 1e12 + sum(abs2, weights)
    end
    score = zero(first(weights) + first(first(locals)))
    for (row, nuisance) in zip(panel, locals)
        means, _ = local_predictions(row, weights, nuisance)
        score += sum(fast_mass(obs, mean, constant, concentration)
                     for (obs, mean, constant) in zip(row.observations, means, row.constants))
    end
    return -score
end

function parameter_map(z, affine, beta)
    n = size(affine.basis, 2)
    weights = affine.offset + affine.basis * z[1:n]
    nlocations, remainder = divrem(length(z) - n - beta, 4)
    nlocations > 0 && remainder == 0 || throw(DimensionMismatch("expected four local parameters per location"))
    locals = [decode_local(z[n + 4(i-1)+1:n + 4i]) for i in 1:nlocations]
    concentration = beta ? exp(bounded(z[end], log(KAPPA_BOUNDS[1]), log(KAPPA_BOUNDS[2]))) : nothing
    return (; weights, locals, concentration)
end

function encode_fit(fit, affine, beta; concentration=350.0)
    z = vcat(affine.basis' * (fit.weights - affine.offset), reduce(vcat, encode_local.(fit.locals)))
    beta && push!(z, unbound(log(concentration), log(KAPPA_BOUNDS[1]), log(KAPPA_BOUNDS[2])))
    return z
end

# Constrained profiles may couple coordinates across locations. Keep dense AD
# for arbitrary functions and dispatch on the unrestricted objective below.
function optimizer_gradient(f, start)
    config = ForwardDiff.GradientConfig(f, start, ForwardDiff.Chunk{4}())
    return (storage, z) -> ForwardDiff.gradient!(storage, f, z, config)
end

function optimize_start(f, start, decode, iterations)
        gradient! = optimizer_gradient(f, start)
        result = Optim.optimize(f, gradient!, start, Optim.LBFGS(),
                                Optim.Options(iterations=iterations, g_abstol=1e-4,
                                              f_reltol=1e-11, x_abstol=0.0,
                                              allow_f_increases=false))
        if !Optim.converged(result)
            polished = Optim.optimize(f, gradient!, Optim.minimizer(result), Optim.BFGS(),
                                      Optim.Options(iterations=2iterations, g_abstol=1e-4,
                                                    f_reltol=1e-12, allow_f_increases=false))
            Optim.minimum(polished) <= Optim.minimum(result) && (result = polished)
        end
        parameters = decode(Optim.minimizer(result))
        g = gradient!(similar(start), Optim.minimizer(result))
        (; parameters..., score=-Optim.minimum(result), z=Optim.minimizer(result),
           converged=Optim.converged(result), iterations=Optim.iterations(result),
           gradient_maximum=maximum(abs, g))
end

function fit_model(panel, affine, beta, starts; iterations=500)
    decode(z) = parameter_map(z, affine, beta)
    f(z) = (p = decode(z); objective(panel, p.weights, p.locals, p.concentration))
    return fit_model(f, decode, starts; iterations)
end

function fit_model(f, decode, starts; iterations, newton=true)
    # This top-level worker owns its AD workspace. A nested function assigning
    # names also used by the polish below would capture shared mutable bindings.
    runs = fetch.([Threads.@spawn optimize_start(f, start, decode, iterations) for start in starts])
    best = argmax(r -> r.score, runs)
    # A tiny relative objective change can precede gradient convergence on a
    # correlated opening/reporting ridge. Require the selected fit to pass the
    # stronger gradient check, with function-change stopping disabled.
    if best.gradient_maximum > 1e-4
        gradient! = optimizer_gradient(f, best.z)
        polished = Optim.optimize(f, gradient!, best.z, Optim.BFGS(),
                                  Optim.Options(iterations=2iterations, g_abstol=1e-5,
                                                f_reltol=0.0, f_abstol=0.0,
                                                allow_f_increases=false))
        if Optim.minimum(polished) <= -best.score + 1e-8
            z = Optim.minimizer(polished)
            parameters = decode(z)
            g = maximum(abs, gradient!(similar(z), z))
            best = (; parameters..., score=-Optim.minimum(polished), z,
                     converged=g <= 1e-4, iterations=best.iterations + Optim.iterations(polished),
                     gradient_maximum=g)
        end
    end
    if newton && best.gradient_maximum > 1e-4
        # A very stiff nuisance direction can leave a visible gradient after a
        # score change below floating precision. Exact curvature resolves that
        # final step without declaring a small objective change sufficient.
        newton_gradient! = optimizer_gradient(f, best.z)
        newton_hessian!(storage, z) = ForwardDiff.hessian!(storage, f, z)
        result = Optim.optimize(f, newton_gradient!, newton_hessian!, best.z,
                                Optim.NewtonTrustRegion(),
                                Optim.Options(iterations=100, g_abstol=1e-5,
                                              f_reltol=0.0, f_abstol=0.0))
        if Optim.minimum(result) <= -best.score + 1e-8
            z = Optim.minimizer(result)
            parameters = decode(z)
            g = maximum(abs, newton_gradient!(similar(z), z))
            best = (; parameters..., score=-Optim.minimum(result), z,
                     converged=g <= 1e-4, iterations=best.iterations + Optim.iterations(result),
                     gradient_maximum=g)
        end
    end
    return best, runs
end

function starting_fits(panel, count)
    rng = Xoshiro(SEED)
    return map(1:count) do i
        weights = i == 1 ? zeros(3) : 0.2 .* randn(rng, 3)
        susceptible = (0.3, 0.6, 0.8)[mod1(i, 3)]
        history = (1e-5, 1e-4, 1e-3)[mod1(i, 3)]
        locals = map(panel) do row
            nuisance = [log(1.8), susceptible, log(history), -5.0]
            means, _ = local_predictions(row, weights, nuisance)
            observed = sum(training_is_japan(row) ? obs.cases : obs.positives for obs in row.observations)
            expected = sum(means)
            nuisance[4] = clamp(nuisance[4] + log(observed / expected), -18, -0.1)
            nuisance
        end
        (; weights, locals)
    end
end

function geometry(panel)
    blocks = [permutedims(row.features) .- mean(permutedims(row.features); dims=1) for row in panel]
    matrix = reduce(vcat, [Geo.design_block(block, Geo.is_japan(row.id), :mixed)
                          for (block, row) in zip(blocks, panel)])
    factor = svd(matrix)
    weak = factor.V[:, end]
    weak[argmax(abs.(weak))] < 0 && (weak = -weak)
    return (; matrix, weak, singular=last(factor.S), rms_per_unit=last(factor.S) / sqrt(size(matrix, 1)))
end

function exact_contributions(panel, fit)
    contributions = []
    for (row, nuisance) in zip(panel, fit.locals)
        means, trajectory = local_predictions(row, fit.weights, nuisance)
        population_balance_error(trajectory, row.demo) < 1e-10 || error("Population balance failed")
        for (week, obs, mean) in zip(row.rows, row.observations, means)
            probability = training_is_japan(row) ? NaN : conditional_test_positivity(mean, obs.denominator.tests)
            model = training_is_japan(row) ? NB2(mean, JAPAN_SHAPE) : fit.concentration === nothing ?
                    BinomialPositivity(probability) : BetaBinomialPositivity(probability, fit.concentration)
            mass = observation_loglikelihood(obs, model)
            push!(contributions, (; row.id, week, mean, probability, mass))
        end
    end
    return contributions
end

function write_fit(output, name, panel, fit)
    rows = exact_contributions(panel, fit)
    open(joinpath(output, name * "-reports.csv"), "w") do io
        csv(io, "target", "location_id", "week_start", "week_end", "denominator", "count", "expected_reports", "log_mass")
        for r in rows
            csv(io, "none", r.id, r.week["week_start"], r.week["week_end"],
                r.week["denominator"], r.week["count"], r.mean, r.mass)
        end
    end
    open(joinpath(output, name * "-weekly.csv"), "w") do io
        csv(io, "target", "location_id", "week_start", "week_end", "reported_tests", "reported_positives", "probability", "log_mass")
        for r in rows
            Geo.is_japan(r.id) && continue
            csv(io, "none", r.id, r.week["week_start"], r.week["week_end"],
                r.week["denominator"], r.week["count"], r.probability, r.mass)
        end
    end
    return sum(r.mass for r in rows), rows
end

function run_profiles(observations, weather, output; screen="baseline", lag=0, starts=6, iterations=500)
    0 <= lag <= 7 || error("Lag must lie between zero and seven")
    starts >= 1 && iterations >= 1 || error("Starts and iterations must be positive")
    0 < HISTORY_MAX < 1 / mean_delay(MODEL.recovery) || error("History bound exceeds the opening infected capacity")
    ispath(output) && error("Choose a new output directory")
    started_at = now(UTC)
    inputs = fit_observations(observations, screen, IDS)
    panel, ref = build_pilot_panel(inputs, Geo.read_weather(weather), lag, IDS)
    mkpath(output)
    write(joinpath(output, "training-observations.csv"), inputs.training)
    geo = geometry(panel)
    identity_affine = (; offset=zeros(3), basis=Matrix{Float64}(I, 3, 3))
    initial = starting_fits(panel, starts)
    origin, origin_runs = fit_model(panel, identity_affine, false,
                                   [encode_fit(fit, identity_affine, false) for fit in initial]; iterations)
    println("binomial origin score=", origin.score, " converged=", origin.converged); flush(stdout)
    open(joinpath(output, "origin.toml"), "w") do io
        TOML.print(io, Dict("weights" => origin.weights, "locals" => origin.locals,
                           "score" => origin.score, "converged" => origin.converged,
                           "gradient_maximum" => origin.gradient_maximum); sorted=true)
    end
    sort!(origin_runs; by=r -> r.score, rev=true)
    all_fits = []
    contrasts = (weak=geo.weak, country=[0.0, -1.0, 1.0])
    for (path, constraint) in pairs(contrasts)
        basis = nullspace(reshape(constraint, 1, :))
        if path == :weak
            coordinates = dot(constraint, origin.weights) .+ RMS_GRID ./ geo.rms_per_unit
            coordinate_rms = geo.rms_per_unit
        else
            # Scale the direct country difference after allowing common weights to adjust.
            unit = constraint / sum(abs2, constraint)
            shift = unit - basis * ((geo.matrix * basis) \ (geo.matrix * unit))
            direct_rms = norm(geo.matrix * shift) / sqrt(size(geo.matrix, 1))
            coordinate_rms = direct_rms
            coordinates = sort(unique(vcat(dot(constraint, origin.weights) .+ RMS_GRID ./ direct_rms, 0.0)))
        end
        previous_binomial = origin
        previous_beta = nothing
        for (index, coordinate) in enumerate(coordinates)
            affine = (; offset=constraint * (coordinate / sum(abs2, constraint)), basis)
            bin_starts = [encode_fit(fit, affine, false) for fit in (previous_binomial, origin_runs[1:min(3, end)]...)]
            binomial, bin_runs = fit_model(panel, affine, false, bin_starts; iterations)
            beta_starts = [encode_fit(binomial, affine, true; concentration=k) for k in (20., 350., 5000.)]
            if previous_beta !== nothing && previous_beta.concentration !== nothing
                push!(beta_starts, encode_fit(previous_beta, affine, true; concentration=previous_beta.concentration))
            end
            finite_beta, beta_runs = fit_model(panel, affine, true, beta_starts; iterations)
            # The paired overdispersed family explicitly includes the binomial limit.
            beta = finite_beta.score > binomial.score + 1e-6 ? finite_beta : binomial
            previous_binomial, previous_beta = binomial, beta
            for (law, fit, runs) in (("binomial", binomial, bin_runs), ("beta_binomial", beta, beta_runs))
                abs(dot(constraint, fit.weights) - coordinate) < 1e-8 || error("Profile constraint was not retained")
                label = "$(path)-$(index)-$(law)"
                exact, rows = write_fit(output, label, panel, fit)
                push!(all_fits, (; path=string(path), coordinate, index, law, fit,
                                 signed_rms=(coordinate - dot(constraint,origin.weights)) * coordinate_rms,
                                 exact_score=exact, error=exact - fit.score, rows, runs))
                println(label, " coordinate=", coordinate, " score=", exact,
                        " concentration=", fit.concentration, " converged=", fit.converged); flush(stdout)
            end
        end
    end
    open(joinpath(output, "profiles.csv"), "w") do io
        csv(io, "path", "index", "coordinate", "signed_rms_from_binomial_origin", "law", "exact_loglikelihood", "fast_minus_exact", "concentration",
            "converged", "iterations", "gradient_maximum", "temperature", "japan_joint", "us_joint")
        for r in all_fits
            csv(io, r.path, r.index, r.coordinate, r.signed_rms, r.law, r.exact_score, -r.error,
                something(r.fit.concentration, Inf), r.fit.converged, r.fit.iterations,
                r.fit.gradient_maximum, r.fit.weights...)
        end
    end
    open(joinpath(output, "parameters.csv"), "w") do io
        csv(io, "path", "index", "law", "location_id", "log_intercept", "susceptible_fraction", "daily_history_fraction", "reporting_scale", "susceptible_share_of_uninfected")
        for r in all_fits, (row, nuisance) in zip(panel, r.fit.locals)
            csv(io, r.path, r.index, r.law, row.id, nuisance[1], opening_susceptible_fraction(nuisance),
                exp(nuisance[3]), exp(nuisance[4]), nuisance[2])
        end
    end
    open(joinpath(output, "multistarts.csv"), "w") do io
        csv(io, "path", "index", "law", "start", "fast_loglikelihood", "converged", "gradient_maximum")
        for (i, fit) in enumerate(origin_runs)
            csv(io, "origin", 0, "binomial", i, fit.score, fit.converged, fit.gradient_maximum)
        end
        for r in all_fits, (i, fit) in enumerate(r.runs)
            csv(io, r.path, r.index, r.law, i, fit.score, fit.converged, fit.gradient_maximum)
        end
    end
    open(joinpath(output, "training-keys.csv"), "w") do io
        csv(io, "target", "location_id", "week_start", "week_end")
        for r in first(all_fits).rows
            csv(io, "none", r.id, r.week["week_start"], r.week["week_end"])
        end
    end
    write_profile_record(output, inputs.digests, panel, ref, geo, origin;
                         screen, lag, starts, iterations, started_at)
    return all_fits
end

function write_profile_record(output, observation_digests, panel, ref, geo, origin;
                              screen, lag, starts, iterations, started_at)
    record = Dict{String,Any}(
        "commit" => readchomp(`git -C $ROOT rev-parse HEAD`), "julia" => string(VERSION),
        "tracked_changes" => !isempty(readchomp(`git -C $ROOT status --porcelain --untracked-files=no`)),
        "script_sha256" => digest(@__FILE__), "environment_sha256" => digest(joinpath(ROOT, "environments/pilot-profile/Manifest.toml")),
        observation_digests..., "weather_sha256" => Geo.REGIONAL_SHA,
        "demography_sha256" => Dict(row.id => row.demography_sha256 for row in panel),
        "started_at_utc" => started_at, "finished_at_utc" => now(UTC),
        "screen" => screen, "lag_days" => lag, "seed" => SEED, "synthetic" => false,
        "training_only" => true, "target" => "none", "design" => "mixed", "starts" => starts,
        "locations" => [row.id for row in panel],
        "training_bounds" => [string(first(Geo.REFERENCE)), string(last(Geo.REFERENCE))],
        "maximum_iterations" => iterations, "weak_direction" => geo.weak, "weak_singular_value" => geo.singular,
        "weak_rms_per_unit" => geo.rms_per_unit, "binomial_origin" => origin.weights,
        "binomial_origin_score" => origin.score, "weather_mean" => vec(ref.centre), "weather_sd" => vec(ref.scale),
        "local_lower_bounds" => LOCAL_LOWER, "local_upper_bounds" => LOCAL_UPPER,
        "susceptible_parameter" => "share of opening population outside infected pool; physical fraction saved separately",
        "history_max" => HISTORY_MAX,
        "concentration_bounds" => collect(KAPPA_BOUNDS), "climate_guard" => CLIMATE_GUARD,
        "japan_law" => "nb2_legacy", "japan_nb2_shape" => JAPAN_SHAPE, "japan_site_adjustment" => "none",
        "pcr_laws" => ["binomial", "beta_binomial"],
        "pcr_background" => "reported_tests", "immunity_time_days" => 300,
        "importation_daily_fraction" => IMPORTATION_FRACTION, "prehistory_days" => HISTORY_DAYS,
        "generation_mass" => MODEL.generation.mass, "recovery_mass" => MODEL.recovery.mass,
        "japan_delay_mass" => DELAYS.japan.mass, "us_delay_mass" => DELAYS.us.mass,
        "propagation_start" => Dict(row.id => string(first(row.days)) for row in panel),
        "propagation_end" => Dict(row.id => string(last(row.days)) for row in panel),
        "source_sha256" => Dict(name => digest(joinpath(ROOT,"src",name)) for name in readdir(joinpath(ROOT,"src"))),
        "threads" => Threads.nthreads(),
        "optimizer" => "Optim.LBFGS; BFGS and NewtonTrustRegion selected-fit polish to gradient 1e-4 with f-change stop disabled; ForwardDiff; logistic nuisance bounds",
        "output_sha256" => Dict(name => digest(joinpath(output, name)) for name in readdir(output)),
    )
    open(io -> TOML.print(io, record; sorted=true), joinpath(output, "run.toml"), "w")
end

function profile_arguments(args)
    observations, positional = fit_observation_args(args)
    2 <= length(positional) <= 6 ||
        throw(ArgumentError("usage: pilot_training_profile.jl {BUNDLE | --retained-observations DEMOGRAPHY TRAINING_CSV} WEATHER NEW_OUTPUT [SCREEN LAG STARTS ITERATIONS]"))
    options = (; screen=get(positional, 3, "baseline"),
                 lag=parse(Int, get(positional, 4, "0")),
                 starts=parse(Int, get(positional, 5, "6")),
                 iterations=parse(Int, get(positional, 6, "500")))
    return (observations, positional[1], positional[2]), options
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    input, options = profile_arguments(ARGS)
    run_profiles(input...; options...)
end
