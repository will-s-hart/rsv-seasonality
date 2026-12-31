"""
    ClimateNetwork(units=4; direction=:free, rainfall=false)

One hidden layer with alternating tanh and algebraic sigmoid activations.
For :increasing and :decreasing, square the two weather weights and the
readout of each unit, applying the direction to both weather weights.
Both activations are increasing. Biases and rainfall weights stay free.
Parameters are in blocks of length `units` (temperature, humidity, bias,
readout, then optional rainfall).
"""
struct ClimateNetwork
    units::Int
    direction::Symbol
    rainfall::Bool
    function ClimateNetwork(units=4; direction=:free, rainfall=false)
        units isa Integer && units >= 2 && iseven(units) ||
            throw(ArgumentError("use an even width of at least two"))
        direction in (:free, :increasing, :decreasing) ||
            throw(ArgumentError("unknown network direction"))
        new(units, direction, rainfall)
    end
end

climate_parameters(net::ClimateNetwork) = net.units * (4 + net.rainfall)

# Return partials with respect to standardised weather. Their squared norm
# penalises steep changes even where two nearby days have different weather.
function climate_value_slope(net::ClimateNetwork, w, x, context=nothing)
    length(w) == climate_parameters(net) && length(x) == 2 + net.rainfall ||
        throw(DimensionMismatch("network, parameters and weather must agree"))
    h = net.units
    value = dt = dq = dr = zero(w[1] * x[1])
    for k in 1:h
        a, b, bias, out = w[k], w[h+k], w[2h+k], w[3h+k]
        if net.direction !== :free
            sign = net.direction === :increasing ? 1 : -1
            a, b, out = sign * a^2, sign * b^2, out^2
        end
        u = a * x[1] + b * x[2] + bias
        net.rainfall && (u += w[4h+k] * x[3])
        if !isnothing(context)
            u += context.weights[k] * context.input
        end
        if isodd(k)
            y = tanh(u)
            slope = 1 - y^2
        else
            r = inv(sqrt(1 + u^2))
            y = u * r
            slope = r^3
        end
        value += out * y
        dt += out * slope * a
        dq += out * slope * b
        net.rainfall && (dr += out * slope * w[4h+k])
    end
    return (; value, dt, dq, dr)
end

(net::ClimateNetwork)(w, x) = climate_value_slope(net, w, x).value

function climate_roughness(net::ClimateNetwork, w, panel)
    return _climate_average(panel) do x
        (; dt, dq, dr) = climate_value_slope(net, w, x)
        abs2(dt) + abs2(dq) + abs2(dr)
    end
end

"""
    LocationNetwork(network)

Add a single input for each fitted location. The shared parameters consist
of the base network and one additional weight per hidden unit. The final
argument to the response is the location input (zero for a new location).
Anchor the difference at mean weather so a pure shift cannot replace the
local baseline. Centre all curves with the common zero-input reference.
"""
struct LocationNetwork
    network::ClimateNetwork
end

climate_parameters(net::LocationNetwork) = climate_parameters(net.network) + net.network.units

function climate_value_slope(net::LocationNetwork, w, x, input=zero(eltype(w)))
    length(w) == climate_parameters(net) || throw(DimensionMismatch("wrong number of weights"))
    n = climate_parameters(net.network)
    context = (; weights=view(w, n+1:length(w)), input)
    return climate_value_slope(net.network, view(w, 1:n), x, context)
end

function location_surface(net::LocationNetwork, w, input)
    origin = zeros(eltype(w), 2 + net.network.rainfall)
    shift = climate_value_slope(net, w, origin, input).value - climate_value_slope(net, w, origin).value
    return x -> climate_value_slope(net, w, x, input).value - shift
end

(net::LocationNetwork)(w, x) = climate_value_slope(net, w, x).value
