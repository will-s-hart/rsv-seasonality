module OutbreakUncertaintyTests

using Random
using RSVSeasonality
using RSVSeasonality: remove_hot_humid_rise
using Test

include("dual_number.jl")

mutable struct BlockChoices
    choices::Vector{Int}
    next::Int
end

function Base.rand(rng::BlockChoices, blocks::UnitRange{Int})
    choice = rng.choices[rng.next]
    @assert choice in blocks
    rng.next += 1
    return choice
end

@testset "Calendar block weights" begin
    # Three occupied blocks in the first group, with two empty calendar blocks
    # before the last. Day 15 and day 57 belong to different blocks.
    starts = [[1, 8, 15, 57], [8, 22, 57], [2, 9]]
    groups = [[1, 2], [3]]
    weights = only(week_block_refits(identity, BlockChoices([1, 1, 3, 1], 1), starts, groups;
                                     block_weeks=2, draws=1))
    @test weights == [[2, 2, 0, 1], [2, 0, 1], [1, 1]]
    @test starts == [[1, 8, 15, 57], [8, 22, 57], [2, 9]]
    independent = only(week_block_refits(identity, BlockChoices([1, 1, 2, 2], 1),
                                         [[1, 8], [1, 8]], [[1], [2]];
                                         block_weeks=1, draws=1))
    @test independent == [[2, 0], [0, 2]]
    # Day 29 follows the empty block on days 15 and 22. The last block contains
    # just day 29. Enumerating the four equally likely draws gives mean one.
    all_draws = [week_block_refits(identity, BlockChoices([a, b], 1), [[1, 8, 29]], [[1]];
                                  block_weeks=2, draws=1)[1][1] for a in 1:2, b in 1:2]
    @test sum(all_draws) / length(all_draws) == [1, 1, 1]
    @test all_draws[1, 1] == [2, 2, 0]
    @test all_draws[2, 2] == [0, 0, 2]
    @test_throws ArgumentError week_block_refits(identity, Xoshiro(1), starts, [[1, 3], [2]];
                                                 block_weeks=2, draws=1)
    @test_throws ArgumentError week_block_refits(identity, Xoshiro(1), starts, [[1, 2], [2, 3]];
                                                 block_weeks=2, draws=1)
    @test_throws ArgumentError week_block_refits(identity, Xoshiro(1), [[8, 1]], [[1]];
                                                 block_weeks=2, draws=1)
    @test_throws ArgumentError week_block_refits(identity, Xoshiro(1), [[1, 9]], [[1]];
                                                 block_weeks=2, draws=1)
    @test_throws ArgumentError week_block_refits(identity, Xoshiro(1), [Int[]], [[1]];
                                                 block_weeks=2, draws=1)
    @test_throws ArgumentError week_block_refits(identity, Xoshiro(1), starts, groups;
                                                 block_weeks=0, draws=1)
    @test_throws ArgumentError week_block_refits(identity, Xoshiro(1), starts, groups;
                                                 block_weeks=2, draws=0)
    @test_throws ErrorException week_block_refits(w -> error("unexpected callback error"),
                                                 Xoshiro(1), starts, groups;
                                                 block_weeks=2, draws=1)
end

@testset "Weighted likelihood" begin
    sites = SentinelSites(10, ReportingUnknown)
    observations = [JapanObservation(count, sites) for count in [4, 0, missing, 7]]
    models = NB2.([3, 2, 1, 0], 4)
    @test total_loglikelihood(observations, models) == -Inf
    @test total_loglikelihood(observations, models; week_weights=[1, 1, 1, 1]) == -Inf
    @test total_loglikelihood(observations, models; week_weights=[0, 0, 4, 0]) == 0
    @test total_loglikelihood(observations, models; week_weights=[2, 1, 4, 0]) ≈
          total_loglikelihood(observations[[1, 1, 2]], models[[1, 1, 2]])
    @test total_loglikelihood(observations, models; week_weights=[0, 0, 0, 0],
                              coverage_adjustment=(obs, mu) -> error("skipped week")) == 0
    @test_throws ArgumentError total_loglikelihood(observations, models; week_weights=[1, 1])
    @test_throws ArgumentError total_loglikelihood(observations, models; week_weights=[1, 0, -1, 2])
    @test_throws ArgumentError total_loglikelihood(observations, models; week_weights=[1.0, 0, 0, 2])
    objective(p) = total_loglikelihood(observations, NB2.(p, 4); week_weights=[2, 1, 4, 0])
    p = [3.0, 2.0, 1.0, 0.5]
    @test dual_gradient(objective, p) ≈ central_difference_gradient(objective, p) rtol=1e-5 atol=1e-6
