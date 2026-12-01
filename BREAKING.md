# Breaking Changes

This document describes breaking changes in CTModels releases and how to migrate your code.

## Non-breaking note (Unreleased)

- **Plot: the defaults of the curves are separate from the group styles, and the precedence is the same with Plots and Makie** ([CTBase#672](https://github.com/control-toolbox/CTBase.jl/issues/672)). The line width of 2 and the step series of a piecewise-constant control are now given to the `defaults` of the panels, no longer to their `style`, which holds only the `*_style` of the user. With the rule of CTBase 0.30.16, `defaults` < the keywords of `plot` < the `*_style` of the group: `plot(sol; linewidth=3)` now sets the width of the curves with Plots, which kept 2 before, and with Makie.
- **With Makie, a `*_style` now wins over the same attribute given to `plot`**, as it already did with Plots: `plot(sol, :state; color=:red, state_style=(color=:blue,))` draws in blue with both. A keyword of `plot` that the plot type rejects (`marker` for a line) no longer throws with Makie. The empty cell of a row whose dual is not known stays invisible whatever `dual_style` or `alpha` the user passes.
- **Requires CTBase 0.30.16** (the `defaults` of `Plotting.Panel`). **No breaking change**: no public signature, type or name changed; no migration is required.

## [0.21.3] - 2026-11-25

### Non-breaking note: the constraint accessors return named functors

- **`constraint(ocp, label)[2]`** is a `Models.SubPathConstraint` (`:path`) or a `Models.SubBoundaryConstraint` (`:boundary`) instead of the anonymous closure built by `CTBase.Core.to_out_of_place`. It is called the same way, `f(t, x, u, v)` or `f(x0, xf, v)`, and returns the same values.
- **`SubPathConstraint` and `SubBoundaryConstraint`** are out of place: they store the stacked function of the group (field `f!`) instead of the whole constraint tuple, and are called without the output buffer. Code that built them directly must follow.
- **`path_constraints_nl(ocp)[2]` and `boundary_constraints_nl(ocp)[2]`** are a `Building.CompositeConstraint` even for a single declared constraint, instead of the user function itself; they are called with the same in-place signature and fill the same rows.

No public signature or name changed; no migration is required. ([#533](https://github.com/control-toolbox/CTModels.jl/issues/533))

## [0.21.2] - 2026-11-15

### Non-breaking note: the bounds change colour with Makie

The bound lines of a plot were drawn with `color=15`, an index into the palette of the
backend: pink with Plots, the colour of the first curve with Makie. They now take
`CTBase.Plotting.COLORS.bound`, a concrete colour (`#dd65b6`, the pink of Plots), so Plots is
unchanged and Makie draws pink bounds. The compat of `CTBase` moves to `0.30.14`. No public
signature, type or name changed; no migration is required.

## [0.21.1] - 2026-11-03

### Non-breaking note: the positional path and boundary duals are deprecated

`build_solution`'s `path_constraints_dual` and `boundary_constraints_dual` (the duals in the
stacked order of the constraints) still work, every row known, but emit a deprecation
warning; they will be removed at the next breaking release. Give the duals by label: a label
not given is unknown (`dual` throws a `PreconditionError`), never `0`.
([#492](https://github.com/control-toolbox/CTModels.jl/issues/492))

**Migration**:

```julia
# Before: one column per row of path_constraints_nl(ocp), one entry per row of
# boundary_constraints_nl(ocp), in their stacked order
sol = build_solution(ocp, T, X, U, v, P; objective=J, successful=true,
    path_constraints_dual=[M_c1 M_c2], boundary_constraints_dual=[b1; b2])

# After: by label, in any order
sol = build_solution(ocp, T, X, U, v, P; objective=J, successful=true,
    duals=Dict(:c1 => M_c1, :c2 => M_c2, :b1 => b1, :b2 => b2))
# the rows of a label in the stacked layout, if a producer needs them
kind, rows = CTModels.Models.constraint_rows(ocp, :c2)
```

### Non-breaking note: `SwitchingModel(; path_dual=...)` is deprecated

The limits of the path duals at the switching times, given by position (one column per row
of the stacked path constraint), still work with a deprecation warning, and will be removed
at the next breaking release. Give the limits by label; box labels take them too.
([#493](https://github.com/control-toolbox/CTModels.jl/issues/493))

**Migration**:

```julia
# Before
sw = SwitchingModel(; times=[τ], path_dual=([μl_c1 μl_c2], [μr_c1 μr_c2]))

# After: by label, path and box labels alike
sw = SwitchingModel(; times=[τ], duals=Dict(:c1 => ([μl_c1], [μr_c1]), :c2 => ([μl_c2], [μr_c2])))
```

Other notes: the message of `dual` for an unknown label is now the one of `constraint`
("Constraint label not found"), same exception type; the serialization format is 3.

## [0.21.0] - 2026-10-23

### The duals of the boxes follow the sign convention of the ecosystem

`dual(sol, model, :box_label)` for a state, control or variable box follows ct-conventions
`SGN2`/`SGN3`: the lower-bound multiplier for a lower bound only, the upper-bound multiplier
(`≥ 0`) for an upper bound only, and `ub_dual − lb_dual` for two finite bounds or a fixed
component. It was `lb_dual − ub_dual` for every component. The stored multipliers are
unchanged.

**Migration**:

```julia
# Before: a box 0 ≤ u ≤ 1 (two-sided), and a box x ≤ 2 (upper only)
d = dual(sol, ocp, :u_box)   # zL − zU
d = dual(sol, ocp, :x_max)   # −zU ≤ 0

# After
d = dual(sol, ocp, :u_box)   # zU − zL: ≥ 0 when the upper side is active
d = dual(sol, ocp, :x_max)   # zU ≥ 0
# the raw multipliers are still available
zL, zU = control_constraints_lb_dual(sol), control_constraints_ub_dual(sol)
```

### Near-breaking notes

- **New field in `SwitchingModel`** (`path_dual`, the limits of the path duals): code that
  builds it with its default positional constructor must pass it; the keyword constructor
  `SwitchingModel(; times, …)`, the documented one, defaults it to "not known".
- **`dual(sol, model, label)` throws a `PreconditionError`** when the duals of the kind of
  `label` are not stored in the solution, instead of returning a function that failed with a
  `MethodError` when called.

## [0.20.0] - 2026-10-19

### `Makie.plot(; kwargs...)` is removed

The zero-argument `Makie.plot(; kwargs...)` of the `CTModelsMakie` extension was type
piracy: CTModels owns neither `Makie.plot` nor any argument type, so it replaced
`Makie.plot()` for every session loading Makie and CTModels
([#466](https://github.com/control-toolbox/CTModels.jl/issues/466)).

**Migration**:

```julia
# Before
f = Makie.plot(; size=(800, 800))
Makie.plot!(f, sol)

# After
f = Makie.Figure(; size=(800, 800))
Makie.plot!(f, sol)
```

### The JSON format uses JSON.jl instead of JSON3.jl (`JSON3Tag` is now `JSONTag`)

JSON3.jl is deprecated in favour of [JSON.jl](https://github.com/JuliaIO/JSON.jl) v1
([#467](https://github.com/control-toolbox/CTModels.jl/issues/467)). The `CTModelsJSON`
extension is now activated by `JSON` instead of `JSON3`, and the format tag is renamed.

- Code that calls `export_ocp_solution(sol; format=:JSON)` / `import_ocp_solution(ocp;
  format=:JSON)` only has to load `JSON` instead of `JSON3`.
- Code that builds the tag itself uses `JSONTag` instead of `JSON3Tag`.
- The format of the files is unchanged: files written with JSON3 are still read.

**Migration**:

```julia
# Before
using JSON3
CTModels.export_ocp_solution(sol; filename="solution", format=:JSON)
CTModels.export_ocp_solution(CTModels.JSON3Tag(), sol; filename="solution")

# After
using JSON
CTModels.export_ocp_solution(sol; filename="solution", format=:JSON)
CTModels.export_ocp_solution(CTModels.JSONTag(), sol; filename="solution")
```

An environment that lists `JSON3` as a dependency only for this format can replace it
with `JSON`.

### A time grid with a repeated time is an error

`build_solution` raises an `IncorrectArgument` when a time grid (state, control, costate or
path) holds the same time twice ([#460](https://github.com/control-toolbox/CTModels.jl/issues/460)).
It let such a grid through before; the trajectories then took the first value at the
repeated time, and the plots drew a zero-length segment. A grid that is not increasing is
still sorted, with a warning.

**Migration**: keep each time once. To store a jump at a switching time, give its left and
right limits in a `SwitchingModel`:

```julia
# before: the switching time τ repeated in the grid
T = [0.0, 0.25, 0.5, 0.5, 0.75, 1.0]

# after: τ once, and the jump in the switching structure
T = [0.0, 0.25, 0.5, 0.75, 1.0]
sw = CTModels.SwitchingModel(; times=[0.5], state=(x_left, x_right),
                             costate=(p_left, p_right), control=(u_left, u_right))
sol = CTModels.build_solution(ocp, T, X, U, v, P; ..., switching=sw)
```

The other changes of this release add the switching structure and are not breaking: the
`switching` keyword defaults to `EmptySwitchingModel()`, and the ten-argument positional
`Solution` constructor is kept.

## [0.19.8] - 2026-10-14

### No Breaking Changes

One-dimensional initial-guess components now return scalars instead of length-1 vectors
([#441](https://github.com/control-toolbox/CTModels.jl/pull/441)). Valid inputs and validation
errors are unchanged, and code that indexes the result remains compatible. Code that explicitly
checks `init.control(t) isa AbstractVector` in dimension one should instead expect a `Real`; no
migration is required for other valid uses. This release also refreshes the documentation and
removes unused internal display helpers.

## [0.19.7] - 2026-10-10

### Stricter validation (no breaking change for valid data)

`import_ocp_solution` now checks the file against the model
([#435](https://github.com/control-toolbox/CTModels.jl/issues/435)), and `build_solution`
validates the length of `variable`, the number of columns of `path_constraints_dual` and the
length of `boundary_constraints_dual`. Code that passed wrongly sized data (previously
truncated silently or failing with a `BoundsError`) now gets an `IncorrectArgument`; valid
data is unaffected. The function signatures and public API are unchanged. Documentation
examples were also cleaned up ([#418](https://github.com/control-toolbox/CTModels.jl/issues/418)).
To migrate, fix the sizes of the data passed, or import the file with the model it was
exported from.

## [0.19.6] - 2026-10-09

### No Breaking Changes

This release improves the error diagnostics for free initial and final time
access and for missing Mayer or Lagrange costs ([#431](https://github.com/control-toolbox/CTModels.jl/issues/431)).
The function signatures, model behavior, and public API are unchanged; no migration
is required.

## [0.19.5] - 2026-09-17

### No Breaking Changes

This release is documentation-only. The `plot!` / `Makie.plot` / `Makie.plot!` docstrings
in the plotting extensions no longer cross-reference the public method with an `@extref`
anchor that cannot resolve — the public `Plots.plot` / `Makie.plot` methods on a `Solution`
live in weak-dependency extensions, so only the internal `_plot` helpers are in the
inventory ([#427](https://github.com/control-toolbox/CTModels.jl/issues/427), follow-on to
[#416](https://github.com/control-toolbox/CTModels.jl/issues/416)). The links are now plain
prose. No runtime behavior or public API changed; no migration required.

## [0.19.3-beta] - unreleased

### No Breaking Changes

This release is documentation-only. It fixes the docs build to emit SVG figures for
both the Plots and CairoMakie backends
([#423](https://github.com/control-toolbox/CTModels.jl/issues/423)), loads
`CairoMakie` with `import` so its `plot`/`plot!` no longer collide with Plots' in
`@docs` blocks ([#424](https://github.com/control-toolbox/CTModels.jl/issues/424)),
converts ordered lists to bullets across `src/` and `docs/src/`
([#421](https://github.com/control-toolbox/CTModels.jl/issues/421)) and re-runs
`JuliaFormatter` on `docs/make.jl`
([#425](https://github.com/control-toolbox/CTModels.jl/issues/425)). No runtime
behavior or public API changed; no migration required.

## [0.19.2-beta] - unreleased

### No Breaking Changes

The `@extref` targets in the `CTModelsPlots` and `CTModelsMakie` extension
docstrings now use the canonical `CTModels.Solutions.Solution` path
([#416](https://github.com/control-toolbox/CTModels.jl/issues/416)). This only
fixes documentation cross-reference resolution; runtime behavior and the public
API are unchanged, and no migration is required.

## [0.19.1-beta] - unreleased

### No Breaking Changes

The Makie plotting backend reached feature parity with the Plots backend
([#408](https://github.com/control-toolbox/CTModels.jl/issues/408)):
`Makie.plot!(sol)` / `Makie.plot!(f, sol)` now overlay onto a `Makie.Figure` (they
previously threw `NotImplemented`), a zero-argument `Makie.plot(; kwargs...)`
empty-canvas figure was added, and reference-line decorations and step controls now
render. All additive — no public signature, type or name changed; no migration
required.

`ext/case/plot.jl` was folded into `ext/CTModelsPlots.jl` and the `ext/case/`
directory removed. The `_plot` / `_plot!` plumbing stays in the `CTModelsPlots`
extension module, reachable exactly as before — this is an internal file move only.

#### Compatibility

- The parity backend needs **`CTBase` ≥ 0.30.1-beta** (`CTBaseMakie` with
  `render!`, decorations and `seriestype` dispatch). `[compat]` stays
  `CTBase = "0.30"`; `0.30.1-beta` is the effective lower bound.

## [0.19.0-beta] - 2026-08-27

### Plotting case-layer helpers moved to `CTModels.PlotCase`

The backend-free plotting helpers (`clean`, `do_plot`, `do_decorate`, the
`__plot_*` defaults, the panel/decoration builders) moved out of the
`CTModelsPlots` extension into a new `src` submodule, `CTModels.PlotCase`.

**Who is affected**: only code reaching these *internal* helpers through
`Base.get_extension(CTModels, :CTModelsPlots)`. The public `Plots.plot(sol)` /
`plot!(sol)` API — signatures, keywords, defaults and behaviour — is unchanged.

**Migration**: replace
`Base.get_extension(CTModels, :CTModelsPlots).clean` (etc.) with
`CTModels.PlotCase.clean`. These helpers are now available without loading `Plots`.

### `CTBase` lower bound raised to 0.30

The Makie backend needs `CTBase.Plotting.MakieBackend` (CTBase 0.30). `[compat]`
is now `CTBase = "0.30"`.

## [0.18.0] - 2026-08-23

### `Components.times(sol)` returns the time grid instead of the times model

`Components.times(sol::Solution)` used to return `sol.times`, the solution's
`AbstractTimesModel` (fixed/free descriptors, names). It is now a simple alias for
`Components.time_grid(sol)`: it returns the discretised time grid (same value/type as
`time_grid(sol)`), and accepts the same optional `component` argument
(`times(sol, :state)`, etc.) — see
[#310](https://github.com/control-toolbox/CTModels.jl/issues/310).

**Who is affected**: only code that calls `Components.times(sol)` (or
`Models.times(sol)`/`Solutions.times(sol)`, the same re-exported generic) on a
`Solution` and expects an `AbstractTimesModel` back. A search across the
control-toolbox ecosystem (CTDirect.jl, CTFlows.jl, CTParser.jl, CTSolvers,
OptimalControl.jl, CTBase) found no such call site as of this release — CTFlows.jl's
`Integrators.times` is an unrelated generic on its own trajectory types, not this one.
`Components.times` on a `Model` (as opposed to a `Solution`) is unaffected.

**Migration**:

- If you need the underlying `AbstractTimesModel` metadata (fixed/free, names), access
  the `sol.times` field directly, or use the existing solution-level accessors
  `Components.has_fixed_initial_time(sol)` / `has_free_initial_time(sol)` /
  `has_fixed_final_time(sol)` / `has_free_final_time(sol)` /
  `Components.initial_time_name(sol)` / `final_time_name(sol)`.
- If you were already calling `Components.time_grid(sol)`, `times(sol)` now behaves
  identically — no change needed.

## [0.17.0] - 2026-08-16

### `Solutions.variable_constraints_lb_dual`/`ub_dual` return a scalar for a 1-D variable

`Solutions.variable_constraints_lb_dual(sol)` and `ub_dual(sol)` now return a `Float64`
instead of a `Vector{Float64}` when `variable_dimension(ocp) == 1`, mirroring
`Components.variable(sol)` — see the ["1-D is a
scalar"](https://github.com/control-toolbox/Handbook/blob/main/philosophy/dimension-and-shape.md)
convention. Previously these two accessors were the only quantities in a `Solution`
that never followed the convention (see
[#393](https://github.com/control-toolbox/CTModels.jl/issues/393)).

**Who is affected**: only code that reads `variable_constraints_lb_dual`/`ub_dual`
directly on a solution whose OCP has exactly one variable. No downstream
control-toolbox package (CTDirect.jl, CTFlows.jl, CTParser.jl) was found to read these
accessors as of this release — they only *write* them via `build_solution`'s keyword
arguments, whose parameter types are unchanged (`Union{Vector{Float64},Nothing}`, still
accepting a length-1 vector).

**Migration**:

- Code indexing with `[1]` (e.g. `duals_lb[1]`) is unaffected: `x[1] == x` for a scalar
  in Julia.
- Code calling `length(...)` on the result is unaffected: `length` of a scalar is `1`.
- Code that pattern-matches with `isa Vector` or `isa AbstractVector` should switch to
  `isa Union{Number,AbstractVector}`, or call `only(...)` to normalize to the scalar in
  both cases.

### `variable` serialization (JLD2/JSON export+import)

Building on the fix above, `Components.variable(sol)` for a 1-D variable was already a
scalar but was previously written raw into exported JLD2/JSON files, which then failed
to re-import (`import_ocp_solution` raised a `MethodError`) — see
[OptimalControl.jl#857](https://github.com/control-toolbox/OptimalControl.jl/issues/857).
This is now fixed: exports always write a `Vector{Float64}` on the wire, and imports
accept both the new vector format and the old (broken) scalar format, so files exported
by a pre-0.17 CTModels for a 1-D-variable problem become importable without
re-exporting. No API change here — `import_ocp_solution`/`export_ocp_solution`'s
signatures and behavior for `variable(sol)` (already a scalar) are unchanged; only the
on-disk format and its robustness on import changed.

## [0.16.1] - 2026-08-01

### No Breaking Changes

Docstring cross-reference roles across `src/` and `ext/` were switched from
bare `@ref` to `@extref CTModels...` so links resolve correctly when
transcluded into downstream package docs (e.g. CTFlows). `docs/make.jl` gained
a self-referencing `InterLinks` entry for `CTModels`. This is a docs-only
change with no source/API impact.

## [0.16.0] - 2026-07-30

### Stable release — migration from 0.15.x-beta to 0.16.0

This is the first stable release of the 0.16 series. It consolidates all
beta releases from 0.15.x into a stable baseline with no new breaking
changes beyond those already introduced in the 0.15.x betas.

#### Compatibility

- **CTBase compat tightened to `0.29`**: the compat range is now `0.29`
  (dropping `0.27` and `0.28`). Update your `Project.toml`:

  ```toml
  [compat]
  CTBase = "0.29"
  ```

- **No source changes required** if you were already on CTBase 0.29.
- **Migration from 0.14.x or earlier**: review the breaking changes from
  [0.15.0-beta](#0150-beta---2026-07-09) (plotting rewrite, phase-plot recipe
  removal) and [0.9.15-beta](#0915-beta---2026-04-18) (function renames,
  PreModel predicate removal).

## [0.15.3-beta] - 2026-07-13

### Compatibility

- **No breaking changes.** CTBase compat is widened from `0.27` to `0.27, 0.28`.
  Existing code targeting CTBase 0.27 continues to work unchanged.

## [0.15.0-beta] - 2026-07-09

The plotting extension is rewritten on top of the generic `CTBase.Plotting` engine. The
main `plot(sol, description...)` API and all its options are **unchanged**; the changes
below concern a niche entry point and rendering details.

### Breaking

- **Phase-plot recipe removed.** The 4-argument recipe `plot(sol, model, xx, yy, time)`
  (e.g. `plot(sol, model, (:state, 1), (:state, 2))` for phase portraits) is no longer
  provided. There is no direct replacement; extract the series manually from the solution
  accessors (`CTModels.state(sol)`, `CTModels.control(sol)`, …) and plot them if needed.

### Rendering differences (non-API)

Behaviour is frozen by the test matrix (`isa Plots.Plot`, no throw), not pixel-for-pixel:

- Default figure sizes now come from the engine heuristic (≈180 px per row vs 140 before).
- The constant-series `ylims` guard uses an absolute tolerance (`1e-8`) instead of the
  former relative `1e-3` (with the mid≈0 special case dropped).

Pass an explicit `size=...` and per-series styles to recover a specific appearance.

### Compatibility

- Requires `CTBase` `"0.27"`; correct `:split` row heights need CTBase ≥ `0.27.1-beta`.

### Migration

- No action for `plot(sol)` / `plot!(sol)` users. Only replace any use of the removed
  4-argument phase-plot recipe.

## [0.14.1-beta] - 2026-06-30

### No Breaking Changes

This release migrates the display layer to the CTBase palette and moves `show`
methods to their respective modules. Documentation is migrated to
DocumenterVitepress with a full docstring audit.

#### Internal Refactoring (Non-Breaking)

- **Display ANSI helpers removed**: `_ansi_color`, `_ansi_reset`,
  `_print_ansi_styled` removed from `Display/ansi.jl`. These were internal
  functions; display now uses `CTBase.Core` format codes.
- **`Display/solution.jl` removed**: `Base.show` for `Solution` moved to
  `Solutions/show.jl`. The show method is still defined on the same type.
- **`Base.show` for `InitialGuess` / `PreInitialGuess`**: new display methods
  in `Init/show.jl`. Purely additive.
- **No user action required**.

## [0.14.0-beta] - 2026-06-28

### No Breaking Changes

This release adds the control-dependence trait on `Model` and migrates the
`is_control_free` / `has_control` predicates to `CTBase.Traits`.

#### Additive / Compatibility

- **`is_control_free` / `has_control`**: now generic functions owned by `CTBase.Traits`,
  re-exported by CTModels. `CTModels.Models.is_control_free(ocp)` and
  `CTModels.Models.has_control(ocp)` keep working unchanged; behaviour is preserved
  (`is_control_free` is now additionally type-stable).
- **New trait contract on `Model`**: `has_control_dependence_trait` / `control_dependence`
  return `ControlFree` / `WithControl`. Purely additive.
- **CTBase compat**: bumped to `0.26`.
- **No user action required**.

## [0.13.2-beta] - 2026-06-25

### No Breaking Changes

This release widens CTBase compatibility to include 0.24 without any code changes.

#### Dependency Updates

- **Widened CTBase compatibility**: Extended support to CTBase 0.24
- **No breaking changes**: Full backward compatibility maintained
- **No user action required**: Existing code continues to work unchanged
- **Note**: CTBase 0.24 adds the Differentiation submodule; CTModels is source-compatible

## [0.13.1-beta] - 2026-06-25

### No Breaking Changes

This release widens CTBase compatibility to include 0.23 without any code changes.

#### Dependency Updates

- **Widened CTBase compatibility**: Extended support to CTBase 0.23
- **No breaking changes**: Full backward compatibility maintained
- **No user action required**: Existing code continues to work unchanged

## [0.13.0-beta] - 2026-06-24

### No Breaking Changes

This release includes dependency updates and internal trait migration without breaking existing functionality.

#### Dependency Updates

- **Updated CTBase compatibility**: Extended support to CTBase 0.22
- **No breaking changes**: Full backward compatibility maintained with previous CTBase versions
- **Forward compatibility**: Now compatible with CTBase 0.22

#### Internal Trait Migration

- **Time-dependence types**: `TimeDependence`, `Autonomous`, and `NonAutonomous` are now imported from `CTBase.Traits`
- **Predicate migration**: `is_autonomous`, `is_nonautonomous`, `is_variable`, `is_nonvariable`, and `has_variable` are now owned by `CTBase.Traits`
- **Re-exported for compatibility**: All predicates are re-exported from `CTModels.Components` and `CTModels.Models` for backward compatibility
- **No user action required**: Existing code continues to work unchanged

## [0.12.0-beta] - 2026-06-22

### No Breaking Changes

This release includes dependency updates without breaking existing functionality.

#### Dependency Updates

- **Updated CTBase compatibility**: Extended support to CTBase 0.21
- **No breaking changes**: Full backward compatibility maintained with previous CTBase versions
- **Forward compatibility**: Now compatible with CTBase 0.21

## [0.11.0-beta] - 2026-06-21

### Breaking Changes: Removed Legacy `time_grid_dual` Key Support

- **Removed compatibility**: Dropped support for the legacy `time_grid_dual` key name in multi-grid solution imports
- **Required key**: Multi-grid solutions now require the `time_grid_path` key (current standard)
- **Impact**: Solution files exported with very old versions using `time_grid_dual` will no longer import

#### Migration Guide

```julia
# Before: Legacy files with time_grid_dual key could be imported
sol = Serialization.import_ocp_solution(ocp; filename="legacy_solution", format=:JSON)
# This would transparently map time_grid_dual → time_grid_path

# After: Legacy files with time_grid_dual will raise KeyError
# Re-export the solution with a current CTModels version to use time_grid_path
```

#### Rationale

The `time_grid_dual` key was only needed for backward compatibility with very old exports (pre-0.9.x). Removing this legacy support simplifies the codebase and reduces maintenance burden while ensuring all current solutions use the standardized `time_grid_path` key.

## [0.9.15-beta] - 2026-04-18

### Breaking Changes: Dual Dimension Function Renaming

The following functions have been renamed to clarify that they return dual dimension, not constraint dimension:

- `dim_variable_constraints_box(sol)` → `dim_dual_variable_constraints_box(sol)`
- `dim_state_constraints_box(sol)` → `dim_dual_state_constraints_box(sol)`
- `dim_control_constraints_box(sol)` → `dim_dual_control_constraints_box(sol)`

#### Migration Guide

```julia
# Before (old function names)
dim = dim_state_constraints_box(sol)

# After (new function names)
dim = dim_dual_state_constraints_box(sol)
```

#### Rationale

The old function names were misleading because they returned the dimension of dual multipliers, not the dimension of constraints declared in the model. The new names clarify this distinction.

#### Note

The functions `dim_*_constraints_box(ocp::Model)` (for Model, not Solution) remain unchanged and still refer to constraint dimension in the model.

### Breaking Changes: PreModel Predicate Removal

The following predicate methods have been removed for `PreModel` and are now exclusive to `Model`:

- `is_autonomous(ocp::PreModel)` - removed
- `is_variable(ocp::PreModel)` - removed
- `is_control_free(ocp::PreModel)` - removed

These methods remain available for `Model` instances.

#### Migration Guide

```julia
# Before (PreModel access)
pre = PreModel()
state!(pre, 2)
control!(pre, 1)
variable!(pre, 2)
time_dependence!(pre; autonomous=true)

# These no longer work:
is_autonomous(pre)    # MethodError
is_variable(pre)      # MethodError
is_control_free(pre)  # MethodError

# After (use direct field access or internal predicates)
pre.autonomous                      # true/false
!CTModels.OCP.__is_variable_empty(pre)  # true/false
CTModels.OCP.__is_control_empty(pre)    # true/false
```

#### Rationale

Predicate methods are now exclusive to immutable `Model` types to enforce a clear separation between mutable construction (`PreModel`) and immutable problem definition (`Model`). Internal predicates (`__is_*_empty`) are used for construction-time checks.

#### Note

The predicate methods `is_autonomous(model)`, `is_variable(model)`, and `is_control_free(model)` for `Model` remain unchanged and continue to work as before.

## [0.9.14] - 2026-04-12

### No Breaking Changes

This release introduces automatic grid extension for memory optimization without breaking existing functionality:

#### New Behavior (Non-Breaking)

- **Automatic grid extension**: Time grids that differ by only the last element are automatically extended to enable `UnifiedTimeGridModel`
- **Memory optimization**: More solutions benefit from unified grid storage instead of multiple separate grids
- **Transparent behavior**: Extension is automatic and requires no user intervention
- **No data modification**: Trajectory data matrices remain unchanged

#### What Changed

```julia
# Before: Grids with missing last element used MultipleTimeGridModel
T_state = [0.0, 0.5, 1.0]
T_control = [0.0, 0.5]  # Missing last element
# Result: MultipleTimeGridModel (separate storage)

# After: Automatic extension enables UnifiedTimeGridModel
T_state = [0.0, 0.5, 1.0]
T_control = [0.0, 0.5]  # Missing last element
# Result: T_control automatically extended to [0.0, 0.5, 1.0]
# Result: UnifiedTimeGridModel (single grid storage)
```

#### Migration

- **No action required**: Existing code continues to work unchanged
- **Automatic benefit**: Solutions with "almost identical" grids now automatically use unified grid model
- **Same API**: No changes to user-facing API; behavior is fully backward compatible

## [0.9.12-beta] - 2026-04-03

### No Breaking Changes

This release introduces enhancements without breaking existing functionality:

#### New Default Behavior (Non-Breaking)

- **Enhanced `time_grid()` function**: `time_grid(sol)` now works for `MultipleTimeGridModel` solutions without explicit component
- **Default component**: Automatically uses `:state` when no component specified
- **Full backward compatibility**: All existing code continues to work unchanged

#### What Changed

```julia
# These still work exactly as before
time_grid(sol_unified)              # UnifiedTimeGridModel (unchanged)
time_grid(sol_multi, :state)        # MultipleTimeGridModel with explicit component
time_grid(sol_multi, :control)      # MultipleTimeGridModel with explicit component

# This now works (previously threw IncorrectArgument)
time_grid(sol_multi)                # MultipleTimeGridModel without component (NEW)
```

#### Migration

- **No action required**: Existing code continues to work
- **Optional simplification**: Can use `time_grid(sol)` instead of `time_grid(sol, :state)` for state grid access
- **Explicit still preferred**: Use explicit component specification when accessing non-state grids

---

## [0.9.11] - 2026-03-31

### No Breaking Changes

This version includes only internal improvements and code formatting enhancements:

- Applied JuliaFormatter across entire codebase for consistent style
- Enhanced CompatHelper workflow with subdirectories support
- All existing APIs remain unchanged
- Zero functional changes - formatting and maintenance only
- Improved code maintainability and development experience

---

## [0.9.10-beta] - 2026-03-17

### No Breaking Changes

This version includes only internal improvements and documentation enhancements:

- Migration from `printstyled()` to ANSI sequences for better Documenter compatibility
- All existing APIs remain unchanged
- Terminal behavior is preserved
- New color support in generated documentation

---

## [0.9.9-beta] - 2026-03-17

**No breaking changes** - This release adds flexible control interpolation with both constant and linear options while maintaining full backward compatibility.

### New Features (Non-Breaking) - 0.9.9-beta

- **Flexible Control Interpolation**
  - New `control_interpolation` keyword argument in `build_solution` signatures
  - Support for both `:constant` (piecewise constant) and `:linear` (piecewise linear) interpolation
  - Default behavior unchanged: controls use `:constant` interpolation
  - Dynamic plotting adaptation based on interpolation type

- **Enhanced Control Architecture**
  - `ControlModelSolution` now includes `interpolation::Symbol` field
  - New `control_interpolation(sol::Solution)` accessor method
  - New `interpolation(model::ControlModelSolution)` accessor method
  - `control_interpolation` added to public API exports

- **Serialization Support**
  - Complete round-trip preservation of interpolation type in JSON/JLD2 formats
  - Backward compatibility: existing files without interpolation field default to `:constant`
  - Cross-format compatibility between JSON and JLD2 verified

### API Enhancements (Non-Breaking)

```julia
# Flexible interpolation (optional, defaults to :constant)
sol = CTModels.build_solution(ocp, T_state, T_control, T_costate, T_path, X, U, v, P; 
                           control_interpolation=:linear)  # or :constant

# Access interpolation type (new)
interp_type = CTModels.control_interpolation(sol)  # Returns :constant or :linear

# Automatic plotting adaptation (enhanced)
plot(sol, :control)  # Uses :steppost for constant, :path for linear
```

### Migration Notes

- **No action required** for existing code - all current behavior preserved
- **Optional enhancement**: Use `control_interpolation=:linear` for smoother control signals
- **Serialization**: Existing solution files continue to work without modification
- **Plotting**: Automatic adaptation ensures correct visualization

---

## [0.9.8-beta] - 2026-03-16

**No breaking changes** - This release adds piecewise constant interpolation for control signals while maintaining full backward compatibility.

### New Features (Non-Breaking) - 0.9.8-beta

- **Piecewise Constant Interpolation**
  - New `ctinterpolate_constant` function with right-continuous steppost behavior
  - Controls use `interpolation=:constant` by default in `build_solution`
  - Control plotting uses `seriestype=:steppost` by default
  - Enhanced `build_interpolated_function` with `interpolation` parameter

- **Performance Improvements**
  - Manual interpolation implementation ~20x-8600x faster to create
  - 10-21% faster for multiple evaluations
  - Zero allocations for interpolation object creation

### API Enhancements (Non-Breaking)

```julia
# New constant interpolation (optional)
interp = CTBase.Interpolation.ctinterpolate_constant(x, f)

# Enhanced interpolation helpers (backward compatible)
fu = OCP.build_interpolated_function(U, T, dim, type; interpolation=:constant)

# Control plotting improvements (automatic)
plot(sol, :control)  # Now uses seriestype=:steppost by default
```

### Migration Notes - 0.9.8-beta

**No action required** - existing code continues to work unchanged.

You can now benefit from improved control interpolation:

```julia
# Existing code (still works)
sol = build_solution(ocp, T, X, U, v, P; objective=obj, ...)

# New behavior (automatic)
u = control(sol)  # Now uses piecewise constant interpolation
plot(sol, :control)  # Now uses steppost plotting by default
```

---

## [0.9.7] - 2026-03-11

**No breaking changes** - This release adds support for optimal control problems without a control input (`control_dimension == 0`) while maintaining full backward compatibility.

### New Features (Non-Breaking) - 0.9.7

- **Zero Control Dimension Support**
  - `control!` is now optional in `PreModel`
  - `build(pre)` accepts models where no control has been defined
  - Plotting ignores `:control` when `control_dimension(sol) == 0`
  - Serialization (JSON/JLD2) supports round-tripping solutions with empty control

### Migration Notes - 0.9.7

**No action required** - existing code continues to work unchanged.

You can now write models without `control!`:

```julia
pre = PreModel()
time!(pre, t0=0.0, tf=1.0)
state!(pre, 2)
dynamics!(pre, (x, u) -> [x[2], -x[1]])
objective!(pre, :min, mayer=(x0, xf) -> xf[1]^2)
model = build(pre)

@assert control_dimension(model) == 0
```

## [0.9.6] - 2026-03-10

**No breaking changes** - This release adds a dedicated costate time grid while maintaining full backward compatibility.

### New Features (Non-Breaking)

- **4-Grid Time System**: `build_solution` now supports 4 independent time grids
  - New signature: `build_solution(ocp, T_state, T_control, T_costate, T_path, X, U, v, P; ...)`
  - Legacy signature preserved: `build_solution(ocp, T, X, U, v, P; ...)` still works
  - Automatic grid optimization when all grids are identical

- **Costate Grid Independence**: Costate now has its own dedicated time grid
  - `time_grid(sol, :costate)` returns costate-specific grid
  - `clean_component_symbols((:costate,))` → `(:costate,)` (was `(:state,)` before)
  - Enables different discretizations for state and costate (e.g., symplectic integrators)

- **Enhanced Serialization**: Multi-grid format includes `time_grid_costate`
  - Backward compatible: old files without `time_grid_costate` use `T_state` as fallback
  - Forward compatible: new files with 4 grids work with updated readers

### Migration Notes

**No action required** - All existing code continues to work unchanged:

```julia
# Legacy single-grid code (still works)
sol = build_solution(ocp, T, X, U, v, P; objective=obj, ...)

# New multi-grid code (optional)
sol = build_solution(ocp, T_state, T_control, T_costate, T_path, X, U, v, P; objective=obj, ...)
```

The package automatically detects and handles both formats. All tests pass (3324/3324).

## [0.9.5] - 2026-03-09

**No breaking changes** - This release focuses on internal API cleanup with no impact on public functionality.

### Internal Changes

- **Variable API Cleanup**: Removed redundant `variable(sol::AbstractSolution)` method
  - Eliminated potential semantic inconsistency between different AbstractSolution subtypes
  - Solution concrete type already provides specific method that returns `value(sol.variable)`
  - Test types like `DummySolution1DVar` now require explicit implementations
  - Enhanced method dispatch clarity and maintainability

### Migration Notes

No action required for users. All existing code continues to work unchanged. This is an internal improvement that:

- Removes a redundant generic method
- Improves type safety and method dispatch clarity
- Maintains all existing public APIs
- All tests pass (2941/2941)

## [0.9.4] - 2026-03-09

**No breaking changes** - This release focuses on code formatting and documentation improvements with no API changes.

### Internal Changes

- **Code Formatting**: Applied JuliaFormatter across entire codebase
  - Consistent code style throughout all source files
  - Improved readability and maintainability
  - No functional changes - formatting only

- **Documentation**: Fixed formatting issues in documentation files
  - Resolved duplicate text in BREAKING.md
  - Cleaned up markdown formatting
  - Enhanced documentation consistency

### Migration Notes

No action required for users. All existing code continues to work unchanged.

## [0.9.3] - 2026-03-08

**No breaking changes** - This release focuses on internal testing infrastructure improvements with no API changes.

### Internal Changes

- **Testing Infrastructure**: Complete migration to CTModels testing standards
  - All test files now use `import` instead of `using` for better module isolation
  - Test execution and discovery improved, but no impact on public API
  - Enhanced test reliability and maintainability (internal improvement only)

### Migration Notes

No action required for users. All existing code continues to work unchanged.

## [0.9.2] - 2026-03-05

**No breaking changes** - This release adds new multi-time-grid functionality while maintaining full backward compatibility. All existing APIs continue to work unchanged.

### New Features (Non-Breaking)

While not breaking changes, the following new features are available:

```julia
# New time grid model access
sol = build_solution(...)
time_grid_model(sol)  # Returns UnifiedTimeGridModel or MultipleTimeGridModel

# Enhanced time_grid with component specification
time_grid(sol, :state)     # Component-specific time grid
time_grid(sol, :control)   # Control time grid
time_grid(sol, :costate)   # Costate time grid

# Multi-grid build solution (new signature)
build_solution(ocp, T_state, T_control, T_costate, T_dual, X, U, v, P; kwargs...)

# Component symbol cleaning
clean_component_symbols((:states, :controls, :constraint))  # Returns (:state, :control, :path)
```

### Serialization Format Changes

The serialization format has been enhanced to support multi-time-grids, but existing files remain compatible:

- **Legacy Format**: Automatically detected and loaded
- **Multi-Grid Format**: New format with component-specific time grids
- **Automatic Conversion**: Seamless handling of both formats

### Plotting Enhancements

Plotting now supports additional component symbols with automatic mapping:

- `:control_norm` → `:control`
- `:path_constraint` → `:state`
- `:dual_path_constraint` → `:dual`

Existing plotting code continues to work unchanged.

---

## [0.9.1] - 2026-03-02

**No breaking changes** - This release only removes experimental test files from `test/extras/` directory. All public APIs remain unchanged.

---

## [0.9.0-beta] - 2026-02-12

### Module and Type Renaming

#### Overview

The InitialGuess module has been renamed to `Init` for better API ergonomics and more concise naming. This is a **breaking change** that requires users to update their imports and type references.

#### What Changed

##### Module Name

```julia
# Before (0.8.2-beta and earlier)
using CTModels.InitialGuess

# After (0.9.0-beta)
using CTModels: Init
```

##### Type Names

```julia
# Before
pre = CTModels.OptimalControlPreInit(...)
abstract_type = CTModels.AbstractOptimalControlPreInit

# After  
pre = CTModels.PreInitialGuess(...)
abstract_type = CTModels.AbstractPreInitialGuess
```

#### Migration Required

**User code changes required** - update your imports and type references:

```julia
# Before
using CTModels.InitialGuess
pre_init = CTModels.OptimalControlPreInit(state=0.1, control=0.2)

# After
using CTModels: Init
pre_init = CTModels.PreInitialGuess(state=0.1, control=0.2)
```

#### Benefits

- **More Concise API**: `CTModels.Init` vs `CTModels.InitialGuess`
- **Cleaner Type Names**: `PreInitialGuess` vs `OptimalControlPreInit`
- **Better Developer Experience**: Shorter, more intuitive names
- **Maintained Functionality**: Zero behavioral changes, only naming improvements

#### Compatibility

- All public functions remain unchanged
- Only module and type names have been updated
- All tests pass (3146/3146)
- Ready for production use

---

## [0.8.2-beta] - 2026-02-12

### InitialGuess Validation Architecture Change

#### Overview

Refactored the InitialGuess validation system to follow Single Responsibility Principle. This is an **internal architectural change** that does not affect the public API behavior but improves code organization.

#### What Changed

##### Construction vs Validation Separation

```julia
# Before (0.8.1-beta and earlier)
# initial_guess() validated internally, build_initial_guess() had mixed responsibilities

# After (0.8.2-beta)
# initial_guess() is pure construction
# build_initial_guess() centralises validation for ALL input types
```

##### Validation Coverage Fix

```julia
# Before: This case was NOT validated (potential runtime error)
bad_init = CTModels.InitialGuess(wrong_dimensions...)
validated = CTModels.build_initial_guess(ocp, bad_init)  # No validation!

# After: All branches are validated
validated = CTModels.build_initial_guess(ocp, bad_init)  # Throws IncorrectArgument
```

#### Migration Required

**No user code changes required** - this is an internal refactoring that:

- Maintains all existing public APIs
- Fixes a validation gap for direct `AbstractInitialGuess` inputs
- Improves error detection and code reliability
- All tests pass (147/147)

#### Benefits

- **Better Error Detection**: Invalid initial guesses are caught consistently
- **Cleaner Architecture**: Clear separation of construction and validation concerns
- **Improved Reliability**: Eliminates potential runtime errors from unchecked inputs

---

## [0.8.0-beta] - 2026-02-04

### Module Migration to CTSolvers

#### Overview

Major refactoring where several modules have been moved from CTModels to the new CTSolvers package.

#### Moved Modules

The following modules are no longer part of CTModels and must be imported from CTSolvers:

- **Options** → `using CTSolvers: Options`
- **Strategies** → `using CTSolvers: Strategies`
- **Orchestration** → `using CTSolvers: Orchestration`
- **Optimization** → `using CTSolvers: Optimization`
- **Modelers** → `using CTSolvers: Modelers`
- **DOCP** → `using CTSolvers: DOCP`

#### Migration Guide

##### Before (CTModels < 0.8.0)

```julia
using CTModels
using CTModels.Options
using CTModels.Strategies
using CTModels.Optimization
```

##### After (CTModels ≥ 0.8.0)

```julia
using CTModels
using CTSolvers: Options
using CTSolvers: Strategies  
using CTSolvers: Optimization
```

#### Specific Changes

##### Option Types

```julia
# Before
using CTModels.Options
opt = CTModels.OptionValue(100, :user)

# After  
using CTSolvers: Options
opt = CTSolvers.OptionValue(100, :user)
```

##### Strategy Types

```julia
# Before
using CTModels.Strategies
strategy = CTModels.DirectStrategy()

# After
using CTSolvers: Strategies
strategy = CTSolvers.DirectStrategy()
```

##### Modelers

```julia
# Before
using CTModels.Modelers
modeler = CTModels.ADNLPModeler()

# After
using CTSolvers: Modelers
modeler = CTSolvers.ADNLPModeler()
```

##### DOCP Types

```julia
# Before
using CTModels.DOCP
docp = CTModels.DiscretizedOptimalControlProblem(...)

# After
using CTSolvers: DOCP
docp = CTSolvers.DiscretizedOptimalControlProblem(...)
)
```

#### Package Dependencies

If your package depends on CTModels and uses any of the moved modules, update your dependencies:

```toml
# Project.toml
[deps]
CTModels = "34c4fa32-2049-4079-8329-de33c2a22e2d"
CTSolvers = "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"  # Add CTSolvers

[compat]
CTModels = "0.8"
CTSolvers = "0.1"  # Or appropriate version
```

#### What Remains in CTModels

The following modules remain in CTModels and are unchanged:

- **OCP**: Core optimal control problem types and building
- **Display**: Text display and printing
- **Serialization**: Export/import functionality
- **Init**: Initial guess management (renamed from InitialGuess)
- **Extensions**: Plots, JSON, JLD2 extensions

#### Moved to CTBase

The following modules have been moved to CTBase:

- **Utils**: Utility functions (now in CTBase.Core and CTBase.Interpolation)

#### Compatibility

- CTModels 0.8.0-beta maintains compatibility with CTBase 0.18
- All remaining CTModels APIs are unchanged
- Extensions (Plots, JSON, JLD2) work as before

#### Action Required

1. **Update imports**: Replace CTModels module imports with CTSolvers equivalents
2. **Update dependencies**: Add CTSolvers to your package dependencies
3. **Update code**: Change module prefixes from `CTModels.` to `CTSolvers.` where needed
4. **Test**: Verify your code works with the new module structure

#### Help and Support

- Check the [CTSolvers documentation](https://github.com/control-toolbox/CTSolvers.jl) for detailed API
- Open an issue if you encounter migration problems
- See examples in the CTSolvers repository for usage patterns

---

## Older Breaking Changes

See [CHANGELOG.md](CHANGELOG.md) for historical breaking changes.
