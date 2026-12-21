module PilotResponsePartitionTests
using Test, RSVSeasonality
include("../scripts/pilot_response_partition.jl")
include("dual_number.jl")
Base.sqrt(x::Dual) = Dual(sqrt(x.value), x.deriv / (2sqrt(x.value)))

@testset "M6 weather groups and response disagreement" begin
    mask = Bool[true, false, true, false, true]
    errors = [0., 3., 1., 7., 2.]
    fit = daily_partition(errors, mask)
    # Group means 1 and 5. Residual sums of squares 2 and 8.
    sst = sum(abs2, errors .- mean(errors))
    @test fit.within_shared ≈ 2 / sst
    @test fit.within_single ≈ 8 / sst
    @test fit.between ≈ 1 - 10 / sst
    # Repeating each shared day twice and each other day three times
    # gives six observations per group and changes the overall mean.
    expanded = vcat(repeat(errors[mask], 2), repeat(errors[.!mask], 3))
    @test fit.balanced_between ≈ daily_partition(expanded, (1:12) .<= 6).between
    @test fit.mean_gap ≈ 4
    @test fit.sd_shared ≈ sqrt(2 / 3)
    @test fit.sd_single ≈ 2
    @test collect(daily_partition(3 .- errors, mask)) ≈ collect(fit)
    @test daily_partition(errors, .!mask).within_shared ≈ fit.within_single
    @test daily_partition(Float64.(mask), mask).between ≈ 1
    @test_throws ArgumentError daily_partition(ones(5), mask)
    @test_throws ArgumentError daily_partition(errors, trues(5))
    @test_throws ArgumentError daily_partition(errors, mask[1:4])
    for field in keys(fit)
        f(x) = daily_partition(x, mask)[field]
        @test dual_gradient(f, errors) ≈ central_difference_gradient(f, errors) atol=1e-8
    end

    # Include exactly zero and nearly zero local offsets, opposite signs,
    # uneven groups and a case in which all variation is between groups.
    for x in (errors, errors .- 2.6, errors .- 2.59, -errors .+ 0.5, 1 .+ mask)
        all_days, common = agreement_metrics(x, mask)
        printed = round.(Int, 1000 .* (all_days.fit_centred_rmse, common.fit_centred_rmse,
                                       all_days.shape_rmse, common.shape_rmse))
        bounds = rounded_partition(length(x), count(mask), printed...)
        direct = daily_partition(x, mask)
        for k in keys(direct)
            lo, hi = bounds[k]
            @test lo - 1e-12 <= direct[k] <= hi + 1e-12
        end
    end
    @test_throws ArgumentError rounded_partition(10, 4, 100, 50, 200, 50)
    @test_throws ArgumentError rounded_partition(10, 9, 200, 150, 100, 200)

    rows = printed_partitions()
    @test Tuple(r.id for r in rows) == LOCATIONS
    @test [r.shared for r in rows] == [1448, 911, 1373, 1402]
    @test all(r -> 0 <= r.bounds.between[1] <= r.bounds.between[2] <= 1, rows)
    @test all(r -> r.bounds.between[2] < 0.06, rows[[1, 3, 4]])
    okinawa = rows[2].bounds
    @test 0.359 < okinawa.between[1] < okinawa.between[2] < 0.397
    @test okinawa.sd_shared[1] > okinawa.sd_single[2]
    @test okinawa.balanced_between[1] > rows[3].bounds.balanced_between[2]
    @test occursin("35.9–39.7%", sprint(write_partition_svg, rows, true))
    @test length(readlines(IOBuffer(sprint(write_partition_table, rows)))) == 29
end

@testset "Constructed daily training exports" begin
    # Each location alternates between a common cell and a country-only cell.
    weather = [(iseven(i) ? -0.1 : (id in ("JP-01", "JP-47") ? 3.1 : 5.1),
                1.0 + (i % 7) / 10) for id in LOCATIONS for i in eachindex(REFERENCE)]
    z = reduce(hcat, collect.(weather))
    z = (z .- mean(z; dims=2)) ./ std(z; dims=2, corrected=false)
    neural = climate_response([0.4 0.6 0.1 0.5; -0.3 0.4 -0.5 0.1;
                               0.1 -0.2 0.8 0.4; 0.7 -0.1 -0.3 0.2], z, z)
    linear = vec([0.2 -0.1] * z)
    keys = [(id, day) for id in LOCATIONS for day in REFERENCE]
    function response(values)
        return agreement_responses([("model", id, string(day), string(day),
                                    string(t), string(q), string(x))
                                    for ((id, day), (t, q), x) in zip(keys, weather, values)])
    end
    support = [split("-2,0,1,2,730,730,730,730,1460,1460,true", ','),
               split("2,4,1,2,731,731,0,0,1462,0,false", ','),
               split("4,6,1,2,0,0,731,731,0,1462,false", ',')]
    a, b = response(linear), response(neural)
    paired = agreement_pairs(support, a, b)
    rows = response_partitions(paired)
    @test all(r -> r.shared == 730, rows)
    @test all(r -> all(x -> first(x) == last(x), r.bounds), rows)
    @test occursin("<circle", sprint(write_partition_svg, rows, false))
    original = split(chomp(sprint(write_response_agreement, support, a, b)), '\n')
    @test length(original) == 9
    for (i, row) in enumerate(rows)
        idx = (i - 1) * length(REFERENCE) .+ (1:length(REFERENCE))
        y = neural[idx] - linear[idx]
        design = hcat(ones(length(y)), iseven.(eachindex(y)))
        coef = design \ y
        @test row.bounds.mean_gap[1] ≈ abs(coef[2])
        @test row.bounds.between[1] ≈ 1 - sum(abs2, y - design * coef) / sum(abs2, y .- mean(y))
        @test parse(Float64, split(original[2i], ',')[5]) ≈ std(y; corrected=false)
    end
    b[first(keys)] = (last(REFERENCE), 3.1, 1.1, 0.0)
    @test_throws "Unmatched zero-lag weather" agreement_pairs(support, a, b)
end
end