end

@testset "Peak occurrence and date availability" begin
    key = ("neighbour 1", 2026)
    other = ("neighbour 2", 2026)
    function row(dates...)
        (; count=length(dates), peaks=[ismissing(d) ? missing : (; midpoint=d) for d in dates])
    end
    fits = [Dict(key => row(34, 200)), Dict(key => row(41, 214)), Dict(key => row(34)),
            Dict(key => row()), Dict(key => row(48, missing)), missing,
            Dict(key => (; count=missing, peaks=missing)), Dict(other => row())]
    a, b = summarize_outbreak_refits(fits, [key, other]; level=0.8)
    @test a.draws == 8 && a.failed == 1
    @test a.counts_available == 5 && a.counts_unavailable == 2
    @test a.count_frequencies == Dict(0 => (; draws=1, frequency=0.2),
                                      1 => (; draws=1, frequency=0.2),
                                      2 => (; draws=3, frequency=0.6))
    @test a.first_peak == (; present=4, absent=1, frequency=0.8, dates_available=4,
                           dates_missing=0, interval=(34, 48))
    @test a.second_peak == (; present=3, absent=2, frequency=0.6, dates_available=2,
                            dates_missing=1, interval=(200, 214))
    @test isequal(a.second_to_first, (; ratios_available=0, ratios_missing=3, interval=missing))
    @test b.counts_available == 1 && b.counts_unavailable == 6
    @test b.second_peak.absent == 1 && b.second_peak.present == 0
    @test ismissing(b.second_peak.interval)
    c = only(summarize_outbreak_refits([missing, Dict(key => missing)], [key]))
    @test c.failed == 1 && c.counts_unavailable == 1 && c.counts_available == 0
    @test c.first_peak.absent == 0 && ismissing(c.first_peak.frequency)
    @test c.second_peak.absent == 0 && ismissing(c.second_peak.interval)
    @test isempty(c.count_frequencies)
    @test isequal(c.second_to_first, (; ratios_available=0, ratios_missing=0, interval=missing))
    dated = [Dict(key => row(day, day + 100)) for day in [4, 11, 18, 25, 32]]
    d = only(summarize_outbreak_refits(dated, [key]; level=0.5))
    @test d.first_peak.interval == (11, 25)
    @test d.second_peak.interval == (111, 125)
    three = only(summarize_outbreak_refits([Dict(key => row(4, 104, 204))], [key]))
    @test three.count_frequencies[3].frequency == 1.0
    @test three.second_peak.interval == (104, 104)
    @test_throws ArgumentError summarize_outbreak_refits([Dict(other => row())], [key])
    @test_throws ArgumentError summarize_outbreak_refits([Dict(key => (; count=2, peaks=[]))], [key])
    @test_throws ArgumentError summarize_outbreak_refits([Dict(key => row())], [key, key])
    @test_throws ArgumentError summarize_outbreak_refits([Dict(key => row())], [key]; level=1)
end

