"""
    VertexDict{V} <: AbstractDict{Int, V}

A dictionary for vertex IDs. The keys are positive integers, and the values are stored in a vector at the index of the key.
This is faster than a hash table when the keys are dense, as the vertex IDs of a graph are (`1`, `2`, `3`, ...).
The iteration order is the order of the keys.

Use it for the node data of a [`BipartiteFactorGraph`](@ref) with the `vertex_dict_type` keyword:

```julia
g = BipartiteFactorGraph(Float64, String, Nothing; vertex_dict_type = VertexDict)
```

`VertexDict` accepts only `Int` keys, so it cannot store the edge data.
"""
mutable struct VertexDict{V} <: AbstractDict{Int, V}
    values::Vector{V}
    filled::BitVector
    count::Int
end

VertexDict{V}() where {V} = VertexDict{V}(Vector{V}(), BitVector(), 0)

make_dict_type(::Type{VertexDict}, ::Type{Int}, ::Type{V}) where {V} = VertexDict{V}
make_dict_type(::Type{VertexDict}, ::Type{K}, ::Type{V}) where {K, V} = throw(
    ArgumentError(
        "`VertexDict` supports only `Int` keys, not `$K`. Use it only for the node data (`vertex_dict_type`)."
    )
)

Base.length(d::VertexDict) = d.count
Base.isempty(d::VertexDict) = d.count == 0
Base.empty(::VertexDict, ::Type{Int}, ::Type{V}) where {V} = VertexDict{V}()

@inline Base.haskey(d::VertexDict, key::Integer) = 1 <= key <= length(d.filled) && @inbounds(d.filled[key])
Base.haskey(::VertexDict, key) = false

@inline function Base.getindex(d::VertexDict, key::Integer)
    haskey(d, key) || throw(KeyError(key))
    return @inbounds d.values[key]
end
Base.getindex(::VertexDict, key) = throw(KeyError(key))

Base.get(d::VertexDict, key, default) = haskey(d, key) ? @inbounds(d.values[key]) : default
Base.get(f::Base.Callable, d::VertexDict, key) = haskey(d, key) ? @inbounds(d.values[key]) : f()

function Base.setindex!(d::VertexDict{V}, value, key::Integer) where {V}
    key >= 1 || throw(ArgumentError("The keys of a `VertexDict` must be positive integers, got $key."))
    old = length(d.filled)
    if key > old
        resize!(d.values, key)
        resize!(d.filled, key)
        @inbounds for i in (old + 1):key
            d.filled[i] = false
        end
    end
    @inbounds begin
        if !d.filled[key]
            d.filled[key] = true
            d.count += 1
        end
        d.values[key] = convert(V, value)
    end
    return d
end

function Base.get!(f::Base.Callable, d::VertexDict, key::Integer)
    haskey(d, key) && return @inbounds(d.values[key])
    value = f()
    d[key] = value
    return value
end
Base.get!(d::VertexDict, key::Integer, default) = get!(() -> default, d, key)

function Base.delete!(d::VertexDict, key)
    if haskey(d, key)
        @inbounds d.filled[key] = false
        d.count -= 1
    end
    return d
end

function Base.empty!(d::VertexDict)
    empty!(d.values)
    empty!(d.filled)
    d.count = 0
    return d
end

function Base.iterate(d::VertexDict, i::Int = 1)
    i > length(d.filled) && return nothing
    next = findnext(d.filled, i)
    next === nothing && return nothing
    return (next => @inbounds(d.values[next])), next + 1
end
