module TestPlotPrecedence

# =============================================================================
# End to end, with Plots and with Makie: the attributes of the curves of
# `plot(sol; …)` follow one rule (CTBase#672),
#
#     defaults of the case layer  <  keywords of plot  <  *_style of the group
#
# and the two backends agree. The case layer puts its defaults (`linewidth = 2`,
# the step series of a piecewise-constant control) in the `defaults` of the IR,
# the user group styles in its `style`.
# =============================================================================

using Test: Test
using CTBase: Plotting
using Plots: Plots
using CairoMakie: CairoMakie
using CairoMakie: Makie
using CTModels: CTModels

include(joinpath("..", "..", "problems", "TestProblems.jl"))
using .TestProblems: TestProblems

const VERBOSE = isdefined(Main, :TestData) ? Main.TestData.VERBOSE : true
const SHOWTIMING = isdefined(Main, :TestData) ? Main.TestData.SHOWTIMING : true

# --- the curves of the first cell (the first state component), per backend ----

_plot(::Val{:Plots}, sol, desc...; kw...) = Plots.plot(sol, desc...; kw...)
_plot(::Val{:Makie}, sol, desc...; kw...) = Makie.plot(sol, desc...; kw...)

# Plots stores a reference line (`hline!` / `vline!`) as a `:straightline` series.
_is_curve(s::Plots.Series) = s[:seriestype] !== :straightline
_is_curve(pl) = pl isa Union{Makie.Lines,Makie.Stairs,Makie.Scatter}

function _first_curve(p::Plots.Plot)
    return first(s for s in p.series_list if s[:subplot] === p.subplots[1] && _is_curve(s))
end
function _first_curve(f::Makie.Figure)
    ax = first(c for c in f.content if c isa Makie.Axis)
    return first(pl for pl in ax.scene.plots if _is_curve(pl))
end
_all_curves(p::Plots.Plot) = [s for s in p.series_list if _is_curve(s)]
function _all_curves(f::Makie.Figure)
    return [
        pl for ax in f.content if ax isa Makie.Axis for
        pl in ax.scene.plots if _is_curve(pl)
    ]
end

_linewidth(s::Plots.Series) = Float64(s[:linewidth])
_linewidth(pl) = Float64(pl.linewidth[])
_color(s::Plots.Series) = Makie.to_color(s[:linecolor])
_color(pl) = Makie.to_color(pl.color[])
# Plots expands a `:steppost` series into a `:path` through a recipe: n points become a
# staircase of 2n - 1 points, with each value repeated at the next abscissa.
function _kind(s::Plots.Series)
    st = s[:seriestype]
    st === :path || return st
    x, y = s[:x], s[:y]
    n = (length(x) + 1) ÷ 2
    stairs =
        length(x) == 2n - 1 &&
        n > 1 &&
        all(x[2k] == x[2k + 1] && y[2k] == y[2k - 1] for k in 1:(n - 1))
    return stairs ? :steppost : :path
end
_kind(::Makie.Lines) = :path
_kind(::Makie.Stairs) = :steppost
_kind(::Makie.Scatter) = :scatter

function test_plot_precedence()
    Test.@testset "Plotting precedence, Plots and Makie" verbose = VERBOSE showtiming =
        SHOWTIMING begin
        _, sol, _ = TestProblems.solution_example()
        _, sol_pc = TestProblems.solution_example_dual()

        for B in (:Plots, :Makie)
            b = Val(B)
            Test.@testset "$B: linewidth" begin
                # default of the case layer
                Test.@test _linewidth(_first_curve(_plot(b, sol, :state))) == 2.0
                # issue #672: a keyword of plot overrides the default, on every curve
                p = _plot(b, sol; linewidth=3)
                Test.@test all(c -> _linewidth(c) == 3.0, _all_curves(p))
                # the group style overrides both
                p = _plot(b, sol, :state; linewidth=3, state_style=(linewidth=4,))
                Test.@test _linewidth(_first_curve(p)) == 4.0
                p = _plot(b, sol, :state; state_style=(linewidth=4,))
                Test.@test _linewidth(_first_curve(p)) == 4.0
            end

            Test.@testset "$B: color, the group style wins" begin
                p = _plot(b, sol, :state; color=:red, state_style=(color=:blue,))
                Test.@test _color(_first_curve(p)) == Makie.to_color(:blue)
                p = _plot(b, sol, :state; color=:red)
                Test.@test _color(_first_curve(p)) == Makie.to_color(:red)
            end

            Test.@testset "$B: the series type of the control is a default" begin
                want =
                    CTModels.control_interpolation(sol_pc) == :constant ? :steppost : :path
                Test.@test _kind(_first_curve(_plot(b, sol_pc, :control))) === want
                p = _plot(b, sol_pc, :control; control_style=(seriestype=:path,))
                Test.@test _kind(_first_curve(p)) === :path
            end

            Test.@testset "$B: keywords of plot do not reach the time lines" begin
                p = _plot(b, sol, :state; linewidth=3)
                Test.@test p isa (B === :Plots ? Plots.Plot : Makie.Figure)
                if B === :Plots
                    vl = [s for s in p.series_list if s[:seriestype] === :straightline]
                    Test.@test !isempty(vl)
                    Test.@test all(s -> s[:linewidth] == 1, vl)
                else
                    vl = [
                        pl for ax in p.content if ax isa Makie.Axis for
                        pl in ax.scene.plots if pl isa Makie.VLines
                    ]
                    Test.@test !isempty(vl)
                    Test.@test all(pl -> pl.linewidth[] == 1, vl)
                end
            end
        end
    end
    return nothing
end

end # module TestPlotPrecedence

# CRITICAL: Redefine in outer scope for TestRunner
test_plot_precedence() = TestPlotPrecedence.test_plot_precedence()