@testset "Empirical interval ranks at a tail boundary" begin
    key = ("example", 2026)
    fits = [Dict(key => (; count=2, peaks=((; midpoint=i, height=1),
                                          (; midpoint=i + 56, height=i)))) for i in 1:41]
    summarize(n; settings...) = only(summarize_outbreak_refits(fits[1:n], [key]; settings...))
    @test summarize(39).first_peak.interval == (1, 39)
    @test summarize(40).first_peak.interval == (1, 39)
    @test summarize(40; level=19//20).second_to_first.interval == (1, 39)
    @test summarize(41).second_to_first.interval == (2, 40)
    @test summarize(40; level=nextfloat(0.95)).first_peak.interval == (1, 40)
    @test summarize(40; level=prevfloat(0.95)).first_peak.interval == (2, 39)
end

@testset "Paired annual outbreak counts" begin
    key = ("neighbour 1", 2026)
    other = ("neighbour 2", 2026)
    annual(count) = (; count, peaks=missing)
    pair(fitted, capped) = (; fitted=annual(fitted), capped=annual(capped))
    unchanged = [Dict(key => pair(2, 2)), Dict(key => pair(1, 1))]
    changed = [Dict(key => pair(2, 1)), Dict(key => pair(1, 2))]
    for scenario in (:fitted, :capped)
        marginal(refits) = summarize_outbreak_refits(
            [Dict(key => getproperty(fit[key], scenario)) for fit in refits], [key])[1].count_frequencies
        @test marginal(changed) == marginal(unchanged)
    end
    @test only(summarize_paired_outbreak_refits(unchanged, [key])).two_to_one.frequency == 0
    @test only(summarize_paired_outbreak_refits(changed, [key])).two_to_one.frequency == 0.5

    cap_unavailable = Dict(key => (; fitted=annual(missing), capped=missing))
    fits = [changed...,
            Dict(key => pair(2, 0), other => pair(0, 0)),
            Dict(key => pair(3, 1)),
            Dict(key => pair(2, missing)),
            Dict(key => pair(missing, 1)),
            cap_unavailable,
            Dict(other => (; fitted=annual(2), capped=missing)),
            Dict(key => missing), missing]
    b, a = summarize_paired_outbreak_refits(fits, [other, key])
    @test a.key == key && b.key == other
    @test a.draws == 10 && a.failed == 1
    @test a.pairs_available == 4 && a.counts_unavailable == 4 && a.cap_unavailable == 1
    @test a.transition_frequencies == Dict(transition => (; draws=1, frequency=0.25)
        for transition in [(2, 1), (1, 2), (2, 0), (3, 1)])
    @test a.two_to_one == (; draws=1, frequency=0.25, all_draws_bounds=(0.1, 0.7))
    @test b.pairs_available == 1 && b.counts_unavailable == 7 && b.cap_unavailable == 1
    @test b.transition_frequencies == Dict((0, 0) => (; draws=1, frequency=1.0))
    @test b.two_to_one == (; draws=0, frequency=0.0, all_draws_bounds=(0.0, 0.9))

    unresolved = only(summarize_paired_outbreak_refits([cap_unavailable, missing], [key]))
    @test unresolved.cap_unavailable == 1 && unresolved.failed == 1
    @test unresolved.pairs_available == 0 && isempty(unresolved.transition_frequencies)
    @test isequal(unresolved.two_to_one, (; draws=0, frequency=missing, all_draws_bounds=(0.0, 1.0)))

    incompatible = only(summarize_paired_outbreak_refits(
        [Dict(key => (; fitted=annual(1), capped=missing)), Dict(key => pair(missing, 2))], [key]))
    @test incompatible.cap_unavailable == 1 && incompatible.counts_unavailable == 1
    @test incompatible.pairs_available == 0 && isempty(incompatible.transition_frequencies)
    @test isequal(incompatible.two_to_one, (; draws=0, frequency=missing, all_draws_bounds=(0.0, 0.0)))

    @test_throws ArgumentError summarize_paired_outbreak_refits(changed, [key, key])
    @test_throws ArgumentError summarize_paired_outbreak_refits(changed, [other])
    @test_throws ArgumentError summarize_paired_outbreak_refits([Dict(key => annual(2))], [key])
    @test_throws ArgumentError summarize_paired_outbreak_refits([Dict(key => pair(2, -1))], [key])
    @test_throws ArgumentError summarize_paired_outbreak_refits([Dict(key => pair(true, 1))], [key])
end

@testset "Relative peak height in constructed refits" begin
    key = ("example", 2026)
    starts = collect(-60:7:430)
    height_by_start = Dict(45 => 4, 192 => 3, 318 => 8)
    activity = [get(height_by_start, day, 0) for day in starts]
    years = [2026 => (1:365)]
    rule = (; smooth_weeks=1, trough_weeks=2, min_separation_weeks=6, min_trough_drop=1//4)
    three = only(annual_outbreaks(starts, activity, years; rule...))
    @test three.count == 3
    @test getproperty.(three.peaks, :height) == [4, 3, 8]
    @test only(summarize_outbreak_refits([Dict(key => three)], [key])).second_to_first.interval ==
          (3//4, 3//4)

    function two(first_height, second_height; second_day=200)
        (; count=2, peaks=((; midpoint=40, height=first_height),
                           (; midpoint=second_day, height=second_height)))
    end
    undated_height = big"0.2500000000000000000000000001"
    fits = [Dict(key => three), Dict(key => two(big"1.0", undated_height; second_day=missing)),
            Dict(key => two(3, 3)), Dict(key => two(4, 0)), Dict(key => two(4, 8)),
            Dict(key => two(0, 4)), Dict(key => two(4, missing)),
            Dict(key => (; count=1, peaks=((; midpoint=40, height=4),))),
            missing, Dict(), Dict(key => (; count=missing, peaks=missing))]
    result = only(summarize_outbreak_refits(fits, [key]; level=0.5))
    @test result.draws == 11 && result.failed == 1
    @test result.counts_available == 8 && result.counts_unavailable == 2
    @test result.second_peak.absent == 1 && result.second_peak.present == 7
    @test result.second_peak.dates_available == 6 && result.second_peak.dates_missing == 1
    @test result.second_to_first == (; ratios_available=5, ratios_missing=2,
                                     interval=(undated_height, 1//1))
    @test first(result.second_to_first.interval) isa BigFloat
    @test last(result.second_to_first.interval) isa Rational

    wider = only(summarize_outbreak_refits(fits, [key]))
    @test wider.second_to_first.interval == (0//1, 2//1)
    for heights in ((4, Inf), (4, -1), (NaN, 4), (nextfloat(0.0), 4.0))
        undefined = only(summarize_outbreak_refits([Dict(key => two(heights...))], [key]))
        @test isequal(undefined.second_to_first,
                      (; ratios_available=0, ratios_missing=1, interval=missing))
    end

    if abspath(PROGRAM_FILE) == @__FILE__
        interval_text(interval) = join(round.(float.(interval); digits=2), "–")
        println("Constructed example, $(result.draws) draws. " *
                "Of $(result.draws - result.failed) successful refits, " *
                "$(result.counts_available) have a known count.")
        println("$(result.second_peak.present) have a second outbreak, of which " *
                "$(result.second_to_first.ratios_available) have a defined height ratio. " *
                "The conditional 50% interval is $(interval_text(result.second_to_first.interval)) " *
                "and the 95% interval is $(interval_text(wider.second_to_first.interval)).")
    end
end

@testset "Synthetic renewal refits" begin
    seed = 4027
    rng = Xoshiro(seed)
    model = RenewalModel(DiscreteDelay([0.4, 0.6]; first_lag=2),
                         DiscreteDelay([1.0]; first_lag=7))
    delay = DiscreteDelay([0.15, 0.5, 0.35])
    demo = constant_demography(500_000, 364; births_per_day=12)
    weeks = [start:start+6 for start in 1:7:364]
    dates = first.(weeks)
    starts = [dates, dates]
    keys = [("neighbour 1", 2026), ("neighbour 2", 2026)]
    sites = [SentinelSites(12 + (i % 7), ReportingUnknown) for i in eachindex(weeks)]
    exposure = [site.network_sites for site in sites]
    shape = 30

    function predictions(amplitude, location; cap_warm_rise=false)
        shift = (location - 1) * 14
        cool = [exp(-((day - 70 - shift) / 24)^2) for day in 1:364]
        warm = [exp(-((day - 245 - shift) / 23)^2) for day in 1:364]
        climate = 0.42 .* cool .+ amplitude .* warm
        if cap_warm_rise
            temperature = 18 .+ 8 .* warm
            humidity = 8 .+ 3 .* warm
            cap_reference = (; temperature=18 + 8 * 0.03, humidity=8 + 3 * 0.03,
                             log_effect=amplitude * 0.03)
            climate = remove_hot_humid_rise(climate, temperature, humidity; reference=cap_reference)
        end
        log_reproduction = log(0.68) .+ climate
        initial = InitialState(425_000, fill(7.0, 7))
        trajectory = simulate_renewal(model, log_reproduction, demo, initial;
                                      waning=1 / 300, importation=12.0)
        means = exposure .* expected_weekly_reports(trajectory, delay, weeks; ascertainment=0.022)
        return NB2.(means, shape)
    end

    truth = 0.2
    observations = [[JapanObservation(sample_reports(rng, prediction), site)
                     for (prediction, site) in zip(predictions(truth, loc), sites)] for loc in 1:2]
    # Use two separated windows only for this fixture. The middle of the fitted
    # native reporting week dates each peak. Require a doubling over the low
    # spring activity for a second outbreak in the fixture.
    function annual_readout(distributions)
        activity = getproperty.(distributions, :mu) ./ exposure
        first_peak = argmax(i -> activity[i], 5:17)
        warm_peak = argmax(i -> activity[i], 29:44)
        window = activity[20:26]
        peak_weeks = activity[warm_peak] >= 2 * minimum(window) ?
                     [first_peak, warm_peak] : [first_peak]
        return (; count=length(peak_weeks), peaks=[(; midpoint=dates[i] + 3) for i in peak_weeks])
    end

    candidates = 0.0:0.025:0.4
    function fit(weights)
        function score(amplitude)
            sum(total_loglikelihood(observations[loc], predictions(amplitude, loc);
                                    week_weights=weights[loc]) for loc in 1:2)
        end
        amplitude = argmax(score, candidates)
        annual = Dict(keys[loc] => (;
            fitted=annual_readout(predictions(amplitude, loc)),
            capped=annual_readout(predictions(amplitude, loc; cap_warm_rise=true)),
        ) for loc in 1:2)
        return (; amplitude, annual)
    end

    reference = fit([ones(Int, length(weeks)) for _ in 1:2])
    minimum_reports, maximum_reports = extrema(getproperty.(predictions(reference.amplitude, 1), :mu))
    @test 0.10 <= reference.amplitude <= 0.30
    @test minimum_reports > 0 && maximum_reports > minimum_reports
    block_weeks, draws = 8, 40
    fits = week_block_refits(fit, rng, starts, [[1, 2]]; block_weeks, draws)
    paired = summarize_paired_outbreak_refits(getproperty.(fits, :annual), keys)
    fitted = [Dict(key => pair.fitted for (key, pair) in fit.annual) for fit in fits]
    readout = summarize_outbreak_refits(fitted, keys)
    @test all(row -> row.failed == 0 && row.counts_available == draws, readout)
    @test all(row -> row.first_peak.present == draws, readout)
    @test all(row -> row.second_peak.present + row.second_peak.absent == draws, readout)
    @test all(row -> 0 < row.second_peak.dates_available < draws, readout)
    @test all(row -> Set(Base.keys(row.count_frequencies)) == Set([1, 2]), readout)
    @test any(fit -> fit.amplitude != reference.amplitude, fits)
    for (row, original) in zip(paired, readout)
        @test row.pairs_available == draws
        @test Set(Base.keys(row.transition_frequencies)) == Set([(1, 1), (2, 1)])
        @test row.two_to_one.draws == original.count_frequencies[2].draws
        @test row.two_to_one.all_draws_bounds == (row.two_to_one.frequency, row.two_to_one.frequency)
    end

    if abspath(PROGRAM_FILE) == @__FILE__
        println("Synthetic renewal example, seed $(seed), $(draws) draws, blocks of $(block_weeks) weeks")
        println("Warm-weather log reproduction coefficient, planted $(truth), full fit $(reference.amplitude), refits $(extrema(getproperty.(fits, :amplitude)))")
        println("Neighbour 1 fitted mean cases per week $(round(minimum_reports; digits=1)) to $(round(maximum_reports; digits=1))")
        for (row, comparison) in zip(readout, paired)
            one = row.count_frequencies[1].draws
            two = row.count_frequencies[2].draws
            println("$(first(row.key)) had $(row.draws - row.failed) successful refits, " *
                    "with one outbreak in $(one) draws and two in $(two) draws. " *
                    "Conditional 95% intervals for the first and second peak day " *
                    "were $(row.first_peak.interval) and $(row.second_peak.interval), " *
                    "using $(row.first_peak.dates_available) and $(row.second_peak.dates_available) dates.")
            println("The cap changed two outbreaks to one in $(comparison.two_to_one.draws) of " *
                    "$(comparison.pairs_available) usable pairs.")
        end
    end
end

end
