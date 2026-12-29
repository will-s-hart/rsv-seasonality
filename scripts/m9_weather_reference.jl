using Statistics: mean

# Matrices have one row per reference day and one column per weather member.
# Daily member weights sum to one, and locations contribute equally.
function weather_reference(locations, coordinate)
    location_mean(f, loc) = sum(f.(getproperty(loc, coordinate)) .* loc.shares) / size(loc.shares, 1)
    centre = mean(loc -> location_mean(identity, loc), locations)
    sd = sqrt(mean(loc -> location_mean(x -> (x - centre)^2, loc), locations))
    sd > 0 || error("zero common standard deviation for $(coordinate)")
    return (; centre, sd)
end
