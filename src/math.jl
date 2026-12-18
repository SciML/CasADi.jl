## Unary operations
-(x::C) where {C <: CasadiSymbolicObject} = C(casadi.minus(0, x))
Base.sqrt(x::T) where {T <: CasadiSymbolicObject} = T(casadi.sqrt(x))
Base.sin(x::T) where {T <: CasadiSymbolicObject} = T(casadi.sin(x))
Base.cos(x::T) where {T <: CasadiSymbolicObject} = T(casadi.cos(x))
Base.sincos(x::T) where {T <: CasadiSymbolicObject} = T(sin(x)), T(cos(x))
Base.sinc(x::T) where {T <: CasadiSymbolicObject} = T(sin(x) / x)
Base.abs(x::T) where {T <: CasadiSymbolicObject} = T(casadi.fabs(x))
Base.abs2(x::T) where {T <: CasadiSymbolicObject} = x^2
Base.exp(x::T) where {T <: CasadiSymbolicObject} = T(casadi.exp(x))

function Base.sum(x::T; dims = :) where {T <: CasadiSymbolicObject}
    return if dims == 1
        T(casadi.sum1(x))
    elseif dims == 2
        T(casadi.sum2(x))
    elseif dims == (:)
        T(casadi.sum(x))
    else
        error("invalid dims for sum.")
    end
end

# NaNMath

## Binary operations
function +(x::C, y::Real) where {C <: CasadiSymbolicObject}
    return C(casadi.plus(x, _float_if_irrational(y)))
end
function +(x::C, y::D) where {C <: CasadiSymbolicObject, D <: CasadiSymbolicObject}
    return C(casadi.plus(x, y))
end
function +(x::Real, y::C) where {C <: CasadiSymbolicObject}
    return C(casadi.plus(_float_if_irrational(x), y))
end
function -(x::C, y::Real) where {C <: CasadiSymbolicObject}
    return C(casadi.minus(x, _float_if_irrational(y)))
end
function -(x::C, y::D) where {C <: CasadiSymbolicObject, D <: CasadiSymbolicObject}
    return C(casadi.minus(x, y))
end
function -(x::Real, y::C) where {C <: CasadiSymbolicObject}
    return C(casadi.minus(_float_if_irrational(x), y))
end
function /(x::C, y::Real) where {C <: CasadiSymbolicObject}
    return C(casadi.mrdivide(x, _float_if_irrational(y)))
end
function /(x::C, y::D) where {C <: CasadiSymbolicObject, D <: CasadiSymbolicObject}
    return C(casadi.mrdivide(x, y))
end
function /(x::Real, y::C) where {C <: CasadiSymbolicObject}
    return C(casadi.mrdivide(_float_if_irrational(x), y))
end
function ^(x::C, y::Real) where {C <: CasadiSymbolicObject}
    return C(casadi.power(x, _float_if_irrational(y)))
end
function ^(x::C, y::D) where {C <: CasadiSymbolicObject, D <: CasadiSymbolicObject}
    return C(casadi.power(x, y))
end
function ^(x::Real, y::C) where {C <: CasadiSymbolicObject}
    return C(casadi.power(_float_if_irrational(x), y))
end
function \(x::C, y::Real) where {C <: CasadiSymbolicObject}
    return C(casadi.solve(x, _float_if_irrational(y)))
end
function \(x::C, y::D) where {C <: CasadiSymbolicObject, D <: CasadiSymbolicObject}
    return C(casadi.solve(x, y))
end
function \(x::Real, y::C) where {C <: CasadiSymbolicObject}
    return C(casadi.solve(_float_if_irrational(x), y))
end
function ×(x::C, y::Real) where {C <: CasadiSymbolicObject}
    return C(casadi.cross(x, _float_if_irrational(y)))
end
function ×(x::C, y::D) where {C <: CasadiSymbolicObject, D <: CasadiSymbolicObject}
    return C(casadi.cross(x, y))
end
function ×(x::Real, y::C) where {C <: CasadiSymbolicObject}
    return C(casadi.cross(_float_if_irrational(x), y))
end

_float_if_irrational(x::Real) = x isa Irrational ? float(x) : x

# `+` and `-` with Julia arrays require equal sizes, as between Julia arrays; a
# CasADi column vector has the size of a `Vector`.
function _same_size_dm(x::CasadiSymbolicObject, y::AbstractVecOrMat{<:Real})
    size(x) == (size(y, 1), size(y, 2)) || throw(
        DimensionMismatch("CasADi object has size $(size(x)), array has size $(size(y))")
    )
    return DM(Array{Float64}(y))
end

function +(x::C, y::AbstractVecOrMat{<:Real}) where {C <: CasadiSymbolicObject}
    return C(casadi.plus(x, _same_size_dm(x, y)))
end
function +(x::AbstractVecOrMat{<:Real}, y::C) where {C <: CasadiSymbolicObject}
    return C(casadi.plus(_same_size_dm(y, x), y))
end
function -(x::C, y::AbstractVecOrMat{<:Real}) where {C <: CasadiSymbolicObject}
    return C(casadi.minus(x, _same_size_dm(x, y)))
