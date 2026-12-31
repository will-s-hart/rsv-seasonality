# A minimal forward-mode dual number for gradient checks without external
# packages. It carries one directional derivative and supports the operations
# used by the likelihoods and the renewal recursion. Like ForwardDiff.Dual it
# subtypes Real (not AbstractFloat) and compares by value.

struct Dual <: Real
    value::Float64
    deriv::Float64
end

Dual(x::Real) = Dual(Float64(x), 0.0)
Dual(x::Dual) = x
Base.convert(::Type{Dual}, x::Real) = Dual(x)
Base.convert(::Type{Dual}, x::Dual) = x
Base.promote_rule(::Type{Dual}, ::Type{Float64}) = Dual
Base.promote_rule(::Type{Dual}, ::Type{Int}) = Dual
Base.float(x::Dual) = x
Base.float(::Type{Dual}) = Dual
Base.zero(::Type{Dual}) = Dual(0.0, 0.0)
Base.one(::Type{Dual}) = Dual(1.0, 0.0)
Base.show(io::IO, x::Dual) = print(io, "Dual(", x.value, ", ", x.deriv, ")")

value(x::Dual) = x.value
value(x::Real) = x
derivative(x::Dual) = x.deriv

Base.:+(a::Dual, b::Dual) = Dual(a.value + b.value, a.deriv + b.deriv)
Base.:-(a::Dual, b::Dual) = Dual(a.value - b.value, a.deriv - b.deriv)
Base.:-(a::Dual) = Dual(-a.value, -a.deriv)
Base.:*(a::Dual, b::Dual) = Dual(a.value * b.value, a.deriv * b.value + a.value * b.deriv)
Base.:/(a::Dual, b::Dual) =
    Dual(a.value / b.value, (a.deriv * b.value - a.value * b.deriv) / b.value^2)

Base.exp(a::Dual) = (e = exp(a.value); Dual(e, e * a.deriv))
Base.expm1(a::Dual) = Dual(expm1(a.value), exp(a.value) * a.deriv)
Base.tanh(a::Dual) = (t = tanh(a.value); Dual(t, (1 - t^2) * a.deriv))
Base.log(a::Dual) = Dual(log(a.value), a.deriv / a.value)
Base.log1p(a::Dual) = Dual(log1p(a.value), a.deriv / (1 + a.value))
Base.sqrt(a::Dual) = Dual(sqrt(a.value), a.deriv / (2sqrt(a.value)))
Base.abs(a::Dual) = a.value < 0 ? -a : a

Base.:(==)(a::Dual, b::Dual) = a.value == b.value
Base.:<(a::Dual, b::Dual) = a.value < b.value
Base.:<=(a::Dual, b::Dual) = a.value <= b.value
Base.isless(a::Dual, b::Dual) = isless(a.value, b.value)
Base.isfinite(a::Dual) = isfinite(a.value)
Base.isnan(a::Dual) = isnan(a.value)
Base.isinf(a::Dual) = isinf(a.value)

"""
    dual_gradient(f, x)

Gradient of scalar `f` at vector `x` by one dual pass per coordinate.
"""
dual_gradient(f, x::AbstractVector{<:Real}) =
    [derivative(f([Dual(x[j], j == k ? 1.0 : 0.0) for j in eachindex(x)])) for k in eachindex(x)]

"""
    central_difference_gradient(f, x; step=1e-6)

Central finite-difference gradient with a relative step.
"""
function central_difference_gradient(f, x::AbstractVector{<:Real}; step=1e-6)
    return map(eachindex(x)) do k
        h = step * max(1, abs(x[k]))
        up = copy(x)
        down = copy(x)
        up[k] += h
        down[k] -= h
        (f(up) - f(down)) / 2h
    end
end
