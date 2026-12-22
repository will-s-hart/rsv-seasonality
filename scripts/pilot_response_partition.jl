#!/usr/bin/env julia
# M6. Partition the discrepancy between the fitted shared weather curves.
include("pilot_shared_response_agreement.jl")
using Printf

# Published table in PR #552 (head d7aec22a86b155419c0823ef334f85ba993bce33).
# ID, shared days, then RMSE in thousandths: pooled all/shared, local all/shared.
const PRINTED_AGREEMENT = """
JP-01,1448,234,233,233,233
JP-47,911,236,182,216,209
hhs1,1373,290,281,286,278
hhs5,1402,251,249,248,247
"""

# Give the two groups equal total weight while preserving their daily values.
# If W1, W2 and V are the original variance contributions, the new ones
# are W1/(2p), W2/(2q) and V/(4pq). The same formula works with shares.
balanced_share(p, q, w1, w2, v) = v / (v + 2 * (q * w1 + p * w2))

# Each day's error is the shared neural minus the linear log weather term.
# The least-squares fit of a constant in each group is its sample mean.
function daily_partition(errors, shared)
    length(errors) == length(shared) && 0 < count(shared) < length(errors) ||
        throw(ArgumentError("need paired days in both weather groups"))
    a, b = errors[shared], errors[.!shared]
    ma, mb = mean(a), mean(b)
    va = mean(x -> (x - ma)^2, a)
    vb = mean(x -> (x - mb)^2, b)
    p, q = length(a) / length(errors), length(b) / length(errors)
    between = p * q * (ma - mb)^2
    total = p * va + q * vb + between
    total > zero(total) || throw(ArgumentError("no variation after location centring"))
    return (; within_shared=p * va / total, within_single=q * vb / total,
            between=between / total, balanced_between=balanced_share(p, q, p * va, q * vb, between),
            mean_gap=abs(ma - mb),
            sd_shared=sqrt(va), sd_single=sqrt(vb))
end