end
function -(x::AbstractVecOrMat{<:Real}, y::C) where {C <: CasadiSymbolicObject}
    return C(casadi.minus(_same_size_dm(y, x), y))
end

function *(x::C, y::Real) where {C <: CasadiSymbolicObject}
    v = if size(x, 2) == size(y, 1)
        casadi.mtimes(x, _float_if_irrational(y))
    else
        casadi.times(x, _float_if_irrational(y))
    end
    return C(v)
end

function *(x::C, y::D) where {C <: CasadiSymbolicObject, D <: CasadiSymbolicObject}
    v = if size(x, 2) == size(y, 1)
        casadi.mtimes(x, y)
    else
        casadi.times(x, y)
    end
    return C(v)
end

function *(x::Real, y::C) where {C <: CasadiSymbolicObject}
    v = if size(x, 2) == size(y, 1)
        casadi.mtimes(_float_if_irrational(x), y)
    else
        casadi.times(_float_if_irrational(x), y)
    end
    return C(v)
end

*(x::AbstractArray{<:Real}, y::C) where {C <: CasadiSymbolicObject} = C(x) * y
*(x::C, y::AbstractArray{<:Real}) where {C <: CasadiSymbolicObject} = x * C(y)

function >=(x::C, y::Real) where {C <: CasadiSymbolicObject}
    return C(casadi.ge(x, _float_if_irrational(y)))
end
function >=(x::C, y::D) where {C <: CasadiSymbolicObject, D <: CasadiSymbolicObject}
    return C(casadi.ge(x, y))
end
function >=(x::Real, y::C) where {C <: CasadiSymbolicObject}
    return C(casadi.ge(_float_if_irrational(x), y))
end
function >(x::C, y::Real) where {C <: CasadiSymbolicObject}
    return C(casadi.gt(x, _float_if_irrational(y)))
end
function >(x::C, y::D) where {C <: CasadiSymbolicObject, D <: CasadiSymbolicObject}
    return C(casadi.gt(x, y))
end
function >(x::Real, y::C) where {C <: CasadiSymbolicObject}
    return C(casadi.gt(_float_if_irrational(x), y))
end
function <=(x::C, y::Real) where {C <: CasadiSymbolicObject}
    return C(casadi.le(x, _float_if_irrational(y)))
end
function <=(x::C, y::D) where {C <: CasadiSymbolicObject, D <: CasadiSymbolicObject}
    return C(casadi.le(x, y))
end
function <=(x::Real, y::C) where {C <: CasadiSymbolicObject}
    return C(casadi.le(_float_if_irrational(x), y))
end
function <(x::C, y::Real) where {C <: CasadiSymbolicObject}
    return C(casadi.lt(x, _float_if_irrational(y)))
end
function <(x::C, y::D) where {C <: CasadiSymbolicObject, D <: CasadiSymbolicObject}
    return C(casadi.lt(x, y))
end
function <(x::Real, y::C) where {C <: CasadiSymbolicObject}
    return C(casadi.lt(_float_if_irrational(x), y))
end
function ==(x::C, y::Real) where {C <: CasadiSymbolicObject}
    return C(casadi.eq(x, _float_if_irrational(y)))
end
function ==(x::C, y::D) where {C <: CasadiSymbolicObject, D <: CasadiSymbolicObject}
    return C(casadi.eq(x, y))
end
function ==(x::Real, y::C) where {C <: CasadiSymbolicObject}
    return C(casadi.eq(_float_if_irrational(x), y))
end

function Base.isequal(x::C, y::C) where {C <: CasadiSymbolicObject}
    return pyconvert(Bool, casadi.is_equal(x, y))
end
Base.iszero(x::C) where {C <: CasadiSymbolicObject} = pyconvert(Bool, x.x.is_zero())

## Symbolic substitution
"""
    substitute(ex, vars, vals)

Substitute CasADi symbolic variables `vars` in expression `ex` with values
`vals`.

`ex` can be a scalar, vector, or matrix of a single CasADi wrapper type. The
result has the same wrapper type as `ex`.

# Arguments

- `ex`: the symbolic expression or collection of expressions to transform.
- `vars`: a wrapper or collection of wrappers to replace.
- `vals`: numeric or symbolic replacement values with CasADi-compatible dimensions.

# Examples

```julia
using CasADi

x = SX("x")
expr = x^2 + 1
substitute(expr, x, 3)
```
"""
function substitute(
        ex::Union{C, AbstractVector{C}, AbstractMatrix{C}},
        vars, vals
    ) where {C <: CasadiSymbolicObject}
    v = if (vars isa AbstractMatrix{C} && vals isa AbstractMatrix) ||
            (vars isa AbstractVector{C}) ||
            (vars isa C && vals isa Union{C, Number})
        symbolic_ex = ex isa C ? ex : C(ex)
        symbolic_vars = vars isa C ? vars : C(vars)
        symbolic_vals = vals isa C ? vals : C(vals)
        casadi.substitute(symbolic_ex, symbolic_vars, symbolic_vals)
    else
        error()
    end
    return C(v)
end
