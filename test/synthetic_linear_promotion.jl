using Test
include(joinpath(@__DIR__, "..", "scripts", "synthetic_linear_promotion.jl"))

@testset "Linear teacher stress test on constructed weather" begin
    fixture = linear_fixture()
    alternative = linear_fixture(202612161)
    @test alternative.reference != fixture.reference
    @test linear_fixture(WEATHER_SEED).design == fixture.design
    @test getproperty.(alternative.design, :week_start) == getproperty.(fixture.design, :week_start)
    @test getproperty.(alternative.design, :exposure) == getproperty.(fixture.design, :exposure)
    @test getproperty.(alternative.design, :expected) != getproperty.(fixture.design, :expected)
    @test size(fixture.reference) == (2, 4 * 1461)
    @test vec(mean(fixture.reference; dims=2)) ≈ zeros(2) atol=1e-12
    @test vec(std(fixture.reference; dims=2, corrected=false)) ≈ ones(2)
    @test length(fixture.design) == 830 + 4 * 52
    @test all(w -> w.exposure isa SentinelSites ? w.expected > 0 : 0 < w.expected < 1,
              fixture.design)
    panel = linear_draw(fixture, 1)
    repeated = linear_draw(fixture, 1)
    changed = linear_draw(fixture, 2)
    for (i, row) in enumerate(panel)
        @test row.id == IDS[i]
        @test row.observations == repeated[i].observations
        @test row.observations != changed[i].observations
        @test first(first(row.weeks)) == 8
        @test last(row.days) == Date(2017, 12, 31)
        @test count(r -> r["strict_period"] == "tune", row.rows) == 52
        training = recovery_training_row(row)
        @test length(training.weeks) == (Geo.is_japan(row.id) ? 207 : 208)
        @test last(training.days) == (Geo.is_japan(row.id) ? Date(2016, 12, 25) : Date(2016, 12, 31))
        @test training.observations == row.observations[1:length(training.weeks)]
        @test length(training.demo.population) == length(training.days) + 1
        @test length(row.observations) == length(row.weeks) == length(row.constants)
        @test all(isfinite, row.constants)
    end
end
