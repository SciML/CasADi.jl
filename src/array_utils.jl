## Indexing
# Optimized single Int index - avoids intermediate range allocation
function Base.getindex(x::T, j::Int) where {T <: CasadiSymbolicObject}
    return T(pygetitem(x.x, j - 1))
end

const _VectorIndex = Union{AbstractVector{<:Integer}, Colon}

# 0-based Python list for a 1-based Julia index. Indexing `1:n` gives Julia's
# bounds checking and logical-mask semantics.
_pyindex(n::Int, j::Int) = _pyindex(n, j:j)
_pyindex(n::Int, j::_VectorIndex) = pylist((1:n)[j] .- 1)

function Base.getindex(x::T, j::_VectorIndex) where {T <: CasadiSymbolicObject}
    return T(pygetitem(x.x, _pyindex(length(x), j)))
end

# Optimized 2D Int indexing
function Base.getindex(x::T, j1::Int, j2::Int) where {T <: CasadiSymbolicObject}
    return T(pygetitem(x.x, (j1 - 1, j2 - 1)))
end

function Base.getindex(
        x::T, j1::Union{Int, _VectorIndex}, j2::Union{Int, _VectorIndex}
    ) where {T <: CasadiSymbolicObject}
    (m, n) = size(x)
    return T(pygetitem(x.x, (_pyindex(m, j1), _pyindex(n, j2))))
end

function Base.setindex!(
        x::CasadiSymbolicObject, v::Union{Number, CasadiSymbolicObject},
        j::Union{Int, _VectorIndex}
    )
    pysetitem(x.x, _pyindex(length(x), j), v)
    return x
end

function Base.setindex!(
        x::CasadiSymbolicObject,
        v::Union{Number, CasadiSymbolicObject},
        j1::Union{Int, _VectorIndex},
        j2::Union{Int, _VectorIndex}
    )
    (m, n) = size(x)
    pysetitem(x.x, (_pyindex(m, j1), _pyindex(n, j2)), v)
    return x
end

Base.lastindex(x::CasadiSymbolicObject) = length(x)
Base.lastindex(x::CasadiSymbolicObject, j::Int) = size(x, j)

## one, zero, zeros, ones
function Base.one(::Type{C}) where {C <: CasadiSymbolicObject}
    return C(getproperty(casadi, nameof(C)).eye(1))
end
function Base.one(x::C) where {C <: CasadiSymbolicObject}
    return if size(x, 1) == size(x, 2)
        C(getproperty(casadi, nameof(C)).eye(size(x, 1)))
    else
        throw(DimensionMismatch("multiplicative identity defined only for square matrices"))
    end
end

function Base.zero(::Type{C}) where {C <: CasadiSymbolicObject}
    return C(getproperty(casadi, nameof(C)).zeros())
end
function Base.zero(x::C) where {C <: CasadiSymbolicObject}
    return C(getproperty(casadi, nameof(C)).zeros(size(x)))
end

function Base.ones(::Type{C}, j::Integer) where {C <: CasadiSymbolicObject}
    return C(getproperty(casadi, nameof(C)).ones(j))
end
function Base.ones(::Type{C}, j1::Integer, j2::Integer) where {C <: CasadiSymbolicObject}
    return C(getproperty(casadi, nameof(C)).ones(j1, j2))
end

function Base.zeros(::Type{C}, j::Integer) where {C <: CasadiSymbolicObject}
    return C(getproperty(casadi, nameof(C)).zeros(j))
end
function Base.zeros(::Type{C}, j1::Integer, j2::Integer) where {C <: CasadiSymbolicObject}
    return C(getproperty(casadi, nameof(C)).zeros(j1, j2))
end

## Size related operations
Base.size(x::CasadiSymbolicObject) = (pyconvert(Int, x.x.size1()), pyconvert(Int, x.x.size2()))

function Base.size(x::C, j::Integer) where {C <: CasadiSymbolicObject}
    if j == 1
        return pyconvert(Int, x.size1())
    elseif j == 2
        return pyconvert(Int, x.size2())
    else
        throw(DimensionMismatch("arraysize: dimension out of range"))
    end
end
Base.length(x::C) where {C <: CasadiSymbolicObject} = pyconvert(Int, x.numel())
Base.Broadcast.broadcastable(x::CasadiSymbolicObject) = Ref(x)
Base.eltype(::Type{C}) where {C <: CasadiSymbolicObject} = C
symmetric(x::C, ::Symbol = :U) where {C <: CasadiSymbolicObject} = x
symmetric_type(::Type{C}) where {C <: CasadiSymbolicObject} = C

## Concatenations
Base.hcat(x::Vector{T}) where {T <: CasadiSymbolicObject} = T(casadi.hcat(x))
Base.vcat(x::Vector{T}) where {T <: CasadiSymbolicObject} = T(casadi.vcat(x))

## Matrix operations
Base.transpose(x::T) where {T <: CasadiSymbolicObject} = T(casadi.transpose(x))
Base.adjoint(x::CasadiSymbolicObject) = transpose(x)
function Base.repeat(x::T, counts::Integer...) where {T <: CasadiSymbolicObject}
    return T(casadi.repmat(x, counts...))
end
function Base.reshape(x::T, t::Tuple{Int, Int}) where {T <: CasadiSymbolicObject}
    return T(casadi.reshape(x, t))
end
Base.inv(x::T) where {T <: CasadiSymbolicObject} = T(casadi.inv(x))
Base.vec(x::T) where {T <: CasadiSymbolicObject} = T(casadi.vec(x))

# From vector to SX/MX
function Base.convert(::Type{T}, V::AbstractVector{T}) where {T <: CasadiSymbolicObject}
    return T(casadi.vcat(pyrowlist(V)))
end

# From matrix to SX/MX
function Base.convert(::Type{T}, M::AbstractMatrix{T}) where {T <: CasadiSymbolicObject}
    return T(casadi.blockcat(pyrowlist(M)))
end

# Convert SX/MX to vector
function Base.Vector(V::T) where {T <: CasadiSymbolicObject}
    v = pyconvert(Vector, casadi.vertsplit(V))
    return v = map(el -> T(Py(el)), v)
end

# Convert SX/MX to Matrix{SX/MX}
function Base.Matrix(M::T) where {T <: CasadiSymbolicObject}
    m = casadi.blocksplit(M)
    m = reduce(vcat, pyconvert(Vector, m))
    m = map(el -> T(Py(el)), m)
    i, j = size(M)
    return permutedims(reshape(m, (j, i)))
end

## Solve linear systems
function Base.:\(A::Matrix{C}, b::Vector{C}) where {C <: CasadiSymbolicObject}
    return Vector(C(casadi.solve(C(A), C(b))))
end

function Base.:\(A::Matrix{C}, b::Matrix{N}) where {
        C <: CasadiSymbolicObject, N <: Number,
    }
    return Matrix(C(casadi.solve(C(A), C(b))))
end

function Base.:\(A::Matrix{N}, b::Matrix{C}) where {
        C <: CasadiSymbolicObject, N <: Number,
    }
    return Matrix(C(casadi.solve(C(A), C(b))))
end
