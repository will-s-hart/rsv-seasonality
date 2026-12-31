using RSVSeasonality, Test

@testset "Match simulated effects and outbreaks by location and year" begin
    rule = (; smooth_weeks=3, trough_weeks=8, min_separation_weeks=8, min_trough_drop=0.25)
    years = [1 => (1:365), 2 => (366:730)]
    starts = collect(-140:7:770)
    flat = zeros(length(starts))
    peak = [abs(t - 140) < 14 ? 1.0 : 0.0 for t in starts]
    a = (; id="A", days=1:730, effect=zeros(730), week_starts=starts, activity=peak)
    b = (; a..., id="B", activity=flat)
    estimated_a = (; a..., effect=fill(3.0, 730), activity=flat)
    estimated_b = (; b..., effect=fill(1.0, 730))
    result = climate_recovery([a, b], [estimated_b, estimated_a], years; rule...)
    @test all(r -> r.rmse == 1, result)
    @test result[1].id == "A" && result[1].year == 1
    @test result[1].generated_count == 1 && result[1].absolute_count_error == 1
    @test result[3].generated_count == 0 && result[3].absolute_count_error == 0
    @test ismissing(result[2].absolute_count_error)
    @test first(climate_recovery([a], [estimated_a], years; rule...)).rmse == 0
    @test_throws ArgumentError climate_recovery([a], [b], years; rule...)
    @test_throws ArgumentError climate_recovery([a, b], [a, a], years; rule...)
    @test_throws ArgumentError climate_recovery([a], [(; a..., days=2:731)], years; rule...)
    @test_throws ArgumentError climate_recovery([a], [(; a..., week_starts=starts .+ 7)], years; rule...)
end
