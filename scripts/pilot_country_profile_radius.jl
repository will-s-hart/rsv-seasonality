#!/usr/bin/env julia
# Training likelihood radius when both fixed-feature country projections are fixed.
include("pilot_joint_country_profile.jl")
using Printf

const COUNTRY_RADIUS_REFERENCE = 2.0
const COUNTRY_RADIUS_INITIAL = 0.008
const COUNTRY_RADIUS_STEP = 0.004
const COUNTRY_RADIUS_MAXIMUM = 0.032
const COUNTRY_RADIUS_TOLERANCE = 0.001
const COUNTRY_RADIUS_RAYS = (
    ("strong-plus", (1, 0)), ("strong-plus-weak-plus", (1, 1)),
    ("weak-plus", (0, 1)), ("strong-minus-weak-plus", (-1, 1)),
    ("strong-minus", (-1, 0)), ("strong-minus-weak-minus", (-1, -1)),
    ("weak-minus", (0, -1)), ("strong-plus-weak-minus", (1, -1)),
)

function bracket_country_radius(evaluate_loss)
    probe(radius) = begin
        loss = evaluate_loss(radius)
        isfinite(loss) || error("Non-finite training likelihood loss at RMS $radius")
        (; radius, loss)
    end
    inner = (radius=0.0, loss=0.0)
    outer = probe(COUNTRY_RADIUS_INITIAL)
    while outer.loss < COUNTRY_RADIUS_REFERENCE && outer.radius < COUNTRY_RADIUS_MAXIMUM
        inner = outer
        outer = probe(min(outer.radius + COUNTRY_RADIUS_STEP, COUNTRY_RADIUS_MAXIMUM))
    end
    outer.loss >= COUNTRY_RADIUS_REFERENCE ||
        error("Two-log-unit loss was not reached by RMS $(outer.radius)")
    while outer.radius - inner.radius > COUNTRY_RADIUS_TOLERANCE
        middle = probe((inner.radius + outer.radius) / 2)
        if middle.loss < COUNTRY_RADIUS_REFERENCE
            inner = middle
        else
            outer = middle
        end
    end
    return (; inner, outer)
end

function write_country_radius_svg(io, rays, training_weeks)
    interval = 0.005
    limit = interval * ceil(maximum(ray -> ray["radius_bracket"][2], rays) / interval)
    x(rms) = 325 + 210 * rms / limit
    y(rms) = 330 - 210 * rms / limit
    fmt(rms) = replace(@sprintf("%.3f", rms), "-" => "−")
    println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 640" width="600" height="640"
        role="img" aria-labelledby="title description" font-family="DejaVu Sans, sans-serif" fill="#22344a">
      <title id="title">Training likelihood brackets for country weather contrasts</title>
      <desc id="description">Eight directions from the saved separate fit. Each segment joins the two
      evaluated radii that straddle a loss of two log-likelihood units.</desc>
      <rect width="600" height="640" fill="white"/>
      <text x="325" y="36" text-anchor="middle" font-size="20" font-weight="bold">Two-log-unit training likelihood loss</text>
      <text x="325" y="62" text-anchor="middle" font-size="14">$training_weeks native weeks, 2013–2016</text>
      <g stroke="#e1e7ed">""")
    for rms in -limit:interval:limit
        println(io, """<path d="M $(x(rms)) 120 V 540 M 115 $(y(rms)) H 535"/>""")
    end
    println(io, """</g><path d="M 115 330 H 535 M 325 120 V 540" stroke="#8899a8"/>""")
    for rms in -limit:interval:limit
        println(io, """<text x="$(x(rms))" y="562" text-anchor="middle" font-size="12">$(fmt(rms))</text>
        <text x="103" y="$(y(rms) + 4)" text-anchor="end" font-size="12">$(fmt(rms))</text>""")
    end
    for ray in rays
        strong, weak = ray["unit_ray"]
        inner, outer = ray["radius_bracket"]
        x1, y1 = x(inner * strong), y(inner * weak)
        x2, y2 = x(outer * strong), y(outer * weak)
        println(io, """<g stroke="#184e77">
          <title>$(ray["direction"]): $inner to $outer RMS</title>
          <line x1="325" y1="330" x2="$x2" y2="$y2" stroke="#a8b8c5" stroke-dasharray="4 4"/>
          <line x1="$x1" y1="$y1" x2="$x2" y2="$y2" stroke-width="3"/>
          <circle cx="$x1" cy="$y1" r="4" fill="white" stroke-width="2"/>
          <circle cx="$x2" cy="$y2" r="4" fill="#184e77" stroke-width="2"/>
        </g>""")
    end
    println(io, """<circle cx="325" cy="330" r="3" fill="#22344a"/>
      <text x="325" y="588" text-anchor="middle" font-size="15">Strong projection (signed daily RMS)</text>
      <text x="30" y="330" text-anchor="middle" font-size="15" transform="rotate(-90 30 330)">Weak projection (signed daily RMS)</text>
      <circle cx="160" cy="613" r="4" fill="white" stroke="#184e77" stroke-width="2"/>
      <text x="173" y="618" font-size="13">Loss below 2</text>
      <circle cx="353" cy="613" r="4" fill="#184e77" stroke="#184e77" stroke-width="2"/>
      <text x="366" y="618" font-size="13">Loss at or above 2</text>
    </svg>""")
    return nothing
end

function run_country_profile_radius(observations::RetainedObservationFiles, source_directory, weather, output;
                                    iterations=1000)
    return with_joint_country_profile(observations, source_directory, weather, output; iterations) do record, result, fit_point
        config = record["run_configuration"]
        config["simultaneous"] = true
        config["log_likelihood_loss_reference"] = COUNTRY_RADIUS_REFERENCE
        config["initial_daily_rms_radius"] = COUNTRY_RADIUS_INITIAL
        config["outward_daily_rms_step"] = COUNTRY_RADIUS_STEP
        config["maximum_daily_rms_radius"] = COUNTRY_RADIUS_MAXIMUM
        config["radius_bracket_tolerance"] = COUNTRY_RADIUS_TOLERANCE
        rays = map(collect(COUNTRY_RADIUS_RAYS)) do (direction, signs)
            unit_ray = collect(signs) / hypot(signs...)
            directory = mkdir(joinpath(result, direction))
            probes = Dict{String,Any}[]
            bracket = bracket_country_radius() do radius
                label = "probe-$(length(probes) + 1)"
                fit = fit_point(joinpath(directory, label), "$direction/$label", radius * unit_ray, [1, 2], Int[])
                fit["daily_rms_radius"] = radius
                push!(probes, fit)
                return -fit["log_likelihood_change"]
            end
            return Dict(
                "direction" => direction, "unit_ray" => unit_ray,
                "radius_bracket" => [bracket.inner.radius, bracket.outer.radius],
                "loss_bracket" => [bracket.inner.loss, bracket.outer.loss],
                "probes" => probes,
            )
        end
        record["rays"] = rays
        open(io -> write_country_radius_svg(io, rays, record["training_weeks"]), joinpath(result, "radius-brackets.svg"), "w")
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    BLAS.set_num_threads(1)
    observations, args = fit_observation_args(ARGS)
    observations isa RetainedObservationFiles && length(args) == 3 ||
        error("usage: pilot_country_profile_radius.jl --retained-observations DEMOGRAPHY TRAINING_CSV SOURCE_FIT WEATHER NEW_OUTPUT")
    run_country_profile_radius(observations, args...)
end
