@testitem "VertexDict: the AbstractDict interface" begin
    d = VertexDict{String}()
    @test isempty(d) && length(d) == 0
    d[3] = "c"
    d[1] = "a"
    @test length(d) == 2
    @test haskey(d, 1) && haskey(d, 3) && !haskey(d, 2) && !haskey(d, 4) && !haskey(d, 0)
    @test !haskey(d, :x)
    @test d[1] == "a" && d[3] == "c"
    @test_throws KeyError d[2]
    @test_throws KeyError d[100]
    @test get(d, 2, "none") == "none"
    @test get(() -> "f", d, 2) == "f"
    @test get!(d, 2, "b") == "b" && length(d) == 3
    @test get!(() -> "x", d, 2) == "b"
    d[1] = "A"
    @test d[1] == "A" && length(d) == 3
    # The iteration order is the order of the keys
    @test collect(d) == [1 => "A", 2 => "b", 3 => "c"]
    @test collect(keys(d)) == [1, 2, 3]
    @test collect(values(d)) == ["A", "b", "c"]
    delete!(d, 2)
    @test !haskey(d, 2) && length(d) == 2 && collect(keys(d)) == [1, 3]
    delete!(d, 2)
    @test length(d) == 2
    @test_throws ArgumentError d[0] = "zero"
    empty!(d)
    @test isempty(d) && collect(d) == []
end

@testitem "VertexDict: values of an isbits type" begin
    d = VertexDict{Float64}()
    d[5] = 1
    @test d[5] === 1.0
    @test collect(keys(d)) == [5]
    @test !haskey(d, 4)
end

@testitem "VertexDict as the node storage of a graph" begin
    g = BipartiteFactorGraph(Float64, String, Bool; vertex_dict_type = VertexDict)
    @test g.variable_data isa VertexDict{Float64}
    @test g.factor_data isa VertexDict{String}
    @test g.edge_data isa Dict{BipartiteFactorGraphs.UnorderedPair{Int}, Bool}
    v1 = add_variable!(g, 1.0)
    f1 = add_factor!(g, "f1")
    v2 = add_variable!(g, 2.0)
    add_edge!(g, v1, f1, true)
    add_edge!(g, v2, f1, false)
    @test get_variable_data(g, v1) == 1.0 && get_variable_data(g, v2) == 2.0
    @test get_factor_data(g, f1) == "f1"
    @test is_variable(g, v1) && !is_variable(g, f1) && is_factor(g, f1) && !is_factor(g, v2)
    @test collect(variables(g)) == [v1, v2]
    @test collect(factors(g)) == [f1]
    @test num_variables(g) == 2 && num_factors(g) == 1
    @test get_edge_data(g, v1, f1) === true && get_edge_data(g, f1, v2) === false
    @test_throws ArgumentError BipartiteFactorGraph(Float64, String, Bool, VertexDict)
end

@testitem "Singleton edge data is not stored" begin
    g = BipartiteFactorGraph(Float64, String, Nothing)
    v = add_variable!(g, 1.0)
    f = add_factor!(g, "f")
    v2 = add_variable!(g, 2.0)
    @test add_edge!(g, v, f, nothing)
    @test !add_edge!(g, v, f, nothing)
    @test isempty(g.edge_data)
    @test get_edge_data(g, v, f) === nothing
    @test get_edge_data(g, f, v) === nothing
    @test_throws KeyError get_edge_data(g, v2, f)
    @test ne(g) == 1
    @test occursin("1 edges", repr(g))
end

@testitem "Reads with VertexDict and singleton edge data are type-stable and do not allocate" begin
    using JET
    using BenchmarkTools

    g = BipartiteFactorGraph(Float64, String, Nothing; vertex_dict_type = VertexDict)
    v1 = add_variable!(g, 1.0)
    f1 = add_factor!(g, "factor1")
    add_edge!(g, v1, f1, nothing)

    JET.@test_opt get_variable_data(g, v1)
    JET.@test_opt get_factor_data(g, f1)
    JET.@test_opt get_edge_data(g, v1, f1)

    @test @ballocated(get_variable_data($g, $v1)) == 0
    @test @ballocated(get_factor_data($g, $f1)) == 0
    @test @ballocated(get_edge_data($g, $v1, $f1)) == 0
end