# Include both half-unit endpoints. Use exact rationals up to the final roots.
function squared_limits(milli)
    milli > 0 || throw(ArgumentError("expected positive printed RMSE"))
    twice = 2 * big(milli)
    return ((twice - 1)^2 // 4_000_000, (twice + 1)^2 // 4_000_000)
end

"""
Conservative marginal bounds from the four rounded RMSEs in #552.
Let A, B be mean squared errors on all and shared days. C, D use the
same subsets after subtracting the all-day location mean μ from both.
M = A - C = μ². If a is the shared-day mean, then X = D - B and
u = (μ - a)² = X + a² = (M + X)² / (4M) when M > 0.
The between-group variance is p/q times u, where p is the shared fraction.
"""
function rounded_partition(days, shared, pooled_all, pooled_shared, local_all, local_shared)
    0 < shared < days || throw(ArgumentError("need both weather groups"))
    p = big(shared) // days
    q = 1 - p
    A, B, C, D = squared_limits.((pooled_all, pooled_shared, local_all, local_shared))
    M = (max(0, A[1] - C[2]), A[2] - C[1])
    X = (D[1] - B[2], D[2] - B[1])
    M[2] >= 0 || throw(ArgumentError("incompatible pooled and local RMSEs"))

    # Non-negative within-group variances imply u ≤ D and p/q*u ≤ C/p - D.
    # The latter bound also works when rounding allows μ = 0.
    low = p / q * max(0, X[1])
    high = min(p / q * D[2], C[2] / p - D[1])
    if M[1] > 0
        # The expression for u is convex in each argument separately.
        corner_max = maximum((m + x)^2 / (4m) for m in M, x in X)
        high = min(high, p / q * corner_max)
    end
    low <= high || throw(ArgumentError("incompatible weather group moments"))
    between = (low / C[2], min(1, high / C[1]))
    # Subtract the part of each group's squared error due to its mean.
    within_shared = (max(0, p * D[1] / C[2] - q * between[2]),
                     min(1, p * D[2] / C[1] - q * between[1]))
    within_single = (max(0, 1 - p * D[2] / C[1] - p * between[2]),
                     min(1, 1 - p * D[1] / C[2] - p * between[1]))
    # The balanced share increases with the between term and decreases
    # with either within term. Do not pair all the lower endpoints.
    balanced_between = (balanced_share(p, q, within_shared[2], within_single[2], between[1]),
                        balanced_share(p, q, within_shared[1], within_single[1], between[2]))
    return (; within_shared, within_single, between, balanced_between,
            mean_gap=sqrt.((low, high) ./ (p * q)),
            sd_shared=sqrt.(within_shared .* C ./ p),
            sd_single=sqrt.(within_single .* C ./ q))
end

function printed_partitions()
    return map(split(chomp(PRINTED_AGREEMENT), '\n')) do line
        id, fields... = split(line, ',')
        shared, rmses... = parse.(Int, fields)
        (; id, shared, bounds=rounded_partition(length(REFERENCE), shared, rmses...))
    end
end

function response_partitions(pairs)
    return map(pairs) do row
        estimates = daily_partition(row.differences, row.common)
        (; id=row.location, shared=count(row.common), bounds=map(x -> (x, x), estimates))
    end
end

function write_partition_table(io, rows)
    csv(io, "location_id", "shared_days", "single_country_days", "metric", "lower", "upper")
    for row in rows, (metric, limits) in pairs(row.bounds)
        csv(io, row.id, row.shared, length(REFERENCE) - row.shared, metric, Float64.(limits)...)
    end
end

include("pilot_response_partition_svg.jl")

function run_response_partition(output, archive=nothing)
    ispath(output) && error("Choose a new output directory")
    started = now(UTC)
    rounded = isnothing(archive)
    if rounded
        rows = printed_partitions()
        inputs = Dict("printed_table_552" => bytes2hex(sha256(PRINTED_AGREEMENT)))
    else
        support, linear, neural = map(pair -> agreement_rows(archive, pair...), AGREEMENT_INPUTS)
        rows = response_partitions(agreement_pairs(support, agreement_responses(linear),
                                                  agreement_responses(neural)))
        inputs = Dict(AGREEMENT_INPUTS)
    end
    root = dirname(@__DIR__)
    snapshot = !ispath(joinpath(root, ".git"))
    commit = snapshot ? ENV["RSV_SOURCE_COMMIT"] : readchomp(`git -C $root rev-parse HEAD`)
    occursin(r"^[0-9a-f]{40}$", commit) || error("Invalid source commit")
    record = Dict{String,Any}(
        "commit" => commit, "tracked_changes" => snapshot || !isempty(readchomp(`git -C $root status --porcelain`)),
        "script_sha256" => bytes2hex(open(sha256, @__FILE__)),
        "julia" => string(VERSION), "synthetic" => false, "started_at_utc" => started,
        "input_sha256" => inputs, "locations" => collect(LOCATIONS),
        "reference_start" => first(REFERENCE), "reference_end" => last(REFERENCE),
        "variants" => ["linear", "shared_neural"], "hidden_units" => 4, "l2_penalty" => 0.1,
        "lag_days" => 0, "bin_widths_c_g_kg" => [2, 1],
        "support" => "zero-origin half-open cells, shared if both countries present",
        "weighting" => "equal days per location, subtract local full-calendar mean difference",
        "balanced_between" => "half weight per weather group, equal days within group, re-centre",
        "method" => rounded ? "outer bounds from PR 552, nearest 0.001" : "daily group means and population variances",
        "new_renewal_fits" => 0, "random_starts" => 0)
    manifest = joinpath(dirname(Base.active_project()), "Manifest.toml")
    if isfile(manifest)
        record["environment_manifest_sha256"] = bytes2hex(open(sha256, manifest))
    else
        record["project_sha256"] = bytes2hex(open(sha256, Base.active_project()))
    end
    destination = abspath(output)
    mktempdir(mkpath(dirname(destination))) do temp
        result = mkdir(joinpath(temp, "partition"))
        open(io -> write_partition_table(io, rows), joinpath(result, "partition.csv"), "w")
        open(io -> write_partition_svg(io, rows, rounded), joinpath(result, "figure.svg"), "w")
        record["finished_at_utc"] = now(UTC)
        open(io -> TOML.print(io, record; sorted=true), joinpath(result, "run.toml"), "w")
        mv(result, destination)
    end
    return rows
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) in (1, 2) || error("usage: pilot_response_partition.jl NEW_OUTPUT_DIR [TRAINING_EXPORT_ARCHIVE]")
    write_partition_table(stdout, run_response_partition(ARGS...))
end
