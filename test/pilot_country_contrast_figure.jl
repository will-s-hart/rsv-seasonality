module CountryContrastFigureTest

using Test
include("../scripts/pilot_country_contrast_figure.jl")

@testset "Matched country contrast figure" begin
    rows = country_contrast_figure_rows(IOBuffer("""
        $CONTRAST_FIGURE_HEADER
        -2,2,10,11,-0.5,0.84
        0,3,12,9,-0.5,-0.5
        2,4,10,10,0,0.3
        """))
    limit = country_contrast_limit(rows)
    @test limit == 0.84
    @test country_contrast_limit([(fixed=0, neural=0)]) == 0.01
    svg = sprint(write_country_contrast_svg, rows, (-1.0, 2.5), 10, limit)
    @test count("<linearGradient", svg) == 1
    @test occursin("""offset="50%" stop-color="$(weather_contrast_colour(0, limit))"/>""", svg)
    @test count("fill=\"$(weather_contrast_colour(-0.5, limit))\" stroke=", svg) == 3
    @test count("class=\"sparse\" x=", svg) == 3  # two cells and the legend swatch
    @test count("class=\"sign\"", svg) == 2
    @test count("href=\"#positive\" stroke=", svg) == 2
    @test count("href=\"#negative\" stroke=", svg) == 2
    reference_markers = collect(eachmatch(r"href=\"#reference\" x=\"[^\"]+\" y=\"[^\"]+\" pointer-events", svg))
    @test length(reference_markers) == 2
    @test first(reference_markers).match == last(reference_markers).match
end

end
